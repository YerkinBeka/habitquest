# Deployment Guide - HabitQuest

## Overview

HabitQuest will be deployed to three separate services:
1. **Frontend (Flutter Web)** → Firebase Hosting
2. **Backend (FastAPI)** → Render
3. **Database (PostgreSQL)** → Render Postgres or ElephantSQL

## Prerequisites

- GitHub account (repo already exists: https://github.com/YerkinBeka/habitquest)
- Firebase project (free tier)
- Render account (free tier)
- ElephantSQL or Render Postgres (free tier, optional)

## Step 1: Backend Deployment (Render)

### 1.1 Prepare Backend

1. Push all code to GitHub repository
2. Create `.env` file in `backend/` with:
```
DATABASE_URL=postgresql://user:password@host:5432/habitquest
SECRET_KEY=your-production-secret-key-min-32-chars
ENVIRONMENT=production
PROJECT_NAME=HabitQuest API
```

### 1.2 Deploy to Render

1. Go to https://render.com and sign up (free tier)
2. Create new "Web Service"
3. Connect GitHub repository (select habitquest)
4. Configure service:
   - **Name:** habitquest-api
   - **Environment:** Python 3
   - **Build Command:** `pip install -r backend/requirements.txt`
   - **Start Command:** `uvicorn app.main:app --host 0.0.0.0 --port $PORT`
   - **Root Directory:** `backend`

5. Add environment variables:
   - `DATABASE_URL` - PostgreSQL connection string
   - `SECRET_KEY` - Strong random 32+ char string
   - `ENVIRONMENT` - "production"

6. Deploy! (wait 5-10 minutes for build)

7. Note the URL like: `https://habitquest-api-xxxxx.onrender.com`

### 1.3 Database Option 1: Render Postgres

1. In Render dashboard, create new PostgreSQL database
2. Use connection string from Render dashboard
3. Set `DATABASE_URL` in backend environment variables

### 1.3 Database Option 2: ElephantSQL (Alternative)

1. Go to https://www.elephantsql.com and sign up (free tier)
2. Create new database instance (Tiny Turtle free tier)
3. Copy connection string from dashboard
4. Set `DATABASE_URL` in Render backend environment variables

## Step 2: Frontend Deployment (Firebase)

### 2.1 Prepare Flutter Web Build

1. Ensure Firebase CLI is installed:
```bash
npm install -g firebase-tools
```

2. Login to Firebase:
```bash
firebase login
```

3. Initialize Firebase in project (if not done):
```bash
firebase init hosting
```

4. Build Flutter web with your public backend URL:
```bash
flutter build web --dart-define=API_BASE_URL=https://habitquest-api-xxxxx.onrender.com
```

This creates `build/web/` directory with all assets.

### 2.2 Deploy to Firebase

1. Deploy to Firebase Hosting:
```bash
firebase deploy --only hosting
```

2. Firebase will output your public URL like: `https://habitquest-xxxxx.web.app`

## Step 3: Rebuild and Redeploy Frontend

```bash
flutter build web --dart-define=API_BASE_URL=https://habitquest-api-xxxxx.onrender.com
firebase deploy --only hosting
```

## Step 4: Update CORS Settings for Production

Set `CORS_ORIGINS` in backend environment variables:

```env
CORS_ORIGINS=https://habitquest-xxxxx.web.app,https://habitquest-xxxxx.firebaseapp.com
```

Then redeploy backend to Render.

## Step 5: Test Deployment

### Test Backend Health
```bash
curl https://habitquest-api-xxxxx.onrender.com/api/health
```

Expected response:
```json
{"status": "ok", "service": "HabitQuest API"}
```

### Test Registration (in Postman or curl)
```bash
curl -X POST https://habitquest-api-xxxxx.onrender.com/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "email": "test@example.com",
    "username": "testuser",
    "password": "testpass123"
  }'
```

### Test Frontend
Open `https://habitquest-xxxxx.web.app` in browser and try:
- Register new user
- Login
- Create habit
- See data saved in database

## Step 6: Fill Submission Form

Form: https://forms.gle/9tHio9AUjhwxvTzf6

Required fields:
- **Repository:** https://github.com/YerkinBeka/habitquest
- **Deployed URL:** https://habitquest-xxxxx.web.app
- **Resources URL:** [Google Drive folder link - set up as view-only]

## Troubleshooting

### Backend won't start on Render
- Check logs: Render dashboard → habitquest-api → Logs
- Verify `DATABASE_URL` is correct
- Ensure `SECRET_KEY` is set
- Check that `backend/requirements.txt` is present

### Frontend can't reach backend
- Check `CORS_ORIGINS` in backend environment variables
- Verify frontend is built with the correct `API_BASE_URL`
- Check browser console for CORS errors

### Database connection fails
- Verify connection string is correct
- Check database credentials
- Ensure database is running on Render or ElephantSQL
- Test connection with PostgreSQL client: `psql connection_string`

### Render backend keeps sleeping
- Render free tier puts services to sleep after 15 min inactivity
- Upgrade to paid tier for 24/7 uptime
- Or use alternative hosting (Railway, Fly.io)

## Optional: Local Testing Before Deployment

Test entire stack locally with Docker:

```bash
# From project root
docker-compose up -d

# Backend will be at http://localhost:8000
# PostgreSQL at localhost:5432

# Test with curl
curl http://localhost:8000/api/health
```

## Important Notes

⚠️ **Production Security:**
- Change `SECRET_KEY` to a strong random string (32+ chars)
- Update CORS to only allow your frontend domain
- Use environment variables for all secrets
- Set `ENVIRONMENT=production`
- Consider adding rate limiting
- Add HTTPS (handled by Render and Firebase)

⏰ **Submission Deadline:** May 3, 2026, 13:00 Almaty time

📹 **Demo Video:** Create 60-second video showing:
1. User registration
2. Creating a habit
3. Marking habit as complete
4. Seeing points increase
5. Saving to database

Upload to Google Drive folder (link in form).
