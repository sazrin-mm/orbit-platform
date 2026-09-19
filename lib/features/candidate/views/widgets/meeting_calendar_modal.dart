import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../models/candidate_models.dart';

/// Interactive Monthly Calendar Modal for requesting and scheduling online supervision meetings.
class MeetingCalendarModal extends StatefulWidget {
  const MeetingCalendarModal({
    super.key,
    required this.mainSupervisor,
    required this.coSupervisor,
    required this.candidateName,
    required this.existingMeetings,
    this.onMeetingRequested,
  });

  final String mainSupervisor;
  final String coSupervisor;
  final String candidateName;
  final List<SupervisionMeetingProposal> existingMeetings;
  final ValueChanged<SupervisionMeetingProposal>? onMeetingRequested;

  static Future<void> show(
    BuildContext context, {
    required String mainSupervisor,
    required String coSupervisor,
    required String candidateName,
    required List<SupervisionMeetingProposal> existingMeetings,
    ValueChanged<SupervisionMeetingProposal>? onMeetingRequested,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => MeetingCalendarModal(
        mainSupervisor: mainSupervisor,
        coSupervisor: coSupervisor,
        candidateName: candidateName,
        existingMeetings: existingMeetings,
        onMeetingRequested: onMeetingRequested,
      ),
    );
  }

  @override
  State<MeetingCalendarModal> createState() => _MeetingCalendarModalState();
}

class _MeetingCalendarModalState extends State<MeetingCalendarModal> {
  DateTime _currentMonth = DateTime(2026, 9, 1);
  late DateTime _selectedDate;
  String _selectedTimeSlot = '02:30 PM - 03:30 PM (MYT)';
  final TextEditingController _purposeController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  String? _errorMessage;

