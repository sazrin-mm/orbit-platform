import 'package:postgres/postgres.dart';

import 'synthetic_auth.dart';

typedef SyntheticProfile = ({String reference, String name});
typedef SyntheticSupervisee = ({
  String id,
  String candidateName,
  String programmeCode,
  String programmeName,
  List<String> roles,
});
typedef SyntheticRoster = ({int total, List<SyntheticSupervisee> items});
typedef SyntheticAssignment = ({
  SyntheticSupervisee candidature,
  String supervisorName,
});

abstract interface class SyntheticWorkspaceReads {
  Future<List<SyntheticAssignment>> candidateAssignments(String candidate);
  Future<List<SyntheticAssignment>> monitoringAssignments();
}

abstract interface class SyntheticSupervisionStore {
  Future<SyntheticProfile?> profile(String academicReference);

  Future<SyntheticRoster> roster(
    String academicReference, {
    required String? after,
    required int limit,
  });

  Future<SyntheticSupervisee?> supervisee(
    String academicReference,
    String candidatureReference,
  );
}

final class PostgresSyntheticSupervisionStore
    implements SyntheticSupervisionStore, SyntheticWorkspaceReads {
  PostgresSyntheticSupervisionStore(this._session);

  final Session _session;

  static const _assigned = r'''
    SELECT c.candidature_reference AS reference, d.full_name AS candidate_name,
           p.code AS programme_code, p.name AS programme_name,
           string_agg(s.supervisor_role, ',' ORDER BY s.supervisor_role) AS roles
    FROM orbit.supervisory_appointments s
    JOIN orbit.academics a ON a.id = s.academic_id
    JOIN orbit.candidatures c ON c.id = s.candidature_id
    JOIN orbit.candidates d ON d.id = c.candidate_id
    JOIN orbit.programmes p ON p.id = c.programme_id
    JOIN orbit.faculties f ON f.code = p.faculty_code
    WHERE a.academic_reference = @academic
      AND a.academic_reference IN ('SYN-ORB-SUP-A','SYN-ORB-SUP-B','SYN-ORB-SUP-EMPTY')
      AND s.is_active IS TRUE
      AND p.qualification_level = 6
      AND p.code = 'SYN-ORB-PHD'
      AND f.code = 'SYN-ORB-FAC'
      AND d.candidate_number ~ '^SYN-ORB-CAND-[0-9]{2}$'
      AND c.candidature_reference = 'SYN-ORB-CANDIDATURE-' || right(d.candidate_number, 2)
      AND d.full_name LIKE 'Synthetic Candidate %'
    GROUP BY c.candidature_reference, d.full_name, p.code, p.name
    ''';

  @override
  Future<SyntheticProfile?> profile(String academicReference) async {
    final rows = await _session.execute(
      Sql.named('''
        SELECT academic_reference, full_name
        FROM orbit.academics
        WHERE academic_reference = @academic
          AND academic_reference IN ('SYN-ORB-SUP-A','SYN-ORB-SUP-B','SYN-ORB-SUP-EMPTY')
          AND full_name LIKE 'Synthetic Supervisor %'
        '''),
      parameters: {'academic': academicReference},
    );
    if (rows.isEmpty) return null;
    return (
      reference: rows.single[0] as String,
      name: rows.single[1] as String,
    );
  }

  @override
  Future<SyntheticRoster> roster(
    String academicReference, {
    required String? after,
    required int limit,
  }) async {
    final rows = await _session.execute(
      Sql.named('''
        WITH assigned AS ($_assigned),
        page AS (
          SELECT * FROM assigned
          WHERE reference > CAST(@after AS text)
          ORDER BY reference
          LIMIT CAST(@limit AS integer)
        )
        SELECT page.*, totals.total
        FROM (SELECT count(*) AS total FROM assigned) totals
        LEFT JOIN page ON true
        ORDER BY page.reference
        '''),
      parameters: {
        'academic': academicReference,
        'after': after ?? '',
        'limit': limit,
      },
    );
    return (
      total: rows.first[5] as int,
      items: [
        for (final row in rows)
          if (row[0] != null) _map(row),
      ],
    );
  }

  @override
  Future<SyntheticSupervisee?> supervisee(
    String academicReference,
    String candidatureReference,
  ) async {
    final rows = await _session.execute(
      Sql.named('SELECT * FROM ($_assigned) assigned WHERE reference = @id'),
      parameters: {'academic': academicReference, 'id': candidatureReference},
    );
    return rows.isEmpty ? null : _map(rows.single);
  }

  SyntheticSupervisee _map(ResultRow row) => (
    id: row[0] as String,
    candidateName: row[1] as String,
    programmeCode: row[2] as String,
    programmeName: row[3] as String,
    roles: (row[4] as String).split(','),
  );

  @override
  Future<List<SyntheticAssignment>> candidateAssignments(
    String candidate,
  ) async {
    final rows = await _session.execute(
      Sql.named('''
        SELECT c.candidature_reference, d.full_name, p.code, p.name,
               string_agg(s.supervisor_role, ',' ORDER BY s.supervisor_role),
               a.full_name
        FROM orbit.supervisory_appointments s
        JOIN orbit.academics a ON a.id = s.academic_id
        JOIN orbit.candidatures c ON c.id = s.candidature_id
        JOIN orbit.candidates d ON d.id = c.candidate_id
        JOIN orbit.programmes p ON p.id = c.programme_id
        WHERE d.candidate_number = @candidate
          AND (d.candidate_number, c.candidature_reference) IN (
            ('SYN-ORB-CAND-01','SYN-ORB-CANDIDATURE-01'),
            ('SYN-ORB-CAND-02','SYN-ORB-CANDIDATURE-02'),
            ('SYN-ORB-CAND-03','SYN-ORB-CANDIDATURE-03')
          )
          AND p.code = 'SYN-ORB-PHD' AND p.qualification_level = 6
          AND d.full_name LIKE 'Synthetic Candidate %'
          AND a.full_name LIKE 'Synthetic Supervisor %'
          AND a.academic_reference IN ('SYN-ORB-SUP-A','SYN-ORB-SUP-B','SYN-ORB-SUP-EMPTY')
          AND s.is_active IS TRUE
        GROUP BY c.candidature_reference, d.full_name, p.code, p.name,
                 a.academic_reference, a.full_name
        ORDER BY a.academic_reference
        '''),
      parameters: {'candidate': candidate},
    );
    return [
      for (final row in rows)
        (candidature: _map(row), supervisorName: row[5] as String),
    ];
  }

  @override
  Future<List<SyntheticAssignment>> monitoringAssignments() async {
    final assignments = <SyntheticAssignment>[];
    for (final academic in const [
      syntheticSupervisorA,
      syntheticSupervisorB,
      syntheticSupervisorEmpty,
    ]) {
      final supervisor = await profile(academic);
      if (supervisor == null) continue;
      final page = await roster(academic, after: null, limit: 100);
      for (final item in page.items) {
        assignments.add((candidature: item, supervisorName: supervisor.name));
      }
    }
    return assignments;
  }
}
