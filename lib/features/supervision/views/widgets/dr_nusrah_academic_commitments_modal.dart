// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../shared/widgets/orbit_floating_window_scaffold.dart';

/// Academic commitments data item for Dr. Nusrah multi-role tracker.
class CalendarCommitment {
  final String id;
  final String title;
  final String roleCategory; // Chairperson, Programme Director, Supervisor, Assessor/Examiner, PGC Member
  final Color roleColor;
  final String date;
  final String time;
  final String description;
  final String actionLabel;
  final bool isCompleted;
  final String? routeTarget;

  const CalendarCommitment({
    required this.id,
    required this.title,
    required this.roleCategory,
    required this.roleColor,
    required this.date,
    required this.time,
    required this.description,
    required this.actionLabel,
    this.isCompleted = false,
    this.routeTarget,
  });
}

/// Academic Commitments & Responsibilities Hub (Dr. Nusrah Multi-Role Tracker).
///
/// Features:
/// - Horizontally scrollable role chips so nothing is cut off
/// - English labels and clear descriptions
/// - Color-coded multi-role filters (Chairperson, Programme Director, Supervisor, Assessor/Examiner, PGC Member)
/// - Sync with Google Calendar & iCal Export simulation
/// - Floating Draggable Window Scaffold with Pop-Out to 2nd screen (auto-unlocking parent page)
class DrNusrahAcademicCommitmentsModal extends StatefulWidget {
  final String chairpersonName;
  final ValueChanged<String>? onNavigateToRoute;

  const DrNusrahAcademicCommitmentsModal({
    super.key,
    this.chairpersonName = 'Dr. Nusrah binti Samat',
    this.onNavigateToRoute,
  });

  static Future<void> show(BuildContext context, {ValueChanged<String>? onNavigateToRoute}) {
    return showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.12),
      barrierDismissible: false,
      builder: (ctx) => DrNusrahAcademicCommitmentsModal(onNavigateToRoute: onNavigateToRoute),
    );
  }

  @override
  State<DrNusrahAcademicCommitmentsModal> createState() => _DrNusrahAcademicCommitmentsModalState();
}

class _DrNusrahAcademicCommitmentsModalState extends State<DrNusrahAcademicCommitmentsModal> {
  String? _selectedRoleFilter; // null = all
  late List<CalendarCommitment> _allCommitments;

