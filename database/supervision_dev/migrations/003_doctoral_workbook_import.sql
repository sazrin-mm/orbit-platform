BEGIN;
DO $guard$
BEGIN
  IF current_database() <> 'orbit_supervision_dev' THEN
    RAISE EXCEPTION 'Doctoral import targets orbit_supervision_dev only';
  END IF;
END
$guard$;

CREATE SCHEMA orbit_doctoral;
REVOKE ALL ON SCHEMA orbit_doctoral FROM PUBLIC;

CREATE TABLE orbit_doctoral.imports (
  sha256 text PRIMARY KEY CHECK (sha256 ~ '^[a-f0-9]{64}$'),
  source_filename text NOT NULL,
  imported_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE orbit_doctoral.source_rows (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  import_sha256 text NOT NULL REFERENCES orbit_doctoral.imports,
  sheet text NOT NULL,
  row_number integer NOT NULL CHECK (row_number > 1),
  fields jsonb NOT NULL CHECK (jsonb_typeof(fields) = 'object'),
  error_columns text[] NOT NULL DEFAULT '{}',
  UNIQUE (import_sha256, sheet, row_number)
);

CREATE TABLE orbit_doctoral.exceptions (
  source_row_id bigint NOT NULL REFERENCES orbit_doctoral.source_rows,
  reason text NOT NULL,
  PRIMARY KEY (source_row_id, reason)
);

CREATE TABLE orbit_doctoral.faculties (
  code text PRIMARY KEY,
  name text NOT NULL,
  source_row_id bigint NOT NULL REFERENCES orbit_doctoral.source_rows
);

CREATE TABLE orbit_doctoral.programmes (
  code text PRIMARY KEY,
  name text NOT NULL,
  faculty_code text NOT NULL REFERENCES orbit_doctoral.faculties,
  qualification_level smallint NOT NULL CHECK (qualification_level = 6),
  source_row_id bigint NOT NULL REFERENCES orbit_doctoral.source_rows
);

CREATE TABLE orbit_doctoral.candidates (
  matric text PRIMARY KEY,
  full_name text NOT NULL,
  email text,
  source_row_id bigint NOT NULL REFERENCES orbit_doctoral.source_rows
);

CREATE TABLE orbit_doctoral.candidatures (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  matric text NOT NULL REFERENCES orbit_doctoral.candidates,
  programme_code text NOT NULL REFERENCES orbit_doctoral.programmes,
  intake text NOT NULL,
  recorded_status text,
  recorded_progress text,
  recorded_stage text,
  source_row_id bigint NOT NULL UNIQUE REFERENCES orbit_doctoral.source_rows,
  UNIQUE (matric, programme_code, intake)
);
CREATE INDEX doctoral_candidatures_matric_idx ON orbit_doctoral.candidatures (matric, programme_code);

CREATE TABLE orbit_doctoral.academics (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  identifier_type text NOT NULL CHECK (identifier_type IN ('staff_id', 'verified_external_id')),
  official_identifier text NOT NULL CHECK (btrim(official_identifier) <> ''),
  full_name text NOT NULL,
  verification_reference text NOT NULL CHECK (btrim(verification_reference) <> ''),
  source_row_id bigint REFERENCES orbit_doctoral.source_rows,
  UNIQUE (identifier_type, official_identifier)
);

CREATE TABLE orbit_doctoral.academic_appointments (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  academic_id bigint NOT NULL REFERENCES orbit_doctoral.academics,
  candidature_id bigint REFERENCES orbit_doctoral.candidatures,
  programme_code text REFERENCES orbit_doctoral.programmes,
  role text NOT NULL CHECK (role IN ('main_supervisor','co_supervisor','assessor','examiner','programme_director')),
  appointment_reference text NOT NULL UNIQUE CHECK (btrim(appointment_reference) <> ''),
  case_reference text,
  effective_from date,
  effective_to date CHECK (effective_to IS NULL OR effective_from IS NULL OR effective_to >= effective_from),
  recorded_status text,
  approval_reference text,
  approval_recorded_on date,
  acceptance_reference text,
  acceptance_recorded_on date,
  source_row_id bigint NOT NULL REFERENCES orbit_doctoral.source_rows,
  source_slot text NOT NULL,
  verification_reference text NOT NULL CHECK (btrim(verification_reference) <> ''),
  CHECK (
    (role = 'programme_director' AND programme_code IS NOT NULL AND candidature_id IS NULL)
    OR (role <> 'programme_director' AND candidature_id IS NOT NULL)
  ),
  CHECK (role NOT IN ('assessor','examiner') OR case_reference IS NOT NULL),
  UNIQUE (source_row_id, source_slot)
);
CREATE INDEX doctoral_appointments_academic_idx ON orbit_doctoral.academic_appointments (academic_id, role);
CREATE INDEX doctoral_appointments_candidature_idx ON orbit_doctoral.academic_appointments (candidature_id);

CREATE TABLE orbit_doctoral.exception_reviews (
  source_row_id bigint NOT NULL,
  reason text NOT NULL,
  reviewed_at timestamptz NOT NULL DEFAULT now(),
  reviewed_by name NOT NULL DEFAULT current_user,
  evidence_reference text NOT NULL CHECK (btrim(evidence_reference) <> ''),
  disposition text NOT NULL CHECK (disposition IN ('confirmed','superseded','cannot_resolve')),
  appointment_id bigint REFERENCES orbit_doctoral.academic_appointments,
  PRIMARY KEY (source_row_id, reason),
  FOREIGN KEY (source_row_id, reason)
    REFERENCES orbit_doctoral.exceptions (source_row_id, reason)
);

DO $isolation$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_namespace n
    CROSS JOIN LATERAL aclexplode(coalesce(n.nspacl, acldefault('n', n.nspowner))) a
    WHERE n.nspname = 'orbit_doctoral' AND a.grantee <> n.nspowner
  ) OR EXISTS (
    SELECT 1 FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    CROSS JOIN LATERAL aclexplode(coalesce(c.relacl,
      acldefault(CASE WHEN c.relkind = 'S' THEN 's'::"char" ELSE 'r'::"char" END, c.relowner))) a
    WHERE n.nspname = 'orbit_doctoral' AND c.relkind IN ('r', 'S')
      AND a.grantee <> c.relowner
  ) OR has_schema_privilege('orbit_auth_dev', 'orbit_doctoral', 'USAGE')
    OR has_schema_privilege('orbit_supervision_read', 'orbit_doctoral', 'USAGE') THEN
    RAISE EXCEPTION 'Unexpected privileges on doctoral import objects';
  END IF;
END
$isolation$;

COMMIT;
