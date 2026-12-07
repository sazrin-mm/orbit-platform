BEGIN;
DO $guard$
BEGIN
  IF current_database() <> 'orbit_supervision_dev' THEN
    RAISE EXCEPTION 'Registration migration targets orbit_supervision_dev only';
  END IF;
END
$guard$;

ALTER TABLE orbit_auth.accounts
  DROP CONSTRAINT accounts_email_check,
  DROP CONSTRAINT accounts_contact_check,
  DROP CONSTRAINT accounts_category_check,
  ADD CONSTRAINT accounts_email_check
    CHECK (email = lower(email) AND email ~ '^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$'),
  ADD CONSTRAINT accounts_contact_check
    CHECK (contact ~ '^[+](120255501[0-9]{2}|601(1[0-9]{8}|[02-46-9][0-9]{7}))$'),
  ADD CONSTRAINT accounts_category_check
    CHECK (category IN ('general','admin','student','staff','external'));

COMMIT;
