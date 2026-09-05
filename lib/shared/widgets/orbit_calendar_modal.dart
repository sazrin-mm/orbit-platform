import 'package:flutter/material.dart';
import '../../design_system/orbit_colors.dart';
import '../../design_system/orbit_spacing.dart';
import '../../design_system/orbit_typography.dart';
import 'orbit_badge.dart';

enum CalendarEventType {
  meeting,
  workshop,
  training,
  proposalDefence,
  vivaVoce,
}

class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.title,
    required this.type,
    required this.date,
    required this.dayNumber,
    required this.time,
    required this.venue,
    required this.chairpersonOrHost,
    this.hasClash = false,
    this.clashDetails,
  });

  final String id;
  final String title;
  final CalendarEventType type;
  final String date;
  final int dayNumber;
  final String time;
  final String venue;
  final String chairpersonOrHost;
  final bool hasClash;
  final String? clashDetails;

  String get typeLabel {
    switch (type) {
      case CalendarEventType.meeting:
        return 'Meeting';
      case CalendarEventType.workshop:
        return 'Workshop';
      case CalendarEventType.training:
        return 'Training';
      case CalendarEventType.proposalDefence:
        return 'Proposal Defence';
      case CalendarEventType.vivaVoce:
        return 'Viva Voce';
    }
  }

  OrbitBadgeVariant get badgeVariant {
    switch (type) {
      case CalendarEventType.meeting:
        return OrbitBadgeVariant.primary;
      case CalendarEventType.workshop:
        return OrbitBadgeVariant.secondary;
      case CalendarEventType.training:
        return OrbitBadgeVariant.info;
      case CalendarEventType.proposalDefence:
        return OrbitBadgeVariant.primary;
      case CalendarEventType.vivaVoce:
        return OrbitBadgeVariant.violet;
    }
  }

  Color get color {
    switch (type) {
      case CalendarEventType.meeting:
        return OrbitColors.blueHorizon;
      case CalendarEventType.workshop:
        return OrbitColors.tealIlluminate;
      case CalendarEventType.training:
        return OrbitColors.sky;
      case CalendarEventType.proposalDefence:
        return OrbitColors.blueHorizon;
      case CalendarEventType.vivaVoce:
        return OrbitColors.muniraViolet;
    }
  }
}

/// Interactive Calendar & Schedule Management modal for ORBIT.
class OrbitCalendarModal extends StatefulWidget {
  const OrbitCalendarModal({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (context) => const OrbitCalendarModal(),
    );
  }

  @override
  State<OrbitCalendarModal> createState() => _OrbitCalendarModalState();
}

class _OrbitCalendarModalState extends State<OrbitCalendarModal> {
  String _activeFilter = 'All';
  int? _selectedDay = 15;

  static const List<String> filterChips = [
    'All',
    'Meetings',
    'Workshops',
    'Training',
    'PD',
    'Viva',
    'Clashes',
  ];

