from pydantic import BaseModel
from datetime import datetime


class HabitCreate(BaseModel):
    title: str
    description: str | None = None
    category: str = "General"
    icon: str = "📋"


class HabitUpdate(BaseModel):
    title: str | None = None
    description: str | None = None
    category: str | None = None
    icon: str | None = None
    is_selected: bool | None = None


class HabitResponse(BaseModel):
    id: int
    user_id: int
    title: str
    description: str | None
    category: str
    icon: str
    streak: int
    best_streak: int
    total_completed: int
    is_selected: bool
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True


class HabitCompletionCreate(BaseModel):
    habit_id: int
    notes: str | None = None


class HabitCompletionResponse(BaseModel):
    id: int
    habit_id: int
    user_id: int
    habit_title: str | None = None
    notes: str | None
    points_earned: int
    completed_at: datetime

    class Config:
        from_attributes = True


class UserStatsResponse(BaseModel):
    id: int
    username: str
    phone_number: str
    points: int
    rank: int
    total_habits_selected: int | None = None
    active_habits: int | None = None

    class Config:
        from_attributes = True

