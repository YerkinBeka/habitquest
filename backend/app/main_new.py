from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.routes.health import router as health_router
from app.api.routes.auth import router as auth_router
from app.api.routes.habits_new import router as habits_router
from app.api.routes.statistics import router as statistics_router
from app.api.routes.history import router as history_router
from app.api.routes.profile import router as profile_router
from app.core.config import settings
from app.core.database import Base, engine

# Create tables
Base.metadata.create_all(bind=engine)

app = FastAPI(title=settings.project_name)

# Add CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Change to specific domains in production
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Include routers
app.include_router(health_router, prefix="/api")
app.include_router(auth_router, prefix="/api")
app.include_router(habits_router, prefix="/api")
app.include_router(statistics_router, prefix="/api")
app.include_router(history_router, prefix="/api")
app.include_router(profile_router, prefix="/api")


@app.get("/")
def root() -> dict[str, str]:
    return {
        "message": "HabitQuest backend is running.",
    }
