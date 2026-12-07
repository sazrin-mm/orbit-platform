import '../../auth/doctoral_workspace.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'widgets/synthetic_supervision_panel.dart';
import '../../../config/institution_config.dart';
import '../../../canonical/registries/organisational_assignment_resolver.dart';
import '../../../canonical/services/supervision_handoff_execution_service.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../shared/services/file_service/orbit_file_preview_modal.dart';
import '../../../shared/services/file_service/orbit_platform_file.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../../shared/widgets/orbit_chat_composer.dart';
import '../../applications/data/pgr12_1_uat_fixture.dart';
import '../../applications/models/application_models.dart';
import '../../applications/view_models/applications_view_model.dart';
import '../models/academic_profile_models.dart';
import '../models/academic_report_forms.dart';
import '../models/supervisee_models.dart';
import '../models/supervision_capacity_policy.dart';
import 'widgets/academic_workspace_header.dart';
import 'widgets/correction_matrix_modal.dart';
import 'widgets/oum_cv_preview_modal.dart';
import 'widgets/pgr12_1_supervisor_report_modal.dart';
import 'widgets/pgr12_2_supervisor_report_modal.dart';
import 'widgets/research_ethics_dossier_modal.dart';
import 'widgets/pre_nomination_inquiries_view.dart';
import 'widgets/supervisee_detail_drawer.dart';
import 'widgets/supervision_meeting_modal.dart';
import 'widgets/supervision_video_call_modal.dart';
import '../../candidate/data/pre_nomination_inquiry_repository.dart';

/// Converts a supervisor workspace tab index (0..9) to its canonical URL query slug.
String supervisorTabToSlug(int index) {
  switch (index) {
    case 1:
      return 'calendar_meet';
    case 2:
      return 'appointments';
    case 3:
      return 'nominations';
    case 4:
      return 'community';
    case 5:
      return 'pgr12_1';
    case 6:
      return 'pgr12_2';
    case 7:
      return 'pgr11_3';
    case 8:
      return 'pgr09_2';
    case 9:
      return 'pre_nomination_inquiries';
    case 0:
    default:
      return 'overview';
  }
}

/// Converts a canonical URL query slug to its supervisor workspace tab index (0..9).
int supervisorSlugToTab(String? slug) {
  if (slug == null || slug.isEmpty) return 0;
  final normalized = slug.toLowerCase().replaceAll('-', '_');
  switch (normalized) {
    case 'calendar_meet':
    case 'calendar':
      return 1;
    case 'appointments':
    case 'letters':
      return 2;
    case 'nominations':
    case 'pgr01_pgr02':
      return 3;
    case 'community':
    case 'announcements':
      return 4;
    case 'pgr12_1':
      return 5;
    case 'pgr12_2':
      return 6;
    case 'pgr11_3':
      return 7;
    case 'pgr09_2':
      return 8;
    case 'pre_nomination_inquiries':
    case 'prospective_inquiries':
    case 'inquiries':
      return 9;
    case 'overview':
    default:
      return 0;
  }
}

/// Authoritative Supervisor Workspace for ORBIT V1 (Wave 2R).
///
/// Features:
/// 1. Academic Workspace Navy Header with dynamic MJPAU capacity indicator
/// 2. 9 Canonical Sub-Tabs (0..8):
///    0: Overview (Active Supervisees Docket, Search, Filtering, Quick Actions, Contextual Workbench)
///    1: Calendar & Meet (Supervision Meeting Schedules, Google Meet Sync)
///    2: Appointments & Letters (Two-Pane MJPAU Appointments List & Official Letterhead Preview)
///    3: PGR01/PGR02 Nominations (Nomination Review Queue & Accept/Decline)
///    4: All Supervisees Group Chat & Meet
///    5: PGR12-1 Proposal Defence Recommendation (Canonical PGR12-1 Readiness Gate)
///    6: PGR12-2 Viva Recommendation (Canonical PGR12-2 Thesis Endorsement Gate)
///    7: PGR11-3 Verification (Post-PD Minor Corrections Amendment Matrix Verification)
///    8: PGR09-2 Verification (Post-Viva Thesis Corrections Amendment Matrix Verification)
class SupervisorWorkspaceView extends StatefulWidget {
  const SupervisorWorkspaceView({
    super.key,
    required this.viewModel,
    this.syntheticSupervision,
    this.supervisorName,
    this.supervisorId,
    this.onNavigateToRoute,
    this.initialTab = 0,
    this.targetCandidateId,
  });

  final ApplicationsViewModel viewModel;
  final SyntheticSupervisionSession? syntheticSupervision;
  final String? supervisorName;
  final String? supervisorId;
  final ValueChanged<String>? onNavigateToRoute;
  final int initialTab;
  final String? targetCandidateId;

  @override
  State<SupervisorWorkspaceView> createState() => _SupervisorWorkspaceViewState();
}

class _SupervisorWorkspaceViewState extends State<SupervisorWorkspaceView> {
  late int _activeTab;
  String? _targetCandidateId;
  final ScrollController _tabScrollController = ScrollController();
  String _searchQuery = '';
  String _stageFilter = 'All Stages';
  DynamicSuperviseeRecord? _selectedSupervisee;
  String? _targetInquiryCandidateId;
  int _selectedAppointmentIndex = 0;
  int _selectedCalendarDay = 23;
  int _calendarViewMode = 0; // 0: Month + Agenda, 1: Agenda Only

  String get _activeSupervisorName =>
      widget.supervisorName ?? InstitutionConfig.activeProfile.displayName;

