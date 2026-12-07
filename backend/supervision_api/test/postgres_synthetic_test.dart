import 'dart:convert';
import 'dart:io';

import 'package:orbit_supervision_api/src/database.dart';
import 'package:orbit_supervision_api/src/database_config.dart';
import 'package:orbit_supervision_api/src/supervision_routes.dart';
import 'package:test/test.dart';

import 'synthetic_support.dart';

const _roster = '/api/v1/me/supervisees';

void main() {
  test(
    'reads and scopes the seeded PostgreSQL roster through the API dispatcher',
    () async {
      final database = SupervisionDatabase(
        DatabaseConfig.fromEnvironment(Platform.environment),
      );
      addTearDown(database.close);
      expect(await database.isAvailable(), isTrue);
      final routes = SupervisionRoutes(
        database.syntheticStore,
        syntheticAuth(),
        workspaces: database.syntheticStore,
      );
      final a = await request(routes, '$_roster?limit=1');
      expect(a.status, 200);
      expect(a.body['total'], 2);
      final first = (a.body['items'] as List).single as Map;
      expect(first['id'], 'SYN-ORB-CANDIDATURE-01');
      expect(a.body['nextAfter'], first['id']);
      final page = await request(
        routes,
        '$_roster?after=${first['id']}&limit=1',
      );
      expect(page.status, 200);
      expect(page.body['total'], 2);
      expect((page.body['items'] as List).length, 1);
      expect(page.body['nextAfter'], isNull);
      final b = await request(
        routes,
        '$_roster/SYN-ORB-CANDIDATURE-02',
        as: 'B',
      );
      expect(b.status, 200);
      expect(b.body['roles'], ['Co']);
      final me = await request(routes, '/api/v1/me', as: 'B');
      expect(me.body['displayName'], 'Synthetic Supervisor B');
      expect(
        (await request(
          routes,
          '$_roster/SYN-ORB-CANDIDATURE-01',
          as: 'B',
        )).status,
        404,
      );
      expect(
        (await request(routes, '$_roster/SYN-ORB-CANDIDATURE-03')).status,
        404,
      );
      expect(
        (await request(routes, '$_roster/SYN-ORB-CANDIDATURE-04')).status,
        404,
      );
      expect(
        (await request(routes, '$_roster/SYN-ORB-CANDIDATURE-99')).status,
        404,
      );
      expect((await request(routes, _roster, as: 'EMPTY')).body['total'], 0);
      const candidate = '/api/v1/me/supervision';
      const monitoring = '/api/v1/staff/supervision';
      final own = await request(routes, candidate, as: 'CANDIDATE');
      expect(own.status, 200);
      expect(own.body['total'], 2);
      final assignments = own.body['items'] as List;
      expect(assignments.map((item) => (item as Map)['id']).toSet(), {
        'SYN-ORB-CANDIDATURE-02',
      });
      expect(
        (await request(routes, monitoring, as: 'MONITOR')).body['total'],
        4,
      );
      expect((await request(routes, monitoring, as: 'CANDIDATE')).status, 403);
      expect((await request(routes, candidate, as: 'MONITOR')).status, 403);
      expect((await request(routes, candidate)).status, 403);
      expect((await request(routes, _roster, as: 'CANDIDATE')).status, 403);
      final replayPath = Platform.environment['ORBIT_SYNTHETIC_REPLAY_FILE'];
      if (replayPath != null) {
        final cases = <String, Object>{};
        for (final (surface, actor, path) in [
          ('supervisor', 'A', _roster),
          ('candidate', 'CANDIDATE', candidate),
          ('monitoring', 'MONITOR', monitoring),
        ]) {
          final profile = await request(routes, '/api/v1/me', as: actor);
          final page = await request(routes, path, as: actor);
          expect(profile.status, 200);
          expect(page.status, 200);
          cases[surface] = {'profile': profile.body, 'page': page.body};
        }
        await File(replayPath).writeAsString(jsonEncode(cases));
      }
    },
    skip: Platform.environment['ORBIT_RUN_SYNTHETIC_DB_TEST'] == '1' ? false : 'Requires the approved synthetic seed and read-only database credentials.',
  );
}
