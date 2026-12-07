import 'package:postgres/postgres.dart';

import 'database_config.dart';
import 'synthetic_supervision_store.dart';

const _databaseTimeout = Duration(seconds: 3);

final class SupervisionDatabase {
  SupervisionDatabase(DatabaseConfig config)
    : _pool = Pool<void>.withEndpoints(
        [config.endpoint],
        settings: PoolSettings(
          applicationName: 'orbit_supervision_api',
          sslMode: config.sslMode,
          maxConnectionCount: 2,
          connectTimeout: _databaseTimeout,
          queryTimeout: _databaseTimeout,
        ),
      );

  final Pool<void> _pool;
  late final syntheticStore = PostgresSyntheticSupervisionStore(_pool);

  Future<bool> isAvailable() async {
    final result = await _pool
        .execute('SELECT current_database(), current_user')
        .timeout(_databaseTimeout * 2);
    return result.length == 1 &&
        result.single[0] == supervisionDatabase &&
        result.single[1] == supervisionDatabaseUser;
  }

  Future<void> close() => _pool.close(force: true);
}
