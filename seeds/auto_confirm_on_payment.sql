-- Seed: Auto-confirm booking on payment (idempotent)
BEGIN;

CREATE OR REPLACE FUNCTION trg_confirm_booking_on_payment()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.payment_status IS NOT NULL AND lower(NEW.payment_status) = 'completed' THEN
    UPDATE bookings
       SET status = 'confirmed'
     WHERE booking_id = NEW.booking_id
       AND status <> 'cancelled';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS payment_status_confirm ON payment_details;
CREATE TRIGGER payment_status_confirm
AFTER INSERT OR UPDATE OF payment_status ON payment_details
FOR EACH ROW
EXECUTE FUNCTION trg_confirm_booking_on_payment();

COMMIT;
