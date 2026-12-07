enum SupervisionSurface { supervisor, monitoring, candidate }

enum SupervisionReadFailure implements Exception {
  unauthorized,
  unavailable,
  notFound,
  invalidResponse,
}

class SupervisionReadRow {
  const SupervisionReadRow({
    required this.id,
    required this.candidateName,
    required this.programme,
    required this.roles,
    this.supervisorName,
  });

  final String id;
  final String candidateName;
  final String programme;
  final List<String> roles;
  final String? supervisorName;
}

typedef SupervisionPage = ({
  List<SupervisionReadRow> items,
  int total,
  String? nextAfter,
});

abstract interface class SupervisionReadRepository {
  Future<String> displayName(String token);

  Future<SupervisionPage> read(
    SupervisionSurface surface,
    String token, {
    String? after,
  });

  Future<SupervisionReadRow> supervisee(String token, String id);
}
