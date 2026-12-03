import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../config/institution_config.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../models/governance_models.dart';
import '../../models/master_committee_paper.dart';
import '../../view_models/governance_view_model.dart';
import '../../../supervision/views/widgets/assessor_cv_viewer_modal.dart';
import '../widgets/master_paper_table_templates.dart';

/// Helper model to represent deduplicated academic profiles for CV modals and presentation buttons
class _AcademicCvProfileItem {
  final String name;
  final String role;
  final String institution;
  final String expertise;
  final String cvUrl;
  final String cvVersion;
  final bool isExternal;
  final int supervisionLoad;

  const _AcademicCvProfileItem({
    required this.name,
    required this.role,
    required this.institution,
    required this.expertise,
    required this.cvUrl,
    this.cvVersion = 'CV V01',
    required this.isExternal,
    this.supervisionLoad = 1,
  });
}

/// Clean, meeting-friendly standalone Presentation View for committee papers, master agendas, and meeting records.
/// 
/// Designed specifically for secondary monitor presentation during Google Meet sessions:
/// - Includes OUM / ORBIT institutional identity and formal paper layout
/// - Displays locked version snapshots (e.g. V02) and newer-version indicators
/// - Excludes internal sidebar, manager workload, private task assignments, and secretarial decision editing
/// - Strictly read-only by default with section quick-jump, zoom controls, and fullscreen presentation
class OrbitPresentationView extends StatefulWidget {
  const OrbitPresentationView({
    super.key,
    required this.viewModel,
    this.documentType = 'paper',
    this.documentId,
    this.version,
    this.cycleCode,
    this.faculty,
    this.isAdmin,
    this.onClose,
  });

  final GovernanceViewModel viewModel;
  final String documentType;
  final String? documentId;
  final String? version;
  final String? cycleCode;
  final String? faculty;
  final bool? isAdmin;
  final VoidCallback? onClose;

  @override
  State<OrbitPresentationView> createState() => _OrbitPresentationViewState();
}

