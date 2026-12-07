import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:orbit_platform/features/supervision/data/api_supervision_read_repository.dart';
import 'package:orbit_platform/features/supervision/data/supervision_read_repository.dart';
import 'package:orbit_platform/features/supervision/views/widgets/synthetic_supervision_panel.dart';

final _token = 'a' * 64;
const _row = {
  'id': 'SYN-ORB-CANDIDATURE-01',
  'candidateName': 'Synthetic Candidate One',
  'programmeName': 'Synthetic Doctorate in Systems Research',
  'roles': ['Main'],
};
const _empty = {'items': [], 'total': 0, 'nextAfter': null};

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status);

void main() {
  test('targets only the loopback API and maps roster pagination', () async {
    final client = MockClient((request) async {
      expect(request.url.origin, 'http://127.0.0.1:8082');
      expect(request.url.path, '/api/v1/me/supervisees');
      expect(request.url.queryParameters, {'limit': '25', 'after': 'previous'});
      expect(request.headers['authorization'], 'Bearer $_token');
      expect(request.followRedirects, isFalse);
      return _json({
        'items': [_row],
        'total': 2,
        'nextAfter': 'next',
      });
    });
    final page = await ApiSupervisionReadRepository(client)
        .read(SupervisionSurface.supervisor, _token, after: 'previous');
    expect(page.items.single.candidateName, 'Synthetic Candidate One');
    expect(page.items.single.roles, ['Main']);
    expect(page.total, 2);
    expect(page.nextAfter, 'next');
  });

  test('candidate and monitoring screens use distinct scoped paths', () async {
    final paths = <String>[];
    final repository = ApiSupervisionReadRepository(
      MockClient((request) async {
        paths.add(request.url.path);
        return _json(_empty);
      }),
    );
    await repository.read(SupervisionSurface.candidate, _token);
    await repository.read(SupervisionSurface.monitoring, _token);
    expect(paths, ['/api/v1/me/supervision', '/api/v1/staff/supervision']);
  });

  test(
    'maps unauthorised, unknown, server and malformed responses separately',
    () async {
      for (final (status, failure) in [
        (401, SupervisionReadFailure.unauthorized),
        (403, SupervisionReadFailure.unauthorized),
        (404, SupervisionReadFailure.notFound),
        (503, SupervisionReadFailure.unavailable),
        (200, SupervisionReadFailure.invalidResponse),
      ]) {
        final repository = ApiSupervisionReadRepository(
          MockClient((_) async => _json({'unexpected': true}, status)),
        );
        await expectLater(
          repository.read(SupervisionSurface.supervisor, _token),
          throwsA(failure),
        );
      }
    },
  );

  testWidgets('shows loading, then the synthetic API roster', (tester) async {
    final result = Completer<http.Response>();
    await _mount(tester, (_) => result.future);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    result.complete(
      _json({
        'items': [_row],
        'total': 1,
        'nextAfter': null,
      }),
    );
    await tester.pumpAndSettle();
    expect(find.text('Synthetic Candidate One'), findsOneWidget);
  });

  testWidgets('shows an authorised empty roster', (tester) async {
    await _mount(tester, (_) async => _json(_empty));
    await tester.pumpAndSettle();
    expect(
      find.text('No active doctoral supervision records.'),
      findsOneWidget,
    );
  });

  testWidgets('shows an API outage without mock rows', (tester) async {
    await _mount(tester, (_) async => _json({'error': 'unavailable'}, 503));
    await tester.pumpAndSettle();
    expect(find.text('The supervision API is unavailable.'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
  });

  testWidgets('shows unauthorised access without mock rows', (tester) async {
    await _mount(tester, (_) async => _json({'error': 'forbidden'}, 403));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'This synthetic token does not grant access to this workspace.',
      ),
      findsOneWidget,
    );
    expect(find.byType(ListTile), findsNothing);
  });
  final replayFile = Platform.environment['ORBIT_SYNTHETIC_REPLAY_FILE'];
  testWidgets(
    'disconnect stops the roster read after an in-flight identity response',
    (tester) async {
      final identity = Completer<http.Response>();
      var rosterReads = 0;
      final client = MockClient((request) async {
        if (request.url.path == '/api/v1/me') return identity.future;
        rosterReads++;
        return _json(_empty);
      });
      final session = SyntheticSupervisionSession(
        ApiSupervisionReadRepository(client),
      );
      addTearDown(session.dispose);
      session.tokenFor(SupervisionSurface.supervisor).value = _token;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SyntheticSupervisionPanel(
              session: session,
              surface: SupervisionSurface.supervisor,
              title: 'Supervisees',
            ),
          ),
        ),
      );
      session.clear();
      identity.complete(
        _json({'mode': 'synthetic', 'displayName': 'Synthetic Supervisor A'}),
      );
      await tester.pumpAndSettle();
      expect(rosterReads, 0);
      expect(find.text('Synthetic development token'), findsOneWidget);
      expect(find.byType(ListTile), findsNothing);
    },
  );

  for (final (surface, visible) in [
    (SupervisionSurface.supervisor, 'Synthetic Candidate One'),
    (SupervisionSurface.candidate, 'Synthetic Supervisor A'),
    (SupervisionSurface.monitoring, 'Synthetic Candidate Three'),
  ]) {
    testWidgets('renders PostgreSQL-backed ${surface.name} response', (
      tester,
    ) async {
      final replay = jsonDecode(File(replayFile!).readAsStringSync()) as Map;
      final response = replay[surface.name] as Map;
      await _mount(
        tester,
        (_) async => _json(response['page'] as Object),
        surface: surface,
        profile: response['profile'],
      );
      await tester.pumpAndSettle();
      expect(find.text(visible), findsOneWidget);
    }, skip: replayFile == null);
  }
}

Future<void> _mount(
  WidgetTester tester,
  Future<http.Response> Function(http.Request) read, {
  SupervisionSurface surface = SupervisionSurface.supervisor,
  Object? profile,
}) async {
  final session = SyntheticSupervisionSession(
    ApiSupervisionReadRepository(
      MockClient(
        (request) async => request.url.path == '/api/v1/me'
            ? _json(
                profile ??
                    {
                      'mode': 'synthetic',
                      'displayName': 'Synthetic Supervisor A',
                    },
              )
            : read(request),
      ),
    ),
  );
  session.tokenFor(surface).value = _token;
  addTearDown(session.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SyntheticSupervisionPanel(
          session: session,
          surface: surface,
          title: 'Supervisees',
        ),
      ),
    ),
  );
  await tester.pump();
}
