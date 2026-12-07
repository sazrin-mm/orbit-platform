import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:orbit_registration/registration_rules.dart';
import 'package:orbit_supervision_api/src/account_database.dart';
import 'package:orbit_supervision_api/src/database.dart';
import 'package:orbit_supervision_api/src/database_config.dart';
import 'package:orbit_supervision_api/src/development_accounts.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';

void main() {
  test('registration accepts OUM email by category and normalizes local mobile numbers', () {
    for (final category in ['admin', 'student', 'staff']) {
      expect(validRegistrationEmail('demo@OUM.EDU.MY', category), isTrue);
      expect(validRegistrationEmail('demo@example.com', category), isFalse);
      expect(validRegistrationEmail('demo@oum.edu.my.example.com', category), isFalse);
    }
    expect(validRegistrationEmail('demo@example.com', 'external'), isTrue);
    expect(validRegistrationEmail('demo@oum.edu.my', 'external'), isTrue);
    expect(normalizeMalaysianMobile('012-345 6789'), '+60123456789');
    expect(normalizeMalaysianMobile('+60 11 2345 6789'), '+601123456789');
    expect(normalizeMalaysianMobile('+12025550101'), isNull);
    expect(normalizeMalaysianMobile('011-234 5678'), isNull);
  });
  test('bcrypt hashes verify in a worker isolate', () async {
    final password = newSessionSecret();
    final hash = await hashAccountPassword(password);
    expect(await verifyAccountPassword(password, hash), isTrue);
    expect(await verifyAccountPassword(newSessionSecret(), hash), isFalse);
  });

  test('development password policy accepts long passphrases within the bcrypt byte limit', () {
    expect(validPassword('valid generated phrase'), isTrue);
    expect(validPassword('short'), isFalse);
    expect(validPassword('é' * 37), isFalse);
    expect(validPassword('abcdefghijkl\n'), isFalse);
  });

  test(
    'PostgreSQL account lifecycle, session revocation and all demo roles',
    () async {
      final env = Platform.environment;
      final pool = accountDatabase(env);
      final supervision = SupervisionDatabase(
        DatabaseConfig.fromEnvironment(env),
      );
      addTearDown(() async {
        await supervision.close();
        await pool.close(force: true);
      });
      await verifyAccountDatabase(pool);
      expect(await supervision.isAvailable(), isTrue);
      final dummy = await hashAccountPassword(newSessionSecret());
      var service = DevelopmentAccounts(
        pool,
        supervision.syntheticStore,
        dummy,
        diagnostic: print,
      );
      Future<({int status, Map<String, dynamic> data})> call(
        String method,
        String path, {
        Map<String, dynamic> body = const {},
        String? token,
      }) async {
        final result = await service.dispatch(
          method,
          '/api/auth/$path',
          body,
          token == null ? null : 'Bearer $token',
        );
        return (
          status: result.statusCode,
          data: jsonDecode(result.body) as Map<String, dynamic>,
        );
      }

      Future<({int status, Map<String, dynamic> data})> login(
        String username,
        String password,
      ) => call(
        'POST',
        'login',
        body: {'identifier': username, 'password': password, 'remember': false},
      );

      final username = 'uat_${DateTime.now().microsecondsSinceEpoch}';
      final initial = newSessionSecret();
      final replacement = newSessionSecret();
      final registration = {
        'fullName': 'Synthetic UAT Applicant',
        'username': username,
        'email': '$username@oum.edu.my',
        'password': initial,
        'confirm': initial,
        'contact': '012-345 6789',
        'category': 'student',
        'claimedId': 'SYN-ORB-CAND-02',
        'facultyDepartment': 'FBM',
        'programme': 'Doctor of Business Administration (DBA)',
      };
      expect(
        (await call(
          'POST',
          'register',
          body: {...registration, 'role': 'admin'},
        )).status,
        400,
      );
      for (final invalid in [
        {'email': '$username@example.com', 'category': 'admin'},
        {'contact': '+12025550155'},
        {'facultyDepartment': 'FSSH'},
      ]) {
        expect(
          (await call('POST', 'register', body: {...registration, ...invalid})).status,
          400,
        );
      }
      expect((await call('POST', 'register', body: registration)).status, 201);
      expect((await call('POST', 'register', body: registration)).status, 409);
      final persisted = (await pool.execute(
        Sql.named(
          'SELECT password_hash, role, verified_identifier FROM orbit_auth.accounts WHERE username=@username',
        ),
        parameters: {'username': username},
      )).single;
      expect((persisted[0] as String).startsWith(r'$2'), isTrue);
      expect(persisted[1], 'member');
      expect(persisted[2], isNull);
      var signed = await login(username, initial);
      expect(signed.status, 200);
      var token = signed.data['token'] as String;
      expect((signed.data['profile'] as Map)['role'], 'member');
      expect(
        (signed.data['profile'] as Map)['programme'],
        'Doctor of Business Administration (DBA)',
      );
      expect(
        (signed.data['profile'] as Map)['facultyDepartment'],
        'FBM',
      );
      expect(
        (await call('GET', 'workspace', token: token)).data['items'],
        isEmpty,
      );
      expect((await call('GET', 'me/another-id', token: token)).status, 404);
      expect(
        (await call(
          'PATCH',
          'me',
          token: token,
          body: {
            'role': 'admin',
            'displayName': 'Synthetic UAT Applicant',
            'contact': '+12025550156',
          },
        )).status,
        400,
      );
      expect(
        (await call(
          'PATCH',
          'me',
          token: token,
          body: {
            'displayName': 'Synthetic Updated Applicant',
            'contact': '+12025550156',
          },
        )).status,
        200,
      );
      expect((await call('POST', 'logout', token: token)).status, 200);
      expect((await call('GET', 'me', token: token)).status, 401);

      service = DevelopmentAccounts(
        pool,
        supervision.syntheticStore,
        dummy,
        diagnostic: print,
      );
      signed = await login(username, initial);
      expect(signed.status, 200);
      token = signed.data['token'] as String;
      expect(
        (signed.data['profile'] as Map)['displayName'],
        'Synthetic Updated Applicant',
      );
      expect((signed.data['profile'] as Map)['contact'], '+12025550156');
      expect(
        (await call(
          'POST',
          'password',
          token: token,
          body: {
            'current': 'incorrect password',
            'password': replacement,
            'confirm': replacement,
          },
        )).data['error'],
        'incorrect_current_password',
      );
      expect(
        (await call(
          'POST',
          'password',
          token: token,
          body: {
            'current': initial,
            'password': replacement,
            'confirm': replacement,
          },
        )).status,
        200,
      );
      expect((await call('GET', 'me', token: token)).status, 401);
      expect(
        (await login(username, initial)).data['error'],
        'invalid_credentials',
      );
      final after = await login(username, replacement);
      expect(after.status, 200);
      final expired = newSessionSecret();
      final id = (after.data['profile'] as Map)['id'];
      await pool.execute(
        Sql.named(
          "INSERT INTO orbit_auth.sessions (token_digest,account_id,expires_at) VALUES (@digest,@id::uuid,now()-interval '1 hour')",
        ),
        parameters: {
          'digest': sha256.convert(utf8.encode(expired)).toString(),
          'id': id,
        },
      );
      expect(
        (await call('GET', 'workspace', token: expired)).data['error'],
        'session_expired',
      );
      expect(
        (await call(
          'POST',
          'logout',
          token: after.data['token'] as String,
        )).status,
        200,
      );

      final lines = await File(env['ORBIT_DEMO_CREDENTIAL_FILE']!)
          .readAsLines();
      for (final line in lines.skip(2).where((line) => line.isNotEmpty)) {
        final parts = line.split('\t');
        final demo = await login(parts[0], parts[1]);
        final role = parts[0].substring(5);
        if (role == 'pending' || role == 'disabled') {
          expect(demo.status, 403, reason: role);
          expect(
            demo.data['error'],
            role == 'pending' ? 'pending_approval' : 'account_disabled',
          );
          continue;
        }
        expect(demo.status, 200, reason: role);
        final demoToken = demo.data['token'] as String;
        final workspace = await call('GET', 'workspace', token: demoToken);
        expect(workspace.status, 200, reason: role);
        expect(workspace.data['role'], role);
        if (const {'student', 'supervisor', 'admin'}.contains(role)) {
          expect(workspace.data['items'], isNotEmpty, reason: role);
        }
        expect((await call('POST', 'logout', token: demoToken)).status, 200);
      }
      expect((await call('GET', 'me')).status, 401);
      final unavailable = accountDatabase(env);
      await unavailable.close(force: true);
      final broken = DevelopmentAccounts(unavailable, null, dummy);
      expect(
        (await broken.dispatch('POST', '/api/auth/login', {
          'identifier': 'unavailable',
          'password': 'irrelevant',
          'remember': false,
        }, null)).statusCode,
        503,
      );
    },
    skip: Platform.environment['ORBIT_RUN_AUTH_DB_TEST'] != '1',
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