class _OrbitPresentationViewState extends State<OrbitPresentationView> {
  bool get _isAdmin {
    if (widget.isAdmin != null) return widget.isAdmin!;
    final profile = InstitutionConfig.activeProfile;
    if (profile.isProgrammeDirector || profile.isAcademic || profile.isSupervisor || profile.isCandidate) {
      return false;
    }
    return (profile.isManager || profile.isOfficer || profile.id == 'manager');
  }
  String _getFacultyDeanName(GovernanceCase c) {
    if (OrbitFaculty.matches(c.faculty, 'FoE')) {
      return 'Assoc. Prof. Dr. Mahani binti Abdul Malik (Dean & PGC Chair)';
    }
    if (OrbitFaculty.matches(c.faculty, 'FBM')) {
      return 'Assoc. Prof. Dr. Zahir bin Osman (Dean & PGC Chair)';
    }
    if (OrbitFaculty.matches(c.faculty, 'FTAS')) {
      return 'Assoc. Prof. Dr. Raziana binti Che Aziz (Dean & PGC Chair)';
    }
    if (OrbitFaculty.matches(c.faculty, 'FSSH')) {
      return 'Assoc. Prof. Dr. Hamidah binti Mat (Dean & PGC Chair)';
    }
    if (OrbitFaculty.matches(c.faculty, 'FCA')) {
      return 'Prof. Dr. Nantha Kumar A/L Subramaniam (Dean & PGC Chair)';
    }
    return 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)';
  }

  final ScrollController _scrollController = ScrollController();
  final GlobalKey _secSummaryKey = GlobalKey();
  final GlobalKey _secDecisionKey = GlobalKey();
  final GlobalKey _sec1Key = GlobalKey();
  final GlobalKey _sec2Key = GlobalKey();
  final GlobalKey _secAbstractKey = GlobalKey();
  final GlobalKey _sec3Key = GlobalKey();
  final GlobalKey _sec4Key = GlobalKey();
  final GlobalKey _sec5Key = GlobalKey();
  final GlobalKey _sec6Key = GlobalKey();

  final Map<String, GlobalKey> _masterSectionKeys = {};
  final GlobalKey _masterMainPaperKey = GlobalKey();

  double _contentScale = 1.0;
  double _masterAgendaScrollOffset = 0.0;
  late String _currentDocType;
  late String? _currentDocId;

  @override
  void initState() {
    super.initState();
    _currentDocType = widget.documentType;
    _currentDocId = widget.documentId;
  }

  @override
  void didUpdateWidget(covariant OrbitPresentationView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.documentId != widget.documentId ||
        oldWidget.documentType != widget.documentType ||
        oldWidget.faculty != widget.faculty ||
        oldWidget.cycleCode != widget.cycleCode) {
      setState(() {
        _currentDocType = widget.documentType;
        _currentDocId = widget.documentId;
      });
    }
  }

  void _scrollToKey(GlobalKey key) {
    final context = key.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _adjustZoom(double delta) {
    setState(() {
      _contentScale = (_contentScale + delta).clamp(0.6, 1.6);
    });
  }

  void _resetZoom() {
    setState(() {
      _contentScale = 1.0;
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        const config = InstitutionConfig.current;
        final isMasterAgenda = _currentDocType == 'master_agenda';

        if (isMasterAgenda) {
          String? targetFaculty = (widget.faculty != null && widget.faculty!.isNotEmpty && widget.faculty != 'All')
              ? widget.faculty
              : (widget.viewModel.selectedFaculty != null && widget.viewModel.selectedFaculty != 'All'
                  ? widget.viewModel.selectedFaculty
                  : null);
          if (targetFaculty == null && _currentDocId != null) {
            final docUpper = _currentDocId!.toUpperCase();
            if (docUpper.contains('FTAS') || docUpper.contains('TECHNOLOGY')) {
              targetFaculty = 'Faculty of Technology and Applied Sciences (FTAS)';
            } else if (docUpper.contains('FBM') || docUpper.contains('BUSINESS')) {
              targetFaculty = 'Faculty of Business and Management (FBM)';
            } else if (docUpper.contains('FOE') || docUpper.contains('EDUCATION')) {
              targetFaculty = 'Faculty of Education (FoE)';
            } else if (docUpper.contains('FSSH') || docUpper.contains('SOCIAL')) {
              targetFaculty = 'Faculty of Social Sciences and Humanities (FSSH)';
            } else if (docUpper.contains('FCA') || docUpper.contains('COMPUTING')) {
              targetFaculty = 'Faculty of Computing and Analytics (FCA)';
            }
          }

          final pgcPaper = widget.viewModel.getMasterPaper(
            CommitteeType.pgc,
            cycleCode: widget.cycleCode,
            faculty: targetFaculty,
          );
          final mjpauPaper = widget.viewModel.getMasterPaper(
            CommitteeType.mjpau,
            cycleCode: widget.cycleCode,
            faculty: targetFaculty,
          );
          final MasterCommitteePaper masterPaper = _currentDocId != null
              ? ((mjpauPaper.id == _currentDocId || mjpauPaper.cycleCode == _currentDocId)
                  ? mjpauPaper
                  : pgcPaper)
              : pgcPaper;

          for (final sec in masterPaper.sections) {
            _masterSectionKeys.putIfAbsent(sec.id, () => GlobalKey());
          }

          return Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),
        body: Column(
          children: [
            _buildMasterPresentationHeader(config, masterPaper),
            _buildMasterPresentationToolbar(masterPaper),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final availableWidth = constraints.maxWidth;
                  final isWideScreen = availableWidth >= 1280;
                  final targetContentWidth = isWideScreen
                      ? (availableWidth * 0.94).clamp(1180.0, 2400.0)
                      : (availableWidth - 32).clamp(600.0, 1040.0);

                  return SingleChildScrollView(
                    controller: _scrollController,
                    padding: EdgeInsets.symmetric(
                      horizontal: isWideScreen ? 20 : 16,
                      vertical: 20,
                    ),
                    child: Center(
                      child: Transform.scale(
                        scale: _contentScale,
                        alignment: Alignment.topCenter,
                        child: Container(
                          width: targetContentWidth,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: OrbitSpacing.borderRadiusLg,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 20,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          padding: EdgeInsets.all(isWideScreen ? 28 : 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                key: _masterMainPaperKey,
                                child: _buildMasterPaperHeaderAndNarrative(masterPaper),
                              ),
                              const SizedBox(height: OrbitSpacing.xl),
                              const Divider(thickness: 2, color: Color(0xFF0F172A)),
                              const SizedBox(height: OrbitSpacing.lg),
                              ...masterPaper.sections.where((s) => s.caseCount > 0).map((sec) {
                                final secKey = _masterSectionKeys[sec.id] ?? GlobalKey();
                                return Container(
                                  key: secKey,
                                  margin: const EdgeInsets.only(bottom: OrbitSpacing.xl),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                const Text(
                                                  'LAMPIRAN 1',
                                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: OrbitColors.blueHorizon),
                                                ),
                                                Text(
                                                  sec.title,
                                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                                                ),
                                              ],
                                            ),
                                          ),
                                          OrbitBadge(
                                            label: '${sec.caseCount} Permohonan',
                                            variant: OrbitBadgeVariant.secondary,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: OrbitSpacing.sm),
                                      MasterPaperTableTemplates(
                                        section: sec,
                                        isPrintMode: false,
                                        onOpenCasePresentation: (c) {
                                          setState(() {
                                            if (_scrollController.hasClients) {
                                              _masterAgendaScrollOffset = _scrollController.offset;
                                            }
                                            _currentDocType = 'paper';
                                            _currentDocId = c.id;
                                          });
                                          WidgetsBinding.instance.addPostFrameCallback((_) {
                                            if (_scrollController.hasClients) {
                                              _scrollController.jumpTo(0.0);
                                            }
                                          });
                                        },
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    }

    // Find the requested governance case with fallback lookup
    final docId = _currentDocId ?? widget.documentId;
    final governanceCase = widget.viewModel.cases.firstWhere(
      (c) =>
          c.id == docId ||
          c.candidateId == docId ||
          c.orbitCaseRef == docId ||
          c.candidateName.toLowerCase() == docId?.toLowerCase() ||
          c.paper.caseId == docId,
      orElse: () => widget.viewModel.cases.firstWhere(
        (c) => c.assignedCycleCode == 'PGC Cycle 09/2026',
        orElse: () => widget.viewModel.cases.first,
      ),
    );

    final paper = governanceCase.paper;

    // Check if newer version is available
    final hasNewerVersion = widget.version != null &&
        widget.version != paper.version &&
        paper.isLocked;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9), // High-readability neutral slate
      body: Column(
        children: [
          // 1. TOP PRESENTATION BAR (Institutional Branding & Presentation Indicator)
          _buildPresentationHeader(governanceCase, paper),

          // 2. PRESENTATION CONTROL TOOLBAR (Section Quick Navigation, Zoom, Fullscreen)
          _buildPresentationToolbar(),

          // 2b. PRE-READ VIEW ONLY BANNER (For pre-meeting review)
          if (governanceCase.paper.isPreReadPublished)
            Container(
              color: const Color(0xFFEFF6FF),
              padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg, vertical: 8),
              child: Row(
                children: const [
                  Icon(Icons.menu_book_rounded, size: 16, color: OrbitColors.blueHorizon),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'PGC PRE-READ • VIEW ONLY — Published for committee review prior to formal meeting. Authoritative decisions are captured during live presentation.',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon),
                    ),
                  ),
                  OrbitBadge(
                    label: 'Pre-Read Mode',
                    variant: OrbitBadgeVariant.info,
                  ),
                ],
              ),
            ),

          // 3. OPTIONAL NEWER VERSION ALERT BANNER (Non-intrusive snapshot notification)
          if (hasNewerVersion)
            Container(
              color: OrbitColors.infoLight,
              padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg, vertical: 6),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 16, color: OrbitColors.blueHorizon),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Presenting locked snapshot ${widget.version}. A newer formal version (${paper.version}) exists in the primary workspace.',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: OrbitColors.blueHorizon),
                    ),
                  ),
                ],
              ),
            ),

          // 4. MAIN PRESENTATION CONTENT AREA (Fluid Responsive Layout)
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final availableWidth = constraints.maxWidth;
                final isWideScreen = availableWidth >= 1280;
                final targetContentWidth = isWideScreen
                    ? (availableWidth * 0.94).clamp(1180.0, 2400.0)
                    : (availableWidth - 32).clamp(600.0, 1040.0);

                return SingleChildScrollView(
                  controller: _scrollController,
                  padding: EdgeInsets.symmetric(
                    horizontal: isWideScreen ? 20 : 16,
                    vertical: 20,
                  ),
                  child: Center(
                    child: Transform.scale(
                      scale: _contentScale,
                      alignment: Alignment.topCenter,
                      child: Container(
                        width: targetContentWidth,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: OrbitSpacing.borderRadiusLg,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 20,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        padding: EdgeInsets.all(isWideScreen ? 28 : 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Official Institutional Paper Header
                            _buildOfficialPaperBanner(config, governanceCase, paper),

                            const SizedBox(height: 20),

                            // PRIORITY 1: Case Executive Summary Card
                            Container(
                              key: _secSummaryKey,
                              child: _buildCaseExecutiveSummaryCard(governanceCase, paper, config),
                            ),

                            const SizedBox(height: 16),

                            // PRIORITY 2: Conflict of Interest (COI) Detector & Recusal Banner
                            _buildCoiSection(governanceCase, paper),

                            const SizedBox(height: 16),

                            // PRIORITY 3: Committee-Visible PGC Decision & Deliberation Panel
                            Container(
                              key: _secDecisionKey,
                              child: _buildPgcLiveDecisionPanel(governanceCase, paper),
                            ),

                            // PRIORITY 4: Optional Call for Vote Interface
                            if (governanceCase.pgcVoteTally?.isVotingActive == true) ...[
                              const SizedBox(height: 16),
                              _buildVotingTallyPanel(governanceCase, paper),
                            ],

                            const SizedBox(height: 28),
                            const Divider(thickness: 2, color: Color(0xFF0F172A)),
                            const SizedBox(height: 16),
                            const Text(
                              'SUPPORTING EVIDENCE & DETAILED AUDIT CHECKPOINTS',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 0.8, color: OrbitColors.textMuted),
                            ),
                            const SizedBox(height: 14),

                            if (isWideScreen) ...[
                              // Row 1: Candidate + Supervisory Team
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 5,
                                    child: Column(
                                      children: [
                                        Container(key: _sec1Key, child: _buildSection1Candidate(governanceCase)),
                                        const SizedBox(height: 16),
                                        Container(key: _sec2Key, child: _buildSection2Title(governanceCase, paper)),
                                        const SizedBox(height: 16),
                                        Container(key: _secAbstractKey, child: _buildSectionAbstract(governanceCase, paper)),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    flex: 6,
                                    child: Column(
                                      children: [
                                        Container(key: _sec3Key, child: _buildSection3Supervisors(governanceCase, paper)),
                                        if (paper.examinerNominees.isNotEmpty || paper.assessorProposalPool.isNotEmpty) ...[
                                          const SizedBox(height: 16),
                                          _buildExaminersSection(governanceCase, paper),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 16),

                              // Row 2: Academic Justification + Verification Checkpoints
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 5,
                                    child: Container(key: _sec4Key, child: _buildSection4Academic(paper)),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    flex: 6,
                                    child: Container(key: _sec5Key, child: _buildSection5Verification(governanceCase)),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 16),

                              // Row 3: Locked Snapshot Sign-off (Full Width)
                              Container(key: _sec6Key, child: _buildSection6LockedSnapshot(paper)),
                            ] else ...[
                              // Single-column Stack for standard / compact screens
                              Container(key: _sec1Key, child: _buildSection1Candidate(governanceCase)),
                              const SizedBox(height: 16),
                              Container(key: _sec2Key, child: _buildSection2Title(governanceCase, paper)),
                              const SizedBox(height: 16),
                              Container(key: _secAbstractKey, child: _buildSectionAbstract(governanceCase, paper)),
                              const SizedBox(height: 16),
                              Container(key: _sec3Key, child: _buildSection3Supervisors(governanceCase, paper)),
                              if (paper.examinerNominees.isNotEmpty || paper.assessorProposalPool.isNotEmpty) ...[
                                const SizedBox(height: 16),
                                _buildExaminersSection(governanceCase, paper),
                              ],
                              const SizedBox(height: 16),
                              Container(key: _sec4Key, child: _buildSection4Academic(paper)),
                              const SizedBox(height: 16),
                              Container(key: _sec5Key, child: _buildSection5Verification(governanceCase)),
                              const SizedBox(height: 16),
                              Container(key: _sec6Key, child: _buildSection6LockedSnapshot(paper)),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
      },
    );
  }

  // --- MASTER PRESENTATION HEADER & TOOLBAR ---

  Widget _buildMasterPresentationHeader(InstitutionConfig config, MasterCommitteePaper paper) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg, vertical: OrbitSpacing.sm + 2),
      decoration: const BoxDecoration(
        color: Color(0xFF0F172A),
        border: Border(bottom: BorderSide(color: Color(0xFF334155), width: 1)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: OrbitColors.blueHorizon,
              borderRadius: OrbitSpacing.borderRadiusSm,
            ),
            child: Text(
              config.institutionShortName,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 0.5),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${config.platformName} • ${paper.committee.shortLabel} Master Agenda Presentation',
                  style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${paper.paperReference} • ${paper.cycleCode} • Meeting Date: ${paper.meetingDate}',
                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: OrbitColors.tealIlluminate.withValues(alpha: 0.15),
              borderRadius: OrbitSpacing.borderRadiusSm,
              border: Border.all(color: OrbitColors.tealIlluminate.withValues(alpha: 0.4)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.screen_share_rounded, size: 14, color: OrbitColors.tealIlluminate),
                SizedBox(width: 6),
                Text(
                  'PGC MASTER AGENDA',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: OrbitColors.tealIlluminate,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          OrbitBadge(
            label: paper.isLocked ? '${paper.version} Finalised Snapshot' : '${paper.version} Working Draft',
            variant: paper.isLocked ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
          ),
          if (widget.onClose != null) ...[
            const SizedBox(width: 12),
            ElevatedButton.icon(
              icon: const Icon(Icons.close_rounded, size: 14),
              label: const Text('Close Presentation Session'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.15),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
              ),
              onPressed: widget.onClose,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMasterPresentationToolbar(MasterCommitteePaper paper) {
    final isPgcClosed = widget.viewModel.getMasterPaper(CommitteeType.pgc).isLocked;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 1550;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.md, vertical: 7),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: OrbitColors.border, width: 1)),
          ),
          child: Row(
            children: [
              // LEFT / FLEXIBLE: JUMP TO navigation controls (Yields and scrolls horizontally)
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      const Text('JUMP TO: ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: OrbitColors.textMuted)),
                      const SizedBox(width: 8),
                      _buildQuickJumpBtn('Main Paper', () => _scrollToKey(_masterMainPaperKey)),
                      ...paper.sections.where((s) => s.caseCount > 0).map((sec) {
                        final key = _masterSectionKeys[sec.id] ?? GlobalKey();
                        return _buildQuickJumpBtn(
                          '${sec.type.presentationAgendaTitle.toUpperCase()} (${sec.caseCount})',
                          () => _scrollToKey(key),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // RIGHT / FIXED: Deliberation Progress + Tutup Deliberasi PGC + Zoom Controls (Always 100% visible)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildDeliberationProgressPill(compact: isCompact),
                  if (_isAdmin &&
                      !isPgcClosed &&
                      paper.committee == CommitteeType.pgc &&
                      !(widget.cycleCode?.toUpperCase().contains('MJPAU') ?? false) &&
                      !widget.viewModel.isMjpauDecided(faculty: widget.faculty)) ...[
                    const SizedBox(width: 6),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.lock_clock_rounded, size: 14),
                      label: const Text('Close PGC Deliberation'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F172A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                      ),
                      onPressed: () => _showPgcDeliberationClosureDialog(context),
                    ),
                  ],
                  const SizedBox(width: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.zoom_out_rounded, size: 17),
                        tooltip: 'Zoom Out',
                        onPressed: () => _adjustZoom(-0.1),
                        visualDensity: VisualDensity.compact,
                      ),
                      InkWell(
                        onTap: _resetZoom,
                        child: Text(
                          '${(_contentScale * 100).toInt()}%',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.zoom_in_rounded, size: 17),
                        tooltip: 'Zoom In',
                        onPressed: () => _adjustZoom(0.1),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMasterPaperHeaderAndNarrative(MasterCommitteePaper paper) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(OrbitSpacing.lg),
          decoration: BoxDecoration(
            color: OrbitColors.surfaceSubdued,
            borderRadius: OrbitSpacing.borderRadiusMd,
            border: Border.all(color: OrbitColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: OrbitColors.blueHorizon,
                  borderRadius: OrbitSpacing.borderRadiusSm,
                ),
                alignment: Alignment.center,
                child: const Text('OUM', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      paper.headerMjpauText,
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 0.5, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      paper.facultyName.toUpperCase(),
                      style: const TextStyle(fontSize: 13.5, color: OrbitColors.textSecondary, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              OrbitBadge(
                label: paper.paperReference,
                variant: OrbitBadgeVariant.primary,
              ),
            ],
          ),
        ),
        const SizedBox(height: OrbitSpacing.xl),
        Center(
          child: Text(
            paper.canonicalPaperTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF0F172A), height: 1.35),
          ),
        ),
        const SizedBox(height: OrbitSpacing.xl),
        const Text('1.0 OBJEKTIF', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
        const SizedBox(height: 6),
        Text(paper.objective, style: const TextStyle(fontSize: 15, height: 1.5, color: Color(0xFF1E293B)), textAlign: TextAlign.justify),
        const SizedBox(height: OrbitSpacing.lg),
        const Text('2.0 KANDUNGAN', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
        const SizedBox(height: 6),
        Text(paper.background, style: const TextStyle(fontSize: 15, height: 1.5, color: Color(0xFF1E293B)), textAlign: TextAlign.justify),
        const SizedBox(height: OrbitSpacing.lg),
        const Text('3.0 PENUTUP', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
        const SizedBox(height: 6),
        Text(paper.conclusion, style: const TextStyle(fontSize: 15, height: 1.5, color: Color(0xFF1E293B)), textAlign: TextAlign.justify),
      ],
    );
  }

  // --- HEADER & TOOLBAR ---

  Widget _buildPresentationHeader(GovernanceCase c, CommitteePaper paper) {
    const config = InstitutionConfig.current;
    final cycleInfo = c.assignedCycleCode?.isNotEmpty == true ? c.assignedCycleCode! : 'PGC Cycle 09/2026';

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 1200;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.md, vertical: OrbitSpacing.sm),
          decoration: const BoxDecoration(
            color: Color(0xFF0F172A),
            border: Border(bottom: BorderSide(color: Color(0xFF334155), width: 1)),
          ),
          child: Row(
            children: [
              // Back button
              InkWell(
                onTap: () {
                  setState(() {
                    _currentDocType = 'master_agenda';
                  });
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (_scrollController.hasClients) {
                      _scrollController.jumpTo(_masterAgendaScrollOffset);
                    }
                  });
                },
                borderRadius: OrbitSpacing.borderRadiusSm,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: OrbitSpacing.borderRadiusSm,
                    border: Border.all(color: Colors.white30),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.arrow_back_ios_new_rounded, size: 13, color: Colors.white),
                      const SizedBox(width: 5),
                      Text(
                        isCompact ? 'PGC Agenda' : 'Back to PGC Agenda',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Logo & Institution Identity
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: OrbitColors.blueHorizon,
                  borderRadius: OrbitSpacing.borderRadiusSm,
                ),
                child: Text(
                  config.institutionShortName,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12.5, letterSpacing: 0.5),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${config.platformName} • PGC Candidate Case Presentation',
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '$cycleInfo • Candidate: ${c.candidateName} (${c.candidateId})',
                      style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11, fontWeight: FontWeight.w500),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Screen-share ready badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: OrbitColors.tealIlluminate.withValues(alpha: 0.15),
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  border: Border.all(color: OrbitColors.tealIlluminate.withValues(alpha: 0.4)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.screen_share_rounded, size: 13, color: OrbitColors.tealIlluminate),
                    SizedBox(width: 5),
                    Text(
                      'PRESENTATION MODE • READ-ONLY',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: OrbitColors.tealIlluminate,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Version Badge (reflects working draft vs locked individual case decision)
              OrbitBadge(
                label: paper.isLocked ? 'Case ${paper.version} — Decision Locked' : '${paper.version} Working Draft',
                variant: paper.isLocked ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDeliberationProgressPill({bool compact = false}) {
    final pgcCases = widget.viewModel.currentPgcCycleCases;
    final totalCases = pgcCases.length;
    final pendingCases = pgcCases.where((c) => c.pgcOutcome == PgcDeliberationOutcome.pending).toList();
    final completedCases = totalCases - pendingCases.length;
    final isPgcClosed = widget.viewModel.getMasterPaper(CommitteeType.pgc).isLocked;

    if (isPgcClosed) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDF4),
          borderRadius: OrbitSpacing.borderRadiusSm,
          border: Border.all(color: const Color(0xFF86EFAC)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_rounded, size: 15, color: Color(0xFF16A34A)),
            SizedBox(width: 5),
            Text(
              'Deliberation Closed (Snapshot Locked)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF15803D)),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: pendingCases.isNotEmpty ? const Color(0xFFFFFBEB) : const Color(0xFFF0FDF4),
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(
          color: pendingCases.isNotEmpty ? const Color(0xFFFCD34D) : const Color(0xFF86EFAC),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            pendingCases.isNotEmpty ? Icons.pending_actions_rounded : Icons.check_circle_rounded,
            size: 15,
            color: pendingCases.isNotEmpty ? const Color(0xFFD97706) : const Color(0xFF16A34A),
          ),
          const SizedBox(width: 5),
          Text(
            compact
                ? 'PGC: $completedCases / $totalCases'
                : 'PGC Progress: $completedCases / $totalCases completed',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: pendingCases.isNotEmpty ? const Color(0xFFB45309) : const Color(0xFF15803D),
            ),
          ),
          if (pendingCases.isNotEmpty && !compact) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: OrbitSpacing.borderRadiusSm,
                border: Border.all(color: const Color(0xFFF59E0B)),
              ),
              child: Text(
                '${pendingCases.length} pending',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF92400E)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPresentationToolbar() {
    final isMjpauContext = (widget.cycleCode?.toUpperCase().contains('MJPAU') ?? false) ||
        widget.viewModel.isMjpauDecided(faculty: widget.faculty);
    final isPgcClosed = widget.viewModel.getMasterPaper(CommitteeType.pgc).isLocked || isMjpauContext;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 1550;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.md, vertical: 7),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: OrbitColors.border, width: 1)),
          ),
          child: Row(
            children: [
              // LEFT / FLEXIBLE: JUMP TO navigation controls (Yields and scrolls horizontally)
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      const Text('JUMP TO: ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: OrbitColors.textMuted)),
                      const SizedBox(width: 8),
                      _buildQuickJumpBtn('Executive Summary', () => _scrollToKey(_secSummaryKey)),
                      _buildQuickJumpBtn('PGC Decision', () => _scrollToKey(_secDecisionKey)),
                      _buildQuickJumpBtn('1. Candidate & Intake', () => _scrollToKey(_sec1Key)),
                      _buildQuickJumpBtn('2. Research Title', () => _scrollToKey(_sec2Key)),
                      _buildQuickJumpBtn('Abstrak Penyelidikan', () => _scrollToKey(_secAbstractKey)),
                      _buildQuickJumpBtn('3. Supervisory Team', () => _scrollToKey(_sec3Key)),
                      _buildQuickJumpBtn('4. Academic Justification', () => _scrollToKey(_sec4Key)),
                      _buildQuickJumpBtn('5. Verification', () => _scrollToKey(_sec5Key)),
                      _buildQuickJumpBtn('6. Locked Sign-off', () => _scrollToKey(_sec6Key)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // RIGHT / FIXED: Deliberation Progress + Tutup Deliberasi PGC + Zoom Controls (Always 100% visible)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildDeliberationProgressPill(compact: isCompact),
                  if (_isAdmin && !isPgcClosed) ...[
                    const SizedBox(width: 6),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.lock_clock_rounded, size: 14),
                      label: const Text('Close PGC Deliberation'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F172A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                      ),
                      onPressed: () => _showPgcDeliberationClosureDialog(context),
                    ),
                  ],
                  const SizedBox(width: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.zoom_out_rounded, size: 17),
                        tooltip: 'Zoom Out',
                        onPressed: () => _adjustZoom(-0.1),
                        visualDensity: VisualDensity.compact,
                      ),
                      InkWell(
                        onTap: _resetZoom,
                        child: Text(
                          '${(_contentScale * 100).toInt()}%',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.zoom_in_rounded, size: 17),
                        tooltip: 'Zoom In',
                        onPressed: () => _adjustZoom(0.1),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuickJumpBtn(String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: OrbitSpacing.borderRadiusSm,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: OrbitColors.surfaceSubdued,
            borderRadius: OrbitSpacing.borderRadiusSm,
            border: Border.all(color: OrbitColors.border),
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon),
          ),
        ),
      ),
    );
  }

  // --- PAPER CONTENT SECTIONS ---

  Widget _buildOfficialPaperBanner(InstitutionConfig config, GovernanceCase c, CommitteePaper paper) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: OrbitColors.blueHorizon,
                  borderRadius: OrbitSpacing.borderRadiusMd,
                ),
                alignment: Alignment.center,
                child: const Text(
                  'OUM',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      config.institutionName.toUpperCase(),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'OUM GRADUATE CENTRE • GOVERNANCE PAPER',
                      style: TextStyle(fontSize: 13, color: OrbitColors.textSecondary, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (c.pgcDecisionStatus != 'Pending Deliberation') ...[
                        OrbitBadge(
                          label: c.pgcDecisionStatus.toUpperCase(),
                          variant: c.pgcDecisionStatus.contains('Endorsed') || c.pgcDecisionStatus.contains('Diperakukan')
                              ? OrbitBadgeVariant.success
                              : OrbitBadgeVariant.warning,
                        ),
                        const SizedBox(width: 6),
                      ],
                      const OrbitBadge(
                        label: 'OFFICIAL COMMITTEE PAPER',
                        variant: OrbitBadgeVariant.primary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Paper Reference: ${c.orbitCaseRef}',
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: OrbitColors.textPrimary),
                  ),
                ],
              ),
            ],
          ),
          const Divider(height: OrbitSpacing.lg, color: OrbitColors.border),
          Text(
            c.canonicalPaperTitle.toUpperCase(),
            style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: OrbitColors.textPrimary),
          ),
          const SizedBox(height: 6),
          Builder(
            builder: (context) {
              final isMjpau = (c.assignedCycleCode?.contains('MJPAU') ?? false) ||
                  (c.proposedCycleCode?.contains('MJPAU') ?? false) ||
                  c.stage == GovernanceStage.readyForMjpau ||
                  c.stage == GovernanceStage.mjpauScheduled;
              final committeeName = isMjpau ? 'University Academic Committee (MJPAU)' : 'Postgraduate Committee (PGC)';

              final cycleLabel = (c.assignedCycleCode != null && c.assignedCycleCode!.trim().isNotEmpty)
                  ? c.assignedCycleCode!
                  : (c.proposedCycleCode != null && c.proposedCycleCode!.trim().isNotEmpty
                      ? c.proposedCycleCode!
                      : (widget.cycleCode != null && widget.cycleCode!.trim().isNotEmpty
                          ? widget.cycleCode!
                          : ''));

              final subtext = cycleLabel.isNotEmpty
                  ? 'Presented to the $committeeName ($cycleLabel) for institutional review and deliberation.'
                  : 'Presented to the $committeeName for institutional review and deliberation.';

              return Text(
                subtext,
                style: const TextStyle(fontSize: 13.5, color: OrbitColors.textSecondary, fontWeight: FontWeight.w500),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSection1Candidate(GovernanceCase c) {
    return _buildSectionCard(
      title: 'SECTION 1: CANDIDATE & PROGRAMME SNAPSHOT',
      icon: Icons.person_outline_rounded,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildField('Full Candidate Name', c.candidateName),
                _buildField('Student Matric / ID', c.candidateId),
                _buildField('Degree Programme', '${c.programme} (${c.programmeShortForm})'),
              ],
            ),
          ),
          const SizedBox(width: OrbitSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildField('Faculty / Department', c.faculty),
                _buildField('Intake / Cohort', 'Intake: ${c.formattedIntake} • ${c.repeatExamIndicator}'),
                _buildField('ORBIT Case Tracking ID', c.orbitCaseRef),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection2Title(GovernanceCase c, CommitteePaper paper) {
    final title = paper.activeTitle;
    final wordCount = paper.wordCount;
    final isCompliant = wordCount <= 16;

    return _buildSectionCard(
      title: 'SECTION 2: RESEARCH TITLE CONTROL & 16-WORD RULE CHECKER',
      icon: Icons.title_rounded,
      headerBadge: OrbitBadge(
        label: '$wordCount / 16 Words ${isCompliant ? '(Compliant)' : '(Exceeds Limit)'}',
        variant: isCompliant ? OrbitBadgeVariant.success : OrbitBadgeVariant.critical,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(OrbitSpacing.md),
            decoration: BoxDecoration(
              color: isCompliant ? OrbitColors.successLight : OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(
                color: isCompliant ? OrbitColors.successBorder : OrbitColors.border,
              ),
            ),
            child: Text(
              '"$title"',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                fontStyle: FontStyle.italic,
                color: OrbitColors.textPrimary,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Row(
            children: [
              Icon(Icons.check_circle_outline_rounded, size: 16, color: OrbitColors.success),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  '16-Word Rule authenticated against institutional postgraduate regulations.',
                  style: TextStyle(fontSize: 13, color: OrbitColors.textSecondary, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionAbstract(GovernanceCase c, CommitteePaper paper) {
    final rawAbstract = (paper.researchAbstract != null && paper.researchAbstract!.trim().isNotEmpty)
        ? paper.researchAbstract!.trim()
        : (c.candidateName.toLowerCase().contains('ahmad razak') || c.candidateId.contains('8819'))
            ? 'This doctoral study examines the relationship between transformational school leadership, teacher digital pedagogical competencies, and student achievement within smart classroom ecosystems in Malaysian public secondary schools. An explanatory sequential mixed-methods design evaluates leadership practices that foster digital instructional adoption.'
            : (paper.approvedResearchTitle.isNotEmpty
                ? 'This postgraduate research study investigates the core conceptual framework, methodology, and empirical evaluation of ${paper.approvedResearchTitle}. The investigation incorporates rigorous theoretical foundations and multi-phase empirical data collection aligned with OUM postgraduate guidelines.'
                : 'This research investigation addresses key pedagogical and empirical frameworks aligned with institutional postgraduate standards.');

    final wordCount = rawAbstract.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;

    return _buildSectionCard(
      title: 'SECTION: RESEARCH ABSTRACT / ABSTRAK PENYELIDIKAN',
      icon: Icons.article_outlined,
      headerBadge: OrbitBadge(
        label: '$wordCount Words • Verified Proposal',
        variant: OrbitBadgeVariant.info,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(OrbitSpacing.md),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: Text(
              rawAbstract,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                color: OrbitColors.textPrimary,
                height: 1.55,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.verified_outlined, size: 16, color: OrbitColors.tealIlluminate),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Authenticated from Candidate Submitted Manuscript (Chapters 1–3 Body of Proposal).',
                  style: TextStyle(fontSize: 12.5, color: OrbitColors.textSecondary, fontWeight: FontWeight.w600),
                ),
              ),
              InkWell(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: rawAbstract));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Teks abstrak disalin ke papan keratan.'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
                borderRadius: OrbitSpacing.borderRadiusSm,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: OrbitColors.surfaceSubdued,
                    borderRadius: OrbitSpacing.borderRadiusSm,
                    border: Border.all(color: OrbitColors.border),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.copy_rounded, size: 13, color: OrbitColors.blueHorizon),
                      SizedBox(width: 4),
                      Text(
                        'Salin Abstrak',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSection3Supervisors(GovernanceCase c, CommitteePaper paper) {
    final hasAddedCoSup = paper.hasPgcAddedSupervisor || paper.originalSupervisors != null;
    final isPgr = c.applicationType.contains('PGR01') || c.applicationType.contains('PGR02');
    final canModifySup = _isAdmin && !c.isPgcDecisionLocked && (isPgr || paper.supervisors.length < 2);

    return _buildSectionCard(
      title: 'SECTION 3: SUPERVISORY TEAM & CAPACITY VERIFICATION',
      icon: Icons.supervisor_account_outlined,
      headerBadge: canModifySup
          ? Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                ElevatedButton.icon(
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 14),
                  label: const Text('+ Tambah / Ganti Penyelia Utama'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E3A8A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                  ),
                  onPressed: () => _showAddCoSupervisorDialog(context, c, isMain: true),
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 14),
                  label: const Text('+ Tambah Penyelia Bersama'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.blueHorizon,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                  ),
                  onPressed: () => _showAddCoSupervisorDialog(context, c, isMain: false),
                ),
              ],
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasAddedCoSup) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: OrbitSpacing.borderRadiusSm,
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.info_rounded, size: 16, color: OrbitColors.blueHorizon),
                      SizedBox(width: 6),
                      Text(
                        'PERBEZAAN CADANGAN ASAL CALON DENGAN PERAKUAN PGC',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Color(0xFF1E40AF), letterSpacing: 0.3),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '• Cadangan Asal Calon: ${paper.candidateProposedSupervisors.asMap().entries.map((e) => '${e.value.name} (${paper.resolveSupervisorMalayRoleTitleCase(e.value, e.key)})').join(', ')}',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF1E3A8A)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '• Syor Keputusan PGC: ${paper.supervisors.asMap().entries.map((e) => '${e.value.name} (${paper.resolveSupervisorMalayRoleTitleCase(e.value, e.key)})').join(', ')}',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF1E3A8A)),
                  ),
                  if (paper.pgcAdditionJustification != null && paper.pgcAdditionJustification!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      '• Justifikasi Penambahan / Pengguguran PGC: "${paper.pgcAdditionJustification}"',
                      style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Color(0xFF1D4ED8)),
                    ),
                  ],
                ],
              ),
            ),
          ],
          ...paper.supervisors.asMap().entries.map((entry) {
            final sup = entry.value;
            final isMain = paper.isSupervisorMain(sup, entry.key);
            final totalLoad = sup.mainSupervisionCount + sup.coSupervisionCount;
            final roleDisplay = paper.resolveSupervisorRole(sup, entry.key);
            final isPgcAdded = sup.appointmentSource == 'PENAMBAHAN PGC' ||
                (paper.originalSupervisors != null && !paper.originalSupervisors!.any((o) => o.name == sup.name));

            return _buildAcademicCard(
              context: context,
              name: sup.name,
              role: roleDisplay,
              roleBadge: roleDisplay,
              isMain: isMain,
              isExternal: sup.isExternal,
              institution: sup.affiliationDisplay,
              expertise: sup.expertise,
              supervisionLoad: totalLoad,
              coiStatus: sup.coiStatus,
              cvVersion: sup.cvVersion,
              cvUrl: sup.cvUrl,
              isCvVerified: true,
              verifiedBy: 'Encik Hafiz bin Yusof (Secretariat)',
              verifiedDate: '25 Sep 2026',
              provenanceBadge: isPgcAdded
                  ? const OrbitBadge(label: 'PENAMBAHAN PGC', variant: OrbitBadgeVariant.info)
                  : const OrbitBadge(label: 'CADANGAN ASAL CALON', variant: OrbitBadgeVariant.secondary),
              canRemove: _isAdmin && !c.isPgcDecisionLocked && isPgr,
              onRemove: () => _showRemoveSupervisorDialog(context, c, sup),
              removeActionLabel: 'Gugurkan Penyelia Ini',
            );
          }),
          if (canModifySup) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                    label: const Text('+ Tambah / Ganti Penyelia Utama (Syor PGC)'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1E3A8A),
                      side: const BorderSide(color: Color(0xFF1E3A8A), width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                    onPressed: () => _showAddCoSupervisorDialog(context, c, isMain: true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                    label: const Text('+ Tambah Penyelia Bersama (Syor PGC)'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: OrbitColors.blueHorizon,
                      side: const BorderSide(color: OrbitColors.blueHorizon, width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                    onPressed: () => _showAddCoSupervisorDialog(context, c, isMain: false),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildExaminersSection(GovernanceCase c, CommitteePaper paper) {
    final isPd = c.applicationType == 'PGR12-1' || paper.applicationType.contains('Proposal Defence');

    if (isPd) {
      final pool = paper.proposedExternalAssessors;
      final internalAssessors = paper.pdInternalAssessor != null ? [paper.pdInternalAssessor!] : <ExaminerNominee>[];

      final progUpper = c.programme.toUpperCase();
      final progShortUpper = c.programmeShortForm.toUpperCase();
      final isPhd = progUpper.contains('PHD') ||
          progUpper.contains('DOCTOR OF PHILOSOPHY') ||
          progShortUpper.contains('PHD');

      final endorsed = pool.where((n) => n.nominationStatus == 'DIPERAKUKAN PGC').toList();
      final penilai2Nominee = pool.where(
        (n) => n.nominationStatus == 'DIPERAKUKAN PGC' &&
              (n.role.contains('Penilai 2') || n.role.contains('Penilai Luar 1')),
      ).firstOrNull ?? endorsed.firstOrNull;
      final penilai3Nominee = pool.where(
        (n) => n.nominationStatus == 'DIPERAKUKAN PGC' &&
              (n.role.contains('Penilai 3') || n.role.contains('Penilai Luar 2')) &&
              n.name != penilai2Nominee?.name,
      ).firstOrNull ?? (endorsed.where((n) => n.name != penilai2Nominee?.name).firstOrNull);

      return _buildSectionCard(
        title: 'PANEL PENILAI PROPOSAL DEFENCE & KOLAM CADANGAN PENILAI LUAR',
        icon: Icons.gavel_outlined,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: OrbitSpacing.borderRadiusSm,
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.inventory_2_outlined, size: 16, color: Color(0xFF16A34A)),
                      SizedBox(width: 6),
                      Text(
                        'KOLAM CADANGAN PENILAI LUAR OLEH PENYELIA UTAMA',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Color(0xFF15803D), letterSpacing: 0.3),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isPhd
                        ? 'Program PhD memerlukan 2 Penilai Luar (Penilai 2 & Penilai 3). Penyelia Utama telah mengemukakan ${pool.length} calon Penilai Luar untuk dipilih dan diperakukan oleh PGC:'
                        : 'Penyelia Utama telah mengemukakan ${pool.length} calon Penilai Luar untuk dinilai dan diperakukan oleh PGC mengikut syarat program:',
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF166534), fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            if (isPhd && penilai2Nominee != null && penilai3Nominee != null) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: OrbitSpacing.borderRadiusMd,
                  border: Border.all(color: const Color(0xFF93C5FD), width: 1.5),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.swap_horiz_rounded, size: 24, color: Color(0xFF1D4ED8)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'SUSUNAN PENILAI LUAR PHD DIPERAKUKAN PGC:',
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5, color: Color(0xFF1E40AF), letterSpacing: 0.5),
                          ),
                          const SizedBox(height: 3),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Penilai 2: ${penilai2Nominee.name}',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF1E3A8A)),
                              ),
                              const Text('⇄', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF2563EB))),
                              Text(
                                'Penilai 3: ${penilai3Nominee.name}',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF15803D)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (_isAdmin && !c.isPgcDecisionLocked) ...[
                      ElevatedButton.icon(
                        icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                        label: const Text('⇄ Tukar Kedudukan (Swap Penilai 2 ⇄ 3)'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                        ),
                        onPressed: () {
                          widget.viewModel.swapPgcPhdAssessors(
                            caseId: c.id,
                            recordedBy: _getFacultyDeanName(c),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Kedudukan Penilai Luar PhD ditukar: ${penilai3Nominee.name} (Penilai 2) ⇄ ${penilai2Nominee.name} (Penilai 3)'),
                              backgroundColor: OrbitColors.info,
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const Text(
              'CALON-CALON PENILAI LUAR (CADANGAN PENYELIA):',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Color(0xFF0F172A), letterSpacing: 0.3),
            ),
            const SizedBox(height: 8),
            ...pool.asMap().entries.map((entry) {
              final idx = entry.key + 1;
              final nominee = entry.value;
              final isEndorsed = nominee.nominationStatus == 'DIPERAKUKAN PGC';
              final isSlot2 = isEndorsed &&
                  (nominee.role.contains('Penilai 2') ||
                   nominee.role.contains('Penilai Luar 1') ||
                   (!nominee.role.contains('Penilai 3') && !nominee.role.contains('Penilai Luar 2') && penilai2Nominee?.name == nominee.name));

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isEndorsed ? const Color(0xFFF8FAFC) : const Color(0xFFFAFAFA),
                  borderRadius: OrbitSpacing.borderRadiusMd,
                  border: Border.all(
                    color: isEndorsed ? const Color(0xFF16A34A) : const Color(0xFFCBD5E1),
                    width: isEndorsed ? 1.8 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Calon $idx: ${nominee.name}',
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF0F172A)),
                              ),
                              OrbitBadge(
                                label: isPhd
                                    ? (isEndorsed
                                        ? (isSlot2 ? 'PENILAI 2 (DIPERAKUKAN PGC)' : 'PENILAI 3 (DIPERAKUKAN PGC)')
                                        : 'DICADANGKAN OLEH PENYELIA')
                                    : (isEndorsed ? 'DIPERAKUKAN PGC' : 'DICADANGKAN OLEH PENYELIA'),
                                variant: isEndorsed ? OrbitBadgeVariant.success : OrbitBadgeVariant.secondary,
                              ),
                              const OrbitBadge(
                                label: 'PENILAI LUAR',
                                variant: OrbitBadgeVariant.warning,
                              ),
                              const OrbitBadge(
                                label: 'COI Cleared',
                                variant: OrbitBadgeVariant.success,
                              ),
                            ],
                          ),
                        ),
                        if (_isAdmin && !c.isPgcDecisionLocked) ...[
                          if (isPhd) ...[
                            if (isEndorsed) ...[
                              OutlinedButton.icon(
                                icon: const Icon(Icons.swap_horiz_rounded, size: 14),
                                label: Text(isSlot2 ? 'Tukar ke Penilai 3' : 'Tukar ke Penilai 2'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: OrbitColors.blueHorizon,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                  textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                                ),
                                onPressed: () {
                                  final targetSlot = isSlot2 ? 3 : 2;
                                  widget.viewModel.selectPgcAssessorRecommendation(
                                    caseId: c.id,
                                    assessorName: nominee.name,
                                    recordedBy: _getFacultyDeanName(c),
                                    targetAssessorSlot: targetSlot,
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('${nominee.name} ditukar kepada Penilai $targetSlot.'),
                                      backgroundColor: OrbitColors.info,
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(width: 6),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.close_rounded, size: 14),
                                label: const Text('Batal'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: OrbitColors.critical,
                                  side: const BorderSide(color: OrbitColors.critical),
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                                  textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5),
                                ),
                                onPressed: () {
                                  widget.viewModel.unendorsePgcAssessor(
                                    caseId: c.id,
                                    assessorName: nominee.name,
                                    recordedBy: _getFacultyDeanName(c),
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Perakuan untuk ${nominee.name} dibatalkan.'),
                                      backgroundColor: OrbitColors.warning,
                                    ),
                                  );
                                },
                              ),
                            ] else ...[
                              ElevatedButton.icon(
                                icon: const Icon(Icons.check_circle_outline_rounded, size: 14),
                                label: const Text('Lantik Penilai 2'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF1E3A8A),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                  textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                                ),
                                onPressed: () {
                                  widget.viewModel.selectPgcAssessorRecommendation(
                                    caseId: c.id,
                                    assessorName: nominee.name,
                                    recordedBy: _getFacultyDeanName(c),
                                    targetAssessorSlot: 2,
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Perakuan PGC: ${nominee.name} ditetapkan sebagai Penilai 2.'),
                                      backgroundColor: OrbitColors.success,
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(width: 6),
                              ElevatedButton.icon(
                                icon: const Icon(Icons.check_circle_outline_rounded, size: 14),
                                label: const Text('Lantik Penilai 3'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF16A34A),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                  textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                                ),
                                onPressed: () {
                                  widget.viewModel.selectPgcAssessorRecommendation(
                                    caseId: c.id,
                                    assessorName: nominee.name,
                                    recordedBy: _getFacultyDeanName(c),
                                    targetAssessorSlot: 3,
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Perakuan PGC: ${nominee.name} ditetapkan sebagai Penilai 3.'),
                                      backgroundColor: OrbitColors.success,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ] else ...[
                            ElevatedButton.icon(
                              icon: Icon(
                                isEndorsed ? Icons.check_circle_rounded : Icons.check_circle_outline_rounded,
                                size: 14,
                              ),
                              label: Text(isEndorsed ? 'Diperakukan (PGC)' : 'Perakukan Calon Ini (PGC)'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isEndorsed ? const Color(0xFF15803D) : const Color(0xFF16A34A),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                              ),
                              onPressed: () {
                                widget.viewModel.selectPgcAssessorRecommendation(
                                  caseId: c.id,
                                  assessorName: nominee.name,
                                  recordedBy: _getFacultyDeanName(c),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Perakuan PGC: ${nominee.name} dipilih sebagai Penilai Luar.'),
                                    backgroundColor: OrbitColors.success,
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${nominee.institution} • ${nominee.qualification}',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Bidang Kepakaran: ${nominee.expertise}',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: OrbitColors.blueHorizon),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        const Text(
                          'Beban Penilaian / Pemeriksaan Semasa: ',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: Color(0xFF475569)),
                        ),
                        Text(
                          '${nominee.activeEvaluationCount} tugasan aktif (Penilai PD: ${nominee.activePdAssessmentCount} · Pemeriksa Viva: ${nominee.activeVivaExaminationCount})',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: Color(0xFF16A34A)),
                        ),
                        Text(
                          '• Tarikh akhir terdekat: ${nominee.nearestDueDate}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                        ),
                        if (nominee.isHighWorkload)
                          const OrbitBadge(
                            label: 'BEBAN PENILAIAN TINGGI',
                            variant: OrbitBadgeVariant.warning,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton.icon(
                          icon: const Icon(Icons.account_box_rounded, size: 14),
                          label: const Text('Lihat Profil Akademik'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: OrbitColors.blueHorizon,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                          onPressed: () => _showAcademicProfileModal(
                            context,
                            name: nominee.name,
                            role: 'Penilai Luar Proposal Defence',
                            institution: nominee.institution,
                            expertise: nominee.expertise,
                            isExternal: true,
                            supervisionLoad: 1,
                            coiStatus: 'Cleared',
                            cvVersion: nominee.cvVersion,
                            cvUrl: nominee.cvUrl,
                          ),
                        ),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.description_rounded, size: 14),
                          label: Text('Lihat CV â€” ${nominee.cvVersion.isNotEmpty ? nominee.cvVersion : "CV Rasmi"}'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: OrbitColors.blueHorizon,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                          onPressed: () => _showFullCvDocumentModal(
                            context,
                            academicName: nominee.name,
                            institution: nominee.institution,
                            cvVersion: nominee.cvVersion.isNotEmpty ? nominee.cvVersion : 'CV Rasmi',
                            cvUrl: nominee.cvUrl,
                          ),
                        )
                      ],
                    ),
                  ],
                ),
              );
            }),
            if (internalAssessors.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Text(
                'PENILAI DALAM (OUM):',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Color(0xFF0F172A), letterSpacing: 0.3),
              ),
              const SizedBox(height: 8),
              ...internalAssessors.map((internal) {
                final isRecommended = internal.nominationStatus == 'DIPERAKUKAN PGC';
                return _buildAcademicCard(
                    context: context,
                    name: internal.name,
                    role: 'PENILAI DALAMAN (OUM)',
                    isMain: false,
                    isExternal: false,
                    institution: internal.institution,
                    expertise: internal.expertise,
                    isExaminerOrAssessor: true,
                    evaluationLoad: internal.activeEvaluationCount,
                    pdAssessmentCount: internal.activePdAssessmentCount,
                    vivaExaminationCount: internal.activeVivaExaminationCount,
                    nearestDueDate: internal.nearestDueDate,
                    isHighWorkload: internal.isHighWorkload,
                    coiStatus: internal.coiStatus,
                    cvVersion: internal.cvVersion,
                    cvUrl: internal.cvUrl,
                    isCvVerified: true,
                    verifiedBy: 'Encik Hafiz bin Yusof (Secretariat)',
                    verifiedDate: '25 Sep 2026',
                    provenanceBadge: OrbitBadge(
                      label: isRecommended ? 'DIPERAKUKAN PGC' : 'PENILAI DALAMAN (OUM)',
                      variant: isRecommended ? OrbitBadgeVariant.success : OrbitBadgeVariant.primary,
                    ),
                    showEndorseAction: _isAdmin && !c.isPgcDecisionLocked,
                    isEndorsed: isRecommended,
                    onEndorse: () {
                      widget.viewModel.selectPgcAssessorRecommendation(
                        caseId: c.id,
                        assessorName: internal.name,
                        recordedBy: _getFacultyDeanName(c),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Penilai Dalaman ${internal.name} telah diperakukan untuk kelulusan PGC.'),
                          backgroundColor: OrbitColors.success,
                        ),
                      );
                    },
                  );
              }),
            ],
          ],
        ),
      );
    }

    // Viva Voce Section (isViva)
    final activeExaminers = paper.examinerNominees.where((e) => !e.isNotApplicable).toList();

    return _buildSectionCard(
      title: 'PANEL PEMERIKSA VIVA VOCE (KONTINUITI DARI PENILAI PD TERDAHULU)',
      icon: Icons.gavel_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: OrbitSpacing.borderRadiusSm,
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: const Row(
              children: [
                Icon(Icons.history_rounded, size: 16, color: OrbitColors.blueHorizon),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'KONTINUITI AKADEMIK: Panel pemeriksa di bawah dikemukakan berdasarkan rekod pelantikan Penilai Proposal Defence terdahulu calon yang telah disahkan dan lulus PD. PGC mempunyai kuasa memperakukan atau menggantikan pemeriksa.',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF1E40AF)),
                  ),
                ),
              ],
            ),
          ),
          ...activeExaminers.map((ex) {
            final isContinuity = ex.isPdContinuity || ex.appointmentSource == 'LANTIKAN PD';
            final isReplaced = ex.isReplacedByPgc;
            final displayNominee = ex.effectiveExaminer;

            return _buildAcademicCard(
              context: context,
              name: displayNominee.name,
              role: ex.roleLabel,
              isMain: false,
              isExternal: displayNominee.isExternal,
              institution: displayNominee.institution,
              expertise: displayNominee.expertise,
              isExaminerOrAssessor: true,
              evaluationLoad: displayNominee.activeEvaluationCount,
              pdAssessmentCount: displayNominee.activePdAssessmentCount,
              vivaExaminationCount: displayNominee.activeVivaExaminationCount,
              nearestDueDate: displayNominee.nearestDueDate,
              isHighWorkload: displayNominee.isHighWorkload,
              coiStatus: displayNominee.coiStatus,
              cvVersion: displayNominee.cvVersion,
              cvUrl: displayNominee.cvUrl,
              isCvVerified: true,
              verifiedBy: 'Encik Hafiz bin Yusof (Secretariat)',
              verifiedDate: '25 Sep 2026',
              provenanceBadge: isContinuity && !isReplaced
                  ? const OrbitBadge(
                      label: 'PENILAI PD TERDAHULU — CADANGAN PEMERIKSA VIVA',
                      variant: OrbitBadgeVariant.primary,
                    )
                  : (ex.nominationStatus == 'DIPERAKUKAN PGC'
                      ? const OrbitBadge(label: 'DIPERAKUKAN PGC', variant: OrbitBadgeVariant.success)
                      : null),
              showEndorseAction: _isAdmin && !c.isPgcDecisionLocked,
              isEndorsed: ex.nominationStatus == 'DIPERAKUKAN PGC',
              onEndorse: () {
                widget.viewModel.selectPgcAssessorRecommendation(
                  caseId: c.id,
                  assessorName: displayNominee.name,
                  recordedBy: _getFacultyDeanName(c),
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${ex.roleLabel} ${displayNominee.name} diperakukan untuk PGC.'),
                    backgroundColor: OrbitColors.success,
                  ),
                );
              },
              canReplace: !c.isPgcDecisionLocked,
              onReplace: () => _showReplaceExaminerDialog(context, c, ex),
              onRestore: () {
                widget.viewModel.restoreOriginalExaminer(
                  caseId: c.id,
                  originalExaminerName: ex.name,
                  recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Cadangan kesinambungan ${ex.name} dikekalkan semula.'),
                    backgroundColor: OrbitColors.blueHorizon,
                  ),
                );
              },
              isReplaced: isReplaced,
              replacementReason: ex.replacementReason,
              replacementJustification: ex.replacementJustification,
              originalExaminer: ex,
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAcademicCard({
    required BuildContext context,
    required String name,
    required String role,
    bool showEndorseAction = false,
    bool isEndorsed = false,
    VoidCallback? onEndorse,
    String endorseActionLabel = 'Perakukan Calon Ini (PGC)',
    String? roleBadge,
    required bool isMain,
    required bool isExternal,
    required String institution,
    required String expertise,
    int supervisionLoad = 1,
    required String coiStatus,
    required String? cvVersion,
    required String? cvUrl,
    required bool isCvVerified,
    required String? verifiedBy,
    required String? verifiedDate,
    Widget? provenanceBadge,
    bool isExaminerOrAssessor = false,
    int evaluationLoad = 3,
    int pdAssessmentCount = 1,
    int vivaExaminationCount = 2,
    String nearestDueDate = '18 Sep 2026',
    bool isHighWorkload = false,
    bool canReplace = false,
    VoidCallback? onReplace,
    VoidCallback? onRestore,
    bool isReplaced = false,
    String? replacementReason,
    String? replacementJustification,
    ExaminerNominee? originalExaminer,
    bool canRemove = false,
    VoidCallback? onRemove,
    String removeActionLabel = 'Gugurkan Penyelia Ini',
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: Color(0xFF0F172A)),
                    ),
                    OrbitBadge(
                      label: role,
                      variant: isMain ? OrbitBadgeVariant.primary : OrbitBadgeVariant.secondary,
                    ),
                    OrbitBadge(
                      label: isExternal ? 'External' : 'Internal OUM',
                      variant: isExternal ? OrbitBadgeVariant.warning : OrbitBadgeVariant.secondary,
                    ),
                    OrbitBadge(
                      label: coiStatus.contains('Cleared') || coiStatus.contains('Verified') || coiStatus.contains('Complete')
                          ? 'COI Cleared'
                          : coiStatus,
                      variant: OrbitBadgeVariant.success,
                    ),
                    if (isCvVerified)
                      const OrbitBadge(
                        label: 'CV Verified',
                        variant: OrbitBadgeVariant.success,
                      ),
                    ?provenanceBadge,
                  ],
                ),
              ),
              if (showEndorseAction && onEndorse != null) ...[
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  icon: Icon(
                    isEndorsed ? Icons.check_circle_rounded : Icons.check_circle_outline_rounded,
                    size: 14,
                  ),
                  label: Text(isEndorsed ? 'Diperakukan (PGC)' : endorseActionLabel),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isEndorsed ? const Color(0xFF15803D) : const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                  ),
                  onPressed: onEndorse,
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.start,
            children: [
              const Text(
                'Institusi / Afiliasi: ',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: Color(0xFF475569)),
              ),
              Text(
                institution,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: Color(0xFF0F172A)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.start,
            children: [
              const Text(
                'Bidang Kepakaran: ',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: Color(0xFF475569)),
              ),
              Text(
                expertise,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: OrbitColors.blueHorizon),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (isExaminerOrAssessor) ...[
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                const Text(
                  'Beban Penilaian / Pemeriksaan Semasa: ',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: Color(0xFF475569)),
                ),
                Text(
                  '$evaluationLoad tugasan aktif (Penilai PD: $pdAssessmentCount · Pemeriksa Viva: $vivaExaminationCount)',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: Color(0xFF16A34A)),
                ),
                Text(
                  '• Tarikh akhir terdekat: $nearestDueDate',
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                ),
                if (isHighWorkload)
                  const OrbitBadge(
                    label: 'BEBAN PENILAIAN TINGGI',
                    variant: OrbitBadgeVariant.warning,
                  ),
              ],
            ),
          ] else ...[
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  'Beban Penyeliaan Semasa: ',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: Color(0xFF475569)),
                ),
                Text(
                  '$supervisionLoad calon aktif (Had Institusi ≤ 5)',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: Color(0xFF16A34A)),
                ),
              ],
            ),
          ],
          if (isReplaced) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: OrbitSpacing.borderRadiusSm,
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const OrbitBadge(
                        label: 'DIGANTIKAN OLEH PGC',
                        variant: OrbitBadgeVariant.warning,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Sebab: ${replacementReason ?? "Kesesuaian Bidang Kepakaran"}',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: Color(0xFF92400E)),
                        ),
                      ),
                    ],
                  ),
                  if (replacementJustification != null && replacementJustification.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Justifikasi: "$replacementJustification"',
                      style: const TextStyle(fontSize: 12.5, fontStyle: FontStyle.italic, color: Color(0xFF78350F)),
                    ),
                  ],
                  if (originalExaminer != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Cadangan Kesinambungan Asal: ${originalExaminer.name} (${originalExaminer.institution})',
                      style: const TextStyle(fontSize: 12.5, color: Color(0xFFB45309), fontWeight: FontWeight.w700),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.account_box_rounded, size: 16),
                label: const Text('Lihat Profil Akademik'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: OrbitColors.blueHorizon,
                  side: const BorderSide(color: OrbitColors.blueHorizon),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                ),
                onPressed: () => _showAcademicProfileModal(
                  context,
                  name: name,
                  role: role,
                  institution: institution,
                  expertise: expertise,
                  isExternal: isExternal,
                  supervisionLoad: supervisionLoad,
                  coiStatus: coiStatus,
                  cvVersion: cvVersion,
                  cvUrl: cvUrl,
                  verifiedBy: verifiedBy,
                  verifiedDate: verifiedDate,
                ),
              ),
              if (cvUrl != null && cvUrl.isNotEmpty) ...[
                ElevatedButton.icon(
                  icon: const Icon(Icons.description_rounded, size: 16),
                  label: Text('Lihat CV Penuh — ${cvVersion ?? "CV V01"}'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.blueHorizon,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  onPressed: () => _showFullCvDocumentModal(
                    context,
                    academicName: name,
                    institution: institution,
                    cvVersion: cvVersion ?? 'CV V01',
                    cvUrl: cvUrl,
                    verifiedBy: verifiedBy,
                    verifiedDate: verifiedDate,
                  ),
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: OrbitColors.surfaceSubdued,
                    borderRadius: OrbitSpacing.borderRadiusMd,
                    border: Border.all(color: OrbitColors.border),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.info_outline_rounded, size: 15, color: OrbitColors.textMuted),
                      SizedBox(width: 6),
                      Text(
                        'CV belum tersedia/disahkan',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: OrbitColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (showEndorseAction) ...[
                ElevatedButton.icon(
                  icon: Icon(
                    isEndorsed ? Icons.check_circle_rounded : Icons.check_circle_outline_rounded,
                    size: 16,
                  ),
                  label: Text(isEndorsed ? 'Diperakukan (PGC)' : endorseActionLabel),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isEndorsed ? const Color(0xFF15803D) : const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  onPressed: onEndorse,
                ),
              ],
              if (_isAdmin && canReplace && onReplace != null && !isReplaced) ...[
                ElevatedButton.icon(
                  icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                  label: const Text('Ganti Pemeriksa'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD97706),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  onPressed: onReplace,
                ),
              ],
              if (isReplaced && onRestore != null) ...[
                OutlinedButton.icon(
                  icon: const Icon(Icons.undo_rounded, size: 16),
                  label: const Text('Kekalkan Pemeriksa Asal'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF2563EB),
                    side: const BorderSide(color: Color(0xFF2563EB)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  onPressed: onRestore,
                ),
              ],
              if (canRemove && onRemove != null) ...[
                OutlinedButton.icon(
                  icon: const Icon(Icons.person_remove_rounded, size: 16),
                  label: Text(removeActionLabel),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                    side: const BorderSide(color: Color(0xFFDC2626), width: 1.5),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  onPressed: onRemove,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSection4Academic(CommitteePaper paper) {
    return _buildSectionCard(
      title: 'SECTION 4: ACADEMIC JUSTIFICATION & FACULTY ENDORSEMENT',
      icon: Icons.fact_check_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildField('Faculty Postgraduate Committee Recommendation', paper.facultyRecommendation),
          const SizedBox(height: 10),
          _buildField('Governance Remarks & Context', paper.governanceRemarks),
        ],
      ),
    );
  }

  Widget _buildSection5Verification(GovernanceCase c) {
    return _buildSectionCard(
      title: 'SECTION 5: VERIFICATION CHECKPOINTS SNAPSHOT FROM M02',
      icon: Icons.verified_user_outlined,
      child: Row(
        children: [
          Expanded(
            child: _buildCheckTile('Administrative Verification', 'Pass • Verified by M02 Intake Officer'),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildCheckTile('Academic & Load Verification', 'Pass • Dean & Faculty Endorsement'),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildCheckTile('Governance Eligibility', 'Pass • Staged for Committee Docket'),
          ),
        ],
      ),
    );
  }

  Widget _buildSection6LockedSnapshot(CommitteePaper paper) {
    final isLocked = paper.isLocked;

    return _buildSectionCard(
      title: 'SECTION 6: VERSION CONTROL & AUDIT TRAIL (DEC-403)',
      icon: isLocked ? Icons.lock_outline_rounded : Icons.edit_note_rounded,
      headerBadge: OrbitBadge(
        label: isLocked ? 'Case ${paper.version} — Decision Locked' : '${paper.version} Working Paper',
        variant: isLocked ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
      ),
      child: Container(
        padding: const EdgeInsets.all(OrbitSpacing.md),
        decoration: BoxDecoration(
          color: OrbitColors.surfaceSubdued,
          borderRadius: OrbitSpacing.borderRadiusSm,
          border: Border.all(color: OrbitColors.border),
        ),
        child: Row(
          children: [
            Icon(
              isLocked ? Icons.history_edu_rounded : Icons.pending_actions_rounded,
              size: 24,
              color: isLocked ? OrbitColors.blueHorizon : OrbitColors.warning,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isLocked
                        ? 'Immutable Committee Snapshot: Version ${paper.version}'
                        : 'Working Deliberation Paper: Version ${paper.version}',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isLocked
                        ? 'Locked timestamp: ${paper.finalisedDate ?? paper.generatedDate} • Secretariat Sign-off: Encik Hafiz bin Yusof'
                        : 'Working draft generated: ${paper.generatedDate} • Deliberation in progress',
                    style: const TextStyle(fontSize: 13, color: OrbitColors.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- HELPERS ---

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    Widget? headerBadge,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md + 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: OrbitColors.blueHorizon),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: OrbitColors.blueHorizon,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              if (headerBadge != null) ...[
                const SizedBox(width: 8),
                headerBadge,
              ],
            ],
          ),
          const Divider(height: OrbitSpacing.lg, color: OrbitColors.border),
          child,
        ],
      ),
    );
  }

  Widget _buildField(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: OrbitColors.textMuted, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary)),
        ],
      ),
    );
  }

  Widget _buildCheckTile(String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle_rounded, size: 16, color: OrbitColors.success),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(fontSize: 12.5, color: OrbitColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- REVISION 04B: CASE EXECUTIVE SUMMARY & DELIBERATION HELPERS ---

  Widget _buildCaseExecutiveSummaryCard(GovernanceCase c, CommitteePaper paper, InstitutionConfig config) {
    final isPgr01 = c.isPgr01;
    final isPgr02 = c.isPgr02;
    final isPd = c.isProposalDefense;
    final isViva = c.isViva;

    String agendaCategory;
    if (isPgr01) {
      agendaCategory = 'PELANTIKAN PENYELIA';
    } else if (isPgr02) {
      agendaCategory = 'PERTUKARAN PENYELIA';
    } else if (isPd) {
      agendaCategory = 'PELANTIKAN PENILAI (PROPOSAL DEFENSE)';
    } else if (isViva) {
      agendaCategory = 'PELANTIKAN PEMERIKSA (VIVA VOCE)';
    } else {
      agendaCategory = c.applicationType;
    }

    String statusHeader;
    String currentAppointment;
    String appointmentHeader;
    String proposedAppointment;

    if (isPgr01) {
      statusHeader = 'STATUS / PELANTIKAN SEDIA ADA';
      currentAppointment = 'Tiada (Pelantikan Baharu)';
      appointmentHeader = 'CADANGAN PELANTIKAN PENYELIA';
      proposedAppointment = paper.supervisors.isNotEmpty
          ? paper.supervisors.asMap().entries.map((e) => '${paper.resolveSupervisorMalayRoleTitleCase(e.value, e.key)}: ${e.value.displayNameWithInstitution}').join('\n')
          : 'Tiada';
    } else if (isPgr02) {
      statusHeader = 'STATUS / PELANTIKAN SEDIA ADA';
      currentAppointment = c.previousSupervisor != null && c.previousSupervisor!.isNotEmpty
          ? 'Penyelia Terdahulu: ${c.previousSupervisor}'
          : 'Sedia Ada Mengikut Rekod';
      appointmentHeader = 'CADANGAN PERUBAHAN PENYELIA';
      proposedAppointment = paper.supervisors.isNotEmpty
          ? paper.supervisors.asMap().entries.map((e) => '${paper.resolveSupervisorMalayRoleTitleCase(e.value, e.key)}: ${e.value.displayNameWithInstitution}').join('\n')
          : 'Tiada';
    } else if (isPd || isViva) {
      statusHeader = isPd ? 'STATUS / PERINGKAT PENGAJIAN' : 'STATUS / KONTINUITI PD';
      currentAppointment = isPd
          ? 'Cadangan Sedia Dipertahankan (Lulus Kursus Penyelidikan)'
          : 'Lulus Proposal Defence (PD) — Sedia Untuk Viva Voce';
      appointmentHeader = 'PENYELIA CALON';
      proposedAppointment = paper.supervisors.isNotEmpty
          ? paper.supervisors.asMap().entries.map((e) => '${paper.resolveSupervisorMalayRoleTitleCase(e.value, e.key)}: ${e.value.displayNameWithInstitution}').join('\n')
          : 'Penyelia Utama: Sedia Ada Mengikut Rekod';
    } else {
      statusHeader = 'STATUS / PELANTIKAN SEDIA ADA';
      currentAppointment = c.previousSupervisor != null && c.previousSupervisor!.isNotEmpty
          ? 'Penyelia Terdahulu: ${c.previousSupervisor}'
          : 'Sedia Ada Mengikut Rekod';
      appointmentHeader = 'PENYELIA CALON';
      proposedAppointment = paper.supervisors.isNotEmpty
          ? paper.supervisors.asMap().entries.map((e) => '${paper.resolveSupervisorMalayRoleTitleCase(e.value, e.key)}: ${e.value.displayNameWithInstitution}').join('\n')
          : 'Tiada';
    }

    final institutionBidang = paper.supervisors.isNotEmpty
        ? '${paper.supervisors.first.institutionName} • (Bidang: ${paper.supervisors.first.expertise})'
        : (paper.examinerNominees.isNotEmpty
            ? '${paper.examinerNominees.first.institution} • (Bidang: ${paper.examinerNominees.first.expertise})'
            : 'Open University Malaysia');

    final List<_AcademicCvProfileItem> uniqueAcademics = [];
    final Set<String> seenAcademicNames = {};

    String canonicalKey(String raw) {
      var s = raw.toLowerCase().trim();
      s = s.replaceAll(RegExp(r'\b(profesor|prof\.|prof|assoc\.\s*prof\.|pm\s*dr\.|pm\s*prof\.|prof\s*madya|madya|dr\.|dr|ts\.|ir\.|ir|encik|puan|cik)\b', caseSensitive: false), ' ');
      s = s.replaceAll(RegExp(r'[^a-z0-9]'), ' ');
      s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
      s = s.replaceAll('kassim', 'kasim');
      if (s.contains('faridah') && s.contains('kasim')) {
        return 'faridah_kasim';
      }
      if (s.contains('zulkifli') && s.contains('rahman')) {
        return 'zulkifli_rahman';
      }
      if (s.contains('ahmad') && s.contains('zabidi')) {
        return 'ahmad_zabidi';
      }
      return s;
    }

    void addAcademic({
      required String name,
      required String role,
      required String institution,
      required String expertise,
      required String cvUrl,
      String cvVersion = 'CV V01',
      required bool isExternal,
      int supervisionLoad = 1,
    }) {
      final cleanName = name.trim();
      final normKey = canonicalKey(cleanName);
      if (cleanName.isEmpty || normKey.isEmpty || seenAcademicNames.contains(normKey)) return;
      seenAcademicNames.add(normKey);
      uniqueAcademics.add(_AcademicCvProfileItem(
        name: cleanName,
        role: role,
        institution: institution,
        expertise: expertise,
        cvUrl: cvUrl,
        cvVersion: cvVersion,
        isExternal: isExternal,
        supervisionLoad: supervisionLoad,
      ));
    }

    // 1. Supervisors first
    for (var i = 0; i < paper.supervisors.length; i++) {
      final s = paper.supervisors[i];
      addAcademic(
        name: s.name,
        role: paper.resolveSupervisorMalayRoleTitleCase(s, i),
        institution: s.institutionName,
        expertise: s.expertise,
        cvUrl: s.cvUrl.isNotEmpty ? s.cvUrl : 'https://oum.edu.my/cv/${s.name.replaceAll(" ", "_")}.pdf',
        cvVersion: s.cvVersion.isNotEmpty ? s.cvVersion : 'CV V01',
        isExternal: s.isExternal,
        supervisionLoad: s.mainSupervisionCount + s.coSupervisionCount,
      );
    }

    // 2. Proposal pool external assessors (Nominees)
    for (final a in paper.assessorProposalPool) {
      addAcademic(
        name: a.name,
        role: 'Penilai Luar (Cadangan Penyelia)',
        institution: a.institution,
        expertise: a.expertise,
        cvUrl: a.cvUrl.isNotEmpty ? a.cvUrl : 'https://oum.edu.my/cv/${a.name.replaceAll(" ", "_")}.pdf',
        cvVersion: a.cvVersion.isNotEmpty ? a.cvVersion : 'CV V01',
        isExternal: true,
        supervisionLoad: 1,
      );
    }

    // 3. Examiner nominees (if any and not already added)
    for (final e in paper.examinerNominees) {
      if (e.isNotApplicable) continue;
      addAcademic(
        name: e.name,
        role: e.roleLabel.isNotEmpty ? e.roleLabel : 'Pemeriksa / Penilai',
        institution: e.institution,
        expertise: e.expertise,
        cvUrl: e.cvUrl.isNotEmpty ? e.cvUrl : 'https://oum.edu.my/cv/${e.name.replaceAll(" ", "_")}.pdf',
        cvVersion: e.cvVersion.isNotEmpty ? e.cvVersion : 'CV V01',
        isExternal: !e.institution.toLowerCase().contains('open university malaysia'),
        supervisionLoad: 1,
      );
    }

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: OrbitSpacing.borderRadiusLg,
        border: Border.all(color: OrbitColors.blueHorizon, width: 2),
        boxShadow: [
          BoxShadow(
            color: OrbitColors.blueHorizon.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: OrbitColors.blueHorizon,
                      borderRadius: OrbitSpacing.borderRadiusSm,
                    ),
                    child: Text(
                      agendaCategory,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13.5, letterSpacing: 0.5),
                    ),
                  ),
                  OrbitBadge(
                    label: '${c.programmeShortForm} • INTAKE: ${c.formattedIntake}',
                    variant: OrbitBadgeVariant.primary,
                  ),
                  if (c.isRepeatExam)
                    OrbitBadge(
                      label: c.repeatExamIndicator,
                      variant: OrbitBadgeVariant.warning,
                    ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OrbitBadge(
                    label: c.orbitCaseRef,
                    variant: OrbitBadgeVariant.info,
                  ),
                  if (_isAdmin && !c.isPgcDecisionLocked && (c.applicationType.contains('PGR01') || c.applicationType.contains('PGR02') || paper.supervisors.length < 2)) ...[
                    ElevatedButton.icon(
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 14),
                      label: const Text('+ Tambah / Ganti Penyelia Utama'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E3A8A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                      ),
                      onPressed: () => _showAddCoSupervisorDialog(context, c, isMain: true),
                    ),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 14),
                      label: const Text('+ Tambah Penyelia Bersama'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OrbitColors.blueHorizon,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                      ),
                      onPressed: () => _showAddCoSupervisorDialog(context, c, isMain: false),
                    ),
                  ],
                ],
              ),
            ],
          ),

          const SizedBox(height: 16),

          Text(
            c.candidateName,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF0F172A), letterSpacing: 0.2),
          ),
          const SizedBox(height: 2),
          Text(
            'Matric ID: ${c.candidateId} • ${c.programme} (${c.programmeShortForm}) • ${c.faculty}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
          ),

          const Divider(height: 24, thickness: 1.5, color: OrbitColors.border),

          Wrap(
            spacing: 24,
            runSpacing: 14,
            children: [
              SizedBox(
                width: 320,
                child: _buildPriorityField(statusHeader, currentAppointment, icon: Icons.history_rounded),
              ),
              SizedBox(
                width: 440,
                child: _buildPriorityField(appointmentHeader, proposedAppointment, icon: Icons.person_add_alt_1_rounded),
              ),
              SizedBox(
                width: 360,
                child: _buildPriorityField('INSTITUSI & BIDANG KEPAKARAN', institutionBidang, icon: Icons.domain_rounded),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.menu_book_rounded, size: 20, color: OrbitColors.blueHorizon),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'JUSTIFIKASI AKADEMIK FAKULTI',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF64748B), letterSpacing: 0.5),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        paper.academicJustification,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1E293B), height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          if (uniqueAcademics.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.verified_user_rounded, size: 18, color: OrbitColors.success),
                    SizedBox(width: 8),
                    Text(
                      'Bukti Kelayakan (Academic CV): ',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
                    ),
                  ],
                ),
                ...uniqueAcademics.map((item) => Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.account_box_rounded, size: 16),
                    label: Text('Lihat Profil: ${item.name}'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.blueHorizon,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                    onPressed: () => _showAcademicProfileModal(
                      context,
                      name: item.name,
                      role: item.role,
                      institution: item.institution,
                      expertise: item.expertise,
                      isExternal: item.isExternal,
                      supervisionLoad: item.supervisionLoad,
                      coiStatus: 'Cleared',
                      cvVersion: item.cvVersion,
                      cvUrl: item.cvUrl,
                      verifiedBy: 'Encik Hafiz bin Yusof (Secretariat)',
                      verifiedDate: '25 Sep 2026',
                    ),
                  ),
                )),
              ],
            ),
          ],

          if (c.pgcOutcome != PgcDeliberationOutcome.pending) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: c.pgcOutcome.isApproved
                    ? (c.pgcOutcome == PgcDeliberationOutcome.diperakukan ? const Color(0xFF15803D) : const Color(0xFF0F766E))
                    : (c.pgcOutcome == PgcDeliberationOutcome.ditangguhkan ? const Color(0xFFB45309) : const Color(0xFFB91C1C)),
                borderRadius: OrbitSpacing.borderRadiusMd,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(
                    c.pgcOutcome.isApproved ? Icons.verified_rounded : Icons.info_outline_rounded,
                    size: 26,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.pgcOutcome.bannerText,
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                        ),
                        if (c.pgcDeliberationAmendments != null && c.pgcDeliberationAmendments!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Catatan Pindaan: ${c.pgcDeliberationAmendments}',
                            style: const TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: OrbitSpacing.borderRadiusSm,
                      border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      c.isReadyForMjpau
                          ? 'READY FOR MJPAU'
                          : (c.pgcOutcome == PgcDeliberationOutcome.diperakukanDenganPindaan
                              ? 'MENUNGGU PINDAAN (PENDING AMENDMENT)'
                              : 'TIDAK KE MJPAU'),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 0.8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPriorityField(String label, String value, {IconData? icon}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: OrbitColors.textMuted),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF64748B), letterSpacing: 0.4),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF0F172A), height: 1.35),
        ),
      ],
    );
  }

  Widget _buildCoiSection(GovernanceCase c, CommitteePaper paper) {
    final members = widget.viewModel.facultyPgcMembers.where((m) => m.isPresent).toList();
    final conflictedMember = members.where((m) {
      return paper.supervisors.any((s) => s.name.toLowerCase().contains(m.name.toLowerCase()) || m.name.toLowerCase().contains(s.name.toLowerCase())) ||
             paper.examinerNominees.any((e) => !e.isNotApplicable && (e.name.toLowerCase().contains(m.name.toLowerCase()) || m.name.toLowerCase().contains(e.name.toLowerCase())));
    }).firstOrNull;

    if (conflictedMember == null) return const SizedBox.shrink();

    final isRecused = c.recusedMemberNames.contains(conflictedMember.name);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: const Color(0xFFF59E0B), width: 1.5),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, size: 28, color: Color(0xFFB45309)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'PERINGATAN KONFLIK KEPENTINGAN (CONFLICT OF INTEREST DETECTED)',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: Color(0xFF92400E), letterSpacing: 0.3),
                ),
                const SizedBox(height: 2),
                Text(
                  'Ahli Jawatankuasa: ${conflictedMember.name} (${conflictedMember.role}) dinamakan dalam permohonan ini.',
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF78350F)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (isRecused) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFB91C1C),
                borderRadius: OrbitSpacing.borderRadiusSm,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.person_off_rounded, size: 16, color: Colors.white),
                  SizedBox(width: 6),
                  Text(
                    'TARIK DIRI DARI DELIBERASI',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: () => widget.viewModel.toggleMemberRecusal(caseId: c.id, memberName: conflictedMember.name),
              child: const Text('Batal Tarik Diri', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            ),
          ] else ...[
            ElevatedButton.icon(
              icon: const Icon(Icons.person_off_rounded, size: 16),
              label: const Text('Tarik Diri (Recuse from Deliberation)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD97706),
                foregroundColor: Colors.white,
                textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              onPressed: () => widget.viewModel.toggleMemberRecusal(caseId: c.id, memberName: conflictedMember.name),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPgcLiveDecisionPanel(GovernanceCase c, CommitteePaper paper) {
    final isLocked = c.isPgcDecisionLocked;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: OrbitSpacing.borderRadiusLg,
        border: Border.all(
          color: isLocked ? const Color(0xFF16A34A).withValues(alpha: 0.5) : const Color(0xFFCBD5E1),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isLocked ? Icons.lock_rounded : Icons.gavel_rounded,
                size: 22,
                color: isLocked ? const Color(0xFF16A34A) : OrbitColors.blueHorizon,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'KEPUTUSAN & DELIBERASI PGC',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A), letterSpacing: 0.3),
                    ),
                    Text(
                      isLocked
                          ? 'Keputusan rasmi telah disahkan dan dikunci. Sebarang pindaan memerlukan pembukaan semula (Reopen Decision).'
                          : (_isAdmin
                              ? 'Pengerusi atau Urus Setia merekodkan keputusan deliberasi mesyuarat PGC secara rasmi.'
                              : 'Paparan semakan kertas perakuan. Keputusan rasmi hanya direkodkan oleh Urus Setia / Admin semasa mesyuarat PGC.'),
                      style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OrbitBadge(
                label: isLocked
                    ? 'KEPUTUSAN DIKUNCI (LOCKED)'
                    : (_isAdmin
                        ? (c.pgcVoteTally?.isVotingActive == true ? 'MOD UNDIAN AKTIF' : 'KONSENSUS JAWATANKUASA')
                        : 'MOD SEMAKAN (READ-ONLY)'),
                variant: isLocked
                    ? OrbitBadgeVariant.success
                    : (_isAdmin && c.pgcVoteTally?.isVotingActive == true ? OrbitBadgeVariant.warning : OrbitBadgeVariant.primary),
              ),
            ],
          ),

          const Divider(height: 24, thickness: 1, color: Color(0xFFE2E8F0)),

          if (isLocked) ...[
            // Locked Decision Details Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: c.pgcOutcome.isApproved
                                  ? const Color(0xFF16A34A).withValues(alpha: 0.12)
                                  : (c.pgcOutcome == PgcDeliberationOutcome.ditangguhkan
                                      ? const Color(0xFFD97706).withValues(alpha: 0.12)
                                      : const Color(0xFFDC2626).withValues(alpha: 0.12)),
                              borderRadius: OrbitSpacing.borderRadiusSm,
                              border: Border.all(
                                color: c.pgcOutcome.isApproved
                                    ? const Color(0xFF16A34A)
                                    : (c.pgcOutcome == PgcDeliberationOutcome.ditangguhkan
                                        ? const Color(0xFFD97706)
                                        : const Color(0xFFDC2626)),
                              ),
                            ),
                            child: Text(
                              c.pgcOutcome.bannerText,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: c.pgcOutcome.isApproved
                                    ? const Color(0xFF16A34A)
                                    : (c.pgcOutcome == PgcDeliberationOutcome.ditangguhkan
                                        ? const Color(0xFFD97706)
                                        : const Color(0xFFDC2626)),
                              ),
                            ),
                          ),
                          if (c.mjpauDecisionSnapshot != null ||
                              c.mjpauMinutesRecord != null ||
                              c.stage == GovernanceStage.mjpauApprovedAwaitingExecution)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF15803D),
                                borderRadius: OrbitSpacing.borderRadiusSm,
                              ),
                              child: Text(
                                'APPROVED BY MJPAU (${c.mjpauMeetingRef ?? "BIL. 09/2026"}) · LOCKED',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.5),
                              ),
                            )
                          else if (c.pgcOutcome == PgcDeliberationOutcome.diperakukan || (c.pgcOutcome == PgcDeliberationOutcome.diperakukanDenganPindaan && c.isAmendmentVerified))
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0F172A),
                                borderRadius: OrbitSpacing.borderRadiusSm,
                              ),
                              child: const Text(
                                'READY FOR MJPAU',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.5),
                              ),
                            )
                          else if (c.pgcOutcome == PgcDeliberationOutcome.diperakukanDenganPindaan && !c.isAmendmentVerified)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFD97706),
                                borderRadius: OrbitSpacing.borderRadiusSm,
                              ),
                              child: const Text(
                                'PENDING AMENDMENT',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.5),
                              ),
                            ),
                        ],
                      ),
                      if (!widget.viewModel.getMasterPaper(CommitteeType.pgc).isLocked &&
                          _isAdmin &&
                          !c.paper.isLocked &&
                          c.mjpauDecisionSnapshot == null &&
                          c.mjpauMinutesRecord == null &&
                          c.stage != GovernanceStage.mjpauScheduled &&
                          c.stage != GovernanceStage.mjpauDecisionPending &&
                          c.stage != GovernanceStage.mjpauApprovedAwaitingExecution &&
                          c.stage != GovernanceStage.mjpauDeferredRemediation &&
                          !(widget.cycleCode?.toUpperCase().contains('MJPAU') ?? false))
                        OutlinedButton.icon(
                          icon: const Icon(Icons.lock_open_rounded, size: 16),
                          label: const Text('Buka Semula Keputusan (Reopen Decision)'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFD97706),
                            side: const BorderSide(color: Color(0xFFD97706), width: 1.5),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                          ),
                          onPressed: () => _showReopenDecisionDialog(context, c),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 24,
                    runSpacing: 8,
                    children: [
                      _buildDecisionMetaItem('Kaedah Deliberasi', c.pgcDecisionMethod ?? 'Konsensus'),
                      _buildDecisionMetaItem('Disahkan Oleh', 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)'),
                      _buildDecisionMetaItem('Direkodkan Oleh', 'Encik Hafiz bin Yusof (Secretariat)'),
                      _buildDecisionMetaItem('Tarikh & Masa', '28 Sep 2026, 05:30 PM'),
                    ],
                  ),
                  if (c.pgcDeliberationAmendments != null && c.pgcDeliberationAmendments!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDFA),
                        borderRadius: OrbitSpacing.borderRadiusSm,
                        border: Border.all(color: const Color(0xFF99F6E4)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline_rounded, size: 16, color: Color(0xFF0D9488)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Syarat / Pindaan: ${c.pgcDeliberationAmendments}',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF134E4A)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (c.pgcOutcome == PgcDeliberationOutcome.diperakukanDenganPindaan) ...[
                    const SizedBox(height: 10),
                    if (!c.isAmendmentVerified)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: OrbitSpacing.borderRadiusSm,
                          border: Border.all(color: const Color(0xFFFCD34D)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.warning_amber_rounded, size: 20, color: Color(0xFFD97706)),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Pindaan Perlu Disahkan (Pending Amendment)',
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF92400E)),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Kes ini tidak akan dialirkan ke Kertas Draf MJPAU sehingga syarat pindaan disahkan lengkap oleh pegawai yang diberi kuasa.',
                                    style: TextStyle(fontSize: 12, color: Color(0xFF78350F), fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                            ),
                            if (_isAdmin) ...[
                              const SizedBox(width: 10),
                              ElevatedButton.icon(
                                icon: const Icon(Icons.verified_rounded, size: 15),
                                label: const Text('Sahkan Pindaan Selesai'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0F766E),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                                  textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                                ),
                                onPressed: () {
                                  widget.viewModel.verifyAndClearAmendment(
                                    caseId: c.id,
                                    verifiedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Pindaan telah disahkan lengkap • Kes kini layak ke Kertas Draf MJPAU.'),
                                      backgroundColor: OrbitColors.success,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDF4),
                          borderRadius: OrbitSpacing.borderRadiusSm,
                          border: Border.all(color: const Color(0xFF86EFAC)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle_rounded, size: 18, color: Color(0xFF16A34A)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Pindaan Disahkan Lengkap oleh ${c.amendmentVerifiedBy ?? "Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)"} (${c.amendmentVerifiedTimestamp ?? "28 Sep 2026, 05:40 PM"}) • Status: Ready for MJPAU',
                                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF15803D)),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  if (c.reopenAuditHistory.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: OrbitSpacing.borderRadiusSm,
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Log Pembukaan Semula Keputusan (${c.reopenAuditHistory.length} rekod):',
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF92400E)),
                          ),
                          ...c.reopenAuditHistory.map((rec) => Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              '• ${rec.reopenedTimestamp} oleh ${rec.reopenedBy} — Sebab: "${rec.reopenReason}" (Keputusan terdahulu: ${rec.previousDecision})',
                              style: const TextStyle(fontSize: 11, color: Color(0xFF78350F)),
                            ),
                          )),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ] else if (!_isAdmin) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline_rounded, size: 22, color: Color(0xFF475569)),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Status Deliberasi: Menunggu Keputusan Mesyuarat PGC',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF1E293B)),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Keputusan dan deliberasi rasmi hanya boleh direkodkan oleh Urus Setia / Admin semasa persidangan mesyuarat PGC berlangsung. Paparan ini adalah mod semakan sahaja (Read-Only).',
                          style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            // Active Decision Buttons (Unlocked) for Admin only
            Wrap(
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ElevatedButton.icon(
                  icon: const Icon(Icons.check_circle_rounded, size: 18),
                  label: const Text('Diperakukan'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    textStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                  ),
                  onPressed: () {
                    widget.viewModel.recordPgcCaseDeliberation(
                      caseId: c.id,
                      outcome: PgcDeliberationOutcome.diperakukan,
                      recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
                      decisionMethod: 'Konsensus',
                    );
                  },
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.edit_note_rounded, size: 18),
                  label: const Text('Diperakukan dengan Pindaan'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D9488),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    textStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                  ),
                  onPressed: () => _showAmendmentsDialog(context, c, decisionMethod: 'Konsensus'),
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.pause_circle_outline_rounded, size: 18),
                  label: const Text('Ditangguhkan'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD97706),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    textStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                  ),
                  onPressed: () {
                    widget.viewModel.recordPgcCaseDeliberation(
                      caseId: c.id,
                      outcome: PgcDeliberationOutcome.ditangguhkan,
                      recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
                      decisionMethod: 'Konsensus',
                    );
                  },
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: const Text('Tidak Diperakukan'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    textStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                  ),
                  onPressed: () {
                    widget.viewModel.recordPgcCaseDeliberation(
                      caseId: c.id,
                      outcome: PgcDeliberationOutcome.tidakDiperakukan,
                      recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
                      decisionMethod: 'Konsensus',
                    );
                  },
                ),
                if (c.applicationType.contains('PGR01') || c.applicationType.contains('PGR02') || paper.supervisors.length < 2) ...[
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                    label: const Text('+ Tambah / Ganti Penyelia Utama'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1E3A8A),
                      side: const BorderSide(color: Color(0xFF1E3A8A), width: 1.5),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                    onPressed: () => _showAddCoSupervisorDialog(context, c, isMain: true),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                    label: const Text('+ Tambah Penyelia Bersama'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: OrbitColors.blueHorizon,
                      side: const BorderSide(color: OrbitColors.blueHorizon, width: 1.5),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                    onPressed: () => _showAddCoSupervisorDialog(context, c, isMain: false),
                  ),
                ],
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.how_to_vote_rounded, size: 18),
                  label: Text(c.pgcVoteTally?.isVotingActive == true ? 'Tutup Undian' : 'Panggil Undian (Call for Vote)'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: OrbitColors.blueHorizon,
                    side: const BorderSide(color: OrbitColors.blueHorizon, width: 1.5),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                  onPressed: () => widget.viewModel.toggleCallForVote(caseId: c.id),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDecisionMetaItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF64748B))),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
      ],
    );
  }

  Widget _buildVotingTallyPanel(GovernanceCase c, CommitteePaper paper) {
    final tally = c.pgcVoteTally ?? const PgcVoteTally(isVotingActive: true);
    final attendingMembers = widget.viewModel.facultyPgcMembers.where((m) => m.isPresent).toList();
    final eligibleVoters = widget.viewModel.getEligibleVotersForCase(c);
    final recusedCount = attendingMembers.where((m) => c.recusedMemberNames.contains(m.name)).length;

    final advisoryOutcome = tally.setujuCount > tally.tidakSetujuCount
        ? 'Majoriti Bersetuju'
        : (tally.tidakSetujuCount > tally.setujuCount ? 'Majoriti Tidak Bersetuju' : 'Tiada Majoriti / Berkecuali');

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: OrbitSpacing.borderRadiusLg,
        border: Border.all(color: OrbitColors.muniraViolet, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.how_to_vote_rounded, size: 20, color: OrbitColors.muniraViolet),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'UNDIAN AHLI JAWATANKUASA',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                  ),
                  Text(
                    '${eligibleVoters.length} Ahli Layak Mengundi${recusedCount > 0 ? " • $recusedCount Dikecualikan kerana Konflik Kepentingan (COI)" : ""}',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                'Jumlah Undi: ${tally.totalVotes} / ${eligibleVoters.length} Ahli Layak',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: OrbitColors.muniraViolet),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Tally Counter Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: OrbitSpacing.borderRadiusMd,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Row(
                  children: [
                    Container(width: 12, height: 12, decoration: const BoxDecoration(color: Color(0xFF16A34A), shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Text('Setuju: ${tally.setujuCount}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Color(0xFF16A34A))),
                  ],
                ),
                Row(
                  children: [
                    Container(width: 12, height: 12, decoration: const BoxDecoration(color: Color(0xFFDC2626), shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Text('Tidak Setuju: ${tally.tidakSetujuCount}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Color(0xFFDC2626))),
                  ],
                ),
                Row(
                  children: [
                    Container(width: 12, height: 12, decoration: const BoxDecoration(color: Color(0xFF64748B), shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Text('Berkecuali: ${tally.berkecualiCount}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Color(0xFF64748B))),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Advisory Notice Box
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF5FF),
              borderRadius: OrbitSpacing.borderRadiusSm,
              border: Border.all(color: const Color(0xFFE9D5FF)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, size: 16, color: OrbitColors.muniraViolet),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Hasil Undian (Nasihat Mesyuarat): $advisoryOutcome (${tally.setujuCount} Setuju, ${tally.tidakSetujuCount} Tidak Setuju, ${tally.berkecualiCount} Berkecuali). Keputusan rasmi tertakluk kepada pengesahan Pengerusi PGC.',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF581C87), fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Member Rows
          Column(
            children: attendingMembers.map((member) {
              final isRecused = c.recusedMemberNames.contains(member.name);
              final isSecretariat = member.isSecretariat;
              final isObserver = !member.isVotingEligibleRole && !isSecretariat;
              final currentVote = tally.memberVotes[member.name];

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(member.name, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                          Text('${member.role} • ${member.faculty}', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                        ],
                      ),
                    ),
                    if (isSecretariat) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: OrbitSpacing.borderRadiusSm,
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: const Text(
                          'URUS SETIA (BUKAN AHLI MENGUNDI)',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF64748B)),
                        ),
                      ),
                    ] else if (isObserver) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: OrbitSpacing.borderRadiusSm,
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: const Text(
                          'PEMERHATI (BUKAN AHLI MENGUNDI)',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF64748B)),
                        ),
                      ),
                    ] else if (isRecused) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: OrbitSpacing.borderRadiusSm,
                          border: Border.all(color: const Color(0xFFFCA5A5)),
                        ),
                        child: const Text(
                          'TARIK DIRI (DIKECUALIKAN KERANA COI)',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFFB91C1C)),
                        ),
                      ),
                    ] else ...[
                      Wrap(
                        spacing: 6,
                        children: [
                          _buildVoteChip(c.id, member.name, 'Setuju', currentVote == 'Setuju', const Color(0xFF16A34A)),
                          _buildVoteChip(c.id, member.name, 'Tidak Setuju', currentVote == 'Tidak Setuju', const Color(0xFFDC2626)),
                          _buildVoteChip(c.id, member.name, 'Berkecuali', currentVote == 'Berkecuali', const Color(0xFF64748B)),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 12),

          // Chairperson Confirmation Controls
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'PENGESAHAN PENGERUSI:',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF334155)),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.how_to_reg_rounded, size: 16),
                label: const Text('Sahkan Keputusan Berdasarkan Undian'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.muniraViolet,
                  foregroundColor: Colors.white,
                  textStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
                onPressed: () {
                  final outcome = tally.setujuCount >= tally.tidakSetujuCount
                      ? PgcDeliberationOutcome.diperakukan
                      : PgcDeliberationOutcome.tidakDiperakukan;
                  widget.viewModel.recordPgcCaseDeliberation(
                    caseId: c.id,
                    outcome: outcome,
                    notes: 'Keputusan disahkan berdasarkan undian: Setuju ${tally.setujuCount}, Tidak Setuju ${tally.tidakSetujuCount}, Berkecuali ${tally.berkecualiCount}.',
                    recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
                    decisionMethod: 'Undian',
                  );
                },
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0D9488),
                  side: const BorderSide(color: Color(0xFF0D9488)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                onPressed: () => _showAmendmentsDialog(context, c, decisionMethod: 'Undian'),
                child: const Text('Sahkan dengan Pindaan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFD97706),
                  side: const BorderSide(color: Color(0xFFD97706)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                onPressed: () {
                  widget.viewModel.recordPgcCaseDeliberation(
                    caseId: c.id,
                    outcome: PgcDeliberationOutcome.ditangguhkan,
                    notes: 'Keputusan ditangguhkan berdasarkan undian: Setuju ${tally.setujuCount}, Tidak Setuju ${tally.tidakSetujuCount}, Berkecuali ${tally.berkecualiCount}.',
                    recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
                    decisionMethod: 'Undian',
                  );
                },
                child: const Text('Sahkan Ditangguhkan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVoteChip(String caseId, String memberName, String option, bool isSelected, Color activeColor) {
    return ChoiceChip(
      label: Text(option, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: isSelected ? Colors.white : const Color(0xFF334155))),
      selected: isSelected,
      selectedColor: activeColor,
      backgroundColor: const Color(0xFFF1F5F9),
      onSelected: (_) => widget.viewModel.castMemberVote(caseId: caseId, memberName: memberName, voteOption: option),
    );
  }

  void _showAmendmentsDialog(BuildContext context, GovernanceCase c, {String decisionMethod = 'Konsensus'}) {
    final controller = TextEditingController(text: c.pgcDeliberationAmendments ?? '');
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Diperakukan dengan Pindaan (Amendments)'),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Masukkan syarat atau pindaan yang diputuskan oleh ahli mesyuarat:'),
              const SizedBox(height: 10),
              TextField(
                controller: controller,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Contoh: Tajuk perlu diselaraskan dengan had 16 patah perkataan sebelum penyerahan MJPAU.',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0D9488), foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(dialogCtx);
              widget.viewModel.recordPgcCaseDeliberation(
                caseId: c.id,
                outcome: PgcDeliberationOutcome.diperakukanDenganPindaan,
                amendments: controller.text.trim(),
                recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
                decisionMethod: decisionMethod,
              );
            },
            child: const Text('Sahkan Keputusan'),
          ),
        ],
      ),
    );
  }

  void _showAddCoSupervisorDialog(BuildContext context, GovernanceCase c, {bool isMain = false}) {
    final availableCandidates = [
      const AcademicSupervisor(
        name: 'Dr. Wong Mei Yee',
        role: 'PENYELIA BERSAMA',
        faculty: 'Faculty of Education',
        affiliation: 'Internal OUM',
        institutionName: 'Open University Malaysia',
        email: 'mywong@oum.edu.my',
        qualification: 'PhD in Curriculum and Instruction (USM)',
        expertise: 'Curriculum Evaluation, Distance Learning & Research Methods',
        expertiseKeywords: ['Curriculum Evaluation', 'Distance Learning', 'Research Methods'],
        mainSupervisionCount: 1,
        coSupervisionCount: 2,
        capacityStatus: 'Within Institutional Limit (<= 5)',
        coiStatus: 'COI Declaration Verified (No Conflict)',
        isExternal: false,
        cvVersion: 'CV V01',
        cvUrl: 'https://orbit.oum.edu.my/evidence/cv/mywong_v01.pdf',
        appointmentSource: 'PENAMBAHAN PGC',
      ),
      const AcademicSupervisor(
        name: 'Dr. Johnathan Lee',
        role: 'PENYELIA BERSAMA',
        faculty: 'Faculty of Education',
        affiliation: 'External',
        institutionName: 'Universiti Malaya',
        email: 'jlee@um.edu.my',
        qualification: 'PhD in Education Technology (UTM)',
        expertise: 'Smart Classrooms, Instructional Design & Quantitative Analysis',
        expertiseKeywords: ['Smart Classrooms', 'Instructional Design', 'Quantitative Analysis'],
        mainSupervisionCount: 0,
        coSupervisionCount: 1,
        capacityStatus: 'Within Institutional Limit (<= 5)',
        coiStatus: 'COI Declaration Verified (No Conflict)',
        isExternal: true,
        cvVersion: 'CV V01',
        cvUrl: 'https://orbit.oum.edu.my/evidence/cv/jlee_v01.pdf',
        appointmentSource: 'PENAMBAHAN PGC',
      ),
      const AcademicSupervisor(
        name: 'Prof. Madya Dr. Roslan bin Samsudin',
        role: 'PENYELIA BERSAMA',
        faculty: 'School of Educational Studies',
        affiliation: 'External',
        institutionName: 'Universiti Sains Malaysia',
        email: 'roslan@usm.my',
        qualification: 'PhD in Educational Leadership (USM)',
        expertise: 'Educational Management, Quantitative Methodology & Policy',
        expertiseKeywords: ['Educational Leadership', 'Quantitative Methodology', 'Policy'],
        mainSupervisionCount: 2,
        coSupervisionCount: 2,
        capacityStatus: 'Within Institutional Limit (<= 5)',
        coiStatus: 'COI Declaration Verified (No Conflict)',
        isExternal: true,
        cvVersion: 'CV V01',
        cvUrl: 'https://orbit.oum.edu.my/evidence/cv/roslan_v01.pdf',
        appointmentSource: 'PENAMBAHAN PGC',
      ),
      const AcademicSupervisor(
        name: 'Prof. Dr. Azman bin Kassim',
        role: 'PENYELIA BERSAMA',
        faculty: 'Faculty of Education',
        affiliation: 'External',
        institutionName: 'Universiti Teknologi Malaysia',
        email: 'azman.k@utm.my',
        qualification: 'PhD in TVET & STEM Education (UTM)',
        expertise: 'Educational Assessment, STEM Pedagogies & Evaluation',
        expertiseKeywords: ['STEM Pedagogies', 'Educational Assessment'],
        mainSupervisionCount: 2,
        coSupervisionCount: 1,
        capacityStatus: 'Within Institutional Limit (<= 5)',
        coiStatus: 'COI Declaration Verified (No Conflict)',
        isExternal: true,
        cvVersion: 'CV V01',
        cvUrl: 'https://orbit.oum.edu.my/evidence/cv/akassim_v01.pdf',
        appointmentSource: 'PENAMBAHAN PGC',
      ),
      const AcademicSupervisor(
        name: 'Prof. Dr. Norazah Mohd Nordin',
        role: 'PENYELIA BERSAMA',
        faculty: 'Faculty of Education',
        affiliation: 'External',
        institutionName: 'Universiti Kebangsaan Malaysia',
        email: 'norazah@ukm.edu.my',
        qualification: 'PhD in Mobile Learning (UKM)',
        expertise: 'Mobile Learning, Instructional Technology, Digital Innovation',
        expertiseKeywords: ['Mobile Learning', 'Digital Innovation'],
        mainSupervisionCount: 3,
        coSupervisionCount: 1,
        capacityStatus: 'Within Institutional Limit (<= 5)',
        coiStatus: 'COI Declaration Verified (No Conflict)',
        isExternal: true,
        cvVersion: 'CV V01',
        cvUrl: 'https://orbit.oum.edu.my/evidence/cv/norazah_v01.pdf',
        appointmentSource: 'PENAMBAHAN PGC',
      ),
      const AcademicSupervisor(
        name: 'Assoc. Prof. Dr. Zulkifli bin Ismail',
        role: 'PENYELIA BERSAMA',
        faculty: 'Faculty of Education',
        affiliation: 'Internal OUM',
        institutionName: 'Open University Malaysia',
        email: 'zulkifli_ismail@oum.edu.my',
        qualification: 'PhD in Educational Management (UM)',
        expertise: 'Educational Leadership, Organizational Governance & Policy',
        expertiseKeywords: ['Educational Leadership', 'Governance & Policy'],
        mainSupervisionCount: 2,
        coSupervisionCount: 2,
        capacityStatus: 'Within Institutional Limit (<= 5)',
        coiStatus: 'COI Declaration Verified (No Conflict)',
        isExternal: false,
        cvVersion: 'CV V01',
        cvUrl: 'https://orbit.oum.edu.my/evidence/cv/zulkifli_v01.pdf',
        appointmentSource: 'PENAMBAHAN PGC',
      ),
    ];

    AcademicSupervisor selectedCandidate = availableCandidates.first;
    final justificationController = TextEditingController(
      text: isMain
          ? 'Bagi memimpin dan memantau keseluruhan halatuju penyelidikan dan metodologi calon.'
          : 'Bagi memperkukuh sokongan kepakaran dalam metodologi penyelidikan dan analisis data calon.',
    );
    final searchController = TextEditingController();
    String searchQuery = '';
    String? errorMessage;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final filteredCandidates = availableCandidates.where((candidate) {
            if (searchQuery.isEmpty) return true;
            final q = searchQuery.toLowerCase();
            return candidate.name.toLowerCase().contains(q) ||
                candidate.institutionName.toLowerCase().contains(q) ||
                candidate.qualification.toLowerCase().contains(q) ||
                candidate.expertise.toLowerCase().contains(q) ||
                candidate.expertiseKeywords.any((k) => k.toLowerCase().contains(q));
          }).toList();

          return OrbitWindowModal(
            title: isMain
                ? 'Cadangan Pelantikan / Penggantian Penyelia Utama (PGC Deliberation)'
                : 'Cadangan Penambahan Penyelia Bersama (PGC Deliberation)',
            subtitle: 'Calon: ${c.candidateName} (${c.candidateId}) • ${c.programmeShortForm}',
            titleIcon: Icons.person_add_alt_1_rounded,
            versionBadge: 'PGC DELIBERATION',
            statusBadge: isMain ? 'Penyelia Utama' : 'Penyelia Bersama',
            normalMaxWidth: 1040,
            normalMaxHeight: 820,
            enableSelectionArea: true,
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: OrbitSpacing.borderRadiusSm,
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Calon: ${c.candidateName} (${c.candidateId}) • ${c.programmeShortForm}',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: Color(0xFF1E3A8A)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Penyelia Sedia Ada / Dicadangkan: ${c.paper.supervisors.isNotEmpty ? c.paper.supervisors.asMap().entries.map((e) => "${e.value.name} (${c.paper.resolveSupervisorMalayRoleTitleCase(e.value, e.key)})").join(", ") : "Tiada"}',
                          style: const TextStyle(fontSize: 12.5, color: Color(0xFF1E40AF), fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isMain
                              ? 'Pelantikan Penyelia Utama baharu oleh PGC. Penyelia sedia ada akan dipindahkan kepada peranan Penyelia Bersama atau digantikan secara rasmi.'
                              : 'Perakuan penambahan ini akan direkodkan sebagai "PENAMBAHAN PGC" dengan permohonan asal calon dipelihara dalam rekod audit.',
                          style: const TextStyle(fontSize: 12, color: Color(0xFF2563EB), fontStyle: FontStyle.italic),
                        ),
                      ],
                    ),
                  ),
                    const SizedBox(height: 16),

                    // Search Filter Box
                    Row(
                      children: [
                        const Text(
                          'Pilih Ahli Akademik Dari Kolam Profil ORBIT:',
                          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: Color(0xFF0F172A)),
                        ),
                        const Spacer(),
                        Text(
                          '${filteredCandidates.length} Profil Ditemui',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: searchController,
                      decoration: InputDecoration(
                        hintText: 'Cari mengikut nama, universiti, kelayakan, atau bidang kepakaran...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20, color: Color(0xFF64748B)),
                        suffixIcon: searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 18),
                                onPressed: () {
                                  setDialogState(() {
                                    searchController.clear();
                                    searchQuery = '';
                                  });
                                },
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: OrbitSpacing.borderRadiusSm,
                          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                      ),
                      onChanged: (val) {
                        setDialogState(() {
                          searchQuery = val.trim();
                        });
                      },
                    ),
                    const SizedBox(height: 12),

                    // Candidates List
                    if (filteredCandidates.isEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(20),
                        width: double.infinity,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: OrbitSpacing.borderRadiusSm,
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: const Text(
                          'Tiada ahli akademik sepadan dengan carian.',
                          style: TextStyle(fontSize: 13, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                        ),
                      ),
                    ] else ...[
                      ...filteredCandidates.map((candidate) {
                        final isSelected = selectedCandidate.name == candidate.name;
                        final totalLoad = candidate.mainSupervisionCount + candidate.coSupervisionCount;

                        return InkWell(
                          borderRadius: OrbitSpacing.borderRadiusMd,
                          onTap: () {
                            setDialogState(() {
                              selectedCandidate = candidate;
                            });
                          },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFFF0FDF4) : Colors.white,
                              borderRadius: OrbitSpacing.borderRadiusMd,
                              border: Border.all(
                                color: isSelected ? const Color(0xFF16A34A) : const Color(0xFFCBD5E1),
                                width: isSelected ? 2 : 1,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: const Color(0xFF16A34A).withValues(alpha: 0.08),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2, right: 8),
                                      child: Icon(
                                        isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                                        color: isSelected ? const Color(0xFF16A34A) : const Color(0xFF94A3B8),
                                        size: 22,
                                      ),
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                candidate.name,
                                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Color(0xFF0F172A)),
                                              ),
                                            ),
                                            const OrbitBadge(
                                              label: 'PENYELIA BERSAMA / SUPERVISOR 2',
                                              variant: OrbitBadgeVariant.primary,
                                            ),
                                            const SizedBox(width: 6),
                                            OrbitBadge(
                                              label: candidate.affiliation == 'Internal OUM' ? 'Internal OUM' : 'External',
                                              variant: candidate.affiliation == 'Internal OUM' ? OrbitBadgeVariant.secondary : OrbitBadgeVariant.warning,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${candidate.institutionName} • ${candidate.faculty} • ${candidate.qualification}',
                                          style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569), fontWeight: FontWeight.w500),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Bidang: ${candidate.expertise}',
                                          style: const TextStyle(fontSize: 12.5, color: OrbitColors.blueHorizon, fontWeight: FontWeight.w700),
                                        ),
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 4,
                                          crossAxisAlignment: WrapCrossAlignment.center,
                                          children: [
                                            OrbitBadge(
                                              label: 'Beban: ${candidate.mainSupervisionCount} Utama + ${candidate.coSupervisionCount} Bersama = $totalLoad/5 (Dalam Had <= 5)',
                                              variant: OrbitBadgeVariant.info,
                                            ),
                                            const OrbitBadge(
                                              label: 'COI Cleared',
                                              variant: OrbitBadgeVariant.success,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              const Divider(height: 1, color: Color(0xFFE2E8F0)),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  OutlinedButton.icon(
                                    icon: const Icon(Icons.account_box_rounded, size: 15),
                                    label: const Text('Lihat Profil Akademik'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: OrbitColors.blueHorizon,
                                      side: const BorderSide(color: OrbitColors.blueHorizon, width: 1.2),
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                                    ),
                                    onPressed: () => _showAcademicProfileModal(
                                      context,
                                      name: candidate.name,
                                      role: 'Penyelia Bersama (Cadangan PGC)',
                                      institution: candidate.institutionName,
                                      expertise: candidate.expertise,
                                      isExternal: candidate.isExternal,
                                      supervisionLoad: totalLoad,
                                      coiStatus: 'Cleared',
                                      cvVersion: candidate.cvVersion,
                                      cvUrl: candidate.cvUrl,
                                      verifiedBy: 'Encik Hafiz bin Yusof (Secretariat)',
                                      verifiedDate: '25 Sep 2026',
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton.icon(
                                    icon: const Icon(Icons.description_rounded, size: 15),
                                    label: Text('Lihat CV (${candidate.cvVersion})'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF0F172A),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                                    ),
                                    onPressed: () => _showFullCvDocumentModal(
                                      context,
                                      academicName: candidate.name,
                                      institution: candidate.institutionName,
                                      cvVersion: candidate.cvVersion,
                                      cvUrl: candidate.cvUrl,
                                      verifiedBy: 'Encik Hafiz bin Yusof (Secretariat)',
                                      verifiedDate: '25 Sep 2026',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    ],

                    const SizedBox(height: 14),
                    Text(
                      isMain
                          ? 'Justifikasi Pelantikan / Penggantian Penyelia Utama oleh PGC (Mandatori):'
                          : 'Justifikasi Penambahan Penyelia Bersama oleh PGC (Mandatori):',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Justifikasi ini akan direkodkan dalam kertas keputusan PGC, perakuan MJPAU, dan log audit tadbir urus dengan punca "PENAMBAHAN PGC".',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: justificationController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: isMain
                            ? 'Nyatakan justifikasi akademik pelantikan penyelia utama...'
                            : 'Nyatakan justifikasi akademik penambahan penyelia bersama...',
                        errorText: errorMessage,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
            ),
            footer: Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Batal')),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                    label: Text(isMain ? 'Sahkan Pelantikan Penyelia Utama' : 'Sahkan Penambahan Penyelia Bersama'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isMain ? const Color(0xFF1E3A8A) : OrbitColors.blueHorizon,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                    onPressed: () {
                      final justification = justificationController.text.trim();
                      if (justification.isEmpty) {
                        setDialogState(() {
                          errorMessage = 'Sila masukkan justifikasi perakuan.';
                        });
                        return;
                      }
                      Navigator.pop(dialogCtx);
                      if (isMain) {
                        widget.viewModel.addPgcMainSupervisor(
                          caseId: c.id,
                          supervisor: selectedCandidate,
                          justification: justification,
                          recordedBy: _getFacultyDeanName(c),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Penyelia Utama (${selectedCandidate.name}) berjaya ditetapkan untuk perakuan PGC.'),
                            backgroundColor: OrbitColors.success,
                          ),
                        );
                      } else {
                        widget.viewModel.addPgcCoSupervisor(
                          caseId: c.id,
                          supervisor: selectedCandidate,
                          justification: justification,
                          recordedBy: _getFacultyDeanName(c),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Penyelia Bersama (${selectedCandidate.name}) berjaya ditambah untuk perakuan PGC.'),
                            backgroundColor: OrbitColors.success,
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showRemoveSupervisorDialog(BuildContext context, GovernanceCase c, AcademicSupervisor supervisor) {
    final justificationController = TextEditingController(
      text: 'Berdasarkan deliberasi PGC, penyelia digugurkan bagi penstrukturan semula kepakaran mengikut keperluan penyelidikan calon.',
    );
    String? errorMessage;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return OrbitWindowModal(
            title: 'Gugurkan Penyelia Ini (PGC Deliberation)',
            subtitle: 'Calon: ${c.candidateName} (${c.candidateId}) • ${c.programmeShortForm}',
            titleIcon: Icons.person_remove_rounded,
            versionBadge: 'PGC DELIBERATION',
            statusBadge: supervisor.role,
            normalMaxWidth: 650,
            normalMaxHeight: 460,
            enableSelectionArea: true,
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: OrbitSpacing.borderRadiusSm,
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded, size: 28, color: Color(0xFFDC2626)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pengguguran: ${supervisor.name}',
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, color: Color(0xFF991B1B)),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${supervisor.role} • ${supervisor.affiliationDisplay}',
                                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFFB91C1C)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Justifikasi Pengguguran oleh PGC (Mandatori):',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Justifikasi rasmi ini akan direkodkan dalam risalah minit PGC dan dimajukan kepada MJPAU.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: justificationController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Nyatakan sebab pengguguran penyelia ini...',
                      errorText: errorMessage,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            footer: Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Batal')),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.person_remove_rounded, size: 16),
                    label: const Text('Sahkan Pengguguran Penyelia'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                    onPressed: () {
                      final justification = justificationController.text.trim();
                      if (justification.isEmpty) {
                        setDialogState(() {
                          errorMessage = 'Sila masukkan justifikasi pengguguran.';
                        });
                        return;
                      }
                      Navigator.pop(dialogCtx);
                      widget.viewModel.removePgcSupervisor(
                        caseId: c.id,
                        supervisorName: supervisor.name,
                        justification: justification,
                        recordedBy: _getFacultyDeanName(c),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Penyelia ${supervisor.name} telah digugurkan dari kertas perakuan PGC.'),
                          backgroundColor: const Color(0xFFDC2626),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showReopenDecisionDialog(BuildContext context, GovernanceCase c) {
    final controller = TextEditingController();
    String? errorMessage;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.lock_open_rounded, color: Color(0xFFD97706), size: 22),
                SizedBox(width: 8),
                Text('Buka Semula Keputusan Deliberasi PGC', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              ],
            ),
            content: SizedBox(
              width: 500,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: OrbitSpacing.borderRadiusSm,
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'PERINGATAN TADBIR URUS & KAWALAN AUDIT (DEC-403):',
                          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5, color: Color(0xFF92400E)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Keputusan terdahulu (${c.pgcDecisionStatus}) akan diarkibkan dalam log audit bersama identiti pengguna dan cap masa. Keputusan asal TIDAK akan dipadam secara senyap.',
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF78350F), height: 1.35),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Sebab / Justifikasi Pembukaan Semula (Mandatori):',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: controller,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Contoh: Maklumat tambahan berkaitan kepakaran penyelia diterima semasa persidangan...',
                      errorText: errorMessage,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Batal')),
              ElevatedButton.icon(
                icon: const Icon(Icons.lock_open_rounded, size: 16),
                label: const Text('Sahkan Pembukaan Semula'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD97706),
                  foregroundColor: Colors.white,
                  textStyle: const TextStyle(fontWeight: FontWeight.w800),
                ),
                onPressed: () {
                  final reason = controller.text.trim();
                  if (reason.isEmpty) {
                    setDialogState(() {
                      errorMessage = 'Sila masukkan justifikasi pembukaan semula.';
                    });
                    return;
                  }
                  Navigator.pop(dialogCtx);
                  widget.viewModel.reopenPgcCaseDecision(
                    caseId: c.id,
                    reason: reason,
                    reopenedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  void _showReplaceExaminerDialog(BuildContext context, GovernanceCase c, ExaminerNominee ex) {
    final isInternalSlot = !ex.isExternal || ex.roleLabel.contains('DALAM') || ex.role.toLowerCase().contains('dalam');
    final candidatePool = isInternalSlot
        ? const [
            ExaminerNominee(
              name: 'Assoc. Prof. Dr. Faridah binti Ibrahim',
              role: 'Pemeriksa Dalam',
              institution: 'Open University Malaysia',
              designation: 'Associate Professor',
              qualification: 'PhD in Educational Leadership (UM)',
              expertise: 'Educational Leadership & Curriculum Design',
              coiStatus: 'COI Declaration Cleared (No Conflict)',
              isExternal: false,
              cvVersion: 'CV V02',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/faridah_v02.pdf',
              activeEvaluationCount: 2,
              activePdAssessmentCount: 1,
              activeVivaExaminationCount: 1,
              nearestDueDate: '22 Oct 2026',
            ),
            ExaminerNominee(
              name: 'Dr. Rozita binti Abdul Latif',
              role: 'Pemeriksa Dalam',
              institution: 'Open University Malaysia',
              designation: 'Senior Lecturer',
              qualification: 'PhD in Education (UKM)',
              expertise: 'Teacher Professional Development & Pedagogy',
              coiStatus: 'COI Declaration Cleared (No Conflict)',
              isExternal: false,
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/rozita_v01.pdf',
              activeEvaluationCount: 3,
              activePdAssessmentCount: 2,
              activeVivaExaminationCount: 1,
              nearestDueDate: '14 Nov 2026',
            ),
            ExaminerNominee(
              name: 'Prof. Dr. Mansor bin Fadzil',
              role: 'Pemeriksa Dalam',
              institution: 'Open University Malaysia',
              designation: 'Professor',
              qualification: 'PhD in Education & Instructional Tech (Birmingham)',
              expertise: 'Online Learning, Higher Education Governance',
              coiStatus: 'COI Declaration Cleared (No Conflict)',
              isExternal: false,
              cvVersion: 'CV V03',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/mansor_v03.pdf',
              activeEvaluationCount: 4,
              activePdAssessmentCount: 2,
              activeVivaExaminationCount: 2,
              nearestDueDate: '05 Oct 2026',
            ),
          ]
        : const [
            ExaminerNominee(
              name: 'Prof. Dr. Norazah Mohd Nordin',
              role: 'Pemeriksa Luar',
              institution: 'Universiti Kebangsaan Malaysia',
              designation: 'Professor of Education',
              qualification: 'PhD in Education (UKM)',
              expertise: 'TVET, Instructional Technology & Quantitative Research',
              coiStatus: 'COI Declaration Cleared (No Conflict)',
              isExternal: true,
              cvVersion: 'CV V02',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/norazah_v02.pdf',
              activeEvaluationCount: 3,
              activePdAssessmentCount: 1,
              activeVivaExaminationCount: 2,
              nearestDueDate: '12 Oct 2026',
            ),
            ExaminerNominee(
              name: 'Prof. Dr. Azman bin Kassim',
              role: 'Pemeriksa Luar',
              institution: 'Universiti Malaya',
              designation: 'Professor',
              qualification: 'PhD in Educational Management (UM)',
              expertise: 'Educational Governance & Quantitative Methodology',
              coiStatus: 'COI Declaration Cleared (No Conflict)',
              isExternal: true,
              cvVersion: 'CV V02',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/azman_v02.pdf',
              activeEvaluationCount: 2,
              activePdAssessmentCount: 1,
              activeVivaExaminationCount: 1,
              nearestDueDate: '28 Oct 2026',
            ),
            ExaminerNominee(
              name: 'Prof. Dr. Rahimah binti Ahmad',
              role: 'Pemeriksa Luar',
              institution: 'Universiti Sains Malaysia',
              designation: 'Professor',
              qualification: 'PhD in Curriculum Studies (USM)',
              expertise: 'Curriculum Evaluation & Pedagogical Assessment',
              coiStatus: 'COI Declaration Cleared (No Conflict)',
              isExternal: true,
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/rahimah_v01.pdf',
              activeEvaluationCount: 2,
              activePdAssessmentCount: 0,
              activeVivaExaminationCount: 2,
              nearestDueDate: '15 Nov 2026',
            ),
            ExaminerNominee(
              name: 'Assoc. Prof. Dr. Hamidon Katan',
              role: 'Pemeriksa Luar',
              institution: 'Universiti Teknologi Malaysia',
              designation: 'Associate Professor',
              qualification: 'PhD in Educational Psychology (UTM)',
              expertise: 'Educational Measurement & Psychometrics',
              coiStatus: 'COI Declaration Cleared (No Conflict)',
              isExternal: true,
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/hamidon_v01.pdf',
              activeEvaluationCount: 4,
              activePdAssessmentCount: 2,
              activeVivaExaminationCount: 2,
              nearestDueDate: '08 Oct 2026',
            ),
          ];

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => _ReplaceExaminerDialog(
        currentCase: c,
        currentExaminer: ex,
        isInternalSlot: isInternalSlot,
        candidatePool: candidatePool,
        onConfirm: (replacement, reason, justification) {
          widget.viewModel.replacePgcExaminer(
            caseId: c.id,
            originalExaminerName: ex.name,
            replacement: replacement,
            reason: reason,
            justification: justification,
            recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
          );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Pemeriksa ${ex.roleLabel} berjaya digantikan dengan ${replacement.name}. Rekod kesinambungan asal dipelihara.'),
              backgroundColor: OrbitColors.success,
            ),
          );
        },
      ),
    );
  }

  void _showAcademicProfileModal(
    BuildContext context, {
    required String name,
    required String role,
    required String institution,
    required String expertise,
    required bool isExternal,
    required int supervisionLoad,
    required String coiStatus,
    String? cvVersion,
    String? cvUrl,
    String? verifiedBy,
    String? verifiedDate,
  }) {
    final isProfLee = name.contains('Lee') || name.contains('Johnathan');
    final isProfKassim = name.contains('Kassim') || name.contains('Azman');
    final isDrWong = name.contains('David') || name.contains('Wong');
    final isDrTan = name.contains('Charles') || name.contains('Tan');
    final isDrEvans = name.contains('Evans') || name.contains('Rachel');

    final phdSupervision = isProfLee
        ? '4 Ongoing · 8 Completed'
        : (isProfKassim
            ? '3 Ongoing · 6 Completed'
            : (isDrWong
                ? '2 Ongoing · 5 Completed'
                : (isDrTan
                    ? '2 Ongoing · 4 Completed'
                    : (isDrEvans ? '3 Ongoing · 7 Completed' : 'Data not yet available/verified'))));

    final masterSupervision = isProfLee
        ? '2 Ongoing · 14 Completed'
        : (isProfKassim
            ? '1 Ongoing · 10 Completed'
            : (isDrWong
                ? '3 Ongoing · 11 Completed'
                : (isDrTan
                    ? '1 Ongoing · 8 Completed'
                    : (isDrEvans ? '2 Ongoing · 12 Completed' : 'Data not yet available/verified'))));

    final examinationExp = isProfLee
        ? '15 External Examinations (UM, UKM, USM) & 8 PD Assessments'
        : (isProfKassim
            ? '12 External Examinations (UTM, UPM) & 6 PD Assessments'
            : (isDrWong
                ? '8 External Examinations (UPM, UiTM) & 5 PD Assessments'
                : (isDrTan
                    ? '9 External Examinations (USM, MMU) & 4 PD Assessments'
                    : (isDrEvans ? '14 External Examinations (Monash, UM) & 7 PD Assessments' : 'Data not yet available/verified'))));

    final publications = isProfLee
        ? [
            '1. Lee, J. et al. (2025). "Adaptive Learning Analytics in Distance Higher Education," Journal of Educational Technology, 42(3), 210-228.',
            '2. Lee, J. & Rahman, A. (2024). "Scaffolding Research Competency via Virtual Learning Platforms," Distance Education Review, 38(1), 45-62.',
            '3. Lee, J. (2023). "Institutional Frameworks for Digital Thesis Supervision," Higher Ed Governance, 19(4), 312-330.',
          ]
        : (isProfKassim
            ? [
                '1. Kassim, A. & Othman, S. (2025). "Federated Learning Privacy Protocols in Cloud Education," IEEE Trans. Info Forensics, 20(2), 115-130.',
                '2. Kassim, A. (2024). "Differential Privacy in Student Learning Portals," Security & Communication Networks, 2024, Art. 881204.',
                '3. Kassim, A. et al. (2023). "Secure Multi-Party Computation for Academic Repositories," Computers & Security, 112, 102511.',
              ]
            : (isDrWong
                ? [
                    '1. Wong, D. & Tan, L. (2025). "Dynamic Supply Chain Agility in Post-Pandemic ASEAN," Int. J. Production Economics, 260, 108842.',
                    '2. Wong, D. (2024). "Digital Twin Applications in Regional Distribution Strategy," Supply Chain Management, 29(4), 512-529.',
                  ]
                : (isDrTan
                    ? [
                        '1. Tan, C. et al. (2025). "Byzantine Fault Tolerance in Scalable Educational Microservices," ACM Trans. Computer Systems, 41(1), 1-28.',
                        '2. Tan, C. & Lim, K. (2024). "Distributed Consensus Overhead in Edge Learning Nodes," IEEE TPDS, 35(6), 1045-1058.',
                      ]
                    : [
                        '1. Evans, R. (2025). "Curriculum Co-Creation in Lifelong Learning Contexts," Studies in Continuing Education, 47(2), 180-199.',
                        '2. Evans, R. & Hashim, M. (2024). "Assessing Deep Work in Online Postgraduate Cohorts," Assessment & Evaluation in HE, 49(5), 620-638.',
                      ])));

    showDialog(
      context: context,
      builder: (dialogCtx) => OrbitWindowModal(
        title: 'ACADEMIC PROFILE DOSSIER — $name',
        subtitle: '$institution · $expertise',
        titleIcon: Icons.account_box_rounded,
        versionBadge: cvVersion ?? 'CV V01',
        statusBadge: isExternal ? 'External Academic' : 'Internal OUM',
        statusBadgeVariant: isExternal ? OrbitBadgeVariant.warning : OrbitBadgeVariant.primary,
        normalMaxWidth: 1080,
        normalMaxHeight: 780,
        enableSelectionArea: true,
        onClose: () => Navigator.pop(dialogCtx),
        footer: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogCtx),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F172A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              ),
              child: const Text('Tutup (Close Snapshot)'),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                      borderRadius: OrbitSpacing.borderRadiusMd,
                    ),
                    child: const Icon(Icons.account_box_rounded, color: OrbitColors.blueHorizon, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'ACADEMIC PROFILE SNAPSHOT',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF0F172A), letterSpacing: 0.3),
                            ),
                            const Spacer(),
                            const OrbitBadge(
                              label: 'CV VERIFIED',
                              variant: OrbitBadgeVariant.success,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          name,
                          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: OrbitColors.blueHorizon),
                        ),
                        Text(
                          '$role • $institution',
                          style: const TextStyle(fontSize: 14, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

                const Divider(height: 24, thickness: 1, color: Color(0xFFE2E8F0)),

                // Structured Metrics Grid
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: OrbitSpacing.borderRadiusMd,
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildMetricRow('Field of Expertise:', expertise, isHighlight: true),
                      const SizedBox(height: 8),
                      _buildMetricRow('PhD Supervision:', phdSupervision),
                      const SizedBox(height: 8),
                      _buildMetricRow('Master Supervision:', masterSupervision),
                      const SizedBox(height: 8),
                      _buildMetricRow('PD / Examination Experience:', examinationExp),
                      const SizedBox(height: 8),
                      _buildMetricRow('Current OUM Supervision Load:', '$supervisionLoad active candidate(s) (Within Limit ≤ 5)'),
                      const SizedBox(height: 8),
                      _buildMetricRow('COI Status:', 'Cleared — No Conflict of Interest', isSuccess: true),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Relevant Publications
                const Text(
                  'Relevant Publications Aligned to Research Area:',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: OrbitSpacing.borderRadiusMd,
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: publications.map((pub) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        pub,
                        style: const TextStyle(fontSize: 13.5, color: Color(0xFF334155), height: 1.4),
                      ),
                    )).toList(),
                  ),
                ),

                const SizedBox(height: 16),

                // Document Verification & Clickable Full CV Action
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: OrbitSpacing.borderRadiusSm,
                    border: Border.all(color: const Color(0xFFBBF7D0)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.verified_rounded, size: 22, color: Color(0xFF16A34A)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Academic Evidence Verified by ${verifiedBy ?? "Encik Hafiz bin Yusof (Secretariat)"}',
                              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Color(0xFF166534)),
                            ),
                            Text(
                              'Verification Timestamp: ${verifiedDate ?? "25 Sep 2026"}',
                              style: const TextStyle(fontSize: 12.5, color: Color(0xFF15803D)),
                            ),
                          ],
                        ),
                      ),
                      if (cvUrl != null && cvUrl.isNotEmpty) ...[
                        ElevatedButton.icon(
                          icon: const Icon(Icons.file_open_rounded, size: 16),
                          label: Text('Lihat CV Penuh — ${cvVersion ?? "CV V01"}'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF16A34A),
                            foregroundColor: Colors.white,
                            textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          ),
                          onPressed: () {
                            Navigator.pop(dialogCtx);
                            _showFullCvDocumentModal(
                              context,
                              academicName: name,
                              institution: institution,
                              cvVersion: cvVersion ?? 'CV V01',
                              cvUrl: cvUrl,
                              verifiedBy: verifiedBy,
                              verifiedDate: verifiedDate,
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // Close Button
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(dialogCtx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F172A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                    child: const Text('Tutup (Close Snapshot)'),
                  ),
                ),
              ],
            ),
          ),
        ),
    );
  }

  void _showFullCvDocumentModal(
    BuildContext context, {
    required String academicName,
    required String institution,
    required String cvVersion,
    required String cvUrl,
    String? verifiedBy,
    String? verifiedDate,
  }) {
    AssessorCvViewerModal.show(
      context,
      name: academicName,
      institution: institution,
      cvFileName: cvUrl.isNotEmpty ? cvUrl : null,
    );
  }

  Widget _buildMetricRow(String label, String value, {bool isHighlight = false, bool isSuccess = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 230,
          child: Text(
            label,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF475569)),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: isHighlight
                  ? OrbitColors.blueHorizon
                  : (isSuccess ? const Color(0xFF16A34A) : const Color(0xFF0F172A)),
            ),
          ),
        ),
      ],
    );
  }

  void _showPgcDeliberationClosureDialog(BuildContext context) {
    final pgcCases = widget.viewModel.currentPgcCycleCases;
    final totalCases = pgcCases.length;
    final pendingCases = pgcCases.where((c) => c.pgcOutcome == PgcDeliberationOutcome.pending).toList();
    final pendingCount = pendingCases.length;
    final diperakukan = pgcCases.where((c) => c.pgcOutcome == PgcDeliberationOutcome.diperakukan).length;
    final diperakukanDenganPindaan = pgcCases.where((c) => c.pgcOutcome == PgcDeliberationOutcome.diperakukanDenganPindaan).length;
    final ditangguhkan = pgcCases.where((c) => c.pgcOutcome == PgcDeliberationOutcome.ditangguhkan).length;
    final tidakDiperakukan = pgcCases.where((c) => c.pgcOutcome == PgcDeliberationOutcome.tidakDiperakukan).length;
    final readyForMjpauCases = pgcCases.where((c) => c.isReadyForMjpau).toList();
    final readyForMjpau = readyForMjpauCases.length;
    final isBlocked = pendingCount > 0;

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.gavel_rounded, color: OrbitColors.blueHorizon, size: 24),
            SizedBox(width: 8),
            Text('PGC Deliberation Session Closure (Cycle 09/2026)'),
          ],
        ),
        content: SizedBox(
          width: 620,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Summary of PGC Deliberation Decisions:',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _buildClosureMetricTile('Total Cases', '$totalCases', const Color(0xFF0F172A), Icons.assignment_outlined),
                  _buildClosureMetricTile('Endorsed', '$diperakukan', const Color(0xFF16A34A), Icons.check_circle_outline_rounded),
                  _buildClosureMetricTile('With Amendments', '$diperakukanDenganPindaan', const Color(0xFF0D9488), Icons.edit_note_rounded),
                  _buildClosureMetricTile('Deferred', '$ditangguhkan', const Color(0xFFD97706), Icons.pause_circle_outline_rounded),
                  _buildClosureMetricTile('Not Endorsed', '$tidakDiperakukan', const Color(0xFFDC2626), Icons.cancel_outlined),
                  _buildClosureMetricTile(
                    'Pending Decision',
                    '$pendingCount',
                    pendingCount > 0 ? const Color(0xFFDC2626) : const Color(0xFF64748B),
                    Icons.pending_actions_rounded,
                  ),
                  _buildClosureMetricTile('Ready for MJPAU', '$readyForMjpau', const Color(0xFF2563EB), Icons.send_rounded),
                ],
              ),
              const SizedBox(height: 16),
              if (isBlocked) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: OrbitSpacing.borderRadiusSm,
                    border: Border.all(color: const Color(0xFFFCA5A5)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.block_rounded, size: 18, color: Color(0xFFDC2626)),
                          SizedBox(width: 8),
                          Text(
                            'SESSION CLOSURE BLOCKED',
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: Color(0xFF991B1B)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'There are $pendingCount undecided cases (${pendingCases.map((p) => p.candidateName).join(', ')}). All scheduled cases must be decided (Endorsed, Endorsed with Amendments, Deferred, or Not Endorsed) before closing PGC deliberation.',
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF7F1D1D), height: 1.35),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: OrbitSpacing.borderRadiusSm,
                    border: Border.all(color: const Color(0xFF86EFAC)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline_rounded, size: 18, color: Color(0xFF16A34A)),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Eligible cases will be staged into the draft MJPAU Master Committee Paper for submission to MJPAU Secretariat.',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF15803D)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
          ElevatedButton.icon(
            icon: const Icon(Icons.send_rounded, size: 16),
            label: Text(isBlocked ? 'Resolve All Case Decisions' : 'Generate MJPAU Paper'),
            style: ElevatedButton.styleFrom(
              backgroundColor: isBlocked ? const Color(0xFF94A3B8) : OrbitColors.blueHorizon,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            ),
            onPressed: isBlocked
                ? null
                : () {
                    Navigator.pop(dialogCtx);
                    widget.viewModel.closePgcDeliberation(cycleCode: 'PGC Cycle 09/2026');
                    _showClosureCompletionDialog(context, readyForMjpau);
                  },
          ),
        ],
      ),
    );
  }

  void _showClosureCompletionDialog(BuildContext context, int readyCount) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.verified_rounded, color: OrbitColors.success, size: 26),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'PGC Deliberation Closed Successfully',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 540,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'PGC Deliberation Session Closed & Locked',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: Color(0xFF334155)),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PGC Master Paper has been locked as an official immutable snapshot record. Draft MJPAU Paper ${GovernanceMeetingHelper.formatMeetingNumber(widget.viewModel.activeMjpauCycleCode)} (V01) has been generated according to university standards.',
                      style: const TextStyle(fontSize: 12.5, color: Color(0xFF1E293B), height: 1.4),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'A total of $readyCount eligible cases have been included in the MJPAU paper for transmission to the MJPAU Secretariat.',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF2563EB)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton.icon(
            icon: const Icon(Icons.arrow_back_rounded, size: 16),
            label: const Text('Return to Governance Centre'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF475569),
              side: const BorderSide(color: Color(0xFFCBD5E1)),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
            ),
            onPressed: () {
              Navigator.pop(dialogCtx);
              widget.onClose?.call();
            },
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.description_rounded, size: 16),
            label: const Text('View Generated MJPAU Paper'),
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbitColors.blueHorizon,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            ),
            onPressed: () {
              Navigator.pop(dialogCtx);
              setState(() {
                _currentDocType = 'master_agenda';
                _currentDocId = 'mjpau_${widget.viewModel.activeMjpauCycleCode}';
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildClosureMetricTile(String label, String value, Color color, IconData icon) {
    return Container(
      width: 180,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color)),
                Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: color)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReplaceExaminerDialog extends StatefulWidget {
  const _ReplaceExaminerDialog({
    required this.currentCase,
    required this.currentExaminer,
    required this.isInternalSlot,
    required this.candidatePool,
    required this.onConfirm,
  });

  final GovernanceCase currentCase;
  final ExaminerNominee currentExaminer;
  final bool isInternalSlot;
  final List<ExaminerNominee> candidatePool;
  final void Function(ExaminerNominee replacement, String reason, String? justification) onConfirm;

  @override
  State<_ReplaceExaminerDialog> createState() => _ReplaceExaminerDialogState();
}

class _ReplaceExaminerDialogState extends State<_ReplaceExaminerDialog> {
  static const List<String> kReasons = [
    'Cuti Sabatikal',
    'Bersara / Tamat Perkhidmatan',
    'Tidak Bersedia / Menolak Pelantikan',
    'Tidak Tersedia Dalam Tempoh Diperlukan',
    'Beban Penilaian / Pemeriksaan Semasa Tinggi',
    'Konflik Kepentingan',
    'Kesesuaian Bidang Kepakaran',
    'Lain-lain',
  ];

  String _selectedReason = 'Kesesuaian Bidang Kepakaran';
  final TextEditingController _justificationController = TextEditingController();
  ExaminerNominee? _selectedCandidate;
  String _searchQuery = '';

  @override
  void dispose() {
    _justificationController.dispose();
    super.dispose();
  }

  bool get _canSubmit {
    if (_selectedCandidate == null) return false;
    if (_selectedReason == 'Lain-lain') {
      return _justificationController.text.trim().isNotEmpty;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final filteredCandidates = widget.candidatePool.where((c) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return c.name.toLowerCase().contains(q) ||
          c.institution.toLowerCase().contains(q) ||
          c.expertise.toLowerCase().contains(q);
    }).toList();

    return OrbitWindowModal(
      title: 'Ganti Pemeriksa Viva Voce — ${widget.currentExaminer.roleLabel}',
      subtitle: 'Calon: ${widget.currentCase.candidateName} (${widget.currentCase.candidateId}) • ${widget.isInternalSlot ? "Slot Pemeriksa Dalam (OUM)" : "Slot Pemeriksa Luar"}',
      titleIcon: Icons.swap_horiz_rounded,
      statusBadge: widget.isInternalSlot ? 'Slot Dalaman (OUM)' : 'Slot Pemeriksa Luar',
      statusBadgeVariant: OrbitBadgeVariant.warning,
      normalMaxWidth: 1080,
      normalMaxHeight: 820,
      enableSelectionArea: true,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Current Proposed Examiner Card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: OrbitSpacing.borderRadiusMd,
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Text(
                                'PEMERIKSA CADANGAN SEMASA (KONTINUITI PD):',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF64748B), letterSpacing: 0.5),
                              ),
                              Spacer(),
                              OrbitBadge(
                                label: 'PENILAI PD TERDAHULU — CADANGAN PEMERIKSA VIVA',
                                variant: OrbitBadgeVariant.primary,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.currentExaminer.name,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${widget.currentExaminer.institution} • ${widget.currentExaminer.roleLabel}',
                            style: const TextStyle(fontSize: 13.5, color: Color(0xFF475569), fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Bidang Kepakaran: ${widget.currentExaminer.expertise}',
                            style: const TextStyle(fontSize: 13, color: OrbitColors.blueHorizon, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Beban Penilaian Semasa: ${widget.currentExaminer.activeEvaluationCount} tugasan aktif (Penilai PD: ${widget.currentExaminer.activePdAssessmentCount} · Viva: ${widget.currentExaminer.activeVivaExaminationCount}) • Tarikh akhir terdekat: ${widget.currentExaminer.nearestDueDate}',
                            style: const TextStyle(fontSize: 12.5, color: Color(0xFF16A34A), fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Replacement Reason
                    const Text(
                      'Sebab Penggantian Pemeriksa (Wajib Dipilih)',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        borderRadius: OrbitSpacing.borderRadiusMd,
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                        color: Colors.white,
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedReason,
                          isExpanded: true,
                          items: kReasons.map((r) => DropdownMenuItem(
                            value: r,
                            child: Text(r, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                          )).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedReason = val);
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Justification TextField
                    Text(
                      _selectedReason == 'Lain-lain'
                          ? 'Justifikasi Terperinci Penggantian (Wajib untuk "Lain-lain")'
                          : 'Catatan / Justifikasi Tambahan PGC (Pilihan)',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _justificationController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: _selectedReason == 'Lain-lain'
                            ? 'Nyatakan justifikasi dan asas pertimbangan PGC menggantikan pemeriksa ini...'
                            : 'Masukkan catatan tambahan jika perlu...',
                        hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                        border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusMd),
                        contentPadding: const EdgeInsets.all(12),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 16),

                    // Search & Select Replacement Candidate
                    Row(
                      children: [
                        Text(
                          'Pilih Calon Pemeriksa Pengganti (${widget.isInternalSlot ? "Akademik Dalaman OUM" : "Akademik Luar"})',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Color(0xFF0F172A)),
                        ),
                        const Spacer(),
                        SizedBox(
                          width: 260,
                          height: 36,
                          child: TextField(
                            decoration: InputDecoration(
                              hintText: 'Cari nama, institusi, kepakaran...',
                              hintStyle: const TextStyle(fontSize: 12),
                              prefixIcon: const Icon(Icons.search_rounded, size: 16),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                              border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                            ),
                            onChanged: (val) => setState(() => _searchQuery = val),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Candidate List
                    ...filteredCandidates.map((candidate) {
                      final isSelected = _selectedCandidate?.name == candidate.name;
                      return InkWell(
                        onTap: () => setState(() => _selectedCandidate = candidate),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFFEFF6FF) : Colors.white,
                            borderRadius: OrbitSpacing.borderRadiusMd,
                            border: Border.all(
                              color: isSelected ? OrbitColors.blueHorizon : const Color(0xFFE2E8F0),
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
                                color: isSelected ? OrbitColors.blueHorizon : const Color(0xFF94A3B8),
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          candidate.name,
                                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: Color(0xFF0F172A)),
                                        ),
                                        OrbitBadge(
                                          label: candidate.isExternal ? 'External' : 'Internal OUM',
                                          variant: candidate.isExternal ? OrbitBadgeVariant.warning : OrbitBadgeVariant.secondary,
                                        ),
                                        const OrbitBadge(label: 'COI Cleared', variant: OrbitBadgeVariant.success),
                                        const OrbitBadge(label: 'CV Verified', variant: OrbitBadgeVariant.success),
                                        if (candidate.isHighWorkload)
                                          const OrbitBadge(label: 'BEBAN PENILAIAN TINGGI', variant: OrbitBadgeVariant.warning),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${candidate.institution} • ${candidate.qualification}',
                                      style: const TextStyle(fontSize: 13, color: Color(0xFF475569), fontWeight: FontWeight.w600),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Bidang: ${candidate.expertise}',
                                      style: const TextStyle(fontSize: 12.5, color: OrbitColors.blueHorizon, fontWeight: FontWeight.w600),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Beban Penilaian: ${candidate.activeEvaluationCount} aktif (PD: ${candidate.activePdAssessmentCount} · Viva: ${candidate.activeVivaExaminationCount}) • Tarikh akhir terdekat: ${candidate.nearestDueDate}',
                                      style: const TextStyle(fontSize: 12, color: Color(0xFF16A34A), fontWeight: FontWeight.w700),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
      footer: Container(
        padding: const EdgeInsets.all(OrbitSpacing.md),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Batal'),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              icon: const Icon(Icons.check_rounded, size: 16),
              label: const Text('Sahkan Penggantian Pemeriksa (PGC)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD97706),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
              ),
              onPressed: _canSubmit
                  ? () {
                      widget.onConfirm(
                        _selectedCandidate!,
                        _selectedReason,
                        _justificationController.text.trim().isEmpty ? null : _justificationController.text.trim(),
                      );
                      Navigator.of(context).pop();
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
