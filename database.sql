-- Hotel Booking System - Clean PostgreSQL schema and seed
-- Self-contained, idempotent script to rebuild the DB used by hotelm/app.py

BEGIN;

-- 0) Drop views/triggers first (safe re-run)
DROP VIEW IF EXISTS v_system_stats CASCADE;
DROP VIEW IF EXISTS v_recent_bookings CASCADE;
DROP VIEW IF EXISTS v_rooms_with_booking_counts CASCADE;
DROP VIEW IF EXISTS v_guest_upcoming_travels CASCADE;
DROP VIEW IF EXISTS v_guest_travel_history CASCADE;
DROP VIEW IF EXISTS v_guest_cancellation_history CASCADE;

-- 1) Drop tables (order doesn't matter with CASCADE)
DROP TABLE IF EXISTS hotel_amenity CASCADE;
DROP TABLE IF EXISTS amenities CASCADE;
DROP TABLE IF EXISTS notifications CASCADE;
DROP TABLE IF EXISTS login_attempts CASCADE;
DROP TABLE IF EXISTS review CASCADE;
DROP TABLE IF EXISTS cancellation CASCADE;
DROP TABLE IF EXISTS payment_details CASCADE;
DROP TABLE IF EXISTS bookings CASCADE;
DROP TABLE IF EXISTS rooms CASCADE;
DROP TABLE IF EXISTS hotel CASCADE;
DROP TABLE IF EXISTS guest CASCADE;
DROP TABLE IF EXISTS host CASCADE;
DROP TABLE IF EXISTS users CASCADE;
DROP TABLE IF EXISTS discounts CASCADE;

-- Drop enum types used by tables/views
DROP TYPE IF EXISTS booking_status CASCADE;

-- 2) Core tables
CREATE TABLE users (
  user_id SERIAL PRIMARY KEY,
  user_name VARCHAR(255) UNIQUE NOT NULL,
  password_hashed VARCHAR(255) NOT NULL,
  first_name VARCHAR(255) NOT NULL,
  last_name  VARCHAR(255) NOT NULL,
  address TEXT,
  phone_number VARCHAR(20),
  age INTEGER,
  email VARCHAR(255) UNIQUE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  role TEXT NOT NULL
);

CREATE TABLE guest (
  guest_id SERIAL PRIMARY KEY,
  user_id INTEGER NOT NULL REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE host (
  host_id SERIAL PRIMARY KEY,
  user_id INTEGER NOT NULL REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE hotel (
  hotel_id SERIAL PRIMARY KEY,
  host_id INTEGER NOT NULL REFERENCES host(host_id) ON DELETE CASCADE,
  name VARCHAR(255) UNIQUE NOT NULL,
  address TEXT,
  city TEXT,
  state TEXT,
  phone_number VARCHAR(20),
  email VARCHAR(255),
  total_rooms INTEGER,
  zip_code INTEGER,
  rating NUMERIC
);

CREATE TABLE rooms (
  room_id SERIAL PRIMARY KEY,
  room_number INTEGER NOT NULL,
  price NUMERIC,
  capacity INTEGER DEFAULT 1,
  images TEXT[],
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  room_type TEXT NOT NULL DEFAULT 'Non-AC',
  hotel_id INTEGER REFERENCES hotel(hotel_id) ON DELETE CASCADE,
  UNIQUE (hotel_id, room_number)
);

CREATE TYPE booking_status AS ENUM ('pending', 'confirmed', 'cancelled');

CREATE TABLE bookings (
  booking_id SERIAL PRIMARY KEY,
  check_in_date DATE NOT NULL,
  check_out_date DATE NOT NULL,
  total_price NUMERIC,
  status booking_status DEFAULT 'pending',
  booking_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  room_id INTEGER REFERENCES rooms(room_id) ON DELETE SET NULL,
  guest_id INTEGER REFERENCES guest(guest_id) ON DELETE CASCADE
);

CREATE TABLE payment_details (
  payment_id SERIAL PRIMARY KEY,
  booking_id INTEGER REFERENCES bookings(booking_id) ON DELETE CASCADE,
  payment_date DATE,
  mode_of_payment VARCHAR(50),
  payment_amount NUMERIC(10,2) NOT NULL,
  payment_status VARCHAR(20)
);

CREATE TABLE review (
  review_id SERIAL PRIMARY KEY,
  rating NUMERIC NOT NULL,
  comment TEXT,
  review_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  booking_id INTEGER UNIQUE REFERENCES bookings(booking_id) ON DELETE CASCADE,
  guest_id INTEGER REFERENCES guest(guest_id) ON DELETE SET NULL,
  hotel_id INTEGER REFERENCES hotel(hotel_id) ON DELETE CASCADE
);

CREATE TABLE cancellation (
  cancellation_id SERIAL PRIMARY KEY,
  cancellation_date DATE,
  cancellation_reason TEXT,
  refund_amount NUMERIC(10,2),
  booking_id INTEGER REFERENCES bookings(booking_id) ON DELETE CASCADE
);

CREATE TABLE amenities (
  amenity_id SERIAL PRIMARY KEY,
  name TEXT,
  description TEXT
);

CREATE TABLE hotel_amenity (
  hotel_id INTEGER REFERENCES hotel(hotel_id) ON DELETE CASCADE,
  amenity_id INTEGER REFERENCES amenities(amenity_id) ON DELETE CASCADE,
  PRIMARY KEY (hotel_id, amenity_id)
);

CREATE TABLE discounts (
  discount_id SERIAL PRIMARY KEY,
  promo_code VARCHAR(50) NOT NULL,
  discount_amount NUMERIC(10,2) NOT NULL,
  valid_from DATE NOT NULL,
  valid_until DATE NOT NULL,
  description TEXT
);

CREATE TABLE notifications (
  notification_id SERIAL PRIMARY KEY,
  user_id INTEGER REFERENCES users(user_id) ON DELETE CASCADE,
  message TEXT NOT NULL,
  notification_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE login_attempts (
  attempt_id SERIAL PRIMARY KEY,
  user_id INTEGER REFERENCES users(user_id) ON DELETE CASCADE,
  login_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  login_success BOOLEAN
);

-- 3) Helpful indexes
CREATE INDEX IF NOT EXISTS idx_users_username ON users(user_name);
CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);
CREATE INDEX IF NOT EXISTS idx_bookings_guest_checkin ON bookings(guest_id, check_in_date);
CREATE INDEX IF NOT EXISTS idx_bookings_room_dates ON bookings(room_id, check_in_date, check_out_date);

-- 4) Views
CREATE OR REPLACE VIEW v_system_stats AS
SELECT
  (SELECT COUNT(*) FROM users) AS total_users,
  (SELECT COUNT(*) FROM bookings) AS total_bookings,
  (SELECT COALESCE(SUM(payment_amount),0) FROM payment_details WHERE payment_status = 'completed') AS total_revenue,
  (SELECT COUNT(*) FROM hotel) AS total_hotels,
  (SELECT COUNT(*) FROM rooms) AS total_rooms;

CREATE OR REPLACE VIEW v_recent_bookings AS
SELECT b.booking_id,
       b.check_in_date,
       b.check_out_date,
       b.total_price,
       b.status,
       b.booking_date,
       u.user_name AS guest_user,
       h.name AS hotel_name
  FROM bookings b
  JOIN guest g ON b.guest_id = g.guest_id
  JOIN users u ON g.user_id = u.user_id
  JOIN rooms r ON b.room_id = r.room_id
  JOIN hotel h ON r.hotel_id = h.hotel_id
 ORDER BY b.booking_date DESC
 LIMIT 5;

