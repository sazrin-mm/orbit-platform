import 'dart:convert';

import 'package:postgres/postgres.dart';

import 'doctoral_workbook.dart';

Future<Map<String, Object?>> importDoctoralWorkbook(
  Pool<void> database,
  List<DoctoralSourceRow> rows, {
  bool reconcileExisting = false,
}) => database.runTx((tx) async {
  final identity = (await tx.execute('SELECT current_database(), current_user'))
      .single;
  if (identity[0] != 'orbit_supervision_dev' || identity[1] != 'postgres') {
    throw const FormatException('Unexpected database or import operator.');
  }
  final batch = await tx.execute(
    Sql.named('''
      INSERT INTO orbit_doctoral.imports (sha256, source_filename)
      VALUES (@sha, 'DOCTORATE MASTER DATABASE_STARTING 252.xlsx')
      ON CONFLICT DO NOTHING RETURNING sha256
      '''),
    parameters: {'sha': authoritativeDoctoralWorkbookHash},
  );
  if (batch.isEmpty && !reconcileExisting) return {'alreadyImported': true};
  if (batch.isNotEmpty && reconcileExisting) {
    throw const FormatException('There is no committed import to reconcile.');
  }
  for (
    var offset = 0;
    batch.isNotEmpty && offset < rows.length;
    offset += 250
  ) {
    final payload = [
      for (final row in rows.skip(offset).take(250))
        {
          'sheet': row.sheet,
          'row_number': row.number,
          'fields': row.fields,
          'errors': row.errors,
        },
    ];
    await tx.execute(
      Sql.named('''
        INSERT INTO orbit_doctoral.source_rows
          (import_sha256,sheet,row_number,fields,error_columns)
        SELECT @sha,x.sheet,x.row_number,x.fields,x.errors
        FROM jsonb_to_recordset(CAST(@payload AS jsonb))
          AS x(sheet text,row_number integer,fields jsonb,errors text[])
        '''),
      parameters: {
        'sha': authoritativeDoctoralWorkbookHash,
        'payload': jsonEncode(payload),
      },
    );
  }
  for (final statement in _materialize) {
    await tx.execute(
      Sql.named(statement),
      parameters: {'sha': authoritativeDoctoralWorkbookHash},
    );
  }
  final counts = (await tx.execute(
    Sql.named('''
    SELECT
      (SELECT count(*) FROM orbit_doctoral.source_rows WHERE import_sha256=@sha),
      (SELECT count(*) FROM orbit_doctoral.faculties),
      (SELECT count(*) FROM orbit_doctoral.programmes),
      (SELECT count(*) FROM orbit_doctoral.candidates),
      (SELECT count(*) FROM orbit_doctoral.candidatures),
      (SELECT count(*) FROM orbit_doctoral.academic_appointments),
      (SELECT count(DISTINCT e.source_row_id) FROM orbit_doctoral.exceptions e
       WHERE NOT EXISTS (
         SELECT 1 FROM orbit_doctoral.exception_reviews r
         WHERE r.source_row_id=e.source_row_id AND r.reason=e.reason AND r.disposition='confirmed'
       ))
    '''),
    parameters: {'sha': authoritativeDoctoralWorkbookHash},
  )).single;
  if ((counts[2] as int) < 8 || (counts[4] as int) == 0) {
    throw const FormatException(
      'Expected doctoral programmes and candidatures did not resolve.',
    );
  }
  return {
    'sourceRows': counts[0],
    'faculties': counts[1],
    'programmes': counts[2],
    'candidates': counts[3],
    'candidatures': counts[4],
    'academicAppointments': counts[5],
    'rowsWithExceptions': counts[6],
  };
});

const _candidateSource = '''
  FROM orbit_doctoral.source_rows
  WHERE import_sha256=@sha AND sheet='DOCTORATE MASTER DB'
''';

