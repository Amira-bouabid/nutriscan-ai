"""Grounding : associe les aliments détectés à la base de référence et calcule les macros
à partir des grammes. Le LLM n'invente jamais de calories."""
import json
from difflib import SequenceMatcher
from pathlib import Path

from sqlalchemy import select
from sqlalchemy.orm import Session

from ..config import settings
from ..models import FoodReference

DATA = Path(__file__).resolve().parent.parent / "data" / "food_reference.json"


def seed_food_reference(db: Session) -> None:
    if db.scalar(select(FoodReference.id).limit(1)) is not None:
        return
    for row in json.loads(DATA.read_text(encoding="utf-8")):
        db.add(FoodReference(**row))
    db.commit()


def _norm(s: str) -> str:
    return s.lower().strip().replace("œ", "oe")


def match_food(name: str, foods: list[FoodReference]) -> tuple[FoodReference | None, float]:
    """Retourne (aliment, score 0..1). Exact/alias = 1.0, sinon similarité floue."""
    q = _norm(name)
    best: tuple[FoodReference | None, float] = (None, 0.0)
    for f in foods:
        candidates = [f.name, *f.aliases]
        for c in candidates:
            c = _norm(c)
            if q == c:
                return f, 1.0
            score = SequenceMatcher(None, q, c).ratio()
            if c in q or q in c:
                score = max(score, 0.85)
            if score > best[1]:
                best = (f, score)
    return (best[0], best[1]) if best[1] >= 0.6 else (None, 0.0)


def macros_for(food: FoodReference, grams: float) -> dict:
    k = grams / 100.0
    return {
        "kcal": round(food.kcal * k, 1),
        "protein": round(food.protein * k, 1),
        "carbs": round(food.carbs * k, 1),
        "fat": round(food.fat * k, 1),
        "fiber": round(food.fiber * k, 1),
    }


def needs_confirmation(confidence: float, match_score: float) -> bool:
    return confidence < settings.low_confidence_threshold or match_score < 0.85


VEGGIE_HINTS = ("salade", "brocoli", "épinards", "carotte", "tomate", "concombre", "poivron",
                "courgette", "légumes", "lentilles", "pois chiches", "haricots")


def quality_score(items: list[dict], totals: dict) -> tuple[int, str]:
    """Score 0-100 lisible : fibres, part de protéines, densité calorique, présence de végétaux."""
    kcal = totals["kcal"]
    if kcal <= 0:
        return 0, "Données insuffisantes"
    fiber_density = totals["fiber"] / kcal * 1000  # g / 1000 kcal
    protein_share = totals["protein"] * 4 / kcal
    fat_share = totals["fat"] * 9 / kcal
    score = 40.0
    score += min(25.0, fiber_density / 14 * 25)
    score += 20.0 if 0.15 <= protein_share <= 0.35 else 10.0 if protein_share >= 0.10 else 0.0
    score += 10.0 if fat_share <= 0.40 else 0.0
    veg = any(any(h in (i.get("food_name") or "") for h in VEGGIE_HINTS) for i in items)
    score += 5.0 if veg else 0.0
    score = max(0, min(100, round(score)))
    label = "Excellent équilibre" if score >= 80 else "Bon équilibre" if score >= 65 else \
        "Peut être amélioré" if score >= 45 else "Déséquilibré"
    return score, label


def kcal_margin_pct(items: list[dict]) -> int:
    """Marge d'incertitude affichée : plus la confiance est basse, plus la marge est large."""
    if not items:
        return 0
    total = sum(i["kcal"] for i in items) or 1
    avg_conf = sum(i["confidence"] * i["kcal"] for i in items) / total
    return int(round(10 + (1 - avg_conf) * 30))  # 10 % à 40 %
