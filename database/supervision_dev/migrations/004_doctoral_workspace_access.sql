BEGIN;
DO $guard$
BEGIN
  IF current_database() <> 'orbit_supervision_dev' THEN
    RAISE EXCEPTION 'Doctoral workspace access targets orbit_supervision_dev only';
  END IF;
END
$guard$;

CREATE TABLE orbit_doctoral.account_links (
  account_id uuid PRIMARY KEY REFERENCES orbit_auth.accounts(id),
  candidate_matric text UNIQUE REFERENCES orbit_doctoral.candidates(matric),
  academic_id bigint UNIQUE REFERENCES orbit_doctoral.academics(id),
  verification_reference text NOT NULL CHECK (btrim(verification_reference) <> ''),
  verified_at timestamptz NOT NULL DEFAULT now(),
  CHECK (num_nonnulls(candidate_matric, academic_id) = 1)
);

CREATE FUNCTION orbit_doctoral.read_workspace(session_digest text)
RETURNS jsonb
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = pg_catalog
AS $workspace$
  WITH subject AS (
    SELECT l.candidate_matric,l.academic_id
    FROM orbit_auth.sessions s
    JOIN orbit_auth.accounts u ON u.id=s.account_id AND u.status='active'
    JOIN orbit_doctoral.account_links l ON l.account_id=u.id
    WHERE s.token_digest=session_digest AND s.expires_at>now()
  ), active_assignments AS (
    SELECT p.* FROM orbit_doctoral.academic_appointments p
    WHERE p.recorded_status='active' AND p.effective_from<=current_date
      AND (p.effective_to IS NULL OR p.effective_to>=current_date)
      AND nullif(btrim(p.approval_reference),'') IS NOT NULL
      AND (p.role='programme_director' OR nullif(btrim(p.acceptance_reference),'') IS NOT NULL)
  ), candidate_rows AS (
    SELECT c.id,c.matric,c.intake,c.recorded_status,c.recorded_progress,c.recorded_stage,
      p.name AS programme,f.name AS faculty
    FROM subject s JOIN orbit_doctoral.candidatures c ON c.matric=s.candidate_matric
    JOIN orbit_doctoral.programmes p ON p.code=c.programme_code
    JOIN orbit_doctoral.faculties f ON f.code=p.faculty_code
  ), academic_rows AS (
    SELECT r.role,r.case_reference,r.effective_from,r.effective_to,
      c.id,c.matric,person.full_name,p.name AS programme,f.name AS faculty
    FROM subject s JOIN active_assignments r ON r.academic_id=s.academic_id
    JOIN orbit_doctoral.candidatures c ON
      (r.role='programme_director' AND c.programme_code=r.programme_code)
      OR (r.role<>'programme_director' AND c.id=r.candidature_id)
    JOIN orbit_doctoral.candidates person ON person.matric=c.matric
    JOIN orbit_doctoral.programmes p ON p.code=c.programme_code
    JOIN orbit_doctoral.faculties f ON f.code=p.faculty_code
  )
  SELECT jsonb_build_object(
    'kind', CASE WHEN s.candidate_matric IS NOT NULL THEN 'candidate' ELSE 'academic' END,
    'name', coalesce(candidate.full_name,academic.full_name),
    'reference', coalesce(candidate.matric,academic.official_identifier),
    'email', candidate.email,
    'capabilities', coalesce((
      SELECT jsonb_agg(DISTINCT r.role) FROM active_assignments r WHERE r.academic_id=s.academic_id
    ),'[]'::jsonb),
    'candidatures', coalesce((
      SELECT jsonb_agg(to_jsonb(c) || jsonb_build_object('supervisors',coalesce((
        SELECT jsonb_agg(jsonb_build_object('role',r.role,'name',a.full_name) ORDER BY r.role,a.id)
        FROM active_assignments r JOIN orbit_doctoral.academics a ON a.id=r.academic_id
        WHERE r.candidature_id=c.id AND r.role IN ('main_supervisor','co_supervisor')
      ),'[]'::jsonb)) ORDER BY c.id)
      FROM candidate_rows c
    ),'[]'::jsonb),
    'assignments', coalesce((
      SELECT jsonb_agg(to_jsonb(r) ORDER BY r.role,r.id,r.case_reference) FROM academic_rows r
    ),'[]'::jsonb)
  )
  FROM subject s
  LEFT JOIN orbit_doctoral.candidates candidate ON candidate.matric=s.candidate_matric
  LEFT JOIN orbit_doctoral.academics academic ON academic.id=s.academic_id;
$workspace$;

REVOKE ALL ON FUNCTION orbit_doctoral.read_workspace(text) FROM PUBLIC;
-- Application access is enabled only after separate approval. Grant EXECUTE
-- on this function and schema USAGE; do not grant SELECT on private tables.
COMMIT;
