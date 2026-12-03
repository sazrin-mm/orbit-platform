import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/master_paper_exporter.dart';
import '../../../../shared/services/presentation_window_service.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/governance_models.dart';
import '../../models/master_committee_paper.dart';
import '../../view_models/governance_view_model.dart';
import 'committee_paper_preview_modal.dart';
import 'master_paper_preview_modal.dart';
import 'record_mjpau_outcome_modal.dart';

/// Papers & Agenda View: Consolidated Master Paper Bundle, Section Breakdowns,
/// Application-Specific Table Templates, and Reorderable Master Agendas.
class PapersAndAgendaView extends StatefulWidget {
  const PapersAndAgendaView({
    super.key,
    required this.viewModel,
  });

  final GovernanceViewModel viewModel;

  @override
  State<PapersAndAgendaView> createState() => _PapersAndAgendaViewState();
}

class _PapersAndAgendaViewState extends State<PapersAndAgendaView> with SingleTickerProviderStateMixin {
  late TabController _agendaTabController;
  String _selectedFaculty = 'All';

  @override
  void initState() {
    super.initState();
    _agendaTabController = TabController(length: 3, vsync: this);
    if (widget.viewModel.selectedFaculty != null && widget.viewModel.selectedFaculty!.isNotEmpty) {
      _selectedFaculty = widget.viewModel.selectedFaculty!;
    }
  }

