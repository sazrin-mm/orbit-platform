import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'supervision_read_repository.dart';

final class ApiSupervisionReadRepository implements SupervisionReadRepository {
  ApiSupervisionReadRepository(this._client);

  final http.Client _client;
  static const _host = '127.0.0.1:8082';

  @override
  Future<String> displayName(String token) async {
    final data = await _get('/api/v1/me', token);
    if (data['mode'] != 'synthetic' || data['displayName'] is! String) {
      throw SupervisionReadFailure.invalidResponse;
    }
    return data['displayName'] as String;
  }

  @override
  Future<SupervisionPage> read(
    SupervisionSurface surface,
    String token, {
    String? after,
  }) async {
    final path = switch (surface) {
      SupervisionSurface.supervisor => '/api/v1/me/supervisees',
      SupervisionSurface.monitoring => '/api/v1/staff/supervision',
      SupervisionSurface.candidate => '/api/v1/me/supervision',
    };
    final data = await _get(path, token, switch (surface) {
      SupervisionSurface.supervisor => {
        'limit': '25',
        if (after != null) 'after': after,
      },
      _ => null,
    });
    final items = data['items'];
    final total = data['total'];
    final next = data['nextAfter'];
    if (items is! List ||
        total is! int ||
        total < items.length ||
        (next != null && (next is! String || next.isEmpty || next == after))) {
      throw SupervisionReadFailure.invalidResponse;
    }
    return (
      items: [for (final item in items) _row(item)],
      total: total,
      nextAfter: next as String?,
    );
  }

  @override
  Future<SupervisionReadRow> supervisee(String token, String id) async => _row(
    await _get('/api/v1/me/supervisees/${Uri.encodeComponent(id)}', token),
  );

  Future<Map<String, dynamic>> _get(
    String path,
    String token, [
    Map<String, String>? query,
  ]) async {
    if (!kDebugMode) throw SupervisionReadFailure.unauthorized;
    try {
      final request = http.Request('GET', Uri.http(_host, path, query))
        ..followRedirects = false
        ..headers['Authorization'] = 'Bearer $token';
      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 8));
      switch (response.statusCode) {
        case 200:
          final body = jsonDecode(utf8.decode(response.bodyBytes));
          if (body is Map<String, dynamic>) return body;
          throw SupervisionReadFailure.invalidResponse;
        case 401:
        case 403:
          throw SupervisionReadFailure.unauthorized;
        case 404:
          throw SupervisionReadFailure.notFound;
        default:
          throw SupervisionReadFailure.unavailable;
      }
    } on FormatException {
      throw SupervisionReadFailure.invalidResponse;
    } on TimeoutException {
      throw SupervisionReadFailure.unavailable;
    } on http.ClientException {
      throw SupervisionReadFailure.unavailable;
    }
  }

  SupervisionReadRow _row(Object? row) {
    if (row is! Map<String, dynamic>)
      throw SupervisionReadFailure.invalidResponse;
    final id = row['id'];
    final candidate = row['candidateName'];
    final programme = row['programmeName'];
    final roles = row['roles'];
    final supervisor = row['supervisorName'];
    if (id is! String ||
        candidate is! String ||
        programme is! String ||
        roles is! List ||
        roles.isEmpty ||
        roles.any((role) => role != 'Main' && role != 'Co') ||
        (supervisor != null && supervisor is! String)) {
      throw SupervisionReadFailure.invalidResponse;
    }
    return SupervisionReadRow(
      id: id,
      candidateName: candidate,
      programme: programme,
      roles: List<String>.unmodifiable(roles.cast<String>()),
      supervisorName: supervisor as String?,
    );
  }
}
