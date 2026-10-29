USE tourism_crm;

DELIMITER $$

CREATE FUNCTION fn_total_paid(p_booking_id INT UNSIGNED)
RETURNS DECIMAL(12,2)
NOT DETERMINISTIC
READS SQL DATA
BEGIN
  DECLARE v_total DECIMAL(12,2);

  SELECT COALESCE(SUM(amount), 0)
    INTO v_total
    FROM Payment
   WHERE booking_id = p_booking_id;

  RETURN v_total;
END$$

CREATE FUNCTION fn_remaining_balance(p_booking_id INT UNSIGNED)
RETURNS DECIMAL(12,2)
NOT DETERMINISTIC
READS SQL DATA
BEGIN
  DECLARE v_total_price DECIMAL(12,2);

  SELECT total_price_try
    INTO v_total_price
    FROM Booking
   WHERE booking_id = p_booking_id;

  RETURN v_total_price - fn_total_paid(p_booking_id);
END$$

DELIMITER ;
