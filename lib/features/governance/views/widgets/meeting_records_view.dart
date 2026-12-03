import 'package:flutter/material.dart';
import '../../../../config/institution_config.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/file_service/orbit_file_preview_modal.dart';
import '../../../../shared/services/file_service/orbit_file_service.dart';
import '../../../../shared/services/presentation_window_service.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../../shared/widgets/orbit_floating_window_scaffold.dart';
import '../../models/governance_models.dart';
import '../../services/archived_committee_paper_service.dart';
import '../../view_models/governance_view_model.dart';

/// Designated Past Committee Papers & Historical Minutes Archive Workspace (ORB-UI-M03 Tab 5).
///
/// Automatically receives locked PGC & MJPAU papers once an MJPAU meeting is concluded,
/// and provides an upload workflow for historic PGC & MJPAU papers/minutes in PDF format
/// classified by Year and Faculty.
class MeetingRecordsView extends StatefulWidget {
  const MeetingRecordsView({
    super.key,
    required this.viewModel,
  });

  final GovernanceViewModel viewModel;

  @override
  State<MeetingRecordsView> createState() => _MeetingRecordsViewState();
}

class _MeetingRecordsViewState extends State<MeetingRecordsView> {
  String _selectedYear = 'All Years';
  String _selectedFaculty = 'All Faculties';
  String _selectedCommittee = 'All';
  String _searchQuery = '';

  static const List<String> _yearOptions = [
    'All Years',
    '2026',
    '2025',
    '2024',
    '2023',
    '2022',
  ];

