import 'package:orbit_supervision_api/src/database_config.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';

const settings = {
  'ORBIT_SUPERVISION_DB_HOST': '127.0.0.1',
  'ORBIT_SUPERVISION_DB_PORT': '5432',
  'ORBIT_SUPERVISION_DB_NAME': 'orbit_supervision_dev',
  'ORBIT_SUPERVISION_DB_USER': 'orbit_supervision_read',
  'ORBIT_SUPERVISION_DB_PASSWORD': '  synthetic-test-value  ',
  'ORBIT_SUPERVISION_DB_SSLMODE': 'disable',
};

void main() {
  test('accepts the isolated database and preserves password whitespace', () {
    final config = DatabaseConfig.fromEnvironment(settings);
    expect(config.endpoint.host, '127.0.0.1');
    expect(config.endpoint.port, 5432);
    expect(config.endpoint.database, supervisionDatabase);
    expect(config.endpoint.username, supervisionDatabaseUser);
    expect(
      config.endpoint.password == settings['ORBIT_SUPERVISION_DB_PASSWORD'],
      isTrue,
    );
    expect(config.sslMode, SslMode.disable);
  });

  test('supports certificate-verifying TLS', () {
    final config = DatabaseConfig.fromEnvironment({
      ...settings,
      'ORBIT_SUPERVISION_DB_SSLMODE': 'verify-full',
    });
    expect(config.sslMode, SslMode.verifyFull);
  });

  for (final key in settings.keys) {
    test('requires $key', () {
      final missing = {...settings}..remove(key);
      expect(
        () => DatabaseConfig.fromEnvironment(missing),
        throwsFormatException,
      );
    });
  }

  for (final (suffix, value) in [
    ('HOST', 'localhost'),
    ('PORT', '65536'),
    ('PORT', '0x1538'),
    ('NAME', 'orbit_dev'),
    ('USER', 'postgres'),
    ('PASSWORD', '   '),
    ('SSLMODE', 'require'),
  ]) {
    test('rejects an invalid $suffix value without echoing it', () {
      expect(
        () => DatabaseConfig.fromEnvironment({
          ...settings,
          'ORBIT_SUPERVISION_DB_$suffix': value,
        }),
        throwsFormatException,
      );
    });
  }
}
