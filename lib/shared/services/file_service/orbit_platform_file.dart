import 'dart:typed_data';

/// Represents a validated file payload picked via genuine browser file picker
/// or prototype file selection.
class OrbitPlatformFile {
  const OrbitPlatformFile({
    required this.name,
    required this.size,
    this.bytes,
    this.dataUrl,
    this.extension,
    this.mimeType,
    this.sha256Hash,
    this.hasIdentityMismatch = false,
    this.mismatchReason,
    this.detectedConflictingMarker,
    this.isIdentityNotMachineVerified = false,
    this.identityVerificationNotice,
    this.candidateUploadSha256,
    this.isSha256ParityVerified = false,
  });

  final String name;
  final int size; // Size in bytes
  final Uint8List? bytes;
  final String? dataUrl;
  final String? extension;
  final String? mimeType;
  final String? sha256Hash;
  final bool hasIdentityMismatch;
  final String? mismatchReason;
  final String? detectedConflictingMarker;
  final bool isIdentityNotMachineVerified;
  final String? identityVerificationNotice;
  final String? candidateUploadSha256;
  final bool isSha256ParityVerified;

  /// Returns the SHA-256 hash if present, or computes it from bytes if available.
  String get effectiveSha256 {
    if (sha256Hash != null && sha256Hash!.isNotEmpty) {
      return sha256Hash!;
    }
    return '';
  }

  /// Returns clean uppercase or lowercase extension without leading dot.
  String get cleanExtension {
    if (extension != null && extension!.isNotEmpty) {
      return extension!.replaceAll('.', '').toLowerCase();
    }
    final dotIndex = name.lastIndexOf('.');
    if (dotIndex != -1 && dotIndex < name.length - 1) {
      return name.substring(dotIndex + 1).toLowerCase();
    }
    return '';
  }

  /// Formatted human-readable file size (e.g., '350 KB', '2.4 MB').
  String get formattedSize {
    if (size <= 0) return '0 B';
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) {
      return '${(size / 1024).toStringAsFixed(1)} KB';
    }
    return '${(size / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  bool get isImage => ['jpg', 'jpeg', 'png', 'webp', 'gif'].contains(cleanExtension);
  bool get isPdf => cleanExtension == 'pdf';
  bool get isDocument => ['pdf', 'doc', 'docx', 'odt', 'rtf', 'txt'].contains(cleanExtension);
  bool get isArchiveOrSpreadsheet => ['zip', 'rar', 'xlsx', 'xls', 'csv'].contains(cleanExtension);

  OrbitPlatformFile copyWith({
    String? name,
    int? size,
    Uint8List? bytes,
    bool clearBytes = false,
    String? dataUrl,
    String? extension,
    String? mimeType,
    String? sha256Hash,
    bool? hasIdentityMismatch,
    String? mismatchReason,
    String? detectedConflictingMarker,
    bool? isIdentityNotMachineVerified,
    String? identityVerificationNotice,
    String? candidateUploadSha256,
    bool? isSha256ParityVerified,
  }) {
    return OrbitPlatformFile(
      name: name ?? this.name,
      size: size ?? this.size,
      bytes: clearBytes ? null : (bytes ?? this.bytes),
      dataUrl: dataUrl ?? this.dataUrl,
      extension: extension ?? this.extension,
      mimeType: mimeType ?? this.mimeType,
      sha256Hash: sha256Hash ?? this.sha256Hash,
      hasIdentityMismatch: hasIdentityMismatch ?? this.hasIdentityMismatch,
      mismatchReason: mismatchReason ?? this.mismatchReason,
      detectedConflictingMarker: detectedConflictingMarker ?? this.detectedConflictingMarker,
      isIdentityNotMachineVerified: isIdentityNotMachineVerified ?? this.isIdentityNotMachineVerified,
      identityVerificationNotice: identityVerificationNotice ?? this.identityVerificationNotice,
      candidateUploadSha256: candidateUploadSha256 ?? this.candidateUploadSha256,
      isSha256ParityVerified: isSha256ParityVerified ?? this.isSha256ParityVerified,
    );
  }
}

/// Result of a file picking operation.
class OrbitFilePickResult {
  const OrbitFilePickResult.success(this.file)
      : isSuccess = true,
        errorMessage = null;

  const OrbitFilePickResult.cancelled()
      : isSuccess = false,
        file = null,
        errorMessage = null;

  const OrbitFilePickResult.error(this.errorMessage)
      : isSuccess = false,
        file = null;

  final bool isSuccess;
  final OrbitPlatformFile? file;
  final String? errorMessage;

  bool get isCancelled => !isSuccess && errorMessage == null;
}
