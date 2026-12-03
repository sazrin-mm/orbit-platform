// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:async';
import 'dart:html' as html;
import 'orbit_history_entry.dart';

/// Web implementation of ORBIT History Backend using HTML5 History API (pushState/popstate).
class OrbitHistoryBackend {
  StreamSubscription? _popStateSub;
  StreamSubscription? _hashChangeSub;
  void Function(OrbitHistoryEntry)? _onRestore;

  void init({
    required OrbitHistoryEntry initialEntry,
    required void Function(OrbitHistoryEntry) onRestore,
  }) {
    _onRestore = onRestore;
    try {
      final currentHash = html.window.location.hash;
      final effectiveRoute = (currentHash.isNotEmpty && currentHash.startsWith('#/'))
          ? currentHash.substring(2)
          : initialEntry.route;

      final entry = OrbitHistoryEntry(
        route: effectiveRoute,
        profileId: initialEntry.profileId,
      );

      // Set initial state without creating a duplicate history entry
      html.window.history.replaceState(
        entry.toJson(),
        'ORBIT | ${entry.route}',
        '#/${entry.route}',
      );

      _popStateSub?.cancel();
      _popStateSub = html.window.onPopState.listen(_handlePopState);
      _hashChangeSub?.cancel();
      _hashChangeSub = html.window.onHashChange.listen((_) => _handleHashChange());
    } catch (_) {}
  }

  void _handleHashChange() {
    try {
      final hash = html.window.location.hash;
      final route = (hash.isNotEmpty && hash.startsWith('#/'))
          ? hash.substring(2)
          : (hash.isNotEmpty && hash.startsWith('#') ? hash.substring(1) : 'home');
      _onRestore?.call(OrbitHistoryEntry(route: route, profileId: ''));
    } catch (_) {}
  }

  void _handlePopState(html.PopStateEvent event) {
    try {
      if (event.state != null && event.state is Map) {
        final entry = OrbitHistoryEntry.fromJson(
          Map<String, dynamic>.from(event.state as Map),
        );
        _onRestore?.call(entry);
      } else {
        _handleHashChange();
      }
    } catch (_) {}
  }

  void pushState(OrbitHistoryEntry entry) {
    try {
      html.window.history.pushState(
        entry.toJson(),
        'ORBIT | ${entry.route}',
        '#/${entry.route}',
      );
    } catch (_) {}
  }

  void replaceState(OrbitHistoryEntry entry) {
    try {
      html.window.history.replaceState(
        entry.toJson(),
        'ORBIT | ${entry.route}',
        '#/${entry.route}',
      );
    } catch (_) {}
  }

  void goBack() {
    try {
      html.window.history.back();
    } catch (_) {}
  }

  void goForward() {
    try {
      html.window.history.forward();
    } catch (_) {}
  }

  void dispose() {
    _popStateSub?.cancel();
    _popStateSub = null;
    _hashChangeSub?.cancel();
    _hashChangeSub = null;
    _onRestore = null;
  }
}

OrbitHistoryBackend createHistoryBackend() => OrbitHistoryBackend();