-- Guest dashboard views
CREATE OR REPLACE VIEW v_guest_upcoming_travels AS
SELECT
  b.booking_id,
  g.user_id,
  b.check_in_date,
  b.check_out_date,
  b.total_price,
  b.status,
  r.room_number,
  h.name AS hotel_name,
  pd.payment_status
FROM bookings b
JOIN guest g ON b.guest_id = g.guest_id
JOIN rooms r ON b.room_id = r.room_id
JOIN hotel h ON r.hotel_id = h.hotel_id
LEFT JOIN payment_details pd ON b.booking_id = pd.booking_id
WHERE b.status <> 'cancelled'
  AND b.check_in_date >= CURRENT_DATE
ORDER BY b.check_in_date;

CREATE OR REPLACE VIEW v_guest_travel_history AS
SELECT
  b.booking_id,
  g.user_id,
  b.check_in_date,
  b.check_out_date,
  b.total_price,
  b.status,
  r.room_number,
  h.name AS hotel_name,
  pd.payment_status
FROM bookings b
JOIN guest g ON b.guest_id = g.guest_id
JOIN rooms r ON b.room_id = r.room_id
JOIN hotel h ON r.hotel_id = h.hotel_id
LEFT JOIN payment_details pd ON b.booking_id = pd.booking_id
WHERE b.status <> 'cancelled'
  AND b.check_out_date < CURRENT_DATE
ORDER BY b.check_out_date DESC;

CREATE OR REPLACE VIEW v_guest_cancellation_history AS
SELECT
  c.cancellation_id,
  g.user_id,
  b.booking_id,
  c.cancellation_date,
  c.cancellation_reason,
  c.refund_amount,
  r.room_number,
  h.name AS hotel_name
FROM cancellation c
JOIN bookings b ON c.booking_id = b.booking_id
JOIN guest g ON b.guest_id = g.guest_id
JOIN rooms r ON b.room_id = r.room_id
JOIN hotel h ON r.hotel_id = h.hotel_id
ORDER BY c.cancellation_date DESC;

-- View for rooms with booking counts (for host dashboard)
CREATE OR REPLACE VIEW v_rooms_with_booking_counts AS
SELECT
  r.room_id,
  r.hotel_id,
  r.room_number,
  r.room_type,
  r.price,
  r.capacity,
  r.images,
  r.updated_at,
  COALESCE(COUNT(b.booking_id), 0) AS booking_count
FROM rooms r
LEFT JOIN bookings b ON r.room_id = b.room_id
GROUP BY r.room_id, r.hotel_id, r.room_number, r.room_type, r.price, 
         r.capacity, r.images, r.updated_at;

-- 5) Functions
CREATE OR REPLACE FUNCTION calculate_total_price(
  room_price NUMERIC,
  check_in DATE,
  check_out DATE,
  promo_code TEXT
) RETURNS NUMERIC AS $$
DECLARE
  nights INTEGER;
  discount NUMERIC := 0;
  total NUMERIC;
BEGIN
  nights := check_out - check_in;
  IF promo_code IS NOT NULL AND btrim(promo_code) <> '' THEN
    SELECT COALESCE(discount_amount, 0)
      INTO discount
      FROM discounts
     WHERE promo_code = calculate_total_price.promo_code
       AND CURRENT_DATE BETWEEN valid_from AND valid_until
     LIMIT 1;
  END IF;
  total := GREATEST(room_price * nights - discount, 0);
  RETURN total;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION get_available_rooms_by_location(
  p_city TEXT,
  p_check_in_date DATE DEFAULT NULL,
  p_check_out_date DATE DEFAULT NULL,
  p_min_price DECIMAL DEFAULT 0,
  p_max_price DECIMAL DEFAULT 99999,
  p_min_capacity INTEGER DEFAULT 1,
  p_min_rating DECIMAL DEFAULT 0
) RETURNS TABLE(
  room_id INTEGER,
  hotel_name TEXT,
  room_number INTEGER,
  room_type TEXT,
  price DECIMAL,
  capacity INTEGER,
  hotel_rating DECIMAL
) AS $$
BEGIN
  RETURN QUERY
  SELECT 
    r.room_id,
    h.name::TEXT,
    r.room_number,
    r.room_type::TEXT,
    r.price,
    r.capacity,
    h.rating
  FROM rooms r
  JOIN hotel h ON r.hotel_id = h.hotel_id
  WHERE lower(trim(h.city)) = lower(trim(p_city))
    AND COALESCE(r.price, 0) BETWEEN p_min_price AND p_max_price
    AND COALESCE(r.capacity, 0) >= p_min_capacity
    AND COALESCE(h.rating, 0) >= p_min_rating
    AND (
      p_check_in_date IS NULL OR p_check_out_date IS NULL OR NOT EXISTS (
        SELECT 1 FROM bookings b
        WHERE b.room_id = r.room_id
          AND b.status IN ('pending','confirmed')
          AND (p_check_in_date < b.check_out_date AND p_check_out_date > b.check_in_date)
      )
    )
  ORDER BY r.price ASC;
END;
$$ LANGUAGE plpgsql;

-- Helper shortcuts to the views
CREATE OR REPLACE FUNCTION fn_get_guest_id(p_user_id INT)
RETURNS INT LANGUAGE sql AS $$
  SELECT guest_id FROM guest WHERE user_id = p_user_id;
$$;

CREATE OR REPLACE FUNCTION fn_guest_upcoming(p_user_id INT)
RETURNS TABLE(
  booking_id INT,
  user_id INT,
  check_in_date DATE,
  check_out_date DATE,
  total_price NUMERIC,
  status TEXT,
  room_number INT,
  hotel_name TEXT,
  payment_status TEXT
) LANGUAGE sql AS $$
  SELECT * FROM v_guest_upcoming_travels WHERE user_id = p_user_id;
$$;

CREATE OR REPLACE FUNCTION fn_guest_past(p_user_id INT)
RETURNS TABLE(
  booking_id INT,
  user_id INT,
  check_in_date DATE,
  check_out_date DATE,
  total_price NUMERIC,
  status TEXT,
  room_number INT,
  hotel_name TEXT,
  payment_status TEXT
) LANGUAGE sql AS $$
  SELECT * FROM v_guest_travel_history WHERE user_id = p_user_id;
$$;

CREATE OR REPLACE FUNCTION fn_guest_cancellations(p_user_id INT)
RETURNS TABLE(
  cancellation_id INT,
  user_id INT,
  booking_id INT,
  cancellation_date DATE,
  cancellation_reason TEXT,
  refund_amount NUMERIC,
  room_number INT,
  hotel_name TEXT
) LANGUAGE sql AS $$
  SELECT * FROM v_guest_cancellation_history WHERE user_id = p_user_id;
$$;

