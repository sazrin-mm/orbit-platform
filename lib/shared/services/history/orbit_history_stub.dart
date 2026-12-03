import 'orbit_history_entry.dart';

/// Stub implementation of ORBIT History Backend for non-web platforms and VM tests.
class OrbitHistoryBackend {
  void init({
    required OrbitHistoryEntry initialEntry,
    required void Function(OrbitHistoryEntry) onRestore,
  }) {}

  void pushState(OrbitHistoryEntry entry) {}

  void replaceState(OrbitHistoryEntry entry) {}

  void goBack() {}

  void goForward() {}

  void dispose() {}
}

OrbitHistoryBackend createHistoryBackend() => OrbitHistoryBackend();
