// ignore_for_file: deprecated_member_use, unnecessary_null_comparison, avoid_web_libraries_in_flutter
import 'dart:html' as html;

/// Web implementation using window.open and window.location.
bool launchWebWindow(String url, String windowName, String windowFeatures) {
  try {
    final origin = html.window.location.origin;
    final pathname = html.window.location.pathname ?? '';
    final fullUrl = '$origin$pathname#$url';
    final newWin = html.window.open(fullUrl, windowName, windowFeatures);
    return newWin != null;
  } catch (_) {
    return false;
  }
}

String? getWebWindowHash() {
  try {
    final hash = html.window.location.hash;
    if (hash.isNotEmpty) {
      return hash.startsWith('#') ? hash.substring(1) : hash;
    }
  } catch (_) {}
  return null;
}

void launchExternalUrl(String url) {
  try {
    html.window.open(url, '_blank');
  } catch (_) {}
}