CREATE OR REPLACE FUNCTION fn_get_room_details(p_room_id INT)
RETURNS TABLE (
  room_id INT,
  room_number INT,
  price NUMERIC,
  capacity INT,
  images TEXT[],
  updated_at TIMESTAMP,
  room_type TEXT,
  hotel_id INT,
  hotel_name TEXT,
  address TEXT,
  city TEXT,
  state TEXT,
  hotel_phone TEXT,
  hotel_email TEXT,
  avg_rating NUMERIC,
  amenities TEXT[]
) LANGUAGE sql AS $$
SELECT
  r.room_id,
  r.room_number,
  r.price,
  r.capacity,
  r.images,
  r.updated_at,
  r.room_type,
  h.hotel_id,
  h.name,
  h.address,
  h.city,
  h.state,
  h.phone_number,
  h.email,
  COALESCE((SELECT AVG(rv.rating) FROM review rv WHERE rv.hotel_id = h.hotel_id), 0.0) AS avg_rating,
  COALESCE((SELECT array_agg(a.name)
              FROM hotel_amenity ha
              JOIN amenities a ON ha.amenity_id = a.amenity_id
             WHERE ha.hotel_id = h.hotel_id), ARRAY[]::TEXT[]) AS amenities
FROM rooms r
JOIN hotel h ON r.hotel_id = h.hotel_id
WHERE r.room_id = p_room_id;
$$;

-- 6) Triggers
CREATE OR REPLACE FUNCTION trg_notify_booking_creation()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
  v_user_id INT;
  v_message TEXT;
BEGIN
  SELECT g.user_id INTO v_user_id FROM guest g WHERE g.guest_id = NEW.guest_id;
  v_message := FORMAT('Your booking #%s at room %s has been created with status "%s".', NEW.booking_id, NEW.room_id, NEW.status);
  INSERT INTO notifications (user_id, message) VALUES (v_user_id, v_message);
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_after_booking_insert ON bookings;
CREATE TRIGGER trg_after_booking_insert
AFTER INSERT ON bookings
FOR EACH ROW
EXECUTE FUNCTION trg_notify_booking_creation();

CREATE OR REPLACE FUNCTION trg_notify_booking_cancellation()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
  v_user_id INT;
  v_message TEXT;
BEGIN
  IF TG_OP = 'UPDATE' AND OLD.status <> 'cancelled' AND NEW.status = 'cancelled' THEN
    SELECT g.user_id INTO v_user_id FROM guest g WHERE g.guest_id = NEW.guest_id;
    v_message := FORMAT('Your booking #%s has been cancelled', NEW.booking_id);
    INSERT INTO notifications (user_id, message) VALUES (v_user_id, v_message);
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_after_booking_update_notify ON bookings;
CREATE TRIGGER trg_after_booking_update_notify
AFTER UPDATE OF status ON bookings
FOR EACH ROW
EXECUTE FUNCTION trg_notify_booking_cancellation();

CREATE OR REPLACE FUNCTION cancel_booking(
  p_booking_id INTEGER,
  p_reason TEXT
) RETURNS VOID LANGUAGE plpgsql AS $$
DECLARE
  v_price NUMERIC;
BEGIN
  SELECT total_price INTO v_price FROM bookings WHERE booking_id = p_booking_id;
  UPDATE bookings SET status = 'cancelled' WHERE booking_id = p_booking_id;
  INSERT INTO cancellation(cancellation_date, cancellation_reason, refund_amount, booking_id)
  VALUES (CURRENT_DATE, p_reason, v_price, p_booking_id);
  DELETE FROM review WHERE booking_id = p_booking_id;
END;
$$;

CREATE OR REPLACE FUNCTION cancel_bookings_by_hotel(p_hotel_id INTEGER, p_reason TEXT)
RETURNS VOID LANGUAGE plpgsql AS $$
DECLARE rec RECORD;
BEGIN
  FOR rec IN
    SELECT b.booking_id FROM bookings b JOIN rooms r ON b.room_id = r.room_id
     WHERE r.hotel_id = p_hotel_id AND b.status <> 'cancelled'
  LOOP
    PERFORM cancel_booking(rec.booking_id, p_reason);
  END LOOP;
END;
$$;

CREATE OR REPLACE FUNCTION before_delete_hotel_cleanup()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  PERFORM cancel_bookings_by_hotel(OLD.hotel_id, 'Hotel deleted');
  DELETE FROM hotel_amenity WHERE hotel_id = OLD.hotel_id;
  DELETE FROM rooms WHERE hotel_id = OLD.hotel_id;
  RETURN OLD;
END;
$$;

DROP TRIGGER IF EXISTS trg_before_hotel_delete ON hotel;
CREATE TRIGGER trg_before_hotel_delete
BEFORE DELETE ON hotel
FOR EACH ROW
EXECUTE FUNCTION before_delete_hotel_cleanup();

CREATE OR REPLACE FUNCTION notify_host_on_hotel_deletion()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO notifications (user_id, message)
  SELECT u.user_id, 'Your hotel "' || OLD.name || '" has been deleted.'
    FROM host h JOIN users u ON h.user_id = u.user_id
   WHERE h.host_id = OLD.host_id;
  RETURN OLD;
END;
$$;

DROP TRIGGER IF EXISTS hotel_deletion_notification ON hotel;
CREATE TRIGGER hotel_deletion_notification
AFTER DELETE ON hotel
FOR EACH ROW
EXECUTE FUNCTION notify_host_on_hotel_deletion();

CREATE OR REPLACE FUNCTION trg_delete_user_associated_records()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  DELETE FROM guest WHERE user_id = OLD.user_id;
  DELETE FROM host WHERE user_id = OLD.user_id;
  RETURN OLD;
END;
$$;

DROP TRIGGER IF EXISTS trg_before_delete_user ON users;
CREATE TRIGGER trg_before_delete_user
BEFORE DELETE ON users
FOR EACH ROW
EXECUTE FUNCTION trg_delete_user_associated_records();

CREATE OR REPLACE FUNCTION cancel_bookings_by_room(p_room_id INTEGER, p_reason TEXT)
RETURNS VOID LANGUAGE plpgsql AS $$
DECLARE rec RECORD;
BEGIN
  FOR rec IN SELECT booking_id FROM bookings WHERE room_id = p_room_id AND status <> 'cancelled'
  LOOP
    PERFORM cancel_booking(rec.booking_id, p_reason);
  END LOOP;
END;
$$;

CREATE OR REPLACE FUNCTION before_delete_room_cleanup()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  PERFORM cancel_bookings_by_room(OLD.room_id, 'Room deleted');
  UPDATE bookings SET room_id = NULL WHERE room_id = OLD.room_id;
  RETURN OLD;
END;
$$;

DROP TRIGGER IF EXISTS trg_before_room_delete ON rooms;
CREATE TRIGGER trg_before_room_delete
BEFORE DELETE ON rooms
FOR EACH ROW
EXECUTE FUNCTION before_delete_room_cleanup();

-- Auto-confirm booking when a payment is completed
CREATE OR REPLACE FUNCTION trg_confirm_booking_on_payment()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.payment_status IS NOT NULL AND lower(NEW.payment_status) = 'completed' THEN
    UPDATE bookings
       SET status = 'confirmed'
     WHERE booking_id = NEW.booking_id
       AND status <> 'cancelled';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS payment_status_confirm ON payment_details;
CREATE TRIGGER payment_status_confirm
AFTER INSERT OR UPDATE OF payment_status ON payment_details
FOR EACH ROW
EXECUTE FUNCTION trg_confirm_booking_on_payment();

-- 8) Row-Level Security (RLS) Policies

-- Enable RLS on sensitive tables
ALTER TABLE bookings ENABLE ROW LEVEL SECURITY;
ALTER TABLE payment_details ENABLE ROW LEVEL SECURITY;
ALTER TABLE review ENABLE ROW LEVEL SECURITY;
ALTER TABLE cancellation ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

