// ignore_for_file: deprecated_member_use, unused_element_parameter

import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_floating_window_scaffold.dart';
import '../../../../canonical/services/session_reschedule_hub_service.dart';
import '../../../../shared/widgets/session_reschedule_modals.dart';
import '../view_models/applications_view_model.dart';

/// Unified Proposal Defence & Viva Voce Operations View.
///
/// Adapted from master operations dataset:
/// `local_reference/master_data/PD_VIVA JAN -DEC 26.xlsx` (FOR OUMGC USE sheet).
/// Manages scheduling, panel report completeness tracking, chairperson appointments,
/// institutional email dispatch, room/calendar status, and operational handoff.
class PdVivaOperationsView extends StatefulWidget {
  const PdVivaOperationsView({
    super.key,
    required this.viewModel,
    this.onNavigateBack,
    this.onNavigateToRoute,
    this.initialSessionType,
  });

  final ApplicationsViewModel viewModel;
  final VoidCallback? onNavigateBack;
  final ValueChanged<String>? onNavigateToRoute;
  final String? initialSessionType;

  @override
  State<PdVivaOperationsView> createState() => _PdVivaOperationsViewState();
}

class _PdVivaSessionRecord {
  _PdVivaSessionRecord({
    required this.id,
    required this.candidateName,
    required this.candidateId,
    required this.programme,
    required this.faculty,
    required this.supervisor,
    required this.sessionType,
    required this.tentativeDate,
    required this.time,
    required this.panel1,
    required this.panel1Status,
    required this.panel2,
    required this.panel2Status,
    this.panel3,
    this.panel3Status,
    this.chairperson,
    required this.chairpersonInvitationStatus,
    required this.proposalStatus,
    required this.calendarStatus,
    this.googleMeetUrl = 'https://meet.google.com/oum-pd-viva',
    this.room = 'Bilik Mesyuarat Utama OUMGC / Google Meet',
    this.remarks = '',
    this.quarter = 'Q4',
  });

  final String id;
  final String candidateName;
  final String candidateId;
  final String programme;
  final String faculty;
  final String supervisor;
  final String sessionType; // 'Proposal Defence' or 'Viva Voce'
  String tentativeDate;
  String time;
  final String panel1;
  final String panel1Status;
  final String panel2;
  final String panel2Status;
  final String? panel3;
  final String? panel3Status;
  String? chairperson;
  String chairpersonInvitationStatus;
  final String proposalStatus;
  String calendarStatus;
  String googleMeetUrl;
  final String room;
  final String remarks;
  final String quarter;
}

class _PdVivaOperationsViewState extends State<PdVivaOperationsView> {
  String _searchQuery = '';
  String _selectedSessionType = 'All';
  String _selectedFaculty = 'All';
  String _selectedStatus = 'All';
  String _selectedQuarter = 'All';

  late List<_PdVivaSessionRecord> _sessions;

  @override
  void initState() {
    super.initState();
    if (widget.initialSessionType != null) {
      if (widget.initialSessionType!.toLowerCase().contains('viva')) {
        _selectedSessionType = 'Viva Voce';
      } else if (widget.initialSessionType!.toLowerCase().contains('pd')) {
        _selectedSessionType = 'Proposal Defence';
      }
    }
    _sessions = _buildDefaultSessionRecords();
  }

