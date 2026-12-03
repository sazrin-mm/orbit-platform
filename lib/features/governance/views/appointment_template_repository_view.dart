import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../canonical/services/admin_template_repository.dart';

/// Top-level administrator view for the OUMGC Institutional Templates Repository.
///
/// Renamed and structured into two comprehensive operational sub-tabs:
/// 1. Appointment Templates (PGR01, PGR02, PGR11-1 Assessor, PGR09 Examiner, Chairperson Appointment)
/// 2. Notice & Reminder Templates (Clause 7.2 Supervision Notices, 30-day Correction Reminders, Viva Notices)
class AppointmentTemplateRepositoryView extends StatefulWidget {
  const AppointmentTemplateRepositoryView({
    super.key,
    this.onNavigateBack,
  });

  final VoidCallback? onNavigateBack;

  @override
  State<AppointmentTemplateRepositoryView> createState() =>
      _AppointmentTemplateRepositoryViewState();
}

class _AppointmentTemplateRepositoryViewState
    extends State<AppointmentTemplateRepositoryView> {
  int _currentTab = 0; // 0 = Appointment Templates, 1 = Notice & Reminder Templates

  final List<Map<String, String>> _noticeTemplates = [
    {
      'id': 'NOTIF-001',
      'title': 'Supervision Meeting & Progress Compliance Notice',
      'source': 'OUM Postgraduate Supervision Operational Policy — Clause 7.2',
      'applicability': 'Supervisors & Candidates (All Faculties)',
      'trigger': 'Inactivity / No consultation log recorded > 30 calendar days',
      'channels': 'Email, ORBIT Push Notification & 360 Audit Log',
      'sla': 'Meeting required within 5 working days',
    },
    {
      'id': 'NOTIF-002',
      'title': '30-Day Advance Thesis Correction Reminder',
      'source': 'PGR11-3 / PGR09-2 Guidelines & Academic Regulation Clause 8.3',
      'applicability': 'Candidates & Supervisory Committees in Corrections',
      'trigger': 'Automatic countdown at exactly 30 days prior to due date',
      'channels': 'Email & Candidate Portal Alert Badge',
      'sla': 'Formal submission of corrected manuscript with examiner endorsements',
    },
    {
      'id': 'NOTIF-003',
      'title': 'Official Chairperson Session Appointment & Briefing Dispatch',
      'source': 'OUMGC Chairperson Master Terms of Reference (TOR 2026)',
      'applicability': 'Appointed Session Chairpersons (PD / Viva Voce)',
      'trigger': 'OUMGC Operational Staging & Panel Report Completion',
      'channels': 'Institutional Email, Push Notification & Google Calendar Event',
      'sla': 'Requires acceptance and report submission via Chairperson Workspace',
    },
    {
      'id': 'NOTIF-004',
      'title': 'Viva Voce & Proposal Defence Session Notice',
      'source': 'Postgraduate Examination Regulations — Schedule 4',
      'applicability': 'Candidate, Supervisors, Assessors & Examiners',
      'trigger': 'Session scheduling confirmation & room allocation',
      'channels': 'Formal Email with Google Meet Link & Calendar ICS invite',
      'sla': 'Reading clock: 30 days report preparation window for examiners',
    },
    {
      'id': 'NOTIF-005',
      'title': 'Postgraduate Committee (PGC) Deliberation Outcome Excerpt',
      'source': 'Postgraduate Committee Governance Charter — Section 5.1',
      'applicability': 'Candidates & Academic Staff',
      'trigger': 'PGC meeting closure & formal endorsement',
      'channels': 'Official Digital Letter & Student Academic Records Portal',
      'sla': 'Appeals or corrections window opens immediately upon publication',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final templates = AdminTemplateRepository.getAllTemplates();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar / Breadcrumb Row
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: OrbitSpacing.xl,
                vertical: OrbitSpacing.md,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1),
                ),
              ),
              child: Row(
                children: [
                  if (widget.onNavigateBack != null) ...[
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF0F2A4A)),
                      tooltip: 'Back',
                      onPressed: widget.onNavigateBack,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F2A4A),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.source_rounded, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Institutional Templates Repository',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F2A4A),
                        ),
                      ),
                      Text(
                        'OUMGC Administrator Panel • Standardized Governance Letters, Forms & Automated Reminder Sources',
                        style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                  const Spacer(),
                  OrbitBadge(
                    label: '${templates.length} Appointment Templates • ${_noticeTemplates.length} Notice Templates',
                    variant: OrbitBadgeVariant.neutral,
                  ),
                ],
              ),
            ),

            // Tab Switcher
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.xl),
              child: Row(
                children: [
                  _buildTabButton(0, '1. Appointment Templates (${templates.length})', Icons.assignment_turned_in_outlined),
                  _buildTabButton(1, '2. Notice & Reminder Templates (${_noticeTemplates.length})', Icons.notifications_active_outlined),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),

            // Tab Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(OrbitSpacing.xl),
                child: _currentTab == 0
                    ? _buildAppointmentTemplatesView(templates)
                    : _buildNoticeReminderTemplatesView(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabButton(int index, String label, IconData icon) {
    final isSelected = _currentTab == index;
    return InkWell(
      onTap: () => setState(() => _currentTab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? OrbitColors.primary : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: isSelected ? OrbitColors.primary : const Color(0xFF64748B)),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                color: isSelected ? OrbitColors.primary : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppointmentTemplatesView(List<AdminLetterTemplate> templates) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Formal Institutional Appointment Templates (Grounded .DOCX Sources)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary),
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
                icon: const Icon(Icons.upload_file_rounded, size: 16),
                label: const Text('Upload New Template', style: TextStyle(fontSize: 12)),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Upload modal ready for .docx template ingestion and token mapping.'),
                      backgroundColor: OrbitColors.primary,
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...templates.map((tmpl) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: OrbitColors.primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.description, color: OrbitColors.primary, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(tmpl.templateName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                            const SizedBox(width: 8),
                            OrbitBadge(label: tmpl.roleApplicability, variant: OrbitBadgeVariant.primary),
                            const SizedBox(width: 6),
                            OrbitBadge(label: 'v${tmpl.versionNumber}', variant: OrbitBadgeVariant.neutral),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(tmpl.programmeFacultyApplicability, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                        const SizedBox(height: 6),
                        Text(tmpl.bodyContentTemplate, style: const TextStyle(fontSize: 11.5, color: Color(0xFF334155)), maxLines: 2, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6)),
                        onPressed: () => _previewAppointmentTemplate(tmpl),
                        child: const Text('Preview Tokens', style: TextStyle(fontSize: 11)),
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

  Widget _buildNoticeReminderTemplatesView() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Institutional Notice, Reminder & Automated SLA Communication Templates',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary),
          ),
          const SizedBox(height: 6),
          const Text(
            'Governs system-dispatched notifications across supervision monitoring, post-viva corrections, and chairperson assignments.',
            style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 16),
          ..._noticeTemplates.map((nt) {
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAB308).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.notifications_active_outlined, color: Color(0xFFCA8A04), size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(nt['title']!, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                            Text('Institutional Authority: ${nt['source']!}', style: const TextStyle(fontSize: 11.5, color: Color(0xFF0F766E), fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                      OrbitBadge(label: nt['id']!, variant: OrbitBadgeVariant.neutral),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Applicability: ${nt['applicability']!}', style: const TextStyle(fontSize: 12)),
                            const SizedBox(height: 3),
                            Text('Trigger Event: ${nt['trigger']!}', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Dispatch Channels: ${nt['channels']!}', style: const TextStyle(fontSize: 12)),
                            const SizedBox(height: 3),
                            Text('Action SLA: ${nt['sla']!}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                          ],
                        ),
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

  void _previewAppointmentTemplate(AdminLetterTemplate tmpl) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680, maxHeight: 560),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.source_outlined, color: OrbitColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Template Preview: ${tmpl.templateName}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.of(context).pop()),
                  ],
                ),
                const Divider(height: 20),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Role: ${tmpl.roleApplicability} • Version: ${tmpl.versionNumber}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        const Text('Letter Content & Mail-Merge Tokens:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade300)),
                          child: Text(tmpl.bodyContentTemplate, style: const TextStyle(fontSize: 12, height: 1.45)),
                        ),
                        const SizedBox(height: 12),
                        const Text('Signatory:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        Text('${tmpl.signatoryName} (${tmpl.signatoryTitle})', style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
