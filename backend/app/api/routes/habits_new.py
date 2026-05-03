from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from datetime import datetime
from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models import User, Habit
from app.models.habit import HabitCompletion
from app.schemas import HabitCreate, HabitUpdate, HabitResponse

router = APIRouter(prefix="/habits", tags=["habits"])


# Predefined habits library
HABITS_LIBRARY = [
    {"title": "Drink Water", "description": "8 glasses a day", "category": "Health", "icon": "💧"},
    {"title": "Read a Book", "description": "Daily reading habit", "category": "Learning", "icon": "📖"},
    {"title": "Morning Exercise", "description": "30 min workout", "category": "Fitness", "icon": "💪"},
    {"title": "Meditate", "description": "10-15 minutes", "category": "Mindfulness", "icon": "🧘"},
    {"title": "Sleep Routine", "description": "Sleep on time", "category": "Health", "icon": "😴"},
    {"title": "Daily Walk", "description": "Walk 10,000 steps", "category": "Fitness", "icon": "🚶"},
    {"title": "Learn Something New", "description": "30 min learning", "category": "Learning", "icon": "📚"},
    {"title": "Journaling", "description": "Write in journal", "category": "Mindfulness", "icon": "📝"},
]


@router.get("/library")
def get_habits_library():
    """Get library of predefined habits"""
    return HABITS_LIBRARY


@router.get("/selected")
def get_selected_habits(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Get all selected habits for current user"""
    habits = db.query(Habit).filter(
        Habit.user_id == current_user.id,
        Habit.is_selected == True
    ).all()
    return habits


@router.get("/", response_model=list[HabitResponse])
def get_habits(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Get all habits for current user"""
    habits = db.query(Habit).filter(Habit.user_id == current_user.id).all()
    return habits


@router.post("/add-from-library")
def add_habit_from_library(
    title: str,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Add a habit from library to user's habits"""
    # Find habit in library
    habit_template = next((h for h in HABITS_LIBRARY if h["title"] == title), None)
    if not habit_template:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Habit not found in library"
        )
    
    # Check if already added
    existing = db.query(Habit).filter(
        Habit.user_id == current_user.id,
        Habit.title == title
    ).first()
    if existing:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Habit already added"
        )
    
    # Create habit
    db_habit = Habit(
        user_id=current_user.id,
        title=habit_template["title"],
        description=habit_template["description"],
        category=habit_template["category"],
        icon=habit_template["icon"],
        is_selected=True
    )
    db.add(db_habit)
    db.commit()
    db.refresh(db_habit)
    return db_habit


@router.post("/", response_model=HabitResponse)
def create_habit(
    habit: HabitCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Create custom habit"""
    db_habit = Habit(
        user_id=current_user.id,
        title=habit.title,
        description=habit.description,
        category=habit.category,
        icon=habit.icon,
        is_selected=True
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
    """Get specific habit"""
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
    """Update habit"""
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
    notes: str = None,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Mark habit as completed and add points"""
    habit = db.query(Habit).filter(
        Habit.id == habit_id, Habit.user_id == current_user.id
    ).first()
    if not habit:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Habit not found",
        )
    
    # Create completion record
    completion = HabitCompletion(
        habit_id=habit_id,
        user_id=current_user.id,
        notes=notes,
        points_earned=5
    )
    db.add(completion)
    
    # Update user points
    current_user.points += 5
    
    # Update habit stats
    habit.total_completed += 1
    habit.streak += 1
    if habit.streak > habit.best_streak:
        habit.best_streak = habit.streak
    
    db.commit()
    
    return {
        "message": "Habit completed!",
        "points_earned": 5,
        "total_points": current_user.points,
        "new_streak": habit.streak,
    }


@router.delete("/{habit_id}")
def delete_habit(
    habit_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Delete habit"""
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
