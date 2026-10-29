USE tourism_crm;
START TRANSACTION;
UPDATE Payment
SET booking_id = 4
WHERE reference = 'DEMO-TXN-003';
ROLLBACK;
