# Admin Testing Guide & Host Approval Workflow

## 🔐 ADMIN LOGIN CREDENTIALS
```
Username: admin
Password: Admin@123
```

## 📋 HOW TO TEST THE SYSTEM

### 1️⃣ Login as Admin
1. Go to: http://127.0.0.1:5000/login
2. Enter username: `admin`
3. Enter password: `Admin@123`
4. You'll be redirected to Admin Dashboard

---

### 2️⃣ Create a New Host Account (Admin Only)

**Steps:**
1. In Admin Dashboard, click **"Users"** in the navigation
2. Click **"Add New User"** button
3. Fill in the form:
   - Username: `testhost1`
   - Password: `TestHost@123` (must be 8+ chars, uppercase, lowercase, numbers)
   - First Name: `Test`
   - Last Name: `Host`
   - Email: `testhost@example.com`
   - Phone: `+1234567890`
   - Age: `30`
   - **Role: Select "Host"** ⭐ (This is the key!)
   - Address: `123 Hotel Street`
4. Click **"Create User"**

**What Happens:**
✅ New host user is created in the database
✅ Host profile record is automatically created
✅ **AUTOMATIC NOTIFICATION** is sent to the new host with message:
   > "Welcome Test! Your host account has been approved by the administrator. 
   > You can now add hotels and rooms to the platform. Please log in and start managing your properties."

---

### 3️⃣ Test Host Login & Notification

**Steps:**
1. Logout from admin account
2. Login as the new host:
   - Username: `testhost1`
   - Password: `TestHost@123`
3. After login, click the **Notifications bell icon** (top right)
4. You should see the welcome notification from admin

---

### 4️⃣ Host Can Now Add Hotels

**Steps (as host):**
1. In Host Dashboard, click **"Add Hotel"**
2. Fill in hotel details:
   - Hotel Name: `Test Paradise Hotel`
   - City: `Mumbai`
   - Address: `456 Beach Road, Mumbai`
   - Upload hotel image
   - Description: `Luxury beachfront hotel`
3. Click **"Add Hotel"**
4. Then add rooms to that hotel
5. Hotel will appear in search results for guests

---

## 🔒 SECURITY FEATURES IMPLEMENTED

### Feature 1: Host Registration Restricted
- ❌ **Public users CANNOT register as hosts**
- ✅ Only admins can create host accounts
- ✅ Public registration form only allows "Guest" role
- ✅ Backend validation prevents bypass attempts

### Feature 2: Automatic Notifications
- ✅ When admin creates host → Host gets welcome notification
- ✅ When admin creates guest → Guest gets welcome notification
- ✅ Notifications appear in the bell icon (top right)

### Feature 3: Password Security
- ✅ All passwords are hashed (bcrypt/scrypt)
- ✅ Password strength validation (8+ chars, upper/lower/numbers)
- ✅ Works for both public registration and admin user creation

---

## 📊 WORKFLOW DIAGRAM

```
┌─────────────────────────────────────────────────────────────┐
│                    HOST APPROVAL WORKFLOW                    │
└─────────────────────────────────────────────────────────────┘

1. Someone wants to be a host
           │
           ▼
2. Contact Administrator (email/phone)
           │
           ▼
3. Admin logs into Admin Panel
           │
           ▼
4. Admin → Users → Add New User
           │
           ▼
5. Admin fills form & selects Role: "Host"
           │
           ▼
6. System creates host account + sends notification
           │
           ▼
7. New host receives email/checks notifications
           │
           ▼
8. Host logs in with credentials provided by admin
           │
           ▼
9. Host adds hotels and rooms
           │
           ▼
10. Hotels appear in public search results
```

---

## 🎯 TESTING CHECKLIST

- [ ] Login as admin with `admin` / `Admin@123`
- [ ] Navigate to Users → Add New User
- [ ] Create a test host account
- [ ] Verify success message appears
- [ ] Logout from admin
- [ ] Login as the new host
- [ ] Check notifications bell - should have 1 notification
- [ ] Read the welcome message
- [ ] Try to add a hotel (should work)
- [ ] Logout from host
- [ ] Try to register a new public user as "host" (should be blocked)
- [ ] Verify only "Guest" option appears in public registration

---

## 🔧 TROUBLESHOOTING

**If admin password doesn't work:**
```bash
cd hotel_booking_system-main\hotelm
python reset_admin_password.py
```

**If host doesn't receive notification:**
- Check if notifications table has the entry
- Check if host user_id matches the notification user_id
- Verify host is logged in to see the notification

**If host can't add hotels:**
- Verify host_id exists in `host` table
- Check if host role is correctly set in `users` table

---

## 📝 NOTES

1. **Host accounts are privileged** - only admins can create them
2. **Guests can self-register** - no admin approval needed
3. **All passwords are securely hashed** - even admin can't see plaintext
4. **Notifications are automatic** - no manual step needed
5. **System logs all actions** - check Flask logs for audit trail

---

## 🎉 NEXT STEPS FOR PRODUCTION

1. Set up email notifications instead of in-app only
2. Add host verification documents (ID, business license)
3. Implement host approval workflow with pending status
4. Add admin review/approval before host can publish hotels
5. Create host onboarding tutorial/documentation

---

**Created:** November 25, 2025
**System:** Hotel Management System
**Security Level:** Enhanced with RLS, Password Hashing, Admin-only Host Creation
