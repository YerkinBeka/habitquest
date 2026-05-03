from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models import User, HabitCompletion, Habit

router = APIRouter(prefix="/history", tags=["history"])


@router.get("/")
def get_history(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Get current user's completion history"""
    completions = db.query(HabitCompletion).filter(
        HabitCompletion.user_id == current_user.id
    ).order_by(HabitCompletion.completed_at.desc()).all()
    
    history = []
    for completion in completions:
        habit = db.query(Habit).filter(Habit.id == completion.habit_id).first()
        history.append({
            "id": completion.id,
            "habit_id": completion.habit_id,
            "habit_title": habit.title if habit else "Deleted Habit",
            "habit_icon": habit.icon if habit else "📋",
            "category": habit.category if habit else "Unknown",
            "notes": completion.notes,
            "points_earned": completion.points_earned,
            "completed_at": completion.completed_at.isoformat(),
        })
    
    return history


@router.get("/{habit_id}")
def get_habit_history(
    habit_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Get completion history for specific habit"""
    habit = db.query(Habit).filter(
        Habit.id == habit_id,
        Habit.user_id == current_user.id
    ).first()
    
    if not habit:
        return {"error": "Habit not found"}
    
    completions = db.query(HabitCompletion).filter(
        HabitCompletion.habit_id == habit_id,
        HabitCompletion.user_id == current_user.id
    ).order_by(HabitCompletion.completed_at.desc()).all()
    
    return {
        "habit_id": habit.id,
        "habit_title": habit.title,
        "habit_icon": habit.icon,
        "total_completed": len(completions),
        "current_streak": habit.streak,
        "best_streak": habit.best_streak,
        "completions": [
            {
                "completed_at": c.completed_at.isoformat(),
                "notes": c.notes,
                "points_earned": c.points_earned,
            }
            for c in completions
        ]
    }
