import 'package:flutter/material.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../view_models/applications_view_model.dart';

/// Centralized Examiner Monitoring & Operations View for Viva Voce Examinations.
/// Tracks Viva Voce internal & external examiners, preliminary report submissions, and rescheduling.
class ExaminerMonitoringView extends StatefulWidget {
  const ExaminerMonitoringView({
    super.key,
    required this.viewModel,
    this.onNavigateBack,
    this.onNavigateToRoute,
  });

  final ApplicationsViewModel viewModel;
  final VoidCallback? onNavigateBack;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<ExaminerMonitoringView> createState() => _ExaminerMonitoringViewState();
}

class _ExaminerMonitoringViewState extends State<ExaminerMonitoringView> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final List<Map<String, dynamic>> _examiners = [
    {
      'id': 'EXAM-001',
      'name': 'Prof. Dr. David Wong',
      'institution': 'Open University Malaysia',
      'role': 'Internal Examiner (Viva Voce)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'candidate': 'CHAN KONG LOONG @ CHAN MATHIVANAN (CGS04687429)',
      'thesis': 'Dynamic Capabilities and Business Model Innovation in Malaysian SMEs',
      'status': 'Preliminary Report Received',
      'statusVariant': OrbitBadgeVariant.success,
      'dueDate': '20 Sep 2026',
      'isOverdue': false,
    },
    {
      'id': 'EXAM-002',
      'name': 'Prof. Dr. Mazlan bin Hashim',
      'institution': 'Universiti Teknologi Malaysia (UTM)',
      'role': 'External Examiner (Viva Voce)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'candidate': 'CHAN KONG LOONG @ CHAN MATHIVANAN (CGS04687429)',
      'thesis': 'Dynamic Capabilities and Business Model Innovation in Malaysian SMEs',
      'status': 'Pending Preliminary Report (5 days remaining)',
      'statusVariant': OrbitBadgeVariant.warning,
      'dueDate': '22 Sep 2026',
      'isOverdue': false,
    },
    {
      'id': 'EXAM-003',
      'name': 'Prof. Dr. Hamzah Ibrahim',
      'institution': 'Open University Malaysia',
      'role': 'Internal Examiner (Viva Voce)',
      'faculty': 'Faculty of Education (FoE)',
      'candidate': 'Siti Hajar binti Mansor (CGS-2022-7712)',
      'thesis': 'Cognitive Microlearning Framework in Malaysian TVET',
      'status': 'Appointment Approved by MJPAU',
      'statusVariant': OrbitBadgeVariant.primary,
      'dueDate': '10 Oct 2026',
      'isOverdue': false,
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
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
                    color: const Color(0xFF0F766E).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.gavel_rounded, size: 26, color: Color(0xFF0F766E)),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Viva Voce Examiner Operations & Monitoring',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Track preliminary examiner report submissions, continuity from PD appointment, and Viva Voce logistics.',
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
              labelColor: const Color(0xFF0F766E),
              unselectedLabelColor: const Color(0xFF64748B),
              indicatorColor: const Color(0xFF0F766E),
              tabs: const [
                Tab(text: 'All Viva Examiners'),
                Tab(text: 'Pending Preliminary Reports'),
                Tab(text: 'Reports Received'),
              ],
            ),
          ),

          const Divider(height: 1),

          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildExaminerTable(_examiners),
                _buildExaminerTable(_examiners.where((e) => e['status'].toString().contains('Pending')).toList()),
                _buildExaminerTable(_examiners.where((e) => e['status'].toString().contains('Received')).toList()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExaminerTable(List<Map<String, dynamic>> items) {
    if (items.isEmpty) {
      return const Center(child: Text('No examiner records found for this category.', style: TextStyle(color: Color(0xFF64748B))));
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
            1: FlexColumnWidth(2),
            2: FlexColumnWidth(1.4),
            3: FlexColumnWidth(1.8),
            4: FlexColumnWidth(1.2),
            5: FlexColumnWidth(1.4),
          },
          children: [
            const TableRow(
              decoration: BoxDecoration(color: Color(0xFFF8FAFC)),
              children: [
                Padding(padding: EdgeInsets.all(12), child: Text('Examiner Name & Institution', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                Padding(padding: EdgeInsets.all(12), child: Text('Candidate & Thesis Title', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                Padding(padding: EdgeInsets.all(12), child: Text('Role', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                Padding(padding: EdgeInsets.all(12), child: Text('Preliminary Report Status', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                Padding(padding: EdgeInsets.all(12), child: Text('Deadline', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                Padding(padding: EdgeInsets.all(12), child: Text('Action', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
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
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item['candidate'], style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                          Text(item['thesis'], style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)), maxLines: 2, overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                    Padding(padding: const EdgeInsets.all(12), child: Text(item['role'], style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600))),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: OrbitBadge(label: item['status'], variant: item['statusVariant']),
                    ),
                    Padding(padding: const EdgeInsets.all(12), child: Text(item['dueDate'], style: const TextStyle(fontSize: 12))),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F766E),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Preliminary report reminder sent to ${item['name']}.'),
                              backgroundColor: const Color(0xFF0F766E),
                            ),
                          );
                        },
                        child: const Text('Send Reminder', style: TextStyle(fontSize: 11)),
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
