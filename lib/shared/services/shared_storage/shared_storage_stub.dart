import 'package:flutter/foundation.dart';

/// VM / Unit test fallback implementation for SharedStorageService using an in-memory map.
class SharedStorageService {
  static final Map<String, String> _inMemoryStore = {};
  static final Set<VoidCallback> _listeners = {};

  static String? getString(String key) {
    return _inMemoryStore[key];
  }

  static void setString(String key, String value) {
    _inMemoryStore[key] = value;
    _notifyListeners();
  }

  static void remove(String key) {
    _inMemoryStore.remove(key);
    _notifyListeners();
  }

  static void clear() {
    _inMemoryStore.clear();
    _notifyListeners();
  }

  static void addChangeListener(VoidCallback listener) {
    _listeners.add(listener);
  }

  static void removeChangeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }

  static void _notifyListeners() {
    for (final listener in List<VoidCallback>.from(_listeners)) {
      try {
        listener();
      } catch (e) {
        debugPrint('Error notifying storage listener: $e');
      }
    }
  }
}
