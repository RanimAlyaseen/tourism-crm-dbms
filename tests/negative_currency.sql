USE tourism_crm;
START TRANSACTION;
INSERT INTO Payment
  (booking_id, payment_date, amount, currency, method, reference)
VALUES
  (2, '2025-03-01', 100.00, 'USD', 'Test', 'TEST-BAD-CURRENCY');
ROLLBACK;
