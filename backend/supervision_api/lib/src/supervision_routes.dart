import 'dart:convert';
import 'dart:io';

import 'health.dart';
import 'synthetic_auth.dart';
import 'synthetic_supervision_store.dart';

final class SupervisionRoutes {
  SupervisionRoutes(
    this._store,
    this._auth, {
    SyntheticWorkspaceReads? workspaces,
  }) : _workspaces = workspaces;

  final SyntheticSupervisionStore _store;
  final SyntheticAuth _auth;
  final SyntheticWorkspaceReads? _workspaces;

  static const _me = '/api/v1/me';
  static const _roster = '$_me/supervisees';
  static const _candidate = '$_me/supervision';
  static const _monitor = '/api/v1/staff/supervision';
  static final _candidatureId = RegExp(r'^SYN-ORB-CANDIDATURE-[0-9]{2}$');

  Future<HealthResponse> dispatch(
    String method,
    Uri uri,
    List<String> authorization,
  ) async {
    final path = uri.path;
    final detail = path.startsWith('$_roster/');
    if (path != _me &&
        path != _roster &&
        path != _candidate &&
        path != _monitor &&
        !detail) {
      return _error(HttpStatus.notFound, 'not_found');
    }
    if (method != 'GET') {
      return _error(HttpStatus.methodNotAllowed, 'method_not_allowed');
    }
    final academic = _auth.identify(
      authorization.length == 1 ? authorization.single : null,
    );
    if (academic == null)
      return _error(HttpStatus.unauthorized, 'unauthorized');

    try {
      if (academic == syntheticCandidate || academic == syntheticMonitor) {
        final candidate = academic == syntheticCandidate;
        if (path == _me) {
          return _ok({
            'mode': 'synthetic',
            'displayName': candidate
                ? 'Synthetic Candidate Two'
                : 'Synthetic Monitoring Officer',
            'capabilities': [
              candidate ? 'read_own_supervision' : 'read_synthetic_monitoring',
            ],
          });
        }
        final workspace = _workspaces;
        if (workspace == null || path != (candidate ? _candidate : _monitor)) {
          return _error(HttpStatus.forbidden, 'forbidden');
        }
        if (uri.hasQuery) return _error(HttpStatus.badRequest, 'invalid_query');
        final items = candidate
            ? await workspace.candidateAssignments(academic)
            : await workspace.monitoringAssignments();
        return _ok({
          'items': [
            for (final item in items)
              {
                ..._json(item.candidature),
                'supervisorName': item.supervisorName,
              },
          ],
          'total': items.length,
          'nextAfter': null,
        });
      }
      if (path == _candidate || path == _monitor) {
        return _error(HttpStatus.forbidden, 'forbidden');
      }
      final profile = await _store.profile(academic);
      if (profile == null)
        return _error(HttpStatus.unauthorized, 'unauthorized');

      if (path == _me) {
        return _ok({
          'mode': 'synthetic',
          'academicReference': profile.reference,
          'displayName': profile.name,
          'capabilities': ['read_own_supervisees'],
        });
      }
      if (detail) {
        final id = path.substring(_roster.length + 1);
        if (!_validId(id)) return _error(HttpStatus.notFound, 'not_found');
        final item = await _store.supervisee(academic, id);
        return item == null
            ? _error(HttpStatus.notFound, 'not_found')
            : _ok(_json(item));
      }

      final filters = uri.queryParametersAll;
      if (filters.entries.any(
        (filter) =>
            (filter.key != 'after' && filter.key != 'limit') ||
            filter.value.length != 1,
      )) {
        return _error(HttpStatus.badRequest, 'invalid_pagination');
      }
      final after = uri.queryParameters['after'];
      final limit = int.tryParse(uri.queryParameters['limit'] ?? '25');
      if (limit == null ||
          limit < 1 ||
          limit > 100 ||
          (after != null && !_validId(after))) {
        return _error(HttpStatus.badRequest, 'invalid_pagination');
      }
      final page = await _store.roster(
        academic,
        after: after,
        limit: limit + 1,
      );
      final items = page.items.take(limit).toList();
      return _ok({
        'items': items.map(_json).toList(),
        'total': page.total,
        'nextAfter': page.items.length > limit ? items.last.id : null,
      });
    } on Exception {
      return _error(HttpStatus.serviceUnavailable, 'database_unavailable');
    }
  }

  bool _validId(String id) =>
      id.length == 'SYN-ORB-CANDIDATURE-01'.length &&
      _candidatureId.hasMatch(id);

  Map<String, Object> _json(SyntheticSupervisee item) => {
    'id': item.id,
    'candidateName': item.candidateName,
    'programmeCode': item.programmeCode,
    'programmeName': item.programmeName,
    'roles': item.roles,
  };

  HealthResponse _ok(Map<String, Object?> data) =>
      (statusCode: HttpStatus.ok, body: jsonEncode(data));

  HealthResponse _error(int status, String code) =>
      (statusCode: status, body: jsonEncode({'error': code}));
}