  static const List<CalendarEvent> mockEvents = [
    CalendarEvent(
      id: 'evt-01',
      title: 'Ahmad Razak - PhD Proposal Defence',
      type: CalendarEventType.proposalDefence,
      date: '15 Sep 2026',
      dayNumber: 15,
      time: '10:00 AM - 11:30 AM',
      venue: 'Online / Google Meet & OUMGC Room A',
      chairpersonOrHost: 'Prof. Dr. H. Sulaiman',
      hasClash: true,
      clashDetails:
          '⚠️ CLASH: Overlaps with Postgraduate Committee (PGC) Cycle 09/2026 Meeting (10:00 AM - 12:00 PM)',
    ),
    CalendarEvent(
      id: 'evt-02',
      title: 'Postgraduate Committee (PGC) Cycle 09/2026 Meeting',
      type: CalendarEventType.meeting,
      date: '15 Sep 2026',
      dayNumber: 15,
      time: '10:00 AM - 12:00 PM',
      venue: 'Senate Meeting Room 1 & Virtual',
      chairpersonOrHost: 'Prof. Dato’ Dr. Vice Chancellor',
      hasClash: true,
      clashDetails:
          '⚠️ CLASH: Overlaps with Ahmad Razak PhD Proposal Defence at 10:00 AM',
    ),
    CalendarEvent(
      id: 'evt-02b',
      title: 'Majlis Pengajian Akademik Universiti (MJPAU) Meeting 09/2026',
      type: CalendarEventType.meeting,
      date: '17 Sep 2026',
      dayNumber: 17,
      time: '09:30 AM - 01:00 PM',
      venue: 'Chancellery Main Boardroom & Hybrid Web',
      chairpersonOrHost: 'Prof. Dato’ Dr. President / Vice-Chancellor',
    ),
    CalendarEvent(
      id: 'evt-03',
      title: 'Priya Subramaniam - PhD Viva Voce',
      type: CalendarEventType.vivaVoce,
      date: '18 Sep 2026',
      dayNumber: 18,
      time: '02:30 PM - 04:30 PM',
      venue: 'OUMGC Examination Hall 2',
      chairpersonOrHost: 'Assoc. Prof. Dr. K. Lim',
    ),
    CalendarEvent(
      id: 'evt-04',
      title: 'Postgraduate Research Methodology Workshop',
      type: CalendarEventType.workshop,
      date: '22 Sep 2026',
      dayNumber: 22,
      time: '09:00 AM - 01:00 PM',
      venue: 'Auditorium Level 3 & Live Stream',
      chairpersonOrHost: 'Dr. Fauzi Rahman (Dean OUMGC)',
    ),
    CalendarEvent(
      id: 'evt-05',
      title: 'Supervisor Mentorship & Ethics Training',
      type: CalendarEventType.training,
      date: '25 Sep 2026',
      dayNumber: 25,
      time: '10:00 AM - 12:30 PM',
      venue: 'Training Lab 4 & Hybrid Web',
      chairpersonOrHost: 'OUM Academic Development ADC',
    ),
    CalendarEvent(
      id: 'evt-06',
      title: 'Tan Mei Ling - DBA Proposal Defence',
      type: CalendarEventType.proposalDefence,
      date: '28 Sep 2026',
      dayNumber: 28,
      time: '11:00 AM - 12:30 PM',
      venue: 'OUMGC Room B',
      chairpersonOrHost: 'Dr. Maryam Ibrahim',
    ),
  ];

