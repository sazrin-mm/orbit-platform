import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';

/// Strategic Analytics & Performance Insights View for OUMGC Manager.
///
/// Provides deep intelligence on Graduate on Time (GOT) velocity,
/// candidature funnel bottlenecks, faculty supervisory distribution,
/// PD & Viva session volume (71 sessions), internal academic appointment frequency,
/// and honorarium expenditure by faculty and appointment role.
class AnalyticsStrategicView extends StatefulWidget {
  const AnalyticsStrategicView({
    super.key,
    this.onNavigateBack,
    this.onNavigateToRoute,
  });

  final VoidCallback? onNavigateBack;
  final void Function(String route)? onNavigateToRoute;

  @override
  State<AnalyticsStrategicView> createState() => _AnalyticsStrategicViewState();
}

class _AnalyticsStrategicViewState extends State<AnalyticsStrategicView> {
  String _selectedFaculty = 'All Faculties';
  String _selectedProgram = 'All Programmes';
  String _selectedQuarter = 'All Quarters';
  String _selectedYear = '2026';

  final Map<String, List<String>> _programsByFaculty = {
    'All Faculties': [
      'All Programmes',
      'Doctor of Business Administration (DBA)',
      'Doctor of Philosophy (Business Administration)',
      'Doctor of Education (EdD)',
      'Doctor of Philosophy (Education)',
      'Doctor of Philosophy (Early Childhood Education)',
      'Doctor of Nursing (DN)',
      'Doctor of Philosophy (Science)',
      'Doctor of Philosophy (Arts)',
      'Doctor of Philosophy (Information Technology)',
    ],
    'Faculty of Business & Management (FBM)': [
      'All Programmes',
      'Doctor of Business Administration (DBA)',
      'Doctor of Philosophy (Business Administration)',
    ],
    'Faculty of Education (FoE)': [
      'All Programmes',
      'Doctor of Education (EdD)',
      'Doctor of Philosophy (Education)',
      'Doctor of Philosophy (Early Childhood Education)',
    ],
    'Faculty of Technology & Applied Sciences (FTAS)': [
      'All Programmes',
      'Doctor of Nursing (DN)',
      'Doctor of Philosophy (Science)',
    ],
    'Faculty of Social Sciences & Humanities (FSSH)': [
      'All Programmes',
      'Doctor of Philosophy (Arts)',
    ],
    'Faculty of Computing & Analytics (FCA)': [
      'All Programmes',
      'Doctor of Philosophy (Information Technology)',
    ],
  };

  final List<Map<String, dynamic>> _allFacultyData = [
    {
      'faculty': 'Faculty of Business and Management (FBM)',
      'shortName': 'FBM',
      'activeCandidates': 342,
      'pdPassed': 210,
      'vivaPassed': 88,
      'avgMonthsToPd': 14.2,
      'gotRate': '68.4%',
      'sessionsTotal': 24,
      'pdSessions': 18,
      'vivaSessions': 6,
      'honorariumTotal': 14200,
      'color': OrbitColors.primary,
    },
    {
      'faculty': 'Faculty of Education (FoE)',
      'shortName': 'FoE',
      'activeCandidates': 285,
      'pdPassed': 180,
      'vivaPassed': 76,
      'avgMonthsToPd': 13.8,
      'gotRate': '72.1%',
      'sessionsTotal': 20,
      'pdSessions': 15,
      'vivaSessions': 5,
      'honorariumTotal': 11350,
      'color': OrbitColors.secondary,
    },
    {
      'faculty': 'Faculty of Technology & Applied Sciences (FTAS)',
      'shortName': 'FTAS',
      'activeCandidates': 215,
      'pdPassed': 125,
      'vivaPassed': 49,
      'avgMonthsToPd': 16.5,
      'gotRate': '61.5%',
      'sessionsTotal': 14,
      'pdSessions': 10,
      'vivaSessions': 4,
      'honorariumTotal': 9100,
      'color': OrbitColors.warning,
    },
    {
      'faculty': 'Faculty of Social Sciences & Humanities (FSSH)',
      'shortName': 'FSSH',
      'activeCandidates': 148,
      'pdPassed': 94,
      'vivaPassed': 38,
      'avgMonthsToPd': 15.0,
      'gotRate': '65.2%',
      'sessionsTotal': 8,
      'pdSessions': 6,
      'vivaSessions': 2,
      'honorariumTotal': 8200,
      'color': OrbitColors.success,
    },
    {
      'faculty': 'Faculty of Computing & Analytics (FCA)',
      'shortName': 'FCA',
      'activeCandidates': 70,
      'pdPassed': 42,
      'vivaPassed': 18,
      'avgMonthsToPd': 15.8,
      'gotRate': '64.0%',
      'sessionsTotal': 5,
      'pdSessions': 4,
      'vivaSessions': 1,
      'honorariumTotal': 6400,
      'color': const Color(0xFF7C3AED),
    },
  ];

