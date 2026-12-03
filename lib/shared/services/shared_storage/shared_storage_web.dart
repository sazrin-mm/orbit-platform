// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'package:flutter/foundation.dart';

/// Web implementation of SharedStorageService using window.localStorage and BroadcastChannel.
class SharedStorageService {
  static final Set<VoidCallback> _listeners = {};
  static bool _initialized = false;
  static html.BroadcastChannel? _broadcastChannel;
  static final Map<String, String> _memoryFallback = {};

  static void _ensureInitialized() {
    if (_initialized) return;
    _initialized = true;

    try {
      html.window.addEventListener('storage', (event) {
        _notifyListeners();
      });
    } catch (_) {}

    try {
      _broadcastChannel = html.BroadcastChannel('orbit_governance_sync_channel');
      _broadcastChannel?.onMessage.listen((_) {
        _notifyListeners();
      });
    } catch (_) {}
  }

  static String? getString(String key) {
    _ensureInitialized();
    try {
      return html.window.localStorage[key] ?? _memoryFallback[key];
    } catch (_) {
      return _memoryFallback[key];
    }
  }

  static bool setString(String key, String value) {
    _ensureInitialized();
    _memoryFallback[key] = value;
    try {
      html.window.localStorage[key] = value;
      _broadcastChannel?.postMessage({'key': key, 'timestamp': DateTime.now().millisecondsSinceEpoch});
      _notifyListeners();
      return true;
    } catch (e) {
      debugPrint('SharedStorageService.setString localStorage failed, attempting prune: $e');
      // Prune old proposal payloads if quota exceeded
      try {
        final keysToPrune = html.window.localStorage.keys
            .where((k) => k.startsWith('orbit_proposal_payload::') && k != key)
            .toList();
        for (final k in keysToPrune) {
          html.window.localStorage.remove(k);
        }
        // Retry write
        html.window.localStorage[key] = value;
        _broadcastChannel?.postMessage({'key': key, 'timestamp': DateTime.now().millisecondsSinceEpoch});
        _notifyListeners();
        return true;
      } catch (e2) {
        debugPrint('SharedStorageService.setString prune retry failed, retained in memory: $e2');
        // Memory fallback holds the value, notify and return true so operations are never blocked
        _notifyListeners();
        return true;
      }
    }
  }

  static List<String> getAllKeys() {
    _ensureInitialized();
    try {
      final keys = html.window.localStorage.keys.toSet();
      keys.addAll(_memoryFallback.keys);
      return keys.toList();
    } catch (_) {
      return _memoryFallback.keys.toList();
    }
  }

  static void remove(String key) {
    _ensureInitialized();
    _memoryFallback.remove(key);
    try {
      html.window.localStorage.remove(key);
      _broadcastChannel?.postMessage({'key': key, 'action': 'remove'});
    } catch (_) {}
    _notifyListeners();
  }

  static void clear() {
    _ensureInitialized();
    _memoryFallback.clear();
    try {
      html.window.localStorage.clear();
      _broadcastChannel?.postMessage({'action': 'clear'});
    } catch (_) {}
    _notifyListeners();
  }

  static void addChangeListener(VoidCallback listener) {
    _ensureInitialized();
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
