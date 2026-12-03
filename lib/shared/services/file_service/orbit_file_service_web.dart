// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:async';
import 'dart:html' as html;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'orbit_platform_file.dart';

/// Web implementation of browser file picking using HTML Input element and FileReader.
class OrbitFilePlatformServiceImpl {
  static OrbitPlatformFile? _mockFile;
  static String? _mockError;

  // Tracking properties for verification and automated tests
  static OrbitPlatformFile? lastViewedOrDownloadedFile;
  static int viewOrDownloadCallCount = 0;
  static bool wasDownloadAnchorTriggered = false;
  static bool wasNewTabRequested = false;
  static String? lastErrorMessage;
  static String? lastAttemptedAction;

  static void resetTracking() {
    lastViewedOrDownloadedFile = null;
    viewOrDownloadCallCount = 0;
    wasDownloadAnchorTriggered = false;
    wasNewTabRequested = false;
    lastErrorMessage = null;
    lastAttemptedAction = null;
  }

  static void setMockResult({OrbitPlatformFile? file, String? error}) {
    _mockFile = file;
    _mockError = error;
  }

  static void clearMock() {
    _mockFile = null;
    _mockError = null;
  }

  static Future<OrbitFilePickResult> pickFile({
    required List<String> allowedExtensions,
    int maxSizeBytes = 25 * 1024 * 1024,
    String? acceptTypes,
  }) async {
    if (_mockError != null) {
      return OrbitFilePickResult.error(_mockError);
    }
    if (_mockFile != null) {
      if (_mockFile!.size > maxSizeBytes) {
        final maxMb = (maxSizeBytes / (1024 * 1024)).toStringAsFixed(1);
        return OrbitFilePickResult.error('File size exceeds the maximum permitted limit of $maxMb MB.');
      }
      return OrbitFilePickResult.success(_mockFile!);
    }

    final completer = Completer<OrbitFilePickResult>();
    final input = html.FileUploadInputElement();
    input.draggable = true;

    if (acceptTypes != null && acceptTypes.isNotEmpty) {
      input.accept = acceptTypes;
    } else if (allowedExtensions.isNotEmpty) {
      input.accept = allowedExtensions.map((e) => e.startsWith('.') ? e : '.$e').join(',');
    }

    input.style.display = 'none';
    html.document.body?.append(input);

    input.onChange.listen((event) {
      final files = input.files;
      if (files == null || files.isEmpty) {
        if (!completer.isCompleted) {
          completer.complete(const OrbitFilePickResult.cancelled());
        }
        input.remove();
        return;
      }

      final file = files[0];
      final fileName = file.name;
      final fileSize = file.size;

      // Extension validation
      final ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : '';
      if (allowedExtensions.isNotEmpty) {
        final cleanAllowed = allowedExtensions.map((e) => e.replaceAll('.', '').toLowerCase()).toList();
        if (!cleanAllowed.contains(ext)) {
          final allowedStr = cleanAllowed.join(', ').toUpperCase();
          if (!completer.isCompleted) {
            completer.complete(OrbitFilePickResult.error(
              'Invalid file format ($ext). Only $allowedStr files are permitted.',
            ));
          }
          input.remove();
          return;
        }
      }

      // Size validation
      if (fileSize > maxSizeBytes) {
        final maxMb = (maxSizeBytes / (1024 * 1024)).toStringAsFixed(1);
        final actualMb = (fileSize / (1024 * 1024)).toStringAsFixed(1);
        if (!completer.isCompleted) {
          completer.complete(OrbitFilePickResult.error(
            'File size ($actualMb MB) exceeds the maximum allowed limit of $maxMb MB.',
          ));
        }
        input.remove();
        return;
      }

      final reader = html.FileReader();
      reader.onLoadEnd.listen((_) {
        Uint8List? bytes;
        String? dataUrl;

        if (reader.result is Uint8List) {
          bytes = reader.result as Uint8List;
        } else if (reader.result is ByteBuffer) {
          bytes = Uint8List.view(reader.result as ByteBuffer);
        } else if (reader.result is List<int>) {
          bytes = Uint8List.fromList(reader.result as List<int>);
        }

        // Generate object url or data url for preview
        try {
          dataUrl = html.Url.createObjectUrlFromBlob(file);
        } catch (_) {}

        final platformFile = OrbitPlatformFile(
          name: fileName,
          size: fileSize,
          bytes: bytes,
          dataUrl: dataUrl,
          extension: ext,
          mimeType: file.type,
        );

        if (!completer.isCompleted) {
          completer.complete(OrbitFilePickResult.success(platformFile));
        }
        input.remove();
      });

      reader.onError.listen((err) {
        if (!completer.isCompleted) {
          completer.complete(OrbitFilePickResult.error('Failed to read file: $err'));
        }
        input.remove();
      });

      reader.readAsArrayBuffer(file);
    });

    // Listen to onCancel if available in browser
    try {
      input.addEventListener('cancel', (event) {
        if (!completer.isCompleted) {
          completer.complete(const OrbitFilePickResult.cancelled());
        }
        input.remove();
      });
    } catch (_) {}

    input.click();
    return completer.future;
  }

