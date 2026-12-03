import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../view_models/applications_view_model.dart';

/// Centralized Assessor Monitoring & Operations View for OUMGC Admin.
/// Tracks proposed assessors, communication readiness, overdue assessments, and rescheduling requests.
class AssessorMonitoringView extends StatefulWidget {
  const AssessorMonitoringView({
    super.key,
    required this.viewModel,
    this.onNavigateBack,
    this.onNavigateToRoute,
  });

  final ApplicationsViewModel viewModel;
  final VoidCallback? onNavigateBack;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<AssessorMonitoringView> createState() => _AssessorMonitoringViewState();
}

class _AssessorMonitoringViewState extends State<AssessorMonitoringView> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final List<Map<String, dynamic>> _assessors = [
    {
      'id': 'ASSR-001',
      'name': 'Prof. Dr. Mazlan bin Hashim',
      'institution': 'Universiti Teknologi Malaysia (UTM)',
      'role': 'External Assessor (Proposal Defence)',
      'faculty': 'Faculty of Computing and Analytics (FCA)',
      'candidate': 'Harun bin Mat (CAND-8822)',
      'status': 'Awaiting Availability Confirmation (Readiness Check)',
      'statusVariant': OrbitBadgeVariant.warning,
      'dueDate': '25 Sep 2026',
      'isOverdue': false,
      'hasRescheduleRequest': false,
    },
    {
      'id': 'ASSR-002',
      'name': 'Prof. Dr. Wan Azlan bin Wan Ismail',
      'institution': 'Universiti Malaya (UM)',
      'role': 'External Assessor (Proposal Defence)',
      'faculty': 'Faculty of Computing and Analytics (FCA)',
      'candidate': 'Nurul Ain binti Hassan (CAND-8837)',
      'status': 'Availability Confirmed',
      'statusVariant': OrbitBadgeVariant.success,
      'dueDate': '28 Sep 2026',
      'isOverdue': false,
      'hasRescheduleRequest': false,
    },
    {
      'id': 'ASSR-003',
      'name': 'Prof. Dr. Kenneth Tan',
      'institution': 'Universiti Malaya (UM)',
      'role': 'External Assessor (Proposal Defence)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'candidate': 'Sazrin bin Mohd (CGS-2026-PROP)',
      'status': 'Appointment Approved by PGC',
      'statusVariant': OrbitBadgeVariant.primary,
      'dueDate': '15 Oct 2026',
      'isOverdue': false,
      'hasRescheduleRequest': false,
    },
    {
      'id': 'ASSR-004',
      'name': 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
      'institution': 'International Islamic University Malaysia (IIUM)',
      'role': 'External Assessor (Proposal Defence)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'candidate': 'Sazrin bin Mohd (CGS-2026-PROP)',
      'status': 'Rescheduling Requested',
      'statusVariant': OrbitBadgeVariant.violet,
      'dueDate': '18 Oct 2026',
      'isOverdue': false,
      'hasRescheduleRequest': true,
      'rescheduleReason': 'International conference schedule clash; requesting 5-day postponement.',
    },
    {
      'id': 'ASSR-005',
      'name': 'Dr. Salimah binti Omar',
      'institution': 'Open University Malaysia',
      'role': 'Internal Assessor (OUM)',
      'faculty': 'Faculty of Computing and Analytics (FCA)',
      'candidate': 'Nurul Ain binti Hassan (CAND-8837)',
      'status': 'Overdue Assessment Report',
      'statusVariant': OrbitBadgeVariant.critical,
      'dueDate': '10 Sep 2026',
      'isOverdue': true,
      'hasRescheduleRequest': false,
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
            color: Colors.white,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.assignment_turned_in_rounded, size: 26, color: OrbitColors.blueHorizon),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Assessor Monitoring & Operations (Proposal Defence)',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Manage external and internal assessor readiness checks, communication status, rescheduling requests, and deadline tracking.',
                        style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Tabs
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor: OrbitColors.blueHorizon,
              unselectedLabelColor: const Color(0xFF64748B),
              indicatorColor: OrbitColors.blueHorizon,
              tabs: const [
                Tab(text: 'All Assessors'),
                Tab(text: 'Readiness & Availability'),
                Tab(text: 'Rescheduling Requests'),
                Tab(text: 'Overdue Assessments'),
              ],
            ),
          ),

          const Divider(height: 1),

          // Tab views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildAssessorTable(_assessors),
                _buildAssessorTable(_assessors.where((a) => a['status'].toString().contains('Availability') || a['status'].toString().contains('Readiness')).toList()),
                _buildAssessorTable(_assessors.where((a) => a['hasRescheduleRequest'] == true).toList()),
                _buildAssessorTable(_assessors.where((a) => a['isOverdue'] == true).toList()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssessorTable(List<Map<String, dynamic>> items) {
    if (items.isEmpty) {
      return const Center(child: Text('No assessor records found for this category.', style: TextStyle(color: Color(0xFF64748B))));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFCBD5E1)),
        ),
        child: Table(
          columnWidths: const {
            0: FlexColumnWidth(1.8),
            1: FlexColumnWidth(1.8),
            2: FlexColumnWidth(1.5),
            3: FlexColumnWidth(1.8),
            4: FlexColumnWidth(1.2),
            5: FlexColumnWidth(1.5),
          },
          children: [
            const TableRow(
              decoration: BoxDecoration(color: Color(0xFFF8FAFC)),
              children: [
                Padding(padding: EdgeInsets.all(12), child: Text('Assessor Name & Institution', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                Padding(padding: EdgeInsets.all(12), child: Text('Candidate & Programme', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                Padding(padding: EdgeInsets.all(12), child: Text('Faculty & Role', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                Padding(padding: EdgeInsets.all(12), child: Text('Operational Status', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                Padding(padding: EdgeInsets.all(12), child: Text('Deadline', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                Padding(padding: EdgeInsets.all(12), child: Text('Administrator Action', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
              ],
            ),
            ...items.map((item) => TableRow(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                          Text(item['institution'], style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                        ],
                      ),
                    ),
                    Padding(padding: const EdgeInsets.all(12), child: Text(item['candidate'], style: const TextStyle(fontSize: 12))),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item['role'], style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                          Text(item['faculty'].toString().split('(').last.replaceAll(')', ''), style: const TextStyle(fontSize: 11, color: Color(0xFF0F766E))),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: OrbitBadge(label: item['status'], variant: item['statusVariant']),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        item['dueDate'],
                        style: TextStyle(
                          fontSize: 12,
                          color: item['isOverdue'] ? const Color(0xFFDC2626) : Colors.black87,
                          fontWeight: item['isOverdue'] ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: OrbitColors.blueHorizon,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Availability confirmation notice sent to ${item['name']}.'),
                                  backgroundColor: OrbitColors.blueHorizon,
                                ),
                              );
                            },
                            child: const Text('Send Notice', style: TextStyle(fontSize: 11)),
                          ),
                          if (item['hasRescheduleRequest'] == true)
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF16A34A),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                visualDensity: VisualDensity.compact,
                              ),
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Rescheduling request for ${item['name']} has been approved.'),
                                    backgroundColor: OrbitColors.success,
                                  ),
                                );
                              },
                              child: const Text('Approve Reschedule', style: TextStyle(fontSize: 11)),
                            ),
                        ],
                      ),
                    ),
                  ],
                )),
          ],
        ),
      ),
    );
  }
}