const _materialize = [
  '''
  WITH faculty_rows AS (
    SELECT id, upper(btrim(fields->>'faculty_code')) AS code,
      btrim(fields->>'faculty_name') AS name
    FROM orbit_doctoral.source_rows WHERE import_sha256=@sha AND sheet='REF'
  )
  INSERT INTO orbit_doctoral.faculties (code,name,source_row_id)
  SELECT code,min(name),min(id) FROM faculty_rows
  WHERE code ~ '^[A-Z][A-Z0-9]{1,9}\$' AND name <> ''
  GROUP BY code HAVING count(DISTINCT name)=1
  ON CONFLICT DO NOTHING
  ''',
  '''
  WITH programme_rows AS (
    SELECT r.id,upper(btrim(r.fields->>'programme_code')) AS code,
      btrim(r.fields->>'programme_name') AS name,f.code AS faculty_code
    FROM orbit_doctoral.source_rows r
    JOIN orbit_doctoral.faculties f ON
      lower(f.name)=lower(btrim(r.fields->>'programme_faculty'))
      OR f.code=upper(btrim(r.fields->>'programme_faculty'))
    WHERE r.import_sha256=@sha AND r.sheet='REF'
      AND lower(btrim(r.fields->>'level'))='doctorate'
  )
  INSERT INTO orbit_doctoral.programmes (code,name,faculty_code,qualification_level,source_row_id)
  SELECT code,min(name),min(faculty_code),6,min(id) FROM programme_rows
  WHERE code <> '' AND name <> ''
  GROUP BY code HAVING count(DISTINCT (name,faculty_code))=1
  ON CONFLICT DO NOTHING
  ''',
  '''
  WITH candidate_rows AS (
    SELECT id,upper(btrim(fields->>'matric')) AS matric,btrim(fields->>'name') AS name,
      nullif(lower(btrim(fields->>'email')),'') AS email
    $_candidateSource
  )
  INSERT INTO orbit_doctoral.candidates (matric,full_name,email,source_row_id)
  SELECT matric,min(name),min(email),min(id) FROM candidate_rows
  WHERE matric ~ '^[A-Z0-9][A-Z0-9-]{3,35}\$' AND matric ~ '[0-9]' AND name <> ''
  GROUP BY matric
  HAVING count(DISTINCT name)=1 AND count(DISTINCT email)<=1
  ON CONFLICT DO NOTHING
  ''',
  '''
  WITH candidature_rows AS (
    SELECT id,fields,upper(btrim(fields->>'matric')) AS matric,
      upper(btrim(fields->>'programme_code')) AS programme,
      btrim(fields->>'intake') AS intake,upper(btrim(fields->>'faculty_code')) AS faculty
    $_candidateSource
  ), unique_rows AS (
    SELECT matric,programme,intake,min(id) AS id FROM candidature_rows
    GROUP BY matric,programme,intake HAVING count(*)=1
  )
  INSERT INTO orbit_doctoral.candidatures
    (matric,programme_code,intake,recorded_status,recorded_progress,recorded_stage,source_row_id)
  SELECT c.matric,p.code,r.intake,r.fields->>'status',r.fields->>'progress',r.fields->>'stage',r.id
  FROM unique_rows u JOIN candidature_rows r ON r.id=u.id
  JOIN orbit_doctoral.candidates c ON c.matric=r.matric
  JOIN orbit_doctoral.programmes p ON p.code=r.programme AND p.faculty_code=r.faculty
  WHERE r.intake <> ''
  ON CONFLICT DO NOTHING
  ''',
  '''
  INSERT INTO orbit_doctoral.exceptions (source_row_id,reason)
  SELECT r.id, reason
  FROM orbit_doctoral.source_rows r
  CROSS JOIN LATERAL (
    VALUES
      ('spreadsheet_error_or_uncached_formula',cardinality(r.error_columns)>0),
      ('candidate_identity_unresolved',r.sheet='DOCTORATE MASTER DB' AND NOT EXISTS (
        SELECT 1 FROM orbit_doctoral.candidates c WHERE c.matric=upper(btrim(r.fields->>'matric'))
      )),
      ('candidature_missing_conflicting_or_repeated',r.sheet='DOCTORATE MASTER DB' AND NOT EXISTS (
        SELECT 1 FROM orbit_doctoral.candidatures c WHERE c.source_row_id=r.id
      )),
      ('workbook_academic_reference_requires_verified_id',r.sheet IN (
        'STAFF MASTER','DB_SV & CO SV INT','DB_SV & CO SV EXT','DB ASSESSOR','DB EXAMINER'
      ) OR (r.sheet='DOCTORATE MASTER DB' AND r.fields ?| ARRAY[
        'main_name','co_name','co2_name','assessor1_name','assessor2_name','assessor3_name',
        'examiner1_name','examiner2_name','examiner3_name'
      ])),
      ('doctoral_programme_reference_unresolved',r.sheet='REF'
        AND lower(btrim(r.fields->>'level'))='doctorate' AND NOT EXISTS (
          SELECT 1 FROM orbit_doctoral.programmes p WHERE p.code=upper(btrim(r.fields->>'programme_code'))
        ))
  ) AS checks(reason,issue)
  WHERE r.import_sha256=@sha AND checks.issue
  ON CONFLICT DO NOTHING
  ''',
  '''
  INSERT INTO orbit_doctoral.exception_reviews
    (source_row_id,reason,evidence_reference,disposition)
  SELECT e.source_row_id,e.reason,'Verified workbook import ' || r.import_sha256,'confirmed'
  FROM orbit_doctoral.exceptions e
  JOIN orbit_doctoral.source_rows r ON r.id=e.source_row_id
  JOIN orbit_doctoral.candidatures c ON c.source_row_id=r.id
  WHERE r.import_sha256=@sha
    AND e.reason='candidature_missing_conflicting_or_repeated'
  ON CONFLICT DO NOTHING
  ''',
];
