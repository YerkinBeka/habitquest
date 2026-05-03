from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models import User, Habit

router = APIRouter(prefix="/profile", tags=["profile"])


@router.get("/me")
def get_profile(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Get current user's profile"""
    # Count selected habits
    selected_habits = db.query(Habit).filter(
        Habit.user_id == current_user.id,
        Habit.is_selected == True
    ).count()
    
    # Get rank
    users = db.query(User).order_by(User.points.desc()).all()
    rank = next((idx + 1 for idx, u in enumerate(users) if u.id == current_user.id), 0)
    
    return {
        "id": current_user.id,
        "username": current_user.username,
        "phone_number": current_user.phone_number,
        "points": current_user.points,
        "rank": rank,
        "selected_habits_count": selected_habits,
        "is_verified": current_user.is_verified,
        "created_at": current_user.created_at.isoformat(),
    }


@router.get("/stats")
def get_profile_stats(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Get user statistics"""
    from app.models.habit import HabitCompletion
    
    total_habits = db.query(Habit).filter(Habit.user_id == current_user.id).count()
    selected_habits = db.query(Habit).filter(
        Habit.user_id == current_user.id,
        Habit.is_selected == True
    ).count()
    total_completions = db.query(HabitCompletion).filter(
        HabitCompletion.user_id == current_user.id
    ).count()
    
    return {
        "total_habits": total_habits,
        "selected_habits": selected_habits,
        "total_completions": total_completions,
        "total_points": current_user.points,
    }
