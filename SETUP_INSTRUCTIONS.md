# 🚀 Hotel Management System - Transfer & Setup Guide

## 📦 WHAT TO TRANSFER

### ✅ ESSENTIAL FILES (Must Transfer)
```
hotelm/
├── app.py                          ⭐ Main Flask application
├── database.sql                    ⭐ Complete database schema
├── requirements.txt                ⭐ Python dependencies
├── templates/                      ⭐ All HTML templates
├── static/                         ⭐ CSS, images, uploads
│   ├── css/
│   │   ├── style.css
│   │   └── dashboard.css
│   ├── img/
│   └── uploads/
│       └── rooms/
├── seeds/                          📊 Sample data (optional)
│   ├── dream_hotels_seed.sql
│   └── auto_confirm_on_payment.sql
├── scripts/                        🔧 Utility scripts (optional)
│   └── rebuild_db.ps1
├── ADMIN_TESTING_GUIDE.md          📖 Admin guide
├── HOW_TO_ADD_HOTELS.md            📖 Hotel setup guide
└── ERD.png                         📊 Database diagram
```

### ❌ FILES TO DELETE (Temporary/Testing Scripts)
```
hotelm/
├── check_password.py               ❌ Testing only
├── get_admin_info.py               ❌ Testing only
├── reset_admin_password.py         ❌ Security risk (has hardcoded password)
├── reset_rahul_password.py         ❌ Personal file
├── migrate_passwords.py            ❌ One-time migration (already done)
├── apply_rls.py                    ❌ One-time setup (already done)
├── test_rls.py                     ❌ Testing only
├── create_missing_view.py          ❌ One-time fix (already done)
└── __pycache__/                    ❌ Python cache (auto-generated)
```

---

## 📋 STEP-BY-STEP TRANSFER PROCESS

### **Step 1: Clean Up Your Project**

Run these commands to delete unnecessary files:

```powershell
# Navigate to project folder
cd C:\Users\rahul\OneDrive\Documents\hotel_booking_system-main\hotel_booking_system-main\hotelm

# Delete testing scripts
Remove-Item check_password.py -Force
Remove-Item get_admin_info.py -Force
Remove-Item reset_admin_password.py -Force
Remove-Item reset_rahul_password.py -Force
Remove-Item migrate_passwords.py -Force
Remove-Item apply_rls.py -Force
Remove-Item test_rls.py -Force
Remove-Item create_missing_view.py -Force

# Delete Python cache
Remove-Item -Recurse -Force __pycache__

# Delete .pyc files if any
Remove-Item *.pyc -Force -ErrorAction SilentlyContinue
```

---

### **Step 2: Export Database**

```powershell
# Export your database with all data
pg_dump -U hotel_app -d hotel -h localhost > hotel_backup.sql

# Or export with postgres superuser
pg_dump -U postgres -d hotel -h localhost > hotel_backup.sql
```

**Save this file:** `hotel_backup.sql` (contains all your data)

---

### **Step 3: Create a README for Your Friend**

Create `SETUP_INSTRUCTIONS.md` with setup steps (see below).

---

### **Step 4: Package for Transfer**

**Option A: ZIP File (Recommended)**
```powershell
# Create a zip file of the entire project
Compress-Archive -Path "C:\Users\rahul\OneDrive\Documents\hotel_booking_system-main\hotel_booking_system-main\hotelm" -DestinationPath "C:\Users\rahul\Desktop\hotel_management_system.zip"
```

**Option B: GitHub Repository**
```bash
# Initialize git repo
cd hotelm
git init
git add .
git commit -m "Hotel Management System - Complete"

# Push to GitHub
git remote add origin <your-github-repo-url>
git push -u origin main
```

**Option C: USB Drive / Cloud Storage**
- Copy the entire `hotelm` folder to USB drive or upload to Google Drive/OneDrive
- Include the `hotel_backup.sql` file

---

## 🔧 SETUP ON FRIEND'S LAPTOP

### **Prerequisites to Install:**

1. **Python 3.11+**
   - Download: https://www.python.org/downloads/
   - Check: `python --version`

2. **PostgreSQL 16+**
   - Download: https://www.postgresql.org/download/
   - Remember the postgres password during installation!

3. **Git (Optional)**
   - Download: https://git-scm.com/downloads

---

### **Setup Steps on New Laptop:**

#### **1. Extract Project Files**
```powershell
# Extract ZIP to desired location
# Example: C:\Projects\hotel_management_system
```

#### **2. Install Python Dependencies**
```powershell
cd C:\Projects\hotel_management_system

# Create virtual environment
python -m venv venv

# Activate virtual environment
.\venv\Scripts\Activate.ps1

# Install dependencies
pip install -r requirements.txt
```

#### **3. Setup PostgreSQL Database**

```powershell
# Open PowerShell as Administrator

# Switch to postgres user
psql -U postgres

# In PostgreSQL shell:
```

