# HabitQuest

HabitQuest is a full-stack capstone project for habit tracking with gamification mechanics: points, streaks, and leaderboard competition.

## Problem Statement

Many users stop following habits because progress is hard to track and motivation drops over time. Classic trackers often feel repetitive.

## Solution

HabitQuest makes habit tracking more engaging by combining:
- daily habit completion
- points and streaks
- leaderboard-style progress
- profile statistics

## Tech Stack

- Frontend: Flutter (Dart)
- Backend: FastAPI (Python)
- Database: PostgreSQL
- Auth: JWT
- Deployment: Firebase Hosting (frontend), Render (backend)
- Local Dev: Docker Compose

## Repository And Live URLs

- GitHub: `https://github.com/YerkinBeka/habitquest`
- Frontend (deployed): `https://habits-app-82dbb.web.app`
- Backend (deployed): `https://habitquest-api-01.onrender.com`
- Health check: `https://habitquest-api-01.onrender.com/api/health`

## Main Features

- User authentication
- Habit creation and tracking
- Habit completion flow
- Streak and points system
- Leaderboard/statistics pages
- Profile page

## Project Structure

```text
project_flutter_python_pm2/
|-- lib/                      # Flutter frontend
|   |-- main.dart
|   |-- browser_notifications_stub.dart
|   `-- browser_notifications_web.dart
|-- backend/                  # FastAPI backend
|   |-- app/
|   |   |-- main.py
|   |   |-- core/
|   |   |-- models/
|   |   |-- schemas/
|   |   `-- api/routes/
|   `-- requirements.txt
|-- docker-compose.yml
|-- Dockerfile
|-- firebase.json
|-- render.yaml
`-- README.md
```

## Run Locally

### Backend (Docker)

```bash
docker-compose up -d
```

Backend local URL: `http://localhost:8000`

### Frontend (Flutter)

```bash
flutter pub get
flutter run
```

## Production Build Command

Use backend URL during web build:

```bash
flutter build web --dart-define=API_BASE_URL=https://habitquest-api-01.onrender.com
```

## Render Environment Variables

```env
DATABASE_URL=postgresql://...
SECRET_KEY=...
ENVIRONMENT=production
PROJECT_NAME=HabitQuest API
CORS_ORIGINS=["https://habits-app-82dbb.web.app","https://habits-app-82dbb.firebaseapp.com"]
```

## Submission Checklist

- Repository Git: `https://github.com/YerkinBeka/habitquest`
- Deployed project URL: `https://habits-app-82dbb.web.app`
- Resources URL (Google Drive, view-only): add your folder link
- Required 60-second demo video included in Google Drive

## Team Members

- Yerkinbek Bekasyl - 230103033 - Frontend (Flutter/Dart)
- Bolat Daniyar - 230103058 - Backend (Python/FastAPI)
- Mels Dinmuhamed - 250103066 - UI/UX and Database (PostgreSQL)
- Aibek Koken - 240103208 - Deployment and QA (Render/Firebase setup, integration testing)

## Notes

- Do not commit `.env` to GitHub.
- Keep API keys and secrets private.
- Render free plan may sleep after inactivity; first request can be delayed.
