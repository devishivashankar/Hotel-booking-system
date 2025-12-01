# 🏨 How to Add Hotels to Your Database - Complete Guide

## 📋 Overview
There are **3 ways** to add hotels to your database:

1. **Through Web Interface (Host Dashboard)** - Recommended ✅
2. **Through Admin Panel** - For system administrators
3. **Direct SQL Insert** - For testing/development

---

## ✅ METHOD 1: Through Web Interface (Host Dashboard)

### Prerequisites:
- You need a **Host account** (not Guest)
- Host accounts can only be created by Admin

### Step-by-Step Process:

#### **STEP 1: Create a Host Account (Admin Only)**
1. Login as admin:
   - URL: http://127.0.0.1:5000/login
   - Username: `admin`
   - Password: `Admin@123`

2. Go to **Users** → **Add New User**

3. Fill in the form:
   ```
   Username:   myhotel1
   Password:   MyHotel@123
   First Name: John
   Last Name:  Doe
   Email:      john@myhotel.com
   Phone:      +1234567890
   Age:        35
   Role:       Host ⭐ (IMPORTANT!)
   ```

4. Click **"Create User"**
5. Logout from admin account

---

#### **STEP 2: Login as Host**
1. Go to: http://127.0.0.1:5000/login
2. Login with the host credentials you created:
   - Username: `myhotel1`
   - Password: `MyHotel@123`
3. You'll be redirected to **Host Dashboard**

---

#### **STEP 3: Add Your Hotel**
1. In Host Dashboard, click **"Add Hotel"** button (or go to `/add-hotel`)

2. Fill in the hotel details form:
   ```
   Hotel Name:        Grand Plaza Hotel
   Address:           123 Beach Road, Marine Drive
   City:              Mumbai
   State:             Maharashtra
   ZIP Code:          400001
   Phone Number:      +91-22-12345678
   Email:             info@grandplaza.com
   ```

3. Click **"Add Hotel"** button

4. ✅ Success! Your hotel is now in the database

---

#### **STEP 4: Add Rooms to Your Hotel**
After adding a hotel, you need to add rooms:

1. In Host Dashboard, find your hotel
2. Click **"Add Rooms"** or **"Manage Rooms"**

3. Fill in room details:
   ```
   Room Number:       101
   Room Type:         Deluxe
   Price per Night:   5000
   Capacity:          2 persons
   Description:       Spacious room with ocean view
   ```

4. Upload room images (optional)
5. Click **"Add Room"**

6. Repeat for multiple rooms (101, 102, 103, etc.)

---

#### **STEP 5: Verify Hotel is Live**
1. Logout from host account
2. Login as a **guest** (or any user)
3. Go to **Search Hotels**
4. Search for city: **Mumbai**
5. Your hotel should appear in search results! 🎉

---

## 🔧 METHOD 2: Through Admin Panel

Admin can also add hotels on behalf of hosts:

### Route: `/admin/add-hotel`

1. Login as admin
2. Go to **Hotels** → **Add Hotel**
3. Select the **Host** from dropdown
4. Fill in hotel details
5. Submit

**Note:** Check if this route exists in your system. If not, hosts must add their own hotels.

---

## 💻 METHOD 3: Direct SQL Insert (For Testing)

If you want to quickly add test data directly to the database:

### Step 1: Find a Host ID
```sql
-- Get list of hosts
SELECT h.host_id, u.user_name, u.first_name, u.last_name 
FROM host h
JOIN users u ON h.user_id = u.user_id;
```

Example output:
```
host_id | user_name | first_name | last_name
--------|-----------|------------|----------
   1    | host1     | Demo       | Host
   2    | myhotel1  | John       | Doe
```

### Step 2: Insert Hotel
```sql
-- Insert a new hotel for host_id = 2
INSERT INTO hotel (
    host_id, 
    name, 
    address, 
    city, 
    state, 
    phone_number, 
    email, 
    zip_code
) VALUES (
    2,                              -- host_id (from Step 1)
    'Taj Mahal Palace',             -- hotel name
    'Apollo Bunder, Colaba',        -- address
    'Mumbai',                       -- city
    'Maharashtra',                  -- state
    '+91-22-66653366',              -- phone
    'taj.mumbai@tajhotels.com',    -- email
    '400001'                        -- zip code
);
```

### Step 3: Get Hotel ID
```sql
-- Find the hotel_id of the hotel you just created
SELECT hotel_id, name, city FROM hotel WHERE name = 'Taj Mahal Palace';
```

