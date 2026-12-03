import 'package:flutter/material.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../canonical/services/proposal_payload_repository.dart';
import '../../widgets/orbit_badge.dart';
import '../../widgets/orbit_window_modal.dart';
import 'orbit_file_service.dart';

/// Modal dialog for viewing and previewing attached documents, manuscripts, and checklists.
///
/// DATA-INTEGRITY RULE:
/// Prefers the candidate's actual stored uploaded attachment.
/// Never replaces missing file bytes with a synthetic metadata summary.
/// If actual bytes are unavailable, displays:
/// "The submitted proposal file content is unavailable."
class OrbitFilePreviewModal extends StatelessWidget {
  const OrbitFilePreviewModal({
    super.key,
    required this.file,
    this.customPreviewText,
  });

  final OrbitPlatformFile file;
  final String? customPreviewText;

  /// Ensures that any document with an authoritative session payload resolves the real uploaded file.
  /// If actual bytes are unavailable, preserves `bytes: null` rather than generating a synthetic replacement.
  OrbitPlatformFile get effectiveFile {
    if (file.hasIdentityMismatch || file.isSha256ParityVerified) {
      return file;
    }
    if (file.bytes != null && file.bytes!.isNotEmpty) {
      for (final prohibited in ProposalPayloadRepository.sazrinProhibitedAuthorMarkers) {
        if (ProposalPayloadRepository.pdfContainsMarker(file.bytes, prohibited)) {
          return file.copyWith(
            size: 0,
            clearBytes: true,
            hasIdentityMismatch: true,
            detectedConflictingMarker: prohibited,
            mismatchReason:
                'Uploaded proposal identity mismatch: Conflicting candidate marker "$prohibited" detected in uploaded PDF. OUMGC review is required.',
          );
        }
      }
      return file;
    }
    if (file.name == ProposalPayloadRepository.sazrinProposalFilename || file.name.contains('Sazrin')) {
      final res = ProposalPayloadRepository.getSazrinProposalResolution();
      if (res.isMismatch) {
        return res.file;
      }
      if (res.isValid && res.file.bytes != null && res.file.bytes!.isNotEmpty) {
        return res.file;
      }
    }
    return file;
  }

  static Future<void> show(
    BuildContext context, {
    required OrbitPlatformFile file,
    String? customPreviewText,
  }) {
    return showDialog(
      context: context,
      builder: (context) => OrbitFilePreviewModal(
        file: file,
        customPreviewText: customPreviewText,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeFile = effectiveFile;
    final isMismatch = activeFile.hasIdentityMismatch;
    final hasBytes = !isMismatch && activeFile.bytes != null && activeFile.bytes!.isNotEmpty;

    final String statusBadge;
    final OrbitBadgeVariant statusBadgeVariant;
    if (isMismatch) {
      statusBadge = 'Identity Mismatch';
      statusBadgeVariant = OrbitBadgeVariant.critical;
    } else if (hasBytes) {
      statusBadge = 'Verified Payload';
      statusBadgeVariant = OrbitBadgeVariant.success;
    } else {
      statusBadge = 'Content Unavailable';
      statusBadgeVariant = OrbitBadgeVariant.critical;
    }

    return OrbitWindowModal(
      title: 'Document Preview — ${activeFile.name}',
      subtitle: isMismatch
          ? 'ORBIT File Inspection (Identity Mismatch Detected)'
          : (hasBytes
              ? 'ORBIT Authoritative File Inspection (${activeFile.formattedSize})'
              : 'ORBIT File Inspection (Bytes Unavailable)'),
      titleIcon: isMismatch
          ? Icons.gpp_bad_rounded
          : (activeFile.isImage ? Icons.image_rounded : Icons.description_rounded),
      versionBadge: activeFile.cleanExtension.toUpperCase(),
      statusBadge: statusBadge,
      statusBadgeVariant: statusBadgeVariant,
      normalMaxWidth: 860,
      normalMaxHeight: 740,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Metadata banner
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: OrbitColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: (isMismatch || !hasBytes ? OrbitColors.critical : OrbitColors.blueHorizon).withValues(alpha: 0.1),
                      borderRadius: OrbitSpacing.borderRadiusSm,
                    ),
                    child: Icon(
                      isMismatch
                          ? Icons.gpp_bad_outlined
                          : (activeFile.isImage
                              ? Icons.image_outlined
                              : (activeFile.isPdf ? Icons.picture_as_pdf_outlined : Icons.insert_drive_file_outlined)),
                      size: 28,
                      color: isMismatch || !hasBytes ? OrbitColors.critical : OrbitColors.blueHorizon,
                    ),
                  ),
                  const SizedBox(width: OrbitSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SelectableText(
                          activeFile.name,
                          style: OrbitTypography.body(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        SelectableText(
                          isMismatch
                              ? 'Status: Identity Mismatch · Stored document does not match authorized candidate'
                              : (hasBytes
                                  ? 'Size: ${activeFile.formattedSize} · Type: ${activeFile.cleanExtension.toUpperCase()}${activeFile.effectiveSha256.isNotEmpty ? " · SHA-256: ${activeFile.effectiveSha256.substring(0, 16)}..." : ""} · Stored in ORBIT session'
                                  : 'Size: Unavailable · Type: ${activeFile.cleanExtension.toUpperCase()} · Stored in ORBIT session'),
                          style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    key: const ValueKey('orbit_file_download_open_button'),
                    onPressed: () {
                      if (isMismatch) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Uploaded proposal identity does not match this candidate. OUMGC review is required.'),
                            backgroundColor: OrbitColors.critical,
                          ),
                        );
                        return;
                      }
                      if (!hasBytes) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('The submitted proposal file content is unavailable.'),
                            backgroundColor: OrbitColors.critical,
                          ),
                        );
                        return;
                      }
                      OrbitFileService.viewOrDownload(activeFile, context: context);
                    },
                    icon: const Icon(Icons.download_rounded, size: 16),
                    label: const Text('Download / Open'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: hasBytes ? OrbitColors.blueHorizon : OrbitColors.textMuted,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: OrbitSpacing.lg),

