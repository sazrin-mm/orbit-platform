import 'package:flutter/material.dart';
import '../../../../../design_system/orbit_colors.dart';
import '../../../../../shared/widgets/orbit_badge.dart';

/// Result returned from SessionAvailabilityCalendarDialog
class SessionDateTimeSelection {
  const SessionDateTimeSelection({
    required this.date,
    required this.dateString,
    required this.timeString,
  });

  final DateTime date;
  final String dateString; // YYYY-MM-DD
  final String timeString; // e.g. 10:00 AM
}

/// Mock scheduled session item for calendar day inspection
class CalendarScheduledSession {
  const CalendarScheduledSession({
    required this.date,
    required this.time,
    required this.candidateName,
    required this.candidateId,
    required this.sessionType,
    required this.faculty,
    required this.chairperson,
    required this.venue,
    this.isInstitutionalConflict = false,
  });

  final String date; // YYYY-MM-DD
  final String time;
  final String candidateName;
  final String candidateId;
  final String sessionType; // 'Proposal Defence' | 'Viva Voce' | 'Institutional Meeting'
  final String faculty;
  final String chairperson;
  final String venue;
  final bool isInstitutionalConflict;
}

/// Dedicated Operational Availability Calendar Dialog
class SessionAvailabilityCalendarDialog extends StatefulWidget {
  const SessionAvailabilityCalendarDialog({
    super.key,
    this.initialDate,
    this.initialTime,
    this.candidateName,
    this.sessionType = 'Session',
  });

  final DateTime? initialDate;
  final String? initialTime;
  final String? candidateName;
  final String sessionType;

  static Future<SessionDateTimeSelection?> show(
    BuildContext context, {
    DateTime? initialDate,
    String? initialTime,
    String? candidateName,
    String sessionType = 'Session',
  }) {
    return showDialog<SessionDateTimeSelection>(
      context: context,
      barrierDismissible: true,
      builder: (context) => SessionAvailabilityCalendarDialog(
        initialDate: initialDate,
        initialTime: initialTime,
        candidateName: candidateName,
        sessionType: sessionType,
      ),
    );
  }

  @override
  State<SessionAvailabilityCalendarDialog> createState() =>
      _SessionAvailabilityCalendarDialogState();
}

