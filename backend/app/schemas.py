from datetime import datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, EmailStr, Field


class RegisterIn(BaseModel):
    email: EmailStr
    password: str = Field(min_length=8, max_length=128)
    name: str = ""


class LoginIn(BaseModel):
    email: EmailStr
    password: str


class RefreshIn(BaseModel):
    refresh_token: str


class TokenOut(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"


class ProfileIO(BaseModel):
    name: str = ""
    sex: Literal["female", "male"] = "female"
    age: int = Field(30, ge=14, le=100)
    height_cm: float = Field(170, ge=100, le=250)
    weight_kg: float = Field(65, ge=30, le=300)
    activity: Literal["sedentary", "light", "moderate", "active", "very_active"] = "moderate"
    goal: Literal["lose", "maintain", "gain"] = "maintain"
    diet: str = "omnivore"
    allergies: list[str] = []


class TargetsOut(BaseModel):
    bmr: int
    tdee: int
    kcal: int
    protein_g: int
    carbs_g: int
    fat_g: int
    fiber_g: int


class ProfileOut(ProfileIO):
    targets: TargetsOut


# ---- Vision : contrat strict de sortie du modèle ----
class DetectedItem(BaseModel):
    name: str = Field(min_length=1, max_length=120)
    grams: float = Field(gt=0, le=2000)
    confidence: float = Field(ge=0, le=1)
    cooking: str = ""


class DetectedMeal(BaseModel):
    items: list[DetectedItem]


# ---- Scans ----
class ScanItemOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: int
    detected_name: str
    food_name: str | None
    grams: float
    confidence: float
    cooking: str
    kcal: float
    protein: float
    carbs: float
    fat: float
    fiber: float
    needs_confirmation: bool
    user_corrected: bool


class Totals(BaseModel):
    kcal: float = 0
    protein: float = 0
    carbs: float = 0
    fat: float = 0
    fiber: float = 0


class ScanOut(BaseModel):
    id: str
    status: str
    error: str | None = None
    provider: str = ""
    items: list[ScanItemOut] = []
    totals: Totals = Totals()
    quality_score: int = 0
    quality_label: str = ""
    kcal_margin_pct: int = 0  # incertitude honnête affichée à l'utilisateur
    allergen_warnings: list[str] = []


class ItemPatch(BaseModel):
    grams: float | None = Field(None, gt=0, le=2000)
    food_name: str | None = None


class MealIn(BaseModel):
    scan_id: str
    meal_type: Literal["breakfast", "lunch", "dinner", "snack"] = "lunch"
    eaten_at: datetime | None = None


class MealOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: int
    scan_id: str | None
    meal_type: str
    eaten_at: datetime
    title: str
    kcal: float
    protein: float
    carbs: float
    fat: float
    fiber: float
    quality_score: int
    has_image: bool = False


class DaySummary(BaseModel):
    date: str
    totals: Totals
    targets: TargetsOut
    meals: list[MealOut]
    remaining_protein_g: float


class WeeklyInsights(BaseModel):
    days: list[dict]
    averages: Totals
    adherence_pct: int
    headline: str
    insights: list[str]
    suggestions: list[str]
