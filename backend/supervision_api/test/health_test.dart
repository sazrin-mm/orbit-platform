import 'dart:convert';

import 'package:orbit_supervision_api/src/health.dart';
import 'package:test/test.dart';

void main() {
  test('reports API and database availability', () async {
    final response = await checkHealth('GET', '/health', () async => true);
    expect(response.statusCode, 200);
    expect(jsonDecode(response.body), {
      'api': 'available',
      'database': 'available',
    });
  });

  test('returns 503 when the database probe fails verification', () async {
    final response = await checkHealth('GET', '/health', () async => false);
    expect(response.statusCode, 503);
    expect(jsonDecode(response.body), {
      'api': 'available',
      'database': 'unavailable',
    });
  });

  test('returns 503 without exposing exception diagnostics', () async {
    final response = await checkHealth('GET', '/health', () async {
      throw Exception('synthetic sensitive diagnostic');
    });
    expect(response.statusCode, 503);
    expect(response.body, isNot(contains('synthetic sensitive diagnostic')));
  });

  test(
    'rejects unrelated paths and write methods without a database probe',
    () async {
      Future<bool> noProbe() async {
        fail('Database probe should not run.');
      }

      expect(
        (await checkHealth('GET', '/api/workspace', noProbe)).statusCode,
        404,
      );
      expect((await checkHealth('POST', '/health', noProbe)).statusCode, 405);
    },
  );
}