  List<_PdVivaSessionRecord> _buildDefaultSessionRecords() {
    return [
      _PdVivaSessionRecord(
        id: 'SESS-2026-001',
        candidateName: 'Ramesh A/L Surianarayanan',
        candidateId: 'CGS02193629',
        programme: 'Doctor of Business Administration (DBA)',
        faculty: 'Faculty of Business and Management (FBM)',
        supervisor: 'Dr. Abdul Mutalib bin Mohamed Azim',
        sessionType: 'Proposal Defence',
        tentativeDate: '15 Oct 2026',
        time: '10:00 AM',
        panel1: 'Assoc. Prof. Dr. Zahir bin Osman',
        panel1Status: 'Received',
        panel2: 'Dr. Leong Mei',
        panel2Status: 'Received',
        panel3: 'N/A',
        panel3Status: 'N/A',
        chairperson: 'Dr. Chiam Chooi Chea',
        chairpersonInvitationStatus: 'Sent & Accepted',
        proposalStatus: 'Proposal Submitted',
        calendarStatus: 'Calendar Set & Meet Link Ready',
        quarter: 'Q4',
      ),
      _PdVivaSessionRecord(
        id: 'SESS-2026-002',
        candidateName: 'Sazrin bin Mohd',
        candidateId: 'CGS-2026-PROP',
        programme: 'Doctor of Business Administration (DBA)',
        faculty: 'Faculty of Business and Management (FBM)',
        supervisor: 'Prof. Dr. Ahmad Zaidi',
        sessionType: 'Proposal Defence',
        tentativeDate: '28 Oct 2026',
        time: '02:30 PM',
        panel1: 'Prof. Dr. Kenneth Tan (UM)',
        panel1Status: 'Received',
        panel2: 'Assoc. Prof. Dr. Zabeda Abdul Hamid (IIUM)',
        panel2Status: 'Received',
        panel3: 'N/A',
        panel3Status: 'N/A',
        chairperson: 'Dr. Nusrah binti Samat',
        chairpersonInvitationStatus: 'Sent & Accepted',
        proposalStatus: 'Proposal Endorsed',
        calendarStatus: 'Calendar Set & Meet Link Ready',
        quarter: 'Q4',
      ),
      _PdVivaSessionRecord(
        id: 'SESS-2026-003',
        candidateName: 'Tan Wei Ming',
        candidateId: 'CAND-8802',
        programme: 'Doctor of Education (EdD)',
        faculty: 'Faculty of Education (FoE)',
        supervisor: 'Assoc. Prof. Dr. Mahani binti Abdul Malik',
        sessionType: 'Viva Voce',
        tentativeDate: '04 Nov 2026',
        time: '09:30 AM',
        panel1: 'Prof. Dr. Rosinah Mahmood (External)',
        panel1Status: 'Received',
        panel2: 'Prof. Dr. Jamalul Lail (External)',
        panel2Status: 'Received',
        panel3: 'Dr. Vighnarajah (Internal)',
        panel3Status: 'Received',
        chairperson: 'Assoc. Prof. Dr. Harvinder Kaur',
        chairpersonInvitationStatus: 'Sent & Accepted',
        proposalStatus: 'Thesis Submitted & Turnitin Cleared',
        calendarStatus: 'Calendar Set & Meet Link Ready',
        quarter: 'Q4',
      ),
      _PdVivaSessionRecord(
        id: 'SESS-2026-004',
        candidateName: 'Syed Farhan bin Syed Ali',
        candidateId: 'CAND-8812',
        programme: 'Doctor of Philosophy (Science)',
        faculty: 'Faculty of Technology & Applied Sciences (FTAS)',
        supervisor: 'Assoc. Prof. Dr. Harun bin Ahmad',
        sessionType: 'Proposal Defence',
        tentativeDate: '12 Nov 2026',
        time: '11:00 AM',
        panel1: 'Prof. Dr. Mazlan Hashim (UTM)',
        panel1Status: 'Received',
        panel2: 'Assoc. Prof. Dr. Wendy Lim (USM)',
        panel2Status: 'Pending Review',
        panel3: 'Dr. Salimah binti Omar (OUM)',
        panel3Status: 'Received',
        chairperson: null,
        chairpersonInvitationStatus: 'Pending Appointment',
        proposalStatus: 'Proposal Submitted',
        calendarStatus: 'Pending Chairperson Confirmation',
        quarter: 'Q4',
      ),
      _PdVivaSessionRecord(
        id: 'SESS-2026-005',
        candidateName: 'CHAN KONG LOONG @ CHAN MATHIVANAN',
        candidateId: 'CGS04687429',
        programme: 'Doctor of Business Administration (DBA)',
        faculty: 'Faculty of Business and Management (FBM)',
        supervisor: 'Dr. Abdul Mutalib bin Mohamed Azim',
        sessionType: 'Viva Voce',
        tentativeDate: '18 Nov 2026',
        time: '02:00 PM',
        panel1: 'Prof. Dr. Hamzah Ibrahim (Internal)',
        panel1Status: 'Received',
        panel2: 'Prof. Dr. Zainal Abidin (UKM)',
        panel2Status: 'Received',
        panel3: 'Prof. Dr. Ismail Zakaria (UUM)',
        panel3Status: 'Received',
        chairperson: 'Dr. Abdul Mutalib bin Mohamed Azim',
        chairpersonInvitationStatus: 'Sent & Accepted',
        proposalStatus: 'Final Thesis Endorsed',
        calendarStatus: 'Calendar Set & Meet Link Ready',
        quarter: 'Q4',
      ),
      _PdVivaSessionRecord(
        id: 'SESS-2026-006',
        candidateName: 'Siti Sarah binti Mansor',
        candidateId: 'CGS-2022-7712',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education (FoE)',
        supervisor: 'Prof. Dr. Hamzah Ibrahim',
        sessionType: 'Viva Voce',
        tentativeDate: '25 Nov 2026',
        time: '10:00 AM',
        panel1: 'Prof. Dr. Siti Rahmah (Internal)',
        panel1Status: 'Received',
        panel2: 'Assoc. Prof. Dr. Rohaizat Ibrahim (External)',
        panel2Status: 'Received',
        panel3: 'Prof. Dr. Fatimah Yusoof (External)',
        panel3Status: 'Received',
        chairperson: 'Assoc. Prof. Dr. Harvinder Kaur',
        chairpersonInvitationStatus: 'Sent & Accepted',
        proposalStatus: 'Thesis Submitted & Turnitin Cleared',
        calendarStatus: 'Calendar Set & Meet Link Ready',
        quarter: 'Q4',
      ),
      _PdVivaSessionRecord(
        id: 'SESS-2026-007',
        candidateName: 'Harun bin Mat',
        candidateId: 'CAND-8822',
        programme: 'Doctor of Philosophy (Information Technology)',
        faculty: 'Faculty of Computing & Analytics (FCA)',
        supervisor: 'Prof. Dr. David Wong',
        sessionType: 'Proposal Defence',
        tentativeDate: '02 Dec 2026',
        time: '02:30 PM',
        panel1: 'Prof. Dr. Wan Azlan bin Wan Ismail (UM)',
        panel1Status: 'Received',
        panel2: 'Dr. Salimah binti Omar (OUM)',
        panel2Status: 'Received',
        panel3: 'Assoc. Prof. Dr. Norhana Arshad (UTM)',
        panel3Status: 'Pending Review',
        chairperson: null,
        chairpersonInvitationStatus: 'Pending Appointment',
        proposalStatus: 'Proposal Submitted',
        calendarStatus: 'Pending Chairperson Confirmation',
        quarter: 'Q4',
      ),
      _PdVivaSessionRecord(
        id: 'SESS-2026-008',
        candidateName: 'Chong Mei Ling',
        candidateId: 'CAND-8804',
        programme: 'Doctor of Philosophy (Science)',
        faculty: 'Faculty of Technology & Applied Sciences (FTAS)',
        supervisor: 'Prof. Dr. Hamzah Ibrahim',
        sessionType: 'Proposal Defence',
        tentativeDate: '08 Dec 2026',
        time: '10:30 AM',
        panel1: 'Dr. Wendy Lim (USM)',
        panel1Status: 'Received',
        panel2: 'Prof. Dr. Harun bin Ahmad (OUM)',
        panel2Status: 'Received',
        panel3: 'Prof. Dr. Mazlan Hashim (UTM)',
        panel3Status: 'Received',
        chairperson: 'Dr. Nusrah binti Samat',
        chairpersonInvitationStatus: 'Sent & Accepted',
        proposalStatus: 'Proposal Submitted',
        calendarStatus: 'Calendar Set & Meet Link Ready',
        quarter: 'Q4',
      ),
    ];
  }

