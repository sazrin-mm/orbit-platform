import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../view_models/applications_view_model.dart';

/// Administrative Proposal Defence Operations Command Centre for OUMGC Manager/Officers.
/// Tracks upcoming sessions, quorum status, chairperson assignments, panel reports, and automated reminders.
class ProposalDefenceOperationsView extends StatefulWidget {
  const ProposalDefenceOperationsView({
    super.key,
    required this.viewModel,
    this.onNavigateBack,
    this.onNavigateToRoute,
  });

  final ApplicationsViewModel viewModel;
  final VoidCallback? onNavigateBack;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<ProposalDefenceOperationsView> createState() => _ProposalDefenceOperationsViewState();
}

class _ProposalDefenceOperationsViewState extends State<ProposalDefenceOperationsView> {
  String _facultyFilter = 'All';
  String _yearFilter = '2026';

  final List<Map<String, dynamic>> _sessions = [
    {
      'id': 'PD-2026-081',
      'candidate': 'Sazrin bin Mohd',
      'candidateId': 'CGS-2026-PROP',
      'programme': 'Doctor of Business Administration (DBA)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'sessionDate': '24 Oct 2026',
      'sessionTime': '10:00 AM - 12:00 PM',
      'venue': 'OUMGC Main Meeting Room / Google Meet Sync',
      'chairperson': 'Prof. Dr. Ahmad Zaidi (Appointed & Confirmed)',
      'isChairpersonAppointed': true,
      'quorumStatus': 'Quorum Complete (3/3)',
      'isQuorumComplete': true,
      'assessors': [
        {'name': 'Dr. Zaidah binti Harun', 'role': 'Internal Assessor', 'reportStatus': 'Report Received', 'isDone': true},
        {'name': 'Prof. Dr. Kenneth Tan', 'role': 'External Assessor', 'reportStatus': 'Report Received', 'isDone': true},
        {'name': 'Assoc. Prof. Dr. Zabeda', 'role': 'External Assessor', 'reportStatus': 'Pending (Due: 18 Oct)', 'isDone': false},
      ],
      'status': 'Ready for Session',
      'statusVariant': OrbitBadgeVariant.success,
    },
    {
      'id': 'PD-2026-082',
      'candidate': 'Mariam binti Abdul Rahman',
      'candidateId': 'CGS-2024-5519',
      'programme': 'Doctor of Nursing (DN)',
      'faculty': 'Faculty of Technology & Applied Sciences (FTAS)',
      'sessionDate': '28 Oct 2026',
      'sessionTime': '02:30 PM - 04:30 PM',
      'venue': 'Google Meet (Online Session)',
      'chairperson': 'Pending Chairperson Appointment',
      'isChairpersonAppointed': false,
      'quorumStatus': 'Incomplete Quorum (1/2)',
      'isQuorumComplete': false,
      'assessors': [
        {'name': 'Dr. Noraini binti Yusof', 'role': 'Internal Assessor', 'reportStatus': 'Pending Report', 'isDone': false},
      ],
      'status': 'Action Required',
      'statusVariant': OrbitBadgeVariant.warning,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.assignment_outlined, size: 30, color: OrbitColors.blueHorizon),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Proposal Defence Operations Centre (PGR12-1 Sessions)',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Monitor presentation schedules, quorum completeness, session chairperson appointments, and assessor report submissions.',
                          style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Filter Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Row(
                children: [
                  DropdownButton<String>(
                    value: _facultyFilter,
                    items: const [
                      DropdownMenuItem(value: 'All', child: Text('All Faculties')),
                      DropdownMenuItem(value: 'FBM', child: Text('FBM')),
                      DropdownMenuItem(value: 'FoE', child: Text('FoE')),
                      DropdownMenuItem(value: 'FTAS', child: Text('FTAS')),
                      DropdownMenuItem(value: 'FCA', child: Text('FCA')),
                      DropdownMenuItem(value: 'FSSH', child: Text('FSSH')),
                    ],
                    onChanged: (v) => setState(() => _facultyFilter = v ?? 'All'),
                  ),
                  const SizedBox(width: 16),
                  DropdownButton<String>(
                    value: _yearFilter,
                    items: const [
                      DropdownMenuItem(value: '2026', child: Text('Year 2026')),
                      DropdownMenuItem(value: '2025', child: Text('Year 2025')),
                    ],
                    onChanged: (v) => setState(() => _yearFilter = v ?? '2026'),
                  ),
                  const Spacer(),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.blueHorizon,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Scheduled reminders dispatched to all assessor panels for upcoming sessions.'),
                          backgroundColor: OrbitColors.blueHorizon,
                        ),
                      );
                    },
                    icon: const Icon(Icons.notifications_active_outlined, size: 16),
                    label: const Text('Send Bulk Reminders'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Sessions List
            ..._sessions.map((s) => Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(s['id'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF64748B))),
                            const SizedBox(width: 8),
                            Text(s['candidate'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0F2A4A))),
                            const SizedBox(width: 8),
                            Text('(${s['candidateId']})', style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                            const Spacer(),
                            OrbitBadge(label: s['status'], variant: s['statusVariant']),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text('${s['programme']} • ${s['faculty']}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: OrbitColors.blueHorizon)),
                        const Divider(height: 20),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildInfoRow(Icons.calendar_today_rounded, 'Date & Time: ', '${s['sessionDate']}, ${s['sessionTime']}'),
                                  const SizedBox(height: 6),
                                  _buildInfoRow(Icons.place_outlined, 'Venue / Mode: ', s['venue']),
                                  const SizedBox(height: 6),
                                  _buildInfoRow(
                                    Icons.person_pin_rounded,
                                    'Session Chairperson: ',
                                    s['chairperson'],
                                    isWarning: !s['isChairpersonAppointed'],
                                  ),
                                  const SizedBox(height: 6),
                                  _buildInfoRow(
                                    Icons.group_outlined,
                                    'Quorum Status: ',
                                    s['quorumStatus'],
                                    isWarning: !s['isQuorumComplete'],
                                  ),
                                ],
                              ),
                            ),
                            const VerticalDivider(width: 24),
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Assessor Panel Report Status:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                                  const SizedBox(height: 6),
                                  ...(s['assessors'] as List).map((assr) => Padding(
                                        padding: const EdgeInsets.only(bottom: 4),
                                        child: Row(
                                          children: [
                                            Icon(
                                              assr['isDone'] ? Icons.check_circle_rounded : Icons.pending_actions_rounded,
                                              size: 15,
                                              color: assr['isDone'] ? const Color(0xFF16A34A) : const Color(0xFFD97706),
                                            ),
                                            const SizedBox(width: 6),
                                            Text('${assr['name']} (${assr['role']}): ', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                            Text(assr['reportStatus'], style: TextStyle(fontSize: 12, color: assr['isDone'] ? const Color(0xFF16A34A) : const Color(0xFFD97706))),
                                          ],
                                        ),
                                      )),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Session reminder and Google Meet link dispatched to candidate & panel ${s['candidate']}.'),
                                    backgroundColor: OrbitColors.blueHorizon,
                                  ),
                                );
                              },
                              icon: const Icon(Icons.send_rounded, size: 14),
                              label: const Text('Send Session Reminder'),
                            ),
                            if (!s['isChairpersonAppointed']) ...[
                              const SizedBox(width: 8),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0F766E),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Session Chairperson appointment updated for ${s['candidate']}.'),
                                      backgroundColor: OrbitColors.success,
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.person_add_alt_1_rounded, size: 14),
                                label: const Text('Appoint Chairperson'),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, {bool isWarning = false}) {
    return Row(
      children: [
        Icon(icon, size: 16, color: isWarning ? const Color(0xFFDC2626) : const Color(0xFF64748B)),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: isWarning ? FontWeight.bold : FontWeight.normal,
              color: isWarning ? const Color(0xFFDC2626) : Colors.black87,
            ),
          ),
        ),
      ],
    );
  }
}
