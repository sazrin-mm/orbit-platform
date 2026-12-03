// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../../canonical/services/session_reschedule_hub_service.dart';
import '../../design_system/orbit_colors.dart';
import 'orbit_badge.dart';
import 'orbit_floating_window_scaffold.dart';

/// Context passed when Admin opens the Rescheduling / Set-New-Date Workspace on a candidate
/// even if NO panelist has submitted a reschedule request yet.
class AdminDirectScheduleContext {
  final String candidateId;
  final String candidateMatric;
  final String candidateName;
  final String programme;
  final String faculty;
  final String sessionType;
  final String currentDateText;
  final String currentTimeText;
  final String googleMeetUrl;
  final List<SessionPanelParty> involvedParties;

  const AdminDirectScheduleContext({
    required this.candidateId,
    required this.candidateMatric,
    required this.candidateName,
    required this.programme,
    required this.faculty,
    required this.sessionType,
    required this.currentDateText,
    required this.currentTimeText,
    required this.googleMeetUrl,
    required this.involvedParties,
  });
}

/// Shared 3-Date Reschedule Application Modal wrapped in standard floating window controls
/// (Maximize, Minimize, Resize, Draggable) used uniformly across Candidate, Assessor, Examiner & Chairperson.
class ProposeThreeDatesRescheduleModal extends StatefulWidget {
  const ProposeThreeDatesRescheduleModal({
    super.key,
    required this.candidateId,
    required this.candidateMatric,
    required this.candidateName,
    required this.programme,
    required this.faculty,
    required this.sessionType,
    required this.currentDateText,
    required this.currentTimeText,
    required this.googleMeetUrl,
    required this.requestedByName,
    required this.requestedByRole,
    required this.involvedParties,
    this.initialDate1,
    this.initialDate2,
    this.initialDate3,
    this.onSubmitted,
  });

  final String candidateId;
  final String candidateMatric;
  final String candidateName;
  final String programme;
  final String faculty;
  final String sessionType;
  final String currentDateText;
  final String currentTimeText;
  final String googleMeetUrl;
  final String requestedByName;
  final String requestedByRole;
  final List<SessionPanelParty> involvedParties;
  final DateTime? initialDate1;
  final DateTime? initialDate2;
  final DateTime? initialDate3;
  final ValueChanged<SessionRescheduleTicket>? onSubmitted;

  static Future<void> show(
    BuildContext context, {
    required String candidateId,
    required String candidateMatric,
    required String candidateName,
    required String programme,
    required String faculty,
    required String sessionType,
    required String currentDateText,
    required String currentTimeText,
    required String googleMeetUrl,
    required String requestedByName,
    required String requestedByRole,
    required List<SessionPanelParty> involvedParties,
    DateTime? initialDate1,
    DateTime? initialDate2,
    DateTime? initialDate3,
    ValueChanged<SessionRescheduleTicket>? onSubmitted,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.2),
      builder: (_) => ProposeThreeDatesRescheduleModal(
        candidateId: candidateId,
        candidateMatric: candidateMatric,
        candidateName: candidateName,
        programme: programme,
        faculty: faculty,
        sessionType: sessionType,
        currentDateText: currentDateText,
        currentTimeText: currentTimeText,
        googleMeetUrl: googleMeetUrl,
        requestedByName: requestedByName,
        requestedByRole: requestedByRole,
        involvedParties: involvedParties,
        initialDate1: initialDate1,
        initialDate2: initialDate2,
        initialDate3: initialDate3,
        onSubmitted: onSubmitted,
      ),
    );
  }

  @override
  State<ProposeThreeDatesRescheduleModal> createState() =>
      _ProposeThreeDatesRescheduleModalState();
}

