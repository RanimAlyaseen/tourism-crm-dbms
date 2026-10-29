USE tourism_crm;
START TRANSACTION;
INSERT INTO Review
  (booking_id, customer_id, rating, comment, source)
VALUES
  (4, 4, 6, 'Rating outside the permitted domain.', 'Test');
ROLLBACK;
