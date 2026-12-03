import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../view_models/applications_view_model.dart';

/// Post-PD & Post-Viva Voce Thesis Corrections & Clearance Monitoring View for Manager/Officers.
///
/// Columns: Candidate | Supervisor | Assessor / Examiners | Stage (PD/Viva) | Outcome | Duration | Start Date | Due Date | Progress/Actions.
/// Includes 1-month before due date automatic reminder indicator & official reminder preview modal.
class CorrectionsMonitoringView extends StatefulWidget {
  const CorrectionsMonitoringView({
    super.key,
    required this.viewModel,
    this.onNavigateBack,
    this.onNavigateToRoute,
  });

  final ApplicationsViewModel viewModel;
  final VoidCallback? onNavigateBack;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<CorrectionsMonitoringView> createState() => _CorrectionsMonitoringViewState();
}

class _CorrectionDocket {
  _CorrectionDocket({
    required this.id,
    required this.candidateName,
    required this.candidateId,
    required this.programme,
    required this.faculty,
    required this.supervisor,
    required this.panel,
    required this.stage, // 'Proposal Defence' or 'Viva Voce'
    required this.outcome, // 'Minor Correction', 'Major Correction', 'Resubmission'
    required this.durationMonths,
    required this.startDate,
    required this.dueDate,
    required this.daysRemaining,
    required this.progress,
    required this.status,
  });

  final String id;
  final String candidateName;
  final String candidateId;
  final String programme;
  final String faculty;
  final String supervisor;
  final String panel;
  final String stage;
  final String outcome;
  final int durationMonths;
  final String startDate;
  final String dueDate;
  final int daysRemaining;
  final double progress;
  String status;

  bool get isOverdue => daysRemaining < 0;
  bool get isOneMonthWarning => daysRemaining >= 0 && daysRemaining <= 30;
}

class _CorrectionsMonitoringViewState extends State<CorrectionsMonitoringView> {
  String _selectedFaculty = 'All Faculties';
  String _selectedStage = 'All Stages';
  String _selectedOutcome = 'All Outcomes';
  String _searchQuery = '';

  late List<_CorrectionDocket> _dockets;

  @override
  void initState() {
    super.initState();
    _dockets = [
      _CorrectionDocket(
        id: 'CORR-2026-001',
        candidateName: 'Tan Wei Ming',
        candidateId: 'CAND-8802',
        programme: 'Doctor of Education (EdD)',
        faculty: 'Faculty of Education (FoE)',
        supervisor: 'Assoc. Prof. Dr. Mahani binti Abdul Malik',
        panel: 'Prof. Dr. Rosinah Mahmood (Ext), Prof. Dr. Jamalul Lail (Ext)',
        stage: 'Viva Voce',
        outcome: 'Minor Correction',
        durationMonths: 3,
        startDate: '12 Jul 2026',
        dueDate: '12 Oct 2026',
        daysRemaining: -27,
        progress: 0.85,
        status: 'Under Verification',
      ),
      _CorrectionDocket(
        id: 'CORR-2026-002',
        candidateName: 'Kavitha A/P Subramaniam',
        candidateId: 'CAND-8821',
        programme: 'PhD (Business Administration)',
        faculty: 'Faculty of Business and Management (FBM)',
        supervisor: 'Prof. Dr. Hamzah Ibrahim',
        panel: 'Dr. Norbaini binti Abdul Halim (Int), Prof. Dr. Kenneth Tan (Ext)',
        stage: 'Viva Voce',
        outcome: 'Major Correction',
        durationMonths: 6,
        startDate: '20 Aug 2026',
        dueDate: '20 Feb 2027',
        daysRemaining: 104,
        progress: 0.40,
        status: 'Candidate Revising',
      ),
      _CorrectionDocket(
        id: 'CORR-2026-003',
        candidateName: 'Mohd Hafiz bin Yusof',
        candidateId: 'CAND-8839',
        programme: 'PhD (Information Technology)',
        faculty: 'Faculty of Computing & Analytics (FCA)',
        supervisor: 'Prof. Dr. David Wong',
        panel: 'Assoc. Prof. Dr. Harun bin Ahmad (Int), Prof. Dr. Mazlan Hashim (Ext)',
        stage: 'Proposal Defence',
        outcome: 'Minor Correction',
        durationMonths: 3,
        startDate: '05 Sep 2026',
        dueDate: '05 Dec 2026',
        daysRemaining: 27, // within 30 days!
        progress: 0.90,
        status: 'Submitted to Assessor',
      ),
      _CorrectionDocket(
        id: 'CORR-2026-004',
        candidateName: 'Zainab binti Abu Bakar',
        candidateId: 'CAND-8815',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education (FoE)',
        supervisor: 'Dr. S. Vighnarajah',
        panel: 'Dr. S. Vighnarajah (Int), Assoc. Prof. Dr. Rohaizat Ibrahim (Ext)',
        stage: 'Viva Voce',
        outcome: 'Minor Correction',
        durationMonths: 3,
        startDate: '15 Jun 2026',
        dueDate: '15 Sep 2026',
        daysRemaining: -54,
        progress: 0.70,
        status: 'Overdue Notice Issued',
      ),
      _CorrectionDocket(
        id: 'CORR-2026-005',
        candidateName: 'Mohd Hafiz bin Zainal',
        candidateId: 'CAND-8844',
        programme: 'PhD (Science)',
        faculty: 'Faculty of Technology & Applied Sciences (FTAS)',
        supervisor: 'Assoc. Prof. Dr. Harun bin Ahmad',
        panel: 'Ts. Dr. Azmi bin Mohd (Int), Prof. Dr. Wan Azlan (Ext)',
        stage: 'Viva Voce',
        outcome: 'Major Correction',
        durationMonths: 6,
        startDate: '18 Aug 2026',
        dueDate: '18 Feb 2027',
        daysRemaining: 102,
        progress: 0.55,
        status: 'Second Draft Review',
      ),
      _CorrectionDocket(
        id: 'CORR-2026-006',
        candidateName: 'Norhaslinda binti Ramli',
        candidateId: 'CAND-8850',
        programme: 'PhD (Arts)',
        faculty: 'Faculty of Social Sciences and Humanities (FSSH)',
        supervisor: 'Assoc. Prof. Dr. Hamidah binti Mat',
        panel: 'Assoc. Prof. Dr. Hamidah binti Mat (Int), Prof. Dr. Fatimah Yusooff (Ext)',
        stage: 'Viva Voce',
        outcome: 'Minor Correction',
        durationMonths: 3,
        startDate: '28 Jul 2026',
        dueDate: '28 Oct 2026',
        daysRemaining: -11,
        progress: 1.0,
        status: 'Awaiting Senate Endorsement',
      ),
    ];
  }

