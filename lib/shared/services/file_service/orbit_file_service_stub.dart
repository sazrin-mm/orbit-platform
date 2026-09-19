import 'dart:async';
import 'orbit_platform_file.dart';

/// Stub / In-Memory implementation of file picking for tests and non-web platforms.
class OrbitFilePlatformServiceImpl {
  static OrbitPlatformFile? _mockFile;
  static String? _mockError;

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

  static void viewOrDownloadFile(OrbitPlatformFile file) {
    // No-op on stub
  }
}