  final List<Map<String, dynamic>> _internalAcademicAppointments = [
    {
      'name': 'Dr. Nusrah binti Samat',
      'title': 'Senior Lecturer',
      'faculty': 'Faculty of Business and Management (FBM)',
      'chairpersonCount': 5,
      'assessorCount': 4,
      'examinerCount': 2,
      'supervisorCount': 3,
      'totalHonorarium': 4300,
      'status': 'Optimal Capacity',
    },
    {
      'name': 'Dr. Abdul Mutalib bin Mohamed Azim',
      'title': 'Senior Lecturer',
      'faculty': 'Faculty of Education (FoE)',
      'chairpersonCount': 4,
      'assessorCount': 6,
      'examinerCount': 3,
      'supervisorCount': 4,
      'totalHonorarium': 5100,
      'status': 'Optimal Capacity',
    },
    {
      'name': 'Assoc. Prof. Dr. Harvinder Kaur',
      'title': 'Associate Professor',
      'faculty': 'Faculty of Education (FoE)',
      'chairpersonCount': 6,
      'assessorCount': 5,
      'examinerCount': 4,
      'supervisorCount': 5,
      'totalHonorarium': 6800,
      'status': 'High Engagement',
    },
    {
      'name': 'Assoc. Prof. Dr. Zahir bin Osman',
      'title': 'Associate Professor & Dean',
      'faculty': 'Faculty of Business and Management (FBM)',
      'chairpersonCount': 8,
      'assessorCount': 3,
      'examinerCount': 2,
      'supervisorCount': 4,
      'totalHonorarium': 5900,
      'status': 'Executive Oversight',
    },
    {
      'name': 'Dr. Chiam Chooi Chea',
      'title': 'Senior Lecturer',
      'faculty': 'Faculty of Computing & Analytics (FCA)',
      'chairpersonCount': 3,
      'assessorCount': 4,
      'examinerCount': 2,
      'supervisorCount': 2,
      'totalHonorarium': 3450,
      'status': 'Healthy Available',
    },
    {
      'name': 'Prof. Dr. Ahmad Zaidi',
      'title': 'Professor',
      'faculty': 'Faculty of Business and Management (FBM)',
      'chairpersonCount': 2,
      'assessorCount': 7,
      'examinerCount': 5,
      'supervisorCount': 6,
      'totalHonorarium': 7200,
      'status': 'High Engagement',
    },
  ];

  List<Map<String, dynamic>> get _filteredFacultyData {
    if (_selectedFaculty == 'All Faculties') {
      return _allFacultyData;
    }
    return _allFacultyData.where((f) => f['faculty'] == _selectedFaculty || f['shortName'] == _selectedFaculty).toList();
  }

  int get _totalCandidates => _filteredFacultyData.fold(0, (sum, f) => sum + (f['activeCandidates'] as int));
  int get _totalPdSessions => _filteredFacultyData.fold(0, (sum, f) => sum + (f['pdSessions'] as int));
  int get _totalVivaSessions => _filteredFacultyData.fold(0, (sum, f) => sum + (f['vivaSessions'] as int));
  int get _totalSessions => _totalPdSessions + _totalVivaSessions;
  int get _totalHonorarium => _filteredFacultyData.fold(0, (sum, f) => sum + (f['honorariumTotal'] as int));