  @override
  void didUpdateWidget(PapersAndAgendaView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.viewModel.selectedFaculty != null && widget.viewModel.selectedFaculty != _selectedFaculty) {
      setState(() {
        _selectedFaculty = widget.viewModel.selectedFaculty!;
      });
    }
  }

  @override
  void dispose() {
    _agendaTabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activePgcCycle = widget.viewModel.activePgcCycleCode;
    final activeMjpauCycle = widget.viewModel.activeMjpauCycleCode;

    final effectiveFaculty = (widget.viewModel.selectedFaculty != null && widget.viewModel.selectedFaculty != 'All' && widget.viewModel.selectedFaculty!.isNotEmpty)
        ? widget.viewModel.selectedFaculty!
        : _selectedFaculty;

    final pgcMasterPaper = widget.viewModel.getMasterPaper(
      CommitteeType.pgc,
      cycleCode: activePgcCycle,
      faculty: effectiveFaculty,
    );
    final mjpauMasterPaper = widget.viewModel.getMasterPaper(
      CommitteeType.mjpau,
      cycleCode: activeMjpauCycle,
      faculty: effectiveFaculty,
    );

    final allPgcCases = widget.viewModel.currentPgcCycleCases;
    final allMjpauCases = widget.viewModel.currentMjpauCycleCases;

    final pgcCases = (effectiveFaculty == 'All')
        ? allPgcCases
        : allPgcCases.where((c) => OrbitFaculty.matches(c.faculty, effectiveFaculty) || OrbitFaculty.matches(c.facultyShort, effectiveFaculty)).toList();
    final mjpauCases = (effectiveFaculty == 'All')
        ? allMjpauCases
        : allMjpauCases.where((c) => OrbitFaculty.matches(c.faculty, effectiveFaculty) || OrbitFaculty.matches(c.facultyShort, effectiveFaculty)).toList();

    final evidenceItems = widget.viewModel.supportingEvidenceItems;
    final isPgcClosed = widget.viewModel.isPgcDeliberationClosed;

    final displayFacultyName = effectiveFaculty == 'All'
        ? 'All Faculties (Institutional Master)'
        : OrbitFaculty.fullName(effectiveFaculty);
    final displayFacultyShort = effectiveFaculty == 'All'
        ? 'Institutional'
        : OrbitFaculty.shortName(effectiveFaculty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // PROMINENT FACULTY CATEGORIZATION BAR
        Container(
          margin: const EdgeInsets.only(bottom: OrbitSpacing.lg),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: OrbitSpacing.borderRadiusMd,
            border: Border.all(color: OrbitColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.filter_list_rounded, size: 20, color: OrbitColors.blueHorizon),
                      SizedBox(width: 8),
                      Text(
                        'COMMITTEE PAPERS & AGENDAS BY FACULTY',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Color(0xFF0F172A), letterSpacing: 0.3),
                      ),
                    ],
                  ),
                  Text(
                    'Active: $displayFacultyName',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: OrbitColors.blueHorizon),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    avatar: const Icon(Icons.account_balance_outlined, size: 16),
                    label: const Text('All Faculties', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    selected: effectiveFaculty == 'All',
                    selectedColor: OrbitColors.blueHorizon.withValues(alpha: 0.15),
                    onSelected: (sel) {
                      if (sel) {
                        setState(() => _selectedFaculty = 'All');
                        widget.viewModel.selectFaculty('All');
                      }
                    },
                  ),
                  ChoiceChip(
                    avatar: const Icon(Icons.school_outlined, size: 16),
                    label: const Text('Faculty of Education (FoE)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    selected: OrbitFaculty.matches(effectiveFaculty, 'FoE'),
                    selectedColor: const Color(0xFFDCFCE7),
                    checkmarkColor: const Color(0xFF16A34A),
                    onSelected: (sel) {
                      if (sel) {
                        setState(() => _selectedFaculty = 'FoE');
                        widget.viewModel.selectFaculty('FoE');
                      }
                    },
                  ),
                  ChoiceChip(
                    avatar: const Icon(Icons.business_center_outlined, size: 16),
                    label: const Text('Faculty of Business & Management (FBM)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    selected: OrbitFaculty.matches(effectiveFaculty, 'FBM'),
                    selectedColor: const Color(0xFFE0E7FF),
                    checkmarkColor: const Color(0xFF4338CA),
                    onSelected: (sel) {
                      if (sel) {
                        setState(() => _selectedFaculty = 'FBM');
                        widget.viewModel.selectFaculty('FBM');
                      }
                    },
                  ),
                  ChoiceChip(
                    avatar: const Icon(Icons.computer_outlined, size: 16),
                    label: const Text('Faculty of Technology & Applied Sciences (FTAS)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    selected: OrbitFaculty.matches(effectiveFaculty, 'FTAS'),
                    selectedColor: const Color(0xFFFEF3C7),
                    checkmarkColor: const Color(0xFFD97706),
                    onSelected: (sel) {
                      if (sel) {
                        setState(() => _selectedFaculty = 'FTAS');
                        widget.viewModel.selectFaculty('FTAS');
                      }
                    },
                  ),
                  ChoiceChip(
                    avatar: const Icon(Icons.groups_outlined, size: 16),
                    label: const Text('Faculty of Social Sciences & Humanities (FSSH)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    selected: OrbitFaculty.matches(effectiveFaculty, 'FSSH'),
                    selectedColor: const Color(0xFFFCE7F3),
                    checkmarkColor: const Color(0xFFBE185D),
                    onSelected: (sel) {
                      if (sel) {
                        setState(() => _selectedFaculty = 'FSSH');
                        widget.viewModel.selectFaculty('FSSH');
                      }
                    },
                  ),
                  ChoiceChip(
                    avatar: const Icon(Icons.analytics_outlined, size: 16),
                    label: const Text('Faculty of Computing & Analytics (FCA)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    selected: OrbitFaculty.matches(effectiveFaculty, 'FCA'),
                    selectedColor: const Color(0xFFCFFAFE),
                    checkmarkColor: const Color(0xFF0E7490),
                    onSelected: (sel) {
                      if (sel) {
                        setState(() => _selectedFaculty = 'FCA');
                        widget.viewModel.selectFaculty('FCA');
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        // SECTION 1: Master Paper Bundles (PGC & MJPAU)
        _buildMasterPaperBundleSection(context, pgcMasterPaper, mjpauMasterPaper),

        const SizedBox(height: OrbitSpacing.lg),

        // SECTION 2: Master Agendas & Reorderable Docket
        OrbitCard(
          title: 'Committee Master Agendas & Supporting Evidence',
          subtitle: 'Official meeting docket ordered by sequence number and operational evidence register for external academics',
          titleIcon: Icons.menu_book_rounded,
          padding: const EdgeInsets.all(OrbitSpacing.md),
          headerAction: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: OrbitColors.surface,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: OrbitColors.border),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: effectiveFaculty,
                isDense: true,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                items: ['All', ...OrbitFaculty.allFaculties].map((f) => DropdownMenuItem(
                  value: f,
                  child: Text(f == 'All' ? 'All Faculties (Overview)' : OrbitFaculty.fullName(f)),
                )).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedFaculty = val);
                    widget.viewModel.selectFaculty(val);
                  }
                },
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TabBar(
                controller: _agendaTabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelColor: OrbitColors.blueHorizon,
                unselectedLabelColor: OrbitColors.textSecondary,
                indicatorColor: OrbitColors.blueHorizon,
                tabs: [
                  Tab(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.account_balance_outlined, size: 14),
                        const SizedBox(width: 6),
                        Text(
                          '$displayFacultyShort PGC Agenda (${GovernanceMeetingHelper.formatMeetingNumber(activePgcCycle)})',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 6),
                        OrbitBadge(label: '${pgcCases.length} Cases', variant: OrbitBadgeVariant.primary),
                      ],
                    ),
                  ),
                  Tab(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.gavel_rounded, size: 14),
                        const SizedBox(width: 6),
                        Text(
                          isPgcClosed
                              ? 'MJPAU Submission Paper (${GovernanceMeetingHelper.formatMeetingNumber(activeMjpauCycle)})'
                              : 'MJPAU Paper (Pending PGC Closure)',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 6),
                        OrbitBadge(
                          label: isPgcClosed ? '${mjpauCases.length} Cases' : '0 Cases',
                          variant: isPgcClosed ? OrbitBadgeVariant.violet : OrbitBadgeVariant.secondary,
                        ),
                      ],
                    ),
                  ),
                  Tab(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.verified_user_outlined, size: 14),
                        const SizedBox(width: 6),
                        const Text('External CV Evidence Register', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(width: 6),
                        OrbitBadge(label: '${evidenceItems.length} Verified', variant: OrbitBadgeVariant.success),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: OrbitSpacing.md, color: OrbitColors.border),
              SizedBox(
                height: 540,
                child: TabBarView(
                  controller: _agendaTabController,
                  children: [
                    _buildAgendaReorderableDocket(
                      context,
                      title: '$displayFacultyName PGC Master Docket',
                      subtitle: 'Order sequence controls Master Paper tables • Dynamic meeting docket',
                      cases: pgcCases,
                      committeeType: CommitteeType.pgc,
                      masterPaper: pgcMasterPaper,
                    ),
                    if (!isPgcClosed && mjpauCases.isEmpty)
                      Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.all(OrbitSpacing.xl),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.pending_actions_rounded, size: 48, color: OrbitColors.warning),
                            const SizedBox(height: OrbitSpacing.md),
                            const Text(
                              'Draf Kertas MJPAU Belum Dijana',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Sesi Deliberasi PGC (${GovernanceMeetingHelper.formatMeetingNumber(activePgcCycle)}) sedang berlangsung (${widget.viewModel.pgcDisposedCasesCount} / ${widget.viewModel.pgcTotalScheduledCases} kes selesai diputuskan).\nKertas MJPAU hanya akan dijana secara automatik setelah semua kes diputuskan dan deliberasi PGC ditutup secara rasmi.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary, height: 1.45),
                            ),
                          ],
                        ),
                      )
                    else
                      _buildAgendaReorderableDocket(
                        context,
                        title: 'Mesyuarat Jawatankuasa Pengurusan Akademik Universiti (MJPAU) Submission Paper',
                        subtitle: 'Administered by OUMGC for submission to MJPAU Secretariat • Locked mail-merge template',
                        cases: mjpauCases,
                        committeeType: CommitteeType.mjpau,
                        masterPaper: mjpauMasterPaper,
                      ),
                    _buildEvidenceRegisterTab(context, evidenceItems),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --- SECTION 1: MASTER PAPER BUNDLE CARDS ---
  Widget _buildMasterPaperBundleSection(
    BuildContext context,
    MasterCommitteePaper pgcPaper,
    MasterCommitteePaper mjpauPaper,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 6,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Institutional Master Committee Papers',
                  style: OrbitTypography.body(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Official faculty postgraduate papers and institutional submission papers with Lampiran 1 application tables.',
                  style: TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                ),
              ],
            ),
            const OrbitBadge(
              label: 'DEC-403 Versioning Active',
              variant: OrbitBadgeVariant.success,
            ),
          ],
        ),
        const SizedBox(height: OrbitSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 1050;

            if (isDesktop) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _buildSingleBundleCard(context, pgcPaper, isPrimary: true)),
                  const SizedBox(width: OrbitSpacing.md),
                  Expanded(child: _buildSingleBundleCard(context, mjpauPaper, isPrimary: false)),
                ],
              );
            } else {
              return Column(
                children: [
                  _buildSingleBundleCard(context, pgcPaper, isPrimary: true),
                  const SizedBox(height: OrbitSpacing.md),
                  _buildSingleBundleCard(context, mjpauPaper, isPrimary: false),
                ],
              );
            }
          },
        ),
      ],
    );
  }

  Widget _buildSingleBundleCard(
    BuildContext context,
    MasterCommitteePaper paper, {
    required bool isPrimary,
  }) {
    final isPgc = paper.committee == CommitteeType.pgc;
    final isLocked = paper.isLocked;
    final isPgcLocked = widget.viewModel.isPgcDeliberationClosed;
    final isMjpauSubmitted = widget.viewModel.isMjpauSubmitted(cycleCode: paper.cycleCode);
    final isMjpauDecided = widget.viewModel.isMjpauDecided(cycleCode: paper.cycleCode);

    // STATE A: PGC is open and this is the downstream MJPAU paper card
    if (!isPgc && !isPgcLocked) {
      return OrbitCard(
        padding: const EdgeInsets.all(OrbitSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Header Row (Informational Placeholder)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF64748B).withValues(alpha: 0.1),
                    borderRadius: OrbitSpacing.borderRadiusMd,
                  ),
                  child: const Icon(
                    Icons.gavel_rounded,
                    size: 24,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'MJPAU Paper Not Yet Generated',
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: OrbitColors.textSecondary),
                          ),
                          OrbitBadge(
                            label: 'Menunggu Penutupan PGC',
                            variant: OrbitBadgeVariant.secondary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${paper.facultyName} • ${paper.cycleCode}',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: OrbitColors.textMuted),
                      ),
                      const Text(
                        'Menunggu penutupan deliberasi PGC.',
                        style: TextStyle(fontSize: 10, color: OrbitColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const Divider(height: OrbitSpacing.md, color: OrbitColors.border),

            // Metrics Summary Row
            Row(
              children: [
                _buildMetricPill(
                  label: 'Total Cases',
                  value: '0 Kes',
                  icon: Icons.people_outline_rounded,
                ),
                const SizedBox(width: 8),
                _buildMetricPill(
                  label: 'PGC Deliberation',
                  value: '${widget.viewModel.pgcDisposedCasesCount} / ${widget.viewModel.pgcTotalScheduledCases} Selesai',
                  icon: Icons.pending_actions_rounded,
                ),
                const SizedBox(width: 8),
                _buildMetricPill(
                  label: 'Status',
                  value: 'Pending PGC Deliberation Closure',
                  icon: Icons.hourglass_empty_rounded,
                  isSuccess: false,
                ),
              ],
            ),

            const SizedBox(height: OrbitSpacing.sm),

            // Informational Notice Container
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: OrbitSpacing.borderRadiusSm,
                border: Border.all(color: OrbitColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 14, color: OrbitColors.textMuted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Draf Kertas MJPAU (V01) akan dijana secara automatik apabila sesi PGC dimuktamadkan dan ditutup secara rasmi (${widget.viewModel.pgcDisposedCasesCount} daripada ${widget.viewModel.pgcTotalScheduledCases} kes telah dimuktamadkan).',
                      style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: OrbitColors.textMuted, height: 1.3),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: OrbitSpacing.md),

            // Disabled/Notice Action Bar (No preview as actual paper, no download, no submit)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: OrbitSpacing.borderRadiusSm,
                border: Border.all(color: OrbitColors.border),
              ),
              child: const Center(
                child: Text(
                  'Tiada tindakan dokumen sebelum penutupan sesi PGC.',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: OrbitColors.textMuted),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return OrbitCard(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Header Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (isPgc ? OrbitColors.blueHorizon : const Color(0xFF7C3AED)).withValues(alpha: 0.1),
                  borderRadius: OrbitSpacing.borderRadiusMd,
                ),
                child: Icon(
                  isPgc ? Icons.account_balance_outlined : Icons.gavel_rounded,
                  size: 24,
                  color: isPgc ? OrbitColors.blueHorizon : const Color(0xFF7C3AED),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          paper.paperReference,
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: OrbitColors.textPrimary),
                        ),
                        OrbitBadge(
                          label: isPgc
                              ? (isLocked ? '${paper.version} Finalised (Locked)' : 'Working PGC Paper (Draft)')
                              : (isMjpauDecided
                                  ? 'Keputusan MJPAU Direkodkan'
                                  : (isMjpauSubmitted ? 'Dihantar ke Urus Setia' : '${paper.version} Draft Ready')),
                          variant: isPgc
                              ? (isLocked ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning)
                              : (isMjpauDecided
                                  ? OrbitBadgeVariant.success
                                  : (isMjpauSubmitted ? OrbitBadgeVariant.info : OrbitBadgeVariant.primary)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${paper.facultyName} • ${paper.cycleCode}',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: OrbitColors.textSecondary),
                    ),
                    Text(
                      'Generated: ${paper.generatedDate} • Updated: Just now',
                      style: const TextStyle(fontSize: 10, color: OrbitColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const Divider(height: OrbitSpacing.md, color: OrbitColors.border),

          // Metrics Summary Row
          Row(
            children: [
              _buildMetricPill(
                label: 'Total Cases',
                value: '${paper.totalCases}',
                icon: Icons.people_outline_rounded,
              ),
              const SizedBox(width: 8),
              _buildMetricPill(
                label: isPgc ? 'Deliberation Progress' : 'Sections',
                value: isPgc
                    ? '${widget.viewModel.pgcDisposedCasesCount} / ${paper.totalCases} Selesai'
                    : '${paper.totalSections} Lampiran',
                icon: isPgc ? Icons.check_circle_outline_rounded : Icons.folder_copy_outlined,
              ),
              const SizedBox(width: 8),
              _buildMetricPill(
                label: 'Status',
                value: isPgc
                    ? (isLocked ? 'PGC DELIBERATION CLOSED' : (widget.viewModel.pgcPendingCasesCount > 0 ? '${widget.viewModel.pgcPendingCasesCount} Menunggu Keputusan' : 'Sedia Ditutup'))
                    : (isMjpauDecided ? 'Keputusan Direkodkan' : (isMjpauSubmitted ? 'Dihantar ke Urus Setia' : 'Draf MJPAU V01')),
                icon: (isPgc ? isLocked : (isMjpauDecided || isMjpauSubmitted)) ? Icons.lock_outline_rounded : Icons.edit_note_rounded,
                isSuccess: isPgc ? isLocked : (isMjpauDecided || isMjpauSubmitted),
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.sm),

          // Section Category Breakdown
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusSm,
              border: Border.all(color: OrbitColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'PECAHAN KATEGORI LAMPIRAN (SECTION BREAKDOWN):',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: OrbitColors.textMuted, letterSpacing: 0.3),
                ),
                const SizedBox(height: 6),
                if (paper.sections.where((s) => s.caseCount > 0).isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      isPgc ? 'Tiada kes dijadualkan.' : 'Draf MJPAU dijana secara automatik.',
                      style: const TextStyle(fontSize: 10.5, fontStyle: FontStyle.italic, color: OrbitColors.textMuted),
                    ),
                  )
                else
                  ...paper.sections.where((s) => s.caseCount > 0).map((sec) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Icon(sec.type.icon, size: 12, color: OrbitColors.blueHorizon),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    sec.title,
                                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          OrbitBadge(
                            label: '${sec.caseCount} Kes',
                            variant: OrbitBadgeVariant.secondary,
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),

          if (!isPgc && isMjpauDecided) ...[
            const SizedBox(height: OrbitSpacing.sm),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: OrbitSpacing.borderRadiusSm,
                border: Border.all(color: const Color(0xFF86EFAC)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.verified_rounded, size: 16, color: Color(0xFF16A34A)),
                      SizedBox(width: 6),
                      Text(
                        'KEPUTUSAN RASMI MJPAU DIREKODKAN (MINUTES RECORDED):',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF166534), letterSpacing: 0.3),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      Text('Minit Ref: Minit MJPAU ${GovernanceMeetingHelper.formatMeetingNumber(widget.viewModel.activeMjpauCycleCode)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF14532D))),
                      const Text('Tarikh Mesyuarat: 15 Okt 2026', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF166534))),
                      const Text('Tarikh Diterima: 18 Okt 2026', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF166534))),
                      const Text('Disahkan Oleh: Prof. Dato’ Dr. Mansor Fadzil (Chair)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF166534))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      OrbitBadge(label: '${widget.viewModel.mjpauApprovedCount} Diluluskan', variant: OrbitBadgeVariant.success),
                      OrbitBadge(label: '${widget.viewModel.mjpauConditionalCount} Diluluskan dengan Syarat', variant: OrbitBadgeVariant.warning),
                      OrbitBadge(label: '${widget.viewModel.mjpauDeferredCount} Ditangguhkan', variant: OrbitBadgeVariant.secondary),
                      OrbitBadge(label: '${widget.viewModel.mjpauRejectedCount} Tidak Diluluskan', variant: OrbitBadgeVariant.critical),
                      OrbitBadge(label: '${widget.viewModel.mjpauHandoffsGeneratedCount} Handoffs Generated', variant: OrbitBadgeVariant.info),
                    ],
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: OrbitSpacing.md),

          // Master Bundle Action Bar
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusSm,
              border: Border.all(color: OrbitColors.border),
            ),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: () {
                    MasterPaperPreviewModal.show(
                      context,
                      paper: paper,
                      viewModel: widget.viewModel,
                      onFinalise: (p) {
                        widget.viewModel.saveMasterPaper(p);
                      },
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.blueHorizon,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.menu_book_rounded, size: 14),
                  label: const Text('Preview Master Paper', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    PresentationWindowService.openPresentationWindow(
                      context,
                      type: 'master_agenda',
                      documentId: paper.id,
                      version: paper.version,
                      cycleCode: paper.cycleCode,
                      faculty: paper.facultyName,
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: OrbitColors.blueHorizon,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.tv_rounded, size: 14),
                  label: const Text('Open Presentation / Present Agenda', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                ),
                if (isPgc) ...[
                  if (!isLocked) ...[
                    if (widget.viewModel.pgcPendingCasesCount == 0 && widget.viewModel.pgcTotalScheduledCases > 0)
                      ElevatedButton.icon(
                        onPressed: () {
                          final summary = widget.viewModel.closePgcDeliberation(cycleCode: paper.cycleCode);
                          if (summary['success'] == true) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Sesi PGC berjaya ditutup. ${summary['readyForMjpau']} kes layak dimasukkan ke dalam draf Kertas MJPAU.'),
                                backgroundColor: OrbitColors.success,
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F172A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.lock_clock_rounded, size: 13),
                        label: const Text('Tutup Deliberasi PGC', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          color: OrbitColors.warning.withValues(alpha: 0.1),
                          borderRadius: OrbitSpacing.borderRadiusSm,
                          border: Border.all(color: OrbitColors.warning.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.pending_actions_rounded, size: 13, color: OrbitColors.warning),
                            const SizedBox(width: 4),
                            Text(
                              '${widget.viewModel.pgcPendingCasesCount} Kes Menunggu Keputusan',
                              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFFB45309)),
                            ),
                          ],
                        ),
                      ),
                  ] else ...[
                    if (widget.viewModel.hasGeneratedMjpauDraft)
                      ElevatedButton.icon(
                        onPressed: null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey.shade200,
                          foregroundColor: const Color(0xFF0F766E),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.check_circle_rounded, size: 13, color: Color(0xFF0F766E)),
                        label: const Text('✓ MJPAU Paper Generated — V01', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                      )
                    else
                      ElevatedButton.icon(
                        onPressed: () {
                          widget.viewModel.generateMjpauPaper(pgcCycleCode: paper.cycleCode, mjpauCycleCode: widget.viewModel.activeMjpauCycleCode);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Kertas MJPAU Draft V01 berjaya dijana dengan kes-kes yang layak.'),
                              backgroundColor: OrbitColors.success,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0D9488),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.auto_awesome_rounded, size: 13),
                        label: const Text('Generate MJPAU Paper', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                      ),
                  ],
                ] else ...[
                  // MJPAU CARD ACTIONS
                  ElevatedButton.icon(
                    onPressed: widget.viewModel.canSubmitToMjpauSecretariat
                        ? () {
                            final success = widget.viewModel.submitToMjpauSecretariat(paper.cycleCode);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  success
                                      ? 'Official FoE MJPAU Paper (${paper.totalCases} cases) & Verified CV Register submitted to MJPAU Secretariat.'
                                      : 'Submission blocked: Sesi PGC belum ditutup atau terdapat bukti CV belum disahkan.',
                                ),
                                backgroundColor: success ? OrbitColors.success : OrbitColors.warning,
                              ),
                            );
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0D9488),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade300,
                      disabledForegroundColor: Colors.grey.shade600,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.send_rounded, size: 13),
                    label: Text(
                      isMjpauDecided
                          ? 'Submitted & Decided'
                          : (isMjpauSubmitted ? 'Submitted to Secretariat' : 'Submit to MJPAU Secretariat'),
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: widget.viewModel.canRecordMjpauOutcome
                        ? () {
                            RecordMjpauOutcomeModal.show(
                              context,
                              viewModel: widget.viewModel,
                              initialCycleCode: paper.cycleCode,
                              onRecorded: () => setState(() {}),
                            );
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7C3AED),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade300,
                      disabledForegroundColor: Colors.grey.shade600,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.note_add_rounded, size: 13),
                    label: Text(
                      isMjpauDecided ? '✓ Keputusan MJPAU Direkodkan' : 'Record MJPAU Outcome',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
                OutlinedButton.icon(
                  onPressed: () => MasterPaperExporter.exportDocx(context, paper),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF1E3A8A),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.description_rounded, size: 14),
                  label: const Text('Download DOCX', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                ),
                OutlinedButton.icon(
                  onPressed: () => MasterPaperExporter.exportPdf(context, paper),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0D9488),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 14),
                  label: const Text('Download PDF', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                ),
                OutlinedButton.icon(
                  onPressed: () => MasterPaperExporter.printPaper(context, paper),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0F172A),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.print_rounded, size: 14),
                  label: const Text('Print', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricPill({
    required String label,
    required String value,
    required IconData icon,
    bool isSuccess = false,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: OrbitColors.surfaceSubdued,
          borderRadius: OrbitSpacing.borderRadiusSm,
          border: Border.all(color: OrbitColors.border),
        ),
        child: Row(
          children: [
            Icon(icon, size: 13, color: isSuccess ? OrbitColors.success : OrbitColors.blueHorizon),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 9.5, color: OrbitColors.textMuted, fontWeight: FontWeight.w600)),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: isSuccess ? OrbitColors.success : OrbitColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- SECTION 2: REORDERABLE DOCKET ---
  Widget _buildAgendaReorderableDocket(
    BuildContext context, {
    required String title,
    required String subtitle,
    required List<GovernanceCase> cases,
    required CommitteeType committeeType,
    required MasterCommitteePaper masterPaper,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: OrbitTypography.bodySmall(fontWeight: FontWeight.w800)),
                  Text(subtitle, style: const TextStyle(fontSize: 10.5, color: OrbitColors.textSecondary)),
                ],
              ),
            ),
            OrbitBadge(
              label: '${cases.length} Items Ordered',
              variant: OrbitBadgeVariant.secondary,
            ),
          ],
        ),
        const SizedBox(height: OrbitSpacing.sm),
        if (cases.isEmpty)
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.xl),
            alignment: Alignment.center,
            child: const Text('No cases staged in docket.', style: TextStyle(fontSize: 12, color: OrbitColors.textMuted)),
          )
        else
          Expanded(
            child: ListView.separated(
              itemCount: cases.length,
              separatorBuilder: (_, _) => const SizedBox(height: 6),
              itemBuilder: (context, index) {
                final item = cases[index];
                final seqNumber = item.agendaSequence ?? (index + 1);

                return Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: OrbitColors.surface,
                    borderRadius: OrbitSpacing.borderRadiusSm,
                    border: Border.all(color: OrbitColors.border),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isDesktop = constraints.maxWidth >= 800;

                      final seqWidget = Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                          borderRadius: OrbitSpacing.borderRadiusSm,
                        ),
                        child: Text(
                          '#$seqNumber',
                          style: const TextStyle(fontWeight: FontWeight.w900, color: OrbitColors.blueHorizon, fontSize: 11),
                        ),
                      );

                      final candidateWidget = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                item.candidateName,
                                style: OrbitTypography.bodySmall(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(width: 6),
                              OrbitBadge(label: item.applicationType, variant: OrbitBadgeVariant.secondary),
                              const SizedBox(width: 4),
                              OrbitBadge(label: item.programmeShortForm, variant: OrbitBadgeVariant.primary),
                              if (item.isRepeatExam) ...[
                                const SizedBox(width: 4),
                                OrbitBadge(label: item.repeatExamIndicator, variant: OrbitBadgeVariant.warning),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.candidateId} • Intake: ${item.formattedIntake} • ${item.faculty} • Ref: ${item.orbitCaseRef}',
                            style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted),
                          ),
                        ],
                      );

                      final isDecided = item.pgcOutcome != PgcDeliberationOutcome.pending;
                      final statusWidget = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          OrbitBadge(
                            label: isDecided
                                ? item.pgcOutcome.label
                                : 'Menunggu Keputusan PGC',
                            variant: item.pgcOutcome == PgcDeliberationOutcome.diperakukan
                                ? OrbitBadgeVariant.success
                                : (item.pgcOutcome == PgcDeliberationOutcome.diperakukanDenganPindaan
                                    ? OrbitBadgeVariant.info
                                    : (item.pgcOutcome == PgcDeliberationOutcome.ditangguhkan
                                        ? OrbitBadgeVariant.warning
                                        : (item.pgcOutcome == PgcDeliberationOutcome.tidakDiperakukan
                                            ? OrbitBadgeVariant.critical
                                            : OrbitBadgeVariant.secondary))),
                          ),
                          const SizedBox(height: 2),
                          Text('Owner: ${item.currentOwner}', style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted)),
                        ],
                      );

                      final actionButtons = Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () {
                              PresentationWindowService.openPresentationWindow(
                                context,
                                type: 'paper',
                                documentId: item.id,
                                version: item.paper.version,
                                cycleCode: item.assignedCycleCode,
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              backgroundColor: OrbitColors.blueHorizon,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.tv_rounded, size: 13),
                            label: const Text('Present Case', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              CommitteePaperPreviewModal.show(
                                context,
                                governanceCase: item,
                                viewModel: widget.viewModel,
                                onFinalisePaper: (caseId) {
                                  widget.viewModel.finalisePaper(caseId, 'Secretariat Officer');
                                },
                              );
                            },
                            style: TextButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: OrbitColors.blueHorizon),
                            icon: const Icon(Icons.preview_rounded, size: 13),
                            label: const Text('Preview Paper', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      );

                      if (isDesktop) {
                        return Row(
                          children: [
                            seqWidget,
                            const SizedBox(width: 8),
                            Expanded(flex: 4, child: candidateWidget),
                            Expanded(flex: 2, child: statusWidget),
                            actionButtons,
                          ],
                        );
                      } else {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                seqWidget,
                                const SizedBox(width: 8),
                                Expanded(child: candidateWidget),
                              ],
                            ),
                            const SizedBox(height: 6),
                            statusWidget,
                            const SizedBox(height: 6),
                            actionButtons,
                          ],
                        );
                      }
                    },
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  // --- SECTION 3: EVIDENCE REGISTER TAB ---
  Widget _buildEvidenceRegisterTab(BuildContext context, List<SupportingEvidenceItem> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('External Academic CV Supporting Evidence Register', style: OrbitTypography.bodySmall(fontWeight: FontWeight.w800)),
                const Text(
                  'Tracks readiness of external academic CVs required for MJPAU submission. All CVs are versioned and hyperlinked.',
                  style: TextStyle(fontSize: 10.5, color: OrbitColors.textSecondary),
                ),
              ],
            ),
            OrbitBadge(label: '${items.length} Registered', variant: OrbitBadgeVariant.success),
          ],
        ),
        const SizedBox(height: OrbitSpacing.sm),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: OrbitSpacing.borderRadiusSm,
              border: Border.all(color: OrbitColors.border),
            ),
            child: ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0xFFE2E8F0)),
              itemBuilder: (context, idx) {
                final item = items[idx];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 24,
                        alignment: Alignment.center,
                        child: Text('${idx + 1}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.academicName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5)),
                            Text('${item.role} • ${item.institution}', style: const TextStyle(fontSize: 10.5, color: OrbitColors.textSecondary)),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Calon: ${item.candidateName}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                            Text('Kategori: ${item.agendaCategory}', style: const TextStyle(fontSize: 10, color: OrbitColors.textMuted)),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 4,
                          children: [
                            const Icon(Icons.link_rounded, size: 12, color: OrbitColors.blueHorizon),
                            Text(
                              item.cvVersion,
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon, decoration: TextDecoration.underline),
                            ),
                          ],
                        ),
                      ),
                      OrbitBadge(label: item.accessStatus, variant: OrbitBadgeVariant.success),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
