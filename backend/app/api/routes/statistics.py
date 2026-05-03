from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models import User, HabitCompletion
from app.schemas.habit import UserStatsResponse, HabitCompletionResponse

router = APIRouter(prefix="/statistics", tags=["statistics"])


@router.get("/leaderboard")
def get_leaderboard(db: Session = Depends(get_db)):
    """Get leaderboard with all users sorted by points"""
    users = db.query(User).order_by(User.points.desc()).all()
    
    leaderboard = []
    for idx, user in enumerate(users, 1):
        total_habits = db.query(HabitCompletion).filter(
            HabitCompletion.user_id == user.id
        ).count()
        
        leaderboard.append({
            "rank": idx,
            "id": user.id,
            "username": user.username,
            "phone_number": user.phone_number,
            "points": user.points,
            "total_completed": total_habits,
        })
    
    return leaderboard


@router.get("/my-stats")
def get_my_stats(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Get current user's statistics"""
    users = db.query(User).order_by(User.points.desc()).all()
    
    # Find user rank
    rank = 1
    for user in users:
        if user.id == current_user.id:
            break
        rank += 1
    
    # Count active habits
    active_habits = db.query(HabitCompletion).filter(
        HabitCompletion.user_id == current_user.id
    ).count()
    
    return {
        "rank": rank,
        "total_users": len(users),
        "points": current_user.points,
        "total_completed": active_habits,
        "username": current_user.username,
    }