```sql
-- Create database
CREATE DATABASE hotel;

-- Create application user
CREATE USER hotel_app WITH PASSWORD 'strong_password';

-- Grant privileges
GRANT ALL PRIVILEGES ON DATABASE hotel TO hotel_app;

-- Connect to hotel database
\c hotel

-- Grant schema privileges
GRANT ALL ON SCHEMA public TO hotel_app;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO hotel_app;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO hotel_app;

-- Exit psql
\q
```

#### **4. Import Database Schema & Data**

**Option A: Using database.sql (fresh start)**
```powershell
# Import schema only
psql -U hotel_app -d hotel -h localhost -f database.sql

# Import seed data (optional)
psql -U hotel_app -d hotel -h localhost -f seeds/dream_hotels_seed.sql
```

**Option B: Using hotel_backup.sql (with your data)**
```powershell
# Import complete database backup
psql -U hotel_app -d hotel -h localhost -f hotel_backup.sql
```

#### **5. Update Database Connection (if needed)**

Edit `app.py` line ~33:
```python
DB_CONFIG = {
    'dbname': 'hotel',
    'user': 'hotel_app',
    'password': 'strong_password',  # Change if different
    'host': 'localhost'
}
```

#### **6. Run the Application**

```powershell
# Make sure virtual environment is active
.\venv\Scripts\Activate.ps1

# Run Flask app
python app.py
```

#### **7. Access the System**

Open browser: `http://127.0.0.1:5000`

**Default Login Credentials:**
- **Admin:** 
  - Username: `admin`
  - Password: `Admin@123`
- **Guest:**
  - Username: `rahul`
  - Password: `Rahul@123`

---

## 🔒 SECURITY NOTES

### **Important: Update Passwords After Transfer!**

Once your friend has the system running, they should:

1. **Change Admin Password:**
   - Login as admin → Profile → Change Password

2. **Update Database Password:**
   - Change `hotel_app` password in PostgreSQL
   - Update `app.py` with new password

3. **Change Flask Secret Key:**
   Edit `app.py` line ~18:
   ```python
   app.secret_key = 'your-new-secret-key-here-make-it-random'
   ```

---

## 📊 PROJECT STRUCTURE AFTER CLEANUP

```
hotel_management_system/
│
├── app.py                          # Main application
├── database.sql                    # Database schema
├── requirements.txt                # Python packages
├── ADMIN_TESTING_GUIDE.md          # Admin documentation
├── HOW_TO_ADD_HOTELS.md            # Hotel setup guide
├── SETUP_INSTRUCTIONS.md           # This file
├── ERD.png                         # Database diagram
│
├── templates/                      # HTML templates (37 files)
│   ├── base.html
│   ├── login.html
│   ├── register.html
│   ├── guest_dashboard.html
│   ├── host_dashboard.html
│   ├── admin_dashboard.html
│   └── ... (other templates)
│
├── static/                         # Static assets
│   ├── css/
│   │   ├── style.css
│   │   └── dashboard.css
│   ├── img/
│   └── uploads/
│       └── rooms/                  # Room images
│
├── seeds/                          # Sample data (optional)
│   ├── dream_hotels_seed.sql
│   └── auto_confirm_on_payment.sql
│
└── scripts/                        # Utility scripts (optional)
    └── rebuild_db.ps1
```

**Total Size:** ~5-10 MB (without uploads)

---

## 🧪 TESTING CHECKLIST

After setup on new laptop, verify:

- [ ] Flask app starts without errors
- [ ] Can access homepage (http://127.0.0.1:5000)
- [ ] Can login as admin
- [ ] Can login as guest
- [ ] Can register new users
- [ ] Database connection works
- [ ] All pages load correctly
- [ ] Search functionality works
- [ ] Booking system works
- [ ] Admin panel accessible

---

## 🆘 TROUBLESHOOTING

### Issue: "psycopg2 not found"
```powershell
pip install psycopg2-binary
```

### Issue: "Database connection error"
- Check PostgreSQL is running
- Verify database name, username, password in app.py
- Check `pg_hba.conf` allows local connections

### Issue: "Template not found"
- Ensure templates/ folder is in same directory as app.py
- Check file paths are correct

### Issue: "Port 5000 already in use"
- Change port in app.py: `app.run(debug=True, port=5001)`

---

## 📞 SUPPORT

If your friend encounters issues:
1. Check Flask terminal output for errors
2. Verify PostgreSQL logs
3. Review `ADMIN_TESTING_GUIDE.md`
4. Review `HOW_TO_ADD_HOTELS.md`

---

## 🎉 FEATURES INCLUDED

✅ Role-based authentication (Guest/Host/Admin)
✅ Password hashing with bcrypt
✅ Row-Level Security (RLS) for data isolation
✅ Hotel & room management
✅ Booking system with payment tracking
✅ Review & rating system
✅ Cancellation with refunds
✅ Discount/promo codes
✅ Analytics dashboards with Chart.js
✅ Notification system
✅ Responsive Bootstrap UI

---

**Created:** November 25, 2025
**Version:** 1.0 (Production Ready)
**Database:** PostgreSQL 18
**Framework:** Flask 3.x
**Python:** 3.11+
