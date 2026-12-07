import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:bcrypt/bcrypt.dart';
import 'package:crypto/crypto.dart';
import 'package:orbit_registration/registration_rules.dart';
import 'package:postgres/postgres.dart';

import 'health.dart';
import 'doctoral_workspace_store.dart';
import 'fixture_personas.dart';
import 'synthetic_supervision_store.dart';

final _random = Random.secure();
String newSessionSecret() => base64Url
    .encode(List<int>.generate(32, (_) => _random.nextInt(256)))
    .replaceAll('=', '');
String _digest(String value) => sha256.convert(utf8.encode(value)).toString();
bool validPassword(String value) =>
    value.runes.length >= 12 &&
    utf8.encode(value).length <= 72 &&
    !value.contains(RegExp(r'[\x00-\x1f\x7f]'));
Future<String> hashAccountPassword(String value) =>
    Isolate.run(() => BCrypt.hashpw(value, BCrypt.gensalt(logRounds: 12)));
Future<bool> verifyAccountPassword(String value, String hash) =>
    Isolate.run(() => BCrypt.checkpw(value, hash));

final class AuthFailure implements Exception {
  const AuthFailure(this.status, this.code);
  final int status;
  final String code;
}

final class DevelopmentAccounts {
  DevelopmentAccounts(
    this._pool,
    this._supervision,
    this._dummyHash, {
    this.diagnostic,
    this.doctoral,
    this.fixtureAccounts = false,
  });

  final Pool<void> _pool;
  final PostgresSyntheticSupervisionStore? _supervision;
  final String _dummyHash;
  final void Function(String)? diagnostic;
  final DoctoralWorkspaceReads? doctoral;
  final bool fixtureAccounts;
  final Map<String, ({DateTime until, int attempts})> _limits = {};

  static const _profileColumns =
      'id::text, full_name, display_name, username, email, contact, role, status, '
      'category, verified_identifier, supervision_reference, '
      'reported_faculty_department, reported_programme';
  static const _passwordHashIndex = 13;
  static final _username = RegExp(r'^[a-z][a-z0-9_.-]{2,31}$');
  static final _syntheticId = RegExp(r'^SYN-[A-Z0-9-]{2,35}$');

  Future<HealthResponse> dispatch(
    String method,
    String path,
    Map<String, dynamic> body,
    String? authorization,
  ) async {
    try {
      final payload = switch ((method, path)) {
        ('POST', '/api/auth/register') => await _register(body),
        ('POST', '/api/auth/login') => await _login(body),
        ('GET', '/api/auth/me') => _profile(
          await _authenticated(authorization),
        ),
        ('GET', '/api/auth/workspace') => await _workspace(
          await _authenticated(authorization),
        ),
        ('GET', '/api/auth/doctoral') => await _doctoralWorkspace(authorization),
        ('POST', '/api/auth/logout') => await _logout(authorization),
        ('PATCH', '/api/auth/me') => await _update(authorization, body),
        ('POST', '/api/auth/password') => await _changePassword(
          authorization,
          body,
        ),
        _ => throw const AuthFailure(404, 'not_found'),
      };
      return (
        statusCode: path == '/api/auth/register' ? 201 : 200,
        body: jsonEncode(payload),
      );
    } on AuthFailure catch (error) {
      return (
        statusCode: error.status,
        body: jsonEncode({'error': error.code}),
      );
    } on ServerException catch (error) {
      if (error.code == '23505' && path == '/api/auth/register') {
        return (statusCode: 409, body: '{"error":"account_exists"}');
      }
      diagnostic?.call('PostgreSQL SQLSTATE ${error.code}');
      return (statusCode: 503, body: '{"error":"unavailable"}');
    } on Object catch (error) {
      diagnostic?.call('Account service failure ${error.runtimeType}');
      return (statusCode: 503, body: '{"error":"unavailable"}');
    }
  }

  void _limit(String key, int max) {
    final now = DateTime.now();
    _limits.removeWhere((_, entry) => !entry.until.isAfter(now));
    final entry = _limits[key];
    final attempts = (entry?.attempts ?? 0) + 1;
    if (attempts > max || (entry == null && _limits.length >= 256)) {
      throw const AuthFailure(429, 'slow_down');
    }
    _limits[key] = (
      until: entry?.until ?? now.add(const Duration(minutes: 1)),
      attempts: attempts,
    );
  }