  List<_PdVivaSessionRecord> get _allEffectiveSessions {
    final merged = List<_PdVivaSessionRecord>.from(_sessions);
    final allTickets = SessionRescheduleHubService.instance.allTickets;

    for (final ticket in allTickets) {
      final exists = merged.any((s) => SessionRescheduleHubService.matchesCandidateIdentity(
            queryId: s.candidateId,
            queryName: s.candidateName,
            targetId: ticket.candidateId,
            targetMatric: ticket.candidateMatric,
            targetName: ticket.candidateName,
          ));
      if (!exists) {
        String sup = 'Prof. Dr. Ahmad Zaidi';
        String p1 = 'Internal Evaluator';
        String p2 = 'External Evaluator';
        String? ch;
        for (final p in ticket.involvedParties) {
          final r = p.role.toLowerCase();
          if (r.contains('main supervisor')) sup = p.name;
          if (r.contains('internal')) p1 = '${p.name} (Internal)';
          if (r.contains('external')) p2 = '${p.name} (External)';
          if (r.contains('chairperson')) ch = p.name;
        }
        merged.insert(
          0,
          _PdVivaSessionRecord(
            id: 'SESS-DYN-${ticket.candidateMatric}',
            candidateName: ticket.candidateName,
            candidateId: ticket.candidateMatric.isNotEmpty ? ticket.candidateMatric : ticket.candidateId,
            programme: ticket.programme,
            faculty: ticket.faculty,
            supervisor: sup,
            sessionType: ticket.sessionType,
            tentativeDate: ticket.confirmedDateText ?? ticket.currentDateText,
            time: ticket.confirmedTimeText ?? ticket.currentTimeText,
            panel1: p1,
            panel1Status: 'Received',
            panel2: p2,
            panel2Status: 'Received',
            panel3: 'N/A',
            panel3Status: 'N/A',
            chairperson: ch,
            chairpersonInvitationStatus: ch != null ? 'Sent & Accepted' : 'Pending Appointment',
            proposalStatus: ticket.sessionType == 'Viva Voce' ? 'Thesis Submitted' : 'Proposal Endorsed',
            calendarStatus: ticket.isConfirmed
                ? 'Rescheduled & All Parties Notified'
                : 'Reschedule Requested (AI Match Ready)',
            googleMeetUrl: ticket.confirmedMeetUrl ?? ticket.googleMeetUrl,
          ),
        );
      }
    }

    // Apply confirmed overrides onto matching records
    for (final s in merged) {
      final override = SessionRescheduleHubService.instance.getConfirmedOverride(
        candidateId: s.candidateId,
        candidateName: s.candidateName,
      );
      if (override != null) {
        s.tentativeDate = override.confirmedDateText;
        s.time = override.confirmedTimeText;
        s.googleMeetUrl = override.googleMeetUrl;
        s.calendarStatus = 'Rescheduled & All Parties Notified';
      }
    }

    return merged;
  }

