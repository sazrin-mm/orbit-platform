// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'package:flutter/foundation.dart';

/// Web implementation of SharedStorageService using window.localStorage and BroadcastChannel.
class SharedStorageService {
  static final Set<VoidCallback> _listeners = {};
  static bool _initialized = false;
  static html.BroadcastChannel? _broadcastChannel;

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
      return html.window.localStorage[key];
    } catch (_) {
      return null;
    }
  }

  static void setString(String key, String value) {
    _ensureInitialized();
    try {
      html.window.localStorage[key] = value;
      _broadcastChannel?.postMessage({'key': key, 'timestamp': DateTime.now().millisecondsSinceEpoch});
    } catch (_) {}
    _notifyListeners();
  }

  static void remove(String key) {
    _ensureInitialized();
    try {
      html.window.localStorage.remove(key);
      _broadcastChannel?.postMessage({'key': key, 'action': 'remove'});
    } catch (_) {}
    _notifyListeners();
  }

  static void clear() {
    _ensureInitialized();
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
