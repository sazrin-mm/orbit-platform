BEGIN;

CREATE SCHEMA orbit;

CREATE TABLE orbit.faculties (
    code text PRIMARY KEY,
    name text NOT NULL
);

CREATE TABLE orbit.programmes (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code text NOT NULL UNIQUE,
    name text NOT NULL,
    faculty_code text NOT NULL REFERENCES orbit.faculties (code),
    qualification_level smallint NOT NULL
);

CREATE TABLE orbit.academics (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    academic_reference text NOT NULL UNIQUE,
    full_name text NOT NULL
);

CREATE TABLE orbit.candidates (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    candidate_number text NOT NULL UNIQUE,
    full_name text NOT NULL
);

CREATE TABLE orbit.candidatures (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    candidature_reference text NOT NULL UNIQUE,
    candidate_id bigint NOT NULL REFERENCES orbit.candidates (id),
    programme_id bigint NOT NULL REFERENCES orbit.programmes (id)
);

CREATE TABLE orbit.supervisory_appointments (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    candidature_id bigint NOT NULL REFERENCES orbit.candidatures (id),
    academic_id bigint NOT NULL REFERENCES orbit.academics (id),
    supervisor_role text NOT NULL CHECK (supervisor_role IN ('Main', 'Co')),
    -- The source must establish whether the relationship is active.
    -- NULL means the source has not established its status.
    is_active boolean,
    approval_recorded_at timestamptz,
    approval_evidence_reference text,
    acceptance_recorded_at timestamptz,
    acceptance_evidence_reference text
);

-- Allow historical appointments while preventing duplicate active entries.
CREATE UNIQUE INDEX supervisory_appointments_active_assignment_idx
    ON orbit.supervisory_appointments (academic_id, candidature_id, supervisor_role)
    WHERE is_active IS TRUE;

COMMIT;
