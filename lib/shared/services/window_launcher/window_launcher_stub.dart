/// Stub implementation for non-web platforms / VM tests.
bool launchWebWindow(String url, String windowName, String windowFeatures) {
  // On non-web or VM tests, return false to trigger direct navigation / fallback.
  return false;
}

String? getWebWindowHash() {
  return null;
}

void launchExternalUrl(String url) {}
