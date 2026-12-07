-- Run once in orbit_dev after 001_supervisor_roster.sql.
-- UAT placeholders for faculty, programme and unverified reference numbers.
BEGIN;

INSERT INTO orbit.faculties (code, name)
VALUES ('UAT', 'Test Faculty');

INSERT INTO orbit.programmes (code, name, faculty_code, qualification_level)
VALUES ('UAT-DOCTORAL', 'Test Doctoral Programme', 'UAT', 6);

INSERT INTO orbit.academics (academic_reference, full_name)
VALUES
    ('UAT-HAMZAH', 'Prof. Dr. Hamzah Ibrahim'),
    ('UAT-NORAINI', 'Assoc. Prof. Dr. Noraini Ahmad'),
    ('UAT-DAVID', 'Prof. Dr. David Wong'),
    ('UAT-FARIDAH', 'Dr. Faridah Binti Hassan');

WITH roster_candidates (candidate_number, full_name, candidature_reference) AS (
    VALUES
        ('UAT-AHMAD', 'Ahmad Razak Bin Ismail', 'UAT-CANDIDATURE-AHMAD'),
        ('UAT-CHONG', 'Chong Mei Ling', 'UAT-CANDIDATURE-CHONG'),
        ('UAT-KAVITHA', 'Kavitha a/p Rajan', 'UAT-CANDIDATURE-KAVITHA'),
        ('CGS-2022-7712', 'Siti Hajar binti Osman', 'UAT-CANDIDATURE-SITI')
), inserted_candidates AS (
    INSERT INTO orbit.candidates (candidate_number, full_name)
    SELECT candidate_number, full_name FROM roster_candidates
    RETURNING id, candidate_number
)
INSERT INTO orbit.candidatures (candidature_reference, candidate_id, programme_id)
SELECT fixture.candidature_reference, candidate.id, programme.id
FROM inserted_candidates AS candidate
JOIN roster_candidates AS fixture USING (candidate_number)
JOIN orbit.programmes AS programme ON programme.code = 'UAT-DOCTORAL';

INSERT INTO orbit.supervisory_appointments
    (candidature_id, academic_id, supervisor_role, is_active)
SELECT candidature.id, academic.id, fixture.supervisor_role, true
FROM (VALUES
    ('UAT-HAMZAH', 'UAT-CANDIDATURE-AHMAD', 'Main'),
    ('UAT-HAMZAH', 'UAT-CANDIDATURE-CHONG', 'Main'),
    ('UAT-HAMZAH', 'UAT-CANDIDATURE-KAVITHA', 'Main'),
    ('UAT-HAMZAH', 'UAT-CANDIDATURE-SITI', 'Main'),
    ('UAT-NORAINI', 'UAT-CANDIDATURE-AHMAD', 'Co'),
    ('UAT-NORAINI', 'UAT-CANDIDATURE-SITI', 'Co')
) AS fixture (academic_reference, candidature_reference, supervisor_role)
JOIN orbit.academics AS academic USING (academic_reference)
JOIN orbit.candidatures AS candidature USING (candidature_reference);

COMMIT;

SELECT academic.full_name AS supervisor,
       COUNT(DISTINCT candidature.candidate_id) AS active_supervisees
FROM orbit.academics AS academic
LEFT JOIN orbit.supervisory_appointments AS appointment
    ON appointment.academic_id = academic.id AND appointment.is_active IS TRUE
LEFT JOIN orbit.candidatures AS candidature ON candidature.id = appointment.candidature_id
WHERE academic.academic_reference IN ('UAT-HAMZAH', 'UAT-NORAINI', 'UAT-DAVID', 'UAT-FARIDAH')
GROUP BY academic.id, academic.full_name
ORDER BY active_supervisees DESC, supervisor;
