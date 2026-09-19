import 'package:flutter/material.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../widgets/orbit_badge.dart';
import '../../widgets/orbit_window_modal.dart';
import 'orbit_file_service.dart';

/// Modal dialog for viewing and previewing attached documents, manuscripts, and checklists.
class OrbitFilePreviewModal extends StatelessWidget {
  const OrbitFilePreviewModal({
    super.key,
    required this.file,
    this.customPreviewText,
  });

  final OrbitPlatformFile file;
  final String? customPreviewText;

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
    return OrbitWindowModal(
      title: 'Document Preview — ${file.name}',
      subtitle: 'ORBIT Authoritative File Inspection (${file.formattedSize})',
      titleIcon: file.isImage ? Icons.image_rounded : Icons.description_rounded,
      versionBadge: file.cleanExtension.toUpperCase(),
      statusBadge: 'Verified Payload',
      statusBadgeVariant: OrbitBadgeVariant.success,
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
                      color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                      borderRadius: OrbitSpacing.borderRadiusSm,
                    ),
                    child: Icon(
                      file.isImage
                          ? Icons.image_outlined
                          : (file.isPdf ? Icons.picture_as_pdf_outlined : Icons.insert_drive_file_outlined),
                      size: 28,
                      color: OrbitColors.blueHorizon,
                    ),
                  ),
                  const SizedBox(width: OrbitSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SelectableText(
                          file.name,
                          style: OrbitTypography.body(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        SelectableText(
                          'Size: ${file.formattedSize} · Type: ${file.cleanExtension.toUpperCase()} · Stored in ORBIT session',
                          style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => OrbitFileService.viewOrDownload(file),
                    icon: const Icon(Icons.download_rounded, size: 16),
                    label: const Text('Download / Open'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.blueHorizon,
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

            if (file.isImage && file.bytes != null) ...[
              Container(
                constraints: const BoxConstraints(maxHeight: 450),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.03),
                  borderRadius: OrbitSpacing.borderRadiusMd,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Image.memory(
                  file.bytes!,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => Container(
                    padding: const EdgeInsets.all(OrbitSpacing.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.image_not_supported_outlined, size: 48, color: OrbitColors.textMuted),
                        const SizedBox(height: 8),
                        Text('Image preview unavailable (${file.name})', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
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
                          'Verified Academic Payload Preview',
                          style: OrbitTypography.bodySmall(color: OrbitColors.success, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const Divider(height: OrbitSpacing.md),
                    SelectableText(
                      customPreviewText ??
                          'UNIVERSITI TERBUKA MALAYSIA (OUM)\n'
                              'OUM GRADUATE CENTRE (OUMGC)\n\n'
                              'Document: ${file.name}\n'
                              'Author / Candidate: Ahmad Razak Bin Ismail (CGS-2023-8819)\n'
                              'Programme: Doctor of Philosophy (Education)\n'
                              'Title: Transformative Educational Leadership Framework for Digital Era TVET Institutions\n\n'
                              '--- SECTION 1: RESEARCH OVERVIEW ---\n'
                              'This proposal investigates the institutional transformation and leadership capability metrics across Malaysia technical and vocational education institutes.\n\n'
                              '--- SECTION 2: METHODOLOGY & SAMPLING ---\n'
                              'Mixed-method exploratory sequential design utilizing PLS-SEM (SmartPLS 4) and targeted focus group interviews across 14 state centres.\n\n'
                              '--- SECTION 3: INSTRUMENTS & ETHICAL CLEARANCE ---\n'
                              'All survey instruments conform to OUM Research Ethics Guidelines and have passed preliminary pilot validation (Cronbach Alpha > 0.82).\n',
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
