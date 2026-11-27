"""Insights hebdomadaires : toutes les phrases sont générées à partir des données réelles."""
from collections import defaultdict
from datetime import date, datetime, timedelta, timezone

from ..models import Meal


def _sum(meals: list[Meal]) -> dict:
    t = {"kcal": 0.0, "protein": 0.0, "carbs": 0.0, "fat": 0.0, "fiber": 0.0}
    for m in meals:
        for k in t:
            t[k] += getattr(m, k)
    return t


def weekly(meals: list[Meal], targets: dict, today: date | None = None) -> dict:
    today = today or datetime.now(timezone.utc).date()
    by_day: dict[date, list[Meal]] = defaultdict(list)
    for m in meals:
        by_day[m.eaten_at.date()].append(m)

    days = []
    for i in range(6, -1, -1):
        d = today - timedelta(days=i)
        t = _sum(by_day.get(d, []))
        days.append({"date": d.isoformat(), "meals": len(by_day.get(d, [])), **{k: round(v) for k, v in t.items()}})

    logged = [d for d in days if d["meals"] > 0]
    n = len(logged)
    avg = {k: (round(sum(d[k] for d in logged) / n) if n else 0) for k in ("kcal", "protein", "carbs", "fat", "fiber")}
    within = [d for d in logged if abs(d["kcal"] - targets["kcal"]) <= targets["kcal"] * 0.10]
    adherence = round(len(within) / n * 100) if n else 0

    insights: list[str] = []
    suggestions: list[str] = []
    if n < 3:
        headline = "Pas encore assez de données"
        insights.append(f"Tu as enregistré {n} jour(s) cette semaine. Scanne quelques repas de plus pour des tendances fiables.")
        return {"days": days, "averages": avg, "adherence_pct": adherence, "headline": headline,
                "insights": insights, "suggestions": suggestions}

    if avg["fiber"] < targets["fiber_g"] * 0.8:
        insights.append(f"Fibres : {avg['fiber']} g/jour en moyenne pour un objectif de {targets['fiber_g']} g.")
        suggestions.append("Ajoute des légumineuses (lentilles, pois chiches) ou une portion de légumes à chaque repas.")
    if avg["protein"] < targets["protein_g"] * 0.85:
        gap = targets["protein_g"] - avg["protein"]
        insights.append(f"Protéines : il te manque environ {gap} g/jour par rapport à ton objectif.")
        suggestions.append("Œufs au petit-déjeuner, yaourt nature en collation ou une portion de poisson au dîner.")
    if avg["kcal"] > targets["kcal"] * 1.10:
        insights.append(f"Apport moyen de {avg['kcal']} kcal, soit {round(avg['kcal'] / targets['kcal'] * 100 - 100)} % au-dessus de ta cible.")
    elif avg["kcal"] < targets["kcal"] * 0.80:
        insights.append(f"Apport moyen de {avg['kcal']} kcal : nettement sous ta cible, pense à ne pas sauter de repas.")
    meal_counts = [d["meals"] for d in logged]
    if min(meal_counts) <= 1 and max(meal_counts) >= 3:
        insights.append("Tes journées sont irrégulières : certaines n'ont qu'un repas enregistré.")
    best = max(logged, key=lambda d: d["protein"])
    insights.append(f"Ta meilleure journée en protéines : {best['date']} ({best['protein']} g).")
    if not suggestions:
        suggestions.append("Continue ainsi : ton équilibre de la semaine est solide.")
    headline = "Semaine solide" if adherence >= 60 else "Semaine à rééquilibrer"
    return {"days": days, "averages": avg, "adherence_pct": adherence, "headline": headline,
            "insights": insights, "suggestions": suggestions}
