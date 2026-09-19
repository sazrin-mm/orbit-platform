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
  });

  final String name;
  final int size; // Size in bytes
  final Uint8List? bytes;
  final String? dataUrl;
  final String? extension;
  final String? mimeType;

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
    String? dataUrl,
    String? extension,
    String? mimeType,
  }) {
    return OrbitPlatformFile(
      name: name ?? this.name,
      size: size ?? this.size,
      bytes: bytes ?? this.bytes,
      dataUrl: dataUrl ?? this.dataUrl,
      extension: extension ?? this.extension,
      mimeType: mimeType ?? this.mimeType,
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
