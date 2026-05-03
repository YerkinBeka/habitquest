from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from datetime import datetime, timedelta
import re
from app.core.database import get_db
from app.core.auth import hash_password, create_access_token, verify_password
from app.models import User
from app.models.user import VerificationCode
from app.schemas import UserCreate, UserLogin, UserResponse, VerifyCode, ResetPassword
from app.schemas.user import VerificationCodeResponse

router = APIRouter(prefix="/auth", tags=["auth"])

# For demo/testing: store verification codes in memory
verification_codes_demo = {}


def generate_verification_code():
    """Generate a fixed demo verification code for local testing."""
    return '3758'


def validate_phone(phone: str) -> str:
    """Validate and normalize phone number to +7XXXXXXXXXX format"""
    digits_only = re.sub(r'\D', '', phone)
    if len(digits_only) != 11 or not digits_only.startswith('7'):
        raise ValueError('Phone must be in format +7 (XXX) XXX XX-XX')
    return '+' + digits_only


@router.post("/send-code")
def send_verification_code(phone_number: str, db: Session = Depends(get_db)):
    """Send verification code to phone number"""
    try:
        normalized_phone = validate_phone(phone_number)
    except ValueError as e:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=str(e)
        )

    # Check if user already exists
    existing_user = db.query(User).filter(User.phone_number == normalized_phone).first()
    if existing_user:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Phone number already registered"
        )

    # Generate code
    code = generate_verification_code()
    
    # For demo purposes: store in memory
    verification_codes_demo[normalized_phone] = {
        'code': code,
        'expires_at': datetime.utcnow() + timedelta(minutes=10)
    }

    # In production, send code via SMS here
    # For now, return code in response for testing
    return VerificationCodeResponse(
        phone_number=normalized_phone,
        code=code,
        message=f"Verification code sent to {normalized_phone}. Code (for testing): {code}"
    )


@router.post("/register")
def register(
    username: str,
    phone_number: str,
    password: str,
    code: str,
    db: Session = Depends(get_db)
):
    """Register new user with username, phone, and password after code verification"""
    
    # Validate phone format
    try:
        normalized_phone = validate_phone(phone_number)
    except ValueError as e:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=str(e)
        )

    # Verify code
    if normalized_phone not in verification_codes_demo:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="No verification code sent for this phone"
        )

    stored_data = verification_codes_demo[normalized_phone]
    
    # Check if code is expired
    if datetime.utcnow() > stored_data['expires_at']:
        del verification_codes_demo[normalized_phone]
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Verification code expired. Request a new one."
        )

    # Check if code matches
    if stored_data['code'] != code:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid verification code"
        )

    # Validate username
    if len(username) < 3:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Username must be at least 3 characters"
        )
    if not re.match(r'^[a-zA-Z0-9_-]+$', username):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Username can only contain letters, numbers, _ and -"
        )

    # Check if username already exists
    existing_user = db.query(User).filter(User.username == username).first()
    if existing_user:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Username already taken"
        )

    # Validate password
    if len(password) < 5:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Password must be at least 5 characters"
        )
    if sum(c.isdigit() for c in password) < 2:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Password must contain at least 2 digits"
        )
    if not re.search(r'[!@#$%^&*()_+\-=\[\]{};:\'",.<>?/\\|`~]', password):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Password must contain at least 1 special character like $"
        )

    # Create new user
    hashed_password = hash_password(password)
    db_user = User(
        username=username,
        phone_number=normalized_phone,
        hashed_password=hashed_password,
        is_verified=True
    )
    db.add(db_user)
    db.commit()
    db.refresh(db_user)

    # Remove used code
    del verification_codes_demo[normalized_phone]

    return UserResponse.model_validate(db_user)


@router.post("/login")
def login(user: UserLogin, db: Session = Depends(get_db)):
    """Login with phone number and password"""
    try:
        normalized_phone = validate_phone(user.phone_number)
    except ValueError as e:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=str(e)
        )

    # Find user by phone
    db_user = db.query(User).filter(User.phone_number == normalized_phone).first()
    if not db_user:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid phone or password"
        )

    # Verify password
    if not verify_password(user.password, db_user.hashed_password):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid phone or password"
        )

    # Check if verified
    if not db_user.is_verified:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Account not verified. Please verify with code."
        )

    # Generate token
    access_token = create_access_token(data={"sub": str(db_user.id)})
    return {
        "access_token": access_token,
        "token_type": "bearer",
        "user": UserResponse.model_validate(db_user)
    }


@router.post("/forgot-password")
def forgot_password(phone_number: str, db: Session = Depends(get_db)):
    """Send password reset code to phone"""
    try:
        normalized_phone = validate_phone(phone_number)
    except ValueError as e:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=str(e)
        )

    # Check if user exists
    db_user = db.query(User).filter(User.phone_number == normalized_phone).first()
    if not db_user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found with this phone number"
        )

    # Generate code
    code = generate_verification_code()
    
    # Store code in memory
    verification_codes_demo[normalized_phone] = {
        'code': code,
        'expires_at': datetime.utcnow() + timedelta(minutes=10)
    }

    return VerificationCodeResponse(
        phone_number=normalized_phone,
        code=code,
        message=f"Password reset code sent to {normalized_phone}. Code (for testing): {code}"
    )


@router.post("/reset-password")
def reset_password(reset_data: ResetPassword, db: Session = Depends(get_db)):
    """Reset password with verification code"""
    try:
        normalized_phone = validate_phone(reset_data.phone_number)
    except ValueError as e:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=str(e)
        )

    # Verify code
    if normalized_phone not in verification_codes_demo:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="No reset code sent for this phone"
        )

    stored_data = verification_codes_demo[normalized_phone]
    
    # Check if code is expired
    if datetime.utcnow() > stored_data['expires_at']:
        del verification_codes_demo[normalized_phone]
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Reset code expired. Request a new one."
        )

    # Check if code matches
    if stored_data['code'] != reset_data.code:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid reset code"
        )

    # Validate new password
    if len(reset_data.new_password) < 5:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Password must be at least 5 characters"
        )
    if sum(c.isdigit() for c in reset_data.new_password) < 2:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Password must contain at least 2 digits"
        )
    if not re.search(r'[!@#$%^&*()_+\-=\[\]{};:\'",.<>?/\\|`~]', reset_data.new_password):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Password must contain at least 1 special character"
        )

    # Update password
    db_user = db.query(User).filter(User.phone_number == normalized_phone).first()
    if not db_user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found"
        )

    db_user.hashed_password = hash_password(reset_data.new_password)
    db.add(db_user)
    db.commit()

    # Remove used code
    del verification_codes_demo[normalized_phone]

    return {"message": "Password reset successfully"}


@router.get("/me")
def get_current_user_info(
    current_user: User = Depends(__import__('app.core.dependencies', fromlist=['get_current_user']).get_current_user),
):
    """Get current authenticated user info"""
    return UserResponse.model_validate(current_user)
