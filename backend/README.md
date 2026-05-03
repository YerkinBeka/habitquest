# HabitQuest Backend API

FastAPI backend with JWT authentication and PostgreSQL database.

## Features

- User authentication (registration, login)
- JWT token-based authorization
- Habit CRUD operations
- Password hashing with bcrypt
- Database ORM with SQLAlchemy
- CORS enabled for cross-origin requests
- Health check endpoint

## What's included

- FastAPI app setup with routers
- SQLAlchemy models (User, Habit)
- Pydantic schemas for validation
- JWT authentication utilities
- Environment configuration management
- Docker setup for local development

## Project Structure

```
app/
├── main.py              # App entrypoint, middleware, routers
├── core/
│   ├── config.py        # Settings (env variables)
│   ├── auth.py          # JWT and password hashing
│   ├── database.py      # SQLAlchemy setup
│   ├── dependencies.py  # Dependency injection (get_current_user)
│   └── __init__.py
├── models/
│   ├── user.py          # User model
│   ├── habit.py         # Habit model
│   └── __init__.py
├── schemas/
│   ├── user.py          # User validation schemas
│   ├── habit.py         # Habit validation schemas
│   └── __init__.py
└── api/
    └── routes/
        ├── auth.py      # Login/register endpoints
        ├── habits.py    # Habit CRUD endpoints
        ├── health.py    # Health check endpoint
        └── __init__.py
```

## Database Models

### User
- id (Integer, Primary Key)
- email (String, Unique)
- username (String, Unique)
- hashed_password (String)
- points (Integer, default 0)
- created_at (DateTime)
- updated_at (DateTime)

### Habit
- id (Integer, Primary Key)
- user_id (Integer, Foreign Key to users)
- title (String)
- description (String, optional)
- category (String)
- is_completed_today (Boolean)
- streak (Integer)
- created_at (DateTime)
- updated_at (DateTime)

## API Endpoints

### Authentication Routes (`/api/auth`)

Authentication uses **phone number + verification code** flow:
1. User enters phone → `send-code` endpoint (code sent for demo testing)
2. User enters code → `register` endpoint creates account
3. User can login with phone + password

#### Send Verification Code
```
POST /api/auth/send-code?phone_number=%2B7+%28777%29+777+77-77

Response 200:
{
  "phone_number": "+77777777777",
  "code": "123456",
  "message": "Verification code sent to +77777777777. Code (for testing): 123456"
}
```

#### Register User (with Code Verification)
```
POST /api/auth/register
Content-Type: application/json

{
  "username": "john_doe",
  "phone_number": "+7 (777) 777 77-77",
  "password": "MyPass$12",
  "code": "123456"
}

Password Requirements:
- Minimum 5 characters
- At least 2 digits
- At least 1 special character ($, @, #, etc.)

Response 200:
{
  "id": 1,
  "username": "john_doe",
  "phone_number": "+77777777777",
  "is_verified": true,
  "points": 0
}

Response 400 (Password doesn't meet requirements):
{
  "detail": "Password must contain at least 2 digits"
}

Response 401 (Invalid code):
{
  "detail": "Invalid verification code"
}
```

#### Login User
```
POST /api/auth/login
Content-Type: application/json

{
  "phone_number": "+7 (777) 777 77-77",
  "password": "MyPass$12"
}

Response 200:
{
  "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "token_type": "bearer",
  "user": {
    "id": 1,
    "username": "john_doe",
    "phone_number": "+77777777777",
    "is_verified": true,
    "points": 0
  }
}

Response 401 (Wrong phone or password):
{
  "detail": "Invalid phone or password"
}
```

#### Forgot Password
```
POST /api/auth/forgot-password?phone_number=%2B7+%28777%29+777+77-77

Response 200:
{
  "phone_number": "+77777777777",
  "code": "654321",
  "message": "Password reset code sent to +77777777777. Code (for testing): 654321"
}

Response 404 (User not found):
{
  "detail": "User not found with this phone number"
}
```

#### Reset Password
```
POST /api/auth/reset-password
Content-Type: application/json

{
  "phone_number": "+7 (777) 777 77-77",
  "code": "654321",
  "new_password": "NewPass$99"
}

Response 200:
{
  "message": "Password reset successfully"
}
```

#### Get Current User Info
```
GET /api/auth/me
Authorization: Bearer <access_token>

Response 200:
{
  "id": 1,
  "username": "john_doe",
  "phone_number": "+77777777777",
  "is_verified": true,
  "points": 0
}
```

### Habits Routes (`/api/habits`)

All habit endpoints require JWT token in Authorization header:
```
Authorization: Bearer <access_token>
```

