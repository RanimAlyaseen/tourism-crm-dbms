USE tourism_crm;

DELIMITER $$

CREATE FUNCTION fn_total_paid(p_booking_id INT UNSIGNED)
RETURNS DECIMAL(12,2)
NOT DETERMINISTIC
READS SQL DATA
BEGIN
  DECLARE v_total DECIMAL(12,2);

  SELECT paid_amount_try
    INTO v_total
    FROM Booking
   WHERE booking_id = p_booking_id;

  RETURN v_total;
END$$

CREATE FUNCTION fn_remaining_balance(p_booking_id INT UNSIGNED)
RETURNS DECIMAL(12,2)
NOT DETERMINISTIC
READS SQL DATA
BEGIN
  DECLARE v_remaining DECIMAL(12,2);

  SELECT total_price_try - paid_amount_try
    INTO v_remaining
    FROM Booking
   WHERE booking_id = p_booking_id;

  RETURN v_remaining;
END$$

DELIMITER ;
