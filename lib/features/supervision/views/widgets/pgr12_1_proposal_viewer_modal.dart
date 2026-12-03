import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../canonical/services/proposal_payload_repository.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../../../shared/services/file_service/orbit_file_preview_modal.dart';
import '../../../../shared/services/file_service/orbit_file_service.dart';
import '../../../../shared/widgets/orbit_in_app_pdf_viewer.dart';
import '../../../applications/models/application_models.dart';

/// Modal for viewing the candidate's submitted Chapters 1–3 Proposal Manuscript.
// ignore: camel_case_types
class Pgr12_1ProposalViewerModal extends StatefulWidget {
  const Pgr12_1ProposalViewerModal({
    super.key,
    required this.candidateName,
    required this.candidateId,
    this.applicationId,
    required this.programme,
    required this.faculty,
    required this.researchTitle,
    this.documentName,
    this.documentSize,
    this.isDocumentAvailable = true,
    this.proposalFile,
    this.applicationStage,
    this.isDraft,
    this.isReturnedResubmission = false,
  });

  final String candidateName;
  final String candidateId;
  final String? applicationId;
  final String programme;
  final String faculty;
  final String researchTitle;
  final String? documentName;
  final String? documentSize;
  final bool isDocumentAvailable;
  final OrbitPlatformFile? proposalFile;
  final ApplicationStage? applicationStage;
  final bool? isDraft;
  final bool isReturnedResubmission;

  static Future<void> show(
    BuildContext context, {
    required String candidateName,
    required String candidateId,
    String? applicationId,
    required String programme,
    required String faculty,
    required String researchTitle,
    String? documentName,
    String? documentSize,
    bool isDocumentAvailable = true,
    OrbitPlatformFile? proposalFile,
    ApplicationStage? applicationStage,
    bool? isDraft,
    bool isReturnedResubmission = false,
  }) {
    final effectiveAvailable = isDocumentAvailable &&
        ((documentName != null && documentName.trim().isNotEmpty) || proposalFile != null);

    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Pgr12_1ProposalViewerModal(
        candidateName: candidateName,
        candidateId: candidateId,
        applicationId: applicationId,
        programme: programme,
        faculty: faculty,
        researchTitle: researchTitle,
        documentName: documentName,
        documentSize: documentSize,
        isDocumentAvailable: effectiveAvailable,
        proposalFile: proposalFile,
        applicationStage: applicationStage,
        isDraft: isDraft,
        isReturnedResubmission: isReturnedResubmission,
      ),
    );
  }

  @override
  State<Pgr12_1ProposalViewerModal> createState() => _Pgr12_1ProposalViewerModalState();
}

// ignore: camel_case_types
class _Pgr12_1ProposalViewerModalState extends State<Pgr12_1ProposalViewerModal> {
  OrbitPlatformFile? _hydratedProposalFile;

  String get candidateName => widget.candidateName;
  String get candidateId => widget.candidateId;
  String? get applicationId => widget.applicationId;
  String get programme => widget.programme;
  String get faculty => widget.faculty;
  String get researchTitle => widget.researchTitle;
  String? get documentName => widget.documentName;
  String? get documentSize => widget.documentSize;
  bool get isDocumentAvailable => widget.isDocumentAvailable;
  OrbitPlatformFile? get proposalFile => _hydratedProposalFile ?? widget.proposalFile;
  ApplicationStage? get applicationStage => widget.applicationStage;
  bool? get isDraft => widget.isDraft;
  bool get isReturnedResubmission => widget.isReturnedResubmission;

