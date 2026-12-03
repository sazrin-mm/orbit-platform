// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:convert';
import 'dart:html' as html;

/// Web implementation using Blob and AnchorElement to trigger true file downloads
void exportFileToBrowser({
  required String filename,
  required String content,
  required String mimeType,
}) {
  try {
    final bytes = utf8.encode(content);
    final blob = html.Blob([bytes], mimeType);
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..setAttribute('download', filename)
      ..style.display = 'none';

    html.document.body?.children.add(anchor);
    anchor.click();
    html.document.body?.children.remove(anchor);
    Future.delayed(const Duration(milliseconds: 1500), () {
      html.Url.revokeObjectUrl(url);
    });
  } catch (e) {
    html.window.console.error('Error exporting file: $e');
  }
}

/// Web implementation using Blob and AnchorElement to trigger binary file downloads (e.g. true PDF bytes)
void exportBytesToBrowser({
  required String filename,
  required List<int> bytes,
  required String mimeType,
}) {
  try {
    final blob = html.Blob([bytes], mimeType);
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..setAttribute('download', filename)
      ..style.display = 'none';

    html.document.body?.children.add(anchor);
    anchor.click();
    html.document.body?.children.remove(anchor);
    Future.delayed(const Duration(milliseconds: 1500), () {
      html.Url.revokeObjectUrl(url);
    });
  } catch (e) {
    html.window.console.error('Error exporting binary file: $e');
  }
}

/// Triggers the browser's native print dialogue for the current window
void triggerBrowserPrint() {
  try {
    html.window.print();
  } catch (e) {
    html.window.console.error('Error triggering print: $e');
  }
}

/// Prints an isolated HTML document in a dedicated printable browser window / tab
/// synchronously triggered from user gesture, with automatic print invocation and fallback controls
bool printHtmlDocument(String htmlContent, {String title = 'Dokumen Rasmi Mesyuarat'}) {
  try {
    // 1. Synchronously open a new blank window within the user gesture stack
    final dynamic printWindow = html.window.open('', '_blank');
    if (printWindow != null) {
      final dynamic doc = printWindow.document;
      if (doc != null) {
        doc.open();
        doc.write(htmlContent);
        doc.close();
      }

      printWindow.focus();

      // Trigger print automatically after document paints
      Future.delayed(const Duration(milliseconds: 350), () {
        try {
          printWindow.focus();
          printWindow.print();
        } catch (e) {
          html.window.console.error('Error invoking printWindow.print(): $e');
        }
      });
      return true;
    }
  } catch (e) {
    html.window.console.error('Error in window.open print: $e');
  }

  // 2. Fallback if window.open fails or is restricted: inject a hidden iframe
  try {
    final iframe = html.IFrameElement()
      ..style.position = 'fixed'
      ..style.right = '0'
      ..style.bottom = '0'
      ..style.width = '200px'
      ..style.height = '200px'
      ..style.border = '0'
      ..srcdoc = htmlContent;

    html.document.body?.children.add(iframe);

    iframe.onLoad.first.then((_) {
      try {
        final dynamic win = iframe.contentWindow;
        win?.focus();
        win?.print();
      } catch (e) {
        html.window.console.error('Error invoking fallback iframe print: $e');
      }
      Future.delayed(const Duration(seconds: 4), () {
        iframe.remove();
      });
    });
    return true;
  } catch (e) {
    html.window.console.error('Error in fallback print: $e');
    return false;
  }
}

