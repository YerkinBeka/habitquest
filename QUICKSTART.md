# Quick Start Guide - HabitQuest Local Development

## Prerequisites

- Docker and Docker Compose installed
- Flutter SDK installed
- Git

## Step 1: Clone Repository

```bash
git clone https://github.com/YerkinBeka/habitquest.git
cd habitquest
```

## Step 2: Start Backend with Docker

From project root:

```bash
docker-compose up -d
```

This will:
- Start PostgreSQL database (automatically creates tables)
- Start FastAPI backend on http://localhost:8000
- Create user: `habitquest_user` with password `habitquest_password`

Verify backend is running:
```bash
curl http://localhost:8000/api/health
```

Should return:
```json
{"status": "ok", "service": "HabitQuest API"}
```

## Step 3: Start Flutter Frontend

In a new terminal:

```bash
flutter pub get
flutter run
```

Select your device (emulator or physical device).

## Step 4: Test the App

### Manual Testing

1. **Register:**
   - Email: test@example.com
   - Username: testuser
   - Password: test123

2. **Create Habit:**
   - Fill in habit title
   - Fill in category
   - Click "Create Habit"

3. **Verify Data:**
   - Check in backend database:
   ```bash
   docker exec habitquest_db psql -U habitquest_user -d habitquest -c "SELECT * FROM users;"
   docker exec habitquest_db psql -U habitquest_user -d habitquest -c "SELECT * FROM habits;"
   ```

### Curl Testing

```bash
# 1. Health check
curl http://localhost:8000/api/health

# 2. Register user
TOKEN=$(curl -X POST http://localhost:8000/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "email": "test@example.com",
    "username": "testuser",
    "password": "test123"
  }' | jq -r '.id')

# 3. Login and get token
TOKEN=$(curl -X POST http://localhost:8000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "test@example.com",
    "password": "test123"
  }' | jq -r '.access_token')

# 4. Create habit (using token from login)
curl -X POST http://localhost:8000/api/habits/ \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -d '{
    "title": "Morning run",
    "description": "30 min run",
    "category": "Fitness"
  }'

# 5. Get all habits
curl -H "Authorization: Bearer $TOKEN" \
  http://localhost:8000/api/habits/
```

## Step 5: Stop Development

```bash
# Stop containers
docker-compose down

# Remove database volumes (optional, clears data)
docker-compose down -v
```

## Useful Commands

### Backend Logs
```bash
docker-compose logs -f backend
```

### Database Shell
```bash
docker exec -it habitquest_db psql -U habitquest_user -d habitquest
```

### Restart Everything
```bash
docker-compose restart
```

### Rebuild Images (after changing requirements.txt)
```bash
docker-compose up -d --build
```

## File Structure Quick Reference

```
project_flutter_python_pm2/
├── lib/main.dart                    # Flutter app with API service
├── backend/
│   ├── app/
│   │   ├── main.py                 # FastAPI app
│   │   ├── core/
│   │   │   ├── config.py           # Settings
│   │   │   ├── auth.py             # JWT & hashing
│   │   │   ├── database.py         # SQLAlchemy
│   │   │   └── dependencies.py     # Auth middleware
│   │   ├── models/
│   │   │   ├── user.py
│   │   │   └── habit.py
│   │   ├── schemas/
│   │   │   ├── user.py
│   │   │   └── habit.py
│   │   └── api/routes/
│   │       ├── auth.py             # /api/auth/*
│   │       ├── habits.py            # /api/habits/*
│   │       └── health.py            # /api/health
│   ├── requirements.txt
│   └── .env
├── docker-compose.yml              # Local setup
├── Dockerfile                       # Backend image
├── DEPLOYMENT.md                    # Production guide
└── README.md                        # Project overview
```

## Troubleshooting

**Backend won't start:**
```bash
docker-compose logs backend
```

**Port 8000 already in use:**
```bash
docker-compose down
# Or use different port:
docker-compose up -d -p 8001:8000
```

**Can't connect from Flutter:**
- Change `ApiService.baseUrl` to actual backend URL
- Make sure backend container is running: `docker-compose ps`
- Check CORS: backend logs should show requests

**Database connection errors:**
```bash
docker-compose down -v  # Remove old data
docker-compose up -d    # Start fresh
```

## Next Steps After Testing

1. Create demo video (60 seconds)
2. Deploy backend to Render (see DEPLOYMENT.md)
3. Deploy frontend to Firebase (see DEPLOYMENT.md)
4. Fill submission form with deployed URLs
5. Upload resources to Google Drive

See [DEPLOYMENT.md](DEPLOYMENT.md) for production deployment guide.
