import 'dart:convert';

import 'package:orbit_supervision_api/src/supervision_routes.dart';
import 'package:orbit_supervision_api/src/synthetic_auth.dart';

final syntheticTokens = {
  'ORBIT_SYNTHETIC_TOKEN_A': 'a' * 64,
  'ORBIT_SYNTHETIC_TOKEN_B': 'b' * 64,
  'ORBIT_SYNTHETIC_TOKEN_EMPTY': 'c' * 64,
  'ORBIT_SYNTHETIC_TOKEN_CANDIDATE': 'd' * 64,
  'ORBIT_SYNTHETIC_TOKEN_MONITOR': 'e' * 64,
};

Future<({int status, Map<String, dynamic> body})> request(
  SupervisionRoutes routes,
  String path, {
  String? as = 'A',
  String method = 'GET',
}) async {
  final result = await routes.dispatch(method, Uri.parse(path), [
    if (as != null)
      'Bearer ${syntheticTokens['ORBIT_SYNTHETIC_TOKEN_$as'] ?? as}',
  ]);
  return (
    status: result.statusCode,
    body: jsonDecode(result.body) as Map<String, dynamic>,
  );
}

SyntheticAuth syntheticAuth() => SyntheticAuth.fromEnvironment(syntheticTokens);
