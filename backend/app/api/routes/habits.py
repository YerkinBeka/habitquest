from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models import User, Habit
from app.models.habit import HabitCompletion
from app.schemas import HabitCreate, HabitUpdate, HabitResponse

router = APIRouter(prefix="/habits", tags=["habits"])


HABITS_LIBRARY = [
    {"title": "Drink Water", "description": "8 glasses a day", "category": "Health", "icon": "💧"},
    {"title": "Read a Book", "description": "Daily reading habit", "category": "Learning", "icon": "📚"},
    {"title": "Morning Exercise", "description": "15-20 minutes", "category": "Fitness", "icon": "💪"},
    {"title": "Meditate", "description": "5-10 minutes", "category": "Mindfulness", "icon": "🧘"},
    {"title": "Sleep Routine", "description": "Go to bed on time", "category": "Health", "icon": "😴"},
    {"title": "Daily Walk", "description": "Walk every day", "category": "Fitness", "icon": "🚶"},
]


@router.get("/library")
def get_library():
    return HABITS_LIBRARY


@router.get("/selected", response_model=list[HabitResponse])
def get_selected_habits(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    return db.query(Habit).filter(
        Habit.user_id == current_user.id,
        Habit.is_selected == True,
    ).all()


@router.get("/", response_model=list[HabitResponse])
def get_habits(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    habits = db.query(Habit).filter(Habit.user_id == current_user.id).all()
    return habits


@router.post("/", response_model=HabitResponse)
def create_habit(
    habit: HabitCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    db_habit = Habit(
        user_id=current_user.id,
        title=habit.title,
        description=habit.description,
        category=habit.category,
    )
    db.add(db_habit)
    db.commit()
    db.refresh(db_habit)
    return db_habit


@router.post("/add-from-library", response_model=HabitResponse)
def add_from_library(
    title: str,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    template = next((item for item in HABITS_LIBRARY if item["title"] == title), None)
    if template is None:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Habit not found in library")

    existing = db.query(Habit).filter(
        Habit.user_id == current_user.id,
        Habit.title == title,
    ).first()
    if existing:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Habit already added")

    db_habit = Habit(
        user_id=current_user.id,
        title=template["title"],
        description=template["description"],
        category=template["category"],
        icon=template["icon"],
        is_selected=True,
    )
    db.add(db_habit)
    db.commit()
    db.refresh(db_habit)
    return db_habit


@router.get("/{habit_id}", response_model=HabitResponse)
def get_habit(
    habit_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    habit = db.query(Habit).filter(
        Habit.id == habit_id, Habit.user_id == current_user.id
    ).first()
    if not habit:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Habit not found",
        )
    return habit


@router.put("/{habit_id}", response_model=HabitResponse)
def update_habit(
    habit_id: int,
    habit_update: HabitUpdate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    habit = db.query(Habit).filter(
        Habit.id == habit_id, Habit.user_id == current_user.id
    ).first()
    if not habit:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Habit not found",
        )

    update_data = habit_update.model_dump(exclude_unset=True)
    for field, value in update_data.items():
        setattr(habit, field, value)

    db.add(habit)
    db.commit()
    db.refresh(habit)
    return habit


@router.post("/{habit_id}/complete")
def complete_habit(
    habit_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    habit = db.query(Habit).filter(
        Habit.id == habit_id,
        Habit.user_id == current_user.id,
    ).first()
    if not habit:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Habit not found")

    completion = HabitCompletion(
        habit_id=habit.id,
        user_id=current_user.id,
        points_earned=5,
    )
    current_user.points += 5
    habit.total_completed += 1
    habit.streak += 1
    if habit.streak > habit.best_streak:
        habit.best_streak = habit.streak

    db.add(completion)
    db.commit()
    return {
        "message": "Habit completed",
        "points_earned": 5,
        "total_points": current_user.points,
    }


@router.delete("/{habit_id}")
def delete_habit(
    habit_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    habit = db.query(Habit).filter(
        Habit.id == habit_id, Habit.user_id == current_user.id
    ).first()
    if not habit:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Habit not found",
        )

    db.delete(habit)
    db.commit()
    return {"message": "Habit deleted"}