  String _value(
    Map<String, dynamic> body,
    String name, {
    int max = 100,
    bool trim = true,
  }) {
    final value = body[name];
    if (value is! String ||
        value.length > max ||
        RegExp(r'[\x00-\x1f\x7f]').hasMatch(value)) {
      throw const AuthFailure(400, 'invalid_fields');
    }
    return trim ? value.trim() : value;
  }

  void _fields(Map<String, dynamic> body, Set<String> keys) {
    if (body.keys.any((key) => !keys.contains(key))) {
      throw const AuthFailure(400, 'invalid_fields');
    }
  }

  Future<Map<String, Object?>> _register(Map<String, dynamic> body) async {
    _limit('registration', 8);
    _fields(body, {
      'fullName',
      'email',
      'username',
      'contact',
      'category',
      'claimedId',
      'facultyDepartment',
      'programme',
      'password',
      'confirm',
    });
    final name = _value(body, 'fullName');
    final email = _value(body, 'email', max: 254).toLowerCase();
    final username = _value(body, 'username', max: 32).toLowerCase();
    final contact = normalizeMalaysianMobile(_value(body, 'contact'));
    final category = _value(body, 'category');
    final claimed = _value(body, 'claimedId').toUpperCase();
    final faculty = body.containsKey('facultyDepartment')
        ? _value(body, 'facultyDepartment')
        : '';
    final programme = body.containsKey('programme')
        ? _value(body, 'programme')
        : '';
    final password = _value(body, 'password', trim: false);
    if (name.length < 2 ||
        !validRegistrationEmail(email, category) ||
        !_username.hasMatch(username) ||
        fixturePersonaIds.contains(username) ||
        email.endsWith('@personas.orbit.test') ||
        username.startsWith('demo_') ||
        username.startsWith('syn-') ||
        contact == null ||
        !const {'admin', 'student', 'staff', 'external'}.contains(category) ||
        (faculty.isNotEmpty && !registrationFaculties.containsKey(faculty)) ||
        (programme.isNotEmpty &&
            !(registrationFaculties[faculty]?.$2.contains(programme) ?? false)) ||
        (claimed.isNotEmpty && !_syntheticId.hasMatch(claimed)) ||
        ((category == 'student' || category == 'staff') && claimed.isEmpty) ||
        !validPassword(password) ||
        password != _value(body, 'confirm', trim: false)) {
      throw const AuthFailure(400, 'invalid_fields');
    }
    final hash = await hashAccountPassword(password);
    return _pool.runTx((tx) async {
      final row = (await tx.execute(
        Sql.named(
          'INSERT INTO orbit_auth.accounts '
          '(full_name,display_name,email,username,contact,category,claimed_id,password_hash,'
          'reported_faculty_department,reported_programme) '
          'VALUES (@name,@name,@email,@username,@contact,@category,@claimed,@hash,@faculty,@programme) '
          'RETURNING id::text',
        ),
        parameters: {
          'name': name,
          'email': email,
          'username': username,
          'contact': contact,
          'category': category,
          'claimed': claimed.isEmpty ? null : claimed,
          'hash': hash,
          'faculty': faculty.isEmpty ? null : faculty,
          'programme': programme.isEmpty ? null : programme,
        },
      )).single;
      await _audit(tx, row[0] as String, 'registration');
      return {'registered': true, 'role': 'member'};
    });
  }

