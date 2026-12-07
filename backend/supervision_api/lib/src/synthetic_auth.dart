const syntheticSupervisorA = 'SYN-ORB-SUP-A';
const syntheticSupervisorB = 'SYN-ORB-SUP-B';
const syntheticSupervisorEmpty = 'SYN-ORB-SUP-EMPTY';
const syntheticCandidate = 'SYN-ORB-CAND-02';
const syntheticMonitor = 'SYN-ORB-MONITOR';

final class SyntheticAuth {
  SyntheticAuth.fromEnvironment(Map<String, String> environment)
    : _tokens = {
        for (final (identity, suffix) in const [
          (syntheticSupervisorA, 'A'),
          (syntheticSupervisorB, 'B'),
          (syntheticSupervisorEmpty, 'EMPTY'),
        ])
          identity: _requiredToken(
            environment,
            'ORBIT_SYNTHETIC_TOKEN_$suffix',
          ),
        if (environment.containsKey('ORBIT_SYNTHETIC_TOKEN_CANDIDATE'))
          syntheticCandidate: _requiredToken(
            environment,
            'ORBIT_SYNTHETIC_TOKEN_CANDIDATE',
          ),
        if (environment.containsKey('ORBIT_SYNTHETIC_TOKEN_MONITOR'))
          syntheticMonitor: _requiredToken(
            environment,
            'ORBIT_SYNTHETIC_TOKEN_MONITOR',
          ),
      } {
    if (_tokens.values.toSet().length != _tokens.length) {
      throw const FormatException('Synthetic tokens must be distinct.');
    }
  }

  static final _tokenFormat = RegExp(r'^[0-9a-f]{64}$');
  final Map<String, String> _tokens;

  static String _requiredToken(Map<String, String> environment, String key) {
    final token = environment[key];
    if (token == null || token.length != 64 || !_tokenFormat.hasMatch(token)) {
      throw FormatException('$key must be a 64-character lowercase hex token.');
    }
    return token;
  }

  String? identify(String? authorization) {
    if (authorization == null ||
        authorization.length != 71 ||
        !authorization.toLowerCase().startsWith('bearer ')) {
      return null;
    }
    final presented = authorization.substring(7);
    if (!_tokenFormat.hasMatch(presented)) return null;

    String? identity;
    for (final entry in _tokens.entries) {
      var difference = 0;
      for (var index = 0; index < presented.length; index++) {
        difference |=
            presented.codeUnitAt(index) ^ entry.value.codeUnitAt(index);
      }
      if (difference == 0) identity = entry.key;
    }
    return identity;
  }
}
