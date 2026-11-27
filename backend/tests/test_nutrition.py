from app.database import SessionLocal
from app.models import FoodReference
from app.services import nutrition


def test_matching_and_macros(client):
    with SessionLocal() as db:
        foods = list(db.query(FoodReference))
    f, score = nutrition.match_food("Chicken", foods)
    assert f.name == "poulet grillé" and score == 1.0
    m = nutrition.macros_for(f, 200)
    assert m["protein"] == 62.0 and m["kcal"] == 330.0
    unknown, _ = nutrition.match_food("zzzxxyy", foods)
    assert unknown is None


def test_quality_score_prefers_balanced_meal():
    good = {"kcal": 600, "protein": 40, "carbs": 60, "fat": 18, "fiber": 12}
    bad = {"kcal": 900, "protein": 5, "carbs": 90, "fat": 55, "fiber": 1}
    sg, _ = nutrition.quality_score([{"food_name": "brocoli cuit"}], good)
    sb, _ = nutrition.quality_score([{"food_name": "frites"}], bad)
    assert sg > sb
