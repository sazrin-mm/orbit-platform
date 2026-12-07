import 'dart:io';

typedef DatabaseProbe = Future<bool> Function();
typedef HealthResponse = ({int statusCode, String body});

Future<HealthResponse> checkHealth(
  String method,
  String path,
  DatabaseProbe probe,
) async {
  if (path != '/health') {
    return (statusCode: HttpStatus.notFound, body: '{"error":"not_found"}');
  }
  if (method != 'GET') {
    return (
      statusCode: HttpStatus.methodNotAllowed,
      body: '{"error":"method_not_allowed"}',
    );
  }

  try {
    if (await probe()) {
      return (
        statusCode: HttpStatus.ok,
        body: '{"api":"available","database":"available"}',
      );
    }
  } on Exception {
    // Publish only availability. Database exceptions can contain diagnostics.
  }

  return (
    statusCode: HttpStatus.serviceUnavailable,
    body: '{"api":"available","database":"unavailable"}',
  );
}

Future<void> writeResponse(HttpRequest request, HealthResponse result) async {
  final response = request.response;
  response.statusCode = result.statusCode;
  response.headers.contentType = ContentType.json;
  response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
  if (result.statusCode == HttpStatus.methodNotAllowed) {
    response.headers.set(HttpHeaders.allowHeader, 'GET');
  }
  if (result.statusCode == HttpStatus.unauthorized) {
    response.headers.set(HttpHeaders.wwwAuthenticateHeader, 'Bearer');
  }
  response.write(result.body);
  await response.close();
}
