"""Fournisseurs de vision. Sortie JSON validée par Pydantic (DetectedMeal)."""
import base64
import json
import re
from abc import ABC, abstractmethod

import httpx
from pydantic import ValidationError

from ..config import settings
from ..schemas import DetectedMeal

PROMPT = (
    "Tu es un expert en identification d'aliments. Analyse la photo du repas. "
    "Réponds UNIQUEMENT par un JSON de la forme "
    '{"items":[{"name":"<aliment en français>","grams":<portion estimée en grammes>,'
    '"confidence":<0..1>,"cooking":"<grillé|frit|bouilli|cru|...>"}]}. '
    "N'indique AUCUNE calorie ni macro. Ne liste que ce qui est visible. "
    "Si tu hésites, baisse la confiance."
)


class VisionError(Exception):
    pass


class VisionProvider(ABC):
    name = "base"

    @abstractmethod
    def analyze(self, image_bytes: bytes, media_type: str) -> DetectedMeal: ...


def parse_model_output(text: str) -> DetectedMeal:
    text = re.sub(r"^```(?:json)?|```$", "", text.strip(), flags=re.MULTILINE).strip()
    try:
        return DetectedMeal.model_validate(json.loads(text))
    except (json.JSONDecodeError, ValidationError) as e:
        raise VisionError(f"Sortie du modèle invalide : {e}") from e


class ClaudeVision(VisionProvider):
    name = "claude"

    def analyze(self, image_bytes: bytes, media_type: str) -> DetectedMeal:
        body = {
            "model": settings.vision_model,
            "max_tokens": 1000,
            "messages": [{
                "role": "user",
                "content": [
                    {"type": "image", "source": {"type": "base64", "media_type": media_type,
                                                 "data": base64.b64encode(image_bytes).decode()}},
                    {"type": "text", "text": PROMPT},
                ],
            }],
        }
        headers = {"x-api-key": settings.anthropic_api_key, "anthropic-version": "2023-06-01",
                   "content-type": "application/json"}
        try:
            r = httpx.post("https://api.anthropic.com/v1/messages", json=body, headers=headers, timeout=60)
            r.raise_for_status()
        except httpx.HTTPError as e:
            raise VisionError(f"Appel vision échoué : {e}") from e
        text = "".join(b.get("text", "") for b in r.json().get("content", []))
        return parse_model_output(text)


class MockVision(VisionProvider):
    """Mode démo sans clé API : renvoie un repas plausible (utile pour dev, CI et portfolio)."""
    name = "mock"

    def analyze(self, image_bytes: bytes, media_type: str) -> DetectedMeal:
        return DetectedMeal.model_validate({"items": [
            {"name": "poulet grillé", "grams": 140, "confidence": 0.91, "cooking": "grillé"},
            {"name": "riz basmati", "grams": 180, "confidence": 0.84, "cooking": "bouilli"},
            {"name": "brocoli", "grams": 90, "confidence": 0.78, "cooking": "vapeur"},
            {"name": "sauce inconnue", "grams": 30, "confidence": 0.35, "cooking": ""},
        ]})


def get_provider() -> VisionProvider:
    return ClaudeVision() if settings.anthropic_api_key else MockVision()
