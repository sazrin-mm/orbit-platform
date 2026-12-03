import 'package:flutter/widgets.dart';
import 'orbit_platform_file.dart';
import 'orbit_file_service_stub.dart'
    if (dart.library.html) 'orbit_file_service_web.dart';

export 'orbit_platform_file.dart';

/// Central universal file service for ORBIT V1.
/// Provides genuine browser file picker invocations, validation, and file viewing.
class OrbitFileService {
  OrbitFileService._();

  /// Mock helper for automated widget test validation
  static void setMockResult({OrbitPlatformFile? file, String? error}) {
    OrbitFilePlatformServiceImpl.setMockResult(file: file, error: error);
  }

  static void clearMock() {
    OrbitFilePlatformServiceImpl.clearMock();
  }

  /// Picks an image file (JPG, JPEG, PNG) up to [maxSizeBytes] (default: 5 MB).
  static Future<OrbitFilePickResult> pickImage({
    int maxSizeBytes = 5 * 1024 * 1024,
  }) async {
    return OrbitFilePlatformServiceImpl.pickFile(
      allowedExtensions: const ['jpg', 'jpeg', 'png'],
      acceptTypes: 'image/jpeg,image/png,image/jpg',
      maxSizeBytes: maxSizeBytes,
    );
  }

  /// Picks a document file (PDF, DOC, DOCX, ZIP, XLSX, CSV, PNG, JPG) up to [maxSizeBytes] (default: 25 MB).
  static Future<OrbitFilePickResult> pickDocument({
    List<String> allowedExtensions = const [
      'pdf',
      'doc',
      'docx',
      'zip',
      'xlsx',
      'xls',
      'csv',
      'png',
      'jpg',
      'jpeg',
    ],
    int maxSizeBytes = 25 * 1024 * 1024,
  }) async {
    return OrbitFilePlatformServiceImpl.pickFile(
      allowedExtensions: allowedExtensions,
      maxSizeBytes: maxSizeBytes,
    );
  }

  /// Opens or downloads the selected file in browser.
  static void viewOrDownload(OrbitPlatformFile file, {BuildContext? context}) {
    OrbitFilePlatformServiceImpl.viewOrDownloadFile(file, context: context);
  }

  /// Triggers a browser download anchor for the selected file.
  static void downloadFile(OrbitPlatformFile file, {BuildContext? context}) {
    OrbitFilePlatformServiceImpl.downloadFile(file, context: context);
  }

  /// Opens the selected file in a new browser tab/window using Blob Object URL.
  static void openInNewWindow(OrbitPlatformFile file, {BuildContext? context}) {
    OrbitFilePlatformServiceImpl.openInNewWindow(file, context: context);
  }

  // Tracking properties for verification and automated tests
  static OrbitPlatformFile? get lastViewedOrDownloadedFile =>
      OrbitFilePlatformServiceImpl.lastViewedOrDownloadedFile;

  static OrbitPlatformFile? get lastHandledFile =>
      OrbitFilePlatformServiceImpl.lastViewedOrDownloadedFile;
  static set lastHandledFile(OrbitPlatformFile? file) =>
      OrbitFilePlatformServiceImpl.lastViewedOrDownloadedFile = file;

  static String? get lastAttemptedAction =>
      OrbitFilePlatformServiceImpl.lastAttemptedAction;
  static set lastAttemptedAction(String? action) =>
      OrbitFilePlatformServiceImpl.lastAttemptedAction = action;

  static int get viewOrDownloadCallCount =>
      OrbitFilePlatformServiceImpl.viewOrDownloadCallCount;

  static bool get wasDownloadAnchorTriggered =>
      OrbitFilePlatformServiceImpl.wasDownloadAnchorTriggered;

  static bool get wasNewTabRequested =>
      OrbitFilePlatformServiceImpl.wasNewTabRequested;

  static String? get lastErrorMessage =>
      OrbitFilePlatformServiceImpl.lastErrorMessage;

  static void resetTracking() {
    OrbitFilePlatformServiceImpl.resetTracking();
  }
}
