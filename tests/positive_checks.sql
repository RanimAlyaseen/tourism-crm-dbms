USE tourism_crm;

SELECT
  'nine base tables' AS test_name,
  IF(COUNT(*) = 9, 'PASS', CONCAT('FAIL: ', COUNT(*))) AS result
FROM information_schema.tables
WHERE table_schema = 'tourism_crm'
  AND table_type = 'BASE TABLE';

SELECT
  'three views' AS test_name,
  IF(COUNT(*) = 3, 'PASS', CONCAT('FAIL: ', COUNT(*))) AS result
FROM information_schema.views
WHERE table_schema = 'tourism_crm';

SELECT
  'two functions' AS test_name,
  IF(COUNT(*) = 2, 'PASS', CONCAT('FAIL: ', COUNT(*))) AS result
FROM information_schema.routines
WHERE routine_schema = 'tourism_crm'
  AND routine_type = 'FUNCTION';

SELECT
  'five payment triggers' AS test_name,
  IF(COUNT(*) = 5, 'PASS', CONCAT('FAIL: ', COUNT(*))) AS result
FROM information_schema.triggers
WHERE trigger_schema = 'tourism_crm';

SELECT
  'no demo credentials' AS test_name,
  IF(COUNT(*) = 0, 'PASS', CONCAT('FAIL: ', COUNT(*))) AS result
FROM AppUser;

SELECT
  'seed payment status synchronization' AS test_name,
  IF(
    SUM(payment_status = 'Paid') = 2
    AND SUM(payment_status = 'Partially Paid') = 3
    AND SUM(payment_status = 'Unpaid') = 1,
    'PASS',
    'FAIL'
  ) AS result
FROM Booking;

SELECT
  'cancelled lifecycle preserved' AS test_name,
  IF(status = 'Cancelled' AND payment_status = 'Partially Paid', 'PASS', 'FAIL') AS result
FROM Booking
WHERE booking_id = 6;

SELECT
  'balance functions' AS test_name,
  IF(fn_total_paid(1) = 15900.00 AND fn_remaining_balance(1) = 0.00, 'PASS', 'FAIL') AS result;

SELECT
  'monthly view exposes month' AS test_name,
  IF(COUNT(*) = 1 AND MIN(revenue_month) = '2025-02-01', 'PASS', 'FAIL') AS result
FROM v_monthly_revenue;

START TRANSACTION;

INSERT INTO Payment
  (booking_id, payment_date, amount, currency, method, reference)
VALUES
  (4, '2025-03-01', 1000.00, 'TRY', 'Test', 'TEST-STATUS-001');

SELECT
  'insert synchronizes payment status' AS test_name,
  IF(payment_status = 'Partially Paid', 'PASS', 'FAIL') AS result
FROM Booking
WHERE booking_id = 4;

UPDATE Payment
SET amount = 19400.00
WHERE reference = 'TEST-STATUS-001';

SELECT
  'update synchronizes payment status' AS test_name,
  IF(payment_status = 'Paid', 'PASS', 'FAIL') AS result
FROM Booking
WHERE booking_id = 4;

DELETE FROM Payment
WHERE reference = 'TEST-STATUS-001';

SELECT
  'delete synchronizes payment status' AS test_name,
  IF(payment_status = 'Unpaid', 'PASS', 'FAIL') AS result
FROM Booking
WHERE booking_id = 4;

ROLLBACK;

START TRANSACTION;

INSERT INTO Payment
  (booking_id, payment_date, amount, currency, method, reference)
VALUES
  (4, '2025-03-02', 500.00, 'TRY', 'Cash', NULL);

SELECT
  'nullable payment reference accepted' AS test_name,
  IF(
    COUNT(*) = 1
    AND MAX(reference IS NULL) = 1,
    'PASS',
    'FAIL'
  ) AS result
FROM Payment
WHERE booking_id = 4;

ROLLBACK;

SELECT
  'transaction rollback restores state' AS test_name,
  IF(
    fn_total_paid(4) = 0.00
    AND (SELECT payment_status FROM Booking WHERE booking_id = 4) = 'Unpaid',
    'PASS',
    'FAIL'
  ) AS result;

START TRANSACTION;

INSERT INTO Payment
  (booking_id, payment_date, amount, currency, method, reference)
VALUES
  (6, '2025-03-03', 100.00, 'TRY', 'Test', 'TEST-CANCELLED-001');

SELECT
  'cancelled lifecycle survives new payment' AS test_name,
  IF(
    status = 'Cancelled'
    AND payment_status = 'Partially Paid'
    AND fn_total_paid(6) = 5100.00,
    'PASS',
    'FAIL'
  ) AS result
FROM Booking
WHERE booking_id = 6;

ROLLBACK;

SELECT
  'cancelled payment test rolled back' AS test_name,
  IF(
    status = 'Cancelled'
    AND payment_status = 'Partially Paid'
    AND fn_total_paid(6) = 5000.00,
    'PASS',
    'FAIL'
  ) AS result
FROM Booking
WHERE booking_id = 6;
