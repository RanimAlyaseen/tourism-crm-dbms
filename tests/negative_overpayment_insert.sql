USE tourism_crm;
START TRANSACTION;
INSERT INTO Payment
  (booking_id, payment_date, amount, currency, method, reference)
VALUES
  (5, '2025-03-01', 30000.00, 'TRY', 'Test', 'TEST-OVERPAY-INSERT');
ROLLBACK;
