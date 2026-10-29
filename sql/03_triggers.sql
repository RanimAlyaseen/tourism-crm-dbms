USE tourism_crm;

DELIMITER $$

-- Original behavior retained and strengthened: validate every inserted payment.
-- Locking the booking row serializes concurrent payments for the same booking.
CREATE TRIGGER trg_prevent_overpayment
BEFORE INSERT ON Payment
FOR EACH ROW
BEGIN
  DECLARE v_booking_total DECIMAL(12,2);
  DECLARE v_current_paid DECIMAL(12,2);

  IF NEW.amount <= 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Payment rejected: amount must be positive.';
  END IF;

  IF NEW.currency <> 'TRY' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Payment rejected: booking totals are denominated in TRY.';
  END IF;

  SELECT total_price_try
    INTO v_booking_total
    FROM Booking
   WHERE booking_id = NEW.booking_id
   FOR UPDATE;

  SELECT COALESCE(SUM(amount), 0)
    INTO v_current_paid
    FROM Payment
   WHERE booking_id = NEW.booking_id;

  IF NEW.amount > v_booking_total - v_current_paid THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Payment rejected: amount exceeds remaining balance.';
  END IF;
END$$

-- Update validation closes the original loophole that allowed an existing
-- payment to be increased beyond the booking total.
CREATE TRIGGER trg_validate_payment_update
BEFORE UPDATE ON Payment
FOR EACH ROW
BEGIN
  DECLARE v_booking_total DECIMAL(12,2);
  DECLARE v_other_payments DECIMAL(12,2);

  IF NEW.booking_id <> OLD.booking_id THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Payment rejected: booking_id is immutable.';
  END IF;

  IF NEW.amount <= 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Payment rejected: amount must be positive.';
  END IF;

  IF NEW.currency <> 'TRY' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Payment rejected: booking totals are denominated in TRY.';
  END IF;

  SELECT total_price_try
    INTO v_booking_total
    FROM Booking
   WHERE booking_id = NEW.booking_id
   FOR UPDATE;

  SELECT COALESCE(SUM(amount), 0)
    INTO v_other_payments
    FROM Payment
   WHERE booking_id = NEW.booking_id
     AND payment_id <> OLD.payment_id;

  IF NEW.amount > v_booking_total - v_other_payments THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Payment rejected: amount exceeds remaining balance.';
  END IF;
END$$

-- Booking lifecycle status and payment status are separate concerns.
CREATE TRIGGER trg_update_booking_status
AFTER INSERT ON Payment
FOR EACH ROW
BEGIN
  UPDATE Booking
     SET payment_status = CASE
       WHEN fn_total_paid(NEW.booking_id) = 0 THEN 'Unpaid'
       WHEN fn_remaining_balance(NEW.booking_id) = 0 THEN 'Paid'
       ELSE 'Partially Paid'
     END
   WHERE booking_id = NEW.booking_id;
END$$

CREATE TRIGGER trg_sync_payment_status_after_update
AFTER UPDATE ON Payment
FOR EACH ROW
BEGIN
  UPDATE Booking
     SET payment_status = CASE
       WHEN fn_total_paid(NEW.booking_id) = 0 THEN 'Unpaid'
       WHEN fn_remaining_balance(NEW.booking_id) = 0 THEN 'Paid'
       ELSE 'Partially Paid'
     END
   WHERE booking_id = NEW.booking_id;
END$$

CREATE TRIGGER trg_sync_payment_status_after_delete
AFTER DELETE ON Payment
FOR EACH ROW
BEGIN
  UPDATE Booking
     SET payment_status = CASE
       WHEN fn_total_paid(OLD.booking_id) = 0 THEN 'Unpaid'
       WHEN fn_remaining_balance(OLD.booking_id) = 0 THEN 'Paid'
       ELSE 'Partially Paid'
     END
   WHERE booking_id = OLD.booking_id;
END$$

DELIMITER ;
