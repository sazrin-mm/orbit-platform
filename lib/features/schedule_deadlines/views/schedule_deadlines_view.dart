import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../shared/services/exporter/paper_exporter.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../../shared/widgets/orbit_window_modal.dart';
import '../../dashboard/data/mock_dashboard_repository.dart';
import '../../dashboard/models/dashboard_data.dart';
import '../../governance/models/governance_models.dart';
import '../../governance/view_models/governance_view_model.dart';
import '../../governance/views/widgets/pgr12/pgr12_operational_workspace_modal.dart';
import '../../workload/data/mock_workload_repository.dart';
import '../../workload/models/workload_data.dart';
import '../../workload/view_models/workload_view_model.dart';

/// Flagship Time-Based Operations Centre for ORBIT.
///
/// Answers the core operational questions:
/// "What is happening, what is coming due, and what is already overdue?"
///
/// Provides four focused operational views over authoritative domain data:
/// 1. Calendar: Visual monthly operational calendar with session details & Google Meet links.
/// 2. Upcoming: Chronological forthcoming operational sessions and milestones.
/// 3. Due Soon: Time-sensitive obligations (assessor/examiner reading clocks, condition clearances).
/// 4. Overdue: Exception and intervention queue with direct action/escalation links.
class ScheduleDeadlinesView extends StatefulWidget {
  const ScheduleDeadlinesView({
    super.key,
    this.initialTab = 0,
    this.initialFilter,
    this.onNavigateBack,
    this.onNavigateToRoute,
  });

  final int initialTab;
  final String? initialFilter;
  final VoidCallback? onNavigateBack;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<ScheduleDeadlinesView> createState() => _ScheduleDeadlinesViewState();
}

