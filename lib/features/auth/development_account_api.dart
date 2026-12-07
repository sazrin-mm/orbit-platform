import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

final class AccountApiException implements Exception {
  const AccountApiException(this.code);
  final String code;

  String get message => switch (code) {
    'invalid_credentials' => 'The sign-in details were not recognised.',
    'account_exists' => 'That username or email address is already in use.',
    'invalid_fields' => 'Check the required fields and password requirements.',
    'pending_approval' => 'Your account is awaiting approval.',
    'account_disabled' => 'Your account is disabled.',
    'session_expired' => 'Your session has expired. Sign in again.',
    'slow_down' => 'Too many attempts. Try again in a minute.',
    'incorrect_current_password' => 'The current password did not match.',
    'doctoral_unlinked' => 'Identity verification pending. This account is not linked to a verified student or academic record.',
    'doctoral_unavailable' => 'Identity verification is unavailable. ORBIT cannot open a doctoral workspace until the verified records service is enabled.',
    _ => 'The ORBIT account service is unavailable. Try again shortly.',
  };
}

final class DevelopmentAccountApi {
  DevelopmentAccountApi(this._client);
  final http.Client _client;
  String? _token;

  Future<Map<String, dynamic>> signIn(
    String identifier,
    String password,
    bool remember,
  ) async {
    final data = await _request('POST', 'login', {
      'identifier': identifier,
      'password': password,
      'remember': remember,
    });
    final token = data['token'];
    final profile = data['profile'];
    if (token is! String ||
        token.length != 43 ||
        profile is! Map<String, dynamic>) {
      throw const AccountApiException('unavailable');
    }
    _token = token;
    return profile;
  }

  Future<void> register(Map<String, Object> body) async {
    await _request('POST', 'register', body);
  }

  Future<Map<String, dynamic>> workspace() => _request('GET', 'workspace');
  Future<Map<String, dynamic>> doctoralWorkspace() => _request('GET', 'doctoral');

  Future<Map<String, dynamic>> update(String displayName, String contact) =>
      _request('PATCH', 'me', {'displayName': displayName, 'contact': contact});

  Future<void> changePassword(
    String current,
    String password,
    String confirm,
  ) async {
    await _request('POST', 'password', {
      'current': current,
      'password': password,
      'confirm': confirm,
    });
    _token = null;
  }

  Future<void> signOut() async {
    try {
      await _request('POST', 'logout', {});
    } finally {
      _token = null;
    }
  }

  void close() {
    _token = null;
    _client.close();
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String endpoint, [
    Map<String, Object>? body,
  ]) async {
    if (kReleaseMode) throw const AccountApiException('unavailable');
    try {
      final request =
          http.Request(
              method,
              Uri.http('127.0.0.1:8083', '/api/auth/$endpoint'),
            )
            ..followRedirects = false
            ..headers['Accept'] = 'application/json';
      if (_token case final token?)
        request.headers['Authorization'] = 'Bearer $token';
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 15));
      final json = jsonDecode(utf8.decode(response.bodyBytes));
      if (json is! Map<String, dynamic>)
        throw const AccountApiException('unavailable');
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final code = json['error'];
        if (code == 'session_expired' ||
            code == 'account_disabled' ||
            code == 'pending_approval') {
          _token = null;
        }
        throw AccountApiException(code is String ? code : 'unavailable');
      }
      return json;
    } on FormatException {
      throw const AccountApiException('unavailable');
    } on TimeoutException {
      throw const AccountApiException('unavailable');
    } on http.ClientException {
      throw const AccountApiException('unavailable');
    }
  }
}
