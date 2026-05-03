from pydantic import BaseModel, field_validator
import re


class UserCreate(BaseModel):
    username: str
    phone_number: str
    password: str

    @field_validator('username')
    @classmethod
    def username_must_be_valid(cls, v):
        if len(v) < 3:
            raise ValueError('Username must be at least 3 characters')
        if not re.match(r'^[a-zA-Z0-9_-]+$', v):
            raise ValueError('Username can only contain letters, numbers, _ and -')
        return v

    @field_validator('phone_number')
    @classmethod
    def phone_must_be_valid(cls, v):
        # Remove all non-digits
        digits_only = re.sub(r'\D', '', v)
        if len(digits_only) != 11 or not digits_only.startswith('7'):
            raise ValueError('Phone must be in format +7 (XXX) XXX XX-XX')
        return v

    @field_validator('password')
    @classmethod
    def password_must_be_strong(cls, v):
        if len(v) < 5:
            raise ValueError('Password must be at least 5 characters')
        if sum(c.isdigit() for c in v) < 2:
            raise ValueError('Password must contain at least 2 digits')
        if not re.search(r'[!@#$%^&*()_+\-=\[\]{};:\'",.<>?/\\|`~]', v):
            raise ValueError('Password must contain at least 1 special character like $')
        return v


class UserLogin(BaseModel):
    phone_number: str
    password: str


class VerifyCode(BaseModel):
    phone_number: str
    code: str


class ResetPassword(BaseModel):
    phone_number: str
    code: str
    new_password: str


class UserResponse(BaseModel):
    id: int
    username: str
    phone_number: str
    is_verified: bool
    points: int

    class Config:
        from_attributes = True


class VerificationCodeResponse(BaseModel):
    phone_number: str
    code: str
    message: str

    class Config:
        from_attributes = True

