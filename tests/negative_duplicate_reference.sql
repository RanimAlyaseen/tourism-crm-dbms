USE tourism_crm;
START TRANSACTION;
INSERT INTO Payment
  (booking_id, payment_date, amount, currency, method, reference)
VALUES
  (4, '2025-03-01', 100.00, 'TRY', 'Test', 'DEMO-TXN-001');
ROLLBACK;