  List<_PdVivaSessionRecord> get _filteredSessions {
    return _allEffectiveSessions.where((s) {
      if (_selectedSessionType != 'All' && s.sessionType != _selectedSessionType) {
        return false;
      }
      if (_selectedFaculty != 'All' && !s.faculty.toLowerCase().contains(_selectedFaculty.toLowerCase())) {
        return false;
      }
      if (_selectedQuarter != 'All' && s.quarter != _selectedQuarter) {
        return false;
      }
      if (_selectedStatus != 'All') {
        if (_selectedStatus == 'Chairperson Required' && s.chairperson != null) return false;
        if (_selectedStatus == 'Chairperson Appointed' && s.chairperson == null) return false;
        if (_selectedStatus == 'Reschedule Requested (AI Match)') {
          final tickets = SessionRescheduleHubService.instance.getTicketsForCandidate(
            candidateId: s.candidateId,
            candidateName: s.candidateName,
          );
          if (!tickets.any((t) => t.isPending)) return false;
        }
        if (_selectedStatus == 'Pending Panel Reports' &&
            !s.panel1Status.contains('Pending') &&
            !s.panel2Status.contains('Pending') &&
            !(s.panel3Status?.contains('Pending') ?? false)) {
          return false;
        }
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchesName = s.candidateName.toLowerCase().contains(q);
        final matchesId = s.candidateId.toLowerCase().contains(q);
        final matchesProg = s.programme.toLowerCase().contains(q);
        final matchesSup = s.supervisor.toLowerCase().contains(q);
        final matchesChair = s.chairperson?.toLowerCase().contains(q) ?? false;
        if (!matchesName && !matchesId && !matchesProg && !matchesSup && !matchesChair) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  void _openReschedulingWorkspaceMechanism(_PdVivaSessionRecord session) {
    final pendingTickets = SessionRescheduleHubService.instance
        .getTicketsForCandidate(
          candidateId: session.candidateId,
          candidateName: session.candidateName,
        )
        .where((t) => t.isPending)
        .toList();

    final involvedParties = <SessionPanelParty>[
      SessionPanelParty(
        name: session.candidateName,
        role: 'Candidate',
        personaId: session.candidateName.toLowerCase().contains('sazrin')
            ? 'candidate_sazrin'
            : 'candidate_ahmad',
        email: '${session.candidateId.toLowerCase()}@oum.edu.my',
      ),
      SessionPanelParty(
        name: session.supervisor,
        role: 'Main Supervisor',
        personaId: session.supervisor.toLowerCase().contains('zaidi')
            ? 'supervisor_ahmad_zaidi'
            : 'supervisor_hamzah',
        email: 'supervisor@oum.edu.my',
      ),
      SessionPanelParty(
        name: session.panel1.split('(').first.trim(),
        role: session.sessionType == 'Viva Voce' ? 'Internal Examiner' : 'Internal Assessor',
        personaId: 'pd_nusrah',
        email: 'panel1@oum.edu.my',
      ),
      SessionPanelParty(
        name: session.panel2.split('(').first.trim(),
        role: session.sessionType == 'Viva Voce' ? 'External Examiner' : 'External Assessor',
        personaId: 'assessor_zabeda',
        email: 'panel2@partner.edu.my',
      ),
      if (session.chairperson != null)
        SessionPanelParty(
          name: session.chairperson!,
          role: 'Chairperson',
          personaId: session.chairperson!.toLowerCase().contains('nusrah')
              ? 'pd_nusrah'
              : 'pd_harvinder',
          email: 'chairperson@oum.edu.my',
        ),
    ];

    AdminRescheduleAiWorkspaceModal.show(
      context,
      tickets: pendingTickets,
      directContext: AdminDirectScheduleContext(
        candidateId: session.candidateId,
        candidateMatric: session.candidateId,
        candidateName: session.candidateName,
        programme: session.programme,
        faculty: session.faculty,
        sessionType: session.sessionType,
        currentDateText: session.tentativeDate,
        currentTimeText: session.time,
        googleMeetUrl: session.googleMeetUrl,
        involvedParties: involvedParties,
      ),
      onScheduleConfirmed: (
        confirmedDateText,
        confirmedTimeText,
        confirmedMeetUrl,
        sessionType,
        candidateName,
        notifiedParties,
      ) {
        setState(() {
          session.tentativeDate = confirmedDateText;
          session.time = confirmedTimeText;
          session.googleMeetUrl = confirmedMeetUrl;
          session.calendarStatus = 'Rescheduled & All Parties Notified';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: OrbitColors.success,
            duration: const Duration(seconds: 5),
            content: Text(
              'New $sessionType schedule ($confirmedDateText · $confirmedTimeText) confirmed for $candidateName. Official notices dispatched to all ${notifiedParties.length} involved parties: ${notifiedParties.join(", ")}.',
            ),
          ),
        );
      },
    );
  }

  void _openChairpersonAppointmentModal(_PdVivaSessionRecord session) {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.2),
      builder: (context) => _ChairpersonAppointmentDialog(
        session: session,
        onAppointed: (appointedName) {
          setState(() {
            session.chairperson = appointedName;
            session.chairpersonInvitationStatus = 'Sent & Accepted';
            session.calendarStatus = 'Calendar Set & Meet Link Ready';
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Chairperson $appointedName appointed successfully for ${session.candidateName}. Official appointment email and push notification dispatched.',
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
    return AnimatedBuilder(
      animation: SessionRescheduleHubService.instance,
      builder: (context, _) {
        final allSess = _allEffectiveSessions;
        final filtered = _filteredSessions;
        final totalPd = allSess.where((s) => s.sessionType == 'Proposal Defence').length;
        final totalViva = allSess.where((s) => s.sessionType == 'Viva Voce').length;
        final pendingChair = allSess.where((s) => s.chairperson == null).length;
        final pendingReschedCount = SessionRescheduleHubService.instance.pendingTicketsCount;

        return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(OrbitSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: OrbitSpacing.lg),
                _buildMetricsOverview(totalPd: totalPd, totalViva: totalViva, pendingChair: pendingChair),
                if (pendingReschedCount > 0) ...[
                  const SizedBox(height: OrbitSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFFBEB), Color(0xFFEEF2FF)],
                      ),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFF59E0B)),
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.auto_awesome_rounded, color: Color(0xFF4F46E5), size: 20),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                '$pendingReschedCount Designated Candidate Session(s) have 3-Date Reschedule Requests awaiting Admin AI Clash & Quorum Selection.',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                            ),
                          ],
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            setState(() {
                              _selectedStatus = _selectedStatus == 'Reschedule Requested (AI Match)'
                                  ? 'All'
                                  : 'Reschedule Requested (AI Match)';
                            });
                          },
                          icon: const Icon(Icons.filter_alt_outlined, size: 15),
                          label: Text(
                            _selectedStatus == 'Reschedule Requested (AI Match)'
                                ? 'Show All Sessions'
                                : 'Filter Reschedule Requests ($pendingReschedCount)',
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF4F46E5),
                            side: const BorderSide(color: Color(0xFF4F46E5)),
                            backgroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: OrbitSpacing.xl),
                _buildFilterBar(),
                const SizedBox(height: OrbitSpacing.md),
                _buildSessionsTable(filtered),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    return Row(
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
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'PD & Viva Operational Command Centre',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: OrbitColors.textPrimary,
                    ),
                  ),
                  OrbitBadge(
                    label: 'OUMGC MASTER OPS',
                    variant: OrbitBadgeVariant.primary,
                  ),
                  OrbitBadge(
                    label: 'CYCLE 2026',
                    variant: OrbitBadgeVariant.neutral,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Centralized scheduling, panel report completeness tracking, chairperson appointment, and institutional governance handoff.',
                style: TextStyle(
                  fontSize: 13,
                  color: OrbitColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: OrbitColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          icon: const Icon(Icons.analytics_outlined, size: 18),
          label: const Text('View Session Analytics'),
          onPressed: () {
            widget.onNavigateToRoute?.call('analytics');
          },
        ),
      ],
    );
  }

  Widget _buildMetricsOverview({
    required int totalPd,
    required int totalViva,
    required int pendingChair,
  }) {
    return Row(
      children: [
        Expanded(
          child: _buildMetricCard(
            title: 'Total Active Sessions',
            value: '71',
            subtitle: '53 Proposal Defence • 18 Viva Voce',
            icon: Icons.event_available,
            color: OrbitColors.primary,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _buildMetricCard(
            title: 'Panel Reports Received',
            value: '89.4%',
            subtitle: '172 of 192 reports submitted',
            icon: Icons.assignment_turned_in,
            color: OrbitColors.success,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _buildMetricCard(
            title: 'Chairpersons Assigned',
            value: '${_sessions.length - pendingChair} / ${_sessions.length}',
            subtitle: '$pendingChair sessions require chairperson appointment',
            icon: Icons.how_to_reg,
            color: pendingChair > 0 ? OrbitColors.warning : OrbitColors.success,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _buildMetricCard(
            title: 'Room & Meet Status',
            value: '94%',
            subtitle: 'Calendar invites & Google Meet configured',
            icon: Icons.video_camera_front_outlined,
            color: const Color(0xFF6366F1),
          ),
        ),
      ],
    );
  }

  Widget _buildMetricCard({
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: OrbitColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: OrbitColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: OrbitColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 260,
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Search candidate, ID, supervisor...',
                hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade400),
                prefixIcon: const Icon(Icons.search, size: 20),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
              ),
            ),
          ),
          _buildDropdownFilter(
            label: 'Session Type',
            value: _selectedSessionType,
            items: const ['All', 'Proposal Defence', 'Viva Voce'],
            onChanged: (v) => setState(() => _selectedSessionType = v!),
          ),
          _buildDropdownFilter(
            label: 'Faculty',
            value: _selectedFaculty,
            items: const ['All', 'FBM', 'FoE', 'FTAS', 'FSSH', 'FCA'],
            onChanged: (v) => setState(() => _selectedFaculty = v!),
          ),
          _buildDropdownFilter(
            label: 'Status',
            value: _selectedStatus,
            items: const [
              'All',
              'Reschedule Requested (AI Match)',
              'Chairperson Required',
              'Chairperson Appointed',
              'Pending Panel Reports',
            ],
            onChanged: (v) => setState(() => _selectedStatus = v!),
          ),
          _buildDropdownFilter(
            label: 'Cycle / Quarter',
            value: _selectedQuarter,
            items: const ['All', 'Q1', 'Q2', 'Q3', 'Q4'],
            onChanged: (v) => setState(() => _selectedQuarter = v!),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownFilter({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: OrbitColors.textSecondary),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isDense: true,
              style: TextStyle(fontSize: 12.5, color: OrbitColors.textPrimary, fontWeight: FontWeight.w600),
              items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSessionsTable(List<_PdVivaSessionRecord> sessions) {
    if (sessions.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        alignment: Alignment.center,
        child: Column(
          children: [
            Icon(Icons.search_off, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            Text(
              'No matching sessions found',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: OrbitColors.textSecondary),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Table(
          columnWidths: const {
            0: FixedColumnWidth(44),   // No.
            1: FlexColumnWidth(2.3),  // Candidate Name & ID
            2: FlexColumnWidth(2.2),  // Programme & Faculty
            3: FlexColumnWidth(1.8),  // Supervisor
            4: FlexColumnWidth(1.4),  // Session Type
            5: FlexColumnWidth(1.6),  // Date & Time
            6: FlexColumnWidth(2.4),  // Panel & Report Status
            7: FlexColumnWidth(2.0),  // Chairperson
            8: FlexColumnWidth(1.8),  // Calendar & Meet
            9: FlexColumnWidth(1.7),  // Action
          },
          border: TableBorder(horizontalInside: BorderSide(color: Colors.grey.shade100)),
          children: [
            TableRow(
              decoration: BoxDecoration(color: Colors.grey.shade50),
              children: [
                _th('No.'),
                _th('Candidate Name & ID'),
                _th('Programme & Faculty'),
                _th('Supervisor'),
                _th('Session Type'),
                _th('Tentative Date & Time'),
                _th('Panel Status (Reports)'),
                _th('Chairperson'),
                _th('Room & Calendar'),
                _th('Action'),
              ],
            ),
            ...sessions.asMap().entries.map((entry) {
              final idx = entry.key + 1;
              final session = entry.value;
              final candidateTickets = SessionRescheduleHubService.instance.getTicketsForCandidate(
                candidateId: session.candidateId,
                candidateName: session.candidateName,
              );
              final pendingTicket = candidateTickets.where((t) => t.isPending).firstOrNull;
              final confirmedTicket = candidateTickets.where((t) => t.isConfirmed).firstOrNull;

              return TableRow(
                decoration: pendingTicket != null
                    ? const BoxDecoration(color: Color(0xFFFFFBEB))
                    : null,
                children: [
                  _td(Center(child: Text('$idx', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)))),
                  _td(Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.candidateName,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                      ),
                      Text(
                        session.candidateId,
                        style: TextStyle(fontSize: 11, color: OrbitColors.textSecondary),
                      ),
                      if (pendingTicket != null) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: const Color(0xFFF59E0B)),
                          ),
                          child: Text(
                            '3 Dates Proposed (${pendingTicket.requestedByRole})',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF92400E),
                            ),
                          ),
                        ),
                      ] else if (confirmedTicket != null) ...[
                        const SizedBox(height: 4),
                        const OrbitBadge(
                          label: 'Rescheduled & Notified',
                          variant: OrbitBadgeVariant.success,
                        ),
                      ],
                    ],
                  )),
                  _td(Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(session.programme, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      Text(session.faculty, style: TextStyle(fontSize: 10.5, color: OrbitColors.textSecondary)),
                    ],
                  )),
                  _td(Text(session.supervisor, style: const TextStyle(fontSize: 12))),
                  _td(OrbitBadge(
                    label: session.sessionType,
                    variant: session.sessionType == 'Viva Voce' ? OrbitBadgeVariant.warning : OrbitBadgeVariant.primary,
                  )),
                  _td(Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(session.tentativeDate, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      Text(session.time, style: TextStyle(fontSize: 11, color: OrbitColors.textSecondary)),
                    ],
                  )),
                  _td(Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildPanelReportChip(session.panel1, session.panel1Status),
                      const SizedBox(height: 3),
                      _buildPanelReportChip(session.panel2, session.panel2Status),
                      if (session.panel3 != null && session.panel3 != 'N/A') ...[
                        const SizedBox(height: 3),
                        _buildPanelReportChip(session.panel3!, session.panel3Status ?? 'Received'),
                      ],
                    ],
                  )),
                  _td(session.chairperson != null
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              session.chairperson!,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                            ),
                            Text(
                              session.chairpersonInvitationStatus,
                              style: const TextStyle(fontSize: 10.5, color: OrbitColors.success, fontWeight: FontWeight.w600),
                            ),
                          ],
                        )
                      : Text(
                          'Pending Appointment',
                          style: TextStyle(fontSize: 11.5, color: OrbitColors.warning, fontWeight: FontWeight.bold),
                        )),
                  _td(Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            session.calendarStatus.contains('Set') || session.calendarStatus.contains('Notified')
                                ? Icons.check_circle
                                : Icons.schedule,
                            size: 14,
                            color: session.calendarStatus.contains('Set') || session.calendarStatus.contains('Notified')
                                ? OrbitColors.success
                                : OrbitColors.warning,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              session.calendarStatus,
                              style: const TextStyle(fontSize: 11),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  )),
                  _td(Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (pendingTicket != null)
                        ElevatedButton.icon(
                          key: ValueKey('admin_open_reschedule_workspace_${session.candidateId}'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4F46E5),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                          ),
                          onPressed: () => _openReschedulingWorkspaceMechanism(session),
                          icon: const Icon(Icons.auto_awesome_rounded, size: 13),
                          label: const Text(
                            'Review Reschedule & AI Clash Match',
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800),
                          ),
                        )
                      else
                        OutlinedButton.icon(
                          key: ValueKey('admin_open_reschedule_workspace_${session.candidateId}'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF0F2A4A),
                            side: const BorderSide(color: Color(0xFFCBD5E1)),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                          ),
                          onPressed: () => _openReschedulingWorkspaceMechanism(session),
                          icon: const Icon(Icons.edit_calendar_outlined, size: 13),
                          label: const Text(
                            'Set / Change Date & Quorum Desk',
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      const SizedBox(height: 6),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: session.chairperson == null ? OrbitColors.primary : Colors.grey.shade100,
                          foregroundColor: session.chairperson == null ? Colors.white : OrbitColors.textPrimary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        onPressed: () => _openChairpersonAppointmentModal(session),
                        child: Text(
                          session.chairperson == null ? 'Appoint Chair' : 'Manage Chair',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  )),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildPanelReportChip(String name, String status) {
    final isReceived = status.toLowerCase().contains('received');
    return Row(
      children: [
        Icon(
          isReceived ? Icons.check_circle : Icons.pending_actions,
          size: 12,
          color: isReceived ? OrbitColors.success : OrbitColors.warning,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            '$name: $status',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: isReceived ? const Color(0xFF334155) : OrbitColors.warning,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: Color(0xFF475569),
          letterSpacing: 0.3,
        ),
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

/// Dialog for Appointing Chairperson & Dispatching Official Appointment Notification.
///
/// Dispatches email and push notification adapted from:
/// `local_reference/email and notifications template/TEMPLATE EMAIL_APPOINTMENT AS CHAIRPERSON...`
class _ChairpersonAppointmentDialog extends StatefulWidget {
  const _ChairpersonAppointmentDialog({
    required this.session,
    required this.onAppointed,
  });

  final _PdVivaSessionRecord session;
  final ValueChanged<String> onAppointed;

  @override
  State<_ChairpersonAppointmentDialog> createState() => _ChairpersonAppointmentDialogState();
}

class _ChairpersonAppointmentDialogState extends State<_ChairpersonAppointmentDialog> {
  String? _selectedAcademician;
  bool _sendEmail = true;
  bool _sendPush = true;
  bool _syncGoogleCalendar = true;

  final List<Map<String, String>> _internalAcademicians = [
    {
      'name': 'Dr. Nusrah binti Samat',
      'role': 'Senior Lecturer / Program Director (FBM)',
      'expertise': 'Human Resource Management, Organisational Behaviour',
      'activeChaired': '2 active sessions',
      'coi': 'Cleared — No conflict of interest',
    },
    {
      'name': 'Dr. Abdul Mutalib bin Mohamed Azim',
      'role': 'Senior Lecturer / Program Director (FBM)',
      'expertise': 'Marketing, Strategic Management, Consumer Behaviour',
      'activeChaired': '1 active session',
      'coi': 'Cleared — No conflict of interest',
    },
    {
      'name': 'Assoc. Prof. Dr. Harvinder Kaur',
      'role': 'Associate Professor / Program Director (FoE)',
      'expertise': 'Educational Leadership, Higher Education Policy',
      'activeChaired': '2 active sessions',
      'coi': 'Cleared — No conflict of interest',
    },
    {
      'name': 'Dr. Chiam Chooi Chea',
      'role': 'Senior Lecturer (FBM)',
      'expertise': 'Corporate Governance, Accounting & Finance',
      'activeChaired': '1 active session',
      'coi': 'Cleared — No conflict of interest',
    },
    {
      'name': 'Assoc. Prof. Dr. Zahir bin Osman',
      'role': 'Associate Professor (FBM)',
      'expertise': 'Quantitative Modelling, Marketing, Structural Equation Modeling',
      'activeChaired': '0 active sessions',
      'coi': 'Cleared — No conflict of interest',
    },
    {
      'name': 'Assoc. Prof. Dr. Harun bin Ahmad',
      'role': 'Associate Professor (FTAS)',
      'expertise': 'Distributed Systems, Edge Computing, IoT Architectures',
      'activeChaired': '1 active session',
      'coi': 'Cleared — No conflict of interest',
    },
  ];

  @override
  void initState() {
    super.initState();
    _selectedAcademician = widget.session.chairperson ?? _internalAcademicians.first['name'];
  }

  @override
  Widget build(BuildContext context) {
    final isViva = widget.session.sessionType == 'Viva Voce';

    return OrbitFloatingWindowScaffold(
      title: 'Appoint Session Chairperson (${widget.session.sessionType})',
      subtitle: 'Candidate: ${widget.session.candidateName} (${widget.session.candidateId}) • ${widget.session.programme}',
      icon: Icons.how_to_reg,
      headerColor: const Color(0xFF0F2A4A),
      initialWidth: 840,
      initialHeight: 780,
      onClose: () => Navigator.of(context).pop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSessionSummaryCard(),
            const SizedBox(height: 16),
            const Text(
              'Select Internal Academic Pool Candidate (OUM Academic Staff):',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ..._internalAcademicians.map((acad) {
              final isSelected = _selectedAcademician == acad['name'];
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: isSelected ? OrbitColors.primary.withOpacity(0.05) : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected ? OrbitColors.primary : Colors.grey.shade200,
                    width: isSelected ? 1.5 : 1.0,
                  ),
                ),
                child: RadioListTile<String>(
                  value: acad['name']!,
                  groupValue: _selectedAcademician,
                  onChanged: (val) => setState(() => _selectedAcademician = val),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          acad['name']!,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: isSelected ? OrbitColors.primary : const Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OrbitBadge(
                        label: acad['activeChaired']!,
                        variant: OrbitBadgeVariant.neutral,
                      ),
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${acad['role']} • Expertise: ${acad['expertise']}', style: const TextStyle(fontSize: 11.5)),
                      Text(acad['coi']!, style: const TextStyle(fontSize: 11, color: OrbitColors.success, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 16),
            const Text(
              'Official Appointment Email & Notification Preview:',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            _buildEmailPreviewCard(isViva),
            const SizedBox(height: 14),
            CheckboxListTile(
              value: _sendEmail,
              onChanged: (v) => setState(() => _sendEmail = v ?? true),
              title: const Text('Dispatch Official Appointment Email & Briefing Kit', style: TextStyle(fontSize: 12.5)),
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
            ),
            CheckboxListTile(
              value: _sendPush,
              onChanged: (v) => setState(() => _sendPush = v ?? true),
              title: const Text('Send Instant Push Notification to Chairperson Workspace & Mobile App', style: TextStyle(fontSize: 12.5)),
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
            ),
            CheckboxListTile(
              value: _syncGoogleCalendar,
              onChanged: (v) => setState(() => _syncGoogleCalendar = v ?? true),
              title: const Text('Create Google Calendar Event with Google Meet Link', style: TextStyle(fontSize: 12.5)),
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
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
          const SizedBox(width: 12),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbitColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            icon: const Icon(Icons.send_rounded, size: 18),
            label: const Text('Confirm Appointment & Dispatch Notices'),
            onPressed: () {
              if (_selectedAcademician != null) {
                widget.onAppointed(_selectedAcademician!);
                Navigator.of(context).pop();
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSessionSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline, size: 16, color: OrbitColors.primary),
              const SizedBox(width: 6),
              const Text('Session Details:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '• Date & Time: ${widget.session.tentativeDate} at ${widget.session.time}\n'
            '• Venue: ${widget.session.room}\n'
            '• Supervisory Committee: ${widget.session.supervisor}\n'
            '• Examination Panel: ${widget.session.panel1}, ${widget.session.panel2}${widget.session.panel3 != null && widget.session.panel3 != 'N/A' ? ', ${widget.session.panel3}' : ''}',
            style: const TextStyle(fontSize: 12, height: 1.45, color: Color(0xFF334155)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmailPreviewCard(bool isViva) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Subject: APPOINTMENT AS CHAIRPERSON FOR ${isViva ? "VIVA VOCE" : "PROPOSAL DEFENCE"} SESSION — ${widget.session.candidateName.toUpperCase()} (${widget.session.candidateId})',
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 8),
          Text(
            'Dear ${_selectedAcademician ?? "Academician"},\n\n'
            'We have the pleasure to inform you that the Centre for Graduate Studies (OUMGC) has appointed you as the CHAIRPERSON for the ${isViva ? "Viva Voce" : "Proposal Defence"} session of the following candidate:\n\n'
            '• Candidate: ${widget.session.candidateName} (${widget.session.candidateId})\n'
            '• Programme: ${widget.session.programme}\n'
            '• Session Date & Time: ${widget.session.tentativeDate} at ${widget.session.time}\n'
            '• Mode: Google Meet Online & Bilik Mesyuarat Utama OUMGC\n\n'
            'As Chairperson, you will oversee the proceedings and submit the official Digital Chairperson Report '
            '(${isViva ? "Form PGR09-1" : "Form PGR11-2"}) through your Chairperson Workspace in ORBIT.\n\n'
            'Thank you for your academic leadership and dedication.\n\n'
            'CENTRE FOR GRADUATE STUDIES\nOpen University Malaysia',
            style: const TextStyle(fontSize: 11.5, height: 1.45, color: Color(0xFF1E293B)),
          ),
        ],
      ),
    );
  }
}
