from sqlalchemy import Column, Integer, String, Boolean, DateTime, ForeignKey, Text
from sqlalchemy.orm import relationship
from datetime import datetime
from app.core.database import Base


class Habit(Base):
    __tablename__ = "habits"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), index=True)
    title = Column(String, index=True)
    description = Column(String, nullable=True)
    category = Column(String, default="General")
    icon = Column(String, default="📋")
    streak = Column(Integer, default=0)
    best_streak = Column(Integer, default=0)
    total_completed = Column(Integer, default=0)
    is_selected = Column(Boolean, default=False)
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)

    user = relationship("User", back_populates="habits")
    completions = relationship("HabitCompletion", back_populates="habit", cascade="all, delete-orphan")


class HabitCompletion(Base):
    __tablename__ = "habit_completions"

    id = Column(Integer, primary_key=True, index=True)
    habit_id = Column(Integer, ForeignKey("habits.id"), index=True)
    user_id = Column(Integer, ForeignKey("users.id"), index=True)
    notes = Column(Text, nullable=True)
    points_earned = Column(Integer, default=5)
    completed_at = Column(DateTime, default=datetime.utcnow)

    habit = relationship("Habit", back_populates="completions")
    user = relationship("User", back_populates="completions")

