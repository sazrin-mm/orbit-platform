/// Utility for formatting institutional intake identifiers into OUM 3-digit semester IDs.
///
/// Committee-facing screens must display OUM semester IDs, not raw six-digit values:
/// - 202301 -> 231, 202305 -> 232, 202309 -> 233
/// - 202401 -> 241, 202405 -> 242, 202409 -> 243
/// - 202501 -> 251, 202505 -> 252, 202509 -> 253
/// - 202601 -> 261, 202605 -> 262, 202609 -> 263
class OumIntakeFormatter {
  const OumIntakeFormatter._();

  /// Converts 6-digit semester ID (e.g. 202409, 202605) to OUM 3-digit semester code (e.g. 243, 262).
  ///
  /// If the input is already a 3-digit code or does not match the 6-digit pattern,
  /// the trimmed original value is returned without corrupting the stored value.
  static String format(String? rawIntake) {
    if (rawIntake == null || rawIntake.isEmpty) return '-';
    final trimmed = rawIntake.trim();

    // Standard 6-digit YYYYMM format
    if (trimmed.length == 6 && RegExp(r'^\d{6}$').hasMatch(trimmed)) {
      final yearSuffix = trimmed.substring(2, 4);
      final monthPart = trimmed.substring(4, 6);
      String semPart;
      switch (monthPart) {
        case '01':
          semPart = '1';
          break;
        case '05':
          semPart = '2';
          break;
        case '09':
          semPart = '3';
          break;
        default:
          semPart = monthPart;
      }
      return '$yearSuffix$semPart';
    }

    return trimmed;
  }
}
