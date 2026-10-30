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

  SELECT total_price_try, paid_amount_try
    INTO v_booking_total, v_current_paid
    FROM Booking
   WHERE booking_id = NEW.booking_id
   FOR UPDATE;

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
  DECLARE v_current_paid DECIMAL(12,2);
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

  SELECT total_price_try, paid_amount_try
    INTO v_booking_total, v_current_paid
    FROM Booking
   WHERE booking_id = NEW.booking_id
   FOR UPDATE;

  SET v_other_payments = v_current_paid - OLD.amount;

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
       WHEN paid_amount_try + NEW.amount = total_price_try THEN 'Paid'
       ELSE 'Partially Paid'
     END,
         paid_amount_try = paid_amount_try + NEW.amount
   WHERE booking_id = NEW.booking_id;
END$$

CREATE TRIGGER trg_sync_payment_status_after_update
AFTER UPDATE ON Payment
FOR EACH ROW
BEGIN
  UPDATE Booking
     SET payment_status = CASE
       WHEN paid_amount_try + NEW.amount - OLD.amount = 0 THEN 'Unpaid'
       WHEN paid_amount_try + NEW.amount - OLD.amount = total_price_try THEN 'Paid'
       ELSE 'Partially Paid'
     END,
         paid_amount_try = paid_amount_try + NEW.amount - OLD.amount
   WHERE booking_id = NEW.booking_id;
END$$

CREATE TRIGGER trg_sync_payment_status_after_delete
AFTER DELETE ON Payment
FOR EACH ROW
BEGIN
  UPDATE Booking
     SET payment_status = CASE
       WHEN paid_amount_try - OLD.amount = 0 THEN 'Unpaid'
       WHEN paid_amount_try - OLD.amount = total_price_try THEN 'Paid'
       ELSE 'Partially Paid'
     END,
         paid_amount_try = paid_amount_try - OLD.amount
   WHERE booking_id = OLD.booking_id;
END$$

-- Prevent a direct booking-total change from creating a balance below zero.
-- The paid accumulator is maintained under the same booking-row lock used by
-- Payment validation, so this check uses the latest committed financial state.
CREATE TRIGGER trg_validate_booking_total_update
BEFORE UPDATE ON Booking
FOR EACH ROW
BEGIN
  IF NEW.total_price_try <> OLD.total_price_try THEN
    IF NEW.total_price_try < OLD.paid_amount_try THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Booking update rejected: total cannot be below recorded payments.';
    END IF;

    SET NEW.payment_status = CASE
      WHEN OLD.paid_amount_try = 0 THEN 'Unpaid'
      WHEN OLD.paid_amount_try = NEW.total_price_try THEN 'Paid'
      ELSE 'Partially Paid'
    END;
  END IF;
END$$

DELIMITER ;
