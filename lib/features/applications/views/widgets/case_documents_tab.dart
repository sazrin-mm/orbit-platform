import 'package:flutter/material.dart';
import '../../../../canonical/services/proposal_payload_repository.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/file_service/orbit_file_preview_modal.dart';
import '../../../../shared/services/file_service/orbit_file_service.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../supervision/views/widgets/pgr12_1_proposal_viewer_modal.dart';
import '../../../supervision/views/widgets/pgr12_1_supervisor_report_modal.dart';
import '../../models/application_models.dart';
import '../../view_models/applications_view_model.dart';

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
                      Flexible(
                        child: Text(
                          doc.name,
                          style: OrbitTypography.tableCell(isBold: true).copyWith(
                            color: doc.status == DocumentStatus.superseded
                                ? OrbitColors.textMuted
                                : OrbitColors.textPrimary,
                            decoration: doc.status == DocumentStatus.superseded
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                          ),
                          overflow: TextOverflow.ellipsis,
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
          ElevatedButton.icon(
            key: ValueKey('case_doc_view_button_${doc.id}'),
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbitColors.blueHorizon,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              minimumSize: const Size(0, 32),
            ),
            icon: const Icon(Icons.visibility_outlined, size: 14),
            label: const Text('View Document', style: TextStyle(fontSize: 11.5)),
            onPressed: () async {
              final isSupReport = doc.id.contains('DOC-SUP-PGR12') ||
                  doc.name.toLowerCase().contains('supervisor_endorsement') ||
                  doc.name.toLowerCase().contains('pgr12-1_supervisor');
              if (isSupReport && application.applicationType == ApplicationType.pgr12_1ProposalDefence) {
                final vm = ApplicationsViewModel.currentInstance;
                if (vm != null) {
                  final rep = vm.getOrCreatePgr12_1Report(application);
                  Pgr12_1SupervisorReportModal.show(
                    context,
                    report: rep,
                    isReadOnly: true,
                  );
                  return;
                }
              }

              if (application.applicationType == ApplicationType.pgr12_1ProposalDefence &&
                  doc.name.toLowerCase().contains('proposal')) {
                var resolution = ProposalPayloadRepository.resolveProposalDocument(
                  applicationId: application.id,
                  candidateId: application.candidateId,
                  documentVersion: doc.version,
                  fallbackFilename: doc.name,
                );
                if ((resolution.file.bytes == null || resolution.file.bytes!.isEmpty) &&
                    (application.candidateId == 'CGS-2026-PROP' || application.id == 'APP-2026-SAZRIN-PGR12-1')) {
                  final loaded = await ProposalPayloadRepository.loadAuthoritativeProposalFromAsset(
                    applicationId: application.id,
                    candidateId: application.candidateId,
                    documentVersion: doc.version,
                  );
                  if (loaded != null) {
                    resolution = ProposalPayloadRepository.resolveProposalDocument(
                      applicationId: application.id,
                      candidateId: application.candidateId,
                      documentVersion: doc.version,
                      fallbackFilename: doc.name,
                    );
                  }
                }
                if (context.mounted) {
                  Pgr12_1ProposalViewerModal.show(
                    context,
                    candidateName: application.candidateName,
                    candidateId: application.candidateId,
                    applicationId: application.id,
                    programme: application.programme,
                    faculty: application.faculty,
                    researchTitle: application.titleControl.activeTitle,
                    documentName: doc.name,
                    documentSize: doc.sizeBytesString,
                    proposalFile: resolution.file,
                    applicationStage: application.stage,
                  );
                }
                return;
              }

              var resolution = ProposalPayloadRepository.resolveProposalDocument(
                applicationId: application.id,
                candidateId: application.candidateId,
                documentVersion: doc.version,
                fallbackFilename: doc.name,
              );
              if (context.mounted) {
                OrbitFilePreviewModal.show(
                  context,
                  file: resolution.file.copyWith(name: doc.name),
                  customPreviewText: 'Dossier Document: ${doc.name}\nCandidate: ${application.candidateName} (${application.candidateId})\nProgramme: ${application.programme}\nUploaded by: ${doc.uploadedBy} (${doc.uploadedDate})\nNotes: ${doc.notes ?? "Official Governance Record"}',
                );
              }
            },
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            key: const ValueKey('case_doc_download_button'),
            style: OutlinedButton.styleFrom(
              foregroundColor: OrbitColors.blueHorizon,
              side: const BorderSide(color: OrbitColors.blueHorizon),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              minimumSize: const Size(0, 32),
            ),
            icon: const Icon(Icons.download_rounded, size: 14),
            label: const Text('Download', style: TextStyle(fontSize: 11.5)),
            onPressed: () async {
              var resolution = ProposalPayloadRepository.resolveProposalDocument(
                applicationId: application.id,
                candidateId: application.candidateId,
                documentVersion: doc.version,
                fallbackFilename: doc.name,
              );
              if ((resolution.file.bytes == null || resolution.file.bytes!.isEmpty) &&
                  (application.candidateId == 'CGS-2026-PROP' || application.id == 'APP-2026-SAZRIN-PGR12-1')) {
                await ProposalPayloadRepository.loadAuthoritativeProposalFromAsset(
                  applicationId: application.id,
                  candidateId: application.candidateId,
                  documentVersion: doc.version,
                );
                resolution = ProposalPayloadRepository.resolveProposalDocument(
                  applicationId: application.id,
                  candidateId: application.candidateId,
                  documentVersion: doc.version,
                  fallbackFilename: doc.name,
                );
              }

              if (resolution.status == ProposalIdentityStatus.valid &&
                  resolution.file.bytes != null &&
                  resolution.file.bytes!.isNotEmpty) {
                final fileToDownload = resolution.file.name == doc.name
                    ? resolution.file
                    : resolution.file.copyWith(name: doc.name);
                if (context.mounted) {
                  OrbitFileService.downloadFile(fileToDownload, context: context);
                  if (OrbitFileService.wasDownloadAnchorTriggered) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Download initiated: ${fileToDownload.name} (${fileToDownload.size} bytes). File saving to browser Downloads folder.',
                        ),
                        backgroundColor: const Color(0xFF107C41),
                        duration: const Duration(seconds: 4),
                      ),
                    );
                  } else if (OrbitFileService.lastErrorMessage != null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(OrbitFileService.lastErrorMessage!),
                        backgroundColor: const Color(0xFFDC2626),
                      ),
                    );
                  }
                }
              } else {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('The submitted proposal file content is unavailable.'),
                      backgroundColor: Color(0xFFDC2626),
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }
}
