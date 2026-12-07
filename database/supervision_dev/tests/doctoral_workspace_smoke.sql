BEGIN;

INSERT INTO orbit_doctoral.imports (sha256, source_filename)
VALUES (repeat('a',64),'Synthetic workspace smoke test');
INSERT INTO orbit_doctoral.source_rows (import_sha256,sheet,row_number,fields)
VALUES (repeat('a',64),'Synthetic workspace test',2,'{}'),
       (repeat('a',64),'Synthetic workspace test',3,'{}');

DO $fixture$
DECLARE
  row_a bigint;
  row_b bigint;
  academic bigint;
  candidature bigint;
BEGIN
  SELECT id INTO STRICT row_a FROM orbit_doctoral.source_rows
  WHERE import_sha256=repeat('a',64) AND row_number=2;
  SELECT id INTO STRICT row_b FROM orbit_doctoral.source_rows
  WHERE import_sha256=repeat('a',64) AND row_number=3;

  INSERT INTO orbit_doctoral.faculties VALUES ('SYN-WORK-FAC','Synthetic workspace faculty',row_a);
  INSERT INTO orbit_doctoral.programmes VALUES
    ('SYN-WORK-PHD','Synthetic workspace doctorate','SYN-WORK-FAC',6,row_a),
    ('SYN-WORK-OTHER','Synthetic other doctorate','SYN-WORK-FAC',6,row_b);
  INSERT INTO orbit_doctoral.candidates (matric,full_name,source_row_id) VALUES
    ('SYN-WORK-A','Synthetic workspace candidate',row_a),
    ('SYN-WORK-B','Synthetic unrelated candidate',row_b);
  INSERT INTO orbit_doctoral.candidatures (matric,programme_code,intake,source_row_id)
  VALUES ('SYN-WORK-A','SYN-WORK-PHD','Synthetic intake',row_a) RETURNING id INTO candidature;
  INSERT INTO orbit_doctoral.candidatures (matric,programme_code,intake,source_row_id)
  VALUES ('SYN-WORK-B','SYN-WORK-OTHER','Synthetic intake',row_b);
  INSERT INTO orbit_doctoral.academics (identifier_type,official_identifier,full_name,verification_reference)
  VALUES ('staff_id','SYN-WORK-STAFF','Synthetic workspace academic','Synthetic evidence') RETURNING id INTO academic;

  INSERT INTO orbit_doctoral.academic_appointments
    (academic_id,candidature_id,programme_code,role,appointment_reference,case_reference,
     effective_from,recorded_status,approval_reference,acceptance_reference,source_row_id,
     source_slot,verification_reference)
  VALUES
    (academic,candidature,NULL,'main_supervisor','SYN-WORK-MAIN',NULL,current_date,
      'active','SYN-WORK-APPROVAL','SYN-WORK-ACCEPTANCE',row_a,'main','Synthetic evidence'),
    (academic,NULL,'SYN-WORK-PHD','programme_director','SYN-WORK-PD',NULL,current_date,
      'active','SYN-WORK-APPROVAL',NULL,row_a,'pd','Synthetic evidence'),
    (academic,candidature,NULL,'assessor','SYN-WORK-ASSESSOR','SYN-WORK-CASE-A',current_date,
      'active','SYN-WORK-APPROVAL','SYN-WORK-ACCEPTANCE',row_a,'assessor','Synthetic evidence'),
    (academic,candidature,NULL,'examiner','SYN-WORK-EXAMINER','SYN-WORK-CASE-B',current_date+1,
      'active','SYN-WORK-APPROVAL','SYN-WORK-ACCEPTANCE',row_a,'examiner','Synthetic evidence');

  INSERT INTO orbit_doctoral.account_links (account_id,candidate_matric,verification_reference)
  SELECT id,'SYN-WORK-A','Synthetic evidence' FROM orbit_auth.accounts
  WHERE username='demo_student' AND email='demo_student@orbit.test' AND status='active';
  INSERT INTO orbit_doctoral.account_links (account_id,academic_id,verification_reference)
  SELECT id,academic,'Synthetic evidence' FROM orbit_auth.accounts
  WHERE username='demo_supervisor' AND email='demo_supervisor@orbit.test' AND status='active';
  INSERT INTO orbit_auth.sessions (token_digest,account_id,expires_at)
  SELECT repeat('b',64),id,now()+interval '5 minutes' FROM orbit_auth.accounts WHERE username='demo_student'
  UNION ALL SELECT repeat('c',64),id,now()+interval '5 minutes' FROM orbit_auth.accounts WHERE username='demo_supervisor'
  UNION ALL SELECT repeat('d',64),id,now()-interval '5 minutes' FROM orbit_auth.accounts WHERE username='demo_student'
  UNION ALL SELECT repeat('e',64),id,now()+interval '5 minutes' FROM orbit_auth.accounts WHERE username='demo_admin';
END
$fixture$;

SET LOCAL ROLE orbit_auth_dev;
DO $assert$
DECLARE
  candidate jsonb := orbit_doctoral.read_workspace(repeat('b',64));
  academic jsonb := orbit_doctoral.read_workspace(repeat('c',64));
BEGIN
  IF candidate IS NULL OR candidate->>'reference' <> 'SYN-WORK-A'
     OR jsonb_array_length(candidate->'candidatures') <> 1
     OR candidate #>> '{candidatures,0,supervisors,0,name}' IS DISTINCT FROM 'Synthetic workspace academic' THEN
    RAISE EXCEPTION 'Candidate ownership or supervision failed';
  END IF;
  IF academic IS NULL OR academic->>'reference' <> 'SYN-WORK-STAFF'
     OR jsonb_array_length(academic->'assignments') <> 3
     OR (academic->'capabilities') ? 'examiner'
     OR academic::text LIKE '%SYN-WORK-B%' THEN
    RAISE EXCEPTION 'Academic appointment scope failed';
  END IF;
  IF orbit_doctoral.read_workspace(repeat('d',64)) IS NOT NULL
     OR orbit_doctoral.read_workspace(repeat('e',64)) IS NOT NULL
     OR has_table_privilege(current_user,'orbit_doctoral.candidates','SELECT') THEN
    RAISE EXCEPTION 'Expired, unlinked or direct table access is available';
  END IF;
END
$assert$;
ROLLBACK;
