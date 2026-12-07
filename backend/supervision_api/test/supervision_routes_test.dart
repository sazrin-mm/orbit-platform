import 'package:orbit_supervision_api/src/supervision_routes.dart';
import 'package:orbit_supervision_api/src/synthetic_auth.dart';
import 'package:orbit_supervision_api/src/synthetic_supervision_store.dart';
import 'package:test/test.dart';

import 'synthetic_support.dart';

const _roster = '/api/v1/me/supervisees';
const _id = 'SYN-ORB-CANDIDATURE-01';

final class FakeStore implements SyntheticSupervisionStore {
  bool fail = false;
  int reads = 0;

  static const item = (
    id: _id,
    candidateName: 'Synthetic Candidate',
    programmeCode: 'SYN-ORB-PHD',
    programmeName: 'Synthetic Doctorate',
    roles: ['Main'],
  );

  @override
  Future<SyntheticProfile?> profile(String academicReference) async {
    reads++;
    if (fail) throw Exception('private database error');
    return (reference: academicReference, name: 'Synthetic Supervisor');
  }

  @override
  Future<SyntheticRoster> roster(
    String academicReference, {
    required String? after,
    required int limit,
  }) async => academicReference == syntheticSupervisorA
      ? (total: 1, items: after == null ? [item] : <SyntheticSupervisee>[])
      : (total: 0, items: <SyntheticSupervisee>[]);

  @override
  Future<SyntheticSupervisee?> supervisee(
    String academicReference,
    String candidatureReference,
  ) async =>
      academicReference == syntheticSupervisorA && candidatureReference == _id
      ? item
      : null;
}

void main() {
  late FakeStore store;
  late SupervisionRoutes routes;

  setUp(() {
    store = FakeStore();
    routes = SupervisionRoutes(store, syntheticAuth());
  });

  test(
    'uses the token to identify the supervisor and marks the mode',
    () async {
      final result = await request(routes, '/api/v1/me');
      expect(result.status, 200);
      expect(result.body['academicReference'], syntheticSupervisorA);
      expect(result.body['mode'], 'synthetic');
    },
  );

  test(
    'rejects missing, invalid and duplicate tokens before reading data',
    () async {
      expect((await request(routes, _roster, as: null)).status, 401);
      expect((await request(routes, _roster, as: 'f' * 64)).status, 401);
      final duplicate = await routes.dispatch('GET', Uri.parse(_roster), [
        'Bearer ${syntheticTokens['ORBIT_SYNTHETIC_TOKEN_A']}',
        'Bearer ${syntheticTokens['ORBIT_SYNTHETIC_TOKEN_B']}',
      ]);
      expect(duplicate.statusCode, 401);
      expect(store.reads, 0);
    },
  );

  test('rejects missing, malformed and reused synthetic secrets', () {
    expect(() => SyntheticAuth.fromEnvironment({}), throwsFormatException);
    expect(
      () => SyntheticAuth.fromEnvironment({
        ...syntheticTokens,
        'ORBIT_SYNTHETIC_TOKEN_B': 'short',
      }),
      throwsFormatException,
    );
    expect(
      () => SyntheticAuth.fromEnvironment({
        ...syntheticTokens,
        'ORBIT_SYNTHETIC_TOKEN_B': 'a' * 64,
      }),
      throwsFormatException,
    );
  });

  test(
    'returns only the permitted fields for an assigned candidature',
    () async {
      final roster = await request(routes, _roster);
      expect(roster.status, 200);
      expect(roster.body['total'], 1);
      final detail = await request(routes, '$_roster/$_id');
      expect(detail.status, 200);
      expect(
        detail.body.keys,
        unorderedEquals([
          'id',
          'candidateName',
          'programmeCode',
          'programmeName',
          'roles',
        ]),
      );
    },
  );

  test('returns identical results for unknown and unassigned IDs', () async {
    final denied = await request(routes, '$_roster/$_id', as: 'B');
    final unknown = await request(routes, '$_roster/SYN-ORB-CANDIDATURE-99');
    expect(denied.status, 404);
    expect(unknown.status, 404);
    expect(denied.body, unknown.body);
  });

  test(
    'returns an empty successful roster and preserves totals on later pages',
    () async {
      final empty = await request(routes, _roster, as: 'EMPTY');
      expect(empty.status, 200);
      expect(empty.body, {'items': [], 'total': 0, 'nextAfter': null});
      final pastEnd = await request(routes, '$_roster?after=$_id&limit=1');
      expect(pastEnd.body, {'items': [], 'total': 1, 'nextAfter': null});
    },
  );

  test('rejects invalid pages and caller-supplied identity filters', () async {
    for (final query in [
      'limit=0',
      'limit=101',
      'limit=1&limit=2',
      'after=bad',
      'academic=SYN-ORB-SUP-B',
    ]) {
      expect((await request(routes, '$_roster?$query')).status, 400);
    }
  });

  test('returns 503 without exposing diagnostics or fixture data', () async {
    store.fail = true;
    final failed = await request(routes, _roster);
    expect(failed.status, 503);
    expect(failed.body, {'error': 'database_unavailable'});
  });

  test('exposes no write methods or pilot appointment route', () async {
    for (final method in ['POST', 'PATCH', 'PUT', 'DELETE']) {
      expect((await request(routes, _roster, method: method)).status, 405);
    }
    expect(
      (await request(routes, '/api/appointments', method: 'POST')).status,
      404,
    );
    expect(store.reads, 0);
  });
}
