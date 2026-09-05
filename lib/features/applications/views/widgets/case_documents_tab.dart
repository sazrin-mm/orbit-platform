import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/application_models.dart';

/// Tab 4 of Application Case Workspace: Versioned Document Repository.
class CaseDocumentsTab extends StatelessWidget {
  const CaseDocumentsTab({
    super.key,
    required this.application,
  });

  final ApplicationCase application;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OrbitCard(
            title: 'Versioned Application Dossier & Academic Documents',
            subtitle: 'Secure document repository with immutable audit versions and verification flags',
            titleIcon: Icons.folder_open_outlined,
            headerAction: OrbitBadge(
              label: '${application.documents.length} Documents Attached',
              variant: OrbitBadgeVariant.primary,
            ),
            child: application.documents.isEmpty
                ? Container(
                    padding: const EdgeInsets.all(OrbitSpacing.xl),
                    alignment: Alignment.center,
                    child: Text(
                      'No attached documents found in dossier repository.',
                      style: OrbitTypography.body(color: OrbitColors.textMuted),
                    ),
                  )
                : Column(
                    children: [
                      ...application.documents.map((doc) => _buildDocumentRow(context, doc)),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentRow(BuildContext context, VersionedDocument doc) {
    return Container(
      margin: const EdgeInsets.only(bottom: OrbitSpacing.sm),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: doc.status == DocumentStatus.superseded
            ? OrbitColors.surfaceSubdued.withValues(alpha: 0.5)
            : Colors.white,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(
          color: doc.status == DocumentStatus.superseded
              ? OrbitColors.borderSubtle
              : OrbitColors.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: doc.fileType == 'PDF'
                  ? OrbitColors.crimson.withValues(alpha: 0.1)
                  : OrbitColors.blueHorizon.withValues(alpha: 0.1),
              borderRadius: OrbitSpacing.borderRadiusSm,
            ),
            child: Icon(
              doc.fileType == 'PDF' ? Icons.picture_as_pdf_outlined : Icons.description_outlined,
              size: 22,
              color: doc.fileType == 'PDF' ? OrbitColors.crimson : OrbitColors.blueHorizon,
            ),
          ),
          const SizedBox(width: OrbitSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      doc.name,
                      style: OrbitTypography.tableCell(isBold: true).copyWith(
                        color: doc.status == DocumentStatus.superseded
                            ? OrbitColors.textMuted
                            : OrbitColors.textPrimary,
                        decoration: doc.status == DocumentStatus.superseded
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                      ),
                    ),
                    const SizedBox(width: 8),
                    OrbitBadge(
                      label: doc.version,
                      variant: doc.status == DocumentStatus.superseded
                          ? OrbitBadgeVariant.neutral
                          : OrbitBadgeVariant.secondary,
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Uploaded by ${doc.uploadedBy} on ${doc.uploadedDate} · ${doc.sizeBytesString}',
                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                ),
                if (doc.notes != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Audit Note: ${doc.notes}',
                    style: OrbitTypography.bodySmall(color: OrbitColors.sunset),
                  ),
                ],
              ],
            ),
          ),
          OrbitBadge(
            label: doc.status.label,
            variant: doc.status.badgeVariant,
          ),
          const SizedBox(width: OrbitSpacing.md),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: OrbitColors.blueHorizon,
              side: const BorderSide(color: OrbitColors.blueHorizon),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              minimumSize: const Size(0, 32),
            ),
            icon: const Icon(Icons.download_rounded, size: 14),
            label: const Text('Preview / Download', style: TextStyle(fontSize: 11.5)),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Downloading ${doc.name} (${doc.version})'),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
