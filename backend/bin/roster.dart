import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:postgres/postgres.dart';

const pilotOrigin = 'http://127.0.0.1:8081';
const supervisors = ['UAT-HAMZAH', 'UAT-NORAINI', 'UAT-DAVID', 'UAT-FARIDAH'];

Future<void> main() async {
  final html = await File.fromUri(Platform.script.resolve('../web/roster.html'))
      .readAsString();
  final db = await connect();
  if (db == null) return;
  final random = Random.secure();
  final accounts = <String, String>{};
  try {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 8081);
    for (final account in ['admin', ...supervisors]) {
      final key = base64Url.encode(
        List.generate(32, (_) => random.nextInt(256)),
      );
      accounts[key] = account;
      stdout.writeln('$account sign-in key: $key');
    }
    stdout.writeln('ORBIT roster pilot: $pilotOrigin');
    await for (final request in server) {
      await handle(request, db, accounts, html);
    }
  } finally {
    await db.close();
  }
}

Future<Connection?> connect() async {
  final username = Platform.environment['ORBIT_DB_USER'] ?? 'postgres';
  while (true) {
    stdout.write('PostgreSQL password for $username (Enter to cancel): ');
    final echoWasEnabled = stdin.echoMode;
    stdin.echoMode = false;
    late final String? password;
    try {
      password = stdin.readLineSync();
    } finally {
      stdin.echoMode = echoWasEnabled;
      stdout.writeln();
    }
    if (password == null || password.isEmpty) return null;
    try {
      return await Connection.open(
        Endpoint(
          host: '127.0.0.1',
          database: 'orbit_dev',
          username: username,
          password: password,
        ),
        settings: const ConnectionSettings(sslMode: SslMode.disable),
      );
    } on ServerException catch (error) {
      if (error.code != '28P01') rethrow;
      stderr.writeln('PostgreSQL rejected the password for $username. Try again.');
    }
  }
}

Future<void> handle(
  HttpRequest request,
  Connection db,
  Map<String, String> accounts,
  String html,
) async {
  final response = request.response;
  response.headers.set('Cache-Control', 'no-store');
  response.headers.set('X-Content-Type-Options', 'nosniff');
  response.headers.set('X-Frame-Options', 'DENY');
  void send(int status, Object body) {
    response.statusCode = status;
    response.headers.contentType = ContentType.json;
    response.write(jsonEncode(body));
  }

  try {
    final origin = request.headers.value('origin');
    if (request.headers.value('host') != '127.0.0.1:8081' ||
        (origin != null && origin != pilotOrigin)) {
      return send(403, {'error': 'Open the pilot at $pilotOrigin.'});
    }
    final path = request.uri.path;
    if (path == '/' && request.method == 'GET') {
      response.headers.contentType = ContentType.html;
      response.write(html);
      return;
    }

    final auth = request.headers.value('authorization') ?? '';
    final account = auth.startsWith('Bearer ')
        ? accounts[auth.substring(7)]
        : null;
    if (account == null)
      return send(401, {'error': 'Enter a valid pilot sign-in key.'});

    if (path == '/api/workspace' && request.method == 'GET') {
      return send(200, await workspace(db, account));
    }
    if (path == '/api/appointments' && request.method == 'POST') {
      if (account != 'admin')
        return send(403, {'error': 'Admin access is required.'});
      if (request.headers.contentType?.mimeType != 'application/json' ||
          request.contentLength < 0 ||
          request.contentLength > 4096) {
        return send(400, {'error': 'Invalid appointment request.'});
      }
      final body = jsonDecode(await utf8.decoder.bind(request).join());
      if (body is! Map<String, dynamic>) {
        return send(400, {'error': 'Invalid appointment request.'});
      }
      final supervisor = body['supervisor'];
      final candidature = body['candidature'];
      final role = body['role'];
      final evidence = body['evidence'];
      if (!supervisors.contains(supervisor) ||
          candidature is! String ||
          !candidature.startsWith('UAT-CANDIDATURE-') ||
          (role != 'Main' && role != 'Co') ||
          evidence is! String ||
          evidence.trim().isEmpty ||
          evidence.length > 250) {
        return send(400, {
          'error': 'Select a pilot candidate and supervisor, then enter the approval reference.',
        });
      }
      final saved = await rows(
        db,
        '''
        INSERT INTO orbit.supervisory_appointments
          (candidature_id, academic_id, supervisor_role, is_active,
           approval_recorded_at, approval_evidence_reference)
        SELECT c.id, a.id, @role, true, now(), @evidence
        FROM orbit.candidatures c
        JOIN orbit.programmes p ON p.id = c.programme_id AND p.code = 'UAT-DOCTORAL'
        CROSS JOIN orbit.academics a
        WHERE c.candidature_reference = @candidature AND a.academic_reference = @supervisor
        ON CONFLICT (academic_id, candidature_id, supervisor_role)
          WHERE is_active IS TRUE DO NOTHING
        RETURNING id
        ''',
        {
          'supervisor': supervisor,
          'candidature': candidature,
          'role': role,
          'evidence': evidence.trim(),
        },
      );
      if (saved.isEmpty)
        return send(409, {
          'error': 'The active appointment already exists or the selected records are unavailable.',
        });
      return send(201, {'saved': true});
    }
    send(404, {'error': 'Page not found.'});
  } on FormatException {
    send(400, {'error': 'Invalid request data.'});
  } catch (error) {
    stderr.writeln('Roster request failed: ${error.runtimeType}');
    send(500, {
      'error': 'The pilot could not read or save the database records.',
    });
  } finally {
    await response.close();
  }
}

