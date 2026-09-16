import 'package:flutter/material.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../dashboard/data/mock_dashboard_repository.dart';
import '../../dashboard/models/dashboard_data.dart';
import '../../governance/models/governance_models.dart';
import '../../governance/view_models/governance_view_model.dart';
import '../../governance/views/widgets/pgr12/pgr12_operational_workspace_modal.dart';
import '../../workload/data/mock_workload_repository.dart';
import '../../workload/models/workload_data.dart';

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

  int? _selectedCalendarDay = 15;
  String _calendarFilter = 'All';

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
    super.dispose();
  }

  void _openCaseWorkspace(BuildContext context, {String? caseId, String? candidateName}) {
    final GovernanceCase c = _govViewModel.cases.firstWhere(
      (x) =>
          x.id == caseId ||
          (candidateName != null &&
              x.candidateName.toLowerCase().contains(candidateName.toLowerCase())),
      orElse: () => _govViewModel.cases.first,
    );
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
    final upcomingSessions = _dashboardRepo.getUpcomingSessions();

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
                      child: _buildInteractiveCalendarGrid(),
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
                  _buildInteractiveCalendarGrid(),
                  const SizedBox(height: OrbitSpacing.xl),
                  _buildDayAgendaPanel(upcomingSessions),
                ],
              );
            },
          ),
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

  Widget _buildInteractiveCalendarGrid() {
    return OrbitCard(
      title: 'September 2026 — Operational Calendar',
      subtitle: 'Click any date to inspect scheduled sessions, examiner appointments, and Google Meet links',
      titleIcon: Icons.calendar_today_rounded,
      child: Column(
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

          // 5-Week Grid (September 2026 starts on Tuesday, Day 1 = Tue)
          _buildCalendarWeek([null, 1, 2, 3, 4, 5, 6]),
          _buildCalendarWeek([7, 8, 9, 10, 11, 12, 13]),
          _buildCalendarWeek([14, 15, 16, 17, 18, 19, 20]),
          _buildCalendarWeek([21, 22, 23, 24, 25, 26, 27]),
          _buildCalendarWeek([28, 29, 30, null, null, null, null]),
        ],
      ),
    );
  }

  Widget _buildCalendarWeek(List<int?> days) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: days.map((day) {
          if (day == null) {
            return const Expanded(child: SizedBox(height: 48));
          }

          final isSelected = _selectedCalendarDay == day;
          final bool hasPd = day == 15 || day == 22;
          final bool hasViva = day == 18 || day == 25;
          final bool hasMeeting = day == 10 || day == 24;

          return Expanded(
            child: InkWell(
              onTap: () => setState(() => _selectedCalendarDay = day),
              borderRadius: BorderRadius.circular(6),
              child: Container(
                height: 48,
                margin: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: isSelected ? OrbitColors.blueHorizon.withValues(alpha: 0.12) : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isSelected ? OrbitColors.blueHorizon : OrbitColors.border.withValues(alpha: 0.5),
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$day',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                        color: isSelected ? OrbitColors.blueHorizon : OrbitColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (hasPd)
                          Container(width: 5, height: 5, margin: const EdgeInsets.symmetric(horizontal: 1), decoration: const BoxDecoration(color: OrbitColors.blueHorizon, shape: BoxShape.circle)),
                        if (hasViva)
                          Container(width: 5, height: 5, margin: const EdgeInsets.symmetric(horizontal: 1), decoration: const BoxDecoration(color: OrbitColors.muniraViolet, shape: BoxShape.circle)),
                        if (hasMeeting)
                          Container(width: 5, height: 5, margin: const EdgeInsets.symmetric(horizontal: 1), decoration: const BoxDecoration(color: OrbitColors.tealIlluminate, shape: BoxShape.circle)),
                      ],
                    ),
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

    // Filter sessions matching selected day or provide rich schedule context
    final sessionsOnDay = allSessions.where((s) => s.date.contains('$day') || day == 15).toList();

    return OrbitCard(
      title: 'Schedule for $day September 2026',
      subtitle: '${sessionsOnDay.length} operational session(s) scheduled',
      titleIcon: Icons.event_note_rounded,
      child: sessionsOnDay.isEmpty
          ? Container(
              padding: const EdgeInsets.all(OrbitSpacing.xl),
              alignment: Alignment.center,
              child: Text('No operational sessions scheduled on September $day, 2026.', style: const TextStyle(color: OrbitColors.textSecondary)),
            )
          : Column(
              children: sessionsOnDay.map((session) {
                final isViva = session.sessionType.toLowerCase().contains('viva');
                return Container(
                  margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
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
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Launching Google Meet link: https://meet.google.com/oum-${session.id.toLowerCase()}'),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            },
                            icon: const Icon(Icons.video_call_rounded, size: 16, color: OrbitColors.blueHorizon),
                            label: const Text('Join Meet', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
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
                );
              }).toList(),
            ),
    );
  }

  // ===========================================================================
  // TAB 2: UPCOMING CHRONOLOGICAL SESSIONS
  // ===========================================================================

  Widget _buildUpcomingTab(BuildContext context) {
    final sessions = _dashboardRepo.getUpcomingSessions();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OrbitCard(
            title: 'Forthcoming Operational Sessions & Milestones',
            subtitle: 'Chronological agenda of upcoming Proposal Defence and Viva Voce examinations',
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
}
