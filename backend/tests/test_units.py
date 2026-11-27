from app.services.targets import compute_targets
from app.services.vision import VisionError, parse_model_output
from app.services.insights import weekly
import pytest


def test_mifflin_st_jeor_female_maintain():
    t = compute_targets("female", 30, 165, 60, "moderate", "maintain")
    assert t["bmr"] == 1320  # 600 + 1031.25 - 150 - 161 = 1320.25
    assert t["kcal"] == round(1320.25 * 1.55)
    assert t["protein_g"] == 96


def test_goal_changes_calories():
    lose = compute_targets("male", 35, 180, 85, "light", "lose")["kcal"]
    gain = compute_targets("male", 35, 180, 85, "light", "gain")["kcal"]
    assert lose < gain


def test_vision_output_validation():
    ok = parse_model_output('```json\n{"items":[{"name":"riz","grams":150,"confidence":0.8}]}\n```')
    assert ok.items[0].grams == 150
    with pytest.raises(VisionError):
        parse_model_output('{"items":[{"name":"riz","grams":-5,"confidence":2}]}')
    with pytest.raises(VisionError):
        parse_model_output("pas du json")


def test_weekly_needs_data():
    res = weekly([], {"kcal": 2000, "protein_g": 100, "fiber_g": 28, "carbs_g": 250, "fat_g": 60})
    assert res["headline"] == "Pas encore assez de données"
    assert len(res["days"]) == 7