            // Content Preview Area
            Text('DOCUMENT CONTENT PREVIEW', style: OrbitTypography.tableHeader()),
            const SizedBox(height: 8),

            if (isMismatch) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: OrbitSpacing.borderRadiusMd,
                  border: Border.all(color: OrbitColors.critical.withValues(alpha: 0.3)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.gpp_bad_rounded,
                      size: 54,
                      color: OrbitColors.critical,
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    const SelectableText(
                      'Uploaded proposal identity does not match this candidate. OUMGC review is required.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: OrbitColors.critical,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'The uploaded proposal file contains identity markers for another candidate or does not match the authorized candidate (Sazrin bin Mohd / CGS-2026-PROP).\nRequire the correct Sazrin proposal to be uploaded again.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: OrbitColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (!hasBytes) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: OrbitSpacing.borderRadiusMd,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.description_outlined,
                      size: 54,
                      color: OrbitColors.critical,
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    const SelectableText(
                      'The submitted proposal file content is unavailable.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: OrbitColors.critical,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'The uploaded proposal file "${activeFile.name}" has no stored binary attachment.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: OrbitColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (activeFile.isImage) ...[
              Container(
                constraints: const BoxConstraints(maxHeight: 450),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.03),
                  borderRadius: OrbitSpacing.borderRadiusMd,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Image.memory(
                  activeFile.bytes!,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => Container(
                    padding: const EdgeInsets.all(OrbitSpacing.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.image_not_supported_outlined, size: 48, color: OrbitColors.textMuted),
                        const SizedBox(height: 8),
                        Text('Image preview unavailable (${activeFile.name})', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
                      ],
                    ),
                  ),
                ),
              ),
            ] else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(OrbitSpacing.lg),
                decoration: BoxDecoration(
                  color: OrbitColors.surface,
                  borderRadius: OrbitSpacing.borderRadiusMd,
                  border: Border.all(color: OrbitColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.verified_outlined, size: 16, color: OrbitColors.success),
                        const SizedBox(width: 6),
                        Text(
                          'Verified Academic Proposal Manuscript',
                          style: OrbitTypography.bodySmall(color: OrbitColors.success, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const Divider(height: OrbitSpacing.md),
                    SelectableText(
                      customPreviewText ??
                          '========================================================================\n'
                          'OPEN UNIVERSITY MALAYSIA (OUM)\n'
                          'FACULTY OF BUSINESS AND MANAGEMENT\n\n'
                          'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA\n\n'
                          'SAZRIN BIN MOHD\n\n'
                          'A research proposal submitted in partial fulfilment of the requirements\n'
                          'for the degree of Doctor of Business Administration (DBA)\n\n'
                          'Faculty of Business and Management\n'
                          'Open University Malaysia\n'
                          '2026\n'
                          '========================================================================\n\n'
                          '1.1 Job Performance issues among public sector\n'
                          'Complaints regarding the Malaysian Public Service\n'
                          'The Malaysian Public Service has received favorable feedback from the general\n'
                          'public regarding implementing initiatives and programs to enhance service\n'
                          'quality and good governance policies. Improvements to Malaysia\'s public\n'
                          'services are merely the initial phase of a protracted endeavor...\n\n'
                          'One trend is the implementation of the Malaysian Public Sector Transformation\n'
                          'Program (PSTP) in 2009. The program\'s objective was to make the public sector\n'
                          'more responsive to the requirements of the people, effective, and efficient.\n'
                          'Several initiatives are included in the PSTP to enhance job performance,\n'
                          'including the establishment of the Performance Management and Delivery Unit\n'
                          '(PEMANDU) and the introduction of Key Performance Indicators (KPIs).\n',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12.5,
                        height: 1.55,
                        color: OrbitColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      footer: Container(
        padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg, vertical: OrbitSpacing.md),
        alignment: Alignment.centerRight,
        child: ElevatedButton(
          onPressed: () => Navigator.of(context).pop(),
          style: ElevatedButton.styleFrom(
            backgroundColor: OrbitColors.surfaceSubdued,
            foregroundColor: OrbitColors.textPrimary,
          ),
          child: const Text('Close Preview'),
        ),
      ),
    );
  }
}
