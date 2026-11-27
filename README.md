# 🌿 NutriScan AI — Your Intelligent Nutrition Companion

> **Scan your food. Understand your nutrition.**

Application mobile Full Stack (Flutter + FastAPI) : photographie ton repas, l'IA identifie les aliments et estime les portions, puis les valeurs nutritionnelles sont calculées à partir d'une **base de référence** (et non inventées par le modèle). L'app suit ton alimentation, calcule tes objectifs et génère des insights à partir de tes données réelles.

## Points forts techniques
- **IA responsable** : le modèle vision renvoie un JSON strict (aliment, grammes, confiance) validé par Pydantic ; les macros viennent du grounding sur `food_reference`.
- **Gestion de l'incertitude** : jauge de confiance, marge d'erreur affichée, confirmation demandée si l'identification est douteuse.
- **Boucle de correction** : chaque ajustement utilisateur est stocké (`corrections`).
- **Compagnon, pas scanner** : objectifs Mifflin-St Jeor, score de qualité du repas, alertes allergènes, insights hebdomadaires.
- **Architecture propre** : auth JWT (access/refresh), isolation des données par utilisateur, tests unitaires + API, CI GitHub Actions, Docker Compose.
- **Design** : Premium HealthTech (Forest / Sage / Mint / Cream / Peach), Manrope, thèmes light/dark.

## Structure
```
nutriscan-ai/
├── backend/   FastAPI, SQLAlchemy, PostgreSQL, tests pytest
├── mobile/    Flutter (Riverpod, go_router, Dio, fl_chart)
├── docs/      Architecture et décisions
└── docker-compose.yml
```

## Démarrage — Backend
```bash
cp backend/.env.example backend/.env      # laisse ANTHROPIC_API_KEY vide pour le mode démo (mock)
docker compose up --build                 # API sur http://localhost:8000/docs
```
Sans Docker :
```bash
cd backend && python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
uvicorn app.main:app --reload            # SQLite par défaut
pytest -q
```
Avec une clé Anthropic dans `.env`, le fournisseur `ClaudeVision` est utilisé ; sinon `MockVision` renvoie un repas de démonstration.

## Démarrage — Mobile
Le dépôt contient le code Dart (`lib/`, `pubspec.yaml`, tests). Génère d'abord les dossiers de plateforme :
```bash
cd mobile
flutter create . --project-name nutriscan_ai --org com.nutriscan
flutter pub get
flutter run --dart-define=API_URL=http://10.0.2.2:8000     # émulateur Android
# simulateur iOS : --dart-define=API_URL=http://localhost:8000
```
Permissions à ajouter après `flutter create` :
- **Android** (`android/app/src/main/AndroidManifest.xml`) : `<uses-permission android:name="android.permission.INTERNET"/>` et, pour le développement en HTTP, `android:usesCleartextTraffic="true"` sur `<application>`.
- **iOS** (`ios/Runner/Info.plist`) : `NSCameraUsageDescription` et `NSPhotoLibraryUsageDescription`.

## API
| Méthode | Route | Rôle |
|---|---|---|
| POST | `/auth/register`, `/auth/login`, `/auth/refresh` | Authentification JWT |
| GET/PUT | `/profile` | Profil + objectifs calculés |
| POST | `/scans` | Upload image, retourne un `scan_id` (asynchrone) |
| GET | `/scans/{id}` | Statut, aliments, totaux, score qualité, alertes allergènes |
| PATCH | `/scans/{id}/items/{item_id}` | Correction aliment / portion |
| GET | `/scans/foods/search?q=` | Recherche dans la base de référence |
| POST | `/meals` | Valider un repas dans le journal |
| GET | `/meals/summary?day=`, `/meals/history` | Journal du jour, historique |
| GET | `/insights/weekly` | Tendances et recommandations |

## Feuille de route
- [ ] Import CIQUAL / USDA / Open Food Facts
- [ ] Cache hors-ligne (Drift)
- [ ] File de jobs Redis, stockage S3/MinIO
- [ ] Migrations Alembic
- [ ] Suggestions de recettes personnalisées

## Avertissement
Les estimations sont indicatives et ne constituent pas un avis médical ou diététique.

## Licence
MIT