  bool get _isCoSupervisor =>
      InstitutionConfig.activeProfile.isCoSupervisor;

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab.clamp(0, 9);
    _targetCandidateId = widget.targetCandidateId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToActiveTab();
    });
  }

  @override
  void didUpdateWidget(covariant SupervisorWorkspaceView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.targetCandidateId != oldWidget.targetCandidateId) {
      _targetCandidateId = widget.targetCandidateId;
    }
    if (widget.initialTab != oldWidget.initialTab && widget.initialTab != _activeTab) {
      setState(() {
        _activeTab = widget.initialTab.clamp(0, 9);
        _selectedSupervisee = null;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToActiveTab();
      });
    }
  }

  @override
  void dispose() {
    _tabScrollController.dispose();
    super.dispose();
  }

  void _scrollToActiveTab() {
    if (!_tabScrollController.hasClients) return;
    // Tabs 0..4 fit comfortably within the viewport on standard desktop screens.
    // Only scroll if the active tab is further to the right.
    final double targetOffset;
    if (_activeTab <= 4) {
      targetOffset = 0.0;
    } else {
      targetOffset = ((_activeTab - 4) * 160.0).clamp(0.0, _tabScrollController.position.maxScrollExtent);
    }
    if ((_tabScrollController.offset - targetOffset).abs() > 10.0) {
      _tabScrollController.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final verified = DoctoralWorkspaceScope.maybeOf(context);
    if (verified != null) return DoctoralWorkspaceRecords(scope: verified);
    if (widget.syntheticSupervision case final session?) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        child: SyntheticSupervisionPanel(
          session: session,
          surface: SupervisionSurface.supervisor,
          title: 'Supervisees',
        ),
      );
    }
    return AnimatedBuilder(
      animation: Listenable.merge([
        widget.viewModel,
        SupervisionHandoffExecutionService.instance,
      ]),
      builder: (context, _) {
        final supervisees = widget.viewModel.getDynamicSupervisees(_activeSupervisorName);
        final pendingActions = widget.viewModel.getPendingSupervisorActions(_activeSupervisorName);

        final filteredSupervisees = supervisees.where((s) {
          if (_stageFilter != 'All Stages') {
            if (_stageFilter == 'Correction Stage' && s.correctionProgress == null) return false;
            if (_stageFilter == 'Proposal Stage' && !s.currentStage.toLowerCase().contains('proposal')) return false;
            if (_stageFilter == 'Viva Voce' && !s.currentStage.toLowerCase().contains('viva')) return false;
          }
          if (_searchQuery.isNotEmpty) {
            final q = _searchQuery.toLowerCase();
            return s.name.toLowerCase().contains(q) ||
                s.candidateId.toLowerCase().contains(q) ||
                s.programme.toLowerCase().contains(q) ||
                s.researchTitle.toLowerCase().contains(q);
          }
          return true;
        }).toList();

        return Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Navy Header
                  _buildWorkspaceHeader(supervisees, pendingActions),

                  const SizedBox(height: OrbitSpacing.lg),

                  // 2. Secondary Quick-Navigation Tab Bar (12 Tabs)
                  _buildSubTabBar(pendingActions.length, supervisees),

                  const SizedBox(height: OrbitSpacing.lg),

                  // 3. Tab Body
                  _buildTabContent(supervisees, filteredSupervisees, pendingActions),
                ],
              ),
            ),

            // Supervisee Detail Drawer (Candidate Supervisory Workbench)
            if (_selectedSupervisee != null)
              Positioned.fill(
                child: SuperviseeDetailDrawer(
                  viewModel: widget.viewModel,
                  candidateName: _selectedSupervisee!.name,
                  candidateId: _selectedSupervisee!.candidateId,
                  programme: _selectedSupervisee!.programme,
                  faculty: _selectedSupervisee!.faculty,
                  intake: _selectedSupervisee!.intake,
                  researchTitle: _selectedSupervisee!.researchTitle,
                  currentStage: _selectedSupervisee!.currentStage,
                  supervisors: _selectedSupervisee!.supervisors,
                  supervisorName: _activeSupervisorName,
                  correctionProgress: _selectedSupervisee!.correctionProgress,
                  onClose: () => setState(() => _selectedSupervisee = null),
                  onNavigateToRoute: (route) {
                    final selectedCandidateId = _selectedSupervisee?.candidateId ??
                        Uri.tryParse(route)?.queryParameters['candidate'] ??
                        'CGS-2026-PROP';
                    setState(() {
                      _selectedSupervisee = null;
                      if (route.contains('tab=pgr12_1')) {
                        _activeTab = 5;
                        _targetCandidateId = selectedCandidateId;
                      }
                    });
                    _scrollToActiveTab();
                    widget.onNavigateToRoute?.call(route);
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildWorkspaceHeader(
    List<DynamicSuperviseeRecord> supervisees,
    List<ApplicationCase> pendingActions,
  ) {
    final mainCount = supervisees.where((s) => s.isMainSupervisor).length;
    final coCount = supervisees.where((s) => !s.isMainSupervisor).length;
    final totalLoad = mainCount + coCount;

    final academicProfile = AcademicProfileRepository.getProfileByName(_activeSupervisorName);

    final capacityReport = SupervisionCapacityPolicy.evaluate(
      rankOrName: academicProfile.academicRank,
      activeCount: totalLoad,
    );

    return AcademicWorkspaceHeader(
      title: 'SUPERVISION WORKSPACE',
      subtitle: 'Academic Identity: $_activeSupervisorName · ${academicProfile.authenticPrimaryFaculty}',
      portalModeBadge: _isCoSupervisor ? 'CO-SUPERVISOR DESK' : 'MAIN SUPERVISOR DESK',
      statusMetrics: [
        HeaderMetricItem(
          label: 'Supervision Load',
          value: (capacityReport.maxCapacity ?? academicProfile.maxDoctoralCapacity) != null
              ? '$totalLoad / ${capacityReport.maxCapacity ?? academicProfile.maxDoctoralCapacity} Active'
              : '$totalLoad Active (Verification Required)',
          valueColor: const Color(0xFF00C7B5),
          dotColor: const Color(0xFF00C7B5),
        ),
        HeaderMetricItem(
          label: 'Available Capacity',
          value: (capacityReport.availableCapacity ?? academicProfile.availableDoctoralCapacity) != null
              ? '${capacityReport.availableCapacity ?? academicProfile.availableDoctoralCapacity} Places'
              : 'Verification Required',
          valueColor: const Color(0xFF38BDF8),
          dotColor: const Color(0xFF38BDF8),
        ),
        HeaderMetricItem(
          label: 'Supervision Status',
          value: capacityReport.status == CapacityStatus.verificationRequired
              ? (academicProfile.maxDoctoralCapacity != null && totalLoad < academicProfile.maxDoctoralCapacity!
                  ? CapacityStatus.available.label
                  : CapacityStatus.verificationRequired.label)
              : capacityReport.status.label,
          valueColor: const Color(0xFF00C7B5),
          dotColor: const Color(0xFF00C7B5),
        ),
        HeaderMetricItem(
          label: 'Supervisory Distribution',
          value: '$mainCount Main · $coCount Co-Supervisor',
        ),
        HeaderMetricItem(
          label: 'Pending Academic Actions',
          value: '${pendingActions.length} Pending',
          valueColor: pendingActions.isNotEmpty ? const Color(0xFFFBBF24) : const Color(0xFF00C7B5),
          dotColor: pendingActions.isNotEmpty ? const Color(0xFFFBBF24) : const Color(0xFF00C7B5),
        ),
      ],
      unreadNotificationsCount: pendingActions.length +
          PreNominationInquiryRepository.getUnreadCountForAcademic(
            academicId: academicProfile.id,
            viewerId: academicProfile.id,
          ),
      onNotificationsPressed: () {
        final unreadInquiries = PreNominationInquiryRepository.getUnreadCountForAcademic(
          academicId: academicProfile.id,
          viewerId: academicProfile.id,
        );
        setState(() => _activeTab = unreadInquiries > 0 ? 9 : 0);
      },
      onProfilePressed: () => widget.onNavigateToRoute?.call('academic_profile'),
      actions: [
        OutlinedButton.icon(
          onPressed: () {
            ResearchEthicsDossierModal.show(
              context,
              record: const ResearchEthicsApplicationRecord(
                id: 'ETHICS-2026-001',
                candidateId: 'CGS-2023-8819',
                candidateName: 'Ahmad Razak Bin Ismail',
                programme: 'Doctor of Philosophy (Education)',
                projectTitle: 'Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms',
                supervisorName: 'Prof. Dr. Hamzah Ibrahim',
              ),
            );
          },
          icon: const Icon(Icons.policy_outlined, size: 16, color: Colors.white),
          label: const Text('Research Ethics Reference', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Color(0xFF4A6B8A)),
            backgroundColor: const Color(0xFF1E3A5F),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: () {
            final academicProfile = AcademicProfileRepository.getProfileByName(_activeSupervisorName);
            OumCvPreviewModal.show(context, profile: academicProfile.toAdminView());
          },
          icon: const Icon(Icons.description_outlined, size: 16, color: Colors.white),
          label: const Text('View OUM CV', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Color(0xFF4A6B8A)),
            backgroundColor: const Color(0xFF1E3A5F),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        ),
        const SizedBox(width: 8),
        ElevatedButton.icon(
          onPressed: () {
            SupervisionMeetingModal.show(
              context,
              viewModel: widget.viewModel,
              candidateId: 'CGS-2023-8819',
              candidateName: 'Ahmad Razak Bin Ismail',
              supervisorName: _activeSupervisorName,
            );
          },
          icon: const Icon(Icons.video_call_outlined, size: 16),
          label: const Text('Schedule Meeting', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0284C7),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        ),
      ],
    );
  }

  Widget _buildSubTabBar(int pendingCount, List<DynamicSuperviseeRecord> supervisees) {
    final activeCandidateIds = supervisees.map((s) => s.candidateId).toSet();
    final calendarCount = [
      'CAND-8821', // Day 23 (Chong Mei Ling)
      'CGS-2023-8819', // Day 24 (Ahmad Razak)
      'CAND-8821', // Day 30 (Chong Mei Ling)
    ].where((cid) => activeCandidateIds.contains(cid)).length;

    final pgr11_3Count = supervisees.where((s) =>
      s.candidateId == 'CAND-8821' ||
      s.correctionProgress?.correctionType == CorrectionStageType.proposalDefenceMinor ||
      (s.pendingActionDescription?.contains('PGR11-3') ?? false)
    ).length;

    final academicProfile = AcademicProfileRepository.getProfileByName(_activeSupervisorName);
    final canonicalAcademicId = PreNominationInquiryRepository.canonicalizeAcademicId(academicProfile.academicId);
    final unreadInquiriesCount = PreNominationInquiryRepository.getUnreadCountForAcademic(
      academicId: canonicalAcademicId,
      viewerId: canonicalAcademicId,
    );

    final tabs = [
      {'label': 'Overview', 'badge': null},
      {'label': 'Calendar & Meet', 'badge': calendarCount > 0 ? '$calendarCount' : null},
      {'label': 'Appointments & Letters', 'badge': null},
      {'label': 'PGR01/PGR02 Nominations', 'badge': pendingCount > 0 ? '$pendingCount' : null},
      {'label': 'All Supervisees Group Chat & Meet', 'badge': '${supervisees.length}'},
      {'label': 'PGR12-1 Proposal Defence Recommendation', 'badge': null},
      {'label': 'PGR12-2 Viva Recommendation', 'badge': null},
      {'label': 'PGR11-3 Verification', 'badge': pgr11_3Count > 0 ? '$pgr11_3Count' : null},
      {'label': 'PGR09-2 Verification', 'badge': null},
      {'label': 'Pre-Nomination Inquiries', 'badge': unreadInquiriesCount > 0 ? '$unreadInquiriesCount' : null},
    ];

    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFCBD5E1), width: 1.5)),
      ),
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          dragDevices: {
            PointerDeviceKind.touch,
            PointerDeviceKind.trackpad,
            PointerDeviceKind.stylus,
          },
        ),
        child: SingleChildScrollView(
          controller: _tabScrollController,
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: List.generate(tabs.length, (index) {
              final isSelected = _activeTab == index;
              final item = tabs[index];

              final tabLabel = item['label'] as String;

              return MouseRegion(
                key: ValueKey('supervisor_tab_$tabLabel'),
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (_activeTab != index) {
                      setState(() {
                        _activeTab = index;
                        _selectedSupervisee = null;
                      });
                      _scrollToActiveTab();
                      widget.onNavigateToRoute?.call('supervisor_workspace?tab=${supervisorTabToSlug(index)}');
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: isSelected ? const Color(0xFF0F2A4A) : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      color: isSelected ? const Color(0xFF0F2A4A).withValues(alpha: 0.04) : Colors.transparent,
                    ),
                    child: Row(
                      children: [
                        Text(
                          tabLabel,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            color: isSelected ? const Color(0xFF0F2A4A) : const Color(0xFF475569),
                          ),
                        ),
                        if (item['badge'] != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF0F2A4A) : const Color(0xFFE2E8F0),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              item['badge'] as String,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: isSelected ? Colors.white : const Color(0xFF475569),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
          }),
        ),
      ),
    ),
  );
}

  Widget _buildTabContent(
    List<DynamicSuperviseeRecord> supervisees,
    List<DynamicSuperviseeRecord> filteredSupervisees,
    List<ApplicationCase> pendingActions,
  ) {
    switch (_activeTab) {
      case 0:
        return _buildOverviewTab(supervisees, filteredSupervisees, pendingActions);
      case 1:
        return _buildCalendarAndMeetTab(supervisees);
      case 2:
        return _buildAppointmentsTab(supervisees);
      case 3:
        return _buildNominationsTab(pendingActions);
      case 4:
        return _buildCommunityTab(supervisees);
      case 5:
        return _buildPdEndorsementTab();
      case 6:
        return _buildVivaEndorsementTab();
      case 7:
        return _buildPgr11_3VerificationTab(supervisees);
      case 8:
        return _buildPgr09_2VerificationTab();
      case 9:
        return _buildPreNominationInquiriesTab();
      case 10:
        return _buildHonorariumDeskTab();
      default:
        return _buildOverviewTab(supervisees, filteredSupervisees, pendingActions);
    }
  }

  // -------------------------------------------------------------
  // TAB 9: PRE-NOMINATION INQUIRIES
  // -------------------------------------------------------------
  Widget _buildPreNominationInquiriesTab() {
    final academicProfile = AcademicProfileRepository.getProfileByName(_activeSupervisorName);
    final canonicalAcademicId = PreNominationInquiryRepository.canonicalizeAcademicId(academicProfile.academicId);
    return PreNominationInquiriesView(
      supervisorAcademicId: canonicalAcademicId,
      supervisorName: _activeSupervisorName,
      initialCandidateId: _targetInquiryCandidateId,
    );
  }

  // -------------------------------------------------------------
  // TAB 0: OVERVIEW & CANDIDATE ROSTER
  // -------------------------------------------------------------
  Widget _buildOverviewTab(
    List<DynamicSuperviseeRecord> supervisees,
    List<DynamicSuperviseeRecord> filteredSupervisees,
    List<ApplicationCase> pendingActions,
  ) {
    final academicProfile = AcademicProfileRepository.getProfileByName(_activeSupervisorName);
    final canonicalAcademicId = PreNominationInquiryRepository.canonicalizeAcademicId(academicProfile.academicId);
    final prospectiveThreads = PreNominationInquiryRepository.getThreadsForAcademic(
      academicId: canonicalAcademicId,
      viewerId: canonicalAcademicId,
    );
    final pendingIncomingOffers = SupervisionHandoffExecutionService.instance
        .getOffersForSupervisor(_activeSupervisorName)
        .where((o) => !o.isAccepted)
        .toList();
    final archivedHandovers = SupervisionHandoffExecutionService.instance
        .getArchivedHandoversForPreviousSupervisor(_activeSupervisorName);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Incoming Post-MJPAU Supervision Appointment Offers Awaiting Digital Acceptance
        if (pendingIncomingOffers.isNotEmpty) ...[
          _buildIncomingSupervisionOffersAlert(pendingIncomingOffers),
          const SizedBox(height: OrbitSpacing.lg),
        ],

        // Pending Action Queue Banner if any
        if (pendingActions.isNotEmpty) ...[
          _buildPendingActionAlert(pendingActions),
          const SizedBox(height: OrbitSpacing.lg),
        ],

        // Prospective Pre-Nomination Inquiries Quick Alert if any
        if (prospectiveThreads.isNotEmpty) ...[
          _buildProspectiveInquiriesAlert(prospectiveThreads),
          const SizedBox(height: OrbitSpacing.lg),
        ],

        // Supervisees Roster Docket
        _buildSuperviseesDocketCard(filteredSupervisees),

        // Archived Former Supervisees (Retained for Personal Credentials & Claims)
        if (archivedHandovers.isNotEmpty) ...[
          const SizedBox(height: OrbitSpacing.lg),
          _buildArchivedFormerSuperviseesCard(archivedHandovers),
        ],
      ],
    );
  }

  Widget _buildIncomingSupervisionOffersAlert(
    List<SupervisionExecutionOffer> offers,
  ) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF60A5FA), width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.mark_email_unread_rounded,
                color: OrbitColors.blueHorizon,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'OFFICIAL SUPERVISION APPOINTMENT OFFER AWAITING YOUR ACCEPTANCE (${offers.length})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
              ),
              const OrbitBadge(
                label: 'Post-MJPAU Official Letter',
                variant: OrbitBadgeVariant.info,
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...offers.map((offer) {
            return Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${offer.candidateName} (${offer.candidateId}) · ${offer.incomingSupervisorRole}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            color: OrbitColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${offer.programme} · MJPAU Ref: ${offer.mjpauReference} · Letter Ref: ${offer.letterReference}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: OrbitColors.textSecondary,
                          ),
                        ),
                        if (offer.isChangeOfSupervisor &&
                            offer.previousSupervisorName != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            'PGR02 Handover from ${offer.previousSupervisorName} — All prior progress logs & drafts will unlock upon acceptance.',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: OrbitColors.blueHorizon,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _activeTab = 2;
                        _selectedAppointmentIndex = 0;
                        _selectedSupervisee = null;
                      });
                      _scrollToActiveTab();
                    },
                    icon: const Icon(Icons.description_outlined, size: 15),
                    label: const Text('Inspect Letter'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    key: ValueKey('overview_accept_offer_${offer.offerId}'),
                    onPressed: () => _handleAcceptSupervisionOffer(offer),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.success,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.verified_rounded, size: 15),
                    label: const Text(
                      'Accept & Sign Slip',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildArchivedFormerSuperviseesCard(
    List<SupervisionExecutionOffer> archivedList,
  ) {
    return OrbitCard(
      title: 'Archived Former Supervisees (Personal Credential & Claim Record)',
      subtitle:
          'Historical supervision records retained permanently after MJPAU-approved handover for CV credentials and honorarium claims',
      titleIcon: Icons.inventory_2_outlined,
      headerAction: OrbitBadge(
        label: '${archivedList.length} Archived Record(s)',
        variant: OrbitBadgeVariant.secondary,
      ),
      child: Column(
        children: archivedList.map((offer) {
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: OrbitColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                            '${offer.candidateName} (${offer.candidateId})',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: OrbitColors.textPrimary,
                            ),
                          ),
                          const OrbitBadge(
                            label:
                                'Archived — Former Supervisee (Credential & Claim Eligible)',
                            variant: OrbitBadgeVariant.secondary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${offer.programme} • Research Title: "${offer.researchTitle}"',
                        style: const TextStyle(
                          fontSize: 12,
                          color: OrbitColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Supervised Tenure: ${offer.previousTenurePeriod} • Handed Over To: ${offer.incomingSupervisorName} (${offer.mjpauReference}) • Statement Ref: ${offer.endOfServiceNoticeRef}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: OrbitColors.blueHorizon,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _activeTab = 2;
                      _selectedAppointmentIndex = 0;
                      _selectedSupervisee = null;
                    });
                    _scrollToActiveTab();
                  },
                  icon: const Icon(Icons.history_edu_rounded, size: 15),
                  label: const Text('View End-of-Service Statement'),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  void _handleAcceptSupervisionOffer(SupervisionExecutionOffer offer) {
    final accepted = SupervisionHandoffExecutionService.instance
        .acceptSupervisionOffer(
      offer.offerId,
      supervisorName: _activeSupervisorName,
    );
    if (accepted != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: OrbitColors.success,
          content: Text(
            'Supervision appointment accepted for ${accepted.candidateName} (${accepted.candidateId}). Signed Acceptance Slip (${accepted.acceptanceSlipRef}) filed in OUMGC Admin Candidate Folder & Admin notified.',
          ),
        ),
      );
    }
  }

  Widget _buildProspectiveInquiriesAlert(List<PreNominationThreadSummary> threads) {
    final unreadCount = threads.where((t) => t.hasUnread).length;
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.mark_email_unread_outlined, color: Color(0xFF15803D), size: 20),
              const SizedBox(width: 8),
              Text(
                'PROSPECTIVE PRE-NOMINATION INQUIRIES (${threads.length} INQUIRY${threads.length > 1 ? "IES" : ""}${unreadCount > 0 ? " · $unreadCount UNREAD" : ""})',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF166534)),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _activeTab = 9;
                    _selectedSupervisee = null;
                  });
                  _scrollToActiveTab();
                },
                icon: const Icon(Icons.arrow_forward_rounded, size: 14, color: Color(0xFF166534)),
                label: const Text('Open Inquiries Desk', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF166534))),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...threads.map((t) {
            return Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFF86EFAC)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text('${t.candidateName} (${t.candidateId})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            if (t.hasUnread) ...[
                              const SizedBox(width: 8),
                              const OrbitBadge(label: 'Unread', variant: OrbitBadgeVariant.info),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          t.latestMessage.text,
                          style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (t.hasAttachment) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.attach_file, size: 13, color: Color(0xFF2563EB)),
                              const SizedBox(width: 4),
                              Text(
                                t.latestMessage.attachment?.name ?? 'Attachment',
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF2563EB)),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: () {
                      setState(() {
                        _activeTab = 9;
                        _targetInquiryCandidateId = t.candidateId;
                        _selectedSupervisee = null;
                      });
                      _scrollToActiveTab();
                    },
                    icon: const Icon(Icons.reply_rounded, size: 14),
                    label: const Text('View & Reply'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E3A5F),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildPendingActionAlert(List<ApplicationCase> pendingActions) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.notification_important_rounded, color: Color(0xFFD97706), size: 20),
              const SizedBox(width: 8),
              Text(
                'ACTION REQUIRED: ${pendingActions.length} PENDING SUPERVISORY MATTERS',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF92400E)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Column(
            children: pendingActions.map((app) {
              return Container(
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFFCD34D)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${app.candidateName} (${app.candidateId})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          Text('${app.applicationType.label} · ${app.programme}', style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                          if (app.stage == ApplicationStage.blockedAdditionalInfo && app.blockerReason != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Action Required: ${app.blockerReason!} (Owner: ${app.blockerResponsibleParty ?? "Main Supervisor"})',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFDC2626)),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (app.applicationType == ApplicationType.pgr01Nomination) ...[
                      OutlinedButton(
                        onPressed: () {
                          widget.viewModel.supervisorDeclinePgr01(
                            applicationId: app.id,
                            supervisorName: _activeSupervisorName,
                            declineReason: 'Workload capacity limit reached.',
                          );
                        },
                        child: const Text('Decline'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          widget.viewModel.supervisorAcceptPgr01(
                            applicationId: app.id,
                            supervisorName: _activeSupervisorName,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: OrbitColors.success,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Accept Nomination'),
                      ),
                    ] else ...[
                      Builder(
                        builder: (context) {
                          final isReadOnlyCase = !ApplicationsViewModel.isSupervisorEndorsementAllowed(app.stage);
                          final isReturned = app.stage == ApplicationStage.returnedForAction;

                          return ElevatedButton.icon(
                            onPressed: () {
                              if (app.applicationType == ApplicationType.pgr12_1ProposalDefence) {
                                Pgr12_1SupervisorReportModal.show(
                                  context,
                                  viewModel: widget.viewModel,
                                  isReadOnly: isReadOnlyCase,
                                  returnedForActionReason: isReturned ? app.blockerReason : null,
                                  report: widget.viewModel.getPgr12_1Report(app.id) ??
                                      widget.viewModel.getOrCreatePgr12_1Report(app, supervisorName: _activeSupervisorName),
                                  onSaveDraft: (saved) {
                                    widget.viewModel.saveSupervisorPgr12_1Draft(saved);
                                  },
                                  onSubmit: (r) {
                                    final mappedNominees = r.proposedAssessorNominees.map((n) {
                                      final isDir = n.source == AssessorNominationSource.orbitDirectory;
                                      return ExaminerNominee(
                                        name: n.name,
                                        role: 'External Assessor',
                                        institution: n.institution,
                                        designation: 'External Assessor',
                                        qualification: n.qualification,
                                        expertise: n.expertise,
                                        isCvAttached: n.hasCvAttached,
                                        cvFileName: n.cvFileName,
                                        nominationSource: isDir ? 'ORBIT External Directory' : 'New External Assessor Nomination',
                                        isExternal: true,
                                        governanceStatus: 'Proposed by Supervisor',
                                      );
                                    }).toList();
                                    widget.viewModel.supervisorEndorsePgr12_1(
                                      applicationId: app.id,
                                      supervisorName: _activeSupervisorName,
                                      nominees: mappedNominees,
                                    );
                                    widget.viewModel.saveSupervisorPgr12_1Draft(r);
                                  },
                                );
                              } else if (app.applicationType == ApplicationType.pgr12_2VivaVoce) {
                                Pgr12_2SupervisorReportModal.show(
                                  context,
                                  report: widget.viewModel.getPgr12_2Report(app.id) ??
                                      Pgr12_2SupervisorReport(
                                    id: 'PGR12-2-${app.id}',
                                    applicationId: app.id,
                                    candidateId: app.candidateId,
                                    candidateName: app.candidateName,
                                    programme: app.programme,
                                    learningCentre: null,
                                    icPassportNumber: null,
                                    intake: null,
                                    currentSemester: null,
                                    researchTitle: app.titleControl.activeTitle,
                                    supervisorName: _activeSupervisorName,
                                    supervisorAffiliation: AcademicProfileRepository.getProfileByName(_activeSupervisorName).faculty,
                                    thesisDocumentName: app.documents.where((d) => d.name.toLowerCase().contains('thesis')).firstOrNull?.name ?? 'Full_Thesis_Dissertation_Draft.pdf',
                                    turnitinReportName: app.documents.where((d) => d.name.toLowerCase().contains('turnitin')).firstOrNull?.name ?? 'Learning_Centre_Turnitin_Report.pdf',
                                    turnitinSimilarityScore: app.turnitinSimilarity ?? 18.0,
                                    turnitinGeneratingLearningCentre: 'Learning Centre',
                                    formattingChecklistDocumentName: app.documents.where((d) => d.name.toLowerCase().contains('checklist')).firstOrNull?.name ?? 'Thesis_Formatting_Checklist.pdf',
                                    candidateActualWordCount: app.actualWordCount,
                                    formattingChecklistItems: app.thesisChecklist ?? widget.viewModel.getThesisChecklist(app.id),
                                  ),
                                  onSaveDraft: (saved) {
                                    widget.viewModel.saveSupervisorPgr12_2Draft(saved);
                                  },
                                  onSubmit: (r) {
                                    widget.viewModel.saveSupervisorPgr12_2Draft(r);
                                    widget.viewModel.supervisorEndorsePgr12_2(
                                      applicationId: app.id,
                                      supervisorName: _activeSupervisorName,
                                    );
                                  },
                                );
                              }
                            },
                            icon: Icon(
                              app.stage == ApplicationStage.readyForPgc
                                  ? Icons.visibility_outlined
                                  : (isReturned ? Icons.edit_outlined : Icons.rate_review_outlined),
                              size: 16,
                            ),
                            label: Text(
                              app.stage == ApplicationStage.readyForPgc
                                  ? 'View Form PGR12-1'
                                  : (isReturned ? 'Edit Form PGR12-1' : 'Review & Endorse'),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0F2A4A),
                              foregroundColor: Colors.white,
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSuperviseesDocketCard(List<DynamicSuperviseeRecord> supervisees) {
    final mainSupervisees = supervisees.where((s) => s.isMainSupervisor).toList();
    final groupSupervisees = mainSupervisees.isNotEmpty ? mainSupervisees : supervisees;

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Flexible(
                    child: Text(
                      'MY SUPERVISEES DOCKET',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                        color: Color(0xFF0F2A4A),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OrbitBadge(
                    label: '${supervisees.length} Assigned Candidates',
                    variant: OrbitBadgeVariant.primary,
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _selectedSupervisee = null;
                        _activeTab = 4;
                      });
                    },
                    icon: const Icon(Icons.groups_rounded, size: 16, color: Color(0xFF0F2A4A)),
                    label: const Text(
                      'All Supervisees Group Chat',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF0F2A4A)),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      SupervisionVideoCallModal.showGroupSupervisionCall(
                        context,
                        supervisorName: _activeSupervisorName,
                        coSupervisors: const [],
                        superviseeNames: groupSupervisees.map((s) => s.name).toList(),
                        activeUserName: _activeSupervisorName,
                        activeUserRole: 'Main Supervisor',
                        onLogMeetingMessage: (logText) {
                          widget.viewModel.sendSupervisorGroupChatMessage(
                            supervisorName: _activeSupervisorName,
                            supervisees: groupSupervisees,
                            senderName: _activeSupervisorName,
                            senderRole: 'Main Supervisor',
                            body: logText,
                          );
                        },
                      );
                    },
                    icon: const Icon(Icons.videocam_rounded, size: 16),
                    label: const Text(
                      'Group Video Call (All Supervisees)',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF059669),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Filter and Search Controls
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search candidate name, ID, programme or research title...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
              ),
              const SizedBox(width: 14),
              DropdownButton<String>(
                value: _stageFilter,
                items: const [
                  DropdownMenuItem(value: 'All Stages', child: Text('All Stages')),
                  DropdownMenuItem(value: 'Proposal Stage', child: Text('Proposal Stage')),
                  DropdownMenuItem(value: 'Correction Stage', child: Text('In Correction Stage')),
                  DropdownMenuItem(value: 'Viva Voce', child: Text('Viva Voce Stage')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _stageFilter = val);
                },
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Supervisees Table
          if (supervisees.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              alignment: Alignment.center,
              child: const Text('No doctoral supervisees found matching criteria.', style: TextStyle(color: Color(0xFF64748B))),
            )
          else
            Table(
              columnWidths: const {
                0: FlexColumnWidth(2.5),
                1: FlexColumnWidth(3.0),
                2: FlexColumnWidth(1.6),
                3: FlexColumnWidth(2.0),
                4: FlexColumnWidth(1.6),
              },
              children: [
                TableRow(
                  decoration: const BoxDecoration(color: Color(0xFFF1F5F9)),
                  children: [
                    _buildTableHeaderCell('Candidate Details'),
                    _buildTableHeaderCell('Doctoral Research Title & Stage'),
                    _buildTableHeaderCell('Supervisory Role'),
                    _buildTableHeaderCell('PGR03 Writing Progress'),
                    _buildTableHeaderCell('Actions / Workbench'),
                  ],
                ),
                ...supervisees.map((s) {
                  return TableRow(
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(OrbitSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            Text('${s.candidateId} · ${s.intake}', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                            Text(s.programme, style: const TextStyle(fontSize: 11, color: Color(0xFF475569))),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(OrbitSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.researchTitle, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            OrbitBadge(label: s.currentStage, variant: s.statusVariant),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(OrbitSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            OrbitBadge(
                              label: s.isMainSupervisor ? 'Main Supervisor' : 'Co-Supervisor',
                              variant: s.isMainSupervisor ? OrbitBadgeVariant.primary : OrbitBadgeVariant.secondary,
                            ),
                            const SizedBox(height: 4),
                            Builder(
                              builder: (context) {
                                final coSup = s.supervisors
                                    .where((sup) => sup.role.toLowerCase().contains('co'))
                                    .firstOrNull;
                                final mainSup = s.supervisors
                                    .where((sup) => sup.role.toLowerCase().contains('main'))
                                    .firstOrNull;
                                final partnerLabel = s.isMainSupervisor
                                    ? 'Co-Sup: ${coSup?.name ?? "Assoc. Prof. Dr. Zabeda Abdul Hamid"}'
                                    : 'Main: ${mainSup?.name ?? _activeSupervisorName}';
                                return Text(
                                  partnerLabel,
                                  style: const TextStyle(fontSize: 10.5, color: Color(0xFF475569), fontWeight: FontWeight.w600),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(OrbitSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('${s.latestProgressPercent.toStringAsFixed(0)}%', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5)),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    s.latestProgressStatus,
                                    style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            LinearProgressIndicator(
                              value: s.latestProgressPercent / 100.0,
                              minHeight: 6,
                              backgroundColor: const Color(0xFFE2E8F0),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                s.latestProgressPercent >= 70 ? const Color(0xFF16A34A) : const Color(0xFF0F2A4A),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(OrbitSpacing.sm),
                        child: ElevatedButton.icon(
                          onPressed: () => setState(() => _selectedSupervisee = s),
                          icon: const Icon(Icons.tune_rounded, size: 14),
                          label: const Text('Workbench', style: TextStyle(fontSize: 11.5)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0F2A4A),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 1: CALENDAR & MEET (INTERACTIVE CALENDAR & UPCOMING AGENDA)
  // -------------------------------------------------------------
  Widget _buildCalendarAndMeetTab(List<DynamicSuperviseeRecord> supervisees) {
    final activeCandidateIds = supervisees.map((s) => s.candidateId).toSet();
    final allEvents = [
      {
        'day': 23,
        'dateStr': 'Wednesday, 23 Sep 2026',
        'time': '2:30 PM - 3:30 PM',
        'type': 'Supervision Consultation',
        'badgeColor': const Color(0xFF0284C7),
        'candidateName': 'Chong Mei Ling',
        'candidateId': 'CAND-8821',
        'programme': 'PhD in Education',
        'topic': 'PGR11-3 Minor Correction Compliance Review',
        'venueOrLink': 'https://meet.google.com/oum-sup-cml',
        'isVirtual': true,
        'status': 'Scheduled',
      },
      {
        'day': 24,
        'dateStr': 'Thursday, 24 Sep 2026',
        'time': '10:00 AM - 11:00 AM',
        'type': 'Supervision Consultation',
        'badgeColor': const Color(0xFF0284C7),
        'candidateName': 'Ahmad Razak Bin Ismail',
        'candidateId': 'CGS-2023-8819',
        'programme': 'PhD in Education',
        'topic': 'Proposal Defence Readiness Certification Consultation',
        'venueOrLink': 'https://meet.google.com/oum-sup-arz',
        'isVirtual': true,
        'status': 'Scheduled',
      },
      {
        'day': 30,
        'dateStr': 'Wednesday, 30 Sep 2026',
        'time': '5:00 PM',
        'type': 'Governance Milestone Deadline',
        'badgeColor': const Color(0xFFD97706),
        'candidateName': 'Chong Mei Ling',
        'candidateId': 'CAND-8821',
        'programme': 'PhD in Education',
        'topic': 'Form PGR11-3 Minor Correction Submission Cut-off',
        'venueOrLink': 'CGS Academic Portal',
        'isVirtual': false,
        'status': 'Action Pending',
      },
    ];

    final events = allEvents.where((e) => activeCandidateIds.contains(e['candidateId'])).toList();

    final filteredEvents = _calendarViewMode == 1
        ? events
        : events.where((e) => e['day'] == _selectedCalendarDay).toList();

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('Supervision Consultation Schedule & Academic Calendar', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  SizedBox(height: 2),
                  Text('Interactive calendar tracking consultations, defence sessions, and governance milestones.', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ],
              ),
              Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: () => setState(() => _calendarViewMode = 0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: _calendarViewMode == 0 ? const Color(0xFF0F2A4A) : Colors.transparent,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.calendar_month, size: 14, color: _calendarViewMode == 0 ? Colors.white : const Color(0xFF475569)),
                                const SizedBox(width: 4),
                                Text('Calendar & Agenda', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: _calendarViewMode == 0 ? Colors.white : const Color(0xFF475569))),
                              ],
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => setState(() => _calendarViewMode = 1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: _calendarViewMode == 1 ? const Color(0xFF0F2A4A) : Colors.transparent,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.view_agenda_outlined, size: 14, color: _calendarViewMode == 1 ? Colors.white : const Color(0xFF475569)),
                                const SizedBox(width: 4),
                                Text('All Upcoming (${events.length})', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: _calendarViewMode == 1 ? Colors.white : const Color(0xFF475569))),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: () {
                      SupervisionMeetingModal.show(
                        context,
                        viewModel: widget.viewModel,
                        candidateId: 'CGS-2023-8819',
                        candidateName: 'Ahmad Razak Bin Ismail',
                        supervisorName: _activeSupervisorName,
                      );
                    },
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Schedule New Session'),
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0284C7), foregroundColor: Colors.white),
                  ),
                ],
              ),
            ],
          ),
          const Divider(height: 24),

          if (_calendarViewMode == 0) ...[
            // Month View Selector Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('September 2026', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F2A4A))),
                  Row(
                    children: [
                      _buildCalendarLegendItem('Consultation', const Color(0xFF0284C7)),
                      const SizedBox(width: 12),
                      _buildCalendarLegendItem('Defence Hearing', const Color(0xFF7C3AED)),
                      const SizedBox(width: 12),
                      _buildCalendarLegendItem('Milestone Deadline', const Color(0xFFD97706)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Month Grid
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE2E8F0)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  // Weekday Header
                  Container(
                    color: const Color(0xFFF1F5F9),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: const [
                        Expanded(child: Center(child: Text('Mon', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF475569))))),
                        Expanded(child: Center(child: Text('Tue', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF475569))))),
                        Expanded(child: Center(child: Text('Wed', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF475569))))),
                        Expanded(child: Center(child: Text('Thu', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF475569))))),
                        Expanded(child: Center(child: Text('Fri', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF475569))))),
                        Expanded(child: Center(child: Text('Sat', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF94A3B8))))),
                        Expanded(child: Center(child: Text('Sun', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF94A3B8))))),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  // Grid Rows for Sept 2026 (Sept 1 is Tuesday, offset = 1)
                  ...List.generate(5, (weekIdx) {
                    return Container(
                      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9)))),
                      child: Row(
                        children: List.generate(7, (dayOfWeek) {
                          final cellNum = (weekIdx * 7) + dayOfWeek;
                          final day = cellNum; // Sept 1 is Tue (cell index 1)
                          final isValidDay = day >= 1 && day <= 30;
                          final isSelected = isValidDay && _selectedCalendarDay == day;
                          final hasEvent = isValidDay && events.any((e) => e['day'] == day);
                          final eventItem = hasEvent ? events.firstWhere((e) => e['day'] == day) : null;

                          return Expanded(
                            child: InkWell(
                              onTap: isValidDay ? () => setState(() => _selectedCalendarDay = day) : null,
                              child: Container(
                                height: 48,
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFF0F2A4A).withValues(alpha: 0.12)
                                      : (isValidDay ? Colors.white : const Color(0xFFFAFAFA)),
                                  border: Border.all(
                                    color: isSelected ? const Color(0xFF0F2A4A) : Colors.transparent,
                                    width: isSelected ? 1.5 : 0,
                                  ),
                                ),
                                child: isValidDay
                                    ? Column(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            '$day',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: isSelected ? FontWeight.w900 : FontWeight.w500,
                                              color: isSelected ? const Color(0xFF0F2A4A) : const Color(0xFF1E293B),
                                            ),
                                          ),
                                          if (hasEvent)
                                            Container(
                                              width: 7,
                                              height: 7,
                                              decoration: BoxDecoration(
                                                color: eventItem?['badgeColor'] as Color? ?? const Color(0xFF0284C7),
                                                shape: BoxShape.circle,
                                              ),
                                            )
                                          else
                                            const SizedBox(height: 7),
                                        ],
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ),
                          );
                        }),
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Agenda Event Cards Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _calendarViewMode == 0
                    ? 'Agenda for Day $_selectedCalendarDay September 2026 (${filteredEvents.length} Events)'
                    : 'All Upcoming Academic Schedule (${events.length} Events)',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF0F2A4A)),
              ),
              if (_calendarViewMode == 0 && filteredEvents.isEmpty)
                TextButton(
                  onPressed: () => setState(() => _calendarViewMode = 1),
                  child: const Text('View All Upcoming Events', style: TextStyle(fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 10),

          if (filteredEvents.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  const Icon(Icons.event_available_outlined, size: 28, color: Color(0xFF94A3B8)),
                  const SizedBox(height: 6),
                  Text(
                    events.isEmpty || _calendarViewMode == 1
                        ? 'No supervisory consultations or deadlines scheduled.'
                        : 'No sessions or deadlines scheduled on $_selectedCalendarDay September 2026.',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            )
          else
            ...filteredEvents.map((e) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 130,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: e['badgeColor'] as Color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  e['dateStr'] as String,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10.5, color: Color(0xFF0F2A4A)),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(e['time'] as String, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 11, color: Color(0xFF475569))),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: (e['badgeColor'] as Color).withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: (e['badgeColor'] as Color).withValues(alpha: 0.3)),
                                ),
                                child: Text(
                                  e['type'] as String,
                                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: e['badgeColor'] as Color),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${e['candidateName']} (${e['candidateId']})',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E293B)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(e['topic'] as String, style: const TextStyle(fontSize: 12, color: Color(0xFF334155))),
                          const SizedBox(height: 4),
                          if (e['isVirtual'] == true)
                            InkWell(
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Launching ${e['venueOrLink']}...')),
                                );
                              },
                              child: Row(
                                children: [
                                  const Icon(Icons.videocam_outlined, size: 14, color: Color(0xFF2563EB)),
                                  const SizedBox(width: 4),
                                  Text(e['venueOrLink'] as String, style: const TextStyle(fontSize: 11.5, color: Color(0xFF2563EB), decoration: TextDecoration.underline)),
                                ],
                              ),
                            )
                          else
                            Row(
                              children: [
                                const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF64748B)),
                                const SizedBox(width: 4),
                                Text('Venue: ${e['venueOrLink']}', style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                              ],
                            ),
                        ],
                      ),
                    ),
                    OrbitBadge(
                      label: e['status'] as String,
                      variant: e['status'] == 'Scheduled' || e['status'] == 'Panel Session Confirmed'
                          ? OrbitBadgeVariant.success
                          : OrbitBadgeVariant.warning,
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildCalendarLegendItem(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF475569))),
      ],
    );
  }

  // -------------------------------------------------------------
  // TAB 2: APPOINTMENTS & LETTERS (TWO-PANE LAYOUT)
  // -------------------------------------------------------------
  Widget _buildAppointmentsTab(List<DynamicSuperviseeRecord> supervisees) {
    final activeCandidateIds = supervisees.map((s) => s.candidateId).toSet();
    final resolvedAcademicId = OrganisationalAssignmentResolver.resolveAcademicId(
      name: _activeSupervisorName,
      academicId: widget.supervisorName == null ? InstitutionConfig.activeProfile.id : null,
      email: widget.supervisorName == null ? InstitutionConfig.activeProfile.email : null,
    );

    final allAppointments = [
      // 1a. Ahmad Razak — Main Supervisor: Prof. Dr. Hamzah Ibrahim
      {
        'academicId': 'ACAD-HAMZAH',
        'recipientName': 'Prof. Dr. Hamzah Ibrahim',
        'candidateName': 'Ahmad Razak Bin Ismail',
        'candidateId': 'CGS-2023-8819',
        'programme': 'Doctor of Philosophy (Education)',
        'faculty': 'Faculty of Education',
        'role': 'Main Supervisor',
        'ref': 'OUM/CGS/APPT/2023/0488',
        'mjpauDate': '15 May 2023',
        'effectiveDate': '1 June 2023',
        'title': 'Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms',
        'version': 'v1.0',
        'isHistorical': false,
      },
      // 1b. Ahmad Razak — Co-Supervisor: Assoc. Prof. Dr. Noraini Ahmad
      {
        'academicId': 'ACAD-NORAINI',
        'recipientName': 'Assoc. Prof. Dr. Noraini Ahmad',
        'candidateName': 'Ahmad Razak Bin Ismail',
        'candidateId': 'CGS-2023-8819',
        'programme': 'Doctor of Philosophy (Education)',
        'faculty': 'Faculty of Education',
        'role': 'Co-Supervisor',
        'ref': 'OUM/CGS/APPT/2023/0489',
        'mjpauDate': '15 May 2023',
        'effectiveDate': '1 June 2023',
        'title': 'Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms',
        'version': 'v1.0',
        'isHistorical': false,
        'isIssuedRecord': true,
        'isSample': false,
      },
      // 2. Chong Mei Ling — Main Supervisor: Prof. Dr. Hamzah Ibrahim
      {
        'academicId': 'ACAD-HAMZAH',
        'recipientName': 'Prof. Dr. Hamzah Ibrahim',
        'candidateName': 'Chong Mei Ling',
        'candidateId': 'CAND-8821',
        'programme': 'Doctor of Philosophy (Education)',
        'faculty': 'Faculty of Education',
        'role': 'Main Supervisor',
        'ref': 'OUM/CGS/APPT/2022/0912',
        'mjpauDate': '10 September 2022',
        'effectiveDate': '1 October 2022',
        'title': 'Gamified Assessment Models in Malaysian Secondary Science Classrooms',
        'version': 'v1.0',
        'isHistorical': false,
        'isIssuedRecord': true,
        'isSample': false,
      },
      // 2b. Grace Wong Ling — Historical Master of Nursing Appointment (Assoc. Prof. Dr. Faridah Yusof)
      {
        'academicId': 'ACAD-FARIDAH-YUSOF',
        'recipientName': 'Assoc. Prof. Dr. Faridah Yusof',
        'candidateName': 'Grace Wong Ling',
        'candidateId': 'CAND-GRACE-WONG-LING',
        'programme': 'Master of Nursing',
        'faculty': 'Faculty of Technology & Applied Sciences',
        'role': 'Interim Supervisor (Historical)',
        'ref': 'OUM/CGS/APPT/2022/0501-HIST',
        'mjpauDate': '15 March 2022',
        'effectiveDate': '1 April 2022',
        'title': 'Clinical Competencies and Simulation Training in Distance Nursing Education',
        'version': 'v0.9',
        'isHistorical': true,
        'isIssuedRecord': true,
        'isSample': false,
      },
      // 3. Kavitha a/p Rajan — Main Supervisor: Prof. Dr. Hamzah Ibrahim
      {
        'academicId': 'ACAD-HAMZAH',
        'recipientName': 'Prof. Dr. Hamzah Ibrahim',
        'candidateName': 'Kavitha a/p Rajan',
        'candidateId': 'CGS-2022-9011',
        'programme': 'Doctor of Philosophy (Education)',
        'faculty': 'Faculty of Education',
        'role': 'Main Supervisor',
        'ref': 'OUM/CGS/APPT/2021/0319',
        'mjpauDate': '1 March 2021',
        'effectiveDate': '15 March 2021',
        'title': 'Mobile Learning and Inquiry Pedagogies in STEM Distance Education',
        'version': 'v1.0',
        'isHistorical': false,
        'isIssuedRecord': true,
        'isSample': false,
      },
      // 4a. Siti Hajar binti Osman — Main Supervisor: Prof. Dr. Hamzah Ibrahim
      {
        'academicId': 'ACAD-HAMZAH',
        'recipientName': 'Prof. Dr. Hamzah Ibrahim',
        'candidateName': 'Siti Hajar binti Osman',
        'candidateId': 'CGS-2022-7712',
        'programme': 'Doctor of Philosophy (Education)',
        'faculty': 'Faculty of Education',
        'role': 'Main Supervisor',
        'ref': 'OUM/CGS/APPT/2022/0771',
        'mjpauDate': '15 September 2022',
        'effectiveDate': '1 October 2022',
        'title': 'AI-Driven Adaptive Learning in Malaysian Higher Education',
        'version': 'v1.0',
        'isHistorical': false,
        'isIssuedRecord': true,
        'isSample': false,
      },
      // 4b. Siti Hajar binti Osman — Co-Supervisor: Assoc. Prof. Dr. Noraini Ahmad
      {
        'academicId': 'ACAD-NORAINI',
        'recipientName': 'Assoc. Prof. Dr. Noraini Ahmad',
        'candidateName': 'Siti Hajar binti Osman',
        'candidateId': 'CGS-2022-7712',
        'programme': 'Doctor of Philosophy (Education)',
        'faculty': 'Faculty of Education',
        'role': 'Co-Supervisor',
        'ref': 'OUM/CGS/APPT/2022/0772',
        'mjpauDate': '15 September 2022',
        'effectiveDate': '1 October 2022',
        'title': 'AI-Driven Adaptive Learning in Malaysian Higher Education',
        'version': 'v1.0',
        'isHistorical': false,
        'isIssuedRecord': true,
        'isSample': false,
      },
    ];

    final appointments = allAppointments.where((a) {
      if (resolvedAcademicId == null || resolvedAcademicId.trim().isEmpty) {
        return false;
      }
      final apptAcademicId = (a['academicId'] ?? '').toString().toUpperCase();
      final callerIdUpper = resolvedAcademicId.trim().toUpperCase();

      // STRICT EXACT MATCH ONLY — zero first-name contains, zero substring fallbacks
      if (apptAcademicId != callerIdUpper) {
        return false;
      }

      // V1 is doctoral-only: exclude Master's level records from doctoral workspace
      final programmeStr = (a['programme'] ?? '').toString().toLowerCase();
      if (programmeStr.contains('master')) {
        return false;
      }

      // Active appointments must belong to current supervisees docket with exact role matching
      if (a['isHistorical'] == true) {
        return true;
      }

      if (!activeCandidateIds.contains(a['candidateId'])) {
        return false;
      }

      // Verify exact role alignment with supervisee record
      final matchingSupervisee = supervisees.where((s) => s.candidateId == a['candidateId']).firstOrNull;
      if (matchingSupervisee != null) {
        if (a['role'] == 'Main Supervisor' && !matchingSupervisee.isMainSupervisor) return false;
        if (a['role'] == 'Co-Supervisor' && matchingSupervisee.isMainSupervisor) return false;
      }

      return true;
    }).toList();

    final dynamicOffers = SupervisionHandoffExecutionService.instance
        .getOffersForSupervisor(_activeSupervisorName);
    for (final offer in dynamicOffers.reversed) {
      appointments.removeWhere(
        (existing) => existing['candidateId'] == offer.candidateId,
      );
      appointments.insert(0, {
        'academicId': resolvedAcademicId ?? offer.incomingAcademicId,
        'recipientName': offer.incomingSupervisorName,
        'candidateName': offer.candidateName,
        'candidateId': offer.candidateId,
        'programme': offer.programme,
        'faculty': offer.faculty,
        'role': offer.incomingSupervisorRole,
        'ref': offer.letterReference,
        'mjpauDate': '${offer.mjpauReference} (${offer.mjpauDate})',
        'effectiveDate': offer.acceptedAt ?? offer.mjpauDate,
        'title': offer.researchTitle,
        'version': 'v1.0',
        'isHistorical': false,
        'isDynamicIncomingOffer': true,
        'offerId': offer.offerId,
        'isAccepted': offer.isAccepted,
        'acceptanceSlipRef': offer.acceptanceSlipRef ?? '',
        'signedAuditText': offer.signedAuditText ?? '',
        'previousSupervisorName': offer.previousSupervisorName ?? '',
      });
    }

    final outgoingStatements = SupervisionHandoffExecutionService.instance
        .getArchivedHandoversForPreviousSupervisor(_activeSupervisorName);
    for (final eos in outgoingStatements) {
      appointments.insert(0, {
        'academicId': resolvedAcademicId ?? eos.previousAcademicId ?? '',
        'recipientName': eos.previousSupervisorName ?? _activeSupervisorName,
        'candidateName': eos.candidateName,
        'candidateId': eos.candidateId,
        'programme': eos.programme,
        'faculty': eos.faculty,
        'role': 'Archived Former Supervisor (End of Service)',
        'ref': eos.endOfServiceNoticeRef ?? 'OUM/OUMGC/EOS/2026',
        'mjpauDate': '${eos.mjpauReference} (${eos.mjpauDate})',
        'effectiveDate': eos.previousTenurePeriod,
        'title': eos.researchTitle,
        'version': 'v1.0',
        'isHistorical': true,
        'isEndOfServiceStatement': true,
        'incomingSupervisorName': eos.incomingSupervisorName,
      });
    }

    if (appointments.isEmpty) {
      return OrbitCard(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Center(
            child: Column(
              children: const [
                Icon(Icons.folder_off_outlined, color: OrbitColors.textMuted, size: 40),
                SizedBox(height: 12),
                Text('No Formal Supervisory Appointments Found', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                SizedBox(height: 4),
                Text('No approved MJPAU appointment records match the current academic identity.', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
              ],
            ),
          ),
        ),
      );
    }

    final selected = appointments[_selectedAppointmentIndex.clamp(0, appointments.length - 1)];

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Formal Supervisory Appointments & Letters', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              OrbitBadge(label: '${appointments.length} Active Appointments (MJPAU)', variant: OrbitBadgeVariant.primary),
            ],
          ),
          const Divider(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Pane: Appointment List (width: 320)
              SizedBox(
                width: 320,
                child: Column(
                  children: List.generate(appointments.length, (i) {
                    final appt = appointments[i];
                    final isSelected = _selectedAppointmentIndex == i;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF0F2A4A).withValues(alpha: 0.08) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected ? const Color(0xFF0F2A4A) : const Color(0xFFE2E8F0),
                          width: isSelected ? 1.8 : 1.0,
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: ListTile(
                          selected: isSelected,
                          onTap: () => setState(() => _selectedAppointmentIndex = i),
                          title: Text(appt['candidateName']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          subtitle: Text('${appt['candidateId']} · ${appt['role']}\nRef: ${appt['ref']}', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                          trailing: Icon(Icons.chevron_right, size: 18, color: isSelected ? const Color(0xFF0F2A4A) : const Color(0xFF94A3B8)),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(width: 20),

              // Right Pane: Official Letterhead Preview
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6, offset: const Offset(0, 2)),
                    ],
                  ),
                  child: ((selected['academicId'] ?? '').toString().toUpperCase() != resolvedAcademicId?.trim().toUpperCase())
                      ? const Center(
                          child: Text(
                            'Unauthorized: Document cannot be previewed for another academic.',
                            style: TextStyle(color: OrbitColors.critical, fontWeight: FontWeight.bold),
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (selected['isSample'] == true)
                              Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFFBEB),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: const Color(0xFFF59E0B)),
                                ),
                                child: Row(
                                  children: const [
                                    Icon(Icons.info_outline, color: Color(0xFFB45309), size: 18),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'PROTOTYPE DEMONSTRATION SAMPLE: This document is a prototype demonstration layout and does not represent an issued institutional appointment record. Formal acceptance is unrecorded.',
                                        style: TextStyle(fontSize: 11.5, color: Color(0xFF92400E), fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            // Letterhead Header
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text('OPEN UNIVERSITY MALAYSIA', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 0.5, color: Color(0xFF0F2A4A))),
                                Text('OUM Graduate Centre (OUMGC)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
                                Text('Menara OUM, Block B, Kelana Jaya, 47301 Petaling Jaya, Selangor', style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(4)),
                            child: Text('Official Reference: ${selected['ref']}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A))),
                          ),
                        ],
                      ),
                      const Divider(height: 32, thickness: 1.5),

                      // Recipient and Date
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('To: ${selected['recipientName'] ?? _activeSupervisorName}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                Text('Faculty: ${selected['faculty']}', style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            selected['approvalStatus'] == 'Approval Unrecorded'
                                ? 'Approval: Unrecorded'
                                : 'Approving Body: MJPAU (${selected['mjpauDate']})',
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF0F2A4A)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Subject Title
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        color: const Color(0xFFF8FAFC),
                        child: Text(
                          selected['isEndOfServiceStatement'] == true
                              ? 'SUBJECT: OFFICIAL STATEMENT OF END OF SUPERVISORY SERVICE & CREDENTIAL ARCHIVE RETENTION'
                              : 'SUBJECT: FORMAL APPOINTMENT AS ${selected['role']?.toString().toUpperCase()} FOR POSTGRADUATE CANDIDATE',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: Color(0xFF0F2A4A)),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Body text
                      Text(
                        selected['isEndOfServiceStatement'] == true
                            ? 'On behalf of Open University Malaysia Graduate Centre (OUMGC), we record our formal appreciation for your academic supervision rendered to the candidate below during tenure (${selected['effectiveDate']}). Following MJPAU approval of PGR02 Change of Supervisor to ${selected['incomingSupervisorName']}, your supervision record is permanently retained in your workspace as an Archived Former Supervisee for personal credentials and claims:'
                            : 'We are pleased to inform you that upon the recommendation of the Postgraduate Committee (PGC) and approval by the Majlis Jawatankuasa Pengajian Akademik Universiti (MJPAU), you have been officially appointed as ${selected['role']} for the following doctoral candidate:',
                        style: const TextStyle(fontSize: 12, height: 1.5, color: Color(0xFF334155)),
                      ),
                      const SizedBox(height: 12),

                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('• Candidate Name: ${selected['candidateName']} (${selected['candidateId']})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            Text('• Programme: ${selected['programme']}', style: const TextStyle(fontSize: 12)),
                            Text('• Research Title: "${selected['title']}"', style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
                            Text('• Effective Appointment Date: ${selected['effectiveDate']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      const Text(
                        'As Supervisor, you are entrusted with providing continuous academic guidance, conducting scheduled consultations, verifying PGR03 semester writing progress reports, and evaluating readiness for Proposal Defence (PGR12-1) and Viva Voce Examination (PGR12-2) in accordance with the OUM Postgraduate Academic Regulations.',
                        style: TextStyle(fontSize: 11.5, height: 1.5, color: Color(0xFF475569)),
                      ),
                      const SizedBox(height: 16),

                      if (selected['isDynamicIncomingOffer'] == true) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: selected['isAccepted'] == true
                                ? const Color(0xFFF0FDF4)
                                : const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: selected['isAccepted'] == true
                                  ? const Color(0xFF86EFAC)
                                  : const Color(0xFFFCD34D),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                selected['isAccepted'] == true
                                    ? Icons.verified_rounded
                                    : Icons.draw_rounded,
                                color: selected['isAccepted'] == true
                                    ? OrbitColors.success
                                    : const Color(0xFFB45309),
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  selected['isAccepted'] == true
                                      ? 'DIGITAL ACCEPTANCE RECORDED: ${selected['signedAuditText']} — Signed Slip (${selected['acceptanceSlipRef']}) filed in OUMGC Admin Candidate Folder.'
                                      : 'ACTION REQUIRED — DIGITAL ACCEPTANCE SLIP: Confirm your acceptance below to activate candidate supervision, unlock prior supervisor progress logs, and notify OUMGC Admin.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: selected['isAccepted'] == true
                                        ? const Color(0xFF166534)
                                        : const Color(0xFF92400E),
                                  ),
                                ),
                              ),
                              if (selected['isAccepted'] != true) ...[
                                const SizedBox(width: 12),
                                ElevatedButton.icon(
                                  key: ValueKey(
                                    'accept_supervision_offer_${selected['offerId']}',
                                  ),
                                  onPressed: () {
                                    final offerObj =
                                        SupervisionHandoffExecutionService
                                            .instance
                                            .allOffers
                                            .where(
                                              (o) =>
                                                  o.offerId ==
                                                  selected['offerId'],
                                            )
                                            .firstOrNull;
                                    if (offerObj != null) {
                                      _handleAcceptSupervisionOffer(offerObj);
                                    }
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: OrbitColors.success,
                                    foregroundColor: Colors.white,
                                  ),
                                  icon: const Icon(
                                    Icons.verified_user_rounded,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Accept Supervision Appointment & Sign Slip',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],

                      // Signatory block
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text('Yours faithfully,', style: TextStyle(fontSize: 11.5)),
                              SizedBox(height: 24),
                              Text('DIRECTOR, OUM GRADUATE CENTRE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF0F2A4A))),
                              Text('Open University Malaysia', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                            ],
                          ),
                          Row(
                            children: [
                              OutlinedButton.icon(
                                onPressed: () {
                                  final isAuthorized = (selected['academicId'] ?? '').toString().toUpperCase() == resolvedAcademicId?.trim().toUpperCase();
                                  if (!isAuthorized) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Unauthorized: Print action rejected.')),
                                    );
                                    return;
                                  }
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(selected['isSample'] == true
                                          ? 'Preparing sample print layout for prototype document (${selected['ref']}). Note: No institutional document issued.'
                                          : 'Preparing print layout for ${selected['ref']}...'),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.print_outlined, size: 14),
                                label: const Text('Print Letter'),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton.icon(
                                onPressed: () {
                                  final isAuthorized = (selected['academicId'] ?? '').toString().toUpperCase() == resolvedAcademicId?.trim().toUpperCase();
                                  if (!isAuthorized) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Unauthorized: Download action rejected.')),
                                    );
                                    return;
                                  }
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      backgroundColor: OrbitColors.blueHorizon,
                                      content: Text(selected['isSample'] == true
                                          ? 'Prototype Demonstration: Download requested for sample letter (${selected['ref']}). PDF file generation is currently unimplemented.'
                                          : 'Downloading Appointment Letter PDF (Candidate: ${selected['candidateName']} · Ref: ${selected['ref']} · Version: ${selected['version'] ?? 'v1.0'}). Note: File generation is currently unimplemented.'),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.download_rounded, size: 14),
                                label: const Text('Download Signed PDF'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0F2A4A),
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ],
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

  // -------------------------------------------------------------
  // TAB 3: NOMINATIONS (PGR01 / PGR02)
  // -------------------------------------------------------------
  Widget _buildNominationsTab(List<ApplicationCase> pendingActions) {
    final nominations = pendingActions
        .where((a) => a.applicationType == ApplicationType.pgr01Nomination)
        .toList();

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('PGR01 / PGR02 Supervisory Nomination Review Queue', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              OrbitBadge(label: '${nominations.length} Pending Acceptance', variant: OrbitBadgeVariant.warning),
            ],
          ),
          const Divider(height: 24),
          if (nominations.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              alignment: Alignment.center,
              child: const Text('No pending supervisor nomination requests at this time.', style: TextStyle(color: Color(0xFF64748B))),
            )
          else
            Column(
              children: nominations.map((app) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7).withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFCD34D)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.how_to_reg_outlined, color: Color(0xFFD97706), size: 24),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${app.candidateName} (${app.candidateId})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                            Text('Programme: ${app.programme} · Faculty: ${app.faculty}', style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
                            Text('Proposed Research: ${app.titleControl.activeTitle}', style: const TextStyle(fontSize: 11.5, fontStyle: FontStyle.italic, color: Color(0xFF64748B))),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          OutlinedButton(
                            onPressed: () {
                              widget.viewModel.supervisorDeclinePgr01(
                                applicationId: app.id,
                                supervisorName: _activeSupervisorName,
                                declineReason: 'Workload capacity limit reached.',
                              );
                            },
                            child: const Text('Decline'),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () {
                              widget.viewModel.supervisorAcceptPgr01(
                                applicationId: app.id,
                                supervisorName: _activeSupervisorName,
                              );
                            },
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F2A4A), foregroundColor: Colors.white),
                            child: const Text('Accept Nomination'),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 4: ALL SUPERVISEES GROUP CHAT & ONLINE MEETING (OUTSIDE INDIVIDUAL SPACE)
  // -------------------------------------------------------------
  Widget _buildCommunityTab(List<DynamicSuperviseeRecord> supervisees) {
    final mainSupervisees = supervisees.where((s) => s.isMainSupervisor).toList();
    final groupSupervisees = mainSupervisees.isNotEmpty ? mainSupervisees : supervisees;
    final groupMessages = widget.viewModel.getSupervisorGroupChatMessages(
      _activeSupervisorName,
      groupSupervisees,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OrbitCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F2A4A).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.groups_rounded, color: Color(0xFF0F2A4A), size: 22),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$_activeSupervisorName — All Supervisees Group Channel',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF0F2A4A)),
                            ),
                            const Text(
                              'Located outside individual supervisee spaces • For Main Supervisor to share general knowledge & hold group meetings with all supervisees (Co-Supervisors excluded to preserve cross-candidate privacy)',
                              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () {
                          SupervisionVideoCallModal.showGroupSupervisionCall(
                            context,
                            supervisorName: _activeSupervisorName,
                            coSupervisors: const [],
                            superviseeNames: groupSupervisees.map((s) => s.name).toList(),
                            activeUserName: _activeSupervisorName,
                            activeUserRole: 'Main Supervisor',
                            onLogMeetingMessage: (logText) {
                              widget.viewModel.sendSupervisorGroupChatMessage(
                                supervisorName: _activeSupervisorName,
                                supervisees: groupSupervisees,
                                senderName: _activeSupervisorName,
                                senderRole: 'Main Supervisor',
                                body: logText,
                              );
                            },
                          );
                        },
                        icon: const Icon(Icons.videocam_rounded, size: 16),
                        label: const Text(
                          'Start Group Video Call / Online Meeting',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF059669),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () {
                          final firstCand = groupSupervisees.firstOrNull;
                          SupervisionMeetingModal.show(
                            context,
                            viewModel: widget.viewModel,
                            candidateId: firstCand?.candidateId ?? 'CGS-2023-8819',
                            candidateName: firstCand != null
                                ? 'All Supervisees Cohort (${groupSupervisees.length} Supervisees)'
                                : 'All Supervisees Cohort',
                            supervisorName: _activeSupervisorName,
                          );
                        },
                        icon: const Icon(Icons.calendar_month_rounded, size: 15),
                        label: const Text(
                          'Schedule Group Meeting',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0F2A4A),
                          side: const BorderSide(color: Color(0xFFCBD5E1)),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Participant Chips for Main Supervisor and All Supervisees ONLY (No Co-Supervisors)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1D4ED8).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFF1D4ED8).withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      'Main Supervisor: $_activeSupervisorName',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF1D4ED8)),
                    ),
                  ),
                  ...groupSupervisees.map(
                    (s) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF059669).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFF059669).withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        'Supervisee: ${s.name}',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF065F46)),
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),

              // Group Chat Messages List
              Container(
                constraints: const BoxConstraints(minHeight: 260, maxHeight: 380),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(14),
                  itemCount: groupMessages.length,
                  itemBuilder: (context, idx) {
                    final msg = groupMessages[idx];
                    final isMe = msg.senderName.toLowerCase().contains(_activeSupervisorName.toLowerCase());
                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        constraints: const BoxConstraints(maxWidth: 560),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isMe ? const Color(0xFF0F2A4A) : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: isMe ? null : Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              children: [
                                Text(
                                  msg.senderName,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                    color: isMe ? Colors.white : const Color(0xFF0F2A4A),
                                  ),
                                ),
                                Text(
                                  '(${msg.senderRole})',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: isMe ? const Color(0xFF93C5FD) : const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              msg.body,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: isMe ? Colors.white : const Color(0xFF1E293B),
                              ),
                            ),
                            if (msg.attachmentName != null) ...[
                              const SizedBox(height: 6),
                              InkWell(
                                onTap: () {
                                  OrbitFilePreviewModal.show(
                                    context,
                                    file: OrbitPlatformFile(name: msg.attachmentName!, size: 0),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: isMe ? Colors.white.withValues(alpha: 0.15) : const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.attach_file, size: 13, color: isMe ? Colors.white : const Color(0xFF0F2A4A)),
                                      const SizedBox(width: 4),
                                      Text(
                                        msg.attachmentName!,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: isMe ? Colors.white : const Color(0xFF0F2A4A),
                                          decoration: TextDecoration.underline,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              OrbitChatComposer(
                key: ValueKey('supervisor_group_chat_$_activeSupervisorName'),
                hintText: 'Share general knowledge, announcement, or resource to all ${groupSupervisees.length} supervisees...',
                sendButtonLabel: 'Send to Group',
                showStorageNote: false,
                onSend: (text, attachment) {
                  if (text.trim().isEmpty && attachment == null) return;
                  widget.viewModel.sendSupervisorGroupChatMessage(
                    supervisorName: _activeSupervisorName,
                    supervisees: groupSupervisees,
                    senderName: _activeSupervisorName,
                    senderRole: 'Main Supervisor',
                    body: text.trim().isEmpty ? 'Shared attachment: ${attachment?.name}' : text.trim(),
                    attachmentName: attachment?.name,
                  );
                  setState(() {});
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: OrbitSpacing.lg),
        OrbitCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Expanded(
                    child: Text('Supervisor Community, Announcements & Best Practice Guidance', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                  SizedBox(width: 8),
                  OrbitBadge(label: 'OUMGC Academic Forum', variant: OrbitBadgeVariant.primary),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Central repository of supervisory policies, workshop schedules, and cross-faculty academic announcements. Individual private supervision channels reside inside each supervisee\'s workbench.',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              const Divider(height: 24),

              // Community Notice Cards
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.campaign_outlined, color: Color(0xFF1D4ED8), size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('OUMGC Notice: Standardized PGR12-1 / PGR12-2 Readiness Evaluation Criteria', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E3A8A))),
                          SizedBox(height: 4),
                          Text(
                            'Supervisors are reminded that under ORBIT governance, Readiness Endorsements (PGR12-1 and PGR12-2) focus exclusively on academic manuscript readiness and qualitative certifications. Panel assessor/examiner nominations are managed independently by the Programme Director and Postgraduate Committee (PGC).',
                            style: TextStyle(fontSize: 11.5, color: Color(0xFF1E40AF)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lightbulb_outline, color: Color(0xFF0F2A4A), size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('Supervisory Best Practice: PGR03 Progress Monitoring Weighting', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          SizedBox(height: 4),
                          Text(
                            'Progress verification utilizes the 30/30/30/10 proportional model (Chapter 1, Chapter 2, Chapter 3, and References/Formatting). Supervisors can verify candidate drafts directly from the Supervisee Docket.',
                            style: TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // TAB 5: PGR12-1 PROPOSAL DEFENCE RECOMMENDATION
  // -------------------------------------------------------------
  Widget _buildPdEndorsementTab() {
    final baselineCases =
        widget.viewModel.getPdEndorsementQueueForSupervisor(_activeSupervisorName);

    // Target candidate priority resolution (from deep link or 360 drawer navigation)
    final targetCandidateId = _targetCandidateId ??
        (widget.targetCandidateId?.isNotEmpty == true ? widget.targetCandidateId : null);

    final activeProf = InstitutionConfig.activeProfile;
    final normalizedActiveSupervisorName = _activeSupervisorName.trim().replaceAll(RegExp(r'\s+'), ' ');
    final isAhmadZaidi = activeProf.academicId == 'ACAD-AHMAD-ZAIDI' ||
        activeProf.id == 'supervisor_ahmad_zaidi' ||
        normalizedActiveSupervisorName == 'Prof. Dr. Ahmad Zaidi' ||
        _activeSupervisorName.trim().toLowerCase() == 'prof. dr. ahmad zaidi';
    final isSazrinTargeted = targetCandidateId == 'CGS-2026-PROP';

    // Priority 1: Check if target candidate matches a PGR12-1 application
    ApplicationCase? targetCase;
    if (targetCandidateId != null) {
      if (isSazrinTargeted) {
        // Sazrin's case may be displayed only when the active supervisor is authorized for Sazrin (Prof. Dr. Ahmad Zaidi)
        if (isAhmadZaidi) {
          targetCase = widget.viewModel.applications.where((a) =>
              a.stage != ApplicationStage.draft &&
              a.waitingWith != WaitingWithParty.candidate &&
              a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
              (a.candidateId == 'CGS-2026-PROP' || a.id == 'APP-2026-SAZRIN-PGR12-1')).firstOrNull;
        }
      } else {
        targetCase = widget.viewModel.applications.where((a) =>
            a.stage != ApplicationStage.draft &&
            a.waitingWith != WaitingWithParty.candidate &&
            a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
            (a.candidateId == targetCandidateId || a.id == targetCandidateId)).firstOrNull;
      }
    }

    // Default to Sazrin's authoritative case ONLY on Ahmad Zaidi desk if no specific target case is resolved
    if (targetCase == null && isAhmadZaidi) {
      targetCase = widget.viewModel.applications.where((a) =>
          a.stage != ApplicationStage.draft &&
          a.waitingWith != WaitingWithParty.candidate &&
          a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
          (a.candidateId == 'CGS-2026-PROP' || a.id == 'APP-2026-SAZRIN-PGR12-1')).firstOrNull;
    }

    final List<ApplicationCase> pdCases = [];
    final seenIds = <String>{};
    if (targetCase != null) {
      pdCases.add(targetCase);
      seenIds.add(targetCase.id);
      seenIds.add(targetCase.candidateId);
    }
    for (final c in baselineCases) {
      if (seenIds.contains(c.id) || seenIds.contains(c.candidateId)) continue;
      // Strictly exclude UAT fixtures from normal runtime
      if (c.candidateId == Pgr12_1UatFixture.fixtureCandidateId || c.id == Pgr12_1UatFixture.fixtureId) {
        if (!widget.viewModel.showUatControls || !widget.viewModel.isPgr12_1UatModeEnabled) continue;
      }
      pdCases.add(c);
      seenIds.add(c.id);
      seenIds.add(c.candidateId);
    }

    // Include isolated test fixture only if developer UAT mode controls are explicitly active in tests
    if (widget.viewModel.showUatControls &&
        widget.viewModel.isPgr12_1UatModeEnabled &&
        widget.viewModel.pgr12_1UatCase != null &&
        !pdCases.any((c) => c.id == widget.viewModel.pgr12_1UatCase!.id)) {
      pdCases.add(widget.viewModel.pgr12_1UatCase!);
    }

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Supervisor Readiness Verification for Proposal Defence Application',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 12),
              Row(
                children: [
                  if (widget.viewModel.showUatControls) ...[
                    OutlinedButton.icon(
                      key: const ValueKey('toggle_pgr12_1_uat_mode_button'),
                      onPressed: () {
                        widget.viewModel.setPgr12_1UatMode(!widget.viewModel.isPgr12_1UatModeEnabled);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: widget.viewModel.isPgr12_1UatModeEnabled ? const Color(0xFFD97706) : const Color(0xFF64748B),
                        side: BorderSide(
                          color: widget.viewModel.isPgr12_1UatModeEnabled ? const Color(0xFFF59E0B) : const Color(0xFFCBD5E1),
                        ),
                      ),
                      icon: Icon(
                        widget.viewModel.isPgr12_1UatModeEnabled ? Icons.science : Icons.science_outlined,
                        size: 14,
                      ),
                      label: Text(
                        widget.viewModel.isPgr12_1UatModeEnabled ? 'UAT Mode: Active' : 'Enable UAT Mode',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (widget.viewModel.isPgr12_1UatModeEnabled) ...[
                      OutlinedButton.icon(
                        key: const ValueKey('reset_pgr12_1_uat_fixture_button'),
                        onPressed: () {
                          widget.viewModel.resetPgr12_1UatFixture();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('PGR12-1 UAT Test Fixture reset to initial returnedForAction state.'),
                              backgroundColor: OrbitColors.blueHorizon,
                            ),
                          );
                        },
                        icon: const Icon(Icons.refresh, size: 14),
                        label: const Text('Reset UAT Fixture', style: TextStyle(fontSize: 12)),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                  OrbitBadge(label: '${pdCases.length} Cases', variant: OrbitBadgeVariant.primary),
                ],
              ),
            ],
          ),
          if (widget.viewModel.isPgr12_1UatModeEnabled && widget.viewModel.showUatControls) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: Color(0xFFD97706)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'PGR12-1 Isolated UAT Mode Active: Synthetic Case APP-2026-RETURNED-01 loaded for supervisor evaluation & assessor nomination testing. Excluded from master data and canonical registries.',
                      style: TextStyle(fontSize: 11.5, color: Color(0xFF92400E)),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const Divider(height: 24),
          if (pdCases.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              alignment: Alignment.center,
              child: const Column(
                children: [
                  Icon(Icons.inbox_outlined, size: 40, color: Color(0xFF94A3B8)),
                  SizedBox(height: 12),
                  Text(
                    'No proposal defence endorsement cases pending supervisor action.',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                  ),
                ],
              ),
            )
          else
            Column(
              children: pdCases.map((app) {
              final supervisorDisplayName = app.supervisors.isNotEmpty
                  ? app.supervisors.first.name
                  : (app.candidateId == 'CGS-2026-PROP' ? 'Prof. Dr. Ahmad Zaidi' : _activeSupervisorName);
              final activeReport = widget.viewModel.getOrCreatePgr12_1Report(
                app,
                supervisorName: supervisorDisplayName,
              );
              final isReadOnlyCase = !ApplicationsViewModel.isSupervisorEndorsementAllowed(app.stage);
              final isReturned = app.stage == ApplicationStage.returnedForAction ||
                  app.stage == ApplicationStage.returnedForAmendment;
              final existingNominees = app.nominees.isNotEmpty
                  ? app.nominees.map((n) => ExternalAssessorNominee(
                      name: n.name,
                      institution: n.institution,
                      qualification: n.qualification,
                      expertise: n.expertise,
                      email: n.email ?? '',
                      phone: n.phone ?? '',
                      source: AssessorNominationSource.newExternalNomination,
                      cvFileName: n.cvFileName,
                    )).toList()
                  : activeReport.proposedAssessorNominees;

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(app.candidateName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE2E8F0),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  app.candidateId,
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text('${app.programme} · ${app.faculty}', style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
                          const SizedBox(height: 2),
                          Text('Main Supervisor: $supervisorDisplayName', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF1E293B))),
                          const SizedBox(height: 2),
                          Text('Research Title: ${app.titleControl.activeTitle}', style: const TextStyle(fontSize: 12, color: Color(0xFF334155))),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              OrbitBadge(label: app.stage.label, variant: app.stage.badgeVariant),
                              OrbitBadge(
                                label: activeReport.isDraft ? 'Review Status: In Progress' : 'Review Status: Endorsed',
                                variant: activeReport.isDraft ? OrbitBadgeVariant.warning : OrbitBadgeVariant.success,
                              ),
                              if (app.stage == ApplicationStage.blockedAdditionalInfo && app.blockerReason != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF2F2),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: const Color(0xFFFCA5A5)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.error_outline, size: 13, color: Color(0xFFDC2626)),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          'Action Required: ${app.blockerReason!} (Owner: ${app.blockerResponsibleParty ?? "Main Supervisor"})',
                                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF991B1B)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          if (existingNominees.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: existingNominees.map((n) {
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: const Color(0xFFBFDBFE)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.person_outline, size: 13, color: Color(0xFF1D4ED8)),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Nominee: ${n.name} (${n.institution})',
                                        style: const TextStyle(fontSize: 11, color: Color(0xFF1E40AF)),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: () {
                        Pgr12_1SupervisorReportModal.show(
                          context,
                          viewModel: widget.viewModel,
                          isReadOnly: isReadOnlyCase,
                          returnedForActionReason: isReturned ? app.blockerReason : null,
                          report: activeReport,
                          onSaveDraft: (saved) {
                            widget.viewModel.saveSupervisorPgr12_1Draft(saved);
                            setState(() {});
                          },
                          onSubmit: (r) {
                            final mappedNominees = r.proposedAssessorNominees.map((n) {
                              final isDir = n.source == AssessorNominationSource.orbitDirectory;
                              return ExaminerNominee(
                                name: n.name,
                                role: 'External Assessor',
                                institution: n.institution,
                                designation: 'External Assessor',
                                qualification: n.qualification,
                                expertise: n.expertise,
                                isCvAttached: n.hasCvAttached,
                                cvFileName: n.cvFileName,
                                nominationSource: isDir ? 'ORBIT External Directory' : 'New External Assessor Nomination',
                                email: n.email.trim().isNotEmpty ? n.email.trim() : null,
                                remarks: n.remarks,
                                submittedAt: DateTime.now(),
                                governanceStatus: 'Proposed by Supervisor',
                                isExternal: true,
                              );
                            }).toList();
                            widget.viewModel.supervisorEndorsePgr12_1(
                              applicationId: app.id,
                              supervisorName: supervisorDisplayName,
                              nominees: mappedNominees,
                            );
                            widget.viewModel.saveSupervisorPgr12_1Draft(r);
                            setState(() {});
                          },
                        );
                      },
                      icon: Icon(
                        isReadOnlyCase
                            ? Icons.visibility_outlined
                            : (isReturned ? Icons.edit_outlined : Icons.verified_outlined),
                        size: 16,
                      ),
                      label: Text(
                        isReadOnlyCase
                            ? 'View Form PGR12-1'
                            : (isReturned ? 'Edit Form PGR12-1' : 'Open Form PGR12-1'),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F2A4A),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 6: PGR12-2 VIVA RECOMMENDATION
  // -------------------------------------------------------------
  Widget _buildVivaEndorsementTab() {
    final vivaCases = widget.viewModel
        .getVivaEndorsementQueueForSupervisor(_activeSupervisorName);

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Form PGR12-2 Viva Voce Thesis Endorsement Desk', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              OrbitBadge(label: '${vivaCases.length} Cases', variant: OrbitBadgeVariant.primary),
            ],
          ),
          const Divider(height: 24),
          if (vivaCases.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
              alignment: Alignment.center,
              child: const Column(
                children: [
                  Icon(Icons.inbox_outlined, size: 40, color: Color(0xFF94A3B8)),
                  SizedBox(height: 12),
                  Text(
                    'No actionable Viva Voce cases currently pending supervisor endorsement.',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Candidates must record Actual Word Count and complete final submission before appearing in this queue.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                  ),
                ],
              ),
            )
          else
            Column(
              children: vivaCases.map((app) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(app.candidateName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          Text('Thesis Title: ${app.titleControl.activeTitle}', style: const TextStyle(fontSize: 12, color: Color(0xFF334155))),
                          const SizedBox(height: 4),
                          OrbitBadge(label: app.stage.label, variant: app.stage.badgeVariant),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        Pgr12_2SupervisorReportModal.show(
                          context,
                          report: widget.viewModel.getPgr12_2Report(app.id) ??
                              Pgr12_2SupervisorReport(
                            id: 'PGR12-2-${app.id}',
                            applicationId: app.id,
                            candidateId: app.candidateId,
                            candidateName: app.candidateName,
                            programme: app.programme,
                            learningCentre: null,
                            icPassportNumber: null,
                            intake: null,
                            currentSemester: null,
                            researchTitle: app.titleControl.activeTitle,
                            supervisorName: _activeSupervisorName,
                            supervisorAffiliation: AcademicProfileRepository.getProfileByName(_activeSupervisorName).faculty,
                            thesisDocumentName: app.documents.where((d) => d.name.toLowerCase().contains('thesis')).firstOrNull?.name ?? 'Full_Thesis_Dissertation_Draft.pdf',
                            turnitinReportName: app.documents.where((d) => d.name.toLowerCase().contains('turnitin')).firstOrNull?.name ?? 'Learning_Centre_Turnitin_Report.pdf',
                            turnitinSimilarityScore: app.turnitinSimilarity ?? 18.0,
                            turnitinGeneratingLearningCentre: 'Learning Centre',
                            formattingChecklistDocumentName: app.documents.where((d) => d.name.toLowerCase().contains('checklist')).firstOrNull?.name ?? 'Thesis_Formatting_Checklist.pdf',
                            candidateActualWordCount: app.actualWordCount,
                          ),
                          onSaveDraft: (saved) {
                            widget.viewModel.saveSupervisorPgr12_2Draft(saved);
                          },
                          onSubmit: (r) {
                            widget.viewModel.saveSupervisorPgr12_2Draft(r);
                            widget.viewModel.supervisorEndorsePgr12_2(
                              applicationId: app.id,
                              supervisorName: _activeSupervisorName,
                            );
                          },
                        );
                      },
                      icon: const Icon(Icons.verified_outlined, size: 16),
                      label: const Text('Open Form PGR12-2'),
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F2A4A), foregroundColor: Colors.white),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 7: PGR11-3 VERIFICATION
  // -------------------------------------------------------------
  Widget _buildPgr11_3VerificationTab(List<DynamicSuperviseeRecord> supervisees) {
    final pgr11_3Candidates = supervisees.where((s) =>
        s.candidateId == 'CAND-8821' ||
        s.correctionProgress?.correctionType == CorrectionStageType.proposalDefenceMinor ||
        (s.pendingActionDescription?.contains('PGR11-3') ?? false)).toList();

    if (pgr11_3Candidates.isEmpty) {
      return OrbitCard(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Center(
            child: Column(
              children: const [
                Icon(Icons.check_circle_outline, color: OrbitColors.success, size: 40),
                SizedBox(height: 12),
                Text('No Pending PGR11-3 Verifications', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                SizedBox(height: 4),
                Text('None of your active supervisees currently require Post-Proposal Defence Minor Corrections verification.', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
              ],
            ),
          ),
        ),
      );
    }

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Form PGR11-3 Post-Proposal Defence Minor Corrections Verification', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              OrbitBadge(
                label: '${pgr11_3Candidates.length} Verification${pgr11_3Candidates.length > 1 ? 's' : ''} Required',
                variant: OrbitBadgeVariant.warning,
              ),
            ],
          ),
          const Divider(height: 24),
          ...pgr11_3Candidates.map((c) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Candidate: ${c.name} (${c.candidateId})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      const OrbitBadge(label: 'Minor Corrections Submitted', variant: OrbitBadgeVariant.info),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Research Title: ${c.researchTitle}', style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
                  const SizedBox(height: 12),
                  const Text(
                    'Candidate has submitted the formal PGR11-3 amendment compliance matrix with tracked changes against assessor reports. Supervisor verification is required before PGC endorsement.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF334155)),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () {
                          final existingRecord = widget.viewModel.getCorrectionProgress(c.candidateId) ??
                              CorrectionProgressRecord(
                                candidateId: c.candidateId,
                                correctionType: CorrectionStageType.proposalDefenceMinor,
                                outcomeRecordedDate: DateTime.now().subtract(const Duration(days: 15)),
                                submissionDeadline: DateTime.now().add(const Duration(days: 75)),
                                correctionReportTitle: 'Proposal Defence Corrections — ${c.name}',
                                completionPercentage: 85.0,
                                isAmendedProposalUploaded: true,
                                isReviewerEndorsed: false,
                                isSupervisorVerified: false,
                              );
                          CorrectionMatrixModal.show(
                            context,
                            record: existingRecord,
                            candidateName: c.name,
                            candidateMatric: c.candidateId,
                            programme: c.programme,
                            researchTitle: c.researchTitle,
                            isSupervisorView: true,
                            onSave: (rec) {
                              widget.viewModel.updateCorrectionProgress(correction: rec);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: OrbitColors.success,
                                  content: Text('Form PGR11-3 verified and digitally signed for ${c.name}.'),
                                ),
                              );
                            },
                          );
                        },
                        icon: const Icon(Icons.table_chart_outlined, size: 16),
                        label: const Text('Open PGR11-3 Correction Matrix'),
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF065F46), foregroundColor: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 8: PGR09-2 VERIFICATION
  // -------------------------------------------------------------
  Widget _buildPgr09_2VerificationTab() {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text('Form PGR09-2 Post-Viva Voce Thesis Corrections Verification Desk', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              OrbitBadge(label: 'Interactive Matrix Available', variant: OrbitBadgeVariant.primary),
            ],
          ),
          const Divider(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    Text('Candidate: Kavitha a/p Rajan (CGS-2022-9011)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    OrbitBadge(label: 'Post-Viva Minor Corrections', variant: OrbitBadgeVariant.info),
                  ],
                ),
                const SizedBox(height: 8),
                const Text('Research Title: Mobile Learning and Inquiry Pedagogies in STEM Distance Education', style: TextStyle(fontSize: 12, color: Color(0xFF475569))),
                const SizedBox(height: 12),
                const Text(
                  'Traceable post-viva thesis correction report. Supervisor verifies candidate revisions against Examination Committee recommendations.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF334155)),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        final existingRecord = widget.viewModel.getCorrectionProgress('CGS-2022-9011') ??
                            CorrectionProgressRecord(
                              candidateId: 'CGS-2022-9011',
                              correctionType: CorrectionStageType.vivaVoceMinor,
                              outcomeRecordedDate: DateTime.now().subtract(const Duration(days: 10)),
                              submissionDeadline: DateTime.now().add(const Duration(days: 80)),
                              correctionReportTitle: 'Post-Viva Thesis Corrections — STEM Distance Education',
                              completionPercentage: 90.0,
                              isAmendedProposalUploaded: true,
                              isReviewerEndorsed: false,
                              isSupervisorVerified: true,
                            );
                        CorrectionMatrixModal.show(
                          context,
                          record: existingRecord,
                          candidateName: 'Kavitha a/p Rajan',
                          candidateMatric: 'CGS-2022-9011',
                          programme: 'Doctor of Philosophy (Education)',
                          researchTitle: 'Mobile Learning and Inquiry Pedagogies in STEM Distance Education',
                          isSupervisorView: true,
                          onSave: (rec) {
                            widget.viewModel.updateCorrectionProgress(correction: rec);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                backgroundColor: OrbitColors.success,
                                content: Text('Form PGR09-2 verified and digitally signed for Kavitha a/p Rajan.'),
                              ),
                            );
                          },
                        );
                      },
                      icon: const Icon(Icons.table_chart_outlined, size: 16),
                      label: const Text('Open PGR09-2 Correction Matrix'),
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4338CA), foregroundColor: Colors.white),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 11: HONORARIUM & PAYMENT GOVERNANCE DESK
  // -------------------------------------------------------------
  Widget _buildHonorariumDeskTab() {
    final profile = AcademicProfileRepository.getProfileByName(_activeSupervisorName);
    if (!InstitutionalHonorariumPolicy.isAcademicEligibleForHonorarium(profile.academicCategory)) {
      return Container(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDF4),
          borderRadius: OrbitSpacing.borderRadiusLg,
          border: Border.all(color: const Color(0xFFBBF7D0)),
        ),
        child: const Row(
          children: [
            Icon(Icons.info_outline, color: Color(0xFF16A34A), size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Personal Academic Honorarium Ineligible: Regular salaried OUM academic duties are remunerated through standard monthly payroll. Personal honorarium tracking applies only to external academics.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF166534), fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
    }
    final claims = widget.viewModel.getHonorariumClaimsForUser(_activeSupervisorName);
    final inReviewCount = claims.where((c) =>
        c.workflowStatus == SupervisorPaymentWorkflowStatus.oumgcProcessing ||
        c.workflowStatus == SupervisorPaymentWorkflowStatus.facultyBudgetEndorsed ||
        c.workflowStatus == SupervisorPaymentWorkflowStatus.directorOumgcApproved ||
        c.workflowStatus == SupervisorPaymentWorkflowStatus.readyForOumgcProcessing).length;
    final submittedCount = claims.where((c) =>
        c.workflowStatus == SupervisorPaymentWorkflowStatus.submittedToFinance ||
        c.workflowStatus == SupervisorPaymentWorkflowStatus.awaitingFinanceConfirmation).length;
    final paidCount = claims.where((c) => c.workflowStatus == SupervisorPaymentWorkflowStatus.paid).length;

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text('My Honorarium & Payments Status Desk', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text('Authoritative 9-stage payment governance lifecycle tracking. System-generated payment records derived from accepted appointments and verified academic milestones.', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 24),

          // Lifecycle 9-Stage Stepper Overview Card
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('INSTITUTIONAL PAYMENT GOVERNANCE LIFECYCLE (9 STAGES):', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11, color: Color(0xFF0F2A4A))),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: const [
                      Text('1. Not Initiated', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                      Text(' → ', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                      Text('2. Academic Task Completed', style: TextStyle(fontSize: 11, color: Color(0xFF0284C7), fontWeight: FontWeight.bold)),
                      Text(' → ', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                      Text('3. Ready for OUMGC Processing', style: TextStyle(fontSize: 11, color: Color(0xFFD97706), fontWeight: FontWeight.bold)),
                      Text(' → ', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                      Text('4. OUMGC Processing', style: TextStyle(fontSize: 11, color: Color(0xFFD97706))),
                      Text(' → ', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                      Text('5. Faculty Endorsement', style: TextStyle(fontSize: 11, color: Color(0xFF0F2A4A))),
                      Text(' → ', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                      Text('6. Director Approval', style: TextStyle(fontSize: 11, color: Color(0xFF0F2A4A))),
                      Text(' → ', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                      Text('7. Submitted to Finance', style: TextStyle(fontSize: 11, color: Color(0xFF7C3AED), fontWeight: FontWeight.bold)),
                      Text(' → ', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                      Text('8. Awaiting Confirmation', style: TextStyle(fontSize: 11, color: Color(0xFF7C3AED))),
                      Text(' → ', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                      Text('9. Paid', style: TextStyle(fontSize: 11, color: Color(0xFF16A34A), fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Summary Metrics Cards
          Row(
            children: [
              _buildHonorariumMetricCard('Registered Records', OrbitGrammarHelper.formatRecords(claims.length), const Color(0xFF0F2A4A)),
              const SizedBox(width: 12),
              _buildHonorariumMetricCard('In Governance Review', OrbitGrammarHelper.formatRecords(inReviewCount), const Color(0xFFD97706)),
              const SizedBox(width: 12),
              _buildHonorariumMetricCard('Submitted to Finance', OrbitGrammarHelper.formatRecords(submittedCount), const Color(0xFF7C3AED)),
              const SizedBox(width: 12),
              _buildHonorariumMetricCard('Reconciled & Paid', OrbitGrammarHelper.formatRecords(paidCount), const Color(0xFF16A34A)),
            ],
          ),
          const SizedBox(height: 20),

          // Claims Table
          if (claims.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              alignment: Alignment.center,
              child: const Text('No payment records registered for this academic profile.', style: TextStyle(color: Color(0xFF64748B))),
            )
          else
            Table(
              columnWidths: const {
                0: FlexColumnWidth(1.8),
                1: FlexColumnWidth(2.5),
                2: FlexColumnWidth(2.2),
                3: FlexColumnWidth(2.2),
                4: FlexColumnWidth(1.8),
                5: FlexColumnWidth(1.5),
              },
              children: [
                TableRow(
                  decoration: const BoxDecoration(color: Color(0xFFF1F5F9)),
                  children: [
                    _buildTableHeaderCell('Record Ref / Role'),
                    _buildTableHeaderCell('Candidate & Programme'),
                    _buildTableHeaderCell('Milestone & Trigger'),
                    _buildTableHeaderCell('Governance Status'),
                    _buildTableHeaderCell('Rate / Amount'),
                    _buildTableHeaderCell('Audit Actions'),
                  ],
                ),
                ...claims.map((claim) {
                  return TableRow(
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(OrbitSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(claim.claimId, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF0F2A4A))),
                            Text(claim.payeeRole, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(OrbitSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(claim.candidateName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                            Text('${claim.candidateId} · ${claim.programme}', style: const TextStyle(fontSize: 11, color: Color(0xFF475569))),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(OrbitSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(claim.milestoneStage.label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text('Configured Trigger / Payment Condition: ${claim.triggerEventDescription}', style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B), fontStyle: FontStyle.italic)),
                            if (claim.phase1 != null || claim.phase2 != null) ...[
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (claim.phase1 != null) ...[
                                      Text(
                                        '• ${claim.phase1!.phaseName}: RM${claim.phase1!.configuredAmount.toStringAsFixed(0)} · Status: ${claim.phase1!.workflowStatus.label}',
                                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                                      ),
                                    ],
                                    if (claim.phase2 != null) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        '• ${claim.phase2!.phaseName}: RM${claim.phase2!.configuredAmount.toStringAsFixed(0)} · Status: ${claim.phase2!.workflowStatus.label}',
                                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                                      ),
                                    ],
                                    const SizedBox(height: 3),
                                    const Text(
                                      '*"No corrections" readiness subject to OUM confirmation',
                                      style: TextStyle(fontSize: 9, color: Color(0xFF64748B), fontStyle: FontStyle.italic),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(OrbitSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            OrbitBadge(label: claim.workflowStatus.label, variant: claim.workflowStatus.badgeVariant),
                            if (claim.financeAgeingDisplay != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                claim.financeAgeingDisplay!,
                                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF7C3AED)),
                              ),
                            ],
                            if (claim.paymentVoucherNumber != null) ...[
                              const SizedBox(height: 2),
                              Text('Ref: ${claim.paymentVoucherNumber}', style: const TextStyle(fontSize: 10, color: Color(0xFF16A34A))),
                            ],
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(OrbitSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              claim.formattedAmount,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                            ),
                            if (claim.phase1 != null || claim.phase2 != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Phase 1: RM${claim.phase1?.configuredAmount.toStringAsFixed(0) ?? "0"} + Phase 2: RM${claim.phase2?.configuredAmount.toStringAsFixed(0) ?? "0"}',
                                style: const TextStyle(fontSize: 9.5, color: Color(0xFF64748B)),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(OrbitSpacing.sm),
                        child: OutlinedButton(
                          onPressed: () {
                            _showClaimAuditModal(claim);
                          },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            textStyle: const TextStyle(fontSize: 11),
                          ),
                          child: const Text('View Audit'),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
        ],
      ),
    );
  }

  void _showClaimAuditModal(HonorariumClaimRecord claim) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.history_rounded, color: Color(0xFF0F2A4A)),
            const SizedBox(width: 8),
            Text('Claim Audit Trail: ${claim.claimId}'),
          ],
        ),
        content: SizedBox(
          width: 500,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Payee: ${claim.payeeName} (${claim.payeeRole})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              Text('Candidate: ${claim.candidateName} (${claim.candidateId})', style: const TextStyle(fontSize: 12)),
              Text('Current Status: ${claim.workflowStatus.label}', style: const TextStyle(fontSize: 12, color: Color(0xFF0F2A4A), fontWeight: FontWeight.w600)),
              if (claim.phase1 != null || claim.phase2 != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('SUPERVISOR PAYMENT PHASE BREAKDOWN:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10.5, color: Color(0xFF0F2A4A))),
                      const SizedBox(height: 6),
                      if (claim.phase1 != null) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${claim.phase1!.phaseName}: RM${claim.phase1!.configuredAmount.toStringAsFixed(2)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                            OrbitBadge(label: claim.phase1!.workflowStatus.label, variant: claim.phase1!.workflowStatus.badgeVariant),
                          ],
                        ),
                        Text('Milestone: ${claim.phase1!.requiredMilestoneDescription}', style: const TextStyle(fontSize: 10, color: Color(0xFF64748B))),
                      ],
                      if (claim.phase2 != null) ...[
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${claim.phase2!.phaseName}: RM${claim.phase2!.configuredAmount.toStringAsFixed(2)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                            OrbitBadge(label: claim.phase2!.workflowStatus.label, variant: claim.phase2!.workflowStatus.badgeVariant),
                          ],
                        ),
                        Text('Milestone: ${claim.phase2!.requiredMilestoneDescription}', style: const TextStyle(fontSize: 10, color: Color(0xFF64748B))),
                      ],
                      const SizedBox(height: 6),
                      const Text(
                        '• "No corrections" payment readiness remains subject to official OUM confirmation.',
                        style: TextStyle(fontSize: 9.5, color: Color(0xFF64748B), fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                ),
              ],
              const Divider(height: 20),
              const Text('STATUS TRANSITION HISTORY:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
              const SizedBox(height: 8),
              if (claim.statusHistory.isEmpty)
                const Text('No status transitions recorded yet.', style: TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)))
              else
                ...claim.statusHistory.map((h) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check_circle_outline, size: 14, color: Color(0xFF16A34A)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${h.timestamp.day}/${h.timestamp.month}/${h.timestamp.year} ${h.timestamp.hour}:${h.timestamp.minute.toString().padLeft(2, '0')} — ${h.fromStatus.label} → ${h.toStatus.label}\nActor: ${h.actor}${h.remarks != null ? ' (${h.remarks})' : ''}',
                            style: const TextStyle(fontSize: 11, color: Color(0xFF334155)),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _buildHonorariumMetricCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 11.5, color: color, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _buildTableHeaderCell(String text) {
    return Padding(
      padding: const EdgeInsets.all(OrbitSpacing.sm),
      child: Text(text, style: OrbitTypography.tableHeader()),
    );
  }
}
