# HabitQuest

Gamified habit tracker with a competitive leaderboard.

## What This Project Is

HabitQuest is a full-stack capstone project for tracking daily habits, rewarding consistency with points, and motivating users through streaks and a leaderboard.

The current Flutter app is the frontend prototype. It already includes a polished multi-page interface for the dashboard, habits, leaderboard, and profile views so the project can be demonstrated and extended with backend integration.

## Problem Statement

Many people try to build good habits but struggle to stay consistent because progress is hard to see and motivation fades quickly.

Most habit trackers are repetitive. HabitQuest adds points, streaks, achievements, and competition to make routine tracking more engaging.

## Proposed Solution

Users can choose predefined habits or create their own. Completing habits earns points, builds streaks, and contributes to a shared leaderboard.

The app is designed to connect to a FastAPI backend with JWT authentication and a PostgreSQL database.

## Technical Stack

- Frontend: Flutter (Dart)
- Backend: FastAPI (Python)
- Database: PostgreSQL
- Hosting: Render (backend) + Firebase Hosting (frontend)
- Auth: JWT
- Docker: Local development with docker-compose

## Project Structure

```
project_flutter_python_pm2/
├── lib/                    # Flutter frontend code
│   └── main.dart          # Main app with API service
├── backend/               # FastAPI backend
│   ├── app/
│   │   ├── main.py        # App entrypoint, CORS, routers
│   │   ├── core/
│   │   │   ├── config.py  # Settings (DB URL, JWT)
│   │   │   ├── auth.py    # JWT and password hashing
│   │   │   ├── database.py # SQLAlchemy setup
│   │   │   └── dependencies.py # Dependency injection
│   │   ├── models/        # SQLAlchemy models
│   │   │   ├── user.py
│   │   │   └── habit.py
│   │   ├── schemas/       # Pydantic schemas
│   │   │   ├── user.py
│   │   │   └── habit.py
│   │   └── api/routes/
│   │       ├── auth.py    # Register, login endpoints
│   │       ├── habits.py  # CRUD for habits
│   │       └── health.py  # Health check
│   ├── requirements.txt
│   └── .env              # Local database credentials
├── docker-compose.yml    # PostgreSQL + Backend
├── Dockerfile            # Backend container
└── README.md
```

## Backend Features

- User authentication (register, login)
- JWT token generation and validation
- Habit CRUD operations
- User points tracking
- Habit streak counting

## API Endpoints

### Authentication
- `POST /api/auth/register` - Register new user
- `POST /api/auth/login` - Login user

### Habits
- `GET /api/habits/` - Get all habits for current user
- `POST /api/habits/` - Create new habit
- `GET /api/habits/{habit_id}` - Get specific habit
- `PUT /api/habits/{habit_id}` - Update habit
- `DELETE /api/habits/{habit_id}` - Delete habit

### Health
- `GET /api/health` - Health check
- `GET /` - Root endpoint

## Setup and Run

### Prerequisites
- Docker and Docker Compose installed
- Flutter SDK installed
- Git

### Backend (with Docker)

1. Navigate to project root:
```bash
cd project_flutter_python_pm2
```

2. Start PostgreSQL and backend with docker-compose:
```bash
docker-compose up -d
```

This will:
- Create PostgreSQL database (habitquest)
- Start FastAPI backend on http://localhost:8000
- Create necessary tables automatically

3. Check backend health:
```bash
curl http://localhost:8000/api/health
```

### Backend (Local Development without Docker)

1. Install Python 3.11+

2. Create virtual environment:
```bash
python -m venv .venv
source .venv/bin/activate  # On Windows: .venv\Scripts\activate
```

3. Install dependencies:
```bash
pip install -r backend/requirements.txt
```

4. Setup PostgreSQL locally and update `.env` with correct DATABASE_URL

5. Run backend:
```bash
cd backend
uvicorn app.main:app --reload
```

### Frontend

1. Install dependencies:
```bash
flutter pub get
```

2. Run app:
```bash
flutter run
```

For public web deployment, build Flutter web with:

```bash
flutter build web --dart-define=API_BASE_URL=https://your-backend-url.onrender.com
```

## Environment Variables

Backend `.env` file:
```
DATABASE_URL=postgresql://habitquest_user:habitquest_password@localhost:5432/habitquest
SECRET_KEY=your-secret-key-change-in-production
ENVIRONMENT=development
```

Change these values for production deployment.

Also set:

```env
CORS_ORIGINS=https://your-frontend.web.app,https://your-frontend.firebaseapp.com
```

## Deployment

### Backend (Render)
1. Push code to GitHub
2. Connect Render to GitHub repository
3. Set environment variables on Render
4. Deploy

### Frontend (Firebase Hosting)
1. Build Flutter web:
```bash
flutter build web
```

2. Deploy to Firebase:
```bash
firebase deploy
```

## Repository

Git repository: https://github.com/YerkinBeka/habitquest

## Required Form Fields

Fill the submission form with:

- Repository Git: https://github.com/YerkinBeka/habitquest
- URL-адрес развернутого проекта: add the deployed project link here
- URL ресурсов: add the Google Drive view-only folder link here

The resources folder should contain the 60-second screen recording of the deployed project, test data, mock data sources, and any design assets.

## Team Members

- Yerkinbek Bekasyl — 230103033@sdu.edu.kz — Frontend Developer (Flutter/Dart)
- Bolat Daniyar — 230103058@sdu.edu.kz — Backend Developer (Python/FastAPI)
- Mels Dinmuhamed — 250103066@sdu.edu.kz — UI/UX Designer (Figma/Tilda) and Database (PostgreSQL)

## Run Locally

```bash
flutter pub get
flutter run
```

## Notes For Submission

- Do not commit `.env` files to Git.
- Hide API keys before publishing.
- Share Google Drive resources as view-only links.
- The screen recording must show the deployed project working end to end.
