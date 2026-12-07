import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:orbit_supervision_api/src/development_accounts.dart';
import 'package:orbit_supervision_api/src/doctoral_workspace_store.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';

final class _DoctoralStore implements DoctoralWorkspaceReads {
  @override
  Future<Map<String, dynamic>?> readForSession(String digest) async {
    expect(digest, sha256.convert(utf8.encode('a' * 43)).toString());
    return {'kind': 'candidate', 'reference': 'SYN-BOUND-A'};
  }
}

void main() {
  test(
    'doctoral endpoint reads by session digest and exposes no writes',
    () async {
      final pool = Pool<void>.withEndpoints([
          Endpoint(host: '127.0.0.1', port: 1, database: 'unused'),
      ]);
      addTearDown(() => pool.close(force: true));
      final accounts = DevelopmentAccounts(
        pool,
        null,
        '',
        doctoral: _DoctoralStore(),
      );
      final response = await accounts.dispatch(
        'GET',
        '/api/auth/doctoral',
        {},
        'Bearer ${'a' * 43}',
      );
      expect(response.statusCode, 200);
      expect(jsonDecode(response.body)['reference'], 'SYN-BOUND-A');
      expect(
        (await accounts.dispatch(
          'GET',
          '/api/auth/doctoral',
          {},
          null,
        )).statusCode,
        401,
      );
      expect(
        (await accounts.dispatch(
          'GET',
          '/api/auth/doctoral/other',
          {},
          null,
        )).statusCode,
        404,
      );
      expect(
        (await accounts.dispatch(
          'POST',
          '/api/auth/doctoral',
          {},
          null,
        )).statusCode,
        404,
      );
    },
  );
}
