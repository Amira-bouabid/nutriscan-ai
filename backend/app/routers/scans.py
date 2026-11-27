import uuid
from pathlib import Path

from fastapi import APIRouter, BackgroundTasks, Depends, File, HTTPException, UploadFile
from fastapi.responses import FileResponse
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..config import settings
from ..database import SessionLocal, get_db
from ..deps import current_user
from ..models import Correction, FoodReference, Scan, ScanItem, User
from ..schemas import ItemPatch, ScanOut, Totals
from ..services import nutrition
from ..services.vision import VisionError, get_provider

router = APIRouter(prefix="/scans", tags=["scans"])
ALLOWED = {"image/jpeg": ".jpg", "image/png": ".png", "image/webp": ".webp"}


def process_scan(scan_id: str) -> None:
    """Pipeline : vision -> validation -> grounding -> macros. Exécuté en tâche de fond."""
    db = SessionLocal()
    try:
        scan = db.get(Scan, scan_id)
        scan.status = "processing"
        db.commit()
        provider = get_provider()
        scan.provider = provider.name
        path = Path(scan.image_path)
        media = {".jpg": "image/jpeg", ".png": "image/png", ".webp": "image/webp"}[path.suffix]
        detected = provider.analyze(path.read_bytes(), media)
        foods = list(db.scalars(select(FoodReference)))
        for d in detected.items:
            food, score = nutrition.match_food(d.name, foods)
            item = ScanItem(scan_id=scan.id, detected_name=d.name, grams=d.grams,
                            confidence=d.confidence, cooking=d.cooking,
                            needs_confirmation=nutrition.needs_confirmation(d.confidence, score))
            if food:
                item.food_id, item.food_name = food.id, food.name
                for k, v in nutrition.macros_for(food, d.grams).items():
                    setattr(item, k, v)
            else:
                item.needs_confirmation = True
            db.add(item)
        scan.status = "done"
        db.commit()
    except (VisionError, Exception) as e:  # noqa: BLE001 - on veut toujours finir en état "failed"
        db.rollback()
        scan = db.get(Scan, scan_id)
        scan.status, scan.error = "failed", str(e)[:480]
        db.commit()
    finally:
        db.close()


def build_out(scan: Scan, db: Session, allergies: list[str]) -> ScanOut:
    items = scan.items
    t = Totals(**{k: round(sum(getattr(i, k) for i in items), 1) for k in ("kcal", "protein", "carbs", "fat", "fiber")})
    dicts = [{"food_name": i.food_name, "kcal": i.kcal, "confidence": i.confidence} for i in items]
    score, label = nutrition.quality_score(dicts, t.model_dump())
    warnings: list[str] = []
    wanted = {a.lower() for a in allergies}
    for i in items:
        if i.food_id and wanted:
            food = db.get(FoodReference, i.food_id)
            hit = wanted & {a.lower() for a in (food.allergens or [])}
            if hit:
                warnings.append(f"{i.food_name} : contient {', '.join(sorted(hit))}")
    return ScanOut(id=scan.id, status=scan.status, error=scan.error, provider=scan.provider,
                   items=items, totals=t, quality_score=score, quality_label=label,
                   kcal_margin_pct=nutrition.kcal_margin_pct(dicts), allergen_warnings=warnings)


def _owned_scan(db: Session, scan_id: str, user: User) -> Scan:
    scan = db.get(Scan, scan_id)
    if not scan or scan.user_id != user.id:
        raise HTTPException(404, "Scan not found")
    return scan


@router.post("", response_model=ScanOut, status_code=202)
async def create_scan(background: BackgroundTasks, image: UploadFile = File(...),
                      user: User = Depends(current_user), db: Session = Depends(get_db)):
    ext = ALLOWED.get(image.content_type or "")
    if not ext:
        raise HTTPException(415, "Use JPEG, PNG or WebP")
    data = await image.read()
    if len(data) > settings.max_upload_mb * 1024 * 1024:
        raise HTTPException(413, f"Image larger than {settings.max_upload_mb} MB")
    folder = Path(settings.upload_dir)
    folder.mkdir(parents=True, exist_ok=True)
    path = folder / f"{uuid.uuid4().hex}{ext}"
    path.write_bytes(data)
    scan = Scan(user_id=user.id, image_path=str(path))
    db.add(scan)
    db.commit()
    background.add_task(process_scan, scan.id)
    return ScanOut(id=scan.id, status=scan.status)


@router.get("/{scan_id}", response_model=ScanOut)
def get_scan(scan_id: str, user: User = Depends(current_user), db: Session = Depends(get_db)):
    scan = _owned_scan(db, scan_id, user)
    return build_out(scan, db, user.profile.allergies or [])


@router.get("/{scan_id}/image")
def get_image(scan_id: str, user: User = Depends(current_user), db: Session = Depends(get_db)):
    scan = _owned_scan(db, scan_id, user)
    return FileResponse(scan.image_path)


@router.patch("/{scan_id}/items/{item_id}", response_model=ScanOut)
def correct_item(scan_id: str, item_id: int, body: ItemPatch,
                 user: User = Depends(current_user), db: Session = Depends(get_db)):
    scan = _owned_scan(db, scan_id, user)
    item = next((i for i in scan.items if i.id == item_id), None)
    if not item:
        raise HTTPException(404, "Item not found")
    food = db.get(FoodReference, item.food_id) if item.food_id else None
    if body.food_name and body.food_name != item.food_name:
        foods = list(db.scalars(select(FoodReference)))
        new_food, _ = nutrition.match_food(body.food_name, foods)
        if not new_food:
            raise HTTPException(422, "Unknown food, pick one from the reference list")
        db.add(Correction(user_id=user.id, scan_item_id=item.id, field="food",
                          old_value=item.food_name or item.detected_name, new_value=new_food.name))
        item.food_id, item.food_name, food = new_food.id, new_food.name, new_food
    if body.grams is not None and body.grams != item.grams:
        db.add(Correction(user_id=user.id, scan_item_id=item.id, field="grams",
                          old_value=str(item.grams), new_value=str(body.grams)))
        item.grams = body.grams
    if food:
        for k, v in nutrition.macros_for(food, item.grams).items():
            setattr(item, k, v)
    item.user_corrected, item.needs_confirmation = True, False
    db.commit()
    return build_out(scan, db, user.profile.allergies or [])


@router.get("/foods/search", include_in_schema=True)
def search_foods(q: str = "", db: Session = Depends(get_db), user: User = Depends(current_user)):
    foods = list(db.scalars(select(FoodReference)))
    ql = q.lower()
    return [f.name for f in foods if not ql or ql in f.name.lower() or any(ql in a.lower() for a in f.aliases)][:20]
