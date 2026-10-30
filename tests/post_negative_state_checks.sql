USE tourism_crm;

SELECT
  'negative tests left payment fixtures unchanged' AS test_name,
  IF(
    COUNT(*) = 6
    AND SUM(amount) = 52300.00
    AND SUM(reference LIKE 'TEST-%') = 0,
    'PASS',
    'FAIL'
  ) AS result
FROM Payment;

SELECT
  'negative tests left reviews unchanged' AS test_name,
  IF(COUNT(*) = 3, 'PASS', 'FAIL') AS result
FROM Review;

SELECT
  'negative tests left app users empty' AS test_name,
  IF(COUNT(*) = 0, 'PASS', 'FAIL') AS result
FROM AppUser;

SELECT
  'negative update did not alter seed payment' AS test_name,
  IF(
    amount = 10000.00
    AND booking_id = 2,
    'PASS',
    'FAIL'
  ) AS result
FROM Payment
WHERE reference = 'DEMO-TXN-003';

SELECT
  'booking total rejection left financial state unchanged' AS test_name,
  IF(
    total_price_try = 15900.00
    AND paid_amount_try = 15900.00
    AND payment_status = 'Paid',
    'PASS',
    'FAIL'
  ) AS result
FROM Booking
WHERE booking_id = 1;