  Future<Map<String, Object?>> _login(Map<String, dynamic> body) async {
    _limit('login', 30);
    _fields(body, {'identifier', 'password', 'remember'});
    final identifier = _value(body, 'identifier', max: 254).toLowerCase();
    final password = _value(body, 'password', trim: false);
    if (identifier.isEmpty ||
        password.isEmpty ||
        utf8.encode(password).length > 72 ||
        body['remember'] is! bool)
      throw const AuthFailure(401, 'invalid_credentials');
    _limit('login:${_digest(identifier)}', 7);
    final rows = await _pool.execute(
      Sql.named(
        'SELECT $_profileColumns, password_hash FROM orbit_auth.accounts '
        "WHERE CASE WHEN left(@identifier,4)='syn-' THEN lower(verified_identifier)=@identifier "
        'ELSE username=@identifier OR email=@identifier END',
      ),
      parameters: {'identifier': identifier},
    );
    final account = rows.singleOrNull;
    final hash = account?[_passwordHashIndex] as String? ?? _dummyHash;
    final matches = await verifyAccountPassword(password, hash);
    if (!matches || account == null)
      throw const AuthFailure(401, 'invalid_credentials');
    final status = account[7] as String;
    if (status != 'active')
      throw AuthFailure(
        403,
        status == 'pending' ? 'pending_approval' : 'account_disabled',
      );
    final id = account[0] as String;
    final token = newSessionSecret();
    final duration = Duration(hours: body['remember'] == true ? 24 : 2);
    await _pool.runTx((tx) async {
      final guard = await tx.execute(
        Sql.named(
          "SELECT id FROM orbit_auth.accounts WHERE id=@id::uuid AND password_hash=@hash AND status='active' FOR UPDATE",
        ),
        parameters: {'id': id, 'hash': hash},
      );
      if (guard.isEmpty) throw const AuthFailure(401, 'invalid_credentials');
      await tx.execute(
        Sql.named(
          'INSERT INTO orbit_auth.sessions (token_digest,account_id,expires_at) VALUES (@digest,@id::uuid,@expires)',
        ),
        parameters: {
          'digest': _digest(token),
          'id': id,
          'expires': DateTime.now().toUtc().add(duration),
        },
      );
      await _audit(tx, id, 'login');
    });
    _limits.remove('login:${_digest(identifier)}');
    return {'token': token, 'profile': _profile(account)};
  }

  String _sessionDigest(String? authorization) {
    if (authorization == null ||
        !RegExp(r'^Bearer [A-Za-z0-9_-]{43}$').hasMatch(authorization) ||
        authorization.length != 50)
      throw const AuthFailure(401, 'session_expired');
    return _digest(authorization.substring(7));
  }

  Future<ResultRow> _authenticated(
    String? authorization, [
    Session? connection,
  ]) async {
    final d = _sessionDigest(authorization);
    final rows = await (connection ?? _pool).execute(
      Sql.named(
        'SELECT $_profileColumns, password_hash FROM orbit_auth.accounts WHERE id = ('
        'SELECT account_id FROM orbit_auth.sessions WHERE token_digest=@digest AND expires_at>now())',
      ),
      parameters: {'digest': d},
    );
    final account = rows.singleOrNull;
    if (account == null) throw const AuthFailure(401, 'session_expired');
    if (account[7] != 'active') {
      throw AuthFailure(
        403,
        account[7] == 'pending' ? 'pending_approval' : 'account_disabled',
      );
    }
    return account;
  }

  Map<String, Object?> _profile(ResultRow row) => {
    'id': row[0],
    'fullName': row[1],
    'displayName': row[2],
    'username': row[3],
    'email': row[4],
    'contact': row[5],
    'role': row[6],
    'status': row[7],
    'category': row[8],
    'verifiedId': row[9],
    'facultyDepartment': row[11],
    'programme': row[12],
    'orbitProfileId': _orbitProfileId(row),
  };

  String? _orbitProfileId(ResultRow row) {
    final username = row[3] as String;
    return fixtureAccounts &&
            isFixtureAccount(username, row[4] as String, row[6] as String, row[9] as String?)
        ? username
        : null;
  }

  Future<Map<String, dynamic>> _doctoralWorkspace(String? authorization) async {
    final digest = _sessionDigest(authorization);
    final store = doctoral;
    if (store == null) {
      await _authenticated(authorization);
      throw const AuthFailure(503, 'doctoral_unavailable');
    }
    final workspace = await store.readForSession(digest);
    if (workspace == null) {
      await _authenticated(authorization);
      throw const AuthFailure(403, 'doctoral_unlinked');
    }
    return workspace;
  }

