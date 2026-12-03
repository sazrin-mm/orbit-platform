import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../applications/view_models/applications_view_model.dart';
import '../../models/supervisee_models.dart';

/// Modal dialog for scheduling and logging supervision meetings with minutes and action items.
class SupervisionMeetingModal extends StatefulWidget {
  const SupervisionMeetingModal({
    super.key,
    required this.viewModel,
    required this.candidateId,
    required this.candidateName,
    required this.supervisorName,
  });

  final ApplicationsViewModel viewModel;
  final String candidateId;
  final String candidateName;
  final String supervisorName;

  static Future<void> show(
    BuildContext context, {
    required ApplicationsViewModel viewModel,
    required String candidateId,
    required String candidateName,
    required String supervisorName,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => SupervisionMeetingModal(
        viewModel: viewModel,
        candidateId: candidateId,
        candidateName: candidateName,
        supervisorName: supervisorName,
      ),
    );
  }

  @override
  State<SupervisionMeetingModal> createState() => _SupervisionMeetingModalState();
}

class _SupervisionMeetingModalState extends State<SupervisionMeetingModal> {
  int _activeTab = 0; // 0: Schedule New, 1: Complete / Log Minutes, 2: Meeting History
  
  // Schedule state
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 3));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 10, minute: 0);
  String _meetingFormat = 'Online (MS Teams)';
  final _agendaController = TextEditingController(text: 'Review Chapter 2 Literature Review synthesis and conceptual framework refinement.');
  final _locationLinkController = TextEditingController(text: 'https://teams.microsoft.com/l/meetup-join/oum-supervision-session');

  // Complete / Minutes state
  SupervisionMeeting? _selectedMeetingToComplete;
  final _minutesController = TextEditingController(text: 'Discussed theoretical positioning and identified gap in empirical literature. Agreed on adopting UTAUT2 model with contextual adaptations.');
  final _actionItemsController = TextEditingController(text: '1. Refine conceptual framework diagram by next Monday.\n2. Draft instrumentation section for Chapter 3.');
  final _nextMilestoneController = TextEditingController(text: 'Submit revised Chapter 2 draft prior to next session.');
  bool _supervisorSignoff = true;

  @override
  void initState() {
    super.initState();
    final meetings = widget.viewModel.getMeetingsForCandidate(widget.candidateId);
    final upcoming = meetings.where((m) => m.status == 'Scheduled').toList();
    if (upcoming.isNotEmpty) {
      _selectedMeetingToComplete = upcoming.first;
    }
  }

  @override
  void dispose() {
    _agendaController.dispose();
    _locationLinkController.dispose();
    _minutesController.dispose();
    _actionItemsController.dispose();
    _nextMilestoneController.dispose();
    super.dispose();
  }

  void _generateMeetingLink() {
    final randId = DateTime.now().millisecondsSinceEpoch.toString().substring(7);
    setState(() {
      _locationLinkController.text = 'https://teams.microsoft.com/l/meetup-join/oum-orbit-session-$randId';
    });
  }

  void _handleSchedule() {
    if (_agendaController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide a meeting agenda.')),
      );
      return;
    }

    final meetingDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    widget.viewModel.scheduleSupervisionMeeting(
      candidateId: widget.candidateId,
      candidateName: widget.candidateName,
      supervisorName: widget.supervisorName,
      dateTime: meetingDateTime,
      format: _meetingFormat,
      agenda: _agendaController.text.trim(),
      locationOrLink: _locationLinkController.text.trim(),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: OrbitColors.success,
        content: Text('Supervision meeting scheduled with ${widget.candidateName}'),
      ),
    );
    Navigator.of(context).pop();
  }

  void _handleCompleteMinutes() {
    if (_selectedMeetingToComplete == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a scheduled meeting to log minutes for.')),
      );
      return;
    }
    if (_minutesController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please record discussion minutes.')),
      );
      return;
    }

    final actionItems = _actionItemsController.text
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    widget.viewModel.completeMeetingWithMinutes(
      meetingId: _selectedMeetingToComplete!.id,
      minutes: _minutesController.text.trim(),
      actionItems: actionItems,
      nextMilestoneTarget: _nextMilestoneController.text.trim(),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: OrbitColors.success,
        content: Text('Meeting minutes logged and verified for ${widget.candidateName}'),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final meetings = widget.viewModel.getMeetingsForCandidate(widget.candidateId);
    final scheduledMeetings = meetings.where((m) => m.status == 'Scheduled').toList();

    return Dialog(
      backgroundColor: OrbitColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusLg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820, maxHeight: 720),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              decoration: const BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                border: Border(bottom: BorderSide(color: OrbitColors.border)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.video_call_outlined, color: OrbitColors.blueHorizon, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Supervision Session Management', style: OrbitTypography.sectionTitle()),
                        const SizedBox(height: 2),
                        Text(
                          'Candidate: ${widget.candidateName} (${widget.candidateId}) · Supervisor: ${widget.supervisorName}',
                          style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Tab Bar
            Container(
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: OrbitColors.border)),
              ),
              child: Row(
                children: [
                  _buildTabButton(0, 'Schedule Session', Icons.event_available_outlined),
                  _buildTabButton(1, 'Log Minutes & Action Items', Icons.edit_note_outlined, badgeCount: scheduledMeetings.length),
                  _buildTabButton(2, 'Meeting History (${meetings.length})', Icons.history_outlined),
                ],
              ),
            ),

            // Content Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(OrbitSpacing.lg),
                child: _buildActiveTabContent(meetings, scheduledMeetings),
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg, vertical: OrbitSpacing.md),
              decoration: const BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
                border: Border(top: BorderSide(color: OrbitColors.border)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'PGR03 Supervision Log: Official Postgrad Governance Records',
                    style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 11),
                  ),
                  Row(
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 12),
                      if (_activeTab == 0)
                        ElevatedButton.icon(
                          onPressed: _handleSchedule,
                          icon: const Icon(Icons.calendar_today_outlined, size: 16),
                          label: const Text('Schedule & Send Invite'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: OrbitColors.blueHorizon,
                            foregroundColor: Colors.white,
                          ),
                        )
                      else if (_activeTab == 1)
                        ElevatedButton.icon(
                          onPressed: _handleCompleteMinutes,
                          icon: const Icon(Icons.check_circle_outline, size: 16),
                          label: const Text('Log & Verify Minutes'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: OrbitColors.success,
                            foregroundColor: Colors.white,
                          ),
                        )
                      else
                        ElevatedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: OrbitColors.blueHorizon,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Close'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabButton(int index, String label, IconData icon, {int? badgeCount}) {
    final isSelected = _activeTab == index;
    return InkWell(
      onTap: () => setState(() => _activeTab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? OrbitColors.blueHorizon : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: isSelected ? OrbitColors.blueHorizon : OrbitColors.textMuted),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? OrbitColors.blueHorizon : OrbitColors.textSecondary,
              ),
            ),
            if (badgeCount != null && badgeCount > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: OrbitColors.warning,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$badgeCount',
                  style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActiveTabContent(List<SupervisionMeeting> allMeetings, List<SupervisionMeeting> scheduledMeetings) {
    switch (_activeTab) {
      case 0:
        return _buildScheduleTab();
      case 1:
        return _buildCompleteMinutesTab(scheduledMeetings);
      case 2:
      default:
        return _buildHistoryTab(allMeetings);
    }
  }

  Widget _buildScheduleTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OrbitCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SESSION DETAILS & TIMING', style: OrbitTypography.subsectionTitle()),
              const SizedBox(height: OrbitSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Date', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _selectedDate,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(const Duration(days: 180)),
                            );
                            if (picked != null) {
                              setState(() => _selectedDate = picked);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              border: Border.all(color: OrbitColors.border),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                const Icon(Icons.calendar_month_outlined, size: 18, color: OrbitColors.blueHorizon),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Time', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: _selectedTime,
                            );
                            if (picked != null) {
                              setState(() => _selectedTime = picked);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              border: Border.all(color: OrbitColors.border),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(_selectedTime.format(context), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                const Icon(Icons.access_time, size: 18, color: OrbitColors.blueHorizon),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Format', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: _meetingFormat,
                          decoration: const InputDecoration(
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'Online (MS Teams)', child: Text('Online (MS Teams)')),
                            DropdownMenuItem(value: 'Online (Google Meet)', child: Text('Online (Google Meet)')),
                            DropdownMenuItem(value: 'Physical (OUM Main Campus)', child: Text('Physical (OUM Main)')),
                            DropdownMenuItem(value: 'Hybrid', child: Text('Hybrid')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _meetingFormat = v);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: OrbitSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Meeting Link / Location Room', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _locationLinkController,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Padding(
                    padding: const EdgeInsets.only(top: 22),
                    child: OutlinedButton.icon(
                      onPressed: _generateMeetingLink,
                      icon: const Icon(Icons.auto_awesome, size: 14),
                      label: const Text('Generate Link'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: OrbitSpacing.md),
        OrbitCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('AGENDA & FOCUS AREAS', style: OrbitTypography.subsectionTitle()),
              const SizedBox(height: OrbitSpacing.sm),
              TextField(
                controller: _agendaController,
                maxLines: 4,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Outline discussion topics, submitted chapter sections, or milestones to review...',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCompleteMinutesTab(List<SupervisionMeeting> scheduledMeetings) {
    if (scheduledMeetings.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Column(
            children: [
              const Icon(Icons.check_circle_outline, size: 48, color: OrbitColors.success),
              const SizedBox(height: 12),
              Text('No Pending Scheduled Meetings', style: OrbitTypography.subsectionTitle()),
              const SizedBox(height: 6),
              const Text('All supervision sessions have been logged with minutes or none are scheduled.', style: TextStyle(color: OrbitColors.textMuted)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => setState(() => _activeTab = 0),
                child: const Text('Schedule a New Session'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OrbitCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SELECT SCHEDULED MEETING', style: OrbitTypography.subsectionTitle()),
              const SizedBox(height: OrbitSpacing.sm),
              DropdownButtonFormField<SupervisionMeeting>(
                initialValue: _selectedMeetingToComplete ?? scheduledMeetings.first,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                items: scheduledMeetings.map((m) {
                  return DropdownMenuItem<SupervisionMeeting>(
                    value: m,
                    child: Text('${m.dateTime.day}/${m.dateTime.month}/${m.dateTime.year} · ${m.format} — ${m.agenda}', overflow: TextOverflow.ellipsis),
                  );
                }).toList(),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _selectedMeetingToComplete = v);
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: OrbitSpacing.md),
        OrbitCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('DISCUSSION MINUTES & DECISIONS', style: OrbitTypography.subsectionTitle()),
              const SizedBox(height: OrbitSpacing.sm),
              TextField(
                controller: _minutesController,
                maxLines: 4,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Record key discussion points, supervisor recommendations, methodology critiques...',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: OrbitSpacing.md),
        OrbitCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ACTION ITEMS FOR CANDIDATE', style: OrbitTypography.subsectionTitle()),
              const SizedBox(height: OrbitSpacing.sm),
              TextField(
                controller: _actionItemsController,
                maxLines: 3,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'List actionable items (one per line)...',
                ),
              ),
              const SizedBox(height: OrbitSpacing.md),
              Text('NEXT MILESTONE TARGET', style: OrbitTypography.subsectionTitle()),
              const SizedBox(height: OrbitSpacing.sm),
              TextField(
                controller: _nextMilestoneController,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'e.g., Chapter 2 complete draft submission prior to next session',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: OrbitSpacing.md),
        CheckboxListTile(
          value: _supervisorSignoff,
          onChanged: (v) => setState(() => _supervisorSignoff = v ?? false),
          title: const Text('I confirm this record reflects the official discussion and agreed milestones.', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
          subtitle: const Text('This log will be appended to the candidate\'s PGR03 monitoring audit trail.', style: TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }

  Widget _buildHistoryTab(List<SupervisionMeeting> meetings) {
    if (meetings.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: Text('No supervision meeting history recorded for this candidate.', style: TextStyle(color: OrbitColors.textMuted)),
        ),
      );
    }

    return Column(
      children: meetings.map((m) {
        final isCompleted = m.status == 'Completed';
        return Container(
          margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
          child: OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          isCompleted ? Icons.check_circle_rounded : Icons.schedule_rounded,
                          size: 18,
                          color: isCompleted ? OrbitColors.success : OrbitColors.warning,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${m.dateTime.day}/${m.dateTime.month}/${m.dateTime.year} at ${m.dateTime.hour.toString().padLeft(2, '0')}:${m.dateTime.minute.toString().padLeft(2, '0')}',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        OrbitBadge(
                          label: m.format,
                          variant: OrbitBadgeVariant.secondary,
                        ),
                        const SizedBox(width: 6),
                        OrbitBadge(
                          label: m.status,
                          variant: isCompleted ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Agenda: ${m.agenda}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                if (m.locationOrLink != null && m.locationOrLink!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text('Location / Link: ${m.locationOrLink}', style: OrbitTypography.bodySmall(color: OrbitColors.blueHorizon).copyWith(fontSize: 11)),
                ],
                if (isCompleted && m.minutes != null) ...[
                  const Divider(height: 20),
                  Text('MINUTES:', style: OrbitTypography.tableHeader(color: OrbitColors.blueHorizon)),
                  const SizedBox(height: 4),
                  Text(m.minutes!, style: const TextStyle(fontSize: 12, color: OrbitColors.textPrimary)),
                  if (m.actionItems.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('ACTION ITEMS:', style: OrbitTypography.tableHeader(color: OrbitColors.textMuted)),
                    const SizedBox(height: 4),
                    ...m.actionItems.map((item) => Padding(
                          padding: const EdgeInsets.only(left: 8, bottom: 2),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('• ', style: TextStyle(fontWeight: FontWeight.w800)),
                              Expanded(child: Text(item, style: const TextStyle(fontSize: 11.5))),
                            ],
                          ),
                        )),
                  ],
                  if (m.nextMilestoneTarget != null) ...[
                    const SizedBox(height: 6),
                    Text('Next Milestone: ${m.nextMilestoneTarget}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: OrbitColors.success)),
                  ],
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