-- Helper function to get current app user_id from session variable
CREATE OR REPLACE FUNCTION current_app_user_id() RETURNS INTEGER AS $$
BEGIN
  RETURN COALESCE(current_setting('app.user_id', TRUE)::INTEGER, 0);
EXCEPTION
  WHEN OTHERS THEN
    RETURN 0;
END;
$$ LANGUAGE plpgsql STABLE;

-- Helper function to get current user's guest_id
CREATE OR REPLACE FUNCTION current_app_guest_id() RETURNS INTEGER AS $$
BEGIN
  RETURN (SELECT guest_id FROM guest WHERE user_id = current_app_user_id());
EXCEPTION
  WHEN OTHERS THEN
    RETURN NULL;
END;
$$ LANGUAGE plpgsql STABLE;

-- Helper function to get current user's host_id
CREATE OR REPLACE FUNCTION current_app_host_id() RETURNS INTEGER AS $$
BEGIN
  RETURN (SELECT host_id FROM host WHERE user_id = current_app_user_id());
EXCEPTION
  WHEN OTHERS THEN
    RETURN NULL;
END;
$$ LANGUAGE plpgsql STABLE;

-- Helper function to check if current user is admin
CREATE OR REPLACE FUNCTION current_app_user_is_admin() RETURNS BOOLEAN AS $$
BEGIN
  RETURN EXISTS (SELECT 1 FROM users WHERE user_id = current_app_user_id() AND role = 'admin');
END;
$$ LANGUAGE plpgsql STABLE;

-- ============================================================
-- BOOKINGS TABLE POLICIES
-- ============================================================

-- Policy: Guests can only see their own bookings
DROP POLICY IF EXISTS guest_own_bookings_select ON bookings;
CREATE POLICY guest_own_bookings_select ON bookings
  FOR SELECT
  USING (guest_id = current_app_guest_id() OR current_app_user_is_admin());

DROP POLICY IF EXISTS guest_own_bookings_insert ON bookings;
CREATE POLICY guest_own_bookings_insert ON bookings
  FOR INSERT
  WITH CHECK (guest_id = current_app_guest_id() OR current_app_user_is_admin());

DROP POLICY IF EXISTS guest_own_bookings_update ON bookings;
CREATE POLICY guest_own_bookings_update ON bookings
  FOR UPDATE
  USING (guest_id = current_app_guest_id() OR current_app_user_is_admin());

-- Policy: Hosts can see bookings for their hotels
DROP POLICY IF EXISTS host_hotel_bookings_select ON bookings;
CREATE POLICY host_hotel_bookings_select ON bookings
  FOR SELECT
  USING (
    room_id IN (
      SELECT r.room_id FROM rooms r
      JOIN hotel h ON r.hotel_id = h.hotel_id
      WHERE h.host_id = current_app_host_id()
    ) OR current_app_user_is_admin()
  );

-- ============================================================
-- PAYMENT_DETAILS TABLE POLICIES
-- ============================================================

-- Policy: Guests can only see their own payments
DROP POLICY IF EXISTS guest_own_payments_select ON payment_details;
CREATE POLICY guest_own_payments_select ON payment_details
  FOR SELECT
  USING (
    booking_id IN (SELECT booking_id FROM bookings WHERE guest_id = current_app_guest_id())
    OR current_app_user_is_admin()
  );

DROP POLICY IF EXISTS guest_own_payments_insert ON payment_details;
CREATE POLICY guest_own_payments_insert ON payment_details
  FOR INSERT
  WITH CHECK (
    booking_id IN (SELECT booking_id FROM bookings WHERE guest_id = current_app_guest_id())
    OR current_app_user_is_admin()
  );

-- Policy: Hosts can see payments for their hotels
DROP POLICY IF EXISTS host_hotel_payments_select ON payment_details;
CREATE POLICY host_hotel_payments_select ON payment_details
  FOR SELECT
  USING (
    booking_id IN (
      SELECT b.booking_id FROM bookings b
      JOIN rooms r ON b.room_id = r.room_id
      JOIN hotel h ON r.hotel_id = h.hotel_id
      WHERE h.host_id = current_app_host_id()
    ) OR current_app_user_is_admin()
  );

-- ============================================================
-- REVIEW TABLE POLICIES
-- ============================================================

-- Policy: Guests can only manage their own reviews
DROP POLICY IF EXISTS guest_own_reviews_select ON review;
CREATE POLICY guest_own_reviews_select ON review
  FOR SELECT
  USING (guest_id = current_app_guest_id() OR current_app_user_is_admin());

DROP POLICY IF EXISTS guest_own_reviews_insert ON review;
CREATE POLICY guest_own_reviews_insert ON review
  FOR INSERT
  WITH CHECK (guest_id = current_app_guest_id() OR current_app_user_is_admin());

DROP POLICY IF EXISTS guest_own_reviews_update ON review;
CREATE POLICY guest_own_reviews_update ON review
  FOR UPDATE
  USING (guest_id = current_app_guest_id() OR current_app_user_is_admin());

DROP POLICY IF EXISTS guest_own_reviews_delete ON review;
CREATE POLICY guest_own_reviews_delete ON review
  FOR DELETE
  USING (guest_id = current_app_guest_id() OR current_app_user_is_admin());

-- Policy: Hosts can see reviews for their hotels
DROP POLICY IF EXISTS host_hotel_reviews_select ON review;
CREATE POLICY host_hotel_reviews_select ON review
  FOR SELECT
  USING (
    hotel_id IN (SELECT hotel_id FROM hotel WHERE host_id = current_app_host_id())
    OR current_app_user_is_admin()
  );

-- ============================================================
-- CANCELLATION TABLE POLICIES
-- ============================================================

-- Policy: Guests can only see their own cancellations
DROP POLICY IF EXISTS guest_own_cancellations_select ON cancellation;
CREATE POLICY guest_own_cancellations_select ON cancellation
  FOR SELECT
  USING (
    booking_id IN (SELECT booking_id FROM bookings WHERE guest_id = current_app_guest_id())
    OR current_app_user_is_admin()
  );

-- Policy: Hosts can see cancellations for their hotels
DROP POLICY IF EXISTS host_hotel_cancellations_select ON cancellation;
CREATE POLICY host_hotel_cancellations_select ON cancellation
  FOR SELECT
  USING (
    booking_id IN (
      SELECT b.booking_id FROM bookings b
      JOIN rooms r ON b.room_id = r.room_id
      JOIN hotel h ON r.hotel_id = h.hotel_id
      WHERE h.host_id = current_app_host_id()
    ) OR current_app_user_is_admin()
  );

-- ============================================================
-- NOTIFICATIONS TABLE POLICIES
-- ============================================================

-- Policy: Users can only see their own notifications
DROP POLICY IF EXISTS user_own_notifications_select ON notifications;
CREATE POLICY user_own_notifications_select ON notifications
  FOR SELECT
  USING (user_id = current_app_user_id() OR current_app_user_is_admin());

DROP POLICY IF EXISTS user_own_notifications_insert ON notifications;
CREATE POLICY user_own_notifications_insert ON notifications
  FOR INSERT
  WITH CHECK (user_id = current_app_user_id() OR current_app_user_is_admin());

DROP POLICY IF EXISTS user_own_notifications_delete ON notifications;
CREATE POLICY user_own_notifications_delete ON notifications
  FOR DELETE
  USING (user_id = current_app_user_id() OR current_app_user_is_admin());

