\set ON_ERROR_STOP on
BEGIN;
DO $guard$
BEGIN
  IF current_database() <> 'orbit_supervision_dev' THEN
    RAISE EXCEPTION 'Synthetic seed is restricted to orbit_supervision_dev';
  END IF;
END
$guard$;

-- Inspect the live column types and key definitions before inserting fixtures.
SELECT table_name, column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema='orbit' ORDER BY table_name, ordinal_position;
SELECT r.relname AS table_name, pg_get_constraintdef(c.oid) AS key_definition
FROM pg_constraint c JOIN pg_class r ON r.oid=c.conrelid
JOIN pg_namespace n ON n.oid=r.relnamespace
WHERE n.nspname='orbit' AND c.contype IN ('p','f') ORDER BY 1,2;

SELECT pg_advisory_xact_lock(95296);
INSERT INTO orbit.faculties (code,name) VALUES
  ('SYN-ORB-FAC','Synthetic Faculty of Research')
ON CONFLICT (code) DO NOTHING;
INSERT INTO orbit.programmes (code,name,faculty_code,qualification_level) VALUES
  ('SYN-ORB-PHD','Synthetic Doctorate in Systems Research','SYN-ORB-FAC',6),
  ('SYN-ORB-MSC','Synthetic Master of Research','SYN-ORB-FAC',5)
ON CONFLICT (code) DO NOTHING;
INSERT INTO orbit.academics (academic_reference,full_name) VALUES
  ('SYN-ORB-SUP-A','Synthetic Supervisor A'),
  ('SYN-ORB-SUP-B','Synthetic Supervisor B'),
  ('SYN-ORB-SUP-EMPTY','Synthetic Supervisor Empty')
ON CONFLICT (academic_reference) DO NOTHING;
INSERT INTO orbit.candidates (candidate_number,full_name) VALUES
  ('SYN-ORB-CAND-01','Synthetic Candidate One'),
  ('SYN-ORB-CAND-02','Synthetic Candidate Two'),
  ('SYN-ORB-CAND-03','Synthetic Candidate Three'),
  ('SYN-ORB-CAND-04','Synthetic Candidate Four')
ON CONFLICT (candidate_number) DO NOTHING;
INSERT INTO orbit.candidatures (candidature_reference,candidate_id,programme_id)
SELECT f.reference,c.id,p.id
FROM (VALUES
  ('SYN-ORB-CANDIDATURE-01','SYN-ORB-CAND-01','SYN-ORB-PHD'),
  ('SYN-ORB-CANDIDATURE-02','SYN-ORB-CAND-02','SYN-ORB-PHD'),
  ('SYN-ORB-CANDIDATURE-03','SYN-ORB-CAND-03','SYN-ORB-PHD'),
  ('SYN-ORB-CANDIDATURE-04','SYN-ORB-CAND-04','SYN-ORB-MSC')
) AS f(reference,candidate,programme)
JOIN orbit.candidates c ON c.candidate_number=f.candidate
JOIN orbit.programmes p ON p.code=f.programme
ON CONFLICT (candidature_reference) DO NOTHING;
INSERT INTO orbit.supervisory_appointments
  (candidature_id,academic_id,supervisor_role,is_active)
SELECT c.id,a.id,f.role,f.active
FROM (VALUES
  ('SYN-ORB-CANDIDATURE-01','SYN-ORB-SUP-A','Main',true),
  ('SYN-ORB-CANDIDATURE-02','SYN-ORB-SUP-A','Main',true),
  ('SYN-ORB-CANDIDATURE-02','SYN-ORB-SUP-B','Co',true),
  ('SYN-ORB-CANDIDATURE-03','SYN-ORB-SUP-B','Main',true),
  ('SYN-ORB-CANDIDATURE-03','SYN-ORB-SUP-A','Co',false),
  ('SYN-ORB-CANDIDATURE-04','SYN-ORB-SUP-A','Main',true)
) AS f(reference,academic,role,active)
JOIN orbit.candidatures c ON c.candidature_reference=f.reference
JOIN orbit.academics a ON a.academic_reference=f.academic
WHERE NOT EXISTS (
  SELECT FROM orbit.supervisory_appointments s
  WHERE s.candidature_id=c.id AND s.academic_id=a.id
    AND s.supervisor_role=f.role AND s.is_active IS NOT DISTINCT FROM f.active
);
COMMIT;
SELECT count(*) AS synthetic_appointments
FROM orbit.supervisory_appointments s
JOIN orbit.academics a ON a.id=s.academic_id
JOIN orbit.candidatures c ON c.id=s.candidature_id
WHERE a.academic_reference LIKE 'SYN-ORB-SUP-%'
  AND c.candidature_reference LIKE 'SYN-ORB-CANDIDATURE-%';
