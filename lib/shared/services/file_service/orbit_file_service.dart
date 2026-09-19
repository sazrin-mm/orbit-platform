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
  static void viewOrDownload(OrbitPlatformFile file) {
    OrbitFilePlatformServiceImpl.viewOrDownloadFile(file);
  }
}