-- Admin policy: Allow all operations for admins on all RLS-enabled tables
DROP POLICY IF EXISTS admin_all_bookings ON bookings;
CREATE POLICY admin_all_bookings ON bookings
  FOR ALL
  USING (current_app_user_is_admin());

DROP POLICY IF EXISTS admin_all_payments ON payment_details;
CREATE POLICY admin_all_payments ON payment_details
  FOR ALL
  USING (current_app_user_is_admin());

DROP POLICY IF EXISTS admin_all_reviews ON review;
CREATE POLICY admin_all_reviews ON review
  FOR ALL
  USING (current_app_user_is_admin());

DROP POLICY IF EXISTS admin_all_cancellations ON cancellation;
CREATE POLICY admin_all_cancellations ON cancellation
  FOR ALL
  USING (current_app_user_is_admin());

DROP POLICY IF EXISTS admin_all_notifications ON notifications;
CREATE POLICY admin_all_notifications ON notifications
  FOR ALL
  USING (current_app_user_is_admin());


-- 7) Seed minimal data
INSERT INTO users (user_name, password_hashed, first_name, last_name, role, email)
VALUES
  ('admin', 'admin123', 'Admin', 'User', 'admin', 'admin@example.com'),
  ('host1', 'host123', 'Alice', 'Host', 'host', 'host1@example.com'),
  ('guest1', 'guest123', 'Bob', 'Guest', 'guest', 'guest1@example.com')
ON CONFLICT (user_name) DO NOTHING;

-- Map host/guest
INSERT INTO host (user_id)
SELECT user_id FROM users WHERE user_name = 'host1'
ON CONFLICT DO NOTHING;

INSERT INTO guest (user_id)
SELECT user_id FROM users WHERE user_name = 'guest1'
ON CONFLICT DO NOTHING;

-- Hotel + rooms
INSERT INTO hotel (host_id, name, address, city, state, phone_number, email, total_rooms, zip_code, rating)
SELECT h.host_id, 'The Dream Hotel', '100 Main St', 'Metropolis', 'State1', '111-222-3333', 'dream@metropolis.example.com', 10, 12345, 4.2
FROM host h JOIN users u ON h.user_id = u.user_id
WHERE u.user_name = 'host1'
ON CONFLICT (name) DO NOTHING;

INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 101, 150.00, 2, hotel_id, 'AC' FROM hotel WHERE name = 'The Dream Hotel'
ON CONFLICT DO NOTHING;

INSERT INTO amenities (name, description) VALUES
  ('WiFi', 'High-speed wireless internet'),
  ('Breakfast', 'Complimentary breakfast')
ON CONFLICT DO NOTHING;

INSERT INTO hotel_amenity (hotel_id, amenity_id)
SELECT h.hotel_id, a.amenity_id
FROM hotel h CROSS JOIN amenities a
WHERE h.name = 'The Dream Hotel' AND a.name IN ('WiFi','Breakfast')
ON CONFLICT DO NOTHING;

INSERT INTO discounts (promo_code, discount_amount, valid_from, valid_until, description)
VALUES ('SPRING10', 10.00, CURRENT_DATE - INTERVAL '1 day', CURRENT_DATE + INTERVAL '30 days', 'Spring promo')
ON CONFLICT DO NOTHING;

-- Sample booking/payment for guest1
WITH g AS (
  SELECT g.guest_id FROM guest g JOIN users u ON g.user_id = u.user_id WHERE u.user_name = 'guest1'
), r AS (
  SELECT room_id, price FROM rooms LIMIT 1
)
INSERT INTO bookings (check_in_date, check_out_date, total_price, status, room_id, guest_id)
SELECT CURRENT_DATE + 7, CURRENT_DATE + 10, r.price * 3, 'confirmed', r.room_id, g.guest_id
FROM g, r
ON CONFLICT DO NOTHING;

INSERT INTO payment_details (booking_id, payment_date, mode_of_payment, payment_amount, payment_status)
SELECT b.booking_id, CURRENT_DATE, 'Credit Card', b.total_price, 'completed'
FROM bookings b
WHERE NOT EXISTS (SELECT 1 FROM payment_details pd WHERE pd.booking_id = b.booking_id)
LIMIT 1;

-- 7b) Additional seed data for richer demo

-- Extra users (hosts and guests)
INSERT INTO users (user_name, password_hashed, first_name, last_name, role, email)
VALUES
  ('host2',  'host123',  'Henry',  'Host',  'host',  'host2@example.com'),
  ('host3',  'host123',  'Ivy',    'Host',  'host',  'host3@example.com'),
  ('guest2', 'guest123', 'Carol',  'Guest', 'guest', 'guest2@example.com'),
  ('guest3', 'guest123', 'Dan',    'Guest', 'guest', 'guest3@example.com')
ON CONFLICT (user_name) DO NOTHING;

-- Map new hosts/guests (idempotent)
INSERT INTO host (user_id)
SELECT u.user_id
FROM users u
WHERE u.user_name IN ('host2','host3')
  AND NOT EXISTS (SELECT 1 FROM host h WHERE h.user_id = u.user_id);

INSERT INTO guest (user_id)
SELECT u.user_id
FROM users u
WHERE u.user_name IN ('guest2','guest3')
  AND NOT EXISTS (SELECT 1 FROM guest g WHERE g.user_id = u.user_id);

-- Extra hotels
INSERT INTO hotel (host_id, name, address, city, state, phone_number, email, total_rooms, zip_code, rating)
SELECT h.host_id, 'City Inn', '200 Side St', 'Gotham', 'State2', '222-333-4444', 'cityinn@example.com', 20, 54321, 3.8
FROM host h JOIN users u ON h.user_id = u.user_id
WHERE u.user_name = 'host2'
  AND NOT EXISTS (SELECT 1 FROM hotel ht WHERE ht.name = 'City Inn');

INSERT INTO hotel (host_id, name, address, city, state, phone_number, email, total_rooms, zip_code, rating)
SELECT h.host_id, 'Coastal Retreat', '300 Beach Rd', 'Star City', 'State3', '333-444-5555', 'coastal@example.com', 15, 67890, 4.6
FROM host h JOIN users u ON h.user_id = u.user_id
WHERE u.user_name = 'host3'
  AND NOT EXISTS (SELECT 1 FROM hotel ht WHERE ht.name = 'Coastal Retreat');

-- Extra rooms for all hotels
-- The Dream Hotel
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 102, 180.00, 3, h.hotel_id, 'Non-AC'
FROM hotel h WHERE h.name = 'The Dream Hotel'
ON CONFLICT DO NOTHING;

INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 103, 220.00, 4, h.hotel_id, 'Suite'
FROM hotel h WHERE h.name = 'The Dream Hotel'
ON CONFLICT DO NOTHING;

-- City Inn
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 201, 120.00, 2, h.hotel_id, 'Non-AC'
FROM hotel h WHERE h.name = 'City Inn'
ON CONFLICT DO NOTHING;

INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 202, 140.00, 2, h.hotel_id, 'AC'
FROM hotel h WHERE h.name = 'City Inn'
ON CONFLICT DO NOTHING;

-- Coastal Retreat
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 301, 200.00, 2, h.hotel_id, 'AC'
FROM hotel h WHERE h.name = 'Coastal Retreat'
ON CONFLICT DO NOTHING;

INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 302, 260.00, 3, h.hotel_id, 'Suite'
FROM hotel h WHERE h.name = 'Coastal Retreat'
ON CONFLICT DO NOTHING;

