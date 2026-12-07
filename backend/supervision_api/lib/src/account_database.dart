import 'package:postgres/postgres.dart';

Pool<void> accountDatabase(
  Map<String, String> environment, {
  String user = 'orbit_auth_dev',
}) {
  final password = environment['ORBIT_AUTH_DB_PASSWORD'];
  if (password == null || password.isEmpty) {
    throw const FormatException('ORBIT_AUTH_DB_PASSWORD is required.');
  }
  return Pool<void>.withEndpoints(
    [
      Endpoint(
        host: '127.0.0.1',
        port: 5432,
        database: 'orbit_supervision_dev',
        username: user,
        password: password,
      ),
    ],
    settings: const PoolSettings(
      maxConnectionCount: 4,
      applicationName: 'orbit_development_accounts',
      sslMode: SslMode.disable,
      connectTimeout: Duration(seconds: 3),
      queryTimeout: Duration(seconds: 5),
    ),
  );
}

Future<void> verifyAccountDatabase(
  Pool<void> pool, {
  String user = 'orbit_auth_dev',
}) async {
  final row = (await pool.execute(
    "SELECT current_database(), current_user, to_regclass('orbit_auth.accounts') IS NOT NULL",
  )).single;
  if (row[0] != 'orbit_supervision_dev' || row[1] != user || row[2] != true) {
    throw const FormatException(
      'Unexpected authentication database, login or schema.',
    );
  }
}