  @override
  void initState() {
    super.initState();
    _allCommitments = [
      // Chairperson
      const CalendarCommitment(
        id: 'EVT-01',
        title: 'Chairperson: Proposal Defence — Sazrin bin Mohd (DBA)',
        roleCategory: 'Chairperson',
        roleColor: Color(0xFF7C3AED),
        date: '28 Oct 2026',
        time: '02:30 PM - 04:00 PM',
        description: 'Chaired session via Google Meet. Deliberation of Chapters 1-3 & Assessor Preliminary Reports (PGR11-1).',
        actionLabel: 'Launch Boardroom & PGR11-2',
        routeTarget: 'chairperson_workspace',
      ),
      const CalendarCommitment(
        id: 'EVT-02',
        title: 'Chairperson: Viva Voce — Tan Wei Ming (EdD)',
        roleCategory: 'Chairperson',
        roleColor: Color(0xFF7C3AED),
        date: '04 Nov 2026',
        time: '09:30 AM - 11:30 AM',
        description: 'Oral Defence examination via Google Meet. Full dissertation examination & Form PGR09-1 certification.',
        actionLabel: 'Launch Boardroom & PGR09-1',
        routeTarget: 'chairperson_workspace',
      ),
      const CalendarCommitment(
        id: 'EVT-03',
        title: 'Chairperson: Proposal Defence — Ramesh A/L Surianarayanan',
        roleCategory: 'Chairperson',
        roleColor: Color(0xFF7C3AED),
        date: '15 Oct 2026',
        time: '10:00 AM - 11:30 AM',
        description: 'Session completed. Report submitted with minor corrections.',
        actionLabel: 'View Completed Report',
        isCompleted: true,
        routeTarget: 'chairperson_workspace',
      ),

      // Programme Director
      const CalendarCommitment(
        id: 'EVT-04',
        title: 'Programme Director: Faculty Endorsement Cut-Off (PGR12-1 Applications)',
        roleCategory: 'Programme Director',
        roleColor: Color(0xFF2563EB),
        date: '25 Oct 2026',
        time: '05:00 PM',
        description: 'Academic justification endorsement & Gatekeeper Checklist verification for Cycle 09/2026.',
        actionLabel: 'Open PD Action Centre',
        routeTarget: 'pd_action_centre',
      ),
      const CalendarCommitment(
        id: 'EVT-05',
        title: 'Programme Director: Intake 184 & Faculty Supervisory Quota Harmonization',
        roleCategory: 'Programme Director',
        roleColor: Color(0xFF2563EB),
        date: '10 Nov 2026',
        time: '03:00 PM',
        description: 'Faculty supervisory load audit (institutional maximum of 5 active doctoral candidates per academic staff).',
        actionLabel: 'Open Monitoring Dashboard',
        routeTarget: 'team_workload',
      ),

      // Supervisor
      const CalendarCommitment(
        id: 'EVT-06',
        title: 'Supervisor: Chapters 1-3 Bi-Weekly Consultation — Farhana (PhD)',
        roleCategory: 'Supervisor',
        roleColor: Color(0xFF16A34A),
        date: '20 Oct 2026',
        time: '11:00 AM - 12:00 PM',
        description: 'Bi-weekly research progression check & research objectives harmonization.',
        actionLabel: 'Open Supervision Log',
        isCompleted: true,
        routeTarget: 'supervisor_workspace',
      ),
      const CalendarCommitment(
        id: 'EVT-07',
        title: 'Supervisor: Turnitin Similarity & Full Thesis Draft Clearance — Zulhilmi',
        roleCategory: 'Supervisor',
        roleColor: Color(0xFF16A34A),
        date: '30 Oct 2026',
        time: '04:00 PM',
        description: 'Verification of Turnitin similarity score (<= 20%) & PGR12-2 endorsement for Viva Voce.',
        actionLabel: 'Review Turnitin Report',
        routeTarget: 'supervisor_workspace',
      ),

      // Assessor / Examiner
      const CalendarCommitment(
        id: 'EVT-08',
        title: 'Assessor Deadline: Form PGR11-1 Preliminary Evaluation — Norhafizah (DBA)',
        roleCategory: 'Assessor/Examiner',
        roleColor: Color(0xFFD97706),
        date: '24 Oct 2026',
        time: '05:00 PM',
        description: 'Submission of evaluation rubric & chapter comments for Proposal Defence to OUMGC.',
        actionLabel: 'Open Form PGR11-1',
        isCompleted: true,
        routeTarget: 'assessor_workspace',
      ),
      const CalendarCommitment(
        id: 'EVT-09',
        title: 'Viva Examiner Deadline: Form PGR09 Preliminary Evaluation — Lim Wei Seng (PhD)',
        roleCategory: 'Assessor/Examiner',
        roleColor: Color(0xFFD97706),
        date: '02 Nov 2026',
        time: '05:00 PM',
        description: 'Submission of written dissertation examination report prior to oral defence.',
        actionLabel: 'Open Form PGR09',
        routeTarget: 'examiner_workspace',
      ),

      // PGC Member
      const CalendarCommitment(
        id: 'EVT-10',
        title: 'PGC Meeting Bil. 09/2026: Deliberation & Approval of Master Agenda Papers',
        roleCategory: 'PGC Member',
        roleColor: Color(0xFFDC2626),
        date: '28 Oct 2026',
        time: '10:00 AM - 01:00 PM',
        description: 'Official Postgraduate Committee session. Endorsement of Supervisor & Assessor appointments.',
        actionLabel: 'View PGC Master Paper',
        routeTarget: 'pgc_meeting',
      ),
      const CalendarCommitment(
        id: 'EVT-11',
        title: 'MJPAU Committee: Senate Research Governance Review',
        roleCategory: 'PGC Member',
        roleColor: Color(0xFFDC2626),
        date: '12 Nov 2026',
        time: '09:00 AM - 12:00 PM',
        description: 'High-level academic planning & university postgraduate policy endorsement.',
        actionLabel: 'View Governance Paper',
        routeTarget: 'pgc_meeting',
      ),
    ];
  }