-- Extra amenities
INSERT INTO amenities (name, description) VALUES
  ('Pool', 'Swimming pool'),
  ('Gym', 'Fitness center'),
  ('Parking', 'On-site parking')
ON CONFLICT DO NOTHING;

-- Map amenities to hotels
-- The Dream Hotel: WiFi, Breakfast, Gym
INSERT INTO hotel_amenity (hotel_id, amenity_id)
SELECT h.hotel_id, a.amenity_id
FROM hotel h, amenities a
WHERE h.name = 'The Dream Hotel' AND a.name IN ('WiFi','Breakfast','Gym')
ON CONFLICT DO NOTHING;

-- City Inn: WiFi, Parking
INSERT INTO hotel_amenity (hotel_id, amenity_id)
SELECT h.hotel_id, a.amenity_id
FROM hotel h, amenities a
WHERE h.name = 'City Inn' AND a.name IN ('WiFi','Parking')
ON CONFLICT DO NOTHING;

-- Coastal Retreat: WiFi, Pool, Breakfast
INSERT INTO hotel_amenity (hotel_id, amenity_id)
SELECT h.hotel_id, a.amenity_id
FROM hotel h, amenities a
WHERE h.name = 'Coastal Retreat' AND a.name IN ('WiFi','Pool','Breakfast')
ON CONFLICT DO NOTHING;

-- Extra discounts
INSERT INTO discounts (promo_code, discount_amount, valid_from, valid_until, description)
VALUES ('FESTIVE20', 20.00, CURRENT_DATE, CURRENT_DATE + INTERVAL '30 days', 'Festival sale')
ON CONFLICT DO NOTHING;

INSERT INTO discounts (promo_code, discount_amount, valid_from, valid_until, description)
VALUES ('SUMMER15', 15.00, CURRENT_DATE - INTERVAL '120 days', CURRENT_DATE - INTERVAL '90 days', 'Expired summer promo')
ON CONFLICT DO NOTHING;

-- More bookings (idempotent patterns)
-- guest2 at The Dream Hotel room 102: upcoming
WITH g AS (
  SELECT g.guest_id FROM guest g JOIN users u ON g.user_id = u.user_id WHERE u.user_name = 'guest2'
), r AS (
  SELECT r.room_id, r.price FROM rooms r JOIN hotel h ON r.hotel_id = h.hotel_id
  WHERE h.name = 'The Dream Hotel' AND r.room_number = 102
)
INSERT INTO bookings (check_in_date, check_out_date, total_price, status, room_id, guest_id)
SELECT CURRENT_DATE + 3, CURRENT_DATE + 5, r.price * 2, 'confirmed', r.room_id, g.guest_id
FROM g, r
WHERE NOT EXISTS (
  SELECT 1 FROM bookings b WHERE b.guest_id = g.guest_id AND b.room_id = r.room_id
    AND b.check_in_date = CURRENT_DATE + 3 AND b.check_out_date = CURRENT_DATE + 5
);

-- guest3 at City Inn room 201: pending
WITH g AS (
  SELECT g.guest_id FROM guest g JOIN users u ON g.user_id = u.user_id WHERE u.user_name = 'guest3'
), r AS (
  SELECT r.room_id, r.price FROM rooms r JOIN hotel h ON r.hotel_id = h.hotel_id
  WHERE h.name = 'City Inn' AND r.room_number = 201
)
INSERT INTO bookings (check_in_date, check_out_date, total_price, status, room_id, guest_id)
SELECT CURRENT_DATE + 1, CURRENT_DATE + 3, r.price * 2, 'pending', r.room_id, g.guest_id
FROM g, r
WHERE NOT EXISTS (
  SELECT 1 FROM bookings b WHERE b.guest_id = g.guest_id AND b.room_id = r.room_id
    AND b.check_in_date = CURRENT_DATE + 1 AND b.check_out_date = CURRENT_DATE + 3
);

-- guest2 at Coastal Retreat room 301: past (for travel history)
WITH g AS (
  SELECT g.guest_id FROM guest g JOIN users u ON g.user_id = u.user_id WHERE u.user_name = 'guest2'
), r AS (
  SELECT r.room_id, r.price FROM rooms r JOIN hotel h ON r.hotel_id = h.hotel_id
  WHERE h.name = 'Coastal Retreat' AND r.room_number = 301
)
INSERT INTO bookings (check_in_date, check_out_date, total_price, status, room_id, guest_id)
SELECT CURRENT_DATE - 10, CURRENT_DATE - 7, r.price * 3, 'confirmed', r.room_id, g.guest_id
FROM g, r
WHERE NOT EXISTS (
  SELECT 1 FROM bookings b WHERE b.guest_id = g.guest_id AND b.room_id = r.room_id
    AND b.check_in_date = CURRENT_DATE - 10 AND b.check_out_date = CURRENT_DATE - 7
);

-- guest3 at City Inn room 202: confirm then cancel to populate cancellations/notifications
WITH g AS (
  SELECT g.guest_id FROM guest g JOIN users u ON g.user_id = u.user_id WHERE u.user_name = 'guest3'
), r AS (
  SELECT r.room_id, r.price FROM rooms r JOIN hotel h ON r.hotel_id = h.hotel_id
  WHERE h.name = 'City Inn' AND r.room_number = 202
), ins AS (
  INSERT INTO bookings (check_in_date, check_out_date, total_price, status, room_id, guest_id)
  SELECT CURRENT_DATE + 15, CURRENT_DATE + 17, r.price * 2, 'confirmed', r.room_id, g.guest_id
  FROM g, r
  WHERE NOT EXISTS (
    SELECT 1 FROM bookings b WHERE b.guest_id = g.guest_id AND b.room_id = r.room_id
      AND b.check_in_date = CURRENT_DATE + 15 AND b.check_out_date = CURRENT_DATE + 17
  )
  RETURNING booking_id
)
SELECT cancel_booking(booking_id, 'Change of plans')
FROM ins
WHERE NOT EXISTS (
  SELECT 1 FROM cancellation c WHERE c.booking_id IN (SELECT booking_id FROM ins)
);

-- Payments for newly confirmed bookings without payments yet
INSERT INTO payment_details (booking_id, payment_date, mode_of_payment, payment_amount, payment_status)
SELECT b.booking_id, CURRENT_DATE, 'Credit Card', b.total_price, 'completed'
FROM bookings b
LEFT JOIN payment_details pd ON pd.booking_id = b.booking_id
WHERE b.status = 'confirmed' AND pd.booking_id IS NULL;

-- Mark a payment for pending booking as pending (if any)
INSERT INTO payment_details (booking_id, payment_date, mode_of_payment, payment_amount, payment_status)
SELECT b.booking_id, CURRENT_DATE, 'UPI', b.total_price, 'pending'
FROM bookings b
LEFT JOIN payment_details pd ON pd.booking_id = b.booking_id
WHERE b.status = 'pending' AND pd.booking_id IS NULL
LIMIT 1;

-- Reviews for past booking(s)
INSERT INTO review (rating, comment, booking_id, guest_id, hotel_id)
SELECT 5, 'Excellent stay with great ocean view', b.booking_id, b.guest_id, r.hotel_id
FROM bookings b
JOIN rooms r ON b.room_id = r.room_id
LEFT JOIN review rv ON rv.booking_id = b.booking_id
WHERE b.check_out_date < CURRENT_DATE AND rv.booking_id IS NULL
LIMIT 1;