Example output:
```
hotel_id | name              | city
---------|-------------------|--------
   15    | Taj Mahal Palace  | Mumbai
```

### Step 4: Add Rooms to the Hotel
```sql
-- Add rooms to hotel_id = 15
INSERT INTO rooms (hotel_id, room_number, room_type, price, capacity)
VALUES 
    (15, 101, 'Deluxe',        8000, 2),
    (15, 102, 'Deluxe',        8000, 2),
    (15, 201, 'Suite',        15000, 4),
    (15, 202, 'Suite',        15000, 4),
    (15, 301, 'Presidential', 25000, 6);
```

### Step 5: Verify Data
```sql
-- Check if hotel and rooms were added
SELECT h.name as hotel_name, h.city, 
       r.room_number, r.room_type, r.price
FROM hotel h
LEFT JOIN rooms r ON h.hotel_id = r.hotel_id
WHERE h.hotel_id = 15
ORDER BY r.room_number;
```

---

## 🗂️ Database Schema Reference

### **hotel** table structure:
```sql
hotel_id        SERIAL PRIMARY KEY
host_id         INTEGER (references host.host_id)
name            VARCHAR(100) NOT NULL
address         TEXT
city            VARCHAR(100)
state           VARCHAR(100)
phone_number    VARCHAR(20)
email           VARCHAR(100)
zip_code        VARCHAR(10)
created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP
```

### **rooms** table structure:
```sql
room_id         SERIAL PRIMARY KEY
hotel_id        INTEGER (references hotel.hotel_id)
room_number     INTEGER NOT NULL
room_type       VARCHAR(50)
price           DECIMAL(10, 2)
capacity        INTEGER
description     TEXT
images          TEXT[] (array of image paths)
available       BOOLEAN DEFAULT TRUE
```

---

## 🎯 Quick Test Workflow

Want to test quickly? Follow this 5-minute setup:

```bash
# 1. Reset admin password (if needed)
cd hotel_booking_system-main\hotelm
python reset_admin_password.py

# 2. Start Flask app
python app.py
```

Then:
1. ✅ Login as admin → Create host account (`testhost1`)
2. ✅ Logout → Login as host (`testhost1`)
3. ✅ Add Hotel → Fill form → Submit
4. ✅ Add Rooms → Fill form → Submit
5. ✅ Logout → Login as guest → Search → See your hotel!

---

## 🔍 Troubleshooting

### Issue: "Please log in as a host" error
**Solution:** You're logged in as Guest or Admin. Only Host accounts can add hotels.

### Issue: Hotel added but doesn't appear in search
**Possible causes:**
1. No rooms added yet (guests search for available rooms)
2. All rooms marked as unavailable
3. City name mismatch (check spelling)

**Fix:**
```sql
-- Check if hotel has rooms
SELECT h.name, COUNT(r.room_id) as room_count
FROM hotel h
LEFT JOIN rooms r ON h.hotel_id = r.hotel_id
GROUP BY h.hotel_id, h.name;

-- If room_count = 0, add rooms through web interface or SQL
```

### Issue: Can't upload room images
**Solution:** Check folder permissions for `static/uploads/rooms/`

---

## 📊 Current Hotels in Your Database

To see all existing hotels:

```sql
SELECT 
    h.hotel_id,
    h.name as hotel_name,
    h.city,
    u.user_name as host_username,
    COUNT(r.room_id) as total_rooms
FROM hotel h
JOIN host ho ON h.host_id = ho.host_id
JOIN users u ON ho.user_id = u.user_id
LEFT JOIN rooms r ON h.hotel_id = r.hotel_id
GROUP BY h.hotel_id, h.name, h.city, u.user_name
ORDER BY h.hotel_id;
```

---

## 🎉 Summary

**Recommended Method:** Use the web interface!
1. Admin creates host account
2. Host logs in
3. Host adds hotel through "Add Hotel" form
4. Host adds rooms through "Add Rooms" form
5. Hotel appears in guest search results

**Why this is best:**
- ✅ Proper validation
- ✅ File upload support (images)
- ✅ User-friendly interface
- ✅ Audit trail (who added what)
- ✅ No SQL knowledge needed

---

**Need Help?**
- Check Flask logs in terminal for errors
- Verify host_id exists in `host` table
- Ensure database connection is working
- Check if tables have correct permissions

**Created:** November 25, 2025  
**System:** Hotel Management System