  Future<Map<String, Object?>> _workspace(ResultRow row) async {
    final store = _supervision;
    final reference = row[10] as String?;
    final rows = <Map<String, Object?>>[];
    Map<String, Object?> item(SyntheticSupervisee s, [String? supervisor]) => {
      'name': s.candidateName,
      'programme': s.programmeName,
      'roles': s.roles,
      if (supervisor != null) 'supervisor': supervisor,
    };
    if (row[6] == 'supervisor' && reference != null) {
      if (store == null) throw const AuthFailure(503, 'unavailable');
      final roster = await store.roster(reference, after: null, limit: 100);
      rows.addAll(roster.items.map(item));
    } else if (row[6] == 'student' && reference != null) {
      if (store == null) throw const AuthFailure(503, 'unavailable');
      for (final assignment in await store.candidateAssignments(reference)) {
        rows.add(item(assignment.candidature, assignment.supervisorName));
      }
    } else if (row[6] == 'admin' && store != null) {
      for (final assignment in await store.monitoringAssignments()) {
        rows.add(item(assignment.candidature, assignment.supervisorName));
      }
    }
    return {'role': row[6], 'items': rows};
  }

  Future<Map<String, Object?>> _logout(String? authorization) async {
    final digest = _sessionDigest(authorization);
    await _pool.runTx((tx) async {
      final rows = await tx.execute(
        Sql.named(
          'DELETE FROM orbit_auth.sessions WHERE token_digest=@digest RETURNING account_id::text',
        ),
        parameters: {'digest': digest},
      );
      if (rows.isNotEmpty) await _audit(tx, rows.single[0] as String, 'logout');
    });
    return {'signedOut': true};
  }

  Future<Map<String, Object?>> _update(
    String? authorization,
    Map<String, dynamic> body,
  ) async {
    _fields(body, {'displayName', 'contact'});
    final name = _value(body, 'displayName');
    final rawContact = _value(body, 'contact');
    final contact = normalizeMalaysianMobile(rawContact) ??
        (legacyScenarioContact.hasMatch(rawContact) ? rawContact : null);
    if (name.length < 2 || contact == null)
      throw const AuthFailure(400, 'invalid_fields');
    return _pool.runTx((tx) async {
      final account = await _authenticated(authorization, tx);
      final id = account[0] as String;
      final rows = await tx.execute(
        Sql.named(
          'UPDATE orbit_auth.accounts SET display_name=@name,contact=@contact '
          "WHERE id=@id::uuid AND status='active' RETURNING $_profileColumns",
        ),
        parameters: {'name': name, 'contact': contact, 'id': id},
      );
      if (rows.isEmpty) throw const AuthFailure(403, 'account_disabled');
      await _audit(tx, id, 'profile_update');
      return _profile(rows.single);
    });
  }

  Future<Map<String, Object?>> _changePassword(
    String? authorization,
    Map<String, dynamic> body,
  ) async {
    _fields(body, {'current', 'password', 'confirm'});
    final account = await _authenticated(authorization);
    final id = account[0] as String;
    _limit('password:$id', 5);
    final current = _value(body, 'current', trim: false);
    final password = _value(body, 'password', trim: false);
    final oldHash = account[_passwordHashIndex] as String;
    if (utf8.encode(current).length > 72 ||
        !await verifyAccountPassword(current, oldHash)) {
      throw const AuthFailure(400, 'incorrect_current_password');
    }
    if (!validPassword(password) ||
        password == current ||
        password != _value(body, 'confirm', trim: false))
      throw const AuthFailure(400, 'invalid_fields');
    final hash = await hashAccountPassword(password);
    await _pool.runTx((tx) async {
      final fresh = await _authenticated(authorization, tx);
      final rows = await tx.execute(
        Sql.named(
          'UPDATE orbit_auth.accounts SET password_hash=@hash '
          "WHERE id=@id::uuid AND password_hash=@old AND status='active' RETURNING id",
        ),
        parameters: {'id': fresh[0], 'hash': hash, 'old': oldHash},
      );
      if (rows.isEmpty) throw const AuthFailure(401, 'session_expired');
      await tx.execute(
        Sql.named('DELETE FROM orbit_auth.sessions WHERE account_id=@id::uuid'),
        parameters: {'id': id},
      );
      await _audit(tx, id, 'password_change');
    });
    return {'passwordChanged': true};
  }

  Future<void> _audit(Session tx, String id, String event) async {
    await tx.execute(
      Sql.named(
        'INSERT INTO orbit_auth.audit (account_id,event) VALUES (@id::uuid,@event)',
      ),
      parameters: {'id': id, 'event': event},
    );
  }
}