class _ScheduleDeadlinesViewState extends State<ScheduleDeadlinesView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final MockDashboardRepository _dashboardRepo = const MockDashboardRepository();
  final MockWorkloadRepository _workloadRepo = const MockWorkloadRepository();
  final GovernanceViewModel _govViewModel = GovernanceViewModel();
  late final WorkloadViewModel _workloadViewModel;

  late List<UpcomingSession> _sessions;
  int? _selectedCalendarDay = 15;
  String _calendarFilter = 'All';
  bool _isGoogleCalendarSynced = true;
  final List<Map<String, dynamic>> _customEvents = [];
  int _currentMonthIndex = 1; // 0: August 2026, 1: September 2026, 2: October 2026, 3: November 2026
  String? _selectedSessionId = 'sess-06';
  bool _showDetailedEventCard = true;
  String _selectedRsvp = 'Yes';
  String _calendarViewMode = 'Monthly'; // 'Today', 'Weekly', 'Monthly'

  bool _matchesSessionDate(UpcomingSession s, int day, String monthShort) {
    final parts = s.date.trim().split(' ');
    if (parts.length < 2) return false;
    final sessionDay = int.tryParse(parts[0]);
    if (sessionDay != day) return false;
    return parts[1].toLowerCase() == monthShort.toLowerCase();
  }

  static const List<Map<String, dynamic>> _months = [
    {
      'name': 'August 2026',
      'shortName': 'Aug 2026',
      'startOffset': 5, // Sat = 5
      'totalDays': 31,
    },
    {
      'name': 'September 2026',
      'shortName': 'Sep 2026',
      'startOffset': 1, // Tue = 1
      'totalDays': 30,
    },
    {
      'name': 'October 2026',
      'shortName': 'Oct 2026',
      'startOffset': 3, // Thu = 3
      'totalDays': 31,
    },
    {
      'name': 'November 2026',
      'shortName': 'Nov 2026',
      'startOffset': 6, // Sun = 6
      'totalDays': 30,
    },
  ];

  List<List<int?>> _generateMonthWeeks(int monthIndex) {
    final m = _months[monthIndex];
    final int startOffset = m['startOffset'] as int;
    final int totalDays = m['totalDays'] as int;

    final List<int?> allDays = [];
    for (int i = 0; i < startOffset; i++) {
      allDays.add(null);
    }
    for (int d = 1; d <= totalDays; d++) {
      allDays.add(d);
    }
    while (allDays.length % 7 != 0) {
      allDays.add(null);
    }

    final List<List<int?>> weeks = [];
    for (int i = 0; i < allDays.length; i += 7) {
      weeks.add(allDays.sublist(i, i + 7));
    }
    return weeks;
  }

  static const List<Tab> tabs = [
    Tab(
      icon: Icon(Icons.calendar_month_outlined, size: 18),
      text: 'Calendar',
    ),
    Tab(
      icon: Icon(Icons.schedule_outlined, size: 18),
      text: 'Upcoming',
    ),
    Tab(
      icon: Icon(Icons.hourglass_bottom_rounded, size: 18),
      text: 'Due Soon',
    ),
    Tab(
      icon: Icon(Icons.warning_amber_rounded, size: 18),
      text: 'Overdue',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _sessions = List<UpcomingSession>.from(_dashboardRepo.getUpcomingSessions());
    _workloadViewModel = WorkloadViewModel();
    _tabController = TabController(
      length: tabs.length,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, tabs.length - 1),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _govViewModel.dispose();
    _workloadViewModel.dispose();
    super.dispose();
  }

  void _openCaseWorkspace(BuildContext context, {String? caseId, String? candidateName}) {
    // 0. Guard against institutional governance committee meetings (PGC / MJPAU)
    //    being opened as individual student examination cases.
    for (final s in _sessions) {
      if ((caseId != null && (s.id == caseId || s.candidateId == caseId)) ||
          (candidateName != null &&
              s.candidateName.toLowerCase().trim() == candidateName.toLowerCase().trim())) {
        if (s.isGovernanceMeeting) {
          if (widget.onNavigateToRoute != null) {
            widget.onNavigateToRoute!('governance');
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Opening Governance Committee Docket: ${s.candidateName} (${s.candidateId})'),
                backgroundColor: OrbitColors.blueHorizon,
              ),
            );
          }
          return;
        }
        break;
      }
    }

    // 1. Check if the case already exists in the governance view model
    GovernanceCase? matchedCase;
    for (final x in _govViewModel.cases) {
      if (x.id == caseId ||
          (candidateName != null &&
              x.candidateName.toLowerCase().trim() == candidateName.toLowerCase().trim())) {
        matchedCase = x;
        break;
      }
    }

    final fallbackCase = _govViewModel.cases.isNotEmpty ? _govViewModel.cases.first : null;
    final GovernanceCase c;

    if (matchedCase != null) {
      c = matchedCase;
    } else if (fallbackCase != null) {
      // 2. Synthesize an authentic, case-specific GovernanceCase tailored to the exact session & candidate
      final allSessions = _sessions.where((s) => s.isCandidateExamination).toList();
      UpcomingSession? session;
      for (final s in allSessions) {
        if (s.id == caseId ||
            (candidateName != null &&
                s.candidateName.toLowerCase().contains(candidateName.toLowerCase()))) {
          session = s;
          break;
        }
      }

      final cName = session?.candidateName ?? candidateName ?? 'Ahmad Razak Bin Ismail';
      final cId = session?.candidateId ?? (caseId != null && (caseId.startsWith('CGS') || caseId.startsWith('CAND')) ? caseId : 'CGS-2021-4412');
      final rawProg = session?.programme ?? 'Doctor of Philosophy (Education)';
      final isViva = session != null && session.sessionType.toLowerCase().contains('viva');
      final isEdu = rawProg.toLowerCase().contains('education') || rawProg.toLowerCase().contains('edu');
      final isIt = rawProg.toLowerCase().contains('it') || rawProg.toLowerCase().contains('information tech');
      final isBusi = rawProg.toLowerCase().contains('business') || rawProg.toLowerCase().contains('admin') || rawProg.toLowerCase().contains('management');
      final isSc = rawProg.toLowerCase().contains('science') || rawProg.toLowerCase().contains('nursing');
      final isArts = rawProg.toLowerCase().contains('arts') || rawProg.toLowerCase().contains('social');

      final progName = isEdu
          ? (rawProg.contains('EdD') ? 'Doctor of Education (EdD)' : 'Doctor of Philosophy (Education)')
          : isIt
              ? 'Doctor of Philosophy (Information Technology)'
              : isBusi
                  ? (rawProg.contains('DBA') || rawProg.contains('Admin') ? 'Doctor of Business Administration (DBA)' : 'Doctor of Philosophy (Business Administration)')
                  : isSc
                      ? 'Doctor of Philosophy (Science)'
                      : isArts
                          ? 'Doctor of Philosophy (Arts)'
                          : rawProg;

      final progShort = isEdu
          ? (rawProg.contains('EdD') ? 'EDD' : 'PHD (EDU)')
          : isIt
              ? 'PHD (IT)'
              : isBusi
                  ? 'DBA'
                  : isSc
                      ? 'PHD (SC)'
                      : isArts
                          ? 'PHD (ARTS)'
                          : 'PHD';

      final facultyName = isEdu
          ? 'Faculty of Education (FoE)'
          : isIt
              ? 'Faculty of Computing & Analytics (FCA)'
              : isBusi
                  ? 'Faculty of Business and Management (FBM)'
                  : isSc
                      ? 'Faculty of Technology & Applied Sciences (FTAS)'
                      : 'Faculty of Social Sciences and Humanities (FSSH)';

      final appType = isViva
          ? 'PGR12-2 Viva Voce Examination'
          : 'PGR12-1 Proposal Defence Application';

      final pTitle = isViva
          ? 'Kertas Cadangan Pelantikan Panel Pemeriksa Viva Voce'
          : 'Kertas Cadangan Pelantikan Panel Penilai Proposal Defence';

      // Specific authentic research titles per canonical candidate
      final lowerName = cName.toLowerCase();
      final researchTitle = lowerName.contains('edwin')
          ? 'A Framework for Enhancing Digital Competency among TVET Educators in Malaysia'
          : lowerName.contains('priya')
              ? 'Adaptive Privacy-Preserving Machine Learning for Distributed Cloud-Edge Healthcare Systems'
              : lowerName.contains('chan kong loong')
                  ? 'Dynamic Capabilities and Business Model Innovation in Malaysian SMEs'
                  : lowerName.contains('ramesh')
                      ? 'Strategic Agility, Digital Transformation and Performance in Malaysian Logistics Firms'
                      : lowerName.contains('siti hajar')
                          ? 'Blended Learning Readiness and Self-Regulated Learning Strategies in Higher Education'
                          : lowerName.contains('lim chee seng')
                              ? 'Supply Chain Resilience and Circular Economy Adoption among Malaysian Manufacturers'
                              : lowerName.contains('kavitha')
                                  ? 'Strategic Resilience and Agile Supply Chain Transformations in Malaysian Manufacturing Sectors'
                                  : lowerName.contains('tan siew ling')
                                      ? 'Explainable Artificial Intelligence for Clinical Decision Support in Telemedicine'
                                      : lowerName.contains('harun bin mat')
                                          ? 'Zero-Trust Cybersecurity Architecture for Critical Cloud Infrastructure'
                                          : 'Investigating Critical Determinants and Applied Governance Frameworks in Malaysian Context';

      // Canonical supervisory committees aligned with SupervisionResolver
      final List<AcademicSupervisor> supervisors;
      if (lowerName.contains('chan kong loong') || lowerName.contains('ramesh') || lowerName.contains('lim chee seng')) {
        supervisors = [
          const AcademicSupervisor(
            name: 'Dr. Abdul Mutalib bin Mohamed Azim',
            role: 'PENYELIA UTAMA',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            expertise: 'Strategic Management & Business Innovation',
          ),
          const AcademicSupervisor(
            name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
            role: 'PENYELIA BERSAMA',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            expertise: 'Organizational Behavior & Human Capital',
          ),
        ];
      } else if (lowerName.contains('kavitha')) {
        supervisors = [
          const AcademicSupervisor(
            name: 'Prof. Dr. Ahmad Zaidi',
            role: 'PENYELIA UTAMA',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            expertise: 'Strategic Management & Supply Chain',
          ),
          const AcademicSupervisor(
            name: 'Dr. Abdul Mutalib bin Mohamed Azim',
            role: 'PENYELIA BERSAMA',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            expertise: 'Corporate Governance & Operations',
          ),
        ];
      } else if (lowerName.contains('tan siew ling') || lowerName.contains('harun bin mat')) {
        supervisors = [
          const AcademicSupervisor(
            name: 'Prof. Dr. David Wong',
            role: 'PENYELIA UTAMA',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            expertise: 'Cloud Computing & Artificial Intelligence',
          ),
          AcademicSupervisor(
            name: lowerName.contains('tan siew ling') ? 'Dr. Salimah binti Omar' : 'Assoc. Prof. Dr. Harun bin Ahmad',
            role: 'PENYELIA BERSAMA',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            expertise: 'Cybersecurity & Data Analytics',
          ),
        ];
      } else if (lowerName.contains('tan wei ming')) {
        supervisors = [
          const AcademicSupervisor(
            name: 'Assoc. Prof. Dr. Mahani binti Abdul Malik',
            role: 'PENYELIA UTAMA',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            expertise: 'Educational Assessment & Curriculum',
          ),
          const AcademicSupervisor(
            name: 'Assoc. Prof. Dr. Noraini Ahmad',
            role: 'PENYELIA BERSAMA',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            expertise: 'Instructional Design & Pedagogy',
          ),
        ];
      } else {
        supervisors = [
          const AcademicSupervisor(
            name: 'Prof. Dr. Hamzah Ibrahim',
            role: 'PENYELIA UTAMA',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            expertise: 'Educational Technology & Leadership',
          ),
          const AcademicSupervisor(
            name: 'Assoc. Prof. Dr. Noraini Ahmad',
            role: 'PENYELIA BERSAMA',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            expertise: 'Distance Learning Systems',
          ),
        ];
      }

      // Specific authentic examiners / assessors
      final chairName = session?.chairperson ?? 'Assoc. Prof. Dr. Mahani binti Abdul Malik';
      final List<ExaminerNominee> examinerNominees = [
        ExaminerNominee(
          name: chairName,
          role: 'Chairperson',
          institution: 'Open University Malaysia',
          isExternal: false,
          nominationStatus: 'DIPERAKUKAN PGC',
        ),
        const ExaminerNominee(
          name: 'Prof. Dr. Wan Azlan bin Wan Ismail',
          role: 'External Assessor',
          institution: 'Universiti Malaya',
          isExternal: true,
          nominationStatus: 'DIPERAKUKAN PGC',
        ),
        const ExaminerNominee(
          name: 'Dr. Wendy Lim',
          role: 'External Assessor',
          institution: 'Universiti Sains Malaysia',
          isExternal: true,
          nominationStatus: 'DIPERAKUKAN PGC',
        ),
        const ExaminerNominee(
          name: 'Dr. Salimah binti Omar',
          role: 'Internal Assessor',
          institution: 'Open University Malaysia',
          isExternal: false,
          nominationStatus: 'DIPERAKUKAN PGC',
        ),
      ];

      c = fallbackCase.copyWith(
        id: session != null ? 'GOV-PD-${session.id.toUpperCase()}' : 'GOV-PD-SYNTH-001',
        candidateId: cId,
        candidateName: cName,
        programme: progName,
        programmeShortForm: progShort,
        faculty: facultyName,
        applicationType: appType,
        orbitCaseRef: 'ORB-2026-${progShort.replaceAll(RegExp(r'[^A-Z]'), '')}-${cId.replaceAll(RegExp(r'[^0-9]'), '')}',
        submissionDate: session?.date ?? '15 Sep 2026',
        stage: GovernanceStage.mjpauApprovedAwaitingExecution,
        verificationStatus: 'MJPAU Approved in Cycle 08/2026',
        currentOwner: session?.primaryOwner ?? 'Muhammad Azrul Bin Mosri',
        operationalHandoff: fallbackCase.operationalHandoff?.copyWith(
          id: 'HANDOFF-${session?.id ?? cId}',
          caseId: session != null ? 'GOV-PD-${session.id.toUpperCase()}' : 'GOV-PD-SYNTH-001',
          candidateName: cName,
          candidateId: cId,
          applicationType: appType,
        ),
        sessionScheduling: fallbackCase.sessionScheduling?.copyWith(
          id: 'SCHED-${session?.id ?? cId}',
          caseId: session != null ? 'GOV-PD-${session.id.toUpperCase()}' : 'GOV-PD-SYNTH-001',
          candidateName: cName,
          candidateId: cId,
          applicationType: appType,
        ),
        paper: fallbackCase.paper.copyWith(
          caseId: session != null ? 'GOV-PD-${session.id.toUpperCase()}' : 'GOV-PD-SYNTH-001',
          candidateName: cName,
          candidateId: cId,
          programme: progName,
          faculty: facultyName,
          applicationType: appType,
          paperTitle: pTitle,
          approvedResearchTitle: researchTitle,
          supervisors: supervisors,
          examinerNominees: examinerNominees,
        ),
      );
    } else {
      return;
    }

    _govViewModel.upsertCase(c);

    Pgr12OperationalWorkspaceModal.show(
      context,
      governanceCase: c,
      viewModel: _govViewModel,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OrbitColors.background,
      body: Column(
        children: [
          // Header Bar with TabBar
          _buildHeader(context),
          const Divider(height: 1, color: OrbitColors.border),

          // Tab Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildCalendarTab(context),
                _buildUpcomingTab(context),
                _buildDueSoonTab(context),
                _buildOverdueTab(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // SCREEN HEADER
  // ===========================================================================

  Widget _buildHeader(BuildContext context) {
    return Container(
      color: OrbitColors.surface,
      padding: const EdgeInsets.fromLTRB(
        OrbitSpacing.xl,
        OrbitSpacing.lg,
        OrbitSpacing.xl,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Breadcrumb
          Row(
            children: [
              if (widget.onNavigateBack != null) ...[
                InkWell(
                  onTap: widget.onNavigateBack,
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  child: Row(
                    children: const [
                      Icon(
                        Icons.arrow_back_rounded,
                        size: 16,
                        color: OrbitColors.blueHorizon,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Command Centre',
                        style: TextStyle(
                          color: OrbitColors.blueHorizon,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: OrbitSpacing.xs),
                const Text(' / ', style: TextStyle(color: OrbitColors.textMuted)),
                const SizedBox(width: OrbitSpacing.xs),
              ],
              const Text(
                'MY WORK',
                style: TextStyle(
                  color: OrbitColors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.xs),

          // Title & Description
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Schedule & Deadlines',
                      style: OrbitTypography.pageTitle(),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Chronological operational schedule, upcoming examination sessions, reading periods, and overdue SLA exceptions.',
                      style: OrbitTypography.body(color: OrbitColors.textMuted),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton.icon(
                    onPressed: _toggleGoogleCalendarSync,
                    icon: Icon(
                      Icons.sync_rounded,
                      size: 15,
                      color: _isGoogleCalendarSynced ? const Color(0xFF16A34A) : OrbitColors.textSecondary,
                    ),
                    label: Text(
                      _isGoogleCalendarSynced ? 'Google Calendar: Synced' : 'Sync Google Calendar',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _isGoogleCalendarSynced ? const Color(0xFF16A34A) : OrbitColors.textPrimary,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      side: BorderSide(
                        color: _isGoogleCalendarSynced ? const Color(0xFF86EFAC) : OrbitColors.border,
                      ),
                      backgroundColor: _isGoogleCalendarSynced ? const Color(0xFFF0FDF4) : Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () => _showAddEventModal(
                      context,
                      initialDay: _selectedCalendarDay,
                      initialMonthIndex: _currentMonthIndex,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text('Add Event', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.blueHorizon,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.md),

          // TabBar
          TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: OrbitColors.blueHorizon,
            unselectedLabelColor: OrbitColors.textSecondary,
            indicatorColor: OrbitColors.blueHorizon,
            indicatorWeight: 3,
            labelStyle: OrbitTypography.body(fontWeight: FontWeight.w600),
            unselectedLabelStyle: OrbitTypography.body(),
            tabs: tabs,
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // TAB 1: CALENDAR VIEW
  // ===========================================================================

  Widget _buildCalendarTab(BuildContext context) {
    final upcomingSessions = _sessions;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter Chips Row
          Row(
            children: [
              _buildFilterChip('All'),
              const SizedBox(width: 6),
              _buildFilterChip('Proposal Defence'),
              const SizedBox(width: 6),
              _buildFilterChip('Viva Voce'),
              const SizedBox(width: 6),
              _buildFilterChip('PGC / MJPAU Meetings'),
            ],
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // Side-by-side: Visual Calendar Grid + Selected Day Schedule
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 960;

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left Column: Calendar Grid (Flex 60)
                    Expanded(
                      flex: 60,
                      child: _buildInteractiveCalendarGrid(upcomingSessions),
                    ),
                    const SizedBox(width: OrbitSpacing.xl),
                    // Right Column: Day Schedule Detail (Flex 40)
                    Expanded(
                      flex: 40,
                      child: _buildDayAgendaPanel(upcomingSessions),
                    ),
                  ],
                );
              }

              return Column(
                children: [
                  _buildInteractiveCalendarGrid(upcomingSessions),
                  const SizedBox(height: OrbitSpacing.xl),
                  _buildDayAgendaPanel(upcomingSessions),
                ],
              );
            },
          ),

          const SizedBox(height: OrbitSpacing.xl),

          // Operational ROI & Efficiency Metrics derived from Team Workload Module
          _buildDerivedRoiMetricsPanel(),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _calendarFilter == label;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 11.5, fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500)),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) setState(() => _calendarFilter = label);
      },
      selectedColor: OrbitColors.blueHorizon.withValues(alpha: 0.15),
      labelStyle: TextStyle(color: isSelected ? OrbitColors.blueHorizon : OrbitColors.textPrimary),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildInteractiveCalendarGrid(List<UpcomingSession> allSessions) {
    final month = _months[_currentMonthIndex];
    final weeks = _generateMonthWeeks(_currentMonthIndex);

    // Apply active filter
    final filteredSessions = allSessions.where((s) {
      if (_calendarFilter == 'All') return true;
      if (_calendarFilter == 'Proposal Defence') return s.sessionType.toLowerCase().contains('proposal');
      if (_calendarFilter == 'Viva Voce') return s.sessionType.toLowerCase().contains('viva');
      if (_calendarFilter == 'PGC / MJPAU Meetings') return s.sessionType.toLowerCase().contains('pgc') || s.sessionType.toLowerCase().contains('mjpau') || s.sessionType.toLowerCase().contains('meeting');
      return true;
    }).toList();

    return OrbitCard(
      title: '${month['name']} — Operational Calendar',
      subtitle: 'Click any date to inspect scheduled sessions, examiner appointments, and Google Meet links',
      titleIcon: Icons.calendar_today_rounded,
      headerAction: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Google Calendar View Mode (Today, Weekly, Monthly)
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: ['Today', 'Weekly', 'Monthly'].map((mode) {
                final isSelected = _calendarViewMode == mode;
                return InkWell(
                  onTap: () {
                    setState(() {
                      _calendarViewMode = mode;
                      if (mode == 'Today') {
                        final now = DateTime.now();
                        if (now.month == 11 && now.year == 2026) {
                          _currentMonthIndex = 3; // November 2026
                          _selectedCalendarDay = now.day;
                          _selectedSessionId = 'sess-nov-10-sazrin';
                        } else {
                          _currentMonthIndex = 1;
                          _selectedCalendarDay = 15;
                          _selectedSessionId = 'sess-06';
                        }
                        _showDetailedEventCard = true;
                      } else if (mode == 'Weekly') {
                        final now = DateTime.now();
                        if (now.month == 11 && now.year == 2026) {
                          _currentMonthIndex = 3;
                          _selectedCalendarDay = now.day;
                        } else {
                          _currentMonthIndex = 1;
                          _selectedCalendarDay = 15;
                        }
                        _selectedSessionId = 'sess-06';
                        _showDetailedEventCard = true;
                      }
                    });
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              )
                            ]
                          : null,
                    ),
                    child: Text(
                      mode,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                        color: isSelected ? OrbitColors.blueHorizon : Colors.grey.shade700,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Previous Month',
            icon: const Icon(Icons.chevron_left_rounded, size: 22, color: OrbitColors.blueHorizon),
            onPressed: _currentMonthIndex > 0
                ? () => setState(() {
                      _currentMonthIndex--;
                      _selectedCalendarDay = 15;
                    })
                : null,
          ),
          Text(
            month['name'] as String,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: OrbitColors.textPrimary),
          ),
          IconButton(
            tooltip: 'Next Month',
            icon: const Icon(Icons.chevron_right_rounded, size: 22, color: OrbitColors.blueHorizon),
            onPressed: _currentMonthIndex < _months.length - 1
                ? () => setState(() {
                      _currentMonthIndex++;
                      _selectedCalendarDay = 15;
                    })
                : null,
          ),
          const SizedBox(width: 4),
          OutlinedButton(
            onPressed: () => setState(() {
              final now = DateTime.now();
              if (now.month == 11 && now.year == 2026) {
                _currentMonthIndex = 3; // November 2026
                _selectedCalendarDay = now.day;
                _selectedSessionId = 'sess-nov-10-sazrin';
              } else {
                _currentMonthIndex = 1;
                _selectedCalendarDay = 15;
                _selectedSessionId = 'sess-06';
              }
              _showDetailedEventCard = true;
            }),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              visualDensity: VisualDensity.compact,
            ),
            child: const Text('Today', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
      child: _calendarViewMode == 'Weekly'
          ? _buildWeekView(filteredSessions)
          : _calendarViewMode == 'Today'
              ? _buildTodayView(filteredSessions)
              : Column(
                  children: [
                    // Day-of-week headers
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: OrbitColors.surfaceSubdued,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        children: const [
                          Expanded(child: Center(child: Text('MON', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textMuted)))),
                          Expanded(child: Center(child: Text('TUE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textMuted)))),
                          Expanded(child: Center(child: Text('WED', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textMuted)))),
                          Expanded(child: Center(child: Text('THU', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textMuted)))),
                          Expanded(child: Center(child: Text('FRI', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textMuted)))),
                          Expanded(child: Center(child: Text('SAT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textMuted)))),
                          Expanded(child: Center(child: Text('SUN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textMuted)))),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Dynamic weeks with height for stretch
                    ...weeks.map((week) => _buildCalendarWeek(week, filteredSessions)),
                  ],
                ),
    );
  }

  Widget _buildWeekView(List<UpcomingSession> sessions) {
    // Week 3 of September 2026: Mon 14 Sep to Sun 20 Sep
    final isNov = _currentMonthIndex == 3;
    final weekDays = isNov
        ? [
            {'name': 'MON', 'day': 9},
            {'name': 'TUE', 'day': 10},
            {'name': 'WED', 'day': 11},
            {'name': 'THU', 'day': 12},
            {'name': 'FRI', 'day': 13},
            {'name': 'SAT', 'day': 14},
            {'name': 'SUN', 'day': 15},
          ]
        : [
            {'name': 'MON', 'day': 14},
            {'name': 'TUE', 'day': 15},
            {'name': 'WED', 'day': 16},
            {'name': 'THU', 'day': 17},
            {'name': 'FRI', 'day': 18},
            {'name': 'SAT', 'day': 19},
            {'name': 'SUN', 'day': 20},
          ];

    return Container(
      constraints: const BoxConstraints(minHeight: 520),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: weekDays.map((wd) {
                final day = wd['day'] as int;
                final isSelected = _selectedCalendarDay == day;
                return Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _selectedCalendarDay = day),
                    child: Center(
                      child: Column(
                        children: [
                          Text('${wd['name']}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textMuted)),
                          const SizedBox(height: 2),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isSelected ? OrbitColors.blueHorizon : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text('$day', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: isSelected ? Colors.white : OrbitColors.textPrimary)),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: weekDays.map((wd) {
              final day = wd['day'] as int;
              final isSelected = _selectedCalendarDay == day;
              final monthShort = _months[_currentMonthIndex]['shortName'].toString().split(' ').first;
              final daySessions = sessions.where((s) {
                return _matchesSessionDate(s, day, monthShort);
              }).toList();

              return Expanded(
                child: Container(
                  constraints: const BoxConstraints(minHeight: 460),
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: isSelected ? OrbitColors.blueHorizon.withValues(alpha: 0.05) : Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: isSelected ? OrbitColors.blueHorizon : OrbitColors.border.withValues(alpha: 0.6)),
                  ),
                  child: daySessions.isEmpty
                      ? const Center(child: Text('—', style: TextStyle(color: OrbitColors.textMuted)))
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: daySessions.map((s) {
                            final isViva = s.sessionType.toLowerCase().contains('viva');
                            final isSelectedSession = s.id == _selectedSessionId;
                            return InkWell(
                              onTap: () => setState(() {
                                _selectedCalendarDay = day;
                                _selectedSessionId = s.id;
                                _showDetailedEventCard = true;
                              }),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: isSelectedSession
                                      ? OrbitColors.blueHorizon
                                      : (isViva ? const Color(0xFFF5F3FF) : const Color(0xFFEFF6FF)),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: isSelectedSession ? OrbitColors.blueHorizon : (isViva ? const Color(0xFFDDD6FE) : const Color(0xFFBFDBFE)),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.time,
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                        color: isSelectedSession ? Colors.white : OrbitColors.blueHorizon,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      s.candidateName,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: isSelectedSession ? Colors.white : OrbitColors.textPrimary,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      s.sessionType,
                                      style: TextStyle(
                                        fontSize: 8.5,
                                        color: isSelectedSession ? Colors.white70 : OrbitColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayView(List<UpcomingSession> sessions) {
    final day = _selectedCalendarDay ?? 15;
    final monthShort = _months[_currentMonthIndex]['shortName'].toString().split(' ').first;
    final daySessions = sessions.where((s) {
      return _matchesSessionDate(s, day, monthShort);
    }).toList();

    return Container(
      constraints: const BoxConstraints(minHeight: 520),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Schedule for $day September 2026', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: OrbitColors.textPrimary)),
              const Spacer(),
              OrbitBadge(label: '${daySessions.length} Sessions', variant: OrbitBadgeVariant.primary),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: OrbitColors.border),
          const SizedBox(height: 12),
          if (daySessions.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              alignment: Alignment.center,
              child: const Text('No operational sessions scheduled for this day.', style: TextStyle(color: OrbitColors.textSecondary)),
            )
          else
            ...daySessions.map((s) {
              final isViva = s.sessionType.toLowerCase().contains('viva');
              final isSelected = s.id == _selectedSessionId;
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isSelected ? OrbitColors.blueHorizon.withValues(alpha: 0.06) : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: isSelected ? OrbitColors.blueHorizon : OrbitColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 80,
                      child: Text(s.time, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: OrbitColors.blueHorizon)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              OrbitBadge(label: s.sessionType, variant: isViva ? OrbitBadgeVariant.violet : OrbitBadgeVariant.primary),
                              const SizedBox(width: 8),
                              Text(s.candidateName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: OrbitColors.textPrimary)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text('${s.programme} • Chair: ${s.chairperson}', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => setState(() {
                        _selectedSessionId = s.id;
                        _showDetailedEventCard = true;
                      }),
                      icon: const Icon(Icons.visibility_rounded, size: 14),
                      label: const Text('View Event', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OrbitColors.blueHorizon,
                        foregroundColor: Colors.white,
                        visualDensity: VisualDensity.compact,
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

  Widget _buildCalendarWeek(List<int?> days, List<UpcomingSession> sessions) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: days.map((day) {
          if (day == null) {
            return const Expanded(child: SizedBox(height: 148));
          }

          final isSelected = _selectedCalendarDay == day;
          final monthShort = _months[_currentMonthIndex]['shortName'].toString().split(' ').first;
          final matchingDaySessions = sessions.where((s) {
            return _matchesSessionDate(s, day, monthShort);
          }).toList();
          final dayCustomEvents = _customEvents.where((e) {
            return e['day'] == day && (e['monthIndex'] == null || e['monthIndex'] == _currentMonthIndex);
          }).toList();

          return Expanded(
            child: InkWell(
              onTap: () {
                setState(() {
                  _selectedCalendarDay = day;
                  if (matchingDaySessions.isNotEmpty) {
                    _selectedSessionId = matchingDaySessions.first.id;
                    _showDetailedEventCard = true;
                  } else if (dayCustomEvents.isNotEmpty) {
                    _showDetailedEventCard = true;
                  } else {
                    _showDetailedEventCard = false;
                  }
                });
              },
              onDoubleTap: () {
                setState(() {
                  _selectedCalendarDay = day;
                });
                _showAddEventModal(
                  context,
                  initialDay: day,
                  initialMonthIndex: _currentMonthIndex,
                );
              },
              borderRadius: BorderRadius.circular(6),
              child: Container(
                height: 148,
                margin: const EdgeInsets.all(2),
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: isSelected ? OrbitColors.blueHorizon.withValues(alpha: 0.10) : Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isSelected ? OrbitColors.blueHorizon : OrbitColors.border.withValues(alpha: 0.7),
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$day',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                            color: isSelected ? OrbitColors.blueHorizon : OrbitColors.textPrimary,
                          ),
                        ),
                        if (isSelected)
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: OrbitColors.blueHorizon,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    ...matchingDaySessions.take(3).map((s) {
                      final isViva = s.sessionType.toLowerCase().contains('viva');
                      final isMeeting = s.sessionType.toLowerCase().contains('meeting') ||
                          s.sessionType.toLowerCase().contains('pgc') ||
                          s.sessionType.toLowerCase().contains('mjpau');
                      final isEdwin = s.id == 'sess-06';

                      final color = isMeeting
                          ? const Color(0xFF0F766E)
                          : isViva
                              ? OrbitColors.muniraViolet
                              : isEdwin
                                  ? const Color(0xFFB91C1C)
                                  : OrbitColors.blueHorizon;
                      final bgColor = isMeeting
                          ? OrbitColors.tealIlluminate.withValues(alpha: 0.15)
                          : isViva
                              ? OrbitColors.muniraViolet.withValues(alpha: 0.15)
                              : isEdwin
                                  ? const Color(0xFFFEF2F2)
                                  : OrbitColors.blueHorizon.withValues(alpha: 0.15);
                      final timeShort = s.time.replaceAll(':00 ', ' ').replaceAll(' ', '');
                      final typeShort = isMeeting ? 'Mtg' : (isViva ? 'Viva' : 'PD');

                      return InkWell(
                        onTap: () => setState(() {
                          _selectedCalendarDay = day;
                          _selectedSessionId = s.id;
                          _showDetailedEventCard = true;
                        }),
                        child: Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 2),
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          decoration: BoxDecoration(
                            color: bgColor,
                            borderRadius: BorderRadius.circular(3),
                            border: isEdwin ? Border.all(color: const Color(0xFFFECACA), width: 0.7) : null,
                          ),
                          child: Text(
                            '$timeShort $typeShort: ${s.candidateName}',
                            style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: color),
                            softWrap: true,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      );
                    }),
                    if (matchingDaySessions.length > 3)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Text(
                          '+${matchingDaySessions.length - 3} more...',
                          style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                        ),
                      ),
                    ...dayCustomEvents.map((ev) => Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 2),
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(3),
                            border: Border.all(color: const Color(0xFF86EFAC)),
                          ),
                          child: Text(
                            ev['title'] ?? 'Event',
                            style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: Color(0xFF166534)),
                            softWrap: true,
                          ),
                        )),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDayAgendaPanel(List<UpcomingSession> allSessions) {
    final day = _selectedCalendarDay ?? 15;
    final monthName = _months[_currentMonthIndex]['name'] as String;
    final monthShort = _months[_currentMonthIndex]['shortName'].toString().split(' ').first;

    final sessionsOnDay = allSessions.where((s) {
      if (!_matchesSessionDate(s, day, monthShort)) {
        return false;
      }
      if (_calendarFilter == 'All') return true;
      if (_calendarFilter == 'Proposal Defence') return s.sessionType.toLowerCase().contains('proposal');
      if (_calendarFilter == 'Viva Voce') return s.sessionType.toLowerCase().contains('viva');
      if (_calendarFilter == 'PGC / MJPAU Meetings') return s.sessionType.toLowerCase().contains('pgc') || s.sessionType.toLowerCase().contains('mjpau') || s.sessionType.toLowerCase().contains('meeting');
      return true;
    }).toList();

    final activeSession = sessionsOnDay.firstWhere(
      (s) => s.id == _selectedSessionId,
      orElse: () => sessionsOnDay.isNotEmpty
          ? sessionsOnDay.first
          : allSessions.firstWhere(
              (s) => s.id == _selectedSessionId,
              orElse: () => allSessions.first,
            ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Mode Switch Tabs (Google Calendar View vs All Day Sessions)
        Container(
          margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: OrbitColors.surfaceSubdued,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: OrbitColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _showDetailedEventCard = true),
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: _showDetailedEventCard ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: _showDetailedEventCard
                          ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4)]
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.event_available_rounded, size: 15, color: _showDetailedEventCard ? OrbitColors.blueHorizon : OrbitColors.textSecondary),
                        const SizedBox(width: 6),
                        Text(
                          'Google Calendar Event',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: _showDetailedEventCard ? FontWeight.w700 : FontWeight.w500,
                            color: _showDetailedEventCard ? OrbitColors.blueHorizon : OrbitColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _showDetailedEventCard = false),
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: !_showDetailedEventCard ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: !_showDetailedEventCard
                          ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4)]
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.list_alt_rounded, size: 15, color: !_showDetailedEventCard ? OrbitColors.blueHorizon : OrbitColors.textSecondary),
                        const SizedBox(width: 6),
                        Text(
                          'All Sessions (${sessionsOnDay.length})',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: !_showDetailedEventCard ? FontWeight.w700 : FontWeight.w500,
                            color: !_showDetailedEventCard ? OrbitColors.blueHorizon : OrbitColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Body Content
        if (_showDetailedEventCard)
          _buildGoogleCalendarEventCard(activeSession, sessionsOnDay)
        else
          OrbitCard(
            title: 'Schedule for $day $monthName',
            subtitle: '${sessionsOnDay.length} operational session(s) scheduled',
            titleIcon: Icons.event_note_rounded,
            child: sessionsOnDay.isEmpty
                ? Container(
                    padding: const EdgeInsets.all(OrbitSpacing.xl),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('No operational sessions scheduled on $day $monthName.', style: const TextStyle(color: OrbitColors.textSecondary)),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: () => _showAddEventModal(
                            context,
                            initialDay: day,
                            initialMonthIndex: _currentMonthIndex,
                          ),
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: Text('Schedule Event for $day $monthShort', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: OrbitColors.blueHorizon,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: sessionsOnDay.map((session) {
                      final isSelected = session.id == _selectedSessionId;
                      final isViva = session.sessionType.toLowerCase().contains('viva');
                      return InkWell(
                        onTap: () => setState(() {
                          _selectedSessionId = session.id;
                          _showDetailedEventCard = true;
                        }),
                        borderRadius: OrbitSpacing.borderRadiusMd,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
                          padding: const EdgeInsets.all(OrbitSpacing.md),
                          decoration: BoxDecoration(
                            color: isSelected ? OrbitColors.blueHorizon.withValues(alpha: 0.06) : OrbitColors.surfaceSubdued,
                            borderRadius: OrbitSpacing.borderRadiusMd,
                            border: Border.all(color: isSelected ? OrbitColors.blueHorizon : OrbitColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  OrbitBadge(
                                    label: session.sessionType,
                                    variant: isViva ? OrbitBadgeVariant.violet : OrbitBadgeVariant.primary,
                                  ),
                                  const Spacer(),
                                  Text(session.time, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              SelectableText(
                                session.candidateName,
                                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: OrbitColors.textPrimary),
                              ),
                              SelectableText(
                                '${session.candidateId} • ${session.programme}',
                                style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  const Icon(Icons.person_outline, size: 14, color: OrbitColors.textSecondary),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      'Chair: ${session.chairperson}',
                                      style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  TextButton.icon(
                                    onPressed: () => setState(() {
                                      _selectedSessionId = session.id;
                                      _showDetailedEventCard = true;
                                    }),
                                    icon: const Icon(Icons.info_outline_rounded, size: 15, color: OrbitColors.blueHorizon),
                                    label: const Text('Inspect Google Event', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                                  ),
                                  ElevatedButton.icon(
                                    onPressed: () => _openCaseWorkspace(
                                      context,
                                      caseId: session.id,
                                      candidateName: session.candidateName,
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: OrbitColors.blueHorizon,
                                      foregroundColor: Colors.white,
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    icon: const Icon(Icons.open_in_new_rounded, size: 13),
                                    label: const Text('Open Case', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
          ),
      ],
    );
  }

  Widget _buildGoogleCalendarEventCard(UpcomingSession session, List<UpcomingSession> daySessions) {
    final candidateName = session.candidateName;
    final candidateId = session.candidateId;
    final isViva = session.sessionType.toLowerCase().contains('viva');
    final isMeeting = session.sessionType.toLowerCase().contains('meeting') ||
        session.sessionType.toLowerCase().contains('pgc') ||
        session.sessionType.toLowerCase().contains('mjpau');

    final String eventTitle;
    if (isMeeting) {
      eventTitle = '${session.candidateName.toUpperCase()} (${session.candidateId})';
    } else {
      final progCode = session.programme.toUpperCase().contains('EDD')
          ? 'EDD'
          : session.programme.toUpperCase().contains('EDUCATION') || session.programme.contains('Edu')
              ? 'PHD (EDU)'
              : session.programme.toUpperCase().contains('IT') || session.programme.contains('Information')
                  ? 'PHD (IT)'
                  : session.programme.toUpperCase().contains('DBA') || session.programme.contains('Business')
                      ? 'DBA'
                      : 'PHD';
      final prefix = isViva ? 'VIVA' : 'PD';
      eventTitle = '$prefix-$progCode: ${candidateName.toUpperCase()} ($candidateId)';
    }

    String dayOfWeek = 'Tuesday';
    if (session.date.contains('10')) dayOfWeek = 'Thursday';
    if (session.date.contains('15')) dayOfWeek = 'Tuesday';
    if (session.date.contains('18')) dayOfWeek = 'Friday';
    if (session.date.contains('22')) dayOfWeek = 'Tuesday';
    if (session.date.contains('24')) dayOfWeek = 'Thursday';
    if (session.date.contains('25')) dayOfWeek = 'Friday';

    final String endTime = session.time.contains('09:30')
        ? '11:30 AM'
        : session.time.contains('10:00')
            ? '12:00 PM'
            : session.time.contains('02:00')
                ? '04:30 PM'
                : session.time.contains('02:30')
                    ? '04:30 PM'
                    : session.time.contains('09:00')
                        ? '01:00 PM'
                        : '01:00 PM';

    final String topicLabel = isMeeting ? 'Agenda / Purpose' : isViva ? 'Dissertation / Thesis Topic' : 'Proposal Topic';
    final String topicText;
    final lowerCandidate = candidateName.toLowerCase();
    if (lowerCandidate.contains('edwin')) {
      topicText = 'A Framework for Enhancing Digital Competency among TVET Educators in Malaysia';
    } else if (lowerCandidate.contains('ahmad razak')) {
      topicText = 'Predictive Analytics for Student Retention and Learning Progression in Open Distance Education';
    } else if (lowerCandidate.contains('priya')) {
      topicText = 'Adaptive Privacy-Preserving Machine Learning for Distributed Cloud-Edge Healthcare Systems';
    } else if (lowerCandidate.contains('chan kong loong')) {
      topicText = 'Dynamic Capabilities and Business Model Innovation in Malaysian SMEs';
    } else if (lowerCandidate.contains('ramesh')) {
      topicText = 'Strategic Agility, Digital Transformation and Performance in Malaysian Logistics Firms';
    } else if (lowerCandidate.contains('siti hajar')) {
      topicText = 'Blended Learning Readiness and Self-Regulated Learning Strategies in Higher Education';
    } else if (lowerCandidate.contains('tan wei ming')) {
      topicText = 'Dynamic Models for Competency-Based Assessment in Malaysian Higher Technical Institutions';
    } else if (lowerCandidate.contains('kavitha')) {
      topicText = 'Strategic Resilience and Agile Supply Chain Transformations in Malaysian Manufacturing Sectors';
    } else if (lowerCandidate.contains('lim chee seng')) {
      topicText = 'Supply Chain Resilience and Circular Economy Adoption among Malaysian Manufacturers';
    } else if (lowerCandidate.contains('tan siew ling')) {
      topicText = 'Explainable Artificial Intelligence for Clinical Decision Support in Telemedicine';
    } else if (lowerCandidate.contains('harun bin mat')) {
      topicText = 'Zero-Trust Cybersecurity Architecture for Critical Cloud Infrastructure';
    } else if (lowerCandidate.contains('mjpau')) {
      topicText = 'University Academic Management Committee (MJPAU) Deliberation and Formal Endorsement of Postgraduate Examination Outcomes';
    } else if (lowerCandidate.contains('pgc')) {
      topicText = 'Pre-Meeting Verification & Quorum Review for Examination Panels Cycle 09/2026';
    } else {
      topicText = 'Applied Governance Frameworks and Empirical Investigation in Malaysian Higher Education';
    }

    final String pdfName;
    if (isMeeting) {
      pdfName = '${session.candidateId}_DOCKET_SESSION.pdf (4.8 MB)';
    } else {
      pdfName = 'SLIDES_${candidateName.toUpperCase().replaceAll(' ', '_')}_V3.pdf (2.4 MB)';
    }

    final List<Map<String, dynamic>> guests;
    if (isMeeting) {
      guests = [
        {'name': 'Nor Munira Binti Mahmood', 'role': 'Staff / Secretariat', 'accepted': true},
        {'name': session.chairperson, 'role': 'Chairperson / Presiding Officer', 'accepted': true},
        {'name': 'Prof. Dr. Ahmad Zaidi', 'role': 'Dean, OUM Graduate Centre', 'accepted': true},
        {'name': 'Assoc. Prof. Dr. Mahani binti Abdul Malik', 'role': 'Dean, Faculty of Education', 'accepted': true},
        {'name': 'Assoc. Prof. Dr. Harun bin Ahmad', 'role': 'Dean, Faculty of Computing & Analytics', 'accepted': true},
        {'name': 'Prof. Dr. Hamzah Ibrahim', 'role': 'Member, Faculty of Business & Management', 'accepted': true},
        {'name': 'Prof. Dr. David Wong', 'role': 'Member, Faculty of Technology & Applied Sciences', 'accepted': false},
        {'name': 'Muhammad Azrul Bin Mosri', 'role': 'Secretariat Officer', 'accepted': true},
      ];
    } else {
      final isTan = lowerCandidate.contains('tan wei ming');
      final isKavitha = lowerCandidate.contains('kavitha');
      final isMutalibGroup = lowerCandidate.contains('chan kong loong') || lowerCandidate.contains('ramesh') || lowerCandidate.contains('lim chee seng');
      final isDavidWongGroup = lowerCandidate.contains('tan siew ling') || lowerCandidate.contains('harun bin mat');

      final mainSv = isKavitha
          ? 'Prof. Dr. Ahmad Zaidi'
          : isMutalibGroup
              ? 'Dr. Abdul Mutalib bin Mohamed Azim'
              : isTan
                  ? 'Assoc. Prof. Dr. Mahani binti Abdul Malik'
                  : isDavidWongGroup
                      ? 'Prof. Dr. David Wong'
                      : 'Prof. Dr. Hamzah Ibrahim';
      final coSv = isKavitha
          ? 'Dr. Abdul Mutalib bin Mohamed Azim'
          : isMutalibGroup
              ? 'Assoc. Prof. Dr. Zabeda Abdul Hamid'
              : isDavidWongGroup
                  ? (lowerCandidate.contains('tan siew ling') ? 'Dr. Salimah binti Omar' : 'Assoc. Prof. Dr. Harun bin Ahmad')
                  : 'Assoc. Prof. Dr. Noraini Ahmad';

      guests = [
        {'name': 'Nor Munira Binti Mahmood', 'role': 'Staff / Organizer', 'accepted': true},
        {'name': session.chairperson, 'role': 'Chairperson', 'accepted': true},
        {'name': mainSv, 'role': 'Main Supervisor', 'accepted': true},
        if (coSv.isNotEmpty)
          {'name': coSv, 'role': 'Co-Supervisor', 'accepted': true},
        {'name': candidateName, 'role': 'Candidate ($candidateId)', 'accepted': true},
        {'name': 'Prof. Dr. Wan Azlan bin Wan Ismail', 'role': 'External ${isViva ? "Examiner" : "Assessor"} (UM)', 'accepted': false},
        {'name': 'Dr. Wendy Lim', 'role': 'External ${isViva ? "Examiner" : "Assessor"} (USM)', 'accepted': false},
        {'name': 'Dr. Salimah binti Omar', 'role': 'Internal ${isViva ? "Examiner" : "Assessor"} (OUM)', 'accepted': true},
        {'name': 'Muhammad Azrul Bin Mosri', 'role': 'Secretariat', 'accepted': true},
        {'name': 'Dr. Abdul Mutalib bin Mohamed Azim', 'role': 'Program Director', 'accepted': false},
      ];
    }

    final isOverdue = session.panelReportStatus.toLowerCase().contains('overdue');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: OrbitColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Action Icons Bar (Edit, Delete, Email, More, Close)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: OrbitColors.borderSubtle)),
            ),
            child: Row(
              children: [
                const OrbitBadge(
                  label: 'Google Calendar Event',
                  variant: OrbitBadgeVariant.primary,
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Edit Event',
                  icon: const Icon(Icons.edit_outlined, size: 18, color: OrbitColors.textSecondary),
                  onPressed: () => _showEditSessionModal(context, session, eventTitle, guests),
                ),
                IconButton(
                  tooltip: 'Delete Event',
                  icon: const Icon(Icons.delete_outline_rounded, size: 18, color: OrbitColors.textSecondary),
                  onPressed: () => _showDeleteSessionConfirmation(context, session),
                ),
                IconButton(
                  tooltip: 'Email Guests',
                  icon: const Icon(Icons.mail_outline_rounded, size: 18, color: OrbitColors.textSecondary),
                  onPressed: () => _showEmailGuestsModal(context, session, eventTitle, guests),
                ),
                PopupMenuButton<String>(
                  tooltip: 'More Options',
                  icon: const Icon(Icons.more_vert_rounded, size: 18, color: OrbitColors.textSecondary),
                  onSelected: (action) => _handleMoreOptionSelected(context, action, session, eventTitle, guests),
                  itemBuilder: (ctx) => const [
                    PopupMenuItem(
                      value: 'print',
                      child: Row(
                        children: [
                          Icon(Icons.print_outlined, size: 16, color: OrbitColors.textPrimary),
                          SizedBox(width: 8),
                          Text('Print Operational Docket'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'ics',
                      child: Row(
                        children: [
                          Icon(Icons.download_rounded, size: 16, color: OrbitColors.textPrimary),
                          SizedBox(width: 8),
                          Text('Export iCalendar (.ics)'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'copy_meet',
                      child: Row(
                        children: [
                          Icon(Icons.content_copy_rounded, size: 16, color: OrbitColors.textPrimary),
                          SizedBox(width: 8),
                          Text('Copy Google Meet Link'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'duplicate',
                      child: Row(
                        children: [
                          Icon(Icons.copy_all_rounded, size: 16, color: OrbitColors.textPrimary),
                          SizedBox(width: 8),
                          Text('Duplicate Event Slot'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'reminder',
                      child: Row(
                        children: [
                          Icon(Icons.alarm_on_rounded, size: 16, color: OrbitColors.textPrimary),
                          SizedBox(width: 8),
                          Text('Send SLA Escalation Reminder'),
                        ],
                      ),
                    ),
                  ],
                ),
                IconButton(
                  tooltip: 'Close Details (View All Sessions)',
                  icon: const Icon(Icons.close_rounded, size: 18, color: OrbitColors.textSecondary),
                  onPressed: () => setState(() => _showDetailedEventCard = false),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title with Coral Circle
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 4, right: 12),
                      width: 14,
                      height: 14,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE06D53), // Coral circle matching screenshot
                        shape: BoxShape.circle,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SelectableText(
                            eventTitle,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: OrbitColors.textPrimary,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 4),
                          SelectableText(
                            '$dayOfWeek, ${session.date} • ${session.time} – $endTime',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: OrbitColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Time zone: Malaysia Time (GMT+8) • Does not repeat',
                            style: TextStyle(fontSize: 11.5, color: OrbitColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
                const Divider(height: 1, color: OrbitColors.borderSubtle),
                const SizedBox(height: 16),

                // Prominent Google Meet Join Section
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          ElevatedButton.icon(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Launching Google Meet: https://meet.google.com/orb-${session.id.toLowerCase()}')),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1A73E8), // Official Google Blue
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                              elevation: 0,
                            ),
                            icon: const Icon(Icons.video_camera_front_rounded, size: 18),
                            label: const Text('Join with Google Meet', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Row(
                              children: [
                                Expanded(
                                  child: SelectableText(
                                    'meet.google.com/orb-${session.id.toLowerCase()}',
                                    style: const TextStyle(fontSize: 12, color: Color(0xFF1A73E8), fontWeight: FontWeight.w600),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Copy Meet Link',
                                  icon: const Icon(Icons.copy_rounded, size: 16, color: OrbitColors.textSecondary),
                                  onPressed: () {
                                    Clipboard.setData(ClipboardData(text: 'https://meet.google.com/orb-${session.id.toLowerCase()}'));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Google Meet link copied to clipboard!')),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const SelectableText(
                        'Join by phone:\n(US) +1 219-321-0238   PIN: 792 125 965#\nMore phone numbers',
                        style: TextStyle(fontSize: 11.5, color: OrbitColors.textMuted, height: 1.4),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Guests Section
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.people_outline_rounded, size: 18, color: OrbitColors.textSecondary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                '${guests.length} guests',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${guests.where((g) => g['accepted'] == true).length} yes, ${guests.where((g) => g['accepted'] != true).length} awaiting',
                                style: const TextStyle(fontSize: 12, color: OrbitColors.textMuted),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          // List of guests
                          ...guests.map((g) => _buildGuestItem(g['name'] as String, g['role'] as String, g['accepted'] as bool)),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
                const Divider(height: 1, color: OrbitColors.borderSubtle),
                const SizedBox(height: 16),

                // Description & Overdue Notice
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.notes_rounded, size: 18, color: OrbitColors.textSecondary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SelectableText(
                            '$topicLabel: "$topicText"',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary),
                          ),
                          const SizedBox(height: 8),
                          // Status Warning / Ready Banner
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isOverdue ? const Color(0xFFFEF2F2) : const Color(0xFFF0FDF4),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: isOverdue ? const Color(0xFFFECACA) : const Color(0xFFBBF7D0)),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isOverdue ? Icons.warning_amber_rounded : Icons.check_circle_outline_rounded,
                                  size: 16,
                                  color: isOverdue ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    isOverdue
                                        ? 'Notice: ${session.panelReportStatus}. Urgent examiner report submission follow-up required.'
                                        : 'Session Status: ${session.panelReportStatus} • Readiness: ${session.readinessStatus}. All logistical clearance on track.',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: isOverdue ? const Color(0xFFB91C1C) : const Color(0xFF15803D),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Attachment
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Icon(Icons.attach_file_rounded, size: 18, color: OrbitColors.textSecondary),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.picture_as_pdf_rounded, size: 16, color: Color(0xFFDC2626)),
                          const SizedBox(width: 6),
                          Text(
                            pdfName,
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Reminders
                Row(
                  children: const [
                    Icon(Icons.notifications_none_rounded, size: 18, color: OrbitColors.textSecondary),
                    SizedBox(width: 10),
                    Text(
                      '10 minutes before (Pop-up & Email notification)',
                      style: TextStyle(fontSize: 12, color: OrbitColors.textSecondary),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Calendar Name & Personal Sync
                Row(
                  children: const [
                    Icon(Icons.calendar_today_rounded, size: 17, color: OrbitColors.textSecondary),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'NOR MUNIRA BINTI MAHMOOD STAFF • Synced with Personal Google Calendar',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF16A34A)),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),
                const Divider(height: 1, color: OrbitColors.borderSubtle),
                const SizedBox(height: 14),

                // Bottom RSVP Row
                Row(
                  children: [
                    const Text('Going?', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary)),
                    const SizedBox(width: 14),
                    _buildRsvpButton('Yes', isSelected: _selectedRsvp == 'Yes'),
                    const SizedBox(width: 8),
                    _buildRsvpButton('No', isSelected: _selectedRsvp == 'No'),
                    const SizedBox(width: 8),
                    _buildRsvpButton('Maybe', isSelected: _selectedRsvp == 'Maybe'),
                    const Spacer(),
                    ElevatedButton.icon(
                      onPressed: () => _openCaseWorkspace(
                        context,
                        caseId: session.id,
                        candidateName: session.candidateName,
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OrbitColors.blueHorizon,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.open_in_new_rounded, size: 13),
                      label: const Text('Open Case Dossier', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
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

  Widget _buildGuestItem(String name, String role, bool isAccepted) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(
            isAccepted ? Icons.check_circle_rounded : Icons.schedule_rounded,
            size: 15,
            color: isAccepted ? const Color(0xFF16A34A) : OrbitColors.textMuted,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$name ($role)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: isAccepted ? FontWeight.w600 : FontWeight.w400,
                color: isAccepted ? OrbitColors.textPrimary : OrbitColors.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRsvpButton(String label, {required bool isSelected}) {
    return InkWell(
      onTap: () {
        setState(() => _selectedRsvp = label);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('RSVP response: $label. Synced with Google Calendar.'),
            backgroundColor: label == 'Yes' ? OrbitColors.success : (label == 'No' ? OrbitColors.critical : OrbitColors.warning),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEFF6FF) : Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isSelected ? OrbitColors.blueHorizon : OrbitColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? OrbitColors.blueHorizon : OrbitColors.textPrimary,
          ),
        ),
      ),
    );
  }

  void _showEditSessionModal(
    BuildContext context,
    UpcomingSession session,
    String eventTitle,
    List<Map<String, dynamic>> guests,
  ) {
    final titleCtrl = TextEditingController(text: eventTitle);
    String selectedTime = session.time;
    String selectedChair = session.chairperson;
    String selectedType = session.sessionType;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return OrbitWindowModal(
            title: 'Edit Google Calendar Event',
            subtitle: '${session.candidateName} (${session.candidateId}) · Operational Slot Management',
            titleIcon: Icons.edit_calendar_rounded,
            statusBadge: 'Editing Slot',
            statusBadgeVariant: OrbitBadgeVariant.primary,
            versionBadge: 'GOOGLE CALENDAR SYNC',
            normalMaxWidth: 620,
            normalMaxHeight: 680,
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Event Title', style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: titleCtrl,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: OrbitColors.surfaceSubdued,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                  const SizedBox(height: OrbitSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Session Type', style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary)),
                            const SizedBox(height: 4),
                            DropdownButtonFormField<String>(
                              value: selectedType,
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: OrbitColors.surfaceSubdued,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              ),
                              items: const [
                                DropdownMenuItem(value: 'Proposal Defence', child: Text('Proposal Defence (PD)')),
                                DropdownMenuItem(value: 'Viva Voce', child: Text('Viva Voce (Viva)')),
                                DropdownMenuItem(value: 'PGC / MJPAU Meeting', child: Text('PGC / MJPAU Meeting')),
                              ],
                              onChanged: (v) => setModalState(() => selectedType = v!),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: OrbitSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Time Slot', style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary)),
                            const SizedBox(height: 4),
                            DropdownButtonFormField<String>(
                              value: ['09:00 AM', '09:30 AM', '10:00 AM', '11:00 AM', '02:00 PM', '02:30 PM', '03:00 PM'].contains(selectedTime)
                                  ? selectedTime
                                  : '09:30 AM',
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: OrbitColors.surfaceSubdued,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              ),
                              items: const [
                                DropdownMenuItem(value: '09:00 AM', child: Text('09:00 AM – 11:00 AM')),
                                DropdownMenuItem(value: '09:30 AM', child: Text('09:30 AM – 11:30 AM')),
                                DropdownMenuItem(value: '10:00 AM', child: Text('10:00 AM – 12:00 PM')),
                                DropdownMenuItem(value: '11:00 AM', child: Text('11:00 AM – 01:00 PM')),
                                DropdownMenuItem(value: '02:00 PM', child: Text('02:00 PM – 04:00 PM')),
                                DropdownMenuItem(value: '02:30 PM', child: Text('02:30 PM – 04:30 PM')),
                                DropdownMenuItem(value: '03:00 PM', child: Text('03:00 PM – 05:00 PM')),
                              ],
                              onChanged: (v) => setModalState(() => selectedTime = v!),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: OrbitSpacing.md),
                  Text('Presiding Chairperson', style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary)),
                  const SizedBox(height: 4),
                  DropdownButtonFormField<String>(
                    value: selectedChair,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: OrbitColors.surfaceSubdued,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Assoc. Prof. Dr. Mahani binti Abdul Malik', child: Text('Assoc. Prof. Dr. Mahani binti Abdul Malik (FoE)')),
                      DropdownMenuItem(value: 'Prof. Dr. Ahmad Zaidi', child: Text('Prof. Dr. Ahmad Zaidi (Dean, OUMGC)')),
                      DropdownMenuItem(value: 'Prof. Dr. Hamzah Ibrahim', child: Text('Prof. Dr. Hamzah Ibrahim (FBM)')),
                      DropdownMenuItem(value: 'Assoc. Prof. Dr. Harun bin Ahmad', child: Text('Assoc. Prof. Dr. Harun bin Ahmad (FCA)')),
                      DropdownMenuItem(value: 'Prof. Dr. David Wong', child: Text('Prof. Dr. David Wong (FTAS)')),
                      DropdownMenuItem(value: 'Prof. Emeritus Tan Sri Vice Chancellor', child: Text('Prof. Emeritus Tan Sri Vice Chancellor (MJPAU)')),
                    ],
                    onChanged: (v) => setModalState(() => selectedChair = v!),
                  ),
                  const SizedBox(height: OrbitSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF86EFAC)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.videocam_rounded, color: Color(0xFF16A34A)),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Google Meet Video Conference', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF166534))),
                              Text('meet.google.com/yvb-ejuv-gvp · Active Sync', style: TextStyle(fontSize: 11, color: Color(0xFF15803D))),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy_rounded, size: 16, color: Color(0xFF166534)),
                          tooltip: 'Copy Meet Link',
                          onPressed: () {
                            Clipboard.setData(const ClipboardData(text: 'https://meet.google.com/yvb-ejuv-gvp'));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Meet link copied to clipboard')),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: OrbitSpacing.xl),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: OrbitColors.blueHorizon,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        ),
                        icon: const Icon(Icons.save_rounded, size: 16),
                        label: const Text('Save & Sync Google Calendar', style: TextStyle(fontWeight: FontWeight.w700)),
                        onPressed: () {
                          final updatedSession = session.copyWith(
                            time: selectedTime,
                            chairperson: selectedChair,
                            sessionType: selectedType,
                          );
                          final idx = _sessions.indexWhere((s) => s.id == session.id);
                          if (idx >= 0) {
                            setState(() {
                              _sessions[idx] = updatedSession;
                            });
                          }
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Event updated and synced to Google Calendar for ${session.candidateName}.'),
                              backgroundColor: OrbitColors.success,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showDeleteSessionConfirmation(BuildContext context, UpcomingSession session) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: const [
            Icon(Icons.delete_forever_rounded, color: OrbitColors.critical, size: 22),
            SizedBox(width: 8),
            Text('Delete Google Calendar Event?'),
          ],
        ),
        content: Text(
          'Are you sure you want to cancel and remove the ${session.sessionType} operational event for ${session.candidateName} (${session.candidateId}) scheduled on ${session.date}?\n\nThis will remove the event from Google Calendar and inform all attendees.',
          style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbitColors.critical,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final deletedIdx = _sessions.indexWhere((s) => s.id == session.id);
              final removedSession = session;
              setState(() {
                _sessions.removeWhere((s) => s.id == session.id);
                if (_selectedSessionId == session.id) {
                  _selectedSessionId = _sessions.isNotEmpty ? _sessions.first.id : null;
                }
              });
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Deleted event for ${session.candidateName}.'),
                  action: SnackBarAction(
                    label: 'Undo',
                    onPressed: () {
                      setState(() {
                        if (deletedIdx >= 0 && deletedIdx <= _sessions.length) {
                          _sessions.insert(deletedIdx, removedSession);
                        } else {
                          _sessions.add(removedSession);
                        }
                        _selectedSessionId = removedSession.id;
                      });
                    },
                  ),
                ),
              );
            },
            child: const Text('Delete Event'),
          ),
        ],
      ),
    );
  }

  void _showEmailGuestsModal(
    BuildContext context,
    UpcomingSession session,
    String eventTitle,
    List<Map<String, dynamic>> guests,
  ) {
    final subjectCtrl = TextEditingController(
      text: '[ORBIT G-CAL] ${session.sessionType}: ${session.candidateName} (${session.candidateId})',
    );
    final bodyCtrl = TextEditingController(
      text: 'Dear Panel Members & Attendees,\n\nPlease find the operational schedule and materials for the upcoming ${session.sessionType} session for ${session.candidateName}.\n\nDate: ${session.date}\nTime: ${session.time}\nChairperson: ${session.chairperson}\nGoogle Meet Link: https://meet.google.com/yvb-ejuv-gvp\n\nPlease review the docket materials in advance and confirm your attendance.\n\nWarm regards,\nOUM Graduate Centre (OUMGC)',
    );

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => OrbitWindowModal(
        title: 'Email Event Attendees & Guests',
        subtitle: '${guests.length} recipients synchronized from Google Calendar Event',
        titleIcon: Icons.email_rounded,
        statusBadge: 'Compose Email',
        statusBadgeVariant: OrbitBadgeVariant.primary,
        normalMaxWidth: 650,
        normalMaxHeight: 650,
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(OrbitSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('RECIPIENTS (${guests.length})', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.textMuted)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: guests.map((g) {
                  return Chip(
                    avatar: CircleAvatar(
                      backgroundColor: OrbitColors.blueHorizon,
                      child: Text(
                        g['name']!.split(' ').take(2).map((w) => w.isNotEmpty ? w[0] : '').join(),
                        style: const TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.w700),
                      ),
                    ),
                    label: Text('${g['name']} (${g['role']})', style: const TextStyle(fontSize: 11)),
                    visualDensity: VisualDensity.compact,
                  );
                }).toList(),
              ),
              const SizedBox(height: OrbitSpacing.md),
              Text('Subject Line', style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary)),
              const SizedBox(height: 4),
              TextField(
                controller: subjectCtrl,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: OrbitColors.surfaceSubdued,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
              const SizedBox(height: OrbitSpacing.md),
              Text('Message Body', style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary)),
              const SizedBox(height: 4),
              TextField(
                controller: bodyCtrl,
                maxLines: 8,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: OrbitColors.surfaceSubdued,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  contentPadding: const EdgeInsets.all(12),
                ),
              ),
              const SizedBox(height: OrbitSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.blueHorizon,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    icon: const Icon(Icons.send_rounded, size: 16),
                    label: const Text('Send Email Notification to All Guests', style: TextStyle(fontWeight: FontWeight.w700)),
                    onPressed: () {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Email notifications dispatched to ${guests.length} recipients for ${session.candidateName}.'),
                          backgroundColor: OrbitColors.success,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleMoreOptionSelected(
    BuildContext context,
    String action,
    UpcomingSession session,
    String eventTitle,
    List<Map<String, dynamic>> guests,
  ) {
    if (action == 'print') {
      triggerBrowserPrint();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Opening printable operational docket...'), duration: Duration(seconds: 2)),
      );
    } else if (action == 'ics') {
      final icsContent = '''BEGIN:VCALENDAR
VERSION:2.0
PRODID:-//Open University Malaysia//ORBIT Platform//EN
CALSCALE:GREGORIAN
METHOD:PUBLISH
BEGIN:VEVENT
SUMMARY:$eventTitle
DESCRIPTION:Operational session for ${session.candidateName} (${session.candidateId}). Chairperson: ${session.chairperson}.
LOCATION:Google Meet: https://meet.google.com/yvb-ejuv-gvp
STATUS:CONFIRMED
DTSTART;TZID=Asia/Kuala_Lumpur:20260915T093000
DTEND;TZID=Asia/Kuala_Lumpur:20260915T113000
END:VEVENT
END:VCALENDAR''';
      exportBytesToBrowser(
        filename: '${session.id}_event.ics',
        bytes: utf8.encode(icsContent),
        mimeType: 'text/calendar',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Exported ${session.id}_event.ics for Google Calendar / Apple / Outlook.'),
          backgroundColor: OrbitColors.success,
        ),
      );
    } else if (action == 'copy_meet') {
      Clipboard.setData(const ClipboardData(text: 'https://meet.google.com/yvb-ejuv-gvp'));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Google Meet link copied to clipboard: https://meet.google.com/yvb-ejuv-gvp')),
      );
    } else if (action == 'duplicate') {
      final duplicate = session.copyWith(
        id: '${session.id}-copy',
        candidateName: '${session.candidateName} (Rehearsal)',
      );
      setState(() {
        _sessions.add(duplicate);
        _selectedSessionId = duplicate.id;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Duplicated session slot for ${duplicate.candidateName}.'),
          backgroundColor: OrbitColors.success,
        ),
      );
    } else if (action == 'reminder') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('SLA 24-hour escalation reminder dispatched to Secretariat for ${session.candidateName}.'),
          backgroundColor: OrbitColors.primary,
        ),
      );
    }
  }

  // ===========================================================================
  // TAB 2: UPCOMING CHRONOLOGICAL SESSIONS
  // ===========================================================================

  Widget _buildUpcomingTab(BuildContext context) {
    final sessions = _sessions.where((s) => s.isCandidateExamination).toList();
    final governanceMeetings = _sessions.where((s) => s.isGovernanceMeeting).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OrbitCard(
            title: 'Forthcoming Candidate Examination Sessions (PD & Viva Voce)',
            subtitle: 'Chronological agenda of upcoming doctoral Proposal Defence and Viva Voce examinations',
            titleIcon: Icons.view_timeline_outlined,
            child: Column(
              children: sessions.map((s) {
                final isViva = s.sessionType.toLowerCase().contains('viva');
                return Container(
                  margin: const EdgeInsets.only(bottom: OrbitSpacing.sm),
                  padding: const EdgeInsets.all(OrbitSpacing.md),
                  decoration: BoxDecoration(
                    color: OrbitColors.surface,
                    borderRadius: OrbitSpacing.borderRadiusMd,
                    border: Border.all(color: OrbitColors.border),
                  ),
                  child: Row(
                    children: [
                      // Date block
                      Container(
                        width: 70,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: isViva ? OrbitColors.muniraViolet.withValues(alpha: 0.1) : OrbitColors.blueHorizon.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Column(
                          children: [
                            Text(s.date.split(' ').first, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: isViva ? OrbitColors.muniraViolet : OrbitColors.blueHorizon)),
                            Text(s.date.split(' ').length > 1 ? s.date.split(' ')[1] : 'SEP', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: OrbitColors.textMuted)),
                          ],
                        ),
                      ),
                      const SizedBox(width: OrbitSpacing.md),

                      // Session Details
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                OrbitBadge(
                                  label: s.sessionType,
                                  variant: isViva ? OrbitBadgeVariant.violet : OrbitBadgeVariant.primary,
                                ),
                                const SizedBox(width: 8),
                                SelectableText(
                                  s.candidateName,
                                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: OrbitColors.textPrimary),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            SelectableText(
                              '${s.candidateId} • ${s.programme} • Time: ${s.time} • Chair: ${s.chairperson}',
                              style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary),
                            ),
                          ],
                        ),
                      ),

                      // Actions
                      ElevatedButton.icon(
                        onPressed: () => _openCaseWorkspace(
                          context,
                          caseId: s.id,
                          candidateName: s.candidateName,
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: OrbitColors.blueHorizon,
                          foregroundColor: Colors.white,
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.launch_rounded, size: 13),
                        label: const Text('Open Case', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          if (governanceMeetings.isNotEmpty) ...[
            const SizedBox(height: OrbitSpacing.lg),
            OrbitCard(
              title: 'Scheduled Institutional Governance Sittings (PGC & MJPAU)',
              subtitle: 'Statutory committee sessions separated from individual candidate examination records',
              titleIcon: Icons.account_balance_outlined,
              child: Column(
                children: governanceMeetings.map((m) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: OrbitSpacing.sm),
                    padding: const EdgeInsets.all(OrbitSpacing.md),
                    decoration: BoxDecoration(
                      color: OrbitColors.surfaceSubdued,
                      borderRadius: OrbitSpacing.borderRadiusMd,
                      border: Border.all(color: OrbitColors.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 70,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: OrbitColors.success.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Column(
                            children: [
                              Text(m.date.split(' ').first, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: OrbitColors.success)),
                              Text(m.date.split(' ').length > 1 ? m.date.split(' ')[1] : 'SEP', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: OrbitColors.textMuted)),
                            ],
                          ),
                        ),
                        const SizedBox(width: OrbitSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const OrbitBadge(
                                    label: 'Governance Committee',
                                    variant: OrbitBadgeVariant.success,
                                  ),
                                  const SizedBox(width: 8),
                                  SelectableText(
                                    m.candidateName,
                                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: OrbitColors.textPrimary),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              SelectableText(
                                'Ref: ${m.candidateId} • ${m.programme} • Time: ${m.time} • Presiding: ${m.chairperson}',
                                style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _openCaseWorkspace(
                            context,
                            caseId: m.id,
                            candidateName: m.candidateName,
                          ),
                          icon: const Icon(Icons.gavel_rounded, size: 13),
                          label: const Text('Open Docket', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ===========================================================================
  // TAB 3: DUE SOON VIEW (TIME-SENSITIVE OBLIGATIONS)
  // ===========================================================================

  Widget _buildDueSoonTab(BuildContext context) {
    final tasks = _workloadRepo.getInitialTasks().where((t) => t.status == TaskStatus.dueSoon || t.status == TaskStatus.assigned).toList();
    final attention = _dashboardRepo.getAttentionItems().where((a) => a.badgeVariant == OrbitBadgeVariant.warning || a.title.toLowerCase().contains('due') || a.title.toLowerCase().contains('clearing')).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OrbitCard(
            title: 'Approaching Deadlines & Reading Period Due Dates',
            subtitle: 'Examiner/Assessor reading clocks, Turnitin clearance grace periods, and SLA obligations coming due within 7 days',
            titleIcon: Icons.hourglass_bottom_rounded,
            headerAction: OrbitBadge(
              label: '${tasks.length + attention.length} OBLIGATIONS DUE SOON',
              variant: OrbitBadgeVariant.warning,
            ),
            child: Column(
              children: [
                ...attention.map((item) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: OrbitSpacing.sm),
                    padding: const EdgeInsets.all(OrbitSpacing.md),
                    decoration: BoxDecoration(
                      color: OrbitColors.warning.withValues(alpha: 0.06),
                      borderRadius: OrbitSpacing.borderRadiusMd,
                      border: Border.all(color: OrbitColors.warning.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.timer_outlined, color: OrbitColors.warning, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SelectableText(item.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                              SelectableText('${item.count} Cases • Notice: ${item.badgeText ?? "Due within SLA"}', style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary)),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () => _openCaseWorkspace(context, caseId: item.id),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: OrbitColors.warning,
                            foregroundColor: Colors.white,
                            visualDensity: VisualDensity.compact,
                          ),
                          child: const Text('Resolve & Clear', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  );
                }),
                ...tasks.map((task) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: OrbitSpacing.sm),
                    padding: const EdgeInsets.all(OrbitSpacing.md),
                    decoration: BoxDecoration(
                      color: OrbitColors.surface,
                      borderRadius: OrbitSpacing.borderRadiusMd,
                      border: Border.all(color: OrbitColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.assignment_outlined, color: OrbitColors.blueHorizon, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SelectableText(task.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                              SelectableText('${task.caseReference ?? "General"} • Owner: ${task.primaryOwner} • Due: ${task.dueDate}', style: const TextStyle(fontSize: 11.5, color: OrbitColors.textMuted)),
                            ],
                          ),
                        ),
                        OrbitBadge(label: 'DUE ${task.dueDate.toUpperCase()}', variant: OrbitBadgeVariant.warning),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: () => _openCaseWorkspace(
                            context,
                            caseId: task.caseReference,
                            candidateName: task.candidateId ?? task.caseReference,
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: OrbitColors.blueHorizon,
                            foregroundColor: Colors.white,
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(Icons.launch_rounded, size: 12),
                          label: const Text('Open Case', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // TAB 4: OVERDUE VIEW (EXCEPTION & INTERVENTION QUEUE)
  // ===========================================================================

  Widget _buildOverdueTab(BuildContext context) {
    final overdueTasks = _workloadRepo.getInitialTasks().where((t) => t.status == TaskStatus.overdue).toList();
    final criticalAttention = _dashboardRepo.getAttentionItems().where((a) => a.badgeVariant == OrbitBadgeVariant.critical || a.title.toLowerCase().contains('overdue')).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OrbitCard(
            title: 'Critical Overdue Exceptions Requiring Intervention',
            subtitle: 'Examiner reports past reading clock deadline, unverified amendments, and SLA escalations',
            titleIcon: Icons.warning_amber_rounded,
            headerAction: OrbitBadge(
              label: '${overdueTasks.length + criticalAttention.length} EXCEPTIONS OVERDUE',
              variant: OrbitBadgeVariant.critical,
            ),
            child: Column(
              children: [
                ...criticalAttention.map((item) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: OrbitSpacing.sm),
                    padding: const EdgeInsets.all(OrbitSpacing.md),
                    decoration: BoxDecoration(
                      color: OrbitColors.critical.withValues(alpha: 0.08),
                      borderRadius: OrbitSpacing.borderRadiusMd,
                      border: Border.all(color: OrbitColors.critical.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline_rounded, color: OrbitColors.critical, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SelectableText(item.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: OrbitColors.critical)),
                              SelectableText('${item.count} Cases Requiring Intervention • Notice: ${item.badgeText ?? "Overdue"}', style: const TextStyle(fontSize: 11.5, color: OrbitColors.textPrimary)),
                            ],
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => _openCaseWorkspace(context, caseId: item.id),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: OrbitColors.critical,
                            foregroundColor: Colors.white,
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(Icons.build_circle_outlined, size: 14),
                          label: const Text('Intervene & Resolve', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  );
                }),
                ...overdueTasks.map((task) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: OrbitSpacing.sm),
                    padding: const EdgeInsets.all(OrbitSpacing.md),
                    decoration: BoxDecoration(
                      color: OrbitColors.surface,
                      borderRadius: OrbitSpacing.borderRadiusMd,
                      border: Border.all(color: OrbitColors.critical.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.report_problem_outlined, color: OrbitColors.critical, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SelectableText(task.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                              SelectableText('${task.caseReference ?? "General"} • Assigned: ${task.primaryOwner} • Expired: ${task.dueDate}', style: const TextStyle(fontSize: 11.5, color: OrbitColors.textMuted)),
                            ],
                          ),
                        ),
                        OrbitBadge(label: 'EXPIRED ${task.dueDate.toUpperCase()}', variant: OrbitBadgeVariant.critical),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: () => _openCaseWorkspace(
                            context,
                            caseId: task.caseReference,
                            candidateName: task.candidateId ?? task.caseReference,
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: OrbitColors.critical,
                            foregroundColor: Colors.white,
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(Icons.build_circle_outlined, size: 12),
                          label: const Text('Intervene', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _toggleGoogleCalendarSync() {
    setState(() {
      _isGoogleCalendarSynced = !_isGoogleCalendarSynced;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              _isGoogleCalendarSynced ? Icons.check_circle_rounded : Icons.sync_disabled_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              _isGoogleCalendarSynced
                  ? 'Successfully synchronized with Google Calendar (primary: oum.edu.my).'
                  : 'Google Calendar synchronization paused.',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
            ),
          ],
        ),
        backgroundColor: _isGoogleCalendarSynced ? const Color(0xFF16A34A) : const Color(0xFF475569),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Widget _buildDerivedRoiMetricsPanel() {
    final hoursReleased = _workloadViewModel.totalHoursReleasedPerYear;
    final capacityVal = _workloadViewModel.annualCapacityValueReleased;
    final bcrMultiplier = _workloadViewModel.calculatedRoiMultiplier;
    final paybackMonths = _workloadViewModel.calculatedPaybackPeriodMonths ?? 2.1;
    final hourlyRate = _workloadViewModel.calculatedHourlyLabourRate;

    return OrbitCard(
      title: 'Operational ROI & Capacity Economics (Derived from Team Workload Module)',
      subtitle: 'Real-time efficiency analytics calculated from automated academic processes, reduced reading lags, and man-hours saved',
      titleIcon: Icons.auto_graph_rounded,
      headerAction: OutlinedButton.icon(
        onPressed: () => widget.onNavigateToRoute?.call('team_workload'),
        icon: const Icon(Icons.groups_outlined, size: 14),
        label: const Text('View Team Workload & Costing', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
        style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _buildRoiMetricCell(
                  label: 'ANNUAL HOURS RELEASED',
                  value: '${hoursReleased.toStringAsFixed(1)}h',
                  subtitle: 'Across PGR01, PGR12-1, Viva & Honorarium',
                  accentColor: OrbitColors.blueHorizon,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildRoiMetricCell(
                  label: 'ANNUAL CAPACITY VALUE',
                  value: 'RM ${capacityVal.toStringAsFixed(0)}',
                  subtitle: '@ RM ${hourlyRate.toStringAsFixed(2)}/hr labour equivalent',
                  accentColor: const Color(0xFF16A34A),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildRoiMetricCell(
                  label: '3-YEAR BENEFIT-COST RATIO',
                  value: '${bcrMultiplier.toStringAsFixed(1)}x',
                  subtitle: 'Benefit-to-cost return multiplier',
                  accentColor: OrbitColors.muniraViolet,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildRoiMetricCell(
                  label: 'SIMPLE PAYBACK PERIOD',
                  value: '${paybackMonths.toStringAsFixed(1)} Mos',
                  subtitle: 'Initial setup recovery timeline',
                  accentColor: const Color(0xFFD97706),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoiMetricCell({
    required String label,
    required String value,
    required String subtitle,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: OrbitColors.textMuted, letterSpacing: 0.5)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: accentColor)),
          const SizedBox(height: 2),
          Text(subtitle, style: const TextStyle(fontSize: 10.5, color: OrbitColors.textSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  void _showAddEventModal(BuildContext context, {int? initialDay, int? initialMonthIndex}) {
    int selectedMonthIndex = initialMonthIndex ?? _currentMonthIndex;
    final initialMonthMeta = _months[selectedMonthIndex];
    final int initialTotalDays = initialMonthMeta['totalDays'] as int;
    int selectedDay = (initialDay ?? _selectedCalendarDay ?? 1).clamp(1, initialTotalDays);

    final initialMonthShort = initialMonthMeta['shortName'].toString().split(' ').first;
    final matchingSession = _sessions.where((s) => _matchesSessionDate(s, selectedDay, initialMonthShort)).firstOrNull;
    final initialTitle = matchingSession != null
        ? '${matchingSession.sessionType}: Candidate ${matchingSession.candidateName}'
        : 'Operational Session: Examination & Governance Event';

    final titleCtrl = TextEditingController(text: initialTitle);
    final descCtrl = TextEditingController(text: 'Evaluation of candidate proposal and review of independent assessor reports.');
    final guestInputCtrl = TextEditingController();
    const String oumMenaraAddress = 'Menara OUM, Blok C, Kompleks Kelana Centre Point, Jalan SS 7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor, Malaysia';
    final locationCtrl = TextEditingController(text: 'Room L2 - 02, $oumMenaraAddress');
    final descFocusNode = FocusNode();
    final guestFocusNode = FocusNode();
    final List<String> guestList = [
      'harun_ahmad@oum.edu.my',
      'wendylim@usm.my',
      'hamzah.ibrahim@oum.edu.my',
    ];
    final List<String> availableDriveDocs = [
      'SLIDES_EDWIN_SOO_V3.pdf (2.4 MB)',
      'PROPOSAL_MANUSCRIPT_FINAL.pdf (4.8 MB)',
      'TURNITIN_SIMILARITY_REPORT_EDWIN.pdf (1.2 MB)',
      'EXAMINER_EVALUATION_RUBRIC.pdf (650 KB)',
      'ETHICS_CLEARANCE_APPROVAL.pdf (820 KB)',
    ];
    final List<String> attachedDriveDocs = [
      'SLIDES_EDWIN_SOO_V3.pdf (2.4 MB)',
    ];
    final List<Map<String, String>> presetVenues = const [
      {
        'room': 'L2 - 02',
        'full': 'Room L2 - 02, Menara OUM, Blok C, Kompleks Kelana Centre Point, Jalan SS 7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor, Malaysia',
      },
      {
        'room': 'L2 - 03',
        'full': 'Room L2 - 03, Menara OUM, Blok C, Kompleks Kelana Centre Point, Jalan SS 7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor, Malaysia',
      },
      {
        'room': 'L2 - 04',
        'full': 'Room L2 - 04, Menara OUM, Blok C, Kompleks Kelana Centre Point, Jalan SS 7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor, Malaysia',
      },
      {
        'room': 'L2 - 05',
        'full': 'Room L2 - 05, Menara OUM, Blok C, Kompleks Kelana Centre Point, Jalan SS 7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor, Malaysia',
      },
      {
        'room': 'L5 - 01',
        'full': 'Room L5 - 01, Menara OUM, Blok C, Kompleks Kelana Centre Point, Jalan SS 7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor, Malaysia',
      },
      {
        'room': 'L7 - 02',
        'full': 'Room L7 - 02, Menara OUM, Blok C, Kompleks Kelana Centre Point, Jalan SS 7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor, Malaysia',
      },
      {
        'room': 'L8 - 01',
        'full': 'Room L8 - 01, Menara OUM, Blok C, Kompleks Kelana Centre Point, Jalan SS 7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor, Malaysia',
      },
      {
        'room': 'L9- 01',
        'full': 'Room L9- 01, Menara OUM, Blok C, Kompleks Kelana Centre Point, Jalan SS 7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor, Malaysia',
      },
      {
        'room': 'L9- 02',
        'full': 'Room L9- 02, Menara OUM, Blok C, Kompleks Kelana Centre Point, Jalan SS 7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor, Malaysia',
      },
      {
        'room': 'L10- 01',
        'full': 'Room L10- 01, Menara OUM, Blok C, Kompleks Kelana Centre Point, Jalan SS 7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor, Malaysia',
      },
      {
        'room': 'L11- 01',
        'full': 'Room L11- 01, Menara OUM, Blok C, Kompleks Kelana Centre Point, Jalan SS 7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor, Malaysia',
      },
      {
        'room': 'L11- 02',
        'full': 'Room L11- 02, Menara OUM, Blok C, Kompleks Kelana Centre Point, Jalan SS 7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor, Malaysia',
      },
      {
        'room': 'Virtual / Google Meet',
        'full': 'Virtual Session / Google Meet (Online)',
      },
    ];

    String selectedTime = '09:30 AM – 11:30 AM';
    bool isEventMode = true;
    bool meetAdded = true;
    bool isBold = false;
    bool isItalic = false;
    bool isUnderline = false;
    bool isMoreOptionsExpanded = false;
    String recurrenceRule = 'Does not repeat';
    String reminderNotification = '10 minutes before';
    String eventVisibility = 'Default visibility';
    String availabilityStatus = 'Free';
    String calendarProfile = 'Sazrin Mohd Mohtar';
    Color selectedColorTag = const Color(0xFF1A73E8);

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          void openDrivePicker() {
            showDialog(
              context: ctx,
              builder: (dCtx) => AlertDialog(
                title: Row(
                  children: const [
                    Icon(Icons.add_to_drive_outlined, color: Color(0xFF1A73E8), size: 22),
                    SizedBox(width: 8),
                    Text('Google Drive — Select Document', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  ],
                ),
                content: SizedBox(
                  width: 420,
                  child: ListView(
                    shrinkWrap: true,
                    children: availableDriveDocs.map((doc) {
                      final isSelected = attachedDriveDocs.contains(doc);
                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.picture_as_pdf_rounded, color: Color(0xFFEA4335), size: 20),
                        title: Text(doc, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                        trailing: isSelected
                            ? const Icon(Icons.check_circle, color: OrbitColors.success, size: 18)
                            : const Icon(Icons.add_circle_outline, color: Color(0xFF1A73E8), size: 18),
                        onTap: () {
                          setModalState(() {
                            if (isSelected) {
                              attachedDriveDocs.remove(doc);
                            } else {
                              attachedDriveDocs.add(doc);
                            }
                          });
                          Navigator.pop(dCtx);
                        },
                      );
                    }).toList(),
                  ),
                ),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('Close')),
                ],
              ),
            );
          }

          final currentM = _months[selectedMonthIndex];
          final String currentMShort = currentM['shortName'].toString().split(' ').first;
          final String currentMName = currentM['name'] as String;
          final int currentMTotalDays = currentM['totalDays'] as int;

          return OrbitWindowModal(
            title: isEventMode ? 'Google Calendar — Schedule Operational Event' : 'Google Tasks — Add Operational Task',
            subtitle: 'Synchronized with Google Workspace & Personal Google Calendar • $calendarProfile',
            titleIcon: Icons.calendar_today_rounded,
            versionBadge: 'GOOGLE CALENDAR SYNC',
            statusBadge: isEventMode ? 'Calendar Event' : 'Scheduled Task',
            statusBadgeVariant: OrbitBadgeVariant.primary,
            normalMaxWidth: 580,
            normalMaxHeight: 760,
            enableSelectionArea: true,
            onClose: () => Navigator.pop(ctx),
            body: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title Input
                  TextField(
                    controller: titleCtrl,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Color(0xFF202124)),
                    decoration: const InputDecoration(
                      hintText: 'Add title and time',
                      hintStyle: TextStyle(fontSize: 20, color: Color(0xFF70757A)),
                      border: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFDADCE0))),
                      focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF1A73E8), width: 2)),
                      contentPadding: EdgeInsets.only(bottom: 6),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Event / Task Mode Pills (Fully interactive)
                  Row(
                    children: [
                      InkWell(
                        onTap: () => setModalState(() => isEventMode = true),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          decoration: BoxDecoration(
                            color: isEventMode ? const Color(0xFFE8F0FE) : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Event',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: isEventMode ? const Color(0xFF1967D2) : const Color(0xFF3C4043),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () => setModalState(() => isEventMode = false),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          decoration: BoxDecoration(
                            color: !isEventMode ? const Color(0xFFE8F0FE) : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Task',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: !isEventMode ? const Color(0xFF1967D2) : const Color(0xFF3C4043),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // 1. Clock & Date/Time Row (Interactive Icon & Dynamic Month/Day Selectors)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.access_time_rounded, size: 20, color: Color(0xFF5F6368)),
                        tooltip: 'Pick Date & Time',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () {
                          showDialog(
                            context: ctx,
                            builder: (dCtx) => SimpleDialog(
                              title: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Select Day in $currentMName', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                                  PopupMenuButton<int>(
                                    tooltip: 'Switch Month',
                                    icon: const Icon(Icons.arrow_drop_down_circle_outlined, size: 18, color: OrbitColors.blueHorizon),
                                    onSelected: (mIdx) {
                                      Navigator.pop(dCtx);
                                      setModalState(() {
                                        selectedMonthIndex = mIdx;
                                        final newTotal = _months[mIdx]['totalDays'] as int;
                                        if (selectedDay > newTotal) selectedDay = newTotal;
                                      });
                                    },
                                    itemBuilder: (pCtx) => _months.asMap().entries.map((entry) {
                                      return PopupMenuItem<int>(
                                        value: entry.key,
                                        child: Text(entry.value['name'] as String, style: TextStyle(fontWeight: entry.key == selectedMonthIndex ? FontWeight.bold : FontWeight.normal)),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),
                              children: List.generate(currentMTotalDays, (i) => i + 1).map((d) {
                                return SimpleDialogOption(
                                  onPressed: () {
                                    setModalState(() => selectedDay = d);
                                    Navigator.pop(dCtx);
                                  },
                                  child: Text('$d $currentMName', style: TextStyle(fontWeight: d == selectedDay ? FontWeight.w800 : FontWeight.normal)),
                                );
                              }).toList(),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  '$currentMShort $selectedDay, 2026',
                                  style: const TextStyle(fontSize: 14, color: Color(0xFF202124), fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(width: 8),
                                PopupMenuButton<int>(
                                  tooltip: 'Change Date',
                                  icon: const Icon(Icons.calendar_month_rounded, size: 16, color: OrbitColors.blueHorizon),
                                  onSelected: (d) => setModalState(() => selectedDay = d),
                                  itemBuilder: (ctx) => List.generate(currentMTotalDays, (i) => i + 1).map((d) {
                                    return PopupMenuItem<int>(
                                      value: d,
                                      child: Text('$d $currentMName', style: TextStyle(fontWeight: d == selectedDay ? FontWeight.w800 : FontWeight.normal)),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(width: 4),
                                PopupMenuButton<int>(
                                  tooltip: 'Change Month',
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          currentMShort,
                                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon),
                                        ),
                                        const Icon(Icons.arrow_drop_down, size: 14, color: OrbitColors.blueHorizon),
                                      ],
                                    ),
                                  ),
                                  onSelected: (mIdx) => setModalState(() {
                                    selectedMonthIndex = mIdx;
                                    final newTotal = _months[mIdx]['totalDays'] as int;
                                    if (selectedDay > newTotal) selectedDay = newTotal;
                                  }),
                                  itemBuilder: (ctx) => _months.asMap().entries.map((entry) {
                                    return PopupMenuItem<int>(
                                      value: entry.key,
                                      child: Text(entry.value['name'] as String, style: TextStyle(fontWeight: entry.key == selectedMonthIndex ? FontWeight.bold : FontWeight.normal)),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                            Text(
                              selectedTime,
                              style: const TextStyle(fontSize: 13, color: Color(0xFF1A73E8), fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$recurrenceRule · Time zone: Malaysia (GMT+8)',
                              style: const TextStyle(fontSize: 12, color: Color(0xFF70757A)),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'Select Time Slot',
                        onSelected: (t) => setModalState(() => selectedTime = t),
                        itemBuilder: (ctx) => const [
                          PopupMenuItem(value: '09:00 AM – 11:00 AM', child: Text('09:00 AM – 11:00 AM')),
                          PopupMenuItem(value: '09:30 AM – 11:30 AM', child: Text('09:30 AM – 11:30 AM')),
                          PopupMenuItem(value: '10:00 AM – 12:00 PM', child: Text('10:00 AM – 12:00 PM')),
                          PopupMenuItem(value: '11:00 AM – 01:00 PM', child: Text('11:00 AM – 01:00 PM')),
                          PopupMenuItem(value: '02:00 PM – 04:00 PM', child: Text('02:00 PM – 04:00 PM')),
                          PopupMenuItem(value: '02:30 PM – 04:30 PM', child: Text('02:30 PM – 04:30 PM')),
                          PopupMenuItem(value: '03:00 PM – 05:00 PM', child: Text('03:00 PM – 05:00 PM')),
                        ],
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFFDADCE0)),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Text('Change time', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1A73E8))),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 2. Guests Row with Chips (Interactive Icon & Autocomplete Input)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.people_outline_rounded, size: 20, color: Color(0xFF5F6368)),
                        tooltip: 'Focus or Add Guests',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () => guestFocusNode.requestFocus(),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: guestInputCtrl,
                                    focusNode: guestFocusNode,
                                    style: const TextStyle(fontSize: 13.5, color: Color(0xFF202124)),
                                    decoration: const InputDecoration(
                                      hintText: 'Add guest email address and press +',
                                      hintStyle: TextStyle(fontSize: 13, color: Color(0xFF70757A)),
                                      isDense: true,
                                      border: InputBorder.none,
                                      contentPadding: EdgeInsets.symmetric(vertical: 4),
                                    ),
                                    onSubmitted: (val) {
                                      if (val.trim().isNotEmpty && !guestList.contains(val.trim())) {
                                        setModalState(() {
                                          guestList.add(val.trim());
                                          guestInputCtrl.clear();
                                        });
                                      }
                                    },
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline_rounded, size: 20, color: Color(0xFF1A73E8)),
                                  tooltip: 'Add Guest',
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  onPressed: () {
                                    final val = guestInputCtrl.text.trim();
                                    if (val.isNotEmpty && !guestList.contains(val)) {
                                      setModalState(() {
                                        guestList.add(val);
                                        guestInputCtrl.clear();
                                      });
                                    }
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: guestList.map((g) {
                                return Chip(
                                  avatar: const CircleAvatar(
                                    backgroundColor: Color(0xFF1A73E8),
                                    child: Icon(Icons.person, size: 12, color: Colors.white),
                                  ),
                                  label: Text(g, style: const TextStyle(fontSize: 11.5, color: Color(0xFF202124))),
                                  deleteIcon: const Icon(Icons.close_rounded, size: 14),
                                  onDeleted: () {
                                    setModalState(() => guestList.remove(g));
                                  },
                                  backgroundColor: const Color(0xFFF1F3F4),
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 3. Google Meet Video Row (Interactive Icon & Controls)
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.videocam_rounded,
                          size: 20,
                          color: meetAdded ? const Color(0xFFFBBC04) : const Color(0xFF5F6368),
                        ),
                        tooltip: meetAdded ? 'Google Meet Active' : 'Enable Google Meet',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () => setModalState(() => meetAdded = !meetAdded),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: meetAdded
                            ? Row(
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'meet.google.com/yvb-ejuv-gvp',
                                      style: TextStyle(fontSize: 13.5, color: Color(0xFF1A73E8), fontWeight: FontWeight.w600),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.copy_rounded, size: 16, color: Color(0xFF5F6368)),
                                    tooltip: 'Copy Meet link',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    onPressed: () {
                                      Clipboard.setData(const ClipboardData(text: 'https://meet.google.com/yvb-ejuv-gvp'));
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Meet link copied to clipboard'), duration: Duration(seconds: 2)),
                                      );
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  IconButton(
                                    icon: const Icon(Icons.close_rounded, size: 16, color: Color(0xFF5F6368)),
                                    tooltip: 'Remove Meet',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    onPressed: () => setModalState(() => meetAdded = false),
                                  ),
                                ],
                              )
                            : InkWell(
                                onTap: () => setModalState(() => meetAdded = true),
                                child: const Text(
                                  'Add Google Meet video conferencing',
                                  style: TextStyle(fontSize: 13.5, color: Color(0xFF1A73E8), fontWeight: FontWeight.w600),
                                ),
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 4. Location Row (Interactive Icon & Venue Selector)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      PopupMenuButton<String>(
                        tooltip: 'Choose Venue / Room Number',
                        icon: const Icon(Icons.location_on_outlined, size: 20, color: Color(0xFF5F6368)),
                        padding: EdgeInsets.zero,
                        onSelected: (loc) => setModalState(() => locationCtrl.text = loc),
                        itemBuilder: (ctx) => presetVenues.map((v) {
                          final isVirtual = v['room']!.startsWith('Virtual');
                          return PopupMenuItem<String>(
                            value: v['full']!,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      isVirtual ? Icons.videocam_outlined : Icons.meeting_room_outlined,
                                      size: 15,
                                      color: OrbitColors.blueHorizon,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      v['room']!,
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isVirtual ? 'Online Video Conference' : oumMenaraAddress,
                                  style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextField(
                          controller: locationCtrl,
                          style: const TextStyle(fontSize: 13, color: Color(0xFF202124), fontWeight: FontWeight.w500),
                          decoration: const InputDecoration(
                            hintText: 'Add location / room',
                            hintStyle: TextStyle(fontSize: 13, color: Color(0xFF70757A)),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 5. Rich Text Toolbar & Description Row (Interactive formatting tools)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.subject_rounded, size: 20, color: Color(0xFF5F6368)),
                        tooltip: 'Focus Description',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () => descFocusNode.requestFocus(),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F3F4),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Toolbar
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: const BoxDecoration(
                                  border: Border(bottom: BorderSide(color: Color(0xFFDADCE0), width: 0.8)),
                                ),
                                child: Row(
                                  children: [
                                    IconButton(
                                      icon: Icon(Icons.format_bold_rounded, size: 18, color: isBold ? const Color(0xFF1A73E8) : const Color(0xFF5F6368)),
                                      tooltip: 'Bold (Ctrl+B)',
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      onPressed: () => setModalState(() => isBold = !isBold),
                                    ),
                                    const SizedBox(width: 10),
                                    IconButton(
                                      icon: Icon(Icons.format_italic_rounded, size: 18, color: isItalic ? const Color(0xFF1A73E8) : const Color(0xFF5F6368)),
                                      tooltip: 'Italic (Ctrl+I)',
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      onPressed: () => setModalState(() => isItalic = !isItalic),
                                    ),
                                    const SizedBox(width: 10),
                                    IconButton(
                                      icon: Icon(Icons.format_underlined_rounded, size: 18, color: isUnderline ? const Color(0xFF1A73E8) : const Color(0xFF5F6368)),
                                      tooltip: 'Underline (Ctrl+U)',
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      onPressed: () => setModalState(() => isUnderline = !isUnderline),
                                    ),
                                    const SizedBox(width: 12),
                                    IconButton(
                                      icon: const Icon(Icons.format_list_numbered_rounded, size: 18, color: Color(0xFF5F6368)),
                                      tooltip: 'Numbered List',
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      onPressed: () {
                                        setModalState(() {
                                          descCtrl.text = '${descCtrl.text}\n1. ';
                                        });
                                      },
                                    ),
                                    const SizedBox(width: 10),
                                    IconButton(
                                      icon: const Icon(Icons.format_list_bulleted_rounded, size: 18, color: Color(0xFF5F6368)),
                                      tooltip: 'Bulleted List',
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      onPressed: () {
                                        setModalState(() {
                                          descCtrl.text = '${descCtrl.text}\n• ';
                                        });
                                      },
                                    ),
                                    const SizedBox(width: 10),
                                    IconButton(
                                      icon: const Icon(Icons.link_rounded, size: 18, color: Color(0xFF5F6368)),
                                      tooltip: 'Insert Link',
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      onPressed: () {
                                        setModalState(() {
                                          descCtrl.text = '${descCtrl.text} [Google Meet](https://meet.google.com/yvb-ejuv-gvp)';
                                        });
                                      },
                                    ),
                                    const SizedBox(width: 10),
                                    IconButton(
                                      icon: const Icon(Icons.format_clear_rounded, size: 18, color: Color(0xFF5F6368)),
                                      tooltip: 'Clear Formatting',
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      onPressed: () {
                                        setModalState(() {
                                          isBold = false;
                                          isItalic = false;
                                          isUnderline = false;
                                        });
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              // Text Area
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                child: TextField(
                                  controller: descCtrl,
                                  focusNode: descFocusNode,
                                  maxLines: 2,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: const Color(0xFF202124),
                                    fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                                    fontStyle: isItalic ? FontStyle.italic : FontStyle.normal,
                                    decoration: isUnderline ? TextDecoration.underline : TextDecoration.none,
                                  ),
                                  decoration: const InputDecoration(
                                    hintText: 'Add description',
                                    hintStyle: TextStyle(fontSize: 13, color: Color(0xFF70757A)),
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 6. Google Drive Attachment Row (Interactive Icon & Modal Picker)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.add_to_drive_outlined, size: 20, color: Color(0xFF5F6368)),
                        tooltip: 'Attach Google Drive File',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: openDrivePicker,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: attachedDriveDocs.isNotEmpty
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ...attachedDriveDocs.map((doc) => Padding(
                                        padding: const EdgeInsets.only(bottom: 6),
                                        child: Row(
                                          children: [
                                            const Icon(Icons.picture_as_pdf_rounded, size: 16, color: Color(0xFFEA4335)),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                doc,
                                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1A73E8)),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.close_rounded, size: 16, color: Color(0xFF5F6368)),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(),
                                              onPressed: () => setModalState(() => attachedDriveDocs.remove(doc)),
                                            ),
                                          ],
                                        ),
                                      )),
                                  InkWell(
                                    onTap: openDrivePicker,
                                    child: const Text(
                                      '+ Attach another file from Google Drive',
                                      style: TextStyle(fontSize: 12, color: Color(0xFF1A73E8), fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              )
                            : InkWell(
                                onTap: openDrivePicker,
                                child: const Text(
                                  'Add a Google Drive attachment',
                                  style: TextStyle(fontSize: 13.5, color: Color(0xFF1A73E8)),
                                ),
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 7. Calendar Profile Row (Interactive Account Switcher)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PopupMenuButton<String>(
                        tooltip: 'Calendar Account Profile',
                        icon: const Icon(Icons.calendar_today_outlined, size: 20, color: Color(0xFF5F6368)),
                        padding: EdgeInsets.zero,
                        onSelected: (p) => setModalState(() => calendarProfile = p),
                        itemBuilder: (ctx) => const [
                          PopupMenuItem(value: 'Sazrin Mohd Mohtar', child: Text('Sazrin Mohd Mohtar (Personal Google Calendar)')),
                          PopupMenuItem(value: 'OUMGC Secretariat', child: Text('OUMGC Secretariat (Official Secretariat Workspace)')),
                        ],
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  calendarProfile,
                                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF202124)),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: selectedColorTag,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$availabilityStatus · $eventVisibility · $reminderNotification',
                              style: const TextStyle(fontSize: 12, color: Color(0xFF70757A)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Expandable "More Options" Google Calendar Advanced Settings
                  if (isMoreOptionsExpanded) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFDADCE0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('GOOGLE CALENDAR ADVANCED SETTINGS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF475569))),
                          const SizedBox(height: 10),

                          // Recurrence
                          Row(
                            children: [
                              const Icon(Icons.replay_rounded, size: 16, color: Color(0xFF5F6368)),
                              const SizedBox(width: 8),
                              const Text('Repeat: ', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                              const SizedBox(width: 8),
                              DropdownButton<String>(
                                value: recurrenceRule,
                                isDense: true,
                                underline: const SizedBox.shrink(),
                                items: const [
                                  DropdownMenuItem(value: 'Does not repeat', child: Text('Does not repeat')),
                                  DropdownMenuItem(value: 'Daily', child: Text('Daily')),
                                  DropdownMenuItem(value: 'Weekly on Tuesday', child: Text('Weekly on Tuesday')),
                                  DropdownMenuItem(value: 'Monthly on 3rd Tuesday', child: Text('Monthly on 3rd Tuesday')),
                                  DropdownMenuItem(value: 'Annually on Sep 15', child: Text('Annually on Sep 15')),
                                ],
                                onChanged: (v) => setModalState(() => recurrenceRule = v!),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // Reminder
                          Row(
                            children: [
                              const Icon(Icons.notifications_outlined, size: 16, color: Color(0xFF5F6368)),
                              const SizedBox(width: 8),
                              const Text('Reminder: ', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                              const SizedBox(width: 8),
                              DropdownButton<String>(
                                value: reminderNotification,
                                isDense: true,
                                underline: const SizedBox.shrink(),
                                items: const [
                                  DropdownMenuItem(value: '10 minutes before', child: Text('10 minutes before')),
                                  DropdownMenuItem(value: '30 minutes before', child: Text('30 minutes before')),
                                  DropdownMenuItem(value: '1 hour before', child: Text('1 hour before')),
                                  DropdownMenuItem(value: '1 day before at 5pm', child: Text('1 day before at 5pm')),
                                ],
                                onChanged: (v) => setModalState(() => reminderNotification = v!),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // Visibility & Busy status
                          Row(
                            children: [
                              const Icon(Icons.visibility_outlined, size: 16, color: Color(0xFF5F6368)),
                              const SizedBox(width: 8),
                              DropdownButton<String>(
                                value: eventVisibility,
                                isDense: true,
                                underline: const SizedBox.shrink(),
                                items: const [
                                  DropdownMenuItem(value: 'Default visibility', child: Text('Default visibility')),
                                  DropdownMenuItem(value: 'Public', child: Text('Public')),
                                  DropdownMenuItem(value: 'Private', child: Text('Private')),
                                ],
                                onChanged: (v) => setModalState(() => eventVisibility = v!),
                              ),
                              const SizedBox(width: 16),
                              DropdownButton<String>(
                                value: availabilityStatus,
                                isDense: true,
                                underline: const SizedBox.shrink(),
                                items: const [
                                  DropdownMenuItem(value: 'Free', child: Text('Free (Available)')),
                                  DropdownMenuItem(value: 'Busy', child: Text('Busy (Occupied)')),
                                ],
                                onChanged: (v) => setModalState(() => availabilityStatus = v!),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Color Tag Chips
                          Row(
                            children: [
                              const Text('Event Color: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                              const SizedBox(width: 8),
                              ...[
                                const Color(0xFF1A73E8), // Blue
                                const Color(0xFF039BE5), // Peacock
                                const Color(0xFF0B8043), // Basil
                                const Color(0xFFE67C73), // Flamingo
                                const Color(0xFF8E24AA), // Grape
                                const Color(0xFFF4511E), // Tangerine
                              ].map((c) => GestureDetector(
                                    onTap: () => setModalState(() => selectedColorTag = c),
                                    child: Container(
                                      margin: const EdgeInsets.only(right: 8),
                                      width: 18,
                                      height: 18,
                                      decoration: BoxDecoration(
                                        color: c,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: selectedColorTag == c ? Colors.black : Colors.transparent,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                  )),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 22),

                  // Footer Row: More options & Save Pill Button (Fully functional)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: () => setModalState(() => isMoreOptionsExpanded = !isMoreOptionsExpanded),
                        icon: Icon(
                          isMoreOptionsExpanded ? Icons.expand_less_rounded : Icons.tune_rounded,
                          size: 16,
                          color: const Color(0xFF1A73E8),
                        ),
                        label: Text(
                          isMoreOptionsExpanded ? 'Fewer options' : 'More options',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, color: Color(0xFF1A73E8)),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          final newTitle = titleCtrl.text.trim().isNotEmpty ? titleCtrl.text.trim() : 'Academic Session';
                          final monthMeta = _months[selectedMonthIndex];
                          final monthShort = monthMeta['shortName'].toString().split(' ').first;
                          final newSession = UpcomingSession(
                            id: 'sess-custom-${DateTime.now().millisecondsSinceEpoch}',
                            candidateName: newTitle,
                            candidateId: 'CGS-2026-MANUAL',
                            programme: 'Doctoral Research Programme',
                            sessionType: isEventMode ? 'Proposal Defence' : 'Operational Task',
                            date: '$selectedDay $monthShort 2026',
                            time: selectedTime.split('–').first.trim(),
                            chairperson: 'Prof. Dr. Ahmad Zaidi',
                            panelReportStatus: 'All Scheduled',
                            panelReportVariant: OrbitBadgeVariant.primary,
                            readinessStatus: 'Ready',
                            readinessVariant: OrbitBadgeVariant.success,
                            primaryOwner: 'Nor Munira Binti Mahmood',
                            schedulingStatusLabel: 'Google Calendar Synced',
                            panelConfirmationLabel: '${guestList.length} Guests Invited',
                            panelConfirmationVariant: OrbitBadgeVariant.success,
                          );
                          setState(() {
                            _customEvents.add({
                              'title': newTitle,
                              'day': selectedDay,
                              'monthIndex': selectedMonthIndex,
                              'type': isEventMode ? 'Proposal Defence (PGR12-1)' : 'Operational Task',
                              'time': selectedTime,
                              'meet': meetAdded ? 'https://meet.google.com/yvb-ejuv-gvp' : '',
                            });
                            _sessions.add(newSession);
                            _currentMonthIndex = selectedMonthIndex;
                            _selectedCalendarDay = selectedDay;
                            _selectedSessionId = newSession.id;
                            _showDetailedEventCard = true;
                          });
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Event "$newTitle" saved and synced to Google Calendar ($selectedDay $monthShort 2026).'),
                              backgroundColor: const Color(0xFF16A34A),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1A73E8),
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                          elevation: 0,
                        ),
                        child: const Text('Save', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
