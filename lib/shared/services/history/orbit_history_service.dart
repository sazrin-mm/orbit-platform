import 'package:flutter/foundation.dart';
import 'orbit_history_entry.dart';
import 'orbit_history_stub.dart'
    if (dart.library.html) 'orbit_history_web.dart';

export 'orbit_history_entry.dart';

/// Central coordinator for ORBIT top-level web history and browser Back/Forward navigation.
class OrbitHistoryService {
  static final OrbitHistoryService instance = OrbitHistoryService._();
  OrbitHistoryService._();

  final OrbitHistoryBackend _backend = createHistoryBackend();
  final List<OrbitHistoryEntry> _stack = [];
  int _currentIndex = -1;
  bool _isNavigatingHistory = false;
  void Function(OrbitHistoryEntry)? _onRestoreCallback;

  List<OrbitHistoryEntry> get stack => List.unmodifiable(_stack);
  int get currentIndex => _currentIndex;
  OrbitHistoryEntry? get currentEntry =>
      (_currentIndex >= 0 && _currentIndex < _stack.length)
          ? _stack[_currentIndex]
          : null;

  bool get canPop => _currentIndex > 0;
  bool get canForward => _currentIndex >= 0 && _currentIndex < _stack.length - 1;

  /// Initializes history with the baseline entry.
  void init({
    required String initialRoute,
    required String initialProfileId,
    required void Function(OrbitHistoryEntry) onRestore,
  }) {
    _onRestoreCallback = onRestore;
    _stack.clear();
    final entry = OrbitHistoryEntry(
      route: initialRoute,
      profileId: initialProfileId,
    );
    _stack.add(entry);
    _currentIndex = 0;

    _backend.init(
      initialEntry: entry,
      onRestore: _handleBackendRestore,
    );
  }

  void _handleBackendRestore(OrbitHistoryEntry restored) {
    if (_isNavigatingHistory) return;

    // Search stack for matching entry
    final targetIndex = (restored.profileId.isNotEmpty)
        ? _stack.lastIndexWhere(
            (e) => e.route == restored.route && e.profileId == restored.profileId,
          )
        : _stack.lastIndexWhere((e) => e.route == restored.route);

    if (targetIndex >= 0) {
      _currentIndex = targetIndex;
      _isNavigatingHistory = true;
      _onRestoreCallback?.call(_stack[targetIndex]);
      _isNavigatingHistory = false;
    } else {
      // Direct navigation via URL or external deep link
      _stack.add(restored);
      _currentIndex = _stack.length - 1;
      _isNavigatingHistory = true;
      _onRestoreCallback?.call(restored);
      _isNavigatingHistory = false;
    }
  }

  /// Pushes a new route and profileId snapshot to history.
  /// Deduplicates identical contiguous entries.
  void push({required String route, required String profileId}) {
    if (_isNavigatingHistory) return;

    if (_currentIndex >= 0 && _currentIndex < _stack.length) {
      final current = _stack[_currentIndex];
      if (current.route == route && current.profileId == profileId) {
        return; // Duplicate route selection does NOT create duplicate history
      }
    }

    // Truncate any forward history if navigating from an earlier point in the stack
    if (_currentIndex < _stack.length - 1) {
      _stack.removeRange(_currentIndex + 1, _stack.length);
    }

    final entry = OrbitHistoryEntry(route: route, profileId: profileId);
    _stack.add(entry);
    _currentIndex = _stack.length - 1;

    _backend.pushState(entry);
  }

  /// Replaces the current ORBIT history entry and URL state.
  void replace({required String route, required String profileId}) {
    if (_isNavigatingHistory) return;

    final entry = OrbitHistoryEntry(route: route, profileId: profileId);
    if (_currentIndex >= 0 && _currentIndex < _stack.length) {
      _stack[_currentIndex] = entry;
    } else {
      _stack.add(entry);
      _currentIndex = _stack.length - 1;
    }

    _backend.replaceState(entry);
  }

  /// Programmatically pops to the previous ORBIT history state.
  OrbitHistoryEntry? pop() {
    if (!canPop) return null;

    _currentIndex--;
    final target = _stack[_currentIndex];

    _isNavigatingHistory = true;
    _onRestoreCallback?.call(target);
    _isNavigatingHistory = false;

    if (kIsWeb) {
      _backend.goBack();
    }
    return target;
  }

  /// Programmatically moves forward to the next ORBIT history state.
  OrbitHistoryEntry? forward() {
    if (!canForward) return null;

    _currentIndex++;
    final target = _stack[_currentIndex];

    _isNavigatingHistory = true;
    _onRestoreCallback?.call(target);
    _isNavigatingHistory = false;

    if (kIsWeb) {
      _backend.goForward();
    }
    return target;
  }

  /// For test fixtures only: resets internal state.
  @visibleForTesting
  void resetForTesting() {
    _stack.clear();
    _currentIndex = -1;
    _isNavigatingHistory = false;
    _onRestoreCallback = null;
  }

  void dispose() {
    _backend.dispose();
    _stack.clear();
    _currentIndex = -1;
    _onRestoreCallback = null;
  }
}