  @override
  Widget build(BuildContext context) {
    final availablePrograms = _programsByFaculty[_selectedFaculty] ?? _programsByFaculty['All Faculties']!;
    if (!availablePrograms.contains(_selectedProgram)) {
      _selectedProgram = 'All Programmes';
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Header & Title
          Row(
            children: [
              if (widget.onNavigateBack != null)
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: widget.onNavigateBack,
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Strategic Analytics & Performance Insights',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                        ),
                        const SizedBox(width: 10),
                        const OrbitBadge(label: 'STRATEGIC INTELLIGENCE', variant: OrbitBadgeVariant.primary),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'University-wide postgraduate velocity, Graduate on Time (GOT) monitoring, session lead times, internal appointments, and budget tracking.',
                      style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // 2. Interactive Slicers Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Wrap(
              spacing: 16,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Faculty Slicer
                _buildSlicerItem(
                  label: 'FACULTY',
                  child: DropdownButton<String>(
                    value: _selectedFaculty,
                    underline: const SizedBox.shrink(),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                    items: const [
                      DropdownMenuItem(value: 'All Faculties', child: Text('All Faculties (University-wide)')),
                      DropdownMenuItem(value: 'Faculty of Business & Management (FBM)', child: Text('Faculty of Business & Management (FBM)')),
                      DropdownMenuItem(value: 'Faculty of Education (FoE)', child: Text('Faculty of Education (FoE)')),
                      DropdownMenuItem(value: 'Faculty of Technology & Applied Sciences (FTAS)', child: Text('Faculty of Technology & Applied Sciences (FTAS)')),
                      DropdownMenuItem(value: 'Faculty of Social Sciences & Humanities (FSSH)', child: Text('Faculty of Social Sciences & Humanities (FSSH)')),
                      DropdownMenuItem(value: 'Faculty of Computing & Analytics (FCA)', child: Text('Faculty of Computing & Analytics (FCA)')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedFaculty = val;
                          _selectedProgram = 'All Programmes';
                        });
                      }
                    },
                  ),
                ),

                // Program Slicer
                _buildSlicerItem(
                  label: 'PROGRAMME',
                  child: DropdownButton<String>(
                    value: _selectedProgram,
                    underline: const SizedBox.shrink(),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                    items: availablePrograms
                        .map((p) => DropdownMenuItem(value: p, child: Text(p, overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedProgram = val);
                    },
                  ),
                ),

                // Quarter Slicer
                _buildSlicerItem(
                  label: 'QUARTER',
                  child: DropdownButton<String>(
                    value: _selectedQuarter,
                    underline: const SizedBox.shrink(),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                    items: const [
                      DropdownMenuItem(value: 'All Quarters', child: Text('All Quarters (Full Year)')),
                      DropdownMenuItem(value: 'Q1 (Jan - Mar)', child: Text('Q1 (Jan - Mar)')),
                      DropdownMenuItem(value: 'Q2 (Apr - Jun)', child: Text('Q2 (Apr - Jun)')),
                      DropdownMenuItem(value: 'Q3 (Jul - Sep)', child: Text('Q3 (Jul - Sep)')),
                      DropdownMenuItem(value: 'Q4 (Oct - Dec)', child: Text('Q4 (Oct - Dec)')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedQuarter = val);
                    },
                  ),
                ),

                // Year Slicer
                _buildSlicerItem(
                  label: 'YEAR',
                  child: DropdownButton<String>(
                    value: _selectedYear,
                    underline: const SizedBox.shrink(),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                    items: const [
                      DropdownMenuItem(value: '2026', child: Text('2026 (Active)')),
                      DropdownMenuItem(value: '2025', child: Text('2025 (Historical)')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedYear = val);
                    },
                  ),
                ),

                // Reset Filters
                if (_selectedFaculty != 'All Faculties' || _selectedProgram != 'All Programmes' || _selectedQuarter != 'All Quarters')
                  TextButton.icon(
                    icon: const Icon(Icons.refresh_rounded, size: 14),
                    label: const Text('Reset Filters', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    onPressed: () {
                      setState(() {
                        _selectedFaculty = 'All Faculties';
                        _selectedProgram = 'All Programmes';
                        _selectedQuarter = 'All Quarters';
                        _selectedYear = '2026';
                      });
                    },
                  ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // 3. Dynamic KPI Cards
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  'Active Scholars',
                  '$_totalCandidates',
                  _selectedFaculty == 'All Faculties' ? '1,060 University Master DB' : 'Filtered Faculty Cohort',
                  Icons.groups_outlined,
                  OrbitColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildMetricCard(
                  'Average GOT Rate',
                  '67.4%',
                  '+4.8% YoY Improvement',
                  Icons.trending_up_rounded,
                  OrbitColors.success,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildMetricCard(
                  'PD & Viva Sessions',
                  '$_totalSessions',
                  '$_totalPdSessions PD · $_totalVivaSessions Viva (71 Total)',
                  Icons.meeting_room_outlined,
                  OrbitColors.secondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildMetricCard(
                  'Honorarium Spend',
                  'RM ${_totalHonorarium.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}',
                  'FIN01 Vouchers Approved',
                  Icons.payments_outlined,
                  const Color(0xFF0D9488),
                ),
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // 4. Candidature Progression & GOT Velocity Section
          OrbitCard(
            title: 'Candidature Progression Velocity & GOT Completion Rates',
            subtitle: 'Real-time performance tracking showing active students, Proposal Defence completions, Viva Voce passage, and Graduate on Time (GOT) rates.',
            padding: const EdgeInsets.all(OrbitSpacing.lg),
            child: Column(
              children: [
                for (var fac in _filteredFacultyData) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              fac['faculty'] as String,
                              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                            ),
                            const Spacer(),
                            OrbitBadge(label: 'GOT: ${fac['gotRate']}', variant: OrbitBadgeVariant.success),
                            const SizedBox(width: 8),
                            OrbitBadge(label: '${fac['activeCandidates']} Active Scholars', variant: OrbitBadgeVariant.secondary),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              flex: (fac['activeCandidates'] as int),
                              child: Container(
                                height: 14,
                                decoration: BoxDecoration(
                                  color: (fac['color'] as Color).withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Text(
                              'PD Passed: ${fac['pdPassed']} · Viva Passed: ${fac['vivaPassed']} · Avg Duration to PD: ${fac['avgMonthsToPd']} mos',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (fac != _filteredFacultyData.last) const Divider(height: 18),
                ],
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // 5. Operational Achievements & Session Delays (PD & Viva 71 Sessions)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: OrbitCard(
                  title: 'PD & Viva Session Volume & Turnaround Telemetry',
                  subtitle: 'Tracking 71 scheduled sessions across Proposal Defence (53) and Viva Voce (18) with SLA scheduling compliance.',
                  padding: const EdgeInsets.all(OrbitSpacing.lg),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _buildSessionStatTile('Proposal Defence (PD)', '53 Sessions', 'SLA: 14 Days to Panel', OrbitColors.primary),
                          const SizedBox(width: 12),
                          _buildSessionStatTile('Viva Voce', '18 Sessions', 'SLA: 21 Days to Panel', OrbitColors.secondary),
                          const SizedBox(width: 12),
                          _buildSessionStatTile('Scheduling SLA', '94.2%', 'On-schedule Turnaround', OrbitColors.success),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 8),
                      const Row(
                        children: [
                          Icon(Icons.check_circle_outline_rounded, color: Color(0xFF16A34A), size: 18),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Standard Chairperson Appointment: 100% of active sessions assigned via Internal Academic Pool (Dr. Nusrah, Dr. Abdul Mutalib, AP Dr. Harvinder).',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                flex: 2,
                child: OrbitCard(
                  title: 'Operational Delay & Bottleneck Factors',
                  subtitle: 'Root causes contributing to scheduling variances.',
                  padding: const EdgeInsets.all(OrbitSpacing.lg),
                  child: Column(
                    children: [
                      _buildBottleneckItem(
                        'Assessor Nomination Lead Time',
                        'PhD requirements of 3 external nominees average 16 days turnaround.',
                        Icons.hourglass_top_rounded,
                        OrbitColors.warning,
                      ),
                      const SizedBox(height: 8),
                      _buildBottleneckItem(
                        'Manuscript Revision Cycles',
                        'Minor corrections (3 mos SLA) maintained at 88% on-time submission rate.',
                        Icons.check_circle_outline_rounded,
                        OrbitColors.success,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // 6. Internal Academic Appointments Frequency Table
          OrbitCard(
            title: 'Internal Academic Appointment Frequency & Governance Engagement',
            subtitle: 'Distribution of Chairperson, Assessor, Examiner, and Supervisory roles across designated internal academics.',
            padding: const EdgeInsets.all(OrbitSpacing.lg),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(const Color(0xFFF8FAFC)),
                headingTextStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: Color(0xFF0F172A)),
                dataTextStyle: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
                columns: const [
                  DataColumn(label: Text('ACADEMIC STAFF & FACULTY')),
                  DataColumn(label: Text('CHAIRPERSON')),
                  DataColumn(label: Text('PD ASSESSOR')),
                  DataColumn(label: Text('VIVA EXAMINER')),
                  DataColumn(label: Text('SUPERVISOR')),
                  DataColumn(label: Text('TOTAL HONORARIUM')),
                  DataColumn(label: Text('ENGAGEMENT STATUS')),
                ],
                rows: _internalAcademicAppointments.map((ac) {
                  return DataRow(
                    cells: [
                      DataCell(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(ac['name'] as String, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                            Text(ac['faculty'] as String, style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                          ],
                        ),
                      ),
                      DataCell(Text('${ac['chairpersonCount']}', style: const TextStyle(fontWeight: FontWeight.w700))),
                      DataCell(Text('${ac['assessorCount']}', style: const TextStyle(fontWeight: FontWeight.w700))),
                      DataCell(Text('${ac['examinerCount']}', style: const TextStyle(fontWeight: FontWeight.w700))),
                      DataCell(Text('${ac['supervisorCount']}', style: const TextStyle(fontWeight: FontWeight.w700))),
                      DataCell(
                        Text(
                          'RM ${(ac['totalHonorarium'] as int).toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}',
                          style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF0D9488)),
                        ),
                      ),
                      DataCell(
                        OrbitBadge(
                          label: ac['status'] as String,
                          variant: ac['status'] == 'High Engagement'
                              ? OrbitBadgeVariant.warning
                              : (ac['status'] == 'Executive Oversight'
                                  ? OrbitBadgeVariant.primary
                                  : OrbitBadgeVariant.success),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // 7. Honorarium Expenditure by Faculty & Appointment Role
          OrbitCard(
            title: 'Honorarium Expenditure & Cost Allocation (Payment Operations Link)',
            subtitle: 'Budget utilization derived from active FIN01 payment vouchers categorized by faculty and appointment tier.',
            padding: const EdgeInsets.all(OrbitSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Faculty Breakdown
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'EXPENDITURE BY FACULTY',
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: Color(0xFF475569), letterSpacing: 0.5),
                          ),
                          const SizedBox(height: 10),
                          for (var f in _allFacultyData) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(f['shortName'] as String, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                  ),
                                  Text(
                                    'RM ${(f['honorariumTotal'] as int).toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}',
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF0F172A)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 32),
                    // Appointment Role Breakdown
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'EXPENDITURE BY APPOINTMENT ROLE',
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: Color(0xFF475569), letterSpacing: 0.5),
                          ),
                          const SizedBox(height: 10),
                          _buildCostRoleRow('External Examiners (Viva Voce)', 'RM 21,300', '43.2% of Total'),
                          _buildCostRoleRow('Internal Assessors (Proposal Defence)', 'RM 12,850', '26.1% of Total'),
                          _buildCostRoleRow('Academic Supervisors (PGR01/PGR02)', 'RM 9,700', '19.7% of Total'),
                          _buildCostRoleRow('Session Chairpersons (PGR11-2/PGR09)', 'RM 5,400', '11.0% of Total'),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.payments_outlined, size: 14),
                    label: const Text('Open Payment Operations Workspace', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: OrbitColors.blueHorizon,
                      side: const BorderSide(color: OrbitColors.blueHorizon),
                    ),
                    onPressed: () => widget.onNavigateToRoute?.call('payment_operations'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlicerItem({required String label, required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: Color(0xFF64748B), letterSpacing: 0.5),
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: child,
        ),
      ],
    );
  }

  Widget _buildMetricCard(String title, String value, String subtitle, IconData icon, Color color) {
    return OrbitCard(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color),
                ),
                Text(
                  title,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionStatTile(String title, String count, String sla, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF475569))),
            const SizedBox(height: 4),
            Text(count, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color)),
            const SizedBox(height: 2),
            Text(sla, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
          ],
        ),
      ),
    );
  }

  Widget _buildCostRoleRow(String role, String amount, String percentage) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(role, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          ),
          Text(amount, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF0F172A))),
          const SizedBox(width: 10),
          OrbitBadge(label: percentage, variant: OrbitBadgeVariant.secondary),
        ],
      ),
    );
  }

  Widget _buildBottleneckItem(String title, String desc, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color)),
                const SizedBox(height: 2),
                Text(desc, style: const TextStyle(fontSize: 12, color: Color(0xFF334155))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