  List<CalendarEvent> get filteredEvents {
    return mockEvents.where((e) {
      if (_activeFilter == 'All') return true;
      if (_activeFilter == 'Meetings') return e.type == CalendarEventType.meeting;
      if (_activeFilter == 'Workshops') return e.type == CalendarEventType.workshop;
      if (_activeFilter == 'Training') return e.type == CalendarEventType.training;
      if (_activeFilter == 'PD') return e.type == CalendarEventType.proposalDefence;
      if (_activeFilter == 'Viva') return e.type == CalendarEventType.vivaVoce;
      if (_activeFilter == 'Clashes') return e.hasClash;
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final dialogWidth = (size.width * 0.85).clamp(800.0, 1100.0);
    final dialogHeight = (size.height * 0.85).clamp(550.0, 720.0);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(OrbitSpacing.lg),
      child: Container(
        width: dialogWidth,
        height: dialogHeight,
        decoration: BoxDecoration(
          color: OrbitColors.surface,
          borderRadius: OrbitSpacing.borderRadiusLg,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
          border: Border.all(color: OrbitColors.border, width: 1),
        ),
        child: Column(
          children: [
            // Modal Header
            _buildModalHeader(context),
            const Divider(height: 1, color: OrbitColors.border),

            // Modal Body (Split: Calendar Grid on left, Agenda + Clash Panel on right)
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left Side: Calendar View & Filters (60%)
                  Expanded(
                    flex: 60,
                    child: Container(
                      padding: const EdgeInsets.all(OrbitSpacing.lg),
                      decoration: const BoxDecoration(
                        border: Border(
                          right: BorderSide(
                            color: OrbitColors.border,
                            width: 1,
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Filter Chips
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: filterChips.map((chip) {
                                final isSelected = _activeFilter == chip;
                                return Padding(
                                  padding: const EdgeInsets.only(
                                    right: OrbitSpacing.xs,
                                  ),
                                  child: ChoiceChip(
                                    label: Text(
                                      chip,
                                      style: OrbitTypography.badge(
                                        color: isSelected
                                            ? Colors.white
                                            : OrbitColors.textSecondary,
                                        fontWeight: isSelected
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                      ),
                                    ),
                                    selected: isSelected,
                                    selectedColor: chip == 'Clashes'
                                        ? OrbitColors.critical
                                        : OrbitColors.blueHorizon,
                                    backgroundColor:
                                        OrbitColors.surfaceSubdued,
                                    shape: RoundedRectangleBorder(
                                      borderRadius:
                                          OrbitSpacing.borderRadiusFull,
                                      side: BorderSide(
                                        color: isSelected
                                            ? (chip == 'Clashes'
                                                ? OrbitColors.critical
                                                : OrbitColors.blueHorizon)
                                            : OrbitColors.border,
                                        width: 1,
                                      ),
                                    ),
                                    onSelected: (_) {
                                      setState(() => _activeFilter = chip);
                                    },
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 0,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),

                          const SizedBox(height: OrbitSpacing.md),

                          // Month Title & Navigation
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'September 2026',
                                style: OrbitTypography.sectionTitle().copyWith(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      Icons.chevron_left_rounded,
                                      size: 20,
                                    ),
                                    onPressed: () {},
                                    splashRadius: 16,
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 20,
                                    ),
                                    onPressed: () {},
                                    splashRadius: 16,
                                  ),
                                ],
                              ),
                            ],
                          ),

                          const SizedBox(height: OrbitSpacing.xs),

                          // Calendar Grid (7 columns: Mon - Sun)
                          Expanded(
                            child: _buildMonthGrid(),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Right Side: Agenda & Clash Detection Triage (40%)
                  Expanded(
                    flex: 40,
                    child: Container(
                      color: OrbitColors.surfaceSubdued.withValues(alpha: 0.4),
                      padding: const EdgeInsets.all(OrbitSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Clash Alert Banner (Prominent)
                          Container(
                            padding: const EdgeInsets.all(OrbitSpacing.sm),
                            decoration: BoxDecoration(
                              color: OrbitColors.criticalLight,
                              borderRadius: OrbitSpacing.borderRadiusMd,
                              border: Border.all(
                                color: OrbitColors.criticalBorder,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  size: 18,
                                  color: OrbitColors.critical,
                                ),
                                const SizedBox(width: OrbitSpacing.xs),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '1 Schedule Clash Detected',
                                        style: OrbitTypography.bodySmall(
                                          color: OrbitColors.critical,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '15 Sep: PD Session overlaps with Research Governance Committee.',
                                        style: OrbitTypography.bodySmall(
                                          color: OrbitColors.critical,
                                        ).copyWith(fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: OrbitSpacing.md),

                          // Agenda Header
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Upcoming Agenda',
                                style: OrbitTypography.sectionTitle().copyWith(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              OrbitBadge(
                                label: '${filteredEvents.length} Events',
                                variant: OrbitBadgeVariant.primary,
                              ),
                            ],
                          ),

                          const SizedBox(height: OrbitSpacing.sm),

                          // Agenda Event List
                          Expanded(
                            child: ListView.separated(
                              itemCount: filteredEvents.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: OrbitSpacing.sm),
                              itemBuilder: (context, index) {
                                final event = filteredEvents[index];
                                return _buildAgendaItem(event);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModalHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: OrbitSpacing.lg,
        vertical: OrbitSpacing.md,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(OrbitSpacing.xs),
                decoration: BoxDecoration(
                  color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                  borderRadius: OrbitSpacing.borderRadiusMd,
                ),
                child: const Icon(
                  Icons.calendar_month_outlined,
                  size: 20,
                  color: OrbitColors.blueHorizon,
                ),
              ),
              const SizedBox(width: OrbitSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Calendar & Meet — Operational Schedule',
                    style: OrbitTypography.pageTitle().copyWith(fontSize: 16),
                  ),
                  Text(
                    'Postgraduate academic defences, committee meetings and clash detection',
                    style: OrbitTypography.bodySmall(
                      color: OrbitColors.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 20),
            onPressed: () => Navigator.of(context).pop(),
            tooltip: 'Close calendar',
          ),
        ],
      ),
    );
  }

  Widget _buildMonthGrid() {
    const daysOfWeek = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Column(
      children: [
        // Days of week header row
        Row(
          children: daysOfWeek.map((d) {
            return Expanded(
              child: Center(
                child: Text(
                  d,
                  style: OrbitTypography.tableHeader().copyWith(
                    color: OrbitColors.textMuted,
                    fontSize: 11,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 4),
        const Divider(height: 1, color: OrbitColors.border),
        const SizedBox(height: 4),

        // Days Grid (September 2026 starts on Tuesday, 30 days)
        Expanded(
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1.35,
              crossAxisSpacing: 3,
              mainAxisSpacing: 3,
            ),
            itemCount: 35, // 5 weeks
            itemBuilder: (context, index) {
              final dayNumber = index; // 1st is on Tuesday (index 1)
              if (dayNumber < 1 || dayNumber > 30) {
                return const SizedBox();
              }

              final eventsOnDay =
                  mockEvents.where((e) => e.dayNumber == dayNumber).toList();
              final isSelected = _selectedDay == dayNumber;
              final hasClash = eventsOnDay.any((e) => e.hasClash);

              return InkWell(
                onTap: () => setState(() => _selectedDay = dayNumber),
                borderRadius: OrbitSpacing.borderRadiusSm,
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? OrbitColors.blueHorizon.withValues(alpha: 0.1)
                        : (hasClash
                            ? OrbitColors.criticalLight.withValues(alpha: 0.5)
                            : Colors.transparent),
                    borderRadius: OrbitSpacing.borderRadiusSm,
                    border: Border.all(
                      color: isSelected
                          ? OrbitColors.blueHorizon
                          : (hasClash
                              ? OrbitColors.criticalBorder
                              : OrbitColors.border.withValues(alpha: 0.5)),
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  padding: const EdgeInsets.all(3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$dayNumber',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: hasClash
                              ? OrbitColors.critical
                              : OrbitColors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      if (eventsOnDay.isNotEmpty)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: eventsOnDay.take(3).map((e) {
                            return Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.only(left: 2),
                              decoration: BoxDecoration(
                                color: e.hasClash
                                    ? OrbitColors.critical
                                    : e.color,
                                shape: BoxShape.circle,
                              ),
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAgendaItem(CalendarEvent event) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.sm),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(
          color: event.hasClash
              ? OrbitColors.criticalBorder
              : OrbitColors.border,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OrbitBadge(
                label: event.typeLabel,
                variant: event.badgeVariant,
              ),
              if (event.hasClash)
                const OrbitBadge(
                  label: 'CLASH',
                  variant: OrbitBadgeVariant.critical,
                  showDot: true,
                )
              else
                Text(
                  event.date,
                  style: OrbitTypography.bodySmall(
                    color: OrbitColors.textMuted,
                  ).copyWith(fontSize: 11),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            event.title,
            style: OrbitTypography.tableCell(isBold: true).copyWith(
              fontSize: 12.5,
              color: event.hasClash ? OrbitColors.critical : OrbitColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 13,
                color: OrbitColors.textMuted,
              ),
              const SizedBox(width: 4),
              Text(
                event.time,
                style: OrbitTypography.bodySmall().copyWith(fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 13,
                color: OrbitColors.textMuted,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  event.venue,
                  style: OrbitTypography.bodySmall(
                    color: OrbitColors.textMuted,
                  ).copyWith(fontSize: 11),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (event.clashDetails != null) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: OrbitColors.criticalLight,
                borderRadius: OrbitSpacing.borderRadiusSm,
              ),
              child: Text(
                event.clashDetails!,
                style: OrbitTypography.bodySmall(
                  color: OrbitColors.critical,
                  fontWeight: FontWeight.w600,
                ).copyWith(fontSize: 10),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
