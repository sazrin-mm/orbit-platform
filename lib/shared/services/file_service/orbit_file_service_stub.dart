import 'dart:async';
import 'package:flutter/material.dart';
import 'orbit_platform_file.dart';

/// Stub / In-Memory implementation of file picking for tests and non-web platforms.
class OrbitFilePlatformServiceImpl {
  static OrbitPlatformFile? _mockFile;
  static String? _mockError;

  // Tracking properties for verification and automated tests
  static OrbitPlatformFile? lastViewedOrDownloadedFile;
  static int viewOrDownloadCallCount = 0;
  static bool wasDownloadAnchorTriggered = false;
  static bool wasNewTabRequested = false;
  static String? lastErrorMessage;
  static bool simulateDownloadFailure = false;
  static String? lastAttemptedAction;

  static void resetTracking() {
    lastViewedOrDownloadedFile = null;
    viewOrDownloadCallCount = 0;
    wasDownloadAnchorTriggered = false;
    wasNewTabRequested = false;
    lastErrorMessage = null;
    simulateDownloadFailure = false;
    lastAttemptedAction = null;
  }

  static void setMockResult({OrbitPlatformFile? file, String? error}) {
    _mockFile = file;
    _mockError = error;
  }

  static void clearMock() {
    _mockFile = null;
    _mockError = null;
    simulateDownloadFailure = false;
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

    // Default stub simulated fallback file if no mock was set
    return OrbitFilePickResult.success(
      OrbitPlatformFile(
        name: allowedExtensions.contains('png') || allowedExtensions.contains('jpg')
            ? 'Ahmad_Razak_Formal_Portrait_Uploaded.jpg'
            : 'PGR12_1_Proposal_Manuscript_v3_Final.pdf',
        size: 1420500,
        extension: allowedExtensions.isNotEmpty ? allowedExtensions.first : 'pdf',
      ),
    );
  }

  static void viewOrDownloadFile(OrbitPlatformFile file, {BuildContext? context}) {
    downloadFile(file, context: context);
  }

  static void downloadFile(OrbitPlatformFile file, {BuildContext? context}) {
    viewOrDownloadCallCount++;
    lastViewedOrDownloadedFile = file;
    lastAttemptedAction = 'downloadFile';

    if (simulateDownloadFailure) {
      lastErrorMessage = 'The proposal download could not be started. Please try again or allow downloads for this site.';
      if (context != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('The proposal download could not be started. Please try again or allow downloads for this site.'),
            backgroundColor: Color(0xFFDC2626),
          ),
        );
      }
      return;
    }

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

    wasDownloadAnchorTriggered = true;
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

    wasNewTabRequested = true;
  }
}