  void _openSendReminderModal(_CorrectionDocket docket) {
    showDialog(
      context: context,
      builder: (context) => _CorrectionReminderModal(
        docket: docket,
        onSent: () {
          setState(() {
            docket.status = 'Reminder Dispatched';
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Official Thesis Correction Reminder Notice successfully dispatched to ${docket.candidateName} and supervisor.',
              ),
              backgroundColor: OrbitColors.success,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _dockets.where((d) {
      if (_selectedFaculty != 'All Faculties' && !d.faculty.toLowerCase().contains(_selectedFaculty.toLowerCase())) {
        return false;
      }
      if (_selectedStage != 'All Stages' && d.stage != _selectedStage) {
        return false;
      }
      if (_selectedOutcome != 'All Outcomes' && !d.outcome.contains(_selectedOutcome)) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matches = d.candidateName.toLowerCase().contains(q) ||
            d.candidateId.toLowerCase().contains(q) ||
            d.programme.toLowerCase().contains(q) ||
            d.supervisor.toLowerCase().contains(q);
        if (!matches) return false;
      }
      return true;
    }).toList();

    final minorCount = _dockets.where((d) => d.outcome.contains('Minor')).length;
    final oneMonthCount = _dockets.where((d) => d.isOneMonthWarning).length;
    final overdueCount = _dockets.where((d) => d.isOverdue).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(OrbitSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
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
                            'Post-Defence & Post-Viva Corrections Monitoring',
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                          ),
                          const SizedBox(width: 10),
                          const OrbitBadge(label: 'AMENDMENT AUDIT', variant: OrbitBadgeVariant.primary),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Monitor thesis revisions, verification by Internal/External Examiners, submission deadlines, and automatic 30-day SLA reminders.',
                        style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: OrbitSpacing.lg),

            // Stat Cards
            Row(
              children: [
                Expanded(
                  child: _buildMetricTile(
                    title: 'Total In Corrections',
                    value: '${_dockets.length}',
                    subtitle: 'Proposal Defence & Viva Dockets',
                    icon: Icons.edit_note_outlined,
                    color: OrbitColors.primary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _buildMetricTile(
                    title: '1-Month Due Alert',
                    value: '$oneMonthCount',
                    subtitle: 'Automatic reminders triggered',
                    icon: Icons.notification_important_outlined,
                    color: const Color(0xFFEAB308),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _buildMetricTile(
                    title: 'Minor Corrections',
                    value: '$minorCount',
                    subtitle: '3-Month Standard SLA Limit',
                    icon: Icons.timelapse_outlined,
                    color: const Color(0xFF0284C7),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _buildMetricTile(
                    title: 'Overdue Amendments',
                    value: '$overdueCount',
                    subtitle: 'Requires immediate intervention',
                    icon: Icons.warning_amber_rounded,
                    color: const Color(0xFFDC2626),
                  ),
                ),
              ],
            ),

            const SizedBox(height: OrbitSpacing.xl),

            // Filter Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Wrap(
                spacing: 16,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 300,
                    child: TextField(
                      onChanged: (val) => setState(() => _searchQuery = val),
                      decoration: InputDecoration(
                        hintText: 'Search candidate, ID, supervisor...',
                        hintStyle: TextStyle(fontSize: 12.5, color: Colors.grey.shade400),
                        prefixIcon: const Icon(Icons.search, size: 20),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
                      ),
                    ),
                  ),
                  _buildDropdown(
                    label: 'Faculty',
                    value: _selectedFaculty,
                    items: const ['All Faculties', 'FBM', 'FoE', 'FTAS', 'FSSH', 'FCA'],
                    onChanged: (v) => setState(() => _selectedFaculty = v!),
                  ),
                  _buildDropdown(
                    label: 'Stage',
                    value: _selectedStage,
                    items: const ['All Stages', 'Proposal Defence', 'Viva Voce'],
                    onChanged: (v) => setState(() => _selectedStage = v!),
                  ),
                  _buildDropdown(
                    label: 'Outcome',
                    value: _selectedOutcome,
                    items: const ['All Outcomes', 'Minor', 'Major'],
                    onChanged: (v) => setState(() => _selectedOutcome = v!),
                  ),
                ],
              ),
            ),

            const SizedBox(height: OrbitSpacing.md),

            // Table
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Table(
                  columnWidths: const {
                    0: FlexColumnWidth(2.2), // Candidate
                    1: FlexColumnWidth(1.6), // Supervisor
                    2: FlexColumnWidth(2.0), // Assessor / Examiners
                    3: FlexColumnWidth(1.2), // Stage
                    4: FlexColumnWidth(1.4), // Outcome
                    5: FlexColumnWidth(1.1), // Duration
                    6: FlexColumnWidth(1.2), // Start Date
                    7: FlexColumnWidth(1.8), // Due Date & Indicator
                    8: FlexColumnWidth(1.8), // Progress / Actions
                  },
                  border: TableBorder(horizontalInside: BorderSide(color: Colors.grey.shade100)),
                  children: [
                    TableRow(
                      decoration: BoxDecoration(color: Colors.grey.shade50),
                      children: [
                        _th('Candidate'),
                        _th('Supervisor'),
                        _th('Assessor / Examiners'),
                        _th('Stage'),
                        _th('Outcome'),
                        _th('Duration'),
                        _th('Start Date'),
                        _th('Due Date & Alert'),
                        _th('Progress / Actions'),
                      ],
                    ),
                    ...filtered.map((d) {
                      return TableRow(
                        children: [
                          _td(Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(d.candidateName, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
                              Text(d.candidateId, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
                              Text('${d.programme} • ${d.faculty}', style: const TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8))),
                            ],
                          )),
                          _td(Text(d.supervisor, style: const TextStyle(fontSize: 11.5))),
                          _td(Text(d.panel, style: const TextStyle(fontSize: 11, color: Color(0xFF334155)))),
                          _td(OrbitBadge(
                            label: d.stage == 'Viva Voce' ? 'Viva' : 'PD',
                            variant: d.stage == 'Viva Voce' ? OrbitBadgeVariant.warning : OrbitBadgeVariant.primary,
                          )),
                          _td(OrbitBadge(
                            label: d.outcome,
                            variant: d.outcome.contains('Major') ? OrbitBadgeVariant.warning : OrbitBadgeVariant.neutral,
                          )),
                          _td(Text('${d.durationMonths} Mos', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold))),
                          _td(Text(d.startDate, style: const TextStyle(fontSize: 11.5))),
                          _td(Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                d.dueDate,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: d.isOverdue ? const Color(0xFFDC2626) : const Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 3),
                              if (d.isOverdue)
                                const OrbitBadge(label: 'OVERDUE', variant: OrbitBadgeVariant.critical)
                              else if (d.isOneMonthWarning)
                                const OrbitBadge(label: '1 MO BEFORE DUE', variant: OrbitBadgeVariant.warning)
                              else
                                Text('${d.daysRemaining} days left', style: const TextStyle(fontSize: 10.5, color: Color(0xFF166534))),
                            ],
                          )),
                          _td(Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                        value: d.progress,
                                        minHeight: 5,
                                        backgroundColor: Colors.grey.shade200,
                                        valueColor: AlwaysStoppedAnimation(
                                          d.isOverdue ? const Color(0xFFDC2626) : (d.progress >= 0.8 ? const Color(0xFF16A34A) : OrbitColors.primary),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text('${(d.progress * 100).toInt()}%', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: d.isOneMonthWarning || d.isOverdue ? const Color(0xFFDC2626) : OrbitColors.primary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  elevation: 0,
                                  visualDensity: VisualDensity.compact,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                ),
                                onPressed: () => _openSendReminderModal(d),
                                child: const Text('Send Reminder', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          )),
                        ],
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricTile({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF64748B))),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                Text(subtitle, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$label: ', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF64748B))),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), border: Border.all(color: Colors.grey.shade300)),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isDense: true,
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF0F172A), fontWeight: FontWeight.w600),
              items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _th(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF475569)),
      ),
    );
  }

  Widget _td(Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: child,
    );
  }
}