  void _syncGoogleCalendar() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: OrbitColors.success,
        content: Row(
          children: [
            Icon(Icons.sync_rounded, color: Colors.white, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Successfully synchronized 11 academic commitments with OUM Google Calendar (dr_nusrah@oum.edu.my). Email and push notifications configured.',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _exportIcal() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: OrbitColors.success,
        content: Text('Exported academic schedule as "OUM_DrNusrah_Academic_Hub.ics". Ready for Outlook / Apple Calendar import.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _selectedRoleFilter == null
        ? _allCommitments
        : _allCommitments.where((c) => c.roleCategory == _selectedRoleFilter).toList();

    return OrbitFloatingWindowScaffold(
      title: 'Academic Commitments & Responsibilities Hub (Dr. Nusrah Multi-Role Tracker)',
      subtitle: 'Centralized Obligations: Chairperson, Programme Director, Supervisor, Assessor, Examiner & PGC Member',
      popOutUrl: 'academic_commitments',
      initialWidth: 1080,
      initialHeight: 760,
      headerLeading: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: const Color(0xFF1E3A8A).withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Icon(Icons.view_timeline_rounded, color: Color(0xFF60A5FA), size: 16),
      ),
      bottomBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: const BoxDecoration(
          color: Color(0xFFF8FAFC),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(13)),
          border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
        ),
        child: Row(
          children: [
            const Icon(Icons.info_outline_rounded, size: 16, color: Color(0xFF64748B)),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Institutional Governance: Consolidated multi-role tracker eliminates scheduling conflicts across all active academic appointments.',
                style: TextStyle(fontSize: 11.5, color: Color(0xFF475569), fontStyle: FontStyle.italic),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E3A8A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              ),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close Hub'),
            ),
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Horizontally Scrollable Role Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  _buildRoleFilterChip('All Commitments (${_allCommitments.length})', null),
                  const SizedBox(width: 8),
                  _buildRoleFilterChip('Chairperson (${_allCommitments.where((c) => c.roleCategory == "Chairperson").length})', 'Chairperson', color: const Color(0xFF7C3AED)),
                  const SizedBox(width: 8),
                  _buildRoleFilterChip('Programme Director (${_allCommitments.where((c) => c.roleCategory == "Programme Director").length})', 'Programme Director', color: const Color(0xFF2563EB)),
                  const SizedBox(width: 8),
                  _buildRoleFilterChip('Supervisor (${_allCommitments.where((c) => c.roleCategory == "Supervisor").length})', 'Supervisor', color: const Color(0xFF16A34A)),
                  const SizedBox(width: 8),
                  _buildRoleFilterChip('Assessor / Examiner (${_allCommitments.where((c) => c.roleCategory == "Assessor/Examiner").length})', 'Assessor/Examiner', color: const Color(0xFFD97706)),
                  const SizedBox(width: 8),
                  _buildRoleFilterChip('PGC Member (${_allCommitments.where((c) => c.roleCategory == "PGC Member").length})', 'PGC Member', color: const Color(0xFFDC2626)),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Google Calendar Sync Bar
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF86EFAC)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.cloud_done_rounded, color: Color(0xFF16A34A), size: 20),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Synchronized with OUM Google Calendar (dr_nusrah@oum.edu.my)',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF166534)),
                        ),
                        Text(
                          'Automated alerts: Email & push notifications at 7 days, 3 days, and 1 hour prior to session or deadline.',
                          style: TextStyle(fontSize: 11, color: Color(0xFF15803D)),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF16A34A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.sync_rounded, size: 14),
                    label: const Text('Re-Sync Now', style: TextStyle(fontSize: 11.5)),
                    onPressed: _syncGoogleCalendar,
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF166534),
                      side: const BorderSide(color: Color(0xFF16A34A)),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.file_download_outlined, size: 14),
                    label: const Text('Export iCal (.ics)', style: TextStyle(fontSize: 11.5)),
                    onPressed: _exportIcal,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Commitments Timeline List
            Expanded(
              child: ListView.separated(
                itemCount: filtered.length,
                separatorBuilder: (context, index) => const SizedBox(height: 10),
                itemBuilder: (ctx, idx) {
                  final item = filtered[idx];
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: item.isCompleted ? const Color(0xFFF8FAFC) : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: item.isCompleted ? const Color(0xFFE2E8F0) : item.roleColor.withValues(alpha: 0.3),
                        width: item.isCompleted ? 1 : 1.5,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Date column
                        Container(
                          width: 85,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: item.isCompleted ? const Color(0xFFF1F5F9) : item.roleColor.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          alignment: Alignment.center,
                          child: Column(
                            children: [
                              Text(
                                item.date.split(' ').sublist(0, 2).join(' '),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                  color: item.isCompleted ? const Color(0xFF64748B) : item.roleColor,
                                ),
                              ),
                              Text(
                                item.date.split(' ').last,
                                style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.time.split(' ').first,
                                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        // Details
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: item.roleColor,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      item.roleCategory.toUpperCase(),
                                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.white),
                                    ),
                                  ),
                                  if (item.isCompleted) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF16A34A).withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        'COMPLETED',
                                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF16A34A)),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                item.title,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: item.isCompleted ? const Color(0xFF64748B) : const Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.description,
                                style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Action
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: item.isCompleted ? const Color(0xFF64748B) : item.roleColor,
                            side: BorderSide(color: item.isCompleted ? const Color(0xFFCBD5E1) : item.roleColor),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          onPressed: () {
                            Navigator.of(context).pop();
                            if (item.routeTarget != null) {
                              widget.onNavigateToRoute?.call(item.routeTarget!);
                            }
                          },
                          child: Text(
                            item.actionLabel,
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleFilterChip(String label, String? roleCategory, {Color color = const Color(0xFF0F172A)}) {
    final isSelected = _selectedRoleFilter == roleCategory;
    return InkWell(
      onTap: () => setState(() => _selectedRoleFilter = roleCategory),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isSelected ? color : const Color(0xFFCBD5E1),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected) ...[
              const Icon(Icons.check, size: 14, color: Colors.white),
              const SizedBox(width: 6),
            ] else if (roleCategory != null) ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? Colors.white : const Color(0xFF1E293B),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
