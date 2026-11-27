from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from .database import Base, SessionLocal, engine
from .routers import auth, insights, meals, profile, scans
from .services.nutrition import seed_food_reference


@asynccontextmanager
async def lifespan(_: FastAPI):
    Base.metadata.create_all(engine)  # pour la prod : remplacer par Alembic
    with SessionLocal() as db:
        seed_food_reference(db)
    yield


app = FastAPI(title="NutriScan AI API", version="1.0.0", lifespan=lifespan)
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])
for r in (auth.router, profile.router, scans.router, meals.router, insights.router):
    app.include_router(r)


@app.get("/health")
def health():
    return {"status": "ok"}