-- 7c) Even more hotels and rooms for richer demo

-- Additional host users
INSERT INTO users (user_name, password_hashed, first_name, last_name, role, email)
VALUES
  ('host4',  'host123', 'Nina',   'Host', 'host', 'host4@example.com'),
  ('host5',  'host123', 'Omar',   'Host', 'host', 'host5@example.com'),
  ('host6',  'host123', 'Priya',  'Host', 'host', 'host6@example.com'),
  ('host7',  'host123', 'Quinn',  'Host', 'host', 'host7@example.com'),
  ('host8',  'host123', 'Ravi',   'Host', 'host', 'host8@example.com'),
  ('host9',  'host123', 'Sara',   'Host', 'host', 'host9@example.com'),
  ('host10', 'host123', 'Tomas',  'Host', 'host', 'host10@example.com')
ON CONFLICT (user_name) DO NOTHING;

INSERT INTO host (user_id)
SELECT u.user_id FROM users u
WHERE u.user_name IN ('host4','host5','host6','host7','host8','host9','host10')
  AND NOT EXISTS (SELECT 1 FROM host h WHERE h.user_id = u.user_id);

-- Insert more hotels (assigned to the new hosts)
INSERT INTO hotel (host_id, name, address, city, state, phone_number, email, total_rooms, zip_code, rating)
SELECT h.host_id, 'Grand Plaza', '10 Elm St', 'Metropolis', 'State1', '444-555-6666', 'grandplaza@example.com', 25, 11111, 4.5
FROM host h JOIN users u ON h.user_id = u.user_id
WHERE u.user_name = 'host4'
  AND NOT EXISTS (SELECT 1 FROM hotel ht WHERE ht.name = 'Grand Plaza');

INSERT INTO hotel (host_id, name, address, city, state, phone_number, email, total_rooms, zip_code, rating)
SELECT h.host_id, 'Riverside Lodge', '22 River Rd', 'Gotham', 'State2', '555-666-7777', 'riverside@example.com', 18, 22222, 3.9
FROM host h JOIN users u ON h.user_id = u.user_id
WHERE u.user_name = 'host5'
  AND NOT EXISTS (SELECT 1 FROM hotel ht WHERE ht.name = 'Riverside Lodge');

INSERT INTO hotel (host_id, name, address, city, state, phone_number, email, total_rooms, zip_code, rating)
SELECT h.host_id, 'Mountain View Inn', '5 Peak Ave', 'Smallville', 'State4', '666-777-8888', 'mountainview@example.com', 12, 33333, 4.1
FROM host h JOIN users u ON h.user_id = u.user_id
WHERE u.user_name = 'host6'
  AND NOT EXISTS (SELECT 1 FROM hotel ht WHERE ht.name = 'Mountain View Inn');

INSERT INTO hotel (host_id, name, address, city, state, phone_number, email, total_rooms, zip_code, rating)
SELECT h.host_id, 'Harbor Hotel', '99 Dock St', 'Coast City', 'State5', '777-888-9999', 'harborhotel@example.com', 30, 44444, 4.3
FROM host h JOIN users u ON h.user_id = u.user_id
WHERE u.user_name = 'host7'
  AND NOT EXISTS (SELECT 1 FROM hotel ht WHERE ht.name = 'Harbor Hotel');

INSERT INTO hotel (host_id, name, address, city, state, phone_number, email, total_rooms, zip_code, rating)
SELECT h.host_id, 'Downtown Suites', '50 Market St', 'Central City', 'State6', '888-999-0000', 'downtownsuites@example.com', 22, 55555, 4.0
FROM host h JOIN users u ON h.user_id = u.user_id
WHERE u.user_name = 'host8'
  AND NOT EXISTS (SELECT 1 FROM hotel ht WHERE ht.name = 'Downtown Suites');

INSERT INTO hotel (host_id, name, address, city, state, phone_number, email, total_rooms, zip_code, rating)
SELECT h.host_id, 'Skyline Hotel', '1 Tower Blvd', 'National City', 'State7', '999-000-1111', 'skyline@example.com', 28, 66666, 4.7
FROM host h JOIN users u ON h.user_id = u.user_id
WHERE u.user_name = 'host9'
  AND NOT EXISTS (SELECT 1 FROM hotel ht WHERE ht.name = 'Skyline Hotel');

INSERT INTO hotel (host_id, name, address, city, state, phone_number, email, total_rooms, zip_code, rating)
SELECT h.host_id, 'Parkside Resort', '77 Lake Rd', 'Bludhaven', 'State8', '000-111-2222', 'parkside@example.com', 16, 77777, 4.2
FROM host h JOIN users u ON h.user_id = u.user_id
WHERE u.user_name = 'host10'
  AND NOT EXISTS (SELECT 1 FROM hotel ht WHERE ht.name = 'Parkside Resort');

-- Rooms for the new hotels
-- Grand Plaza
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 401, 250.00, 2, hotel_id, 'AC' FROM hotel WHERE name = 'Grand Plaza' ON CONFLICT DO NOTHING;
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 402, 300.00, 3, hotel_id, 'Suite' FROM hotel WHERE name = 'Grand Plaza' ON CONFLICT DO NOTHING;

-- Riverside Lodge
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 501, 110.00, 2, hotel_id, 'Non-AC' FROM hotel WHERE name = 'Riverside Lodge' ON CONFLICT DO NOTHING;
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 502, 135.00, 2, hotel_id, 'AC' FROM hotel WHERE name = 'Riverside Lodge' ON CONFLICT DO NOTHING;

-- Mountain View Inn
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 601, 160.00, 2, hotel_id, 'AC' FROM hotel WHERE name = 'Mountain View Inn' ON CONFLICT DO NOTHING;
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 602, 210.00, 4, hotel_id, 'Suite' FROM hotel WHERE name = 'Mountain View Inn' ON CONFLICT DO NOTHING;

-- Harbor Hotel
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 701, 190.00, 2, hotel_id, 'AC' FROM hotel WHERE name = 'Harbor Hotel' ON CONFLICT DO NOTHING;
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 702, 230.00, 3, hotel_id, 'Suite' FROM hotel WHERE name = 'Harbor Hotel' ON CONFLICT DO NOTHING;

-- Downtown Suites
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 801, 175.00, 2, hotel_id, 'Non-AC' FROM hotel WHERE name = 'Downtown Suites' ON CONFLICT DO NOTHING;
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 802, 195.00, 2, hotel_id, 'AC' FROM hotel WHERE name = 'Downtown Suites' ON CONFLICT DO NOTHING;

-- Skyline Hotel
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 901, 280.00, 2, hotel_id, 'AC' FROM hotel WHERE name = 'Skyline Hotel' ON CONFLICT DO NOTHING;
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 902, 350.00, 4, hotel_id, 'Suite' FROM hotel WHERE name = 'Skyline Hotel' ON CONFLICT DO NOTHING;

-- Parkside Resort
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 1001, 160.00, 2, hotel_id, 'AC' FROM hotel WHERE name = 'Parkside Resort' ON CONFLICT DO NOTHING;
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 1002, 220.00, 3, hotel_id, 'Suite' FROM hotel WHERE name = 'Parkside Resort' ON CONFLICT DO NOTHING;

-- Amenity mappings for new hotels
INSERT INTO hotel_amenity (hotel_id, amenity_id)
SELECT h.hotel_id, a.amenity_id
FROM hotel h, amenities a
WHERE h.name = 'Grand Plaza' AND a.name IN ('WiFi','Breakfast','Gym','Pool')
ON CONFLICT DO NOTHING;

