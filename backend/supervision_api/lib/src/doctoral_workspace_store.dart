import 'package:postgres/postgres.dart';

abstract interface class DoctoralWorkspaceReads {
  Future<Map<String, dynamic>?> readForSession(String sessionDigest);
}

final class PostgresDoctoralWorkspaceReads implements DoctoralWorkspaceReads {
  const PostgresDoctoralWorkspaceReads(this.connection);

  final Session connection;

  @override
  Future<Map<String, dynamic>?> readForSession(String sessionDigest) async {
    final row = (await connection.execute(
      Sql.named('SELECT orbit_doctoral.read_workspace(@digest)'),
      parameters: {'digest': sessionDigest},
    )).single;
    return (row[0] as Map?)?.cast<String, dynamic>();
  }
}
