/// Represents an immutable state snapshot in ORBIT's navigation history.
class OrbitHistoryEntry {
  const OrbitHistoryEntry({
    required this.route,
    required this.profileId,
  });

  final String route;
  final String profileId;

  Map<String, dynamic> toJson() => {
        'route': route,
        'profileId': profileId,
      };

  factory OrbitHistoryEntry.fromJson(Map<String, dynamic> json) =>
      OrbitHistoryEntry(
        route: json['route'] as String? ?? 'home',
        profileId: json['profileId'] as String? ?? 'candidate_ahmad',
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OrbitHistoryEntry &&
          runtimeType == other.runtimeType &&
          route == other.route &&
          profileId == other.profileId;

  @override
  int get hashCode => Object.hash(route, profileId);

  @override
  String toString() =>
      'OrbitHistoryEntry(route: $route, profileId: $profileId)';
}
