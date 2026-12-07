BEGIN;
DO $guard$
BEGIN
  IF current_database() <> 'orbit_supervision_dev' THEN
    RAISE EXCEPTION 'Authentication migration targets orbit_supervision_dev only';
  END IF;
END
$guard$;

ALTER TABLE orbit_auth.accounts
  ADD COLUMN reported_faculty_department text
    CHECK (char_length(reported_faculty_department) BETWEEN 1 AND 100),
  ADD COLUMN reported_programme text
    CHECK (char_length(reported_programme) BETWEEN 1 AND 100);

GRANT INSERT (reported_faculty_department, reported_programme)
  ON orbit_auth.accounts TO orbit_auth_dev;
COMMIT;
