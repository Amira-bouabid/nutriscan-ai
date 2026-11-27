# Architecture & décisions techniques

```mermaid
flowchart LR
  A[Flutter app] -- JWT --> B[FastAPI]
  B --> C[(PostgreSQL)]
  B --> D[Stockage images]
  B -- image --> E[Modèle vision]
  E -- JSON strict --> B
  B -- grounding --> F[(food_reference)]
```

## Pipeline d'un scan
1. `POST /scans` : validation (type MIME, taille), stockage, réponse `202` avec `scan_id`.
2. Tâche de fond : le modèle vision renvoie **uniquement** `{name, grams, confidence, cooking}`.
3. La sortie est validée par Pydantic (`DetectedMeal`). Une sortie invalide marque le scan `failed` proprement.
4. **Grounding** : chaque aliment est apparié à `food_reference` (exact, alias, puis flou). Les macros = valeurs/100 g × grammes.
5. Aliment peu fiable (confiance < 0,6 ou appariement incertain) : `needs_confirmation = true`, l'app demande « Est-ce bien … ? ».
6. `PATCH /scans/{id}/items/{item_id}` : corrections stockées dans `corrections` (mesure de précision, personnalisation future).
7. `POST /meals` : le repas est validé, avec score qualité et totaux figés.

## Décisions
| Décision | Raison |
|---|---|
| Le LLM ne calcule jamais de calories | Traçabilité et cohérence ; le LLM identifie, la base nourrit |
| Fournisseur de vision abstrait (`VisionProvider`) | Mock sans clé pour dev/CI, Claude en prod, remplaçable |
| Marge d'incertitude affichée (10 à 40 %) | Honnêteté : pas de fausse précision médicale |
| Clé API uniquement côté serveur | Jamais embarquée dans l'app |
| Résumés quotidiens calculés à la volée | Évite une table dérivée à synchroniser au volume actuel |
| `create_all` au démarrage | Simple pour le portfolio ; Alembic recommandé pour la prod |

## Limites connues (honnêteté technique)
- `food_reference` contient 47 aliments de démonstration. À remplacer par un import CIQUAL / USDA / Open Food Facts.
- Traitement asynchrone via `BackgroundTasks` ; passer à une file (Redis + RQ/Celery) pour la montée en charge.
- Pas de cache hors-ligne (Drift) dans cette version : l'app nécessite le réseau.
- Stockage des images sur disque local ; abstraire vers S3/MinIO pour la prod.