  static void viewOrDownloadFile(OrbitPlatformFile file, {BuildContext? context}) {
    downloadFile(file, context: context);
  }

  static void downloadFile(OrbitPlatformFile file, {BuildContext? context}) {
    viewOrDownloadCallCount++;
    lastViewedOrDownloadedFile = file;
    lastAttemptedAction = 'downloadFile';

    if (file.bytes == null || file.bytes!.isEmpty) {
      lastErrorMessage = 'The submitted proposal file content is unavailable.';
      if (context != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('The submitted proposal file content is unavailable.'),
            backgroundColor: Color(0xFFDC2626),
          ),
        );
      }
      return;
    }

    try {
      final mimeType = file.mimeType ?? (file.isPdf ? 'application/pdf' : 'application/octet-stream');
      final blob = html.Blob([file.bytes], mimeType);
      final url = html.Url.createObjectUrlFromBlob(blob);

      // Create a genuine browser download anchor with original filename
      final anchor = html.AnchorElement(href: url)
        ..download = file.name
        ..rel = 'noopener noreferrer';
      html.document.body?.append(anchor);
      anchor.click();
      anchor.remove();
      wasDownloadAnchorTriggered = true;

      // Revoke the object URL after 60s
      Timer(const Duration(seconds: 60), () {
        try {
          html.Url.revokeObjectUrl(url);
        } catch (_) {}
      });
    } catch (e) {
      lastErrorMessage = 'The proposal download could not be started. Please try again or allow downloads for this site.';
      if (context != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('The proposal download could not be started. Please try again or allow downloads for this site.'),
            backgroundColor: Color(0xFFDC2626),
          ),
        );
      }
    }
  }

  static void openInNewWindow(OrbitPlatformFile file, {BuildContext? context}) {
    viewOrDownloadCallCount++;
    lastViewedOrDownloadedFile = file;
    lastAttemptedAction = 'openInNewWindow';

    if (file.bytes == null || file.bytes!.isEmpty) {
      lastErrorMessage = 'The submitted proposal file content is unavailable.';
      if (context != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('The submitted proposal file content is unavailable.'),
            backgroundColor: Color(0xFFDC2626),
          ),
        );
      }
      return;
    }

    try {
      final mimeType = file.mimeType ?? (file.isPdf ? 'application/pdf' : 'application/octet-stream');
      final blob = html.Blob([file.bytes], mimeType);
      final url = html.Url.createObjectUrlFromBlob(blob);

      final dynamic newTab = html.window.open(url, '_blank');
      if (newTab != null) {
        wasNewTabRequested = true;
      }

      Timer(const Duration(seconds: 60), () {
        try {
          html.Url.revokeObjectUrl(url);
        } catch (_) {}
      });
    } catch (e) {
      lastErrorMessage = 'The proposal preview could not be opened in a new window.';
      if (context != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('The proposal preview could not be opened in a new window.'),
            backgroundColor: Color(0xFFDC2626),
          ),
        );
      }
    }
  }
}