class _ProposeThreeDatesRescheduleModalState
    extends State<ProposeThreeDatesRescheduleModal> {
  late DateTime _opt1Date;
  TimeOfDay _opt1Time = const TimeOfDay(hour: 9, minute: 30);
  late DateTime _opt2Date;
  TimeOfDay _opt2Time = const TimeOfDay(hour: 14, minute: 30);
  late DateTime _opt3Date;
  TimeOfDay _opt3Time = const TimeOfDay(hour: 10, minute: 0);

  String _selectedReason =
      'Examination Conflict / International Academic Conference';
  final TextEditingController _remarksController = TextEditingController();

  static const List<String> _reasons = [
    'Examination Conflict / International Academic Conference',
    'Medical Leave / Urgent Health Obligation',
    'Official Institutional Academic Duty / Senate Sitting',
    'Panel Quorum / Supervisory Schedule Conflict',
    'Professional / Official Government Deployment',
  ];

  @override
  void initState() {
    super.initState();
    _opt1Date = widget.initialDate1 ?? DateTime(2026, 12, 1);
    _opt2Date = widget.initialDate2 ?? DateTime(2026, 12, 8);
    _opt3Date = widget.initialDate3 ?? DateTime(2026, 12, 15);
  }

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }

  String _formatTimeRange(TimeOfDay start) {
    final startStr = start.format(context);
    final endHour = (start.hour + (widget.sessionType == 'Viva Voce' ? 3 : 2)) % 24;
    final endTod = TimeOfDay(hour: endHour, minute: start.minute);
    return '$startStr - ${endTod.format(context)}';
  }

  Widget _buildDateSlotRow({
    required String label,
    required DateTime date,
    required TimeOfDay time,
    required ValueChanged<DateTime> onDatePicked,
    required ValueChanged<TimeOfDay> onTimePicked,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
            color: Color(0xFF334155),
          ),
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(2026, 1, 1),
                    lastDate: DateTime(2027, 12, 31),
                  );
                  if (picked != null) setState(() => onDatePicked(picked));
                },
                icon: const Icon(Icons.calendar_today, size: 14),
                label: Text(
                  '${date.day}/${date.month}/${date.year}',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: time,
                  );
                  if (picked != null) setState(() => onTimePicked(picked));
                },
                icon: const Icon(Icons.access_time, size: 14),
                label: Text(
                  time.format(context),
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return OrbitFloatingWindowScaffold(
      title: 'Request ${widget.sessionType} Rescheduling (3 Proposed Dates)',
      subtitle: '${widget.candidateName} (${widget.candidateMatric}) · Applicant: ${widget.requestedByName} (${widget.requestedByRole})',
      icon: Icons.edit_calendar_outlined,
      headerColor: const Color(0xFF0F2A4A),
      initialWidth: 640,
      initialHeight: 670,
      minWidth: 460,
      minHeight: 460,
      onClose: () => Navigator.of(context).pop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFCD34D)),
              ),
              child: Text(
                'Candidate: ${widget.candidateName} (${widget.candidateMatric} · ${widget.programme})\n'
                'Current Session: ${widget.currentDateText} at ${widget.currentTimeText}\n'
                'Applicant Role: ${widget.requestedByName} (${widget.requestedByRole})\n'
                'Governance Rule: Propose 3 alternative dates. Channeled to Admin "PD & Viva Operational Command Centre" for AI Clash Check & Panel Chat Agreement.',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF92400E),
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Reason for Rescheduling Request *:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              key: ValueKey(_selectedReason),
              initialValue: _selectedReason,
              isExpanded: true,
              decoration: InputDecoration(
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF1E293B)),
              items: _reasons
                  .map((r) => DropdownMenuItem(value: r, child: Text(r, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedReason = val);
              },
            ),
            const SizedBox(height: 14),
            _buildDateSlotRow(
              label: 'Option 1 (Primary Proposed Date & Time) *',
              date: _opt1Date,
              time: _opt1Time,
              onDatePicked: (d) => _opt1Date = d,
              onTimePicked: (t) => _opt1Time = t,
            ),
            const SizedBox(height: 10),
            _buildDateSlotRow(
              label: 'Option 2 (Alternative Date & Time) *',
              date: _opt2Date,
              time: _opt2Time,
              onDatePicked: (d) => _opt2Date = d,
              onTimePicked: (t) => _opt2Time = t,
            ),
            const SizedBox(height: 10),
            _buildDateSlotRow(
              label: 'Option 3 (Alternative Date & Time) *',
              date: _opt3Date,
              time: _opt3Time,
              onDatePicked: (d) => _opt3Date = d,
              onTimePicked: (t) => _opt3Time = t,
            ),
            const SizedBox(height: 14),
            const Text(
              'Scholarly Justification / Remarks:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _remarksController,
              maxLines: 2,
              style: const TextStyle(fontSize: 12.5),
              decoration: InputDecoration(
                hintText: 'Provide contextual explanation for OUMGC Examination Secretariat...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding: const EdgeInsets.all(10),
              ),
            ),
          ],
        ),
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: 10),
          ElevatedButton(
            key: const ValueKey('submit_three_dates_reschedule_btn'),
            onPressed: () {
              final slots = [
                RescheduleProposedSlot(
                  optionNumber: 1,
                  dateIso: SessionRescheduleHubService.formatIsoDate(_opt1Date),
                  dateDisplay: SessionRescheduleHubService.formatShortDate(_opt1Date),
                  timeDisplay: _formatTimeRange(_opt1Time),
                ),
                RescheduleProposedSlot(
                  optionNumber: 2,
                  dateIso: SessionRescheduleHubService.formatIsoDate(_opt2Date),
                  dateDisplay: SessionRescheduleHubService.formatShortDate(_opt2Date),
                  timeDisplay: _formatTimeRange(_opt2Time),
                ),
                RescheduleProposedSlot(
                  optionNumber: 3,
                  dateIso: SessionRescheduleHubService.formatIsoDate(_opt3Date),
                  dateDisplay: SessionRescheduleHubService.formatShortDate(_opt3Date),
                  timeDisplay: _formatTimeRange(_opt3Time),
                ),
              ];

              final ticket = SessionRescheduleHubService.instance.submitRescheduleTicket(
                candidateId: widget.candidateId,
                candidateMatric: widget.candidateMatric,
                candidateName: widget.candidateName,
                programme: widget.programme,
                faculty: widget.faculty,
                sessionType: widget.sessionType,
                currentDateText: widget.currentDateText,
                currentTimeText: widget.currentTimeText,
                googleMeetUrl: widget.googleMeetUrl,
                requestedByName: widget.requestedByName,
                requestedByRole: widget.requestedByRole,
                reason: _selectedReason,
                remarks: _remarksController.text.trim(),
                proposedSlots: slots,
                involvedParties: widget.involvedParties,
              );

              Navigator.of(context).pop();
              widget.onSubmitted?.call(ticket);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: OrbitColors.success,
                  content: Text(
                    '${widget.sessionType} reschedule request (Applied · Awaiting Confirmation) channeled to Admin "PD & Viva Operational Command Centre".',
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F2A4A),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            ),
            child: const Text(
              'Submit Reschedule Request',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable Pending Reschedule Progress Tracker Card for Assessor, Examiner, Candidate & Chairperson views.
///
/// Governance Rule (Correction 2):
/// - Shows clear progress badges (`Applied` -> `Awaiting Confirmation`), a `Follow Up` button, and a `Panel Quorum Chat` button WHILE PENDING.
/// - Once Admin approves & communicates the new date (`confirmedOverride != null || !ticket.isPending`),
///   this widget disappears completely (`SizedBox.shrink()`), keeping reschedule history strictly in the backend for records only.
class PendingRescheduleTrackerCard extends StatelessWidget {
  const PendingRescheduleTrackerCard({
    super.key,
    required this.candidateId,
    required this.candidateName,
    required this.actorName,
    required this.actorRole,
    this.compact = false,
  });

  final String candidateId;
  final String candidateName;
  final String actorName;
  final String actorRole;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: SessionRescheduleHubService.instance,
      builder: (context, _) {
        final confirmedOverride = SessionRescheduleHubService.instance.getConfirmedOverride(
          candidateId: candidateId,
          candidateName: candidateName,
        );
        final pendingTicket = SessionRescheduleHubService.instance.getActivePendingTicketForCandidate(
          candidateId: candidateId,
          candidateName: candidateName,
        );

        // Disappear completely once Admin approves & communicates the new date!
        if (confirmedOverride != null || pendingTicket == null || !pendingTicket.isPending) {
          return const SizedBox.shrink();
        }

        return Container(
          key: ValueKey('pending_reschedule_tracker_${pendingTicket.ticketId}'),
          margin: const EdgeInsets.only(bottom: 14),
          padding: EdgeInsets.all(compact ? 12 : 16),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFF59E0B)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.edit_calendar_outlined, color: Color(0xFFB45309), size: 19),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '${pendingTicket.sessionType} Reschedule Request (${pendingTicket.requestedByRole})',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                  // Lifecycle Progress Badges: Applied -> Awaiting Confirmation
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const OrbitBadge(
                        label: '1. Applied ✓',
                        variant: OrbitBadgeVariant.info,
                      ),
                      const Icon(Icons.arrow_forward_rounded, size: 13, color: Color(0xFFB45309)),
                      OrbitBadge(
                        label: pendingTicket.followUpCount > 0
                            ? '2. Awaiting Confirmation (Follow-Up #${pendingTicket.followUpCount})'
                            : '2. Awaiting Confirmation',
                        variant: OrbitBadgeVariant.warning,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Reason: ${pendingTicket.reason}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF78350F)),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: pendingTicket.proposedSlots.map((opt) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFFCD34D)),
                    ),
                    child: Text(
                      'Option ${opt.optionNumber}: ${opt.dateDisplay} (${opt.timeDisplay})',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  Text(
                    'Once approved by OUMGC Admin, this request tracker is automatically cleared and archived in backend records.',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF92400E), fontStyle: FontStyle.italic),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      OutlinedButton.icon(
                        key: ValueKey('reschedule_open_chat_btn_${pendingTicket.ticketId}'),
                        onPressed: () {
                          PanelScheduleCoordinationChatModal.show(
                            context,
                            ticketId: pendingTicket.ticketId,
                            actorName: actorName,
                            actorRole: actorRole,
                          );
                        },
                        icon: const Icon(Icons.forum_outlined, size: 15),
                        label: Text(
                          'Panel Date Chat (${pendingTicket.chatMessages.length})',
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0F2A4A),
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFF0F2A4A)),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                      ),
                      ElevatedButton.icon(
                        key: ValueKey('reschedule_follow_up_btn_${pendingTicket.ticketId}'),
                        onPressed: () {
                          SessionRescheduleHubService.instance.sendFollowUpReminder(
                            ticketId: pendingTicket.ticketId,
                            senderName: actorName,
                            senderRole: actorRole,
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: const Color(0xFF0F2A4A),
                              content: Text(
                                'Follow-up reminder sent to OUMGC Secretariat ("PD & Viva Operational Command Centre") for ${pendingTicket.candidateName}.',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.notifications_active_outlined, size: 15),
                        label: Text(
                          pendingTicket.followUpCount > 0
                              ? 'Follow Up Sent (${pendingTicket.followUpCount})'
                              : 'Follow Up',
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD97706),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Floating Draggable/Resizable/Minimizable Panel Coordination Chat Modal so Candidate, Assessors,
/// Examiners, Supervisors & Chairperson can reply and agree on the 3 proposed dates.
class PanelScheduleCoordinationChatModal extends StatefulWidget {
  const PanelScheduleCoordinationChatModal({
    super.key,
    required this.ticketId,
    required this.actorName,
    required this.actorRole,
  });

  final String ticketId;
  final String actorName;
  final String actorRole;

  static Future<void> show(
    BuildContext context, {
    required String ticketId,
    required String actorName,
    required String actorRole,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.2),
      builder: (_) => PanelScheduleCoordinationChatModal(
        ticketId: ticketId,
        actorName: actorName,
        actorRole: actorRole,
      ),
    );
  }

  @override
  State<PanelScheduleCoordinationChatModal> createState() =>
      _PanelScheduleCoordinationChatModalState();
}

class _PanelScheduleCoordinationChatModalState
    extends State<PanelScheduleCoordinationChatModal> {
  final TextEditingController _chatInputCtrl = TextEditingController();

  @override
  void dispose() {
    _chatInputCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: SessionRescheduleHubService.instance,
      builder: (context, _) {
        final ticket = SessionRescheduleHubService.instance.allTickets
            .where((t) => t.ticketId == widget.ticketId)
            .firstOrNull;
        if (ticket == null) {
          return const SizedBox.shrink();
        }

        return OrbitFloatingWindowScaffold(
          title: 'Panel Date-Matching & Quorum Chat (${ticket.sessionType})',
          subtitle: '${ticket.candidateName} (${ticket.candidateMatric}) · Logged in as ${widget.actorName} (${widget.actorRole})',
          icon: Icons.forum_rounded,
          headerColor: const Color(0xFF0F2A4A),
          initialWidth: 720,
          initialHeight: 640,
          onClose: () => Navigator.of(context).pop(),
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: _PanelChatWorkspaceWidget(
              ticket: ticket,
              senderName: widget.actorName,
              senderRole: widget.actorRole,
              chatController: _chatInputCtrl,
              isAdminMode: false,
            ),
          ),
          footer: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F2A4A),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Close Chat'),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Shared Embedded Panel Quorum Agreement & Chat Widget used inside BOTH
/// `AdminRescheduleAiWorkspaceModal` and `PanelScheduleCoordinationChatModal`.
class _PanelChatWorkspaceWidget extends StatefulWidget {
  const _PanelChatWorkspaceWidget({
    required this.ticket,
    required this.senderName,
    required this.senderRole,
    required this.chatController,
    required this.isAdminMode,
  });

  final SessionRescheduleTicket ticket;
  final String senderName;
  final String senderRole;
  final TextEditingController chatController;
  final bool isAdminMode;

  @override
  State<_PanelChatWorkspaceWidget> createState() => _PanelChatWorkspaceWidgetState();
}

class _PanelChatWorkspaceWidgetState extends State<_PanelChatWorkspaceWidget> {
  String? _selectedSimulatedResponderRole;
  final ScrollController _chatScrollController = ScrollController();

  @override
  void dispose() {
    _chatScrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScrollController.hasClients) {
        _chatScrollController.jumpTo(_chatScrollController.position.maxScrollExtent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    _scrollToBottom();
    final ticket = widget.ticket;
    final responderParties = ticket.involvedParties;
    final effectiveResponder = responderParties
        .where((p) => p.role == _selectedSimulatedResponderRole)
        .firstOrNull;

    final activeSenderName = (widget.isAdminMode && effectiveResponder != null)
        ? effectiveResponder.name
        : widget.senderName;
    final activeSenderRole = (widget.isAdminMode && effectiveResponder != null)
        ? effectiveResponder.role
        : widget.senderRole;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header + Broadcast 3 Dates button
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.forum_rounded, size: 17, color: Color(0xFF0F2A4A)),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'PANEL DATE-MATCHING & QUORUM CHAT',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F2A4A),
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ],
              ),
              if (widget.isAdminMode)
                OutlinedButton.icon(
                  key: const ValueKey('admin_broadcast_dates_to_chat_btn'),
                  onPressed: () {
                    SessionRescheduleHubService.instance.broadcastProposedDatesToPanelChat(
                      ticketId: ticket.ticketId,
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        backgroundColor: Color(0xFF4F46E5),
                        content: Text(
                          'Proposed dates broadcasted to all panel members in Quorum Chat for agreement.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.send_to_mobile_rounded, size: 14),
                  label: const Text(
                    'Broadcast 3 Dates for Panel Agreement',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF4F46E5),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFF6366F1)),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),

          // Panel Agreement Status Chips
          Wrap(
            spacing: 6,
            runSpacing: 5,
            children: ticket.involvedParties.map((p) {
              final agr = ticket.partyAgreements[p.role] ?? 'Pending Agreement';
              final isAgreed = agr.toLowerCase().contains('agreed') || agr.toLowerCase().contains('proposed');
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: isAgreed ? const Color(0xFFDCFCE7) : Colors.white,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(
                    color: isAgreed ? const Color(0xFF86EFAC) : const Color(0xFFCBD5E1),
                  ),
                ),
                child: Text(
                  '${p.role}: $agr',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: isAgreed ? const Color(0xFF166534) : const Color(0xFF475569),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),

          // Quick One-Click Option Agreement Buttons
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Quick Agree:',
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
              ),
              ...ticket.proposedSlots.map((s) {
                return ActionChip(
                  visualDensity: VisualDensity.compact,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF93C5FD)),
                  label: Text(
                    'Agree Opt ${s.optionNumber} (${s.dateDisplay})',
                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF1E3A8A)),
                  ),
                  onPressed: () {
                    SessionRescheduleHubService.instance.sendChatMessage(
                      ticketId: ticket.ticketId,
                      senderName: activeSenderName,
                      senderRole: activeSenderRole,
                      message: 'I confirm availability and agree to Option ${s.optionNumber}: ${s.dateDisplay} (${s.timeDisplay}).',
                      agreedOptionLabel: 'Agreed — Option ${s.optionNumber} (${s.dateDisplay})',
                    );
                  },
                );
              }),
            ],
          ),
          const SizedBox(height: 8),

          // Scrollable Messages List
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: ticket.chatMessages.isEmpty
                  ? const Center(
                      child: Text(
                        'No coordination messages yet. Broadcast the 3 proposed dates to begin panel agreement.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                      ),
                    )
                  : ListView.separated(
                      controller: _chatScrollController,
                      itemCount: ticket.chatMessages.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, idx) {
                        final msg = ticket.chatMessages[idx];
                        final isSecretariat = msg.senderRole.contains('Admin') || msg.senderRole.contains('Secretariat');
                        final hh = msg.timestamp.hour.toString().padLeft(2, '0');
                        final mm = msg.timestamp.minute.toString().padLeft(2, '0');
                        return Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: msg.isSystemBroadcast
                                ? const Color(0xFFEEF2FF)
                                : (isSecretariat ? const Color(0xFFF0F9FF) : const Color(0xFFF8FAFC)),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: msg.isSystemBroadcast
                                  ? const Color(0xFFC7D2FE)
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 6,
                                children: [
                                  Text(
                                    '${msg.senderName} (${msg.senderRole})',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (msg.agreedOptionLabel != null) ...[
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFDCFCE7),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            msg.agreedOptionLabel!,
                                            style: const TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFF15803D),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                      ],
                                      Text(
                                        '$hh:$mm',
                                        style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                msg.message,
                                style: const TextStyle(fontSize: 11.5, color: Color(0xFF1E293B), height: 1.35),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ),
          const SizedBox(height: 8),

          // Optional Admin UAT Sender Selector (post as Secretariat or record panelist reply)
          if (widget.isAdminMode) ...[
            Row(
              children: [
                const Text(
                  'Post / Record Reply As: ',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String?>(
                      value: _selectedSimulatedResponderRole,
                      isDense: true,
                      isExpanded: true,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF0F2A4A)),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('OUMGC Secretariat (Admin)'),
                        ),
                        ...responderParties.map(
                          (p) => DropdownMenuItem<String?>(
                            value: p.role,
                            child: Text('${p.role}: ${p.name}', overflow: TextOverflow.ellipsis),
                          ),
                        ),
                      ],
                      onChanged: (v) => setState(() => _selectedSimulatedResponderRole = v),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
          ],

          // Composer Row
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('panel_quorum_chat_input'),
                  controller: widget.chatController,
                  style: const TextStyle(fontSize: 12),
                  onSubmitted: (_) => _submitMessage(ticket, activeSenderName, activeSenderRole),
                  decoration: InputDecoration(
                    hintText: 'Message panels to align & confirm date agreement...',
                    isDense: true,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              ElevatedButton.icon(
                key: const ValueKey('panel_quorum_chat_send_btn'),
                onPressed: () => _submitMessage(ticket, activeSenderName, activeSenderRole),
                icon: const Icon(Icons.send_rounded, size: 14),
                label: const Text('Send', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F2A4A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _submitMessage(SessionRescheduleTicket ticket, String senderName, String senderRole) {
    final text = widget.chatController.text.trim();
    if (text.isEmpty) return;
    SessionRescheduleHubService.instance.sendChatMessage(
      ticketId: ticket.ticketId,
      senderName: senderName,
      senderRole: senderRole,
      message: text,
    );
    widget.chatController.clear();
  }
}

/// Admin Rescheduling, Panel Quorum Chat & Direct Custom Date Override Workspace Modal
/// wrapped in `OrbitFloatingWindowScaffold` (Maximize, Minimize, Resize, Draggable).
///
/// Supports BOTH:
/// 1) Reviewing & matching 3 dates proposed by Candidate / Assessor / Examiner / Chairperson + Panel Chat.
/// 2) Setting a brand-new custom date & time directly by Admin — even when NO panelist requested rescheduling!
class AdminRescheduleAiWorkspaceModal extends StatefulWidget {
  const AdminRescheduleAiWorkspaceModal({
    super.key,
    required this.tickets,
    this.directContext,
    required this.onScheduleConfirmed,
  });

  final List<SessionRescheduleTicket> tickets;
  final AdminDirectScheduleContext? directContext;
  final void Function(
    String confirmedDateText,
    String confirmedTimeText,
    String confirmedMeetUrl,
    String sessionType,
    String candidateName,
    List<String> notifiedParties,
  ) onScheduleConfirmed;

  static Future<void> show(
    BuildContext context, {
    List<SessionRescheduleTicket> tickets = const [],
    AdminDirectScheduleContext? directContext,
    required void Function(
      String confirmedDateText,
      String confirmedTimeText,
      String confirmedMeetUrl,
      String sessionType,
      String candidateName,
      List<String> notifiedParties,
    ) onScheduleConfirmed,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.2),
      builder: (_) => AdminRescheduleAiWorkspaceModal(
        tickets: tickets,
        directContext: directContext,
        onScheduleConfirmed: onScheduleConfirmed,
      ),
    );
  }

  @override
  State<AdminRescheduleAiWorkspaceModal> createState() =>
      _AdminRescheduleAiWorkspaceModalState();
}

class _AdminRescheduleAiWorkspaceModalState
    extends State<AdminRescheduleAiWorkspaceModal> {
  int _selectedTicketIdx = 0;
  int _selectedSlotIdx = 0; // 0, 1, 2 for proposed options; -1 for Admin Direct Custom Date
  bool _useCustomAdminDate = false;
  DateTime _customDate = DateTime(2026, 12, 17);
  TimeOfDay _customTime = const TimeOfDay(hour: 10, minute: 0);

  AiRescheduleAnalysisReport? _aiReport;
  late TextEditingController _meetUrlController;
  final TextEditingController _chatInputController = TextEditingController();
  final TextEditingController _adminNoteController = TextEditingController(
    text: 'Verified optimal quorum slot via MUNIRA AI Clash Detection & Panel Agreement.',
  );

  bool get _hasPanelTickets => widget.tickets.isNotEmpty;

  SessionRescheduleTicket? get _activeTicket => _hasPanelTickets
      ? widget.tickets[_selectedTicketIdx.clamp(0, widget.tickets.length - 1)]
      : null;

  @override
  void initState() {
    super.initState();
    final initialMeet = _activeTicket?.googleMeetUrl ??
        widget.directContext?.googleMeetUrl ??
        'https://meet.google.com/oum-pd-viva';
    _meetUrlController = TextEditingController(text: initialMeet);

    if (_hasPanelTickets) {
      _useCustomAdminDate = false;
      _recomputeAiAnalysis();
    } else {
      // No panel request exists -> default directly to Admin Custom New Date Setter!
      _useCustomAdminDate = true;
      _selectedSlotIdx = -1;
      _adminNoteController.text =
          'Official session date set directly by OUMGC Admin following MUNIRA AI clash verification.';
    }
  }

  void _recomputeAiAnalysis() {
    final t = _activeTicket;
    if (t == null) return;
    _aiReport = SessionRescheduleHubService.instance.analyzeTicketSlots(t);
    if (!_useCustomAdminDate) {
      _selectedSlotIdx = t.confirmedSlotIndex ?? _aiReport!.recommendedSlotIndex;
    }
    _meetUrlController.text = t.confirmedMeetUrl ?? t.googleMeetUrl;
  }

  @override
  void dispose() {
    _meetUrlController.dispose();
    _chatInputController.dispose();
    _adminNoteController.dispose();
    super.dispose();
  }

  String _formatCustomTimeRange(String sessionType) {
    final startStr = _customTime.format(context);
    final endHour = (_customTime.hour + (sessionType == 'Viva Voce' ? 3 : 2)) % 24;
    final endTod = TimeOfDay(hour: endHour, minute: _customTime.minute);
    return '$startStr - ${endTod.format(context)}';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: SessionRescheduleHubService.instance,
      builder: (context, _) {
        final ticket = _activeTicket;
        final ctx = widget.directContext;

        final candId = ticket?.candidateId ?? ctx?.candidateId ?? '';
        final candMatric = ticket?.candidateMatric ?? ctx?.candidateMatric ?? '';
        final candName = ticket?.candidateName ?? ctx?.candidateName ?? '';
        final programme = ticket?.programme ?? ctx?.programme ?? '';
        final faculty = ticket?.faculty ?? ctx?.faculty ?? '';
        final sessionType = ticket?.sessionType ?? ctx?.sessionType ?? 'Proposal Defence';
        final currentDate = ticket?.currentDateText ?? ctx?.currentDateText ?? '';
        final currentTime = ticket?.currentTimeText ?? ctx?.currentTimeText ?? '';
        final involvedParties = ticket?.involvedParties ?? ctx?.involvedParties ?? const [];

        final customDateIso = SessionRescheduleHubService.formatIsoDate(_customDate);
        final customDateDisplay = SessionRescheduleHubService.formatShortDate(_customDate);
        final customTimeDisplay = _formatCustomTimeRange(sessionType);
        final customEval = SessionRescheduleHubService.instance.evaluateCustomSlot(
          involvedParties: involvedParties,
          dateIso: customDateIso,
          dateDisplay: customDateDisplay,
          timeDisplay: customTimeDisplay,
        );

        return OrbitFloatingWindowScaffold(
          title: 'Smart Session Rescheduling, Panel Chat & Admin Date Setter ($sessionType)',
          subtitle: 'Designated Candidate: $candName ($candMatric) • $programme',
          icon: Icons.auto_awesome_rounded,
          headerColor: const Color(0xFF0F2A4A),
          initialWidth: ticket != null ? 1160 : 880,
          initialHeight: 820,
          minWidth: 560,
          minHeight: 480,
          onClose: () => Navigator.of(context).pop(),
          body: LayoutBuilder(
            builder: (context, box) {
              final showSideBySideChat = ticket != null && box.maxWidth >= 920;

              final leftSchedulingPane = SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Multiple Submitted Role Requests Selector
                    if (widget.tickets.length > 1) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: List.generate(widget.tickets.length, (i) {
                          final t = widget.tickets[i];
                          final isSel = i == _selectedTicketIdx;
                          return ChoiceChip(
                            selected: isSel,
                            label: Text(
                              '${t.requestedByRole}: ${t.requestedByName} (${t.isPending ? "Pending" : "Archived"})',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: isSel ? Colors.white : const Color(0xFF1E293B),
                              ),
                            ),
                            selectedColor: const Color(0xFF0F2A4A),
                            onSelected: (_) {
                              setState(() {
                                _selectedTicketIdx = i;
                                _recomputeAiAnalysis();
                              });
                            },
                          );
                        }),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Metadata Strip
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: Wrap(
                        spacing: 22,
                        runSpacing: 8,
                        children: [
                          _metaCol(
                            'Request Source',
                            ticket != null
                                ? '${ticket.requestedByName} (${ticket.requestedByRole})'
                                : 'No Panel Request — Admin Direct Date Assignment',
                          ),
                          _metaCol('Current Schedule', '$currentDate · $currentTime'),
                          if (ticket != null) _metaCol('Stated Reason', ticket.reason),
                          if (ticket != null && ticket.followUpCount > 0)
                            _metaCol('Follow-Up Alerts', '${ticket.followUpCount} reminder(s) received'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Mode Switcher: [1. Panel-Proposed 3 Dates] vs [2. Admin Set Custom New Date Directly]
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: Row(
                        children: [
                          if (ticket != null)
                            Expanded(
                              child: InkWell(
                                key: const ValueKey('admin_mode_panel_3_dates_tab'),
                                onTap: () => setState(() {
                                  _useCustomAdminDate = false;
                                  _selectedSlotIdx = _aiReport?.recommendedSlotIndex ?? 0;
                                }),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                                  decoration: BoxDecoration(
                                    color: !_useCustomAdminDate ? const Color(0xFF0F2A4A) : Colors.transparent,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Center(
                                    child: Text(
                                      'Panel-Proposed 3 Dates (AI Match)',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: !_useCustomAdminDate ? Colors.white : const Color(0xFF475569),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          Expanded(
                            child: InkWell(
                              key: const ValueKey('admin_mode_custom_date_tab'),
                              onTap: () => setState(() {
                                _useCustomAdminDate = true;
                                _selectedSlotIdx = -1;
                              }),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                                decoration: BoxDecoration(
                                  color: _useCustomAdminDate ? const Color(0xFF4F46E5) : Colors.transparent,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Center(
                                  child: Text(
                                    'Admin Set Custom New Date Directly',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: _useCustomAdminDate ? Colors.white : const Color(0xFF475569),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    if (!_useCustomAdminDate && ticket != null && _aiReport != null) ...[
                      // MUNIRA AI Summary Banner
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFEEF2FF), Color(0xFFF5F3FF)],
                          ),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFC7D2FE), width: 1.5),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: const Color(0xFF4F46E5),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.psychology_rounded, color: Colors.white, size: 18),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        'MUNIRA AI BACKGROUND QUORUM & CLASH ANALYSIS',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF3730A3),
                                        ),
                                      ),
                                      OrbitBadge(
                                        label: 'AUTO-VERIFIED ACROSS ALL SESSIONS',
                                        variant: OrbitBadgeVariant.violet,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _aiReport!.executiveSummary,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: Color(0xFF1E1B4B),
                                      height: 1.38,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      ..._aiReport!.slotEvaluations.map((ev) => _buildSlotEvaluationCard(ev)),
                    ] else ...[
                      // ADMIN DIRECT CUSTOM NEW DATE & TIME OVERRIDE (Available anytime, even without panel request!)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F3FF),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF818CF8), width: 1.5),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Icon(Icons.edit_calendar_rounded, color: Color(0xFF4F46E5), size: 19),
                                Text(
                                  'ADMIN DIRECT CUSTOM DATE & TIME ASSIGNMENT',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF312E81),
                                  ),
                                ),
                                OrbitBadge(
                                  label: 'NO PANEL REQUEST REQUIRED',
                                  variant: OrbitBadgeVariant.violet,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Set any new official date & time directly for this candidate session—even if not requested by the panel, or if an administrative override is needed. MUNIRA AI automatically verifies panel clashes in real time.',
                              style: TextStyle(fontSize: 11.5, color: Color(0xFF4338CA), height: 1.35),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    key: const ValueKey('admin_pick_custom_date_btn'),
                                    onPressed: () async {
                                      final picked = await showDatePicker(
                                        context: context,
                                        initialDate: _customDate,
                                        firstDate: DateTime(2026, 1, 1),
                                        lastDate: DateTime(2027, 12, 31),
                                      );
                                      if (picked != null) {
                                        setState(() => _customDate = picked);
                                      }
                                    },
                                    icon: const Icon(Icons.calendar_month_rounded, size: 16),
                                    label: Text(
                                      'New Date: $customDateDisplay',
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: const Color(0xFF1E1B4B),
                                      side: const BorderSide(color: Color(0xFF6366F1), width: 1.5),
                                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    key: const ValueKey('admin_pick_custom_time_btn'),
                                    onPressed: () async {
                                      final picked = await showTimePicker(
                                        context: context,
                                        initialTime: _customTime,
                                      );
                                      if (picked != null) {
                                        setState(() => _customTime = picked);
                                      }
                                    },
                                    icon: const Icon(Icons.access_time_filled_rounded, size: 16),
                                    label: Text(
                                      'New Time: $customTimeDisplay',
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: const Color(0xFF1E1B4B),
                                      side: const BorderSide(color: Color(0xFF6366F1), width: 1.5),
                                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            // Live AI Clash Evaluation for Custom Date
                            _buildSlotEvaluationCard(customEval, isCustomOverride: true),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _meetUrlController,
                            style: const TextStyle(fontSize: 12),
                            decoration: InputDecoration(
                              labelText: 'Google Meet / Session Venue Link',
                              prefixIcon: const Icon(Icons.videocam_outlined, size: 18),
                              isDense: true,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _adminNoteController,
                            style: const TextStyle(fontSize: 12),
                            decoration: InputDecoration(
                              labelText: 'OUMGC Secretariat Broadcast Note',
                              prefixIcon: const Icon(Icons.verified_user_outlined, size: 18),
                              isDense: true,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (ticket != null && !showSideBySideChat) ...[
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 470,
                        child: _PanelChatWorkspaceWidget(
                          ticket: ticket,
                          senderName: 'OUMGC Secretariat',
                          senderRole: 'OUMGC Admin',
                          chatController: _chatInputController,
                          isAdminMode: true,
                        ),
                      ),
                    ],
                  ],
                ),
              );

              if (!showSideBySideChat) {
                return leftSchedulingPane;
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 6,
                    child: leftSchedulingPane,
                  ),
                  const VerticalDivider(width: 1, color: Color(0xFFCBD5E1)),
                  Expanded(
                    flex: 4,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: _PanelChatWorkspaceWidget(
                        ticket: ticket,
                        senderName: 'OUMGC Secretariat',
                        senderRole: 'OUMGC Admin',
                        chatController: _chatInputController,
                        isAdminMode: true,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          footer: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Text(
                'All ${involvedParties.length} Involved Parties (Candidate, Supervisors, Assessors/Examiners & Chairperson) will receive instant official notifications.',
                style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    key: const ValueKey('confirm_reschedule_and_notify_all_btn'),
                    onPressed: () {
                      final meetUrl = _meetUrlController.text.trim();
                      final note = _adminNoteController.text.trim();

                      if (!_useCustomAdminDate && ticket != null) {
                        final notified = SessionRescheduleHubService.instance
                            .confirmScheduleAndNotifyAllParties(
                          ticketId: ticket.ticketId,
                          selectedSlotIndex: _selectedSlotIdx.clamp(0, ticket.proposedSlots.length - 1),
                          customMeetUrl: meetUrl,
                          adminRemarks: note,
                        );
                        Navigator.of(context).pop();
                        widget.onScheduleConfirmed(
                          ticket.confirmedDateText ?? currentDate,
                          ticket.confirmedTimeText ?? currentTime,
                          ticket.confirmedMeetUrl ?? meetUrl,
                          sessionType,
                          candName,
                          notified,
                        );
                      } else {
                        final notified = SessionRescheduleHubService.instance
                            .confirmDirectCustomScheduleAndNotifyAll(
                          candidateId: candId,
                          candidateMatric: candMatric,
                          candidateName: candName,
                          programme: programme,
                          faculty: faculty,
                          sessionType: sessionType,
                          currentDateText: currentDate,
                          currentTimeText: currentTime,
                          customDateIso: customDateIso,
                          customDateDisplay: customDateDisplay,
                          customTimeDisplay: customTimeDisplay,
                          googleMeetUrl: meetUrl,
                          involvedParties: involvedParties,
                          existingTicketId: ticket?.ticketId,
                          adminRemarks: note,
                        );
                        Navigator.of(context).pop();
                        widget.onScheduleConfirmed(
                          customDateDisplay,
                          customTimeDisplay,
                          meetUrl,
                          sessionType,
                          candName,
                          notified,
                        );
                      }
                    },
                    icon: const Icon(Icons.campaign_rounded, size: 18),
                    label: Text(
                      _useCustomAdminDate
                          ? 'Set Custom Date & Notify All Involved Parties'
                          : 'Confirm Schedule & Notify All Involved Parties',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F2A4A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSlotEvaluationCard(AiSlotClashEvaluation ev, {bool isCustomOverride = false}) {
    final isSelected = isCustomOverride ? true : (_selectedSlotIdx == ev.slotIndex && !_useCustomAdminDate);
    final borderColor = ev.isAiRecommended && !ev.hasHardClash
        ? const Color(0xFF059669)
        : (isSelected ? const Color(0xFF1E3A8A) : const Color(0xFFCBD5E1));

    return GestureDetector(
      onTap: isCustomOverride
          ? null
          : () => setState(() {
                _useCustomAdminDate = false;
                _selectedSlotIdx = ev.slotIndex;
              }),
      child: Container(
        margin: EdgeInsets.only(bottom: isCustomOverride ? 0 : 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? (ev.hasHardClash ? const Color(0xFFFFFBEB) : const Color(0xFFF0FDF4))
              : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: borderColor,
            width: isSelected || ev.isAiRecommended ? 2.0 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (!isCustomOverride)
                  Radio<int>(
                    value: ev.slotIndex,
                    groupValue: _useCustomAdminDate ? -1 : _selectedSlotIdx,
                    activeColor: const Color(0xFF0F2A4A),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _useCustomAdminDate = false;
                          _selectedSlotIdx = v;
                        });
                      }
                    },
                  ),
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        isCustomOverride
                            ? 'Selected Custom Slot: ${ev.slot.dateDisplay} · ${ev.slot.timeDisplay}'
                            : 'Option ${ev.slot.optionNumber}: ${ev.slot.dateDisplay} · ${ev.slot.timeDisplay}',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: ev.hasHardClash
                              ? const Color(0xFFFEE2E2)
                              : (ev.isAiRecommended
                                  ? const Color(0xFFDCFCE7)
                                  : const Color(0xFFE0E7FF)),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          ev.aiVerdictBadge,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: ev.hasHardClash
                                ? const Color(0xFFB91C1C)
                                : (ev.isAiRecommended
                                    ? const Color(0xFF15803D)
                                    : const Color(0xFF3730A3)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  'Match: ${ev.compatibilityScore}%',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: ev.hasHardClash ? const Color(0xFFDC2626) : const Color(0xFF059669),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: ev.memberBreakdown.map((m) {
                final bg = m.hasHardClash
                    ? const Color(0xFFFEF2F2)
                    : (m.hasAdjacentLoad ? const Color(0xFFFFFBEB) : const Color(0xFFF8FAFC));
                final bd = m.hasHardClash
                    ? const Color(0xFFFCA5A5)
                    : (m.hasAdjacentLoad ? const Color(0xFFFDE68A) : const Color(0xFFE2E8F0));
                final fg = m.hasHardClash
                    ? const Color(0xFFB91C1C)
                    : (m.hasAdjacentLoad ? const Color(0xFFB45309) : const Color(0xFF0F172A));
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: bd),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        m.hasHardClash
                            ? Icons.error_outline_rounded
                            : (m.hasAdjacentLoad
                                ? Icons.warning_amber_rounded
                                : Icons.check_circle_outline_rounded),
                        size: 12.5,
                        color: m.hasHardClash
                            ? const Color(0xFFDC2626)
                            : (m.hasAdjacentLoad
                                ? const Color(0xFFD97706)
                                : const Color(0xFF16A34A)),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          '${m.partyRole}: ${m.partyName}${m.hasHardClash ? " (CLASH)" : (m.hasAdjacentLoad ? " (Same-Day Load)" : " ✓")}',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: m.hasHardClash ? FontWeight.w800 : FontWeight.w600,
                            color: fg,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            if (ev.clashSummaries.isNotEmpty) ...[
              const SizedBox(height: 6),
              ...ev.clashSummaries.map(
                (cText) => Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        ev.hasHardClash ? Icons.block_flipped : Icons.info_outline,
                        size: 13.5,
                        color: ev.hasHardClash ? const Color(0xFFDC2626) : const Color(0xFFD97706),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          cText,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: ev.hasHardClash ? const Color(0xFF991B1B) : const Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _metaCol(String label, String value) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF64748B),
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }
}
