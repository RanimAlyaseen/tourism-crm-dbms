USE tourism_crm;
START TRANSACTION;
INSERT INTO Review
  (booking_id, customer_id, rating, comment, source)
VALUES
  (4, 2, 5, 'This booking belongs to another customer.', 'Test');
ROLLBACK;
