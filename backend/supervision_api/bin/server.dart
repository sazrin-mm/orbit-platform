import 'dart:io';

import 'package:orbit_supervision_api/src/database.dart';
import 'package:orbit_supervision_api/src/database_config.dart';
import 'package:orbit_supervision_api/src/health.dart';
import 'package:orbit_supervision_api/src/supervision_routes.dart';
import 'package:orbit_supervision_api/src/synthetic_auth.dart';

Future<void> main(List<String> arguments) async {
  if (arguments.length != 1 ||
      !const {
        '--serve',
        '--serve-synthetic',
        '--check-db',
      }.contains(arguments.single)) {
    stderr.writeln(
      'Usage: dart run bin/server.dart --serve|--serve-synthetic|--check-db',
    );
    exitCode = 64;
    return;
  }

  final DatabaseConfig config;
  final SyntheticAuth? syntheticAuth;
  final String? webOrigin;
  try {
    config = DatabaseConfig.fromEnvironment(Platform.environment);
    syntheticAuth = arguments.single == '--serve-synthetic'
        ? SyntheticAuth.fromEnvironment(Platform.environment)
        : null;
    webOrigin = syntheticAuth == null
        ? null
        : Platform.environment['ORBIT_SYNTHETIC_WEB_ORIGIN'];
    if (webOrigin != null &&
        !RegExp(r'^http://(127\.0\.0\.1|localhost):[1-9][0-9]{0,4}$')
            .hasMatch(webOrigin)) {
      throw const FormatException(
        'Synthetic web origin must be an exact loopback HTTP origin with a port.',
      );
    }
  } on FormatException catch (error) {
    stderr.writeln(error.message);
    exitCode = 78;
    return;
  }

  final database = SupervisionDatabase(config);
  final routes = syntheticAuth == null
      ? null
      : SupervisionRoutes(
          database.syntheticStore,
          syntheticAuth,
          workspaces: database.syntheticStore,
        );
  try {
    if (!await database.isAvailable()) {
      stderr.writeln('PostgreSQL reported an unexpected database or user.');
      exitCode = 1;
      return;
    }
    stdout.writeln('PostgreSQL database and read-only login verified.');
    if (arguments.single == '--check-db') return;

    final HttpServer server;
    try {
      // Binding is the port availability check, with no race between probe and bind.
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 8082);
    } on SocketException {
      stderr.writeln('Could not bind the API to 127.0.0.1:8082.');
      exitCode = 1;
      return;
    }

    stdout.writeln('Supervision API listening on http://127.0.0.1:8082.');
    if (routes != null)
      stdout.writeln('Synthetic development authentication enabled.');
    await for (final request in server) {
      try {
        final origin = request.headers['origin'];
        if (routes != null && origin != null) {
          if (origin.length != 1 ||
              webOrigin == null ||
              origin.single != webOrigin) {
            await writeResponse(request, (
              statusCode: 403,
              body: '{"error":"origin_not_allowed"}',
            ));
            continue;
          }
          request.response.headers.set(
            'access-control-allow-origin',
            webOrigin,
          );
          request.response.headers.set('vary', 'Origin');
          if (request.method == 'OPTIONS' &&
              request.headers.value('access-control-request-method') == 'GET' &&
              request.headers
                      .value('access-control-request-headers')
                      ?.toLowerCase() ==
                  'authorization') {
            request.response.headers.set('access-control-allow-methods', 'GET');
            request.response.headers.set(
              'access-control-allow-headers',
              'Authorization',
            );
            request.response.statusCode = HttpStatus.noContent;
            await request.response.close();
            continue;
          }
        }
        final result = request.uri.path == '/health' || routes == null
            ? await checkHealth(
                request.method,
                request.uri.path,
                database.isAvailable,
              )
            : await routes.dispatch(
                request.method,
                request.uri,
                request.headers[HttpHeaders.authorizationHeader] ?? const [],
              );
        await writeResponse(request, result);
      } on IOException {
        stderr.writeln('Could not write the API response.');
      }
    }
  } on Exception {
    stderr.writeln('Supervision API or PostgreSQL check failed.');
    exitCode = 1;
  } finally {
    await database.close();
  }
}
