import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../view_models/applications_view_model.dart';

/// Administrative Viva Voce Operations Command Centre for OUMGC Manager/Officers.
/// Tracks upcoming oral examinations, quorum completeness (Chair, Senate Rep, Internal, External),
/// preliminary examiner report receipts, countdown timers, and examination reminders.
class VivaVoceOperationsView extends StatefulWidget {
  const VivaVoceOperationsView({
    super.key,
    required this.viewModel,
    this.onNavigateBack,
    this.onNavigateToRoute,
  });

  final ApplicationsViewModel viewModel;
  final VoidCallback? onNavigateBack;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<VivaVoceOperationsView> createState() => _VivaVoceOperationsViewState();
}

class _VivaVoceOperationsViewState extends State<VivaVoceOperationsView> {

  final List<Map<String, dynamic>> _vivaSessions = [
    {
      'id': 'VIVA-2026-014',
      'candidate': 'CHAN KONG LOONG @ CHAN MATHIVANAN',
      'candidateId': 'CGS04687429',
      'programme': 'Doctor of Business Administration (DBA)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'thesisTitle': 'Transformational Leadership, Organizational Agility, and Corporate Performance in Malaysian GLCs',
      'vivaDate': '28 Oct 2026',
      'vivaTime': '10:00 AM - 01:00 PM',
      'venue': 'Postgraduate Oral Examination Room / OUM Senate Room',
      'chairperson': 'Prof. Dr. Mansor Fadzil (Confirmed)',
      'senateRep': 'Assoc. Prof. Dr. Ahmad Fadzil',
      'quorumStatus': 'Quorum Complete (4/4 Valid Members)',
      'isQuorumComplete': true,
      'reportsStatus': 'All Preliminary Reports Received',
      'isReportsComplete': true,
      'status': 'Ready for Oral Examination',
      'statusVariant': OrbitBadgeVariant.success,
    },
    {
      'id': 'VIVA-2026-015',
      'candidate': 'Siti Hajar binti Mansor',
      'candidateId': 'CGS-2022-7712',
      'programme': 'PhD in Education',
      'faculty': 'Faculty of Education (FoE)',
      'thesisTitle': 'Development and Evaluation of a Cognitive Microlearning Pedagogical Model for Vocational Institutions',
      'vivaDate': '05 Nov 2026',
      'vivaTime': '02:30 PM - 05:30 PM',
      'venue': 'OUMGC Examination Room / Hybrid Online',
      'chairperson': 'Awaiting Chairperson Confirmation',
      'senateRep': 'Dr. Zuraidah (Confirmed)',
      'quorumStatus': 'Pending Full Quorum Confirmation (3/4)',
      'isQuorumComplete': false,
      'reportsStatus': 'Awaiting 1 External Examiner Report (Due: 25 Oct)',
      'isReportsComplete': false,
      'status': 'Pending Examiner Reports',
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
                      color: const Color(0xFF0F766E).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.gavel_rounded, size: 30, color: Color(0xFF0F766E)),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Viva Voce Operations Centre (PGR12-2 Oral Examinations)',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Monitor Viva Voce logistics, Senate quorum validity, preliminary report receipts, and examination schedule notices.',
                          style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Sessions List
            ..._vivaSessions.map((viva) => Container(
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
                            Text(viva['id'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF64748B))),
                            const SizedBox(width: 8),
                            Text(viva['candidate'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0F2A4A))),
                            const SizedBox(width: 8),
                            Text('(${viva['candidateId']})', style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                            const Spacer(),
                            OrbitBadge(label: viva['status'], variant: viva['statusVariant']),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text('${viva['programme']} • ${viva['faculty']}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF0F766E))),
                        const SizedBox(height: 6),
                        Text('Thesis Title: "${viva['thesisTitle']}"', style: const TextStyle(fontSize: 12.5, fontStyle: FontStyle.italic, color: Color(0xFF334155))),
                        const Divider(height: 20),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildRow(Icons.calendar_month_rounded, 'Date & Time: ', '${viva['vivaDate']} • ${viva['vivaTime']}'),
                                  const SizedBox(height: 6),
                                  _buildRow(Icons.meeting_room_outlined, 'Examination Room: ', viva['venue']),
                                  const SizedBox(height: 6),
                                  _buildRow(Icons.person_pin_circle_outlined, 'Chairperson: ', viva['chairperson']),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildRow(Icons.groups_rounded, 'Senate Representative: ', viva['senateRep']),
                                  const SizedBox(height: 6),
                                  _buildRow(
                                    Icons.verified_outlined,
                                    'Quorum Status: ',
                                    viva['quorumStatus'],
                                    isWarning: !viva['isQuorumComplete'],
                                  ),
                                  const SizedBox(height: 6),
                                  _buildRow(
                                    Icons.description_outlined,
                                    'Preliminary Reports: ',
                                    viva['reportsStatus'],
                                    isWarning: !viva['isReportsComplete'],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Official Viva Voce reminder notice sent to candidate & panel ${viva['candidate']}.'),
                                    backgroundColor: const Color(0xFF0F766E),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.send_rounded, size: 14),
                              label: const Text('Send Session Reminder & Link'),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0F766E),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Draft Decision & Viva Voce Report generated for ${viva['candidate']}.'),
                                    backgroundColor: OrbitColors.success,
                                  ),
                                );
                              },
                              icon: const Icon(Icons.print_outlined, size: 14),
                              label: const Text('Print Examination Docket'),
                            ),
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

  Widget _buildRow(IconData icon, String label, String value, {bool isWarning = false}) {
    return Row(
      children: [
        Icon(icon, size: 16, color: isWarning ? const Color(0xFFDC2626) : const Color(0xFF64748B)),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isWarning ? FontWeight.bold : FontWeight.normal,
              color: isWarning ? const Color(0xFFDC2626) : Colors.black87,
            ),
          ),
        ),
      ],
    );
  }
}
