import 'package:flutter/material.dart';
import '../../../../canonical/services/proposal_payload_repository.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/services/file_service/orbit_file_preview_modal.dart';
import '../../../../shared/services/file_service/orbit_file_service.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_button.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../../shared/widgets/orbit_toast.dart';
import '../../applications/models/application_models.dart';
import '../../applications/view_models/applications_view_model.dart';
import '../../supervision/views/widgets/pgr12_1_proposal_viewer_modal.dart';
import '../../supervision/views/widgets/pgr12_1_supervisor_report_modal.dart';
import '../services/archived_committee_paper_service.dart';
import '../view_models/governance_view_model.dart';

/// Institutional Document & Regulatory Repository View for OUMGC Manager/Officers.
///
/// Provides central access to official postgraduate research governance forms (PGR01-PGR14),
/// Senate academic regulations, research ethics charters, and master committee paper templates.
class InstitutionalDocumentRepositoryView extends StatefulWidget {
  const InstitutionalDocumentRepositoryView({
    super.key,
    this.onNavigateBack,
    this.onNavigateToRoute,
  });

  final VoidCallback? onNavigateBack;
  final void Function(String route)? onNavigateToRoute;

  @override
  State<InstitutionalDocumentRepositoryView> createState() => _InstitutionalDocumentRepositoryViewState();
}

class _InstitutionalDocumentRepositoryViewState extends State<InstitutionalDocumentRepositoryView> {
  String _selectedCategory = 'All Categories';
  String _searchQuery = '';

