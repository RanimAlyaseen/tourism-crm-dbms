USE tourism_crm;

START TRANSACTION;

-- Publication-safe synthetic fixtures. Names, email addresses, and telephone
-- numbers are intentionally non-real examples reserved for documentation.
INSERT INTO Customer
  (full_name, email, phone, nationality, preferred_language)
VALUES
  ('Demo Customer 01', 'customer01@example.test', '+90 555 000 1001', 'Example', 'English'),
  ('Demo Customer 02', 'customer02@example.test', '+90 555 000 1002', 'Example', 'Turkish'),
  ('Demo Customer 03', 'customer03@example.test', '+90 555 000 1003', 'Example', 'Arabic'),
  ('Demo Customer 04', 'customer04@example.test', '+90 555 000 1004', 'Example', 'English'),
  ('Demo Customer 05', 'customer05@example.test', '+90 555 000 1005', 'Example', 'Turkish'),
  ('Demo Customer 06', 'customer06@example.test', '+90 555 000 1006', 'Example', 'Arabic');

INSERT INTO Agent
  (full_name, email, phone, branch, role, hire_date, is_active)
VALUES
  ('Demo Agent 01', 'agent01@example.test', '+90 555 000 2001', 'Istanbul', 'Senior Agent', '2020-05-12', TRUE),
  ('Demo Agent 02', 'agent02@example.test', '+90 555 000 2002', 'Ankara', 'Travel Consultant', '2022-03-18', TRUE),
  ('Demo Agent 03', 'agent03@example.test', '+90 555 000 2003', 'Izmir', 'Sales Agent', '2021-09-05', TRUE),
  ('Demo Agent 04', 'agent04@example.test', '+90 555 000 2004', 'Antalya', 'Junior Agent', '2023-02-10', TRUE);

INSERT INTO Package
  (title, destination, duration_days, base_price_try, season, is_active)
VALUES
  ('Istanbul City Break', 'Turkey - Istanbul', 4, 8200.00, 'Spring', TRUE),
  ('Cappadocia Discovery', 'Turkey - Cappadocia', 3, 6700.00, 'Summer', TRUE),
  ('Antalya Beach Holiday', 'Turkey - Antalya', 6, 9800.00, 'Summer', TRUE),
  ('Aegean Heritage Tour', 'Turkey - Aegean Region', 5, 14200.00, 'Autumn', TRUE),
  ('Istanbul and Bursa', 'Turkey - Istanbul and Bursa', 5, 9100.00, 'Spring', TRUE),
  ('Black Sea Explorer', 'Turkey - Black Sea Region', 7, 12500.00, 'Summer', TRUE);

INSERT INTO ExchangeRate (rate_date, try_to_usd)
VALUES
  ('2025-01-01', 0.034000),
  ('2025-02-01', 0.032800),
  ('2025-03-01', 0.031900);

INSERT INTO `Lead`
  (full_name, email, phone, source, status, agent_id)
VALUES
  ('Demo Lead 01', 'lead01@example.test', '+90 555 000 3001', 'Website', 'New', 1),
  ('Demo Lead 02', 'lead02@example.test', '+90 555 000 3002', 'Referral', 'Contacted', 2),
  ('Demo Lead 03', 'lead03@example.test', '+90 555 000 3003', 'Social Media', 'Interested', 3),
  ('Demo Lead 04', 'lead04@example.test', '+90 555 000 3004', 'Website', 'Qualified', 4),
  ('Demo Lead 05', 'lead05@example.test', '+90 555 000 3005', 'Campaign', 'Lost', 1),
  ('Demo Lead 06', 'lead06@example.test', '+90 555 000 3006', 'Referral', 'Converted', 2);

INSERT INTO Booking
  (customer_id, agent_id, package_id, rate_id, booking_date,
   travel_start, travel_end, adults_count, children_count,
   discount_amount_try, total_price_try, status, notes)
VALUES
  (1, 1, 1, 1, '2025-02-01', '2025-03-05', '2025-03-09', 2, 0, 500.00, 15900.00, 'Completed', 'Synthetic completed booking.'),
  (2, 2, 2, 1, '2025-02-03', '2025-04-01', '2025-04-04', 2, 2, 0.00, 31000.00, 'Confirmed', 'Synthetic family booking.'),
  (3, 3, 3, 2, '2025-02-05', '2025-05-10', '2025-05-16', 1, 0, 300.00, 6400.00, 'Completed', NULL),
  (4, 4, 4, 2, '2025-02-07', '2025-06-15', '2025-06-20', 2, 1, 700.00, 19400.00, 'Pending', NULL),
  (5, 1, 5, 2, '2025-02-10', '2025-07-02', '2025-07-07', 3, 0, 0.00, 42600.00, 'Confirmed', NULL),
  (6, 2, 6, 3, '2025-02-12', '2025-03-20', '2025-03-27', 1, 1, 200.00, 14400.00, 'Cancelled', 'Synthetic cancelled booking; refund policy is out of scope.');

INSERT INTO Payment
  (booking_id, payment_date, amount, currency, method, reference)
VALUES
  (1, '2025-02-02', 5000.00, 'TRY', 'Credit Card', 'DEMO-TXN-001'),
  (1, '2025-02-15', 10900.00, 'TRY', 'Credit Card', 'DEMO-TXN-002'),
  (2, '2025-02-05', 10000.00, 'TRY', 'Bank Transfer', 'DEMO-TXN-003'),
  (3, '2025-02-06', 6400.00, 'TRY', 'Cash', 'DEMO-TXN-004'),
  (5, '2025-02-15', 15000.00, 'TRY', 'Credit Card', 'DEMO-TXN-005'),
  (6, '2025-02-16', 5000.00, 'TRY', 'Bank Transfer', 'DEMO-TXN-006');

INSERT INTO Review
  (booking_id, customer_id, rating, comment, source, media_url)
VALUES
  (1, 1, 5, 'Synthetic review: itinerary and support were excellent.', 'Website', NULL),
  (2, 2, 4, 'Synthetic review: clear booking communication.', 'Website', NULL),
  (3, 3, 5, 'Synthetic review: well-organized package.', 'Website', NULL);

-- AppUser intentionally receives no seed rows. A real application must create
-- adaptive password hashes (for example Argon2id or bcrypt) outside MySQL.

COMMIT;
