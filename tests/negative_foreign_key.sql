USE tourism_crm;
START TRANSACTION;
INSERT INTO Payment
  (booking_id, payment_date, amount, currency, method, reference)
VALUES
  (9999, '2025-03-01', 100.00, 'TRY', 'Test', 'TEST-BAD-FK');
ROLLBACK;