#### Get All Habits
```
GET /api/habits/

Response 200:
[
  {
    "id": 1,
    "user_id": 1,
    "title": "Morning run",
    "description": "30 min run",
    "category": "Fitness",
    "is_completed_today": false,
    "streak": 5,
    "created_at": "2024-01-01T10:00:00",
    "updated_at": "2024-01-01T10:00:00"
  }
]
```

#### Create Habit
```
POST /api/habits/
Content-Type: application/json
Authorization: Bearer <token>

{
  "title": "Morning run",
  "description": "30 min run",
  "category": "Fitness"
}

Response 200: (habit object)
```

#### Get Specific Habit
```
GET /api/habits/{habit_id}
Authorization: Bearer <token>

Response 200: (habit object)
```

#### Update Habit
```
PUT /api/habits/{habit_id}
Content-Type: application/json
Authorization: Bearer <token>

{
  "title": "Evening run",
  "is_completed_today": true
}

Response 200: (updated habit object)
```

#### Delete Habit
```
DELETE /api/habits/{habit_id}
Authorization: Bearer <token>

Response 200:
{
  "message": "Habit deleted"
}
```

### Health Check (`/api/health`)

```
GET /api/health

Response 200:
{
  "status": "ok",
  "service": "HabitQuest API"
}
```

### Root Endpoint

```
GET /

Response 200:
{
  "message": "HabitQuest backend is running."
}
```

## Run Locally

### With Docker (Recommended)

From project root:
```bash
docker-compose up -d
```

Backend will be available at `http://localhost:8000`
PostgreSQL at `localhost:5432`

### Without Docker

1. Install dependencies:
```bash
pip install -r requirements.txt
```

2. Setup PostgreSQL and update `.env`:
```
DATABASE_URL=postgresql://user:password@localhost/habitquest
```

3. Run server:
```bash
uvicorn app.main:app --reload
```

Server runs on `http://localhost:8000`

## Environment Variables

Required in `.env`:
```
DATABASE_URL=postgresql://user:password@localhost/habitquest
SECRET_KEY=your-secret-key-min-32-chars
ENVIRONMENT=development
PROJECT_NAME=HabitQuest API
```

See `.env.example` for template.

## Testing

### Test with Flutter App

1. Start backend: `docker-compose up -d`
2. Build and run Flutter app: `flutter run`
3. App loads on `LoginPage`
4. Click "Create Account" to register
5. Follow 3-step registration process

### Test with Curl

```bash
# 1. Send verification code
curl -X POST 'http://localhost:8000/api/auth/send-code?phone_number=%2B7%20(777)%20777%2077-77'

# Response includes code (e.g., "123456")

# 2. Register user
curl -X POST http://localhost:8000/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "username": "testuser",
    "phone_number": "+7 (777) 777 77-77",
    "password": "MyPass$12",
    "code": "123456"
  }'

# Response includes user info

# 3. Login
curl -X POST http://localhost:8000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "phone_number": "+7 (777) 777 77-77",
    "password": "MyPass$12"
  }'

# Save access_token from response

# 4. Create habit (replace TOKEN with token from login)
curl -X POST http://localhost:8000/api/habits/ \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer TOKEN" \
  -d '{
    "title": "Read book",
    "description": "Read 1 chapter",
    "category": "Learning"
  }'

# 5. Get all habits
curl -H "Authorization: Bearer TOKEN" \
  http://localhost:8000/api/habits/

# 6. Test forgot password
curl -X POST 'http://localhost:8000/api/auth/forgot-password?phone_number=%2B7%20(777)%20777%2077-77'

# 7. Reset password (use code from response)
curl -X POST http://localhost:8000/api/auth/reset-password \
  -H "Content-Type: application/json" \
  -d '{
    "phone_number": "+7 (777) 777 77-77",
    "code": "654321",
    "new_password": "NewPass$99"
  }'
```

### Test with Postman

1. Create POST request to `http://localhost:8000/api/auth/send-code?phone_number=%2B7%20(777)%20777%2077-77`
2. Copy verification code from response
3. Create POST request to `http://localhost:8000/api/auth/register` with:
   - Body: `{"username":"testuser","phone_number":"+7 (777) 777 77-77","password":"MyPass$12","code":"123456"}`
4. Copy `access_token` from login response
5. Add `Authorization: Bearer TOKEN` header to habit requests

## Next Steps

- Add user points calculation logic
- Add habit streak calculation
- Add leaderboard endpoints
- Add achievements/badges
- Add database migrations with Alembic
- Add comprehensive tests
- Deploy to production (Render)

## Deployment

Set environment variables on production hosting:
- `DATABASE_URL` - Production PostgreSQL
- `SECRET_KEY` - Strong random key (32+ chars)
- `ENVIRONMENT` - "production"
- Change CORS `allow_origins` to specific domains

- `GET /` - root message
- `GET /api/health` - health check
