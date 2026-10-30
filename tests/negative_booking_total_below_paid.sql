USE tourism_crm;
START TRANSACTION;
UPDATE Booking
SET total_price_try = 10000.00
WHERE booking_id = 1;
ROLLBACK;