INSERT INTO hotel_amenity (hotel_id, amenity_id)
SELECT h.hotel_id, a.amenity_id
FROM hotel h, amenities a
WHERE h.name = 'Riverside Lodge' AND a.name IN ('WiFi','Parking')
ON CONFLICT DO NOTHING;

INSERT INTO hotel_amenity (hotel_id, amenity_id)
SELECT h.hotel_id, a.amenity_id
FROM hotel h, amenities a
WHERE h.name = 'Mountain View Inn' AND a.name IN ('WiFi','Breakfast','Parking')
ON CONFLICT DO NOTHING;

INSERT INTO hotel_amenity (hotel_id, amenity_id)
SELECT h.hotel_id, a.amenity_id
FROM hotel h, amenities a
WHERE h.name = 'Harbor Hotel' AND a.name IN ('WiFi','Pool','Breakfast')
ON CONFLICT DO NOTHING;

INSERT INTO hotel_amenity (hotel_id, amenity_id)
SELECT h.hotel_id, a.amenity_id
FROM hotel h, amenities a
WHERE h.name = 'Downtown Suites' AND a.name IN ('WiFi','Gym')
ON CONFLICT DO NOTHING;

INSERT INTO hotel_amenity (hotel_id, amenity_id)
SELECT h.hotel_id, a.amenity_id
FROM hotel h, amenities a
WHERE h.name = 'Skyline Hotel' AND a.name IN ('WiFi','Gym','Pool','Breakfast')
ON CONFLICT DO NOTHING;

INSERT INTO hotel_amenity (hotel_id, amenity_id)
SELECT h.hotel_id, a.amenity_id
FROM hotel h, amenities a
WHERE h.name = 'Parkside Resort' AND a.name IN ('WiFi','Breakfast','Parking')
ON CONFLICT DO NOTHING;

-- 7d) Dream Collection: explicit 3-star, 4-star, 5-star hotels in multiple cities
-- 4-star: The Dream Hotel - Gotham
INSERT INTO hotel (host_id, name, address, city, state, phone_number, email, total_rooms, zip_code, rating)
SELECT h.host_id, 'The Dream Hotel - Gotham', '12 Dream Lane', 'Gotham', 'State2', '212-555-0101', 'dream@gotham.example.com', 18, 54545, 4
FROM host h JOIN users u ON h.user_id = u.user_id
WHERE u.user_name = 'host2'
  AND NOT EXISTS (SELECT 1 FROM hotel ht WHERE ht.name = 'The Dream Hotel - Gotham');

INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 211, 180.00, 2, h.hotel_id, 'AC' FROM hotel h WHERE h.name = 'The Dream Hotel - Gotham'
ON CONFLICT DO NOTHING;
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 212, 230.00, 3, h.hotel_id, 'Suite' FROM hotel h WHERE h.name = 'The Dream Hotel - Gotham'
ON CONFLICT DO NOTHING;

INSERT INTO hotel_amenity (hotel_id, amenity_id)
SELECT h.hotel_id, a.amenity_id
FROM hotel h, amenities a
WHERE h.name = 'The Dream Hotel - Gotham' AND a.name IN ('WiFi','Breakfast')
ON CONFLICT DO NOTHING;

-- 3-star: The Dream Hotel - Star City
INSERT INTO hotel (host_id, name, address, city, state, phone_number, email, total_rooms, zip_code, rating)
SELECT h.host_id, 'The Dream Hotel - Star City', '88 Harbor Way', 'Star City', 'State3', '310-555-0102', 'dream@starcity.example.com', 14, 67979, 3
FROM host h JOIN users u ON h.user_id = u.user_id
WHERE u.user_name = 'host3'
  AND NOT EXISTS (SELECT 1 FROM hotel ht WHERE ht.name = 'The Dream Hotel - Star City');

INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 311, 140.00, 2, h.hotel_id, 'Non-AC' FROM hotel h WHERE h.name = 'The Dream Hotel - Star City'
ON CONFLICT DO NOTHING;
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 312, 165.00, 3, h.hotel_id, 'AC' FROM hotel h WHERE h.name = 'The Dream Hotel - Star City'
ON CONFLICT DO NOTHING;

INSERT INTO hotel_amenity (hotel_id, amenity_id)
SELECT h.hotel_id, a.amenity_id
FROM hotel h, amenities a
WHERE h.name = 'The Dream Hotel - Star City' AND a.name IN ('WiFi','Breakfast')
ON CONFLICT DO NOTHING;

-- 5-star: The Dream Hotel - Skyline
INSERT INTO hotel (host_id, name, address, city, state, phone_number, email, total_rooms, zip_code, rating)
SELECT h.host_id, 'The Dream Hotel - Skyline', '1 Vista Blvd', 'National City', 'State7', '415-555-0103', 'dream@skyline.example.com', 26, 60606, 5
FROM host h JOIN users u ON h.user_id = u.user_id
WHERE u.user_name = 'host9'
  AND NOT EXISTS (SELECT 1 FROM hotel ht WHERE ht.name = 'The Dream Hotel - Skyline');

INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 911, 320.00, 2, h.hotel_id, 'AC' FROM hotel h WHERE h.name = 'The Dream Hotel - Skyline'
ON CONFLICT DO NOTHING;
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 912, 420.00, 4, h.hotel_id, 'Suite' FROM hotel h WHERE h.name = 'The Dream Hotel - Skyline'
ON CONFLICT DO NOTHING;

INSERT INTO hotel_amenity (hotel_id, amenity_id)
SELECT h.hotel_id, a.amenity_id
FROM hotel h, amenities a
WHERE h.name = 'The Dream Hotel - Skyline' AND a.name IN ('WiFi','Breakfast','Gym','Pool')
ON CONFLICT DO NOTHING;

-- Sample login attempts
INSERT INTO login_attempts (user_id, login_time, login_success)
SELECT u.user_id, CURRENT_TIMESTAMP - INTERVAL '1 hour', TRUE
FROM users u WHERE u.user_name = 'admin'
  AND NOT EXISTS (
    SELECT 1 FROM login_attempts la WHERE la.user_id = u.user_id AND la.login_success = TRUE
  );

INSERT INTO login_attempts (user_id, login_time, login_success)
SELECT u.user_id, CURRENT_TIMESTAMP - INTERVAL '30 minutes', FALSE
FROM users u WHERE u.user_name = 'admin'
  AND NOT EXISTS (
    SELECT 1 FROM login_attempts la WHERE la.user_id = u.user_id AND la.login_success = FALSE
  );

-- Grants for application role (hotel_app)
-- Note: assumes role hotel_app already exists
GRANT CONNECT ON DATABASE hotel TO hotel_app;
GRANT USAGE ON SCHEMA public TO hotel_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO hotel_app;
GRANT USAGE, SELECT, UPDATE ON ALL SEQUENCES IN SCHEMA public TO hotel_app;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO hotel_app;

-- Future objects default privileges (owned by the current creator role)
ALTER DEFAULT PRIVILEGES IN SCHEMA public
  GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO hotel_app;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
  GRANT USAGE, SELECT, UPDATE ON SEQUENCES TO hotel_app;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
  GRANT EXECUTE ON FUNCTIONS TO hotel_app;

COMMIT;

-- Grants (optional if you use hotel_app role)
-- GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO hotel_app;
-- GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO hotel_app;
