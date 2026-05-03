# Complete Authentication & Registration Guide

## System Overview

HabitQuest now features a **professional 3-step registration process** with phone number verification and strong password validation.

### Features

✅ **Phone Number Verification**
- User enters phone: +7 (777) 777 77-77 format
- System generates 6-digit code
- Code visible on screen for testing (in production: sent via SMS)
- Code expires in 10 minutes

✅ **Strong Password Requirements**
- Minimum 5 characters
- Minimum 2 digits
- Minimum 1 special character ($, @, #, etc.)
- Real-time validation feedback

✅ **Complete Error Handling**
- Invalid phone format detection
- Duplicate account prevention
- Expired code detection
- Password mismatch detection
- Loading states and spinners

✅ **All Auth Flows**
- Registration (3-step process)
- Login (phone + password)
- Forgot Password (verification code + new password)

## Frontend Flow (Flutter)

### 1. Login Screen
```
LoginPage
├─ Phone Number Input (format: +7 (XXX) XXX XX-XX)
├─ Password Input (with show/hide toggle)
├─ Login Button
├─ Error Message Box (with icon)
├─ Forgot Password Link
└─ Create Account Link
```

**Endpoints Called:**
- `POST /api/auth/login` (phone + password)

### 2. Registration - Step 1 (Username)
```
RegisterStep1Page
├─ Progress Bar (1/3)
├─ Username Input
├─ Validation: 3+ chars, only [a-zA-Z0-9_-]
└─ Next Button
```

**No Backend Call**

### 3. Registration - Step 2 (Phone & Code)
```
RegisterStep2Page
├─ Progress Bar (2/3)
├─ Phone Number Input
├─ Send Code Button
├─ [After sending]
│  ├─ Code Display Box (for testing)
│  ├─ Code Input (max 6 digits)
│  ├─ Timer (expires in X:XX)
│  └─ Verify Code Button
```

**Endpoints Called:**
- `POST /api/auth/send-code?phone_number=...` (get code)
- Navigate to Step 3 on verification

### 4. Registration - Step 3 (Password)
```
RegisterStep3Page
├─ Progress Bar (3/3)
├─ Password Input
├─ Real-time Requirements Checklist
│  ├─ At least 5 characters ✓/✗
│  ├─ At least 2 digits ✓/✗
│  └─ At least 1 special char ✓/✗
└─ Create Account Button (enabled only when all met)
```

**Endpoints Called:**
- `POST /api/auth/register` (username + phone + password + code)

### 5. Forgot Password
```
ForgotPasswordPage
├─ Step 1: Enter Phone
│  └─ Send Reset Code Button
├─ Step 2: Enter Code & New Password
│  ├─ Code Display (for testing)
│  ├─ Code Input
│  ├─ Password Input
│  ├─ Requirements Checklist
│  └─ Reset Password Button
```

**Endpoints Called:**
- `POST /api/auth/forgot-password?phone_number=...` (get code)
- `POST /api/auth/reset-password` (code + new password)

## Backend Endpoints

### Authentication Endpoints

#### 1. Send Verification Code
```
POST /api/auth/send-code?phone_number=+7%20(777)%20777%2077-77

✅ 200 OK
{
  "phone_number": "+77777777777",
  "code": "123456",
  "message": "Code sent..."
}

❌ 400 BAD REQUEST
{
  "detail": "Phone must be in format +7 (XXX) XXX XX-XX"
}

❌ 400 BAD REQUEST
{
  "detail": "Phone number already registered"
}
```

#### 2. Register User
```
POST /api/auth/register

{
  "username": "john_doe",
  "phone_number": "+7 (777) 777 77-77",
  "password": "MyPass$12",
  "code": "123456"
}

✅ 200 OK
{
  "id": 1,
  "username": "john_doe",
  "phone_number": "+77777777777",
  "is_verified": true,
  "points": 0
}

❌ 400 BAD REQUEST - Username
{
  "detail": "Username must be at least 3 characters"
}

❌ 400 BAD REQUEST - Password
{
  "detail": "Password must contain at least 2 digits"
}

❌ 401 UNAUTHORIZED - Code
{
  "detail": "Invalid verification code"
}
```

#### 3. Login
```
POST /api/auth/login

{
  "phone_number": "+7 (777) 777 77-77",
  "password": "MyPass$12"
}

✅ 200 OK
{
  "access_token": "eyJ0eXAiOiJKV1QiLCJhbGc...",
  "token_type": "bearer",
  "user": {
    "id": 1,
    "username": "john_doe",
    "phone_number": "+77777777777",
    "is_verified": true,
    "points": 0
  }
}

❌ 401 UNAUTHORIZED
{
  "detail": "Invalid phone or password"
}
```

#### 4. Forgot Password (Send Code)
```
POST /api/auth/forgot-password?phone_number=+7%20(777)%20777%2077-77

✅ 200 OK
{
  "phone_number": "+77777777777",
  "code": "654321",
  "message": "Code sent..."
}

❌ 404 NOT FOUND
{
  "detail": "User not found with this phone number"
}
```

#### 5. Reset Password
```
POST /api/auth/reset-password

{
  "phone_number": "+7 (777) 777 77-77",
  "code": "654321",
  "new_password": "NewPass$99"
}

✅ 200 OK
{
  "message": "Password reset successfully"
}

❌ 401 UNAUTHORIZED
{
  "detail": "Invalid reset code"
}

❌ 400 BAD REQUEST
{
  "detail": "Password must contain at least 1 special character"
}
```

## Database Models

### User Table
```sql
CREATE TABLE users (
  id SERIAL PRIMARY KEY,
  username VARCHAR UNIQUE NOT NULL,
  phone_number VARCHAR UNIQUE NOT NULL,
  hashed_password VARCHAR NOT NULL,
  is_verified BOOLEAN DEFAULT FALSE,
  points INTEGER DEFAULT 0,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);
```

### VerificationCode Table (temporary)
```sql
CREATE TABLE verification_codes (
  id SERIAL PRIMARY KEY,
  phone_number VARCHAR UNIQUE NOT NULL,
  code VARCHAR NOT NULL,
  created_at TIMESTAMP DEFAULT NOW(),
  expires_at TIMESTAMP NOT NULL
);
```

## Testing Guide

### With Flutter App

1. **Start Backend**
   ```bash
   docker-compose up -d
   ```

2. **Run Flutter App**
   ```bash
   flutter run
   ```

3. **Test Registration**
   - Click "Create Account"
   - Step 1: Enter username (e.g., "john_doe")
   - Step 2: Enter phone (+7 (777) 777 77-77)
   - Copy code from screen
   - Enter code
   - Step 3: Enter password meeting requirements (e.g., "MyPass$12")
   - Click "Create Account"

4. **Test Login**
   - Enter phone: +7 (777) 777 77-77
   - Enter password: MyPass$12
   - Click "Login"

5. **Test Forgot Password**
   - Click "Forgot Password?"
   - Enter registered phone
   - Copy code from screen
   - Enter code
   - Enter new password
   - Click "Reset Password"

### With Curl

```bash
# 1. Get verification code
PHONE="+7 (777) 777 77-77"
RESPONSE=$(curl -s -X POST "http://localhost:8000/api/auth/send-code?phone_number=$(echo $PHONE | jq -sRr @uri)")
CODE=$(echo $RESPONSE | jq -r '.code')
echo "Code: $CODE"

# 2. Register
curl -X POST http://localhost:8000/api/auth/register \
  -H "Content-Type: application/json" \
  -d "{
    \"username\": \"testuser\",
    \"phone_number\": \"$PHONE\",
    \"password\": \"MyPass\$12\",
    \"code\": \"$CODE\"
  }"

# 3. Login
TOKEN_RESPONSE=$(curl -s -X POST http://localhost:8000/api/auth/login \
  -H "Content-Type: application/json" \
  -d "{
    \"phone_number\": \"$PHONE\",
    \"password\": \"MyPass\$12\"
  }")
TOKEN=$(echo $TOKEN_RESPONSE | jq -r '.access_token')
echo "Token: $TOKEN"

# 4. Test protected endpoint (habits)
curl -H "Authorization: Bearer $TOKEN" \
  http://localhost:8000/api/habits/
```

### With Postman

1. Create new POST request
2. URL: `http://localhost:8000/api/auth/send-code?phone_number=%2B7%20(777)%20777%2077-77`
3. Send and copy code from response
4. Create new POST request for `/api/auth/register`
5. Body tab → raw → JSON:
   ```json
   {
     "username": "testuser",
     "phone_number": "+7 (777) 777 77-77",
     "password": "MyPass$12",
     "code": "123456"
   }
   ```
6. Send and copy `access_token`
7. Create new POST request for `/api/auth/login` and get real token
8. Add token to Bearer token field for protected endpoints

## Security Notes

⚠️ **For Production:**

1. **SMS Gateway Integration**
   - Replace `verification_codes_demo` with real SMS service
   - Use Twilio, AWS SNS, or similar
   - Don't show code in response

2. **Secret Key**
   - Set strong `SECRET_KEY` in `.env`
   - Use 32+ random characters
   - Never commit actual keys to repo

3. **HTTPS Only**
   - All endpoints must use HTTPS
   - Render and Firebase handle this automatically

4. **Rate Limiting**
   - Add rate limit to `/send-code` endpoint
   - Prevent brute force attacks

5. **Phone Validation**
   - Verify phone is real (optional: check carrier)
   - Prevent placeholder numbers

6. **JWT Token Expiry**
   - Currently 30 minutes (configurable)
   - Implement refresh token flow

## Troubleshooting

### "Phone already registered"
- Use different phone number
- Or delete user from database

### "Invalid verification code"
- Code expires after 10 minutes
- Get new code by clicking "Send Code" again
- Check copy-paste accuracy

### "Password must contain..."
- Check requirements checklist
- Password example: `MyPass$12`
  - ✓ 5+ chars ("MyPass$12")
  - ✓ 2 digits ("1" and "2")
  - ✓ 1 special ($)

### Backend not responding
- Check Docker: `docker-compose ps`
- Check logs: `docker-compose logs backend`
- Ensure port 8000 is free

### Flutter app crashes
- Check console for errors
- Verify backend URL in ApiService
- Ensure backend is running on correct port

## Next Steps

- Add phone verification with SMS gateway
- Add email confirmation option
- Add social login (Google, Apple)
- Add 2FA (two-factor authentication)
- Add session management
- Add logout endpoint