  static const List<String> _facultyOptions = [
    'All Faculties',
    'FBM',
    'FoE',
    'FTAS',
    'FCA',
    'FSSH',
    'University-Wide',
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ArchivedCommitteePaperService.instance,
      builder: (context, _) {
        final allArchived = ArchivedCommitteePaperService.instance.entries;
        final filtered = allArchived.where((e) {
          if (_selectedYear != 'All Years' && e.year != _selectedYear) {
            return false;
          }
          if (_selectedFaculty != 'All Faculties' &&
              e.facultyCode.toLowerCase() != _selectedFaculty.toLowerCase()) {
            return false;
          }
          if (_selectedCommittee == 'PGC' && e.committee != CommitteeType.pgc) {
            return false;
          }
          if (_selectedCommittee == 'MJPAU' && e.committee != CommitteeType.mjpau) {
            return false;
          }
          if (_searchQuery.trim().isNotEmpty) {
            final q = _searchQuery.trim().toLowerCase();
            return e.paperTitle.toLowerCase().contains(q) ||
                e.minutesReference.toLowerCase().contains(q) ||
                e.meetingRef.toLowerCase().contains(q) ||
                e.facultyName.toLowerCase().contains(q);
          }
          return true;
        }).toList();

        final records = widget.viewModel.meetingRecords;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Designated Past Papers & Historic PDF Repository Card
            OrbitCard(
              title: 'Past PGC & MJPAU Committee Papers & Minutes Archive',
              subtitle:
                  'Concluded PGC and MJPAU papers are permanently locked against editing and automatically transferred here. Upload historic committee papers & ratified minutes in PDF format classified by year and faculty.',
              titleIcon: Icons.inventory_2_rounded,
              headerAction: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OrbitBadge(
                    label: '${allArchived.length} Locked PDF Bundles',
                    variant: OrbitBadgeVariant.success,
                  ),
                  ElevatedButton.icon(
                    key: const ValueKey('upload_historic_committee_paper_btn'),
                    onPressed: () => _openUploadHistoricPaperModal(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.blueHorizon,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.upload_file_rounded, size: 15),
                    label: const Text(
                      'Upload Historic PGC / MJPAU Paper (PDF)',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(OrbitSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Filter & Classification Bar
                  Container(
                    padding: const EdgeInsets.all(OrbitSpacing.sm + 2),
                    decoration: BoxDecoration(
                      color: OrbitColors.surfaceSubdued,
                      borderRadius: OrbitSpacing.borderRadiusMd,
                      border: Border.all(color: OrbitColors.border),
                    ),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        // Committee Filter
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: ['All', 'MJPAU', 'PGC'].map((cType) {
                            final isSel = _selectedCommittee == cType;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(
                                  cType == 'All' ? 'All Committees' : cType,
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                                ),
                                selected: isSel,
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) => setState(() => _selectedCommittee = cType),
                              ),
                            );
                          }).toList(),
                        ),

                        // Year Classification Dropdown
                        _buildDropdownFilter(
                          label: 'Year:',
                          value: _selectedYear,
                          options: _yearOptions,
                          onChanged: (v) => setState(() => _selectedYear = v!),
                        ),

                        // Faculty Classification Dropdown
                        _buildDropdownFilter(
                          label: 'Faculty:',
                          value: _selectedFaculty,
                          options: _facultyOptions,
                          onChanged: (v) => setState(() => _selectedFaculty = v!),
                        ),

                        // Search Box
                        SizedBox(
                          width: 240,
                          height: 34,
                          child: TextField(
                            onChanged: (v) => setState(() => _searchQuery = v),
                            style: const TextStyle(fontSize: 12),
                            decoration: InputDecoration(
                              hintText: 'Search Bil., minutes ref, or title...',
                              hintStyle: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                              prefixIcon: const Icon(Icons.search_rounded, size: 16),
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide: const BorderSide(color: OrbitColors.border),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide: const BorderSide(color: OrbitColors.border),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: OrbitSpacing.md),

                  if (filtered.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(OrbitSpacing.xl),
                      alignment: Alignment.center,
                      child: const Text(
                        'No archived PGC or MJPAU papers match the selected year and faculty filters.',
                        style: TextStyle(fontSize: 12, color: OrbitColors.textSecondary),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final entry = filtered[index];
                        final isPgc = entry.committee == CommitteeType.pgc;
                        return Container(
                          padding: const EdgeInsets.all(OrbitSpacing.md),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: OrbitSpacing.borderRadiusMd,
                            border: Border.all(color: OrbitColors.border),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: isPgc
                                      ? OrbitColors.blueHorizon.withValues(alpha: 0.1)
                                      : OrbitColors.muniraViolet.withValues(alpha: 0.1),
                                  borderRadius: OrbitSpacing.borderRadiusMd,
                                ),
                                child: Icon(
                                  Icons.picture_as_pdf_rounded,
                                  size: 22,
                                  color: isPgc ? OrbitColors.blueHorizon : OrbitColors.muniraViolet,
                                ),
                              ),
                              const SizedBox(width: OrbitSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        OrbitBadge(
                                          label: isPgc ? 'PGC PAPER' : 'MJPAU PAPER',
                                          variant: isPgc ? OrbitBadgeVariant.info : OrbitBadgeVariant.violet,
                                        ),
                                        OrbitBadge(
                                          label: 'Year ${entry.year}',
                                          variant: OrbitBadgeVariant.secondary,
                                        ),
                                        OrbitBadge(
                                          label: entry.facultyCode,
                                          variant: OrbitBadgeVariant.primary,
                                        ),
                                        OrbitBadge(
                                          label: entry.statusLabel,
                                          variant: OrbitBadgeVariant.success,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      entry.paperTitle,
                                      style: OrbitTypography.bodySmall(fontWeight: FontWeight.w800),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Minutes Ref: ${entry.minutesReference} • Meeting Date: ${entry.meetingDate} • File: ${entry.fileName} (${entry.fileSizeFormatted})${entry.totalCases > 0 ? ' • ${entry.totalCases} Cases' : ''}',
                                      style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${entry.archivedAt} • Recorded by: ${entry.archivedBy}',
                                      style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: OrbitSpacing.md),
                              ElevatedButton.icon(
                                key: ValueKey('inspect_archived_pdf_${entry.id}'),
                                onPressed: () {
                                  final previewFile =
                                      ArchivedCommitteePaperService.instance.buildPreviewPdfFile(entry);
                                  OrbitFilePreviewModal.show(context, file: previewFile);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: OrbitColors.blueHorizon,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  visualDensity: VisualDensity.compact,
                                ),
                                icon: const Icon(Icons.visibility_outlined, size: 14),
                                label: const Text(
                                  'Open Locked PDF',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),

            const SizedBox(height: OrbitSpacing.lg),

            // 2. Cycle-Level Secretariat Attendance & Minutes Registry
            OrbitCard(
              title: 'Committee Cycle Secretariat Register',
              subtitle: 'Cycle-level attendance, agenda bundle version log, and presentation records',
              titleIcon: Icons.folder_open_rounded,
              headerAction: OrbitBadge(
                label: '${records.length} Cycles Logged',
                variant: OrbitBadgeVariant.primary,
              ),
              padding: const EdgeInsets.all(OrbitSpacing.md),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: records.length,
                separatorBuilder: (context, index) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final record = records[index];
                  final isCompleted = record.meetingStatus == 'Completed';

                  return Container(
                    padding: const EdgeInsets.all(OrbitSpacing.md),
                    decoration: BoxDecoration(
                      color: OrbitColors.surfaceSubdued,
                      borderRadius: OrbitSpacing.borderRadiusMd,
                      border: Border.all(color: OrbitColors.border),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(
                          record.committee == CommitteeType.pgc
                              ? Icons.account_balance_outlined
                              : Icons.gavel_rounded,
                          size: 20,
                          color: record.committee == CommitteeType.pgc
                              ? OrbitColors.blueHorizon
                              : OrbitColors.muniraViolet,
                        ),
                        const SizedBox(width: OrbitSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(record.cycleCode,
                                      style: OrbitTypography.bodySmall(fontWeight: FontWeight.w800)),
                                  const SizedBox(width: 6),
                                  OrbitBadge(
                                    label: record.meetingStatus,
                                    variant: isCompleted
                                        ? OrbitBadgeVariant.success
                                        : OrbitBadgeVariant.primary,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${record.meetingDate} (${record.meetingTime}) • Bundle: ${record.paperBundleVersion} • Minutes: ${record.minutesStatus}',
                                style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            PresentationWindowService.openPresentationWindow(
                              context,
                              type: 'minutes',
                              documentId: record.cycleId,
                              cycleCode: record.cycleCode,
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: OrbitColors.blueHorizon,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(Icons.tv_rounded, size: 13),
                          label: const Text(
                            'Present Record',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDropdownFilter({
    required String label,
    required String value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: OrbitColors.textSecondary,
          ),
        ),
        const SizedBox(width: 6),
        Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: OrbitColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isDense: true,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: OrbitColors.textPrimary,
              ),
              items: options
                  .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  void _openUploadHistoricPaperModal(BuildContext context) {
    CommitteeType committee = CommitteeType.mjpau;
    String year = '2025';
    String facultyCode = 'FBM';
    final meetingRefCtrl = TextEditingController(text: 'Bil. 04/2025');
    final meetingDateCtrl = TextEditingController(text: '16 Apr 2025');
    final minutesRefCtrl = TextEditingController(text: 'MIN-MJPAU-2025/04-FBM');
    final titleCtrl = TextEditingController(
      text: 'Kertas MJPAU FBM (Bil. 04/2025) — Historic Committee Paper & Confirmed Minutes',
    );
    final notesCtrl = TextEditingController(
      text: 'Uploaded signed PDF minutes and locked master paper from OUMGC registry.',
    );
    OrbitPlatformFile? selectedPdf;

    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return OrbitFloatingWindowScaffold(
              title: 'Upload Historic PGC / MJPAU Paper & Minutes (PDF)',
              subtitle:
                  'Classify historic committee papers and ratified minutes by Year and Faculty (Recommended Format: Signed PDF)',
              icon: Icons.upload_file_rounded,
              initialWidth: 680,
              initialHeight: 580,
              bottomBar: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: OrbitSpacing.lg,
                  vertical: OrbitSpacing.md,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(dialogCtx).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      key: const ValueKey('confirm_upload_historic_pdf_btn'),
                      onPressed: () {
                        final facName = facultyCode == 'University-Wide'
                            ? 'University-Wide (Institutional)'
                            : OrbitFaculty.fullName(facultyCode);
                        ArchivedCommitteePaperService.instance.uploadHistoricPaper(
                          committee: committee,
                          year: year,
                          facultyCode: facultyCode,
                          facultyName: facName,
                          meetingRef: meetingRefCtrl.text.trim(),
                          paperTitle: titleCtrl.text.trim(),
                          minutesReference: minutesRefCtrl.text.trim(),
                          meetingDate: meetingDateCtrl.text.trim(),
                          uploadedBy: InstitutionConfig.activeProfile.displayName,
                          pdfFile: selectedPdf,
                          notes: notesCtrl.text.trim(),
                        );
                        Navigator.of(dialogCtx).pop();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Historic ${committee == CommitteeType.pgc ? "PGC" : "MJPAU"} paper (${meetingRefCtrl.text.trim()} · $facultyCode · $year) archived as locked PDF.',
                              ),
                              backgroundColor: OrbitColors.success,
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OrbitColors.blueHorizon,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.cloud_done_rounded, size: 16),
                      label: const Text(
                        'Archive & Lock PDF Record',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(OrbitSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(OrbitSpacing.sm + 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: OrbitSpacing.borderRadiusSm,
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.picture_as_pdf_rounded, size: 18, color: OrbitColors.critical),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Recommended Format: Official Signed PDF (.pdf). Uploaded records are stored immutably under the selected Year and Faculty.',
                              style: TextStyle(fontSize: 12, color: Color(0xFF1E3A8A)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<CommitteeType>(
                            initialValue: committee,
                            decoration: const InputDecoration(
                              labelText: 'Committee Type',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: CommitteeType.pgc,
                                child: Text('PGC (Postgraduate Committee)'),
                              ),
                              DropdownMenuItem(
                                value: CommitteeType.mjpau,
                                child: Text('MJPAU (University Academic Management)'),
                              ),
                            ],
                            onChanged: (v) {
                              if (v != null) setModalState(() => committee = v);
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: year,
                            decoration: const InputDecoration(
                              labelText: 'Meeting Year',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: const ['2026', '2025', '2024', '2023', '2022', '2021']
                                .map((y) => DropdownMenuItem(value: y, child: Text(y)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setModalState(() => year = v);
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: facultyCode,
                            decoration: const InputDecoration(
                              labelText: 'Faculty Classification',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: const [
                              DropdownMenuItem(value: 'FBM', child: Text('FBM')),
                              DropdownMenuItem(value: 'FoE', child: Text('FoE')),
                              DropdownMenuItem(value: 'FTAS', child: Text('FTAS')),
                              DropdownMenuItem(value: 'FCA', child: Text('FCA')),
                              DropdownMenuItem(value: 'FSSH', child: Text('FSSH')),
                              DropdownMenuItem(
                                value: 'University-Wide',
                                child: Text('University-Wide'),
                              ),
                            ],
                            onChanged: (v) {
                              if (v != null) setModalState(() => facultyCode = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: meetingRefCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Meeting Bil. / Reference',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: meetingDateCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Meeting Date',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: minutesRefCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Confirmed Minutes Reference',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Paper / Minutes Document Title',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    TextField(
                      controller: notesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Classification Notes / Summary',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    Container(
                      padding: const EdgeInsets.all(OrbitSpacing.md),
                      decoration: BoxDecoration(
                        color: OrbitColors.surfaceSubdued,
                        borderRadius: OrbitSpacing.borderRadiusMd,
                        border: Border.all(color: OrbitColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.attach_file_rounded, color: OrbitColors.blueHorizon),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              selectedPdf != null
                                  ? 'Attached PDF: ${selectedPdf!.name} (${(selectedPdf!.size / 1024).toStringAsFixed(1)} KB)'
                                  : 'Select an official signed PDF file (.pdf) from your computer, or archive directly using the generated PDF wrapper.',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final res = await OrbitFileService.pickDocument(
                                allowedExtensions: const ['pdf'],
                              );
                              if (res.file != null) {
                                setModalState(() => selectedPdf = res.file);
                              }
                            },
                            icon: const Icon(Icons.folder_open_rounded, size: 15),
                            label: const Text('Select PDF File'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
