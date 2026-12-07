import 'dart:convert';
import 'dart:io';

import 'package:orbit_supervision_api/src/account_database.dart';
import 'package:orbit_supervision_api/src/database.dart';
import 'package:orbit_supervision_api/src/database_config.dart';
import 'package:orbit_supervision_api/src/development_accounts.dart';
import 'package:orbit_supervision_api/src/doctoral_workspace_store.dart';
import 'package:orbit_supervision_api/src/health.dart';

Future<void> main(List<String> args) async {
  if (args.length != 1 || args.single != '--serve-development-accounts') {
    stderr.writeln(
      'Use --serve-development-accounts for the local synthetic service.',
    );
    exitCode = 64;
    return;
  }
  try {
    final environment = Platform.environment;
    final origin =
        environment['ORBIT_AUTH_WEB_ORIGIN'] ?? 'http://127.0.0.1:8079';
    final uri = Uri.tryParse(origin);
    if (uri == null ||
        uri.scheme != 'http' ||
        uri.host != '127.0.0.1' ||
        !uri.hasPort ||
        uri.port < 1 ||
        uri.port > 65535 ||
        uri.origin != origin) {
      throw const FormatException(
        'Use an exact http://127.0.0.1:port development origin.',
      );
    }
    final pool = accountDatabase(environment);
    SupervisionDatabase? supervision;
    try {
      await verifyAccountDatabase(pool);
      supervision = SupervisionDatabase(
        DatabaseConfig.fromEnvironment(environment),
      );
      if (!await supervision.isAvailable()) {
        throw const FormatException(
          'Could not verify the read-only supervision connection.',
        );
      }
      final service = DevelopmentAccounts(
        pool,
        supervision.syntheticStore,
        await hashAccountPassword(newSessionSecret()),
        doctoral: environment['ORBIT_DOCTORAL_READS'] == 'true'
            ? PostgresDoctoralWorkspaceReads(pool)
            : null,
        fixtureAccounts: environment['ORBIT_PERSONA_ACCOUNTS'] == 'true',
      );
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 8083);
      stdout.writeln(
        'ORBIT synthetic accounts listening on http://127.0.0.1:8083.',
      );
      await for (final request in server) {
        await _handle(request, origin, service);
      }
    } finally {
      await supervision?.close();
      await pool.close(force: true);
    }
  } on FormatException catch (error) {
    stderr.writeln(error.message);
    exitCode = 1;
  } on Exception {
    stderr.writeln(
      'Could not start the ORBIT development authentication service.',
    );
    exitCode = 1;
  }
}

Future<void> _handle(
  HttpRequest request,
  String allowedOrigin,
  DevelopmentAccounts service,
) async {
  try {
    final origins = request.headers['origin'];
    if (origins != null) {
      if (origins.length != 1 || origins.single != allowedOrigin) {
        await writeResponse(request, (
          statusCode: 403,
          body: '{"error":"origin_not_allowed"}',
        ));
        return;
      }
      request.response.headers.set(
        'access-control-allow-origin',
        allowedOrigin,
      );
      request.response.headers.set('vary', 'Origin');
    }
    if (request.method == 'OPTIONS' && origins != null) {
      request.response.headers.set(
        'access-control-allow-methods',
        'GET, POST, PATCH',
      );
      request.response.headers.set(
        'access-control-allow-headers',
        'Content-Type, Authorization',
      );
      request.response.statusCode = 204;
      await request.response.close();
      return;
    }
    if (request.uri.hasQuery) {
      await writeResponse(request, (
        statusCode: 400,
        body: '{"error":"invalid_fields"}',
      ));
      return;
    }
    final auth = request.headers[HttpHeaders.authorizationHeader];
    var body = <String, dynamic>{};
    if (request.method == 'POST' || request.method == 'PATCH') {
      if (request.headers.contentType?.mimeType != 'application/json') {
        await writeResponse(request, (
          statusCode: 415,
          body: '{"error":"invalid_fields"}',
        ));
        return;
      }
      final bytes = <int>[];
      await for (final chunk in request.timeout(const Duration(seconds: 5))) {
        if (bytes.length + chunk.length > 8192) {
          await writeResponse(request, (
            statusCode: 413,
            body: '{"error":"invalid_fields"}',
          ));
          return;
        }
        bytes.addAll(chunk);
      }
      final json = jsonDecode(utf8.decode(bytes));
      if (json is! Map<String, dynamic>) throw const FormatException();
      body = json;
    }
    final result = await service.dispatch(
      request.method,
      request.uri.path,
      body,
      auth?.length == 1 ? auth!.single : null,
    );
    await writeResponse(request, result);
  } on FormatException {
    await writeResponse(request, (
      statusCode: 400,
      body: '{"error":"invalid_fields"}',
    ));
  } on Exception {
    try {
      await writeResponse(request, (
        statusCode: 503,
        body: '{"error":"unavailable"}',
      ));
    } on Exception {
      // The client may have disconnected. Never log request details.
    }
  }
}