/// Modal Dialog for Previewing & Sending Official Thesis Correction Reminder Notice.
///
/// Derived from:
/// - PGR11-3 Proposal Correction Report by STUDENT Template
/// - PGR09-2 POST VIVA CORRECTION REPORT BY STUDENT
/// - Clause 8.3 Thesis Amendment Submission Policy
class _CorrectionReminderModal extends StatefulWidget {
  const _CorrectionReminderModal({
    required this.docket,
    required this.onSent,
  });

  final _CorrectionDocket docket;
  final VoidCallback onSent;

  @override
  State<_CorrectionReminderModal> createState() => _CorrectionReminderModalState();
}

class _CorrectionReminderModalState extends State<_CorrectionReminderModal> {
  bool _sendEmail = true;
  bool _sendPush = true;
  bool _copySupervisor = true;

  @override
  Widget build(BuildContext context) {
    final isViva = widget.docket.stage == 'Viva Voce';
    final formName = isViva ? 'Form PGR09-2 (Post-Viva Correction Report)' : 'Form PGR11-3 (Proposal Correction Report)';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 660),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAB308).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.notifications_active, color: Color(0xFFCA8A04), size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Official Correction Reminder Notice (${widget.docket.stage})',
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Candidate: ${widget.docket.candidateName} (${widget.docket.candidateId}) • Due: ${widget.docket.dueDate}',
                          style: TextStyle(fontSize: 12, color: OrbitColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const Divider(height: 24),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEFCE8),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFFEF08A)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.alarm, color: Color(0xFFCA8A04), size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                widget.docket.isOverdue
                                    ? 'OVERDUE ALERT: The correction submission deadline expired on ${widget.docket.dueDate}. Immediate submission required.'
                                    : '30-DAY ADVANCE REMINDER: Submission deadline is in ${widget.docket.daysRemaining} days (${widget.docket.dueDate}).',
                                style: const TextStyle(fontSize: 12, color: Color(0xFF854D0E), fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Official Institutional Reminder Template:',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Subject: OFFICIAL REMINDER: SUBMISSION OF THESIS CORRECTIONS & $formName — ${widget.docket.candidateName.toUpperCase()}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Dear ${widget.docket.candidateName},\n\n'
                              'This is an official communication from the Centre for Graduate Studies (OUMGC) concerning your ${widget.docket.stage} thesis corrections for ${widget.docket.programme}.\n\n'
                              '• Correction Outcome: ${widget.docket.outcome} (${widget.docket.durationMonths} Months Duration)\n'
                              '• Start Date: ${widget.docket.startDate}\n'
                              '• Official Due Date: ${widget.docket.dueDate}\n'
                              '• Appointed Examiners: ${widget.docket.panel}\n\n'
                              'Please ensure that your amended manuscript along with $formName (duly verified and endorsed by your supervisor, ${widget.docket.supervisor}) is submitted prior to the stipulated due date to avoid academic penalty or extension fees.\n\n'
                              'CENTRE FOR GRADUATE STUDIES\nOpen University Malaysia',
                              style: const TextStyle(fontSize: 11.5, height: 1.45, color: Color(0xFF1E293B)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      CheckboxListTile(
                        value: _sendEmail,
                        onChanged: (v) => setState(() => _sendEmail = v ?? true),
                        title: const Text('Dispatch notification email to candidate', style: TextStyle(fontSize: 12.5)),
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                      CheckboxListTile(
                        value: _copySupervisor,
                        onChanged: (v) => setState(() => _copySupervisor = v ?? true),
                        title: Text('CC Main Supervisor (${widget.docket.supervisor})', style: const TextStyle(fontSize: 12.5)),
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                      CheckboxListTile(
                        value: _sendPush,
                        onChanged: (v) => setState(() => _sendPush = v ?? true),
                        title: const Text('Send push alert to Candidate Portal and Supervisor Workspace', style: TextStyle(fontSize: 12.5)),
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: const Text('Dispatch Official Reminder'),
                    onPressed: () {
                      widget.onSent();
                      Navigator.of(context).pop();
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
}