Future<Map<String, Object>> workspace(Connection db, String account) async {
  if (account == 'admin') {
    return {
      'admin': true,
      'supervisors': await rows(db, '''
        SELECT academic_reference AS reference, full_name AS name
        FROM orbit.academics
        WHERE academic_reference IN ('UAT-HAMZAH', 'UAT-NORAINI', 'UAT-DAVID', 'UAT-FARIDAH')
        ORDER BY full_name
        '''),
      'candidates': await rows(db, '''
        SELECT c.candidature_reference AS reference, student.full_name AS name
        FROM orbit.candidatures c
        JOIN orbit.candidates student ON student.id = c.candidate_id
        JOIN orbit.programmes p ON p.id = c.programme_id
        WHERE p.code = 'UAT-DOCTORAL' AND c.candidature_reference LIKE 'UAT-CANDIDATURE-%'
        ORDER BY student.full_name
        '''),
    };
  }
  final academics = await rows(
    db,
    '''
    SELECT full_name AS name FROM orbit.academics WHERE academic_reference = @account
    ''',
    {'account': account},
  );
  final roster = await rows(
    db,
    '''
    SELECT student.candidate_number, student.full_name AS name, appointment.supervisor_role
    FROM orbit.supervisory_appointments appointment
    JOIN orbit.academics academic ON academic.id = appointment.academic_id
    JOIN orbit.candidatures c ON c.id = appointment.candidature_id
    JOIN orbit.candidates student ON student.id = c.candidate_id
    JOIN orbit.programmes p ON p.id = c.programme_id
    WHERE academic.academic_reference = @account AND appointment.is_active IS TRUE
      AND p.code = 'UAT-DOCTORAL' AND c.candidature_reference LIKE 'UAT-CANDIDATURE-%'
    ORDER BY student.full_name, appointment.supervisor_role
    ''',
    {'account': account},
  );
  return {
    'accountMissing': academics.isEmpty,
    'name': academics.isEmpty ? account : academics.single['name'] as String,
    'roster': roster,
    'count': roster.map((row) => row['candidate_number']).toSet().length,
  };
}

Future<List<Map<String, dynamic>>> rows(
  Connection db,
  String sql, [
  Map<String, Object?> parameters = const {},
]) async {
  final result = await db.execute(Sql.named(sql), parameters: parameters);
  return result.map((row) => row.toColumnMap()).toList();
}
