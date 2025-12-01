-- Seed: Dream Hotels Collection (idempotent, no drops)
-- Purpose: Add 3-, 4-, and 5-star Dream hotels across cities with rooms and basic amenities.
-- Safe to run multiple times.

BEGIN;

-- Ensure base amenities exist
INSERT INTO amenities (name, description) VALUES
  ('WiFi', 'High-speed wireless internet'),
  ('Breakfast', 'Complimentary breakfast')
ON CONFLICT DO NOTHING;

-- Ensure a dedicated host exists to own Dream hotels
INSERT INTO users (user_name, password_hashed, first_name, last_name, role, email)
VALUES ('dreamhost', 'dream123', 'Dream', 'Host', 'host', 'dreamhost@example.com')
ON CONFLICT (user_name) DO NOTHING;

INSERT INTO host (user_id)
SELECT u.user_id
FROM users u
WHERE u.user_name = 'dreamhost'
  AND NOT EXISTS (SELECT 1 FROM host h WHERE h.user_id = u.user_id);

-- Helper: pick dreamhost host_id
WITH dh AS (
  SELECT h.host_id FROM host h JOIN users u ON h.user_id = u.user_id WHERE u.user_name = 'dreamhost'
)
-- The Dream Hotel (Metropolis, ~4.2)
INSERT INTO hotel (host_id, name, address, city, state, phone_number, email, total_rooms, zip_code, rating)
SELECT dh.host_id, 'The Dream Hotel', '100 Main St', 'Metropolis', 'State1', '111-222-3333', 'dream@metropolis.example.com', 10, 12345, 4.2
FROM dh
WHERE NOT EXISTS (SELECT 1 FROM hotel ht WHERE ht.name = 'The Dream Hotel');

-- The Dream Hotel - Gotham (4-star)
WITH dh AS (
  SELECT h.host_id FROM host h JOIN users u ON h.user_id = u.user_id WHERE u.user_name = 'dreamhost'
)
INSERT INTO hotel (host_id, name, address, city, state, phone_number, email, total_rooms, zip_code, rating)
SELECT dh.host_id, 'The Dream Hotel - Gotham', '12 Dream Lane', 'Gotham', 'State2', '212-555-0101', 'dream@gotham.example.com', 18, 54545, 4
FROM dh
WHERE NOT EXISTS (SELECT 1 FROM hotel ht WHERE ht.name = 'The Dream Hotel - Gotham');

-- The Dream Hotel - Star City (3-star)
WITH dh AS (
  SELECT h.host_id FROM host h JOIN users u ON h.user_id = u.user_id WHERE u.user_name = 'dreamhost'
)
INSERT INTO hotel (host_id, name, address, city, state, phone_number, email, total_rooms, zip_code, rating)
SELECT dh.host_id, 'The Dream Hotel - Star City', '88 Harbor Way', 'Star City', 'State3', '310-555-0102', 'dream@starcity.example.com', 14, 67979, 3
FROM dh
WHERE NOT EXISTS (SELECT 1 FROM hotel ht WHERE ht.name = 'The Dream Hotel - Star City');

-- The Dream Hotel - Skyline (5-star)
WITH dh AS (
  SELECT h.host_id FROM host h JOIN users u ON h.user_id = u.user_id WHERE u.user_name = 'dreamhost'
)
INSERT INTO hotel (host_id, name, address, city, state, phone_number, email, total_rooms, zip_code, rating)
SELECT dh.host_id, 'The Dream Hotel - Skyline', '1 Vista Blvd', 'National City', 'State7', '415-555-0103', 'dream@skyline.example.com', 26, 60606, 5
FROM dh
WHERE NOT EXISTS (SELECT 1 FROM hotel ht WHERE ht.name = 'The Dream Hotel - Skyline');

-- Rooms for each Dream hotel (2 per hotel)
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 101, 150.00, 2, h.hotel_id, 'AC' FROM hotel h WHERE h.name = 'The Dream Hotel'
ON CONFLICT DO NOTHING;
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 102, 180.00, 3, h.hotel_id, 'Non-AC' FROM hotel h WHERE h.name = 'The Dream Hotel'
ON CONFLICT DO NOTHING;

INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 211, 180.00, 2, h.hotel_id, 'AC' FROM hotel h WHERE h.name = 'The Dream Hotel - Gotham'
ON CONFLICT DO NOTHING;
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 212, 230.00, 3, h.hotel_id, 'Suite' FROM hotel h WHERE h.name = 'The Dream Hotel - Gotham'
ON CONFLICT DO NOTHING;

INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 311, 140.00, 2, h.hotel_id, 'Non-AC' FROM hotel h WHERE h.name = 'The Dream Hotel - Star City'
ON CONFLICT DO NOTHING;
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 312, 165.00, 3, h.hotel_id, 'AC' FROM hotel h WHERE h.name = 'The Dream Hotel - Star City'
ON CONFLICT DO NOTHING;

INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 911, 320.00, 2, h.hotel_id, 'AC' FROM hotel h WHERE h.name = 'The Dream Hotel - Skyline'
ON CONFLICT DO NOTHING;
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 912, 420.00, 4, h.hotel_id, 'Suite' FROM hotel h WHERE h.name = 'The Dream Hotel - Skyline'
ON CONFLICT DO NOTHING;

