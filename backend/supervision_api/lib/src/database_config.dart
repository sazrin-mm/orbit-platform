import 'package:postgres/postgres.dart';

const supervisionDatabase = 'orbit_supervision_dev';
const supervisionDatabaseUser = 'orbit_supervision_read';

final class DatabaseConfig {
  DatabaseConfig._(this.endpoint, this.sslMode);

  final Endpoint endpoint;
  final SslMode sslMode;

  factory DatabaseConfig.fromEnvironment(Map<String, String> environment) {
    String requiredValue(String suffix) {
      final key = 'ORBIT_SUPERVISION_DB_$suffix';
      final value = environment[key];
      if (value == null || value.trim().isEmpty) {
        throw FormatException('Missing required setting $key.');
      }
      return value;
    }

    final host = requiredValue('HOST');
    if (host != '127.0.0.1') {
      throw const FormatException('Database host must be 127.0.0.1.');
    }
    final portText = requiredValue('PORT');
    final port = int.tryParse(portText);
    if (port == null ||
        port < 1 ||
        port > 65535 ||
        port.toString() != portText) {
      throw const FormatException(
        'Database port must be an integer from 1 to 65535.',
      );
    }
    if (requiredValue('NAME') != supervisionDatabase) {
      throw const FormatException(
        'Database name must be orbit_supervision_dev.',
      );
    }
    if (requiredValue('USER') != supervisionDatabaseUser) {
      throw const FormatException(
        'Database user must be orbit_supervision_read.',
      );
    }
    final sslMode = switch (requiredValue('SSLMODE')) {
      'disable' => SslMode.disable,
      'verify-full' => SslMode.verifyFull,
      _ => throw const FormatException(
        'Database TLS mode must be disable or verify-full.',
      ),
    };

    return DatabaseConfig._(
      Endpoint(
        host: host,
        port: port,
        database: supervisionDatabase,
        username: supervisionDatabaseUser,
        password: requiredValue('PASSWORD'),
      ),
      sslMode,
    );
  }
}
