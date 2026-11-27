"""Objectifs nutritionnels : Mifflin-St Jeor + niveau d'activité + objectif."""

ACTIVITY = {"sedentary": 1.2, "light": 1.375, "moderate": 1.55, "active": 1.725, "very_active": 1.9}
GOAL_DELTA = {"lose": -0.15, "maintain": 0.0, "gain": 0.10}
PROTEIN_PER_KG = {"lose": 2.0, "maintain": 1.6, "gain": 1.8}


def compute_targets(sex: str, age: int, height_cm: float, weight_kg: float, activity: str, goal: str) -> dict:
    s = 5 if sex == "male" else -161
    bmr = 10 * weight_kg + 6.25 * height_cm - 5 * age + s
    tdee = bmr * ACTIVITY.get(activity, 1.55)
    kcal = tdee * (1 + GOAL_DELTA.get(goal, 0.0))
    protein = PROTEIN_PER_KG.get(goal, 1.6) * weight_kg
    fat = kcal * 0.28 / 9
    carbs = max(0.0, (kcal - protein * 4 - fat * 9) / 4)
    fiber = kcal / 1000 * 14  # repère : 14 g / 1000 kcal
    return {
        "bmr": round(bmr),
        "tdee": round(tdee),
        "kcal": round(kcal),
        "protein_g": round(protein),
        "carbs_g": round(carbs),
        "fat_g": round(fat),
        "fiber_g": round(fiber),
    }