  @override
  void initState() {
    super.initState();
    final effectiveName = (documentName != null && documentName!.trim().isNotEmpty) ? documentName!.trim() : '';
    final initial = widget.proposalFile ??
        ProposalPayloadRepository.getProposalFileForCandidate(
          candidateId,
          applicationId: applicationId,
          documentName: effectiveName.isNotEmpty ? effectiveName : null,
        );
    _hydratedProposalFile = initial;
    if (initial.bytes == null || initial.bytes!.isEmpty) {
      ProposalPayloadRepository.ensureHydratedAsync(
        candidateId,
        applicationId: applicationId,
        documentName: effectiveName.isNotEmpty ? effectiveName : null,
      ).then((loaded) {
        if (mounted && loaded != null && loaded.bytes != null && loaded.bytes!.isNotEmpty) {
          setState(() {
            _hydratedProposalFile = loaded;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveName = (documentName != null && documentName!.trim().isNotEmpty) ? documentName!.trim() : '';
    final storedFile = (_hydratedProposalFile != null &&
            _hydratedProposalFile!.bytes != null &&
            _hydratedProposalFile!.bytes!.isNotEmpty)
        ? _hydratedProposalFile!
        : (proposalFile ??
            ProposalPayloadRepository.getProposalFileForCandidate(
              candidateId,
              applicationId: applicationId,
              documentName: effectiveName.isNotEmpty ? effectiveName : null,
            ));
    final isMismatch = storedFile.hasIdentityMismatch;
    final isNotMachineVerified = storedFile.isIdentityNotMachineVerified;
    final hasRealBytes = !isMismatch && storedFile.bytes != null && storedFile.bytes!.isNotEmpty;
    final effectiveHasDoc = isDocumentAvailable && hasRealBytes;
    final effectiveSize = documentSize ?? (hasRealBytes ? storedFile.formattedSize : 'Unavailable');

    final String statusBadge;
    final OrbitBadgeVariant statusBadgeVariant;
    if (isMismatch) {
      statusBadge = 'Identity Mismatch';
      statusBadgeVariant = OrbitBadgeVariant.critical;
    } else if (isNotMachineVerified) {
      statusBadge = 'Identity Not Machine-Verified';
      statusBadgeVariant = OrbitBadgeVariant.warning;
    } else if (effectiveHasDoc) {
      statusBadge = 'Proposal Attached';
      statusBadgeVariant = OrbitBadgeVariant.success;
    } else {
      statusBadge = 'Document Missing';
      statusBadgeVariant = OrbitBadgeVariant.critical;
    }

    final bool effectiveIsDraft = isDraft ?? (applicationStage == ApplicationStage.draft);
    final bool isReturned = isReturnedResubmission ||
        (applicationStage == ApplicationStage.returnedForAction ||
            applicationStage == ApplicationStage.returnedForAmendment);
    final bool isSupervisorOrOumgcVerified = applicationStage == ApplicationStage.facultyReview ||
        applicationStage == ApplicationStage.oumgcVerification ||
        applicationStage == ApplicationStage.readyForPgc ||
        applicationStage == ApplicationStage.approved;

    final String modalTitle;
    final String particularsHeader;
    final String versionBadgeLabel;
    final OrbitBadgeVariant versionBadgeVariant;

    if (effectiveIsDraft) {
      modalTitle = 'Draft Research Proposal (Chapters 1–3)';
      particularsHeader = 'PROPOSAL DRAFT PARTICULARS';
      versionBadgeLabel = 'Draft V1';
      versionBadgeVariant = OrbitBadgeVariant.neutral;
    } else if (isReturned) {
      modalTitle = 'Returned Research Proposal (Chapters 1–3)';
      particularsHeader = 'PROPOSAL RESUBMISSION PARTICULARS';
      versionBadgeLabel = 'Revision';
      versionBadgeVariant = OrbitBadgeVariant.warning;
    } else {
      modalTitle = 'Submitted Research Proposal (Chapters 1–3)';
      particularsHeader = 'PROPOSAL SUBMISSION PARTICULARS';
      versionBadgeLabel = 'Doctoral V1';
      versionBadgeVariant = OrbitBadgeVariant.primary;
    }

    return OrbitWindowModal(
      title: modalTitle,
      subtitle: '$candidateName ($candidateId) · $programme',
      titleIcon: isMismatch ? Icons.gpp_bad_rounded : Icons.menu_book_rounded,
      versionBadge: 'PGR12-1',
      statusBadge: statusBadge,
      statusBadgeVariant: statusBadgeVariant,
      normalMaxWidth: 960,
      normalMaxHeight: 840,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Authoritative Candidate Dossier Header (Preserving Required Fields)
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: OrbitColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.school_outlined, size: 20, color: OrbitColors.blueHorizon),
                      const SizedBox(width: 8),
                      Text(
                        particularsHeader,
                        style: OrbitTypography.tableHeader(),
                      ),
                      const Spacer(),
                      OrbitBadge(
                        label: versionBadgeLabel,
                        variant: versionBadgeVariant,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 24,
                    runSpacing: 8,
                    children: [
                      _buildMetaItem('Candidate Name', candidateName),
                      _buildMetaItem('Student ID', candidateId),
                      _buildMetaItem('Programme', programme),
                      _buildMetaItem('Faculty', faculty),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Divider(height: 1),
                  const SizedBox(height: 8),
                  Text('APPROVED RESEARCH TITLE', style: OrbitTypography.tableHeader()),
                  const SizedBox(height: 4),
                  SelectableText(
                    researchTitle,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F2A4A),
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: OrbitSpacing.lg),

            // 2. Document Content, Identity Mismatch, or Not Available State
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
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: OrbitColors.critical,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'The uploaded proposal file contains markers for another candidate or does not match the authorized candidate (Sazrin bin Mohd / CGS-2026-PROP).\nRequire the correct Sazrin proposal to be uploaded again.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: OrbitColors.textMuted,
                      ),
                    ),
                    if (storedFile.detectedConflictingMarker != null && storedFile.detectedConflictingMarker!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: OrbitColors.critical.withValues(alpha: 0.08),
                          borderRadius: OrbitSpacing.borderRadiusSm,
                          border: Border.all(color: OrbitColors.critical.withValues(alpha: 0.3)),
                        ),
                        child: SelectableText(
                          'Detected Conflicting Marker: "${storedFile.detectedConflictingMarker}" (Blocking supervisor endorsement)',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: OrbitColors.critical,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ] else if (!effectiveHasDoc) ...[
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
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: OrbitColors.critical,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      documentName != null && documentName!.trim().isNotEmpty
                          ? 'Submitted proposal content unavailable: The proposal file "$documentName" has no stored binary attachment. Please upload the genuine original proposal document (v1.0) with an explicit versioning plan to restore candidate submission evidence.'
                          : 'Submitted proposal content unavailable: The candidate has not yet uploaded or linked a Chapters 1–3 research proposal manuscript for this application.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: OrbitColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              if (isNotMachineVerified) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
                  padding: const EdgeInsets.all(OrbitSpacing.md),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: OrbitSpacing.borderRadiusMd,
                    border: Border.all(color: const Color(0xFFFCD34D)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline_rounded, color: Color(0xFFB45309), size: 20),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Identity Not Machine-Verified',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: Color(0xFF92400E),
                              ),
                            ),
                            SizedBox(height: 4),
                            SelectableText(
                              'Candidate identity is visible in the uploaded document but could not be machine-verified. The authenticated upload record is authoritative.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF78350F),
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              // Attached Document Info Bar
              Container(
                padding: const EdgeInsets.all(OrbitSpacing.md),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: OrbitSpacing.borderRadiusMd,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: OrbitColors.critical.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.picture_as_pdf_rounded,
                        color: OrbitColors.critical,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: OrbitSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SelectableText(
                            storedFile.name,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                          ),
                          const SizedBox(height: 2),
                          SelectableText(
                            'Size: $effectiveSize · PDF Manuscript${storedFile.effectiveSha256.isNotEmpty ? " · SHA-256: ${storedFile.effectiveSha256.substring(0, 16)}..." : ""}${storedFile.isSha256ParityVerified ? " · SHA-256 Parity: Verified" : ""}',
                            style: const TextStyle(fontSize: 11.5, color: OrbitColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      key: const ValueKey('proposal_open_in_new_window_button'),
                      onPressed: () {
                        try {
                          OrbitFilePreviewModal.show(
                            context,
                            file: storedFile,
                            customPreviewText: 'Research Proposal (Chapters 1–3)\nCandidate: $candidateName ($candidateId)\nProgramme: $programme\nTitle: $researchTitle\nFile: ${storedFile.name}',
                          );
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Cannot preview file "$effectiveName": ${e.toString()}'),
                              backgroundColor: OrbitColors.critical,
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: const Text('Open in New Window'),
                    ),
                    const SizedBox(width: OrbitSpacing.sm),
                    ElevatedButton.icon(
                      key: const ValueKey('pgr12_1_proposal_download_open_button'),
                      onPressed: () {
                        OrbitFileService.viewOrDownload(storedFile, context: context);
                      },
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

              const SizedBox(height: OrbitSpacing.md),

              // Authentic In-App PDF Page Viewer
              Builder(
                builder: (context) {
                  final derivedPages = ProposalPayloadRepository.derivePageCount(storedFile.bytes);

                  final String docBannerText;
                  final IconData docBannerIcon;
                  final Color docBannerColor;

                  if (isMismatch) {
                    docBannerText = 'Conflicting Candidate Identity Detected — Access Restricted';
                    docBannerIcon = Icons.gpp_bad_rounded;
                    docBannerColor = OrbitColors.critical;
                  } else if (effectiveIsDraft) {
                    docBannerText = 'Draft attachment — not submitted (${derivedPages > 0 ? "$derivedPages Pages · " : ""}Chapters 1–3)';
                    docBannerIcon = Icons.description_outlined;
                    docBannerColor = OrbitColors.textMuted;
                  } else if (isReturned) {
                    docBannerText = 'Returned proposal attachment for revision (${derivedPages > 0 ? "$derivedPages Pages · " : ""}Chapters 1–3)';
                    docBannerIcon = Icons.replay_circle_filled_outlined;
                    docBannerColor = OrbitColors.warning;
                  } else if (isNotMachineVerified) {
                    docBannerText = 'Submitted proposal — identity not machine-verified (${derivedPages > 0 ? "$derivedPages Pages · " : ""}Chapters 1–3)';
                    docBannerIcon = Icons.help_outline_rounded;
                    docBannerColor = OrbitColors.warning;
                  } else if (isSupervisorOrOumgcVerified) {
                    // Verified wording displayed only when supervisor or OUMGC verification evidence exists
                    docBannerText = 'Verified Doctoral Proposal Submission (${derivedPages > 0 ? "$derivedPages Pages · " : ""}Chapters 1–3)';
                    docBannerIcon = Icons.check_circle_outline;
                    docBannerColor = OrbitColors.success;
                  } else {
                    // Submitted application awaiting supervisor verification (truthful status, NOT falsely claiming green "Verified")
                    docBannerText = 'Submitted Doctoral Proposal — Awaiting Supervisor Verification (${derivedPages > 0 ? "$derivedPages Pages · " : ""}Chapters 1–3)';
                    docBannerIcon = Icons.assignment_turned_in_outlined;
                    docBannerColor = OrbitColors.blueHorizon;
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            docBannerIcon,
                            size: 16,
                            color: docBannerColor,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              docBannerText,
                              style: OrbitTypography.bodySmall(
                                color: docBannerColor,
                                fontWeight: FontWeight.w700,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: OrbitSpacing.sm),
                      OrbitInAppPdfViewer(
                        bytes: storedFile.bytes,
                        filename: storedFile.name,
                        height: 640,
                      ),
                    ],
                  );
                },
              ),
            ],
          ],
        ),
      ),
      footer: Padding(
        padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg, vertical: OrbitSpacing.md),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: OrbitColors.surfaceSubdued,
                foregroundColor: OrbitColors.textPrimary,
              ),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetaItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: OrbitColors.textMuted)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary)),
      ],
    );
  }
}