-- Map amenities (WiFi/Breakfast to all, Gym/Pool to 5-star)
INSERT INTO hotel_amenity (hotel_id, amenity_id)
SELECT h.hotel_id, a.amenity_id
FROM hotel h, amenities a
WHERE h.name IN ('The Dream Hotel', 'The Dream Hotel - Gotham', 'The Dream Hotel - Star City')
  AND a.name IN ('WiFi','Breakfast')
ON CONFLICT DO NOTHING;

INSERT INTO hotel_amenity (hotel_id, amenity_id)
SELECT h.hotel_id, a.amenity_id
FROM hotel h, amenities a
WHERE h.name = 'The Dream Hotel - Skyline'
  AND a.name IN ('WiFi','Breakfast','Gym','Pool')
ON CONFLICT DO NOTHING;

COMMIT;
-- Additional Dream hotels in Indian cities (Hyderabad, Mumbai, Delhi)
BEGIN;

-- Hyderabad (5-star)
WITH dh AS (
  SELECT h.host_id FROM host h JOIN users u ON h.user_id = u.user_id WHERE u.user_name = 'dreamhost'
)
INSERT INTO hotel (host_id, name, address, city, state, phone_number, email, total_rooms, zip_code, rating)
SELECT dh.host_id, 'The Dream Hotel - Hyderabad', '1 Jubilee Hills', 'Hyderabad', 'Telangana', '040-4000-5000', 'dream@hyderabad.example.com', 24, 500033, 5
FROM dh
WHERE NOT EXISTS (SELECT 1 FROM hotel ht WHERE ht.name = 'The Dream Hotel - Hyderabad');

INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 1101, 5200.00, 2, h.hotel_id, 'AC' FROM hotel h WHERE h.name = 'The Dream Hotel - Hyderabad'
ON CONFLICT DO NOTHING;
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 1102, 7200.00, 3, h.hotel_id, 'Suite' FROM hotel h WHERE h.name = 'The Dream Hotel - Hyderabad'
ON CONFLICT DO NOTHING;
INSERT INTO hotel_amenity (hotel_id, amenity_id)
SELECT h.hotel_id, a.amenity_id FROM hotel h, amenities a
WHERE h.name = 'The Dream Hotel - Hyderabad' AND a.name IN ('WiFi','Breakfast','Gym','Pool')
ON CONFLICT DO NOTHING;

-- Mumbai (4-star)
WITH dh AS (
  SELECT h.host_id FROM host h JOIN users u ON h.user_id = u.user_id WHERE u.user_name = 'dreamhost'
)
INSERT INTO hotel (host_id, name, address, city, state, phone_number, email, total_rooms, zip_code, rating)
SELECT dh.host_id, 'The Dream Hotel - Mumbai', '200 Marine Drive', 'Mumbai', 'Maharashtra', '022-2200-1100', 'dream@mumbai.example.com', 20, 400001, 4
FROM dh
WHERE NOT EXISTS (SELECT 1 FROM hotel ht WHERE ht.name = 'The Dream Hotel - Mumbai');

INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 1201, 4200.00, 2, h.hotel_id, 'AC' FROM hotel h WHERE h.name = 'The Dream Hotel - Mumbai'
ON CONFLICT DO NOTHING;
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 1202, 5600.00, 3, h.hotel_id, 'Suite' FROM hotel h WHERE h.name = 'The Dream Hotel - Mumbai'
ON CONFLICT DO NOTHING;
INSERT INTO hotel_amenity (hotel_id, amenity_id)
SELECT h.hotel_id, a.amenity_id FROM hotel h, amenities a
WHERE h.name = 'The Dream Hotel - Mumbai' AND a.name IN ('WiFi','Breakfast','Gym')
ON CONFLICT DO NOTHING;

-- Delhi (3-star)
WITH dh AS (
  SELECT h.host_id FROM host h JOIN users u ON h.user_id = u.user_id WHERE u.user_name = 'dreamhost'
)
INSERT INTO hotel (host_id, name, address, city, state, phone_number, email, total_rooms, zip_code, rating)
SELECT dh.host_id, 'The Dream Hotel - Delhi', '50 Connaught Place', 'Delhi', 'Delhi', '011-2300-3300', 'dream@delhi.example.com', 16, 110001, 3
FROM dh
WHERE NOT EXISTS (SELECT 1 FROM hotel ht WHERE ht.name = 'The Dream Hotel - Delhi');

INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 1301, 2800.00, 2, h.hotel_id, 'Non-AC' FROM hotel h WHERE h.name = 'The Dream Hotel - Delhi'
ON CONFLICT DO NOTHING;
INSERT INTO rooms (room_number, price, capacity, hotel_id, room_type)
SELECT 1302, 3400.00, 3, h.hotel_id, 'AC' FROM hotel h WHERE h.name = 'The Dream Hotel - Delhi'
ON CONFLICT DO NOTHING;
INSERT INTO hotel_amenity (hotel_id, amenity_id)
SELECT h.hotel_id, a.amenity_id FROM hotel h, amenities a
WHERE h.name = 'The Dream Hotel - Delhi' AND a.name IN ('WiFi','Breakfast')
ON CONFLICT DO NOTHING;

COMMIT;