  final List<String> _timeSlots = [
    '09:30 AM - 10:30 AM (MYT)',
    '11:00 AM - 12:00 PM (MYT)',
    '02:30 PM - 03:30 PM (MYT)',
    '04:00 PM - 05:00 PM (MYT)',
    '08:00 PM - 09:00 PM (MYT)',
  ];

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime(2026, 9, 24);
  }

  @override
  void dispose() {
    _purposeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _previousMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1, 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 1);
    });
  }

  String _formatMonthYear(DateTime dt) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[dt.month - 1]} ${dt.year}';
  }

  void _submitRequest() {
    final purpose = _purposeController.text.trim();
    if (purpose.isEmpty) {
      setState(() => _errorMessage = 'Please enter a purpose or agenda for the supervision meeting.');
      return;
    }

    final formattedDate =
        '${_selectedDate.day.toString().padLeft(2, '0')} ${_formatMonthYear(_selectedDate).split(' ')[0].substring(0, 3)} ${_selectedDate.year}';

    final newMeeting = SupervisionMeetingProposal(
      id: 'mtg_${DateTime.now().millisecondsSinceEpoch}',
      title: purpose,
      date: formattedDate,
      time: _selectedTimeSlot,
      purpose: purpose,
      status: 'Requested',
      proposedBy: widget.candidateName,
      attendees: [
        widget.candidateName,
        '${widget.mainSupervisor} (Main)',
        '${widget.coSupervisor} (Co)',
      ],
      calendarDate: _selectedDate,
      googleCalendarSynced: true,
      supervisorNotes: _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null,
    );

    widget.onMeetingRequested?.call(newMeeting);

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Supervision meeting requested for $formattedDate ($_selectedTimeSlot).'),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 0).day;
    final firstWeekday = DateTime(_currentMonth.year, _currentMonth.month, 1).weekday; // 1 = Mon, 7 = Sun

    return OrbitWindowModal(
        title: 'Supervision Meeting Calendar & Scheduler',
        subtitle: 'Supervisors: ${widget.mainSupervisor} (Main) · ${widget.coSupervisor} (Co)',
        titleIcon: Icons.calendar_month_rounded,
        statusBadge: 'Google Calendar Ready',
        statusBadgeVariant: OrbitBadgeVariant.info,
        normalMaxWidth: 860,
        normalMaxHeight: 820,
        body: SelectionArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(OrbitSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                        color: OrbitColors.critical.withValues(alpha: 0.1),
                        borderRadius: OrbitSpacing.borderRadiusMd,
                        border: Border.all(color: OrbitColors.critical.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded, color: OrbitColors.critical, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(_errorMessage!, style: const TextStyle(color: OrbitColors.critical, fontSize: 12)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                  ],

                  // Calendar & Time Selector Grid
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Monthly Calendar Widget
                      Expanded(
                        flex: 3,
                        child: OrbitCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('CALENDAR NAVIGATION', style: OrbitTypography.tableHeader()),
                              const SizedBox(height: 8),
                              // Month Header with Nav
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.chevron_left_rounded),
                                    onPressed: _previousMonth,
                                    tooltip: 'Previous month',
                                  ),
                                  Text(
                                    _formatMonthYear(_currentMonth),
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.chevron_right_rounded),
                                    onPressed: _nextMonth,
                                    tooltip: 'Next month',
                                  ),
                                ],
                              ),
                              const Divider(height: OrbitSpacing.md),

                              // Day of Week Headers
                              Row(
                                children: const [
                                  Expanded(child: Center(child: Text('Mo', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: OrbitColors.textMuted)))),
                                  Expanded(child: Center(child: Text('Tu', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: OrbitColors.textMuted)))),
                                  Expanded(child: Center(child: Text('We', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: OrbitColors.textMuted)))),
                                  Expanded(child: Center(child: Text('Th', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: OrbitColors.textMuted)))),
                                  Expanded(child: Center(child: Text('Fr', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: OrbitColors.textMuted)))),
                                  Expanded(child: Center(child: Text('Sa', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: OrbitColors.textDisabled)))),
                                  Expanded(child: Center(child: Text('Su', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: OrbitColors.textDisabled)))),
                                ],
                              ),
                              const SizedBox(height: 8),

                              // Calendar Days Grid
                              _buildCalendarDaysGrid(daysInMonth, firstWeekday),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(width: OrbitSpacing.md),

                      // Time Slot & Details Selector
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            OrbitCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('PROPOSED MEETING TIME', style: OrbitTypography.tableHeader()),
                                  const SizedBox(height: 6),
                                  Text('SELECTED DATE', style: OrbitTypography.tableHeader(color: OrbitColors.textMuted)),
                                  const SizedBox(height: 4),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: OrbitColors.surfaceSubdued,
                                      borderRadius: OrbitSpacing.borderRadiusSm,
                                      border: Border.all(color: OrbitColors.border),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.event_rounded, size: 16, color: OrbitColors.blueHorizon),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            '${_selectedDate.day} ${_formatMonthYear(_selectedDate)}',
                                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: OrbitSpacing.md),

                                  Text('PREFERRED TIME SLOT', style: OrbitTypography.tableHeader(color: OrbitColors.textMuted)),
                                  const SizedBox(height: 6),
                                  ..._timeSlots.map((slot) {
                                    final isSelected = _selectedTimeSlot == slot;
                                    return InkWell(
                                      onTap: () => setState(() => _selectedTimeSlot = slot),
                                      borderRadius: OrbitSpacing.borderRadiusSm,
                                      child: Container(
                                        margin: const EdgeInsets.only(bottom: 6),
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: isSelected ? OrbitColors.blueHorizon.withValues(alpha: 0.1) : OrbitColors.surface,
                                          borderRadius: OrbitSpacing.borderRadiusSm,
                                          border: Border.all(
                                            color: isSelected ? OrbitColors.blueHorizon : OrbitColors.border,
                                            width: isSelected ? 1.5 : 1.0,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
                                              size: 16,
                                              color: isSelected ? OrbitColors.blueHorizon : OrbitColors.textMuted,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                slot,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                                  color: isSelected ? OrbitColors.blueHorizon : OrbitColors.textPrimary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: OrbitSpacing.md),

                  // Purpose & Notes Card
                  OrbitCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('PURPOSE & MEETING AGENDA', style: OrbitTypography.tableHeader()),
                        const SizedBox(height: 4),
                        TextField(
                          controller: _purposeController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            hintText: 'e.g., Final review of Proposal Defence presentation slides and Chapter 3 methodology instruments...',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: OrbitSpacing.md),
                        Text('OPTIONAL PREPARATION NOTES / ATTACHMENT DETAILS', style: OrbitTypography.tableHeader()),
                        const SizedBox(height: 4),
                        TextField(
                          controller: _notesController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            hintText: 'e.g., Draft v3 uploaded in submission tray; slides shared via Google Drive link.',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: OrbitSpacing.md),

                  // Existing Scheduled Meetings Section
                  OrbitCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.history_rounded, size: 16, color: OrbitColors.blueHorizon),
                            const SizedBox(width: 6),
                            Text('EXISTING SUPERVISION MEETINGS & STATUS', style: OrbitTypography.subsectionTitle()),
                            const Spacer(),
                            OrbitBadge(label: '${widget.existingMeetings.length} Total', variant: OrbitBadgeVariant.secondary),
                          ],
                        ),
                        const Divider(height: OrbitSpacing.md),
                        if (widget.existingMeetings.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text('No previous meetings recorded.', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
                          )
                        else
                          ...widget.existingMeetings.map((m) => Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(OrbitSpacing.sm),
                                decoration: BoxDecoration(
                                  color: OrbitColors.surfaceSubdued,
                                  borderRadius: OrbitSpacing.borderRadiusSm,
                                  border: Border.all(color: OrbitColors.border),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.event_available_outlined, size: 18, color: OrbitColors.blueHorizon),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(m.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                                          Text('${m.date} · ${m.time}', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
                                        ],
                                      ),
                                    ),
                                    OrbitBadge(
                                      label: m.status,
                                      variant: m.status == 'Confirmed'
                                          ? OrbitBadgeVariant.success
                                          : (m.status == 'Requested' ? OrbitBadgeVariant.warning : OrbitBadgeVariant.secondary),
                                    ),
                                  ],
                                ),
                              )),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        footer: Container(
          padding: const EdgeInsets.all(OrbitSpacing.lg),
          decoration: const BoxDecoration(
            color: OrbitColors.surfaceSubdued,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
            border: Border(top: BorderSide(color: OrbitColors.border)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: OrbitSpacing.md),
              ElevatedButton.icon(
                key: const Key('meeting_calendar_send_request_button'),
                onPressed: _submitRequest,
                icon: const Icon(Icons.send_rounded, size: 16),
                label: const Text('Send Meeting Request'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.blueHorizon,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                ),
              ),
            ],
          ),
        ),
      );
  }

  Widget _buildCalendarDaysGrid(int daysInMonth, int firstWeekday) {
    final cells = <Widget>[];

    // Blank cells before first day (Monday = 1)
    for (int i = 1; i < firstWeekday; i++) {
      cells.add(const SizedBox(height: 36));
    }

    // Days of month
    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(_currentMonth.year, _currentMonth.month, day);
      final isSelected = _selectedDate.year == date.year &&
          _selectedDate.month == date.month &&
          _selectedDate.day == date.day;

      final hasMeeting = widget.existingMeetings.any((m) {
        if (m.calendarDate != null) {
          return m.calendarDate!.year == date.year &&
              m.calendarDate!.month == date.month &&
              m.calendarDate!.day == date.day;
        }
        return m.date.contains('$day') && m.date.toLowerCase().contains(_formatMonthYear(date).split(' ')[0].substring(0, 3).toLowerCase());
      });

      cells.add(
        InkWell(
          onTap: () => setState(() => _selectedDate = date),
          borderRadius: OrbitSpacing.borderRadiusSm,
          child: Container(
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected
                  ? OrbitColors.blueHorizon
                  : (hasMeeting ? OrbitColors.blueHorizon.withValues(alpha: 0.1) : Colors.transparent),
              borderRadius: OrbitSpacing.borderRadiusSm,
              border: isSelected
                  ? Border.all(color: OrbitColors.blueHorizon, width: 1.5)
                  : (hasMeeting ? Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.4)) : null),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  '$day',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: isSelected || hasMeeting ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? Colors.white
                        : (hasMeeting ? OrbitColors.blueHorizon : OrbitColors.textPrimary),
                  ),
                ),
                if (hasMeeting && !isSelected)
                  Positioned(
                    bottom: 2,
                    child: Container(
                      width: 4,
                      height: 4,
                      decoration: const BoxDecoration(
                        color: OrbitColors.blueHorizon,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 4,
      crossAxisSpacing: 4,
      childAspectRatio: 1.1,
      children: cells,
    );
  }
}
