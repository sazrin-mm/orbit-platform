import 'package:flutter/foundation.dart';

/// Non-web fallback stub for paper exporter
void exportFileToBrowser({
  required String filename,
  required String content,
  required String mimeType,
}) {
  debugPrint('[Stub] exportFileToBrowser: $filename ($mimeType)');
}

void triggerBrowserPrint() {
  debugPrint('[Stub] triggerBrowserPrint called');
}

void exportBytesToBrowser({
  required String filename,
  required List<int> bytes,
  required String mimeType,
}) {
  debugPrint('[Stub] exportBytesToBrowser: $filename ($mimeType, ${bytes.length} bytes)');
}

bool printHtmlDocument(String htmlContent, {String title = 'Dokumen Rasmi Mesyuarat'}) {
  debugPrint('[Stub] printHtmlDocument called (title: $title, length: ${htmlContent.length})');
  return true;
}