  final List<Map<String, dynamic>> _documents = [
    {
      'code': 'PGR01',
      'title': 'Application for Appointment of Supervisor / Supervisory Committee',
      'category': 'PGR Forms',
      'version': 'v3.2 (2026)',
      'lastUpdated': '01 Jan 2026',
      'fileType': 'PDF / DOCX',
      'size': '245 KB',
      'description': 'Official institutional form for the appointment of Main Supervisor and Co-Supervisors for postgraduate research scholars.',
    },
    {
      'code': 'PGR02',
      'title': 'Application for Change of Supervisor / Addition of Co-Supervisor',
      'category': 'PGR Forms',
      'version': 'v2.1 (2025)',
      'lastUpdated': '15 Mar 2025',
      'fileType': 'PDF / DOCX',
      'size': '210 KB',
      'description': 'Form for updating supervisory committee structure due to scope adjustments, field alignment, or supervisor retirement.',
    },
    {
      'code': 'PGR12-1',
      'title': 'Proposal Defence Evaluation & External Assessor Nomination Form',
      'category': 'PGR Forms',
      'version': 'v4.0 (2026)',
      'lastUpdated': '10 Feb 2026',
      'fileType': 'PDF / DOCX',
      'size': '380 KB',
      'description': 'Evaluation rubric and endorsement dossier for Internal Assessors and Proposed External Assessor Pool (Min 3 for PhD, Min 2 for Doctorates).',
    },
    {
      'code': 'PGR12-2',
      'title': 'Viva Voce Oral Examination & Thesis Evaluation Dossier',
      'category': 'PGR Forms',
      'version': 'v4.0 (2026)',
      'lastUpdated': '10 Feb 2026',
      'fileType': 'PDF / DOCX',
      'size': '410 KB',
      'description': 'Comprehensive examination report for Internal and External Examiners conducting final Viva Voce oral examinations.',
    },
    {
      'code': 'PGR13',
      'title': 'Notice of Intention to Submit Thesis for Examination',
      'category': 'PGR Forms',
      'version': 'v2.0 (2025)',
      'lastUpdated': '20 Jun 2025',
      'fileType': 'PDF / DOCX',
      'size': '185 KB',
      'description': 'Mandatory 3-month advance notice submitted by candidate to enable appointment of examination panel prior to thesis deposit.',
    },
    {
      'code': 'POL-01',
      'title': 'OUM Postgraduate Research Academic Regulations & Guidelines 2026',
      'category': 'Regulations & Policies',
      'version': 'Senate Bil. 04/2026',
      'lastUpdated': '15 Apr 2026',
      'fileType': 'PDF',
      'size': '1.8 MB',
      'description': 'Official institutional research governance rules covering candidature duration, MQA supervisory capacity limits, and graduation criteria.',
    },
    {
      'code': 'POL-02',
      'title': 'OUM Code of Research Ethics & Governance Charter',
      'category': 'Regulations & Policies',
      'version': 'v2.0',
      'lastUpdated': '05 Aug 2025',
      'fileType': 'PDF',
      'size': '950 KB',
      'description': 'Research ethics standards, Research Ethics Committee (REC) application protocols, and plagiarism prevention standards.',
    },
    {
      'code': 'TPL-PGC',
      'title': 'Master Postgraduate Committee (PGC) Committee Paper Template',
      'category': 'Committee Templates',
      'version': 'Standard Format 2026',
      'lastUpdated': '01 Jan 2026',
      'fileType': 'DOCX / PDF',
      'size': '520 KB',
      'description': 'Official master paper format for PGC meetings encompassing Section 1 (Supervisors), Section 2 (Changes), Section 3 (PD), and Section 4 (Viva).',
    },
    {
      'code': 'TPL-DEC',
      'title': 'Faculty Dean Endorsement & Recommendation Cover Sheet',
      'category': 'Committee Templates',
      'version': 'v1.5',
      'lastUpdated': '18 May 2025',
      'fileType': 'DOCX',
      'size': '140 KB',
      'description': 'Faculty Dean endorsement form required before paper submission to PGC and ratification by Senate/MJPAU.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final filtered = _documents.where((d) {
      if (_selectedCategory != 'All Categories' && d['category'] != _selectedCategory) return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final match = d['title'].toString().toLowerCase().contains(q) ||
            d['code'].toString().toLowerCase().contains(q) ||
            d['description'].toString().toLowerCase().contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: widget.onNavigateBack ?? () => widget.onNavigateToRoute?.call('home'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Institutional Documents & Governance Forms Repository',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Central institutional repository for official postgraduate research governance forms (PGR01-PGR14), regulations, and committee templates.',
                      style: TextStyle(fontSize: 13, color: OrbitColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.lg),

          // Past PGC & MJPAU Committee Papers & Historic Minutes Archive (PDF)
          _buildPastCommitteePapersArchiveSection(context),
          const SizedBox(height: OrbitSpacing.lg),

          // Candidate & Governance Dossier Filing Storage (Audit Control Repository)
          _buildFiledCandidateDossierSection(context),
          const SizedBox(height: OrbitSpacing.lg),

          // Filters
          OrbitCard(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search documents by code, title, or keyword...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v),
                  ),
                ),
                const SizedBox(width: 16),
                DropdownButton<String>(
                  value: _selectedCategory,
                  items: const [
                    DropdownMenuItem(value: 'All Categories', child: Text('All Categories')),
                    DropdownMenuItem(value: 'PGR Forms', child: Text('PGR Forms')),
                    DropdownMenuItem(value: 'Regulations & Policies', child: Text('Regulations & Policies')),
                    DropdownMenuItem(value: 'Committee Templates', child: Text('Committee Templates')),
                  ],
                  onChanged: (v) => setState(() => _selectedCategory = v ?? 'All Categories'),
                ),
              ],
            ),
          ),
          const SizedBox(height: OrbitSpacing.md),

          // Document List
          OrbitCard(
            padding: EdgeInsets.zero,
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final doc = filtered[index];
                return Padding(
                  padding: const EdgeInsets.all(OrbitSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: OrbitColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.folder_shared_outlined,
                          color: OrbitColors.primary,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                OrbitBadge(
                                  label: doc['code'],
                                  variant: OrbitBadgeVariant.primary,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    doc['title'],
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                OrbitBadge(
                                  label: doc['version'],
                                  variant: OrbitBadgeVariant.secondary,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              doc['description'],
                              style: const TextStyle(fontSize: 13, color: OrbitColors.textSecondary),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 16,
                              children: [
                                Text('Category: ${doc['category']}', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                                Text('Format: ${doc['fileType']}', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                                Text('Size: ${doc['size']}', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                                Text('Last Updated: ${doc['lastUpdated']}', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      OrbitButton(
                        label: 'Download Document',
                        variant: OrbitButtonVariant.secondary,
                        icon: Icons.download_rounded,
                        onPressed: () {
                          OrbitToast.show(
                            context,
                            message: 'Downloading ${doc['code']}: ${doc['title']}',
                            type: OrbitToastType.success,
                          );
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPastCommitteePapersArchiveSection(BuildContext context) {
    return ListenableBuilder(
      listenable: ArchivedCommitteePaperService.instance,
      builder: (context, _) {
        final entries = ArchivedCommitteePaperService.instance.entries;
        final recent = entries.take(4).toList();
        return OrbitCard(
          title: 'Past PGC & MJPAU Committee Papers & Historic Minutes Archive (PDF)',
          subtitle:
              'Concluded PGC & MJPAU committee papers are automatically locked and archived here upon MJPAU conclusion, alongside uploaded historic PDF minutes classified by Year and Faculty.',
          titleIcon: Icons.archive_outlined,
          headerAction: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OrbitBadge(
                label: '${entries.length} Locked PDF Papers',
                variant: OrbitBadgeVariant.info,
              ),
              ElevatedButton.icon(
                onPressed: () {
                  GovernanceViewModel.currentInstance?.selectTab(5);
                  widget.onNavigateToRoute?.call('pgc');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.blueHorizon,
                  foregroundColor: Colors.white,
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.launch_rounded, size: 14),
                label: const Text(
                  'Open Past Papers & Archive Workspace',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          child: Column(
            children: recent.map((entry) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: OrbitColors.surfaceSubdued,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.picture_as_pdf_rounded,
                      color: OrbitColors.critical,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.paperTitle,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: OrbitColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${entry.committee.shortLabel} • ${entry.year} • ${entry.facultyCode} • ${entry.statusLabel} (${entry.fileSizeFormatted})',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: OrbitColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        final file = ArchivedCommitteePaperService.instance
                            .buildPreviewPdfFile(entry);
                        OrbitFilePreviewModal.show(context, file: file);
                      },
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.visibility_outlined, size: 14),
                      label: const Text('Open PDF'),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildFiledCandidateDossierSection(BuildContext context) {
    final vm = ApplicationsViewModel.currentInstance;
    final apps = vm?.applications ?? const <ApplicationCase>[];
    final filedRecords = <({ApplicationCase app, VersionedDocument doc})>[];
    for (final a in apps) {
      for (final d in a.documents) {
        if (_searchQuery.isNotEmpty) {
          final q = _searchQuery.toLowerCase();
          final matches = d.name.toLowerCase().contains(q) ||
              a.candidateName.toLowerCase().contains(q) ||
              a.candidateId.toLowerCase().contains(q) ||
              a.orbitCaseRef.toLowerCase().contains(q);
          if (!matches) continue;
        }
        filedRecords.add((app: a, doc: d));
      }
    }

    return OrbitCard(
      title: 'Candidate & Governance Dossier Filing Storage (Audit Control Repository)',
      subtitle:
          'Immutable end-to-end document control across Candidate → Supervisor → Programme Director → OUMGC Admin → Assessors/Examiners → Chairperson → PGC/MJPAU Reviewer → Examination Division',
      titleIcon: Icons.inventory_2_outlined,
      headerAction: OrbitBadge(
        label: '${filedRecords.length} Filed Records',
        variant: OrbitBadgeVariant.success,
      ),
      child: filedRecords.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(OrbitSpacing.md),
              child: Text(
                'No matching candidate dossier records found.',
                style: TextStyle(fontSize: 13, color: OrbitColors.textSecondary),
              ),
            )
          : ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filedRecords.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final rec = filedRecords[index];
                final app = rec.app;
                final doc = rec.doc;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: OrbitColors.crimson.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(
                          Icons.picture_as_pdf_outlined,
                          color: OrbitColors.crimson,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    doc.name,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.bold,
                                      color: OrbitColors.textPrimary,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OrbitBadge(
                                  label: doc.version,
                                  variant: OrbitBadgeVariant.secondary,
                                ),
                                const SizedBox(width: 6),
                                OrbitBadge(
                                  label: app.stage.label,
                                  variant: OrbitBadgeVariant.primary,
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Candidate: ${app.candidateName} (${app.candidateId}) · ${app.programme} · Ref: ${app.orbitCaseRef}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: OrbitColors.textSecondary),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Uploaded by ${doc.uploadedBy} (${doc.uploadedDate}) · ${doc.sizeBytesString}${doc.notes != null ? " · ${doc.notes}" : ""}',
                              style: const TextStyle(fontSize: 11.5, color: OrbitColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: OrbitColors.blueHorizon,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: const Size(0, 32),
                        ),
                        icon: const Icon(Icons.visibility_outlined, size: 14),
                        label: const Text('View Document', style: TextStyle(fontSize: 11.5)),
                        onPressed: () async {
                          final isSupReport = doc.id.contains('DOC-SUP-PGR12') ||
                              doc.name.toLowerCase().contains('supervisor_endorsement') ||
                              doc.name.toLowerCase().contains('pgr12-1_supervisor');
                          if (isSupReport && vm != null && app.applicationType == ApplicationType.pgr12_1ProposalDefence) {
                            final rep = vm.getOrCreatePgr12_1Report(app);
                            Pgr12_1SupervisorReportModal.show(
                              context,
                              report: rep,
                              isReadOnly: true,
                            );
                            return;
                          }
                          if (app.applicationType == ApplicationType.pgr12_1ProposalDefence &&
                              doc.name.toLowerCase().contains('proposal')) {
                            var resolution = ProposalPayloadRepository.resolveProposalDocument(
                              applicationId: app.id,
                              candidateId: app.candidateId,
                              documentVersion: doc.version,
                              fallbackFilename: doc.name,
                            );
                            if ((resolution.file.bytes == null || resolution.file.bytes!.isEmpty) &&
                                (app.candidateId == 'CGS-2026-PROP' || app.id == 'APP-2026-SAZRIN-PGR12-1')) {
                              await ProposalPayloadRepository.loadAuthoritativeProposalFromAsset(
                                applicationId: app.id,
                                candidateId: app.candidateId,
                                documentVersion: doc.version,
                              );
                              resolution = ProposalPayloadRepository.resolveProposalDocument(
                                applicationId: app.id,
                                candidateId: app.candidateId,
                                documentVersion: doc.version,
                                fallbackFilename: doc.name,
                              );
                            }
                            if (context.mounted) {
                              Pgr12_1ProposalViewerModal.show(
                                context,
                                candidateName: app.candidateName,
                                candidateId: app.candidateId,
                                applicationId: app.id,
                                programme: app.programme,
                                faculty: app.faculty,
                                researchTitle: app.titleControl.activeTitle,
                                documentName: doc.name,
                                documentSize: doc.sizeBytesString,
                                proposalFile: resolution.file,
                                applicationStage: app.stage,
                              );
                            }
                            return;
                          }
                          final resolution = ProposalPayloadRepository.resolveProposalDocument(
                            applicationId: app.id,
                            candidateId: app.candidateId,
                            documentVersion: doc.version,
                            fallbackFilename: doc.name,
                          );
                          if (context.mounted) {
                            OrbitFilePreviewModal.show(
                              context,
                              file: resolution.file.copyWith(name: doc.name),
                              customPreviewText:
                                  'Filed Audit Document: ${doc.name}\nCandidate: ${app.candidateName} (${app.candidateId})\nProgramme: ${app.programme}\nStage: ${app.stage.label}\nUploaded by: ${doc.uploadedBy} (${doc.uploadedDate})\nNotes: ${doc.notes ?? "Official Governance Record"}',
                            );
                          }
                        },
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: OrbitColors.blueHorizon,
                          side: const BorderSide(color: OrbitColors.blueHorizon),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: const Size(0, 32),
                        ),
                        icon: const Icon(Icons.download_rounded, size: 14),
                        label: const Text('Download', style: TextStyle(fontSize: 11.5)),
                        onPressed: () async {
                          var resolution = ProposalPayloadRepository.resolveProposalDocument(
                            applicationId: app.id,
                            candidateId: app.candidateId,
                            documentVersion: doc.version,
                            fallbackFilename: doc.name,
                          );
                          if ((resolution.file.bytes == null || resolution.file.bytes!.isEmpty) &&
                              (app.candidateId == 'CGS-2026-PROP' || app.id == 'APP-2026-SAZRIN-PGR12-1')) {
                            await ProposalPayloadRepository.loadAuthoritativeProposalFromAsset(
                              applicationId: app.id,
                              candidateId: app.candidateId,
                              documentVersion: doc.version,
                            );
                            resolution = ProposalPayloadRepository.resolveProposalDocument(
                              applicationId: app.id,
                              candidateId: app.candidateId,
                              documentVersion: doc.version,
                              fallbackFilename: doc.name,
                            );
                          }
                          if (context.mounted) {
                            OrbitFileService.downloadFile(
                              resolution.file.copyWith(name: doc.name),
                              context: context,
                            );
                          }
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