class _SessionAvailabilityCalendarDialogState
    extends State<SessionAvailabilityCalendarDialog> {
  late DateTime _displayedMonth;
  late DateTime _selectedDate;
  late String _selectedTime;

  // Curated mock schedule database of institutional meetings and other candidate sessions
  static const List<CalendarScheduledSession> _knownSessions = [
    CalendarScheduledSession(
      date: '2026-09-15',
      time: '09:00 AM - 01:00 PM',
      candidateName: 'Postgraduate Committee (PGC)',
      candidateId: 'PGC-09/2026',
      sessionType: 'Institutional Meeting',
      faculty: 'OUM Graduate Centre',
      chairperson: 'Prof. Dr. Chairperson (Dean)',
      venue: 'Senate Room / Google Meet',
      isInstitutionalConflict: true,
    ),
    CalendarScheduledSession(
      date: '2026-09-17',
      time: '02:30 PM - 05:30 PM',
      candidateName: 'MJPAU Committee Meeting',
      candidateId: 'MJPAU-03/2026',
      sessionType: 'Institutional Meeting',
      faculty: 'Academic Governance Secretariat',
      chairperson: 'Vice-Chancellor / Dean OUMGC',
      venue: 'Main Governance Boardroom',
      isInstitutionalConflict: true,
    ),
    CalendarScheduledSession(
      date: '2026-09-18',
      time: '10:00 AM - 12:30 PM',
      candidateName: 'Priya Subramaniam',
      candidateId: 'CAND-8823',
      sessionType: 'Viva Voce',
      faculty: 'Faculty of Education (FoE)',
      chairperson: 'Prof. Dr. Ahmad Zakaria',
      venue: 'Virtual Room 02 (Google Meet)',
    ),
    CalendarScheduledSession(
      date: '2026-10-15',
      time: '09:30 AM - 01:00 PM',
      candidateName: 'OUM Senate Meeting Bil. 04/2026',
      candidateId: 'SENATE-04',
      sessionType: 'Institutional Meeting',
      faculty: 'University Senate',
      chairperson: 'President / Vice-Chancellor',
      venue: 'Grand Boardroom',
      isInstitutionalConflict: true,
    ),
    CalendarScheduledSession(
      date: '2026-10-22',
      time: '02:30 PM - 04:30 PM',
      candidateName: 'Harun bin Mat',
      candidateId: 'CAND-8822',
      sessionType: 'Proposal Defence',
      faculty: 'Faculty of Technology & Applied Sciences (FTAS)',
      chairperson: 'Assoc. Prof. Dr. Dean FTAS',
      venue: 'Virtual Room 01 (Google Meet)',
    ),
    CalendarScheduledSession(
      date: '2026-11-12',
      time: '10:00 AM - 12:30 PM',
      candidateName: 'Chong Mei Ling',
      candidateId: 'CAND-8821',
      sessionType: 'Proposal Defence',
      faculty: 'Faculty of Education (FoE)',
      chairperson: 'Prof. Dr. Siti Hawa',
      venue: 'Virtual Room 03 (Google Meet)',
    ),
  ];

  static const List<String> _quickTimeSlots = [
    '09:30 AM',
    '10:00 AM',
    '11:00 AM',
    '02:30 PM',
    '03:00 PM',
    '04:00 PM',
  ];

  @override
  void initState() {
    super.initState();
    final initial = widget.initialDate ?? DateTime(2026, 10, 20);
    _selectedDate = DateTime(initial.year, initial.month, initial.day);
    _displayedMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
    _selectedTime = widget.initialTime ?? '10:00 AM';
  }

  void _prevMonth() {
    setState(() {
      _displayedMonth = DateTime(_displayedMonth.year, _displayedMonth.month - 1, 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _displayedMonth = DateTime(_displayedMonth.year, _displayedMonth.month + 1, 1);
    });
  }

  String _formatDate(DateTime d) {
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  String _formatDateTitle(DateTime d) {
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    final dayName = days[d.weekday - 1];
    final monthName = months[d.month - 1];
    return '$dayName, ${d.day} $monthName ${d.year}';
  }

  String _formatMonthYear(DateTime d) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[d.month - 1]} ${d.year}';
  }

  List<CalendarScheduledSession> _getSessionsForDate(DateTime date) {
    final dStr = _formatDate(date);
    return _knownSessions.where((s) => s.date == dStr).toList();
  }

  @override
  Widget build(BuildContext context) {
    final sessionsOnSelected = _getSessionsForDate(_selectedDate);
    final hasConflict = sessionsOnSelected.any((s) => s.isInstitutionalConflict);
    final hasOtherSessions = sessionsOnSelected.any((s) => !s.isInstitutionalConflict);
    final isWeekend = _selectedDate.weekday == DateTime.saturday || _selectedDate.weekday == DateTime.sunday;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: SelectionArea(
        child: Container(
          width: 960,
          constraints: const BoxConstraints(maxHeight: 720),
          color: OrbitColors.surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Dialog Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: const BoxDecoration(
                  color: OrbitColors.surfaceSubdued,
                  border: Border(bottom: BorderSide(color: OrbitColors.border)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: OrbitColors.blueHorizon.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.calendar_month_rounded,
                        color: OrbitColors.blueHorizon,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'Operational Availability Calendar',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: OrbitColors.textPrimary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              OrbitBadge(
                                label: widget.sessionType,
                                variant: OrbitBadgeVariant.primary,
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.candidateName != null
                                ? 'Coordinate examination session for ${widget.candidateName} against institutional schedule & panel availability'
                                : 'Select session date and time with real-time clash and institutional meeting detection',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: OrbitColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Close',
                    ),
                  ],
                ),
              ),

              // 2. Main Master-Detail Body
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Left Column: Interactive Month Calendar
                    Expanded(
                      flex: 5,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: const BoxDecoration(
                          border: Border(right: BorderSide(color: OrbitColors.border)),
                        ),
                        child: Column(
                          children: [
                            // Month Navigation Header
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _prevMonth,
                                  icon: const Icon(Icons.chevron_left_rounded, size: 16),
                                  label: const Text('Prev', style: TextStyle(fontSize: 11)),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ),
                                Text(
                                  _formatMonthYear(_displayedMonth),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: OrbitColors.textPrimary,
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _nextMonth,
                                  icon: const Icon(Icons.chevron_right_rounded, size: 16),
                                  label: const Text('Next', style: TextStyle(fontSize: 11)),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Day of Week Header
                            Row(
                              children: const [
                                _DayOfWeekHeader(label: 'Mon'),
                                _DayOfWeekHeader(label: 'Tue'),
                                _DayOfWeekHeader(label: 'Wed'),
                                _DayOfWeekHeader(label: 'Thu'),
                                _DayOfWeekHeader(label: 'Fri'),
                                _DayOfWeekHeader(label: 'Sat', isWeekend: true),
                                _DayOfWeekHeader(label: 'Sun', isWeekend: true),
                              ],
                            ),
                            const Divider(height: 12),

                            // Calendar Days Grid
                            Expanded(
                              child: _buildMonthGrid(),
                            ),

                            // Legend
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 12,
                              runSpacing: 4,
                              children: const [
                                _LegendItem(color: OrbitColors.success, label: 'Available'),
                                _LegendItem(color: OrbitColors.blueHorizon, label: 'Session Scheduled'),
                                _LegendItem(color: OrbitColors.critical, label: 'Conflict / Meeting'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Right Column: Date Details, Scheduled Sessions & Time Selection
                    Expanded(
                      flex: 5,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Selected Date Title
                            Row(
                              children: [
                                const Icon(Icons.event_available_rounded, size: 18, color: OrbitColors.blueHorizon),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _formatDateTitle(_selectedDate),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: OrbitColors.textPrimary,
                                    ),
                                  ),
                                ),
                                Text(
                                  _formatDate(_selectedDate),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: OrbitColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Availability Status Banner
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: hasConflict
                                    ? OrbitColors.critical.withValues(alpha: 0.1)
                                    : (isWeekend
                                        ? OrbitColors.surfaceSubdued
                                        : (hasOtherSessions
                                            ? OrbitColors.blueHorizon.withValues(alpha: 0.08)
                                            : OrbitColors.success.withValues(alpha: 0.1))),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: hasConflict
                                      ? OrbitColors.critical.withValues(alpha: 0.3)
                                      : (isWeekend
                                          ? OrbitColors.border
                                          : (hasOtherSessions
                                              ? OrbitColors.blueHorizon.withValues(alpha: 0.3)
                                              : OrbitColors.success.withValues(alpha: 0.3))),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    hasConflict
                                        ? Icons.error_outline_rounded
                                        : (isWeekend
                                            ? Icons.info_outline_rounded
                                            : (hasOtherSessions
                                                ? Icons.info_rounded
                                                : Icons.check_circle_outline_rounded)),
                                    size: 16,
                                    color: hasConflict
                                        ? OrbitColors.critical
                                        : (isWeekend
                                            ? OrbitColors.textMuted
                                            : (hasOtherSessions
                                                ? OrbitColors.blueHorizon
                                                : OrbitColors.success)),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      hasConflict
                                          ? 'Clash Detected: Institutional meeting scheduled on this date.'
                                          : (isWeekend
                                              ? 'Weekend (Non-Working Day) — Institutional coordination recommended.'
                                              : (hasOtherSessions
                                                  ? 'Slot Partially Booked: Session exists, check time availability.'
                                                  : 'Full Slot Available: No conflicting sessions or institutional meetings.')),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: hasConflict
                                            ? OrbitColors.critical
                                            : (isWeekend
                                                ? OrbitColors.textMuted
                                                : (hasOtherSessions
                                                    ? OrbitColors.blueHorizon
                                                    : OrbitColors.success)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Scheduled Sessions on Selected Date
                            const Text(
                              'SCHEDULED SESSIONS & MEETINGS',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                                color: OrbitColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 6),
                            if (sessionsOnSelected.isEmpty)
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: OrbitColors.surfaceSubdued.withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: OrbitColors.border),
                                ),
                                child: Row(
                                  children: const [
                                    Icon(Icons.event_available_rounded, size: 16, color: OrbitColors.success),
                                    SizedBox(width: 8),
                                    Text(
                                      'No sessions scheduled on this day. Schedule is completely clear.',
                                      style: TextStyle(fontSize: 11, color: OrbitColors.textSecondary),
                                    ),
                                  ],
                                ),
                              )
                            else
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: sessionsOnSelected.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 6),
                                itemBuilder: (context, idx) {
                                  final s = sessionsOnSelected[idx];
                                  return Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: s.isInstitutionalConflict
                                          ? OrbitColors.critical.withValues(alpha: 0.05)
                                          : OrbitColors.surfaceSubdued,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: s.isInstitutionalConflict
                                            ? OrbitColors.critical.withValues(alpha: 0.25)
                                            : OrbitColors.border,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            OrbitBadge(
                                              label: s.sessionType,
                                              variant: s.isInstitutionalConflict
                                                  ? OrbitBadgeVariant.critical
                                                  : OrbitBadgeVariant.primary,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                s.candidateName,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: OrbitColors.textPrimary,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              s.time,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: OrbitColors.blueHorizon,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${s.faculty} • Chair: ${s.chairperson}',
                                          style: const TextStyle(fontSize: 10.5, color: OrbitColors.textSecondary),
                                        ),
                                        Text(
                                          'Venue: ${s.venue}',
                                          style: const TextStyle(fontSize: 10, color: OrbitColors.textMuted),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            const SizedBox(height: 16),

                            // Time Slot Selection
                            const Text(
                              'SESSION TIME SLOT',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                                color: OrbitColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: _quickTimeSlots.map((time) {
                                final isSelected = _selectedTime == time;
                                return ChoiceChip(
                                  label: Text(
                                    time,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                      color: isSelected ? Colors.white : OrbitColors.textPrimary,
                                    ),
                                  ),
                                  selected: isSelected,
                                  selectedColor: OrbitColors.blueHorizon,
                                  backgroundColor: OrbitColors.surfaceSubdued,
                                  onSelected: (_) {
                                    setState(() {
                                      _selectedTime = time;
                                    });
                                  },
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 8),

                            // Custom Time Picker Row
                            Row(
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    final picked = await showTimePicker(
                                      context: context,
                                      initialTime: const TimeOfDay(hour: 10, minute: 0),
                                    );
                                    if (picked != null) {
                                      final hour = picked.hourOfPeriod == 0 ? 12 : picked.hourOfPeriod;
                                      final minute = picked.minute.toString().padLeft(2, '0');
                                      final period = picked.period == DayPeriod.am ? 'AM' : 'PM';
                                      setState(() {
                                        _selectedTime = '${hour.toString().padLeft(2, '0')}:$minute $period';
                                      });
                                    }
                                  },
                                  icon: const Icon(Icons.access_time_rounded, size: 14),
                                  label: const Text('Pick Custom Time', style: TextStyle(fontSize: 11)),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Selected: $_selectedTime',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: OrbitColors.blueHorizon,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 3. Dialog Action Footer
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: const BoxDecoration(
                  color: OrbitColors.surfaceSubdued,
                  border: Border(top: BorderSide(color: OrbitColors.border)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Selected: ${_formatDate(_selectedDate)} at $_selectedTime',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: OrbitColors.textPrimary,
                      ),
                    ),
                    Row(
                      children: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: () {
                            final result = SessionDateTimeSelection(
                              date: _selectedDate,
                              dateString: _formatDate(_selectedDate),
                              timeString: _selectedTime,
                            );
                            Navigator.of(context).pop(result);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: OrbitColors.blueHorizon,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          ),
                          icon: const Icon(Icons.check_rounded, size: 16),
                          label: const Text(
                            'Apply Date & Time',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMonthGrid() {
    final firstDayOfMonth = DateTime(_displayedMonth.year, _displayedMonth.month, 1);
    final daysInMonth = DateTime(_displayedMonth.year, _displayedMonth.month + 1, 0).day;
    final int startingWeekday = firstDayOfMonth.weekday; // 1 = Monday, 7 = Sunday

    final List<Widget> dayWidgets = [];

    // Empty lead cells
    for (int i = 1; i < startingWeekday; i++) {
      dayWidgets.add(const SizedBox.shrink());
    }

    // Days in current month
    for (int day = 1; day <= daysInMonth; day++) {
      final currentDay = DateTime(_displayedMonth.year, _displayedMonth.month, day);
      final isSelected = _selectedDate.year == currentDay.year &&
          _selectedDate.month == currentDay.month &&
          _selectedDate.day == currentDay.day;
      final sessions = _getSessionsForDate(currentDay);
      final hasConflict = sessions.any((s) => s.isInstitutionalConflict);
      final hasSession = sessions.any((s) => !s.isInstitutionalConflict);
      final isWeekend = currentDay.weekday == DateTime.saturday || currentDay.weekday == DateTime.sunday;

      dayWidgets.add(
        InkWell(
          onTap: () {
            setState(() {
              _selectedDate = currentDay;
            });
          },
          borderRadius: BorderRadius.circular(8),
          child: Container(
            decoration: BoxDecoration(
              color: isSelected
                  ? OrbitColors.blueHorizon.withValues(alpha: 0.15)
                  : (isWeekend ? OrbitColors.surfaceSubdued.withValues(alpha: 0.5) : Colors.transparent),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isSelected
                    ? OrbitColors.blueHorizon
                    : (hasConflict ? OrbitColors.critical.withValues(alpha: 0.3) : OrbitColors.border.withValues(alpha: 0.5)),
                width: isSelected ? 2 : 1,
              ),
            ),
            padding: const EdgeInsets.all(4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$day',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected
                        ? OrbitColors.blueHorizon
                        : (isWeekend ? OrbitColors.textMuted : OrbitColors.textPrimary),
                  ),
                ),
                if (hasConflict)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                    decoration: BoxDecoration(
                      color: OrbitColors.critical,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: const Text(
                      'MEETING',
                      style: TextStyle(fontSize: 8, fontWeight: FontWeight.w800, color: Colors.white),
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                    ),
                  )
                else if (hasSession)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                    decoration: BoxDecoration(
                      color: OrbitColors.blueHorizon,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: const Text(
                      'SESSION',
                      style: TextStyle(fontSize: 8, fontWeight: FontWeight.w800, color: Colors.white),
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                    ),
                  )
                else if (!isWeekend)
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: OrbitColors.success,
                      shape: BoxShape.circle,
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
      mainAxisSpacing: 4,
      crossAxisSpacing: 4,
      childAspectRatio: 1.1,
      physics: const NeverScrollableScrollPhysics(),
      children: dayWidgets,
    );
  }
}

class _DayOfWeekHeader extends StatelessWidget {
  const _DayOfWeekHeader({required this.label, this.isWeekend = false});

  final String label;
  final bool isWeekend;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: isWeekend ? OrbitColors.textMuted : OrbitColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: OrbitColors.textSecondary),
        ),
      ],
    );
  }
}
