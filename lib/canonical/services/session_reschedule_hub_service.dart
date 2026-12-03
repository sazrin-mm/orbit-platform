import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../shared/services/notifications/orbit_notification_service.dart';
import '../../shared/services/shared_storage/shared_storage.dart';
import '../models/assessor_appointment_models.dart';
import 'assessor_appointment_service.dart';

/// A single proposed reschedule date & time option (1 of up to 3).
class RescheduleProposedSlot {
  final int optionNumber;
  final String dateIso; // YYYY-MM-DD
  final String dateDisplay; // e.g. 01 Dec 2026
  final String timeDisplay; // e.g. 09:30 AM - 12:30 PM

  const RescheduleProposedSlot({
    required this.optionNumber,
    required this.dateIso,
    required this.dateDisplay,
    required this.timeDisplay,
  });

  Map<String, dynamic> toJson() => {
        'optionNumber': optionNumber,
        'dateIso': dateIso,
        'dateDisplay': dateDisplay,
        'timeDisplay': timeDisplay,
      };

  factory RescheduleProposedSlot.fromJson(Map<String, dynamic> json) {
    return RescheduleProposedSlot(
      optionNumber: (json['optionNumber'] as num?)?.toInt() ?? 1,
      dateIso: json['dateIso'] as String? ?? '2026-12-01',
      dateDisplay: json['dateDisplay'] as String? ?? '01 Dec 2026',
      timeDisplay: json['timeDisplay'] as String? ?? '10:00 AM - 12:00 PM',
    );
  }
}

/// Involved party in a Proposal Defence or Viva Voce session.
class SessionPanelParty {
  final String name;
  final String role; // Candidate, Main Supervisor, Co-Supervisor, Internal Assessor, External Assessor, Internal Examiner, External Examiner, Chairperson
  final String personaId; // Target ORBIT persona ID for notification routing
  final String email;

  const SessionPanelParty({
    required this.name,
    required this.role,
    required this.personaId,
    required this.email,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'role': role,
        'personaId': personaId,
        'email': email,
      };

  factory SessionPanelParty.fromJson(Map<String, dynamic> json) {
    return SessionPanelParty(
      name: json['name'] as String? ?? '',
      role: json['role'] as String? ?? 'Panelist',
      personaId: json['personaId'] as String? ?? 'manager',
      email: json['email'] as String? ?? '',
    );
  }
}

/// Chat message exchanged among OUMGC Admin and panel members to match proposed dates and obtain quorum agreement.
class RescheduleChatMessage {
  final String id;
  final String senderName;
  final String senderRole;
  final String message;
  final DateTime timestamp;
  final String? agreedOptionLabel;
  final bool isSystemBroadcast;

  const RescheduleChatMessage({
    required this.id,
    required this.senderName,
    required this.senderRole,
    required this.message,
    required this.timestamp,
    this.agreedOptionLabel,
    this.isSystemBroadcast = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'senderName': senderName,
        'senderRole': senderRole,
        'message': message,
        'timestamp': timestamp.toIso8601String(),
        'agreedOptionLabel': agreedOptionLabel,
        'isSystemBroadcast': isSystemBroadcast,
      };

  factory RescheduleChatMessage.fromJson(Map<String, dynamic> json) {
    return RescheduleChatMessage(
      id: json['id'] as String? ?? 'MSG-0',
      senderName: json['senderName'] as String? ?? 'OUMGC Secretariat',
      senderRole: json['senderRole'] as String? ?? 'Secretariat',
      message: json['message'] as String? ?? '',
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ?? DateTime.now(),
      agreedOptionLabel: json['agreedOptionLabel'] as String?,
      isSystemBroadcast: json['isSystemBroadcast'] as bool? ?? false,
    );
  }
}

/// Canonical multi-role 3-date rescheduling ticket channeled to Admin "PD & Viva Operational Command Centre".
/// Once approved (`Confirmed & Dispatched`), active UI banners disappear and this record is retained in backend history only.
class SessionRescheduleTicket {
  final String ticketId;
  final String candidateId;
  final String candidateMatric;
  final String candidateName;
  final String programme;
  final String faculty;
  final String sessionType; // 'Proposal Defence' or 'Viva Voce'
  final String currentDateText;
  final String currentTimeText;
  final String googleMeetUrl;
  final String requestedByName;
  final String requestedByRole; // Candidate, Internal Assessor, External Assessor, Internal Examiner, External Examiner, Chairperson, OUMGC Admin
  final String reason;
  final String remarks;
  final List<RescheduleProposedSlot> proposedSlots;
  final List<SessionPanelParty> involvedParties;
  final DateTime submittedAt;
  String status; // 'Pending OUMGC Review' or 'Confirmed & Dispatched'
  String progressStage; // 'Applied', 'Awaiting Confirmation', or 'Approved'
  int followUpCount;
  DateTime? lastFollowUpAt;
  final List<RescheduleChatMessage> chatMessages;
  final Map<String, String> partyAgreements; // key: role or name -> e.g. 'Agreed (Option 3)' / 'Pending Agreement'
  int? confirmedSlotIndex;
  String? confirmedDateText;
  String? confirmedTimeText;
  String? confirmedMeetUrl;
  String? confirmedByAdminNote;
  DateTime? confirmedAt;

  SessionRescheduleTicket({
    required this.ticketId,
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
    required this.reason,
    required this.remarks,
    required this.proposedSlots,
    required this.involvedParties,
    required this.submittedAt,
    this.status = 'Pending OUMGC Review',
    this.progressStage = 'Awaiting Confirmation',
    this.followUpCount = 0,
    this.lastFollowUpAt,
    List<RescheduleChatMessage>? chatMessages,
    Map<String, String>? partyAgreements,
    this.confirmedSlotIndex,
    this.confirmedDateText,
    this.confirmedTimeText,
    this.confirmedMeetUrl,
    this.confirmedByAdminNote,
    this.confirmedAt,
  })  : chatMessages = chatMessages ?? <RescheduleChatMessage>[],
        partyAgreements = partyAgreements ?? <String, String>{};

  bool get isPending => status == 'Pending OUMGC Review';
  bool get isConfirmed => status == 'Confirmed & Dispatched';

  Map<String, dynamic> toJson() => {
        'ticketId': ticketId,
        'candidateId': candidateId,
        'candidateMatric': candidateMatric,
        'candidateName': candidateName,
        'programme': programme,
        'faculty': faculty,
        'sessionType': sessionType,
        'currentDateText': currentDateText,
        'currentTimeText': currentTimeText,
        'googleMeetUrl': googleMeetUrl,
        'requestedByName': requestedByName,
        'requestedByRole': requestedByRole,
        'reason': reason,
        'remarks': remarks,
        'proposedSlots': proposedSlots.map((s) => s.toJson()).toList(),
        'involvedParties': involvedParties.map((p) => p.toJson()).toList(),
        'submittedAt': submittedAt.toIso8601String(),
        'status': status,
        'progressStage': progressStage,
        'followUpCount': followUpCount,
        'lastFollowUpAt': lastFollowUpAt?.toIso8601String(),
        'chatMessages': chatMessages.map((m) => m.toJson()).toList(),
        'partyAgreements': partyAgreements,
        'confirmedSlotIndex': confirmedSlotIndex,
        'confirmedDateText': confirmedDateText,
        'confirmedTimeText': confirmedTimeText,
        'confirmedMeetUrl': confirmedMeetUrl,
        'confirmedByAdminNote': confirmedByAdminNote,
        'confirmedAt': confirmedAt?.toIso8601String(),
      };

  factory SessionRescheduleTicket.fromJson(Map<String, dynamic> json) {
    final rawAgreements = json['partyAgreements'];
    final agreementsMap = <String, String>{};
    if (rawAgreements is Map) {
      rawAgreements.forEach((k, v) {
        agreementsMap[k.toString()] = v.toString();
      });
    }

    return SessionRescheduleTicket(
      ticketId: json['ticketId'] as String? ?? 'RSCH-0',
      candidateId: json['candidateId'] as String? ?? '',
      candidateMatric: json['candidateMatric'] as String? ?? '',
      candidateName: json['candidateName'] as String? ?? '',
      programme: json['programme'] as String? ?? '',
      faculty: json['faculty'] as String? ?? '',
      sessionType: json['sessionType'] as String? ?? 'Proposal Defence',
      currentDateText: json['currentDateText'] as String? ?? '',
      currentTimeText: json['currentTimeText'] as String? ?? '',
      googleMeetUrl: json['googleMeetUrl'] as String? ?? 'https://meet.google.com/oum-pd-viva',
      requestedByName: json['requestedByName'] as String? ?? '',
      requestedByRole: json['requestedByRole'] as String? ?? 'Panelist',
      reason: json['reason'] as String? ?? '',
      remarks: json['remarks'] as String? ?? '',
      proposedSlots: (json['proposedSlots'] as List<dynamic>? ?? const [])
          .map((e) => RescheduleProposedSlot.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      involvedParties: (json['involvedParties'] as List<dynamic>? ?? const [])
          .map((e) => SessionPanelParty.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      submittedAt: DateTime.tryParse(json['submittedAt'] as String? ?? '') ?? DateTime.now(),
      status: json['status'] as String? ?? 'Pending OUMGC Review',
      progressStage: json['progressStage'] as String? ?? 'Awaiting Confirmation',
      followUpCount: (json['followUpCount'] as num?)?.toInt() ?? 0,
      lastFollowUpAt: json['lastFollowUpAt'] != null ? DateTime.tryParse(json['lastFollowUpAt'] as String) : null,
      chatMessages: (json['chatMessages'] as List<dynamic>? ?? const [])
          .map((e) => RescheduleChatMessage.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      partyAgreements: agreementsMap,
      confirmedSlotIndex: (json['confirmedSlotIndex'] as num?)?.toInt(),
      confirmedDateText: json['confirmedDateText'] as String?,
      confirmedTimeText: json['confirmedTimeText'] as String?,
      confirmedMeetUrl: json['confirmedMeetUrl'] as String?,
      confirmedByAdminNote: json['confirmedByAdminNote'] as String?,
      confirmedAt: json['confirmedAt'] != null ? DateTime.tryParse(json['confirmedAt'] as String) : null,
    );
  }
}

/// Confirmed schedule override propagated across Candidate, Assessor, Examiner, Chairperson, and Admin views.
class ConfirmedSessionOverride {
  final String candidateKey;
  final String candidateName;
  final String sessionType;
  final String confirmedDateText;
  final String confirmedTimeText;
  final String googleMeetUrl;
  final DateTime updatedAt;

  const ConfirmedSessionOverride({
    required this.candidateKey,
    required this.candidateName,
    required this.sessionType,
    required this.confirmedDateText,
    required this.confirmedTimeText,
    required this.googleMeetUrl,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'candidateKey': candidateKey,
        'candidateName': candidateName,
        'sessionType': sessionType,
        'confirmedDateText': confirmedDateText,
        'confirmedTimeText': confirmedTimeText,
        'googleMeetUrl': googleMeetUrl,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory ConfirmedSessionOverride.fromJson(Map<String, dynamic> json) {
    return ConfirmedSessionOverride(
      candidateKey: json['candidateKey'] as String? ?? '',
      candidateName: json['candidateName'] as String? ?? '',
      sessionType: json['sessionType'] as String? ?? 'Proposal Defence',
      confirmedDateText: json['confirmedDateText'] as String? ?? '',
      confirmedTimeText: json['confirmedTimeText'] as String? ?? '',
      googleMeetUrl: json['googleMeetUrl'] as String? ?? '',
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

/// Per-member availability check for a single proposed reschedule date/time.
class PartyAvailabilityStatus {
  final String partyName;
  final String partyRole;
  final bool hasHardClash;
  final bool hasAdjacentLoad;
  final String statusNote;

  const PartyAvailabilityStatus({
    required this.partyName,
    required this.partyRole,
    required this.hasHardClash,
    this.hasAdjacentLoad = false,
    required this.statusNote,
  });
}

/// AI Background Clash & Quorum Analysis evaluation for one proposed slot.
class AiSlotClashEvaluation {
  final int slotIndex;
  final RescheduleProposedSlot slot;
  final int compatibilityScore; // 0..100
  final bool hasHardClash;
  final bool hasSoftWarning;
  final bool isAiRecommended;
  final List<String> clashSummaries;
  final List<PartyAvailabilityStatus> memberBreakdown;
  final String aiVerdictBadge;

  const AiSlotClashEvaluation({
    required this.slotIndex,
    required this.slot,
    required this.compatibilityScore,
    required this.hasHardClash,
    required this.hasSoftWarning,
    required this.isAiRecommended,
    required this.clashSummaries,
    required this.memberBreakdown,
    required this.aiVerdictBadge,
  });
}

/// Complete AI Clash & Optimal Date Analysis Report for a reschedule ticket.
class AiRescheduleAnalysisReport {
  final int recommendedSlotIndex;
  final String executiveSummary;
  final List<AiSlotClashEvaluation> slotEvaluations;

  const AiRescheduleAnalysisReport({
    required this.recommendedSlotIndex,
    required this.executiveSummary,
    required this.slotEvaluations,
  });
}

/// Institutional commitment entry in the master calendar used by MUNIRA AI Clash Detection.
class _InstitutionalCalendarCommitment {
  final String academicKeyword; // lowercase substring match on academic's name
  final String dateIso; // YYYY-MM-DD
  final String timeWindow; // 'AM' or 'PM' or 'ALL'
  final String sessionRef;
  final String description;

  const _InstitutionalCalendarCommitment({
    required this.academicKeyword,
    required this.dateIso,
    required this.timeWindow,
    required this.sessionRef,
    required this.description,
  });
}

/// Unified Canonical Service for Multi-Role 3-Date Rescheduling, Embedded AI Clash Detection,
/// Panel Quorum Coordination Chat, Admin Custom Date Override, and All-Party Broadcast.
class SessionRescheduleHubService extends ChangeNotifier {
  SessionRescheduleHubService._() {
    _ensureLoaded();
  }

  static final SessionRescheduleHubService instance = SessionRescheduleHubService._();

  static const String _ticketsStorageKey = 'orbit_session_reschedule_tickets_v2';
  static const String _overridesStorageKey = 'orbit_session_confirmed_overrides_v2';

  bool _loaded = false;
  final List<SessionRescheduleTicket> _tickets = [];
  final Map<String, ConfirmedSessionOverride> _overrides = {};

  /// Master institutional calendar commitments across Proposal Defences, Viva Voce sessions, and PGC/Senate sittings.
  static const List<_InstitutionalCalendarCommitment> _masterCalendarCommitments = [
    _InstitutionalCalendarCommitment(
      academicKeyword: 'nusrah',
      dateIso: '2026-11-25',
      timeWindow: 'PM',
      sessionRef: 'PD-NURUL-0905',
      description: 'Internal Assessor for Nurul Aini binti Kassim (Proposal Defence, 02:30 PM)',
    ),
    _InstitutionalCalendarCommitment(
      academicKeyword: 'nusrah',
      dateIso: '2026-11-26',
      timeWindow: 'PM',
      sessionRef: 'VIVA-LIM-0442',
      description: 'Chairperson for Michael Lim Wei Keat (Viva Voce, 02:30 PM)',
    ),
    _InstitutionalCalendarCommitment(
      academicKeyword: 'nusrah',
      dateIso: '2026-12-08',
      timeWindow: 'AM',
      sessionRef: 'SESS-2026-008',
      description: 'Appointed Chairperson for Chong Mei Ling (Proposal Defence, 10:30 AM)',
    ),
    _InstitutionalCalendarCommitment(
      academicKeyword: 'hamzah',
      dateIso: '2026-11-25',
      timeWindow: 'AM',
      sessionRef: 'SESS-2026-006',
      description: 'Main Supervisor in Siti Sarah binti Mansor Viva Voce (10:00 AM)',
    ),
    _InstitutionalCalendarCommitment(
      academicKeyword: 'hamzah',
      dateIso: '2026-12-08',
      timeWindow: 'AM',
      sessionRef: 'SESS-2026-008',
      description: 'Main Supervisor in Chong Mei Ling Proposal Defence (10:30 AM)',
    ),
    _InstitutionalCalendarCommitment(
      academicKeyword: 'david wong',
      dateIso: '2026-12-01',
      timeWindow: 'AM',
      sessionRef: 'FTAS-PGC-12',
      description: 'FTAS Doctoral Examination Board & Viva Sitting (09:30 AM - 12:00 PM)',
    ),
    _InstitutionalCalendarCommitment(
      academicKeyword: 'david wong',
      dateIso: '2026-12-02',
      timeWindow: 'PM',
      sessionRef: 'SESS-2026-007',
      description: 'Main Supervisor in Harun bin Mat Proposal Defence (02:30 PM)',
    ),
    _InstitutionalCalendarCommitment(
      academicKeyword: 'mutalib',
      dateIso: '2026-12-08',
      timeWindow: 'PM',
      sessionRef: 'FBM-COLLOQ-08',
      description: 'Chairperson for FBM DBA Proposal Defence Panel B (02:30 PM)',
    ),
    _InstitutionalCalendarCommitment(
      academicKeyword: 'shishi',
      dateIso: '2026-12-08',
      timeWindow: 'PM',
      sessionRef: 'OUMGC-MJPAU-12',
      description: 'Chairing MJPAU Statutory Postgraduate Endorsement Sitting (02:30 PM)',
    ),
    _InstitutionalCalendarCommitment(
      academicKeyword: 'ahmad zaidi',
      dateIso: '2026-11-12',
      timeWindow: 'AM',
      sessionRef: 'CHAIR-001',
      description: 'Main Supervisor in Farhana binti Jalal Proposal Defence (10:00 AM)',
    ),
    _InstitutionalCalendarCommitment(
      academicKeyword: 'ahmad zaidi',
      dateIso: '2026-07-28',
      timeWindow: 'PM',
      sessionRef: 'FBM-DBA-PANEL',
      description: 'Main Supervisor in DBA Mid-Candidature Defence Session (02:30 PM)',
    ),
    _InstitutionalCalendarCommitment(
      academicKeyword: 'zabeda',
      dateIso: '2026-07-27',
      timeWindow: 'AM',
      sessionRef: 'IIUM-SENATE-07',
      description: 'External Assessor Viva Voce Hearing at IIUM Gombak (10:00 AM)',
    ),
    _InstitutionalCalendarCommitment(
      academicKeyword: 'harvinder',
      dateIso: '2026-11-25',
      timeWindow: 'AM',
      sessionRef: 'SESS-2026-006',
      description: 'Chairperson for Siti Sarah binti Mansor Viva Voce (10:00 AM)',
    ),
    _InstitutionalCalendarCommitment(
      academicKeyword: 'zahir',
      dateIso: '2026-11-12',
      timeWindow: 'AM',
      sessionRef: 'CHAIR-001',
      description: 'Internal Assessor #1 for Farhana binti Jalal Proposal Defence (10:00 AM)',
    ),
  ];

  void _ensureLoaded() {
    if (_loaded) return;
    _loaded = true;

    final rawTickets = SharedStorageService.getString(_ticketsStorageKey);
    if (rawTickets != null && rawTickets.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawTickets) as List<dynamic>;
        _tickets
          ..clear()
          ..addAll(decoded.map((e) => SessionRescheduleTicket.fromJson(Map<String, dynamic>.from(e as Map))));
      } catch (_) {}
    }

    if (_tickets.isEmpty) {
      _tickets.add(_buildDefaultSeededVivaTicket());
      _persistTickets();
    }

    final rawOverrides = SharedStorageService.getString(_overridesStorageKey);
    if (rawOverrides != null && rawOverrides.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawOverrides) as Map<String, dynamic>;
        _overrides.clear();
        decoded.forEach((k, v) {
          _overrides[k] = ConfirmedSessionOverride.fromJson(Map<String, dynamic>.from(v as Map));
        });
      } catch (_) {}
    }
  }

  /// Seeded initial ticket matching Chan Kong Loong · 3 Proposed Dates with Panel Quorum Coordination Chat.
  SessionRescheduleTicket _buildDefaultSeededVivaTicket() {
    return SessionRescheduleTicket(
      ticketId: 'RSCH-SEED-CHAN-2026',
      candidateId: 'CGS04687429',
      candidateMatric: 'CGS-2026-DBA-0104',
      candidateName: 'CHAN KONG LOONG',
      programme: 'Doctor of Business Administration (DBA)',
      faculty: 'Faculty of Business and Management (FBM)',
      sessionType: 'Viva Voce',
      currentDateText: '18 Nov 2026',
      currentTimeText: '09:30 AM - 12:30 PM',
      googleMeetUrl: 'https://meet.google.com/oum-dba-viva-chan',
      requestedByName: 'Dr. Nusrah binti Samat',
      requestedByRole: 'Internal Examiner',
      reason: 'Examination Conflict / International Academic Conference',
      remarks: 'Keynote chair commitment at ASEAN Management Symposium; proposing 3 alternative December Viva Voce slots.',
      proposedSlots: const [
        RescheduleProposedSlot(
          optionNumber: 1,
          dateIso: '2026-12-01',
          dateDisplay: '01 Dec 2026',
          timeDisplay: '09:30 AM - 12:30 PM',
        ),
        RescheduleProposedSlot(
          optionNumber: 2,
          dateIso: '2026-12-08',
          dateDisplay: '08 Dec 2026',
          timeDisplay: '02:30 PM - 05:30 PM',
        ),
        RescheduleProposedSlot(
          optionNumber: 3,
          dateIso: '2026-12-15',
          dateDisplay: '15 Dec 2026',
          timeDisplay: '10:00 AM - 01:00 PM',
        ),
      ],
      involvedParties: const [
        SessionPanelParty(
          name: 'CHAN KONG LOONG',
          role: 'Candidate',
          personaId: 'candidate_sazrin',
          email: 'chankongloong@oum.edu.my',
        ),
        SessionPanelParty(
          name: 'Prof. Dr. Ahmad Zaidi',
          role: 'Main Supervisor',
          personaId: 'supervisor_ahmad_zaidi',
          email: 'ahmad_zaidi@oum.edu.my',
        ),
        SessionPanelParty(
          name: 'Dr. Abdul Mutalib bin Mohamed Azim',
          role: 'Co-Supervisor',
          personaId: 'assessor_mutalib',
          email: 'abdul_mutalib@oum.edu.my',
        ),
        SessionPanelParty(
          name: 'Dr. Nusrah binti Samat',
          role: 'Internal Examiner',
          personaId: 'pd_nusrah',
          email: 'nusrah_samat@oum.edu.my',
        ),
        SessionPanelParty(
          name: 'Prof. Dr. David Wong',
          role: 'External Examiner 1',
          personaId: 'pd_david_wong',
          email: 'david.wong@upm.edu.my',
        ),
        SessionPanelParty(
          name: 'Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal',
          role: 'Chairperson',
          personaId: 'manager',
          email: 'shishi@oum.edu.my',
        ),
      ],
      submittedAt: DateTime(2026, 11, 14, 10, 15),
      progressStage: 'Awaiting Confirmation',
      partyAgreements: {
        'Internal Examiner': 'Proposed 3 Options',
        'External Examiner 1': 'Agreed — Option 3 (15 Dec)',
        'Chairperson': 'Agreed — Option 3 (15 Dec)',
        'Main Supervisor': 'Agreed — Option 3 (15 Dec)',
        'Co-Supervisor': 'Pending Reply',
        'Candidate': 'Agreed — Option 3 (15 Dec)',
      },
      chatMessages: [
        RescheduleChatMessage(
          id: 'MSG-SEED-1',
          senderName: 'Dr. Nusrah binti Samat',
          senderRole: 'Internal Examiner',
          message: 'Submitted 3 alternative Viva Voce dates (01 Dec, 08 Dec, 15 Dec 2026) due to ASEAN Management Symposium keynote duty.',
          timestamp: DateTime(2026, 11, 14, 10, 16),
          agreedOptionLabel: 'Proposed 3 Dates',
        ),
        RescheduleChatMessage(
          id: 'MSG-SEED-2',
          senderName: 'OUMGC Secretariat',
          senderRole: 'OUMGC Admin',
          message: 'MUNIRA AI flagged clashes on 01 Dec (Prof. David Wong) & 08 Dec (MJPAU / FBM Panel B). Seeking panel agreement on Option 3: 15 Dec 2026 (10:00 AM - 01:00 PM).',
          timestamp: DateTime(2026, 11, 14, 11, 05),
          isSystemBroadcast: true,
        ),
        RescheduleChatMessage(
          id: 'MSG-SEED-3',
          senderName: 'Prof. Dr. David Wong',
          senderRole: 'External Examiner 1',
          message: '15 Dec 2026 at 10:00 AM works well for me. Confirmed available.',
          timestamp: DateTime(2026, 11, 14, 13, 20),
          agreedOptionLabel: 'Agreed — Option 3 (15 Dec)',
        ),
        RescheduleChatMessage(
          id: 'MSG-SEED-4',
          senderName: 'Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal',
          senderRole: 'Chairperson',
          message: 'Agreed on Option 3 (15 Dec 2026, 10:00 AM). Calendar is clear to chair.',
          timestamp: DateTime(2026, 11, 14, 14, 10),
          agreedOptionLabel: 'Agreed — Option 3 (15 Dec)',
        ),
      ],
    );
  }

  void _persistTickets() {
    try {
      SharedStorageService.setString(
        _ticketsStorageKey,
        jsonEncode(_tickets.map((t) => t.toJson()).toList()),
      );
    } catch (_) {}
  }

  void _persistOverrides() {
    try {
      final map = <String, dynamic>{};
      _overrides.forEach((k, v) => map[k] = v.toJson());
      SharedStorageService.setString(_overridesStorageKey, jsonEncode(map));
    } catch (_) {}
  }

  /// Backend history of all reschedule tickets (retained for audit/records even after UI clears approved requests).
  List<SessionRescheduleTicket> get allTickets {
    _ensureLoaded();
    return List.unmodifiable(_tickets);
  }

  /// Resets in-memory cache so tests can verify clean initial state after clearing SharedStorageService.
  void resetForTesting() {
    _loaded = false;
    _tickets.clear();
    _overrides.clear();
    _ensureLoaded();
  }

  int get pendingTicketsCount {
    _ensureLoaded();
    return _tickets.where((t) => t.isPending).length;
  }

  static String _norm(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  static bool matchesCandidateIdentity({
    required String queryId,
    required String queryName,
    required String targetId,
    required String targetMatric,
    required String targetName,
  }) {
    final qId = _norm(queryId);
    final tId = _norm(targetId);
    final tMat = _norm(targetMatric);
    if (qId.isNotEmpty && (qId == tId || qId == tMat)) return true;

    final qName = queryName.toLowerCase().trim();
    final tName = targetName.toLowerCase().trim();
    if (qName.isNotEmpty && tName.isNotEmpty) {
      if (qName.contains(tName) || tName.contains(qName)) return true;
      if (qName.contains('chan kong loong') && tName.contains('chan kong loong')) return true;
      if (qName.contains('sazrin') && tName.contains('sazrin')) return true;
      if (qName.contains('ramesh') && tName.contains('ramesh')) return true;
    }
    return false;
  }

  /// Returns all tickets (newest first) associated with a candidate (including backend history).
  List<SessionRescheduleTicket> getTicketsForCandidate({
    required String candidateId,
    String candidateName = '',
  }) {
    _ensureLoaded();
    final matched = _tickets.where((t) {
      return matchesCandidateIdentity(
        queryId: candidateId,
        queryName: candidateName,
        targetId: t.candidateId,
        targetMatric: t.candidateMatric,
        targetName: t.candidateName,
      );
    }).toList();
    matched.sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
    return matched;
  }

  SessionRescheduleTicket? getLatestTicketForCandidate({
    required String candidateId,
    String candidateName = '',
  }) {
    final list = getTicketsForCandidate(candidateId: candidateId, candidateName: candidateName);
    return list.isEmpty ? null : list.first;
  }

  /// Returns ONLY an active pending reschedule ticket if one is still awaiting Admin confirmation.
  /// Once Admin approves and communicates the new date, returns `null` so the UI request box disappears.
  SessionRescheduleTicket? getActivePendingTicketForCandidate({
    required String candidateId,
    String candidateName = '',
  }) {
    final list = getTicketsForCandidate(candidateId: candidateId, candidateName: candidateName);
    for (final t in list) {
      if (t.isPending) return t;
    }
    return null;
  }

  ConfirmedSessionOverride? getConfirmedOverride({
    required String candidateId,
    String candidateName = '',
  }) {
    _ensureLoaded();
    final direct = _overrides[_norm(candidateId)];
    if (direct != null) return direct;
    for (final entry in _overrides.values) {
      if (matchesCandidateIdentity(
        queryId: candidateId,
        queryName: candidateName,
        targetId: entry.candidateKey,
        targetMatric: entry.candidateKey,
        targetName: entry.candidateName,
      )) {
        return entry;
      }
    }
    return null;
  }

  /// Channels a 3-date reschedule request submitted by Candidate, Assessor, Examiner, or Chairperson
  /// into the Admin "PD & Viva Operational Command Centre".
  SessionRescheduleTicket submitRescheduleTicket({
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
    required String reason,
    required String remarks,
    required List<RescheduleProposedSlot> proposedSlots,
    required List<SessionPanelParty> involvedParties,
  }) {
    _ensureLoaded();

    final agreements = <String, String>{};
    for (final p in involvedParties) {
      agreements[p.role] = p.role == requestedByRole ? 'Proposed 3 Dates' : 'Pending Agreement';
    }

    final initialMessages = <RescheduleChatMessage>[
      RescheduleChatMessage(
        id: 'MSG-INIT-${DateTime.now().millisecondsSinceEpoch}',
        senderName: requestedByName,
        senderRole: requestedByRole,
        message: 'Proposed 3 reschedule options (${proposedSlots.map((s) => "${s.dateDisplay} ${s.timeDisplay}").join(" | ")}). Reason: $reason.${remarks.isNotEmpty ? " Note: $remarks" : ""}',
        timestamp: DateTime.now(),
        agreedOptionLabel: 'Proposed 3 Dates',
      ),
    ];

    final ticket = SessionRescheduleTicket(
      ticketId: 'RSCH-${DateTime.now().millisecondsSinceEpoch}',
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
      reason: reason,
      remarks: remarks,
      proposedSlots: proposedSlots,
      involvedParties: involvedParties,
      submittedAt: DateTime.now(),
      progressStage: 'Applied · Awaiting Confirmation',
      partyAgreements: agreements,
      chatMessages: initialMessages,
    );

    // Clear any prior confirmed override when a brand-new reschedule application is submitted after a prior one
    _overrides.remove(_norm(candidateId));
    _overrides.remove(_norm(candidateMatric));
    _persistOverrides();

    // Replace any older pending ticket from the same requester for this candidate, or insert at top
    _tickets.removeWhere((t) =>
        t.isPending &&
        t.requestedByRole == requestedByRole &&
        matchesCandidateIdentity(
          queryId: candidateId,
          queryName: candidateName,
          targetId: t.candidateId,
          targetMatric: t.candidateMatric,
          targetName: t.candidateName,
        ));
    _tickets.insert(0, ticket);
    _persistTickets();

    // Notify Admin / OUMGC Command Centre
    OrbitNotificationService.instance.addNotification(
      OrbitNotificationItem(
        id: 'NOTIF-RSCH-ADMIN-${ticket.ticketId}',
        personaId: 'manager',
        title: '$sessionType Reschedule Requested ($requestedByRole)',
        message:
            '$requestedByName ($requestedByRole) proposed ${proposedSlots.length} alternative dates for $candidateName ($candidateMatric). Open PD & Viva Operational Command Centre for AI Clash & Panel Chat.',
        timestamp: DateTime.now(),
        destinationRoute: 'pd_viva',
        targetEntityId: candidateMatric,
        requiredRole: 'manager',
      ),
    );

    notifyListeners();
    return ticket;
  }

  /// Sends a Follow-Up reminder from Candidate / Assessor / Examiner / Chairperson to OUMGC Secretariat.
  void sendFollowUpReminder({
    required String ticketId,
    required String senderName,
    required String senderRole,
  }) {
    _ensureLoaded();
    final idx = _tickets.indexWhere((t) => t.ticketId == ticketId);
    if (idx == -1) return;
    final ticket = _tickets[idx];
    ticket.followUpCount += 1;
    ticket.lastFollowUpAt = DateTime.now();
    ticket.progressStage = 'Awaiting Confirmation (Follow-Up #${ticket.followUpCount})';
    ticket.chatMessages.add(
      RescheduleChatMessage(
        id: 'MSG-FUP-${DateTime.now().microsecondsSinceEpoch}',
        senderName: senderName,
        senderRole: senderRole,
        message: 'Follow-up reminder (#${ticket.followUpCount}): Kindly expedite panel date-matching & confirmation for ${ticket.candidateName}\'s ${ticket.sessionType}.',
        timestamp: DateTime.now(),
      ),
    );
    _persistTickets();

    OrbitNotificationService.instance.addNotification(
      OrbitNotificationItem(
        id: 'NOTIF-RSCH-FUP-${DateTime.now().microsecondsSinceEpoch}',
        personaId: 'manager',
        title: 'Reschedule Follow-Up (#${ticket.followUpCount}) — ${ticket.candidateName}',
        message: '$senderName ($senderRole) sent a follow-up reminder on pending 3-date reschedule request for ${ticket.candidateName} (${ticket.candidateMatric}).',
        timestamp: DateTime.now(),
        destinationRoute: 'pd_viva',
        targetEntityId: ticket.candidateMatric,
        requiredRole: 'manager',
      ),
    );

    notifyListeners();
  }

  /// Appends a chat message (and optional date agreement vote) to the Panel Quorum Coordination Chat.
  void sendChatMessage({
    required String ticketId,
    required String senderName,
    required String senderRole,
    required String message,
    String? agreedOptionLabel,
    bool isSystemBroadcast = false,
  }) {
    _ensureLoaded();
    final idx = _tickets.indexWhere((t) => t.ticketId == ticketId);
    if (idx == -1) return;
    final ticket = _tickets[idx];

    ticket.chatMessages.add(
      RescheduleChatMessage(
        id: 'MSG-${DateTime.now().microsecondsSinceEpoch}',
        senderName: senderName,
        senderRole: senderRole,
        message: message,
        timestamp: DateTime.now(),
        agreedOptionLabel: agreedOptionLabel,
        isSystemBroadcast: isSystemBroadcast,
      ),
    );

    if (agreedOptionLabel != null && agreedOptionLabel.isNotEmpty) {
      ticket.partyAgreements[senderRole] = agreedOptionLabel;
    }
    if (ticket.isPending) {
      ticket.progressStage = 'Awaiting Panel Quorum & Confirmation';
    }
    _persistTickets();

    // Notify other parties + Admin
    OrbitNotificationService.instance.addNotification(
      OrbitNotificationItem(
        id: 'NOTIF-CHAT-${DateTime.now().microsecondsSinceEpoch}',
        personaId: 'manager',
        title: 'Panel Schedule Chat — ${ticket.candidateName}',
        message: '$senderName ($senderRole): $message',
        timestamp: DateTime.now(),
        destinationRoute: 'pd_viva',
        targetEntityId: ticket.candidateMatric,
      ),
    );

    notifyListeners();
  }

  /// Admin broadcasts the 3 proposed dates into the panel chat room to obtain agreement from all other panels.
  void broadcastProposedDatesToPanelChat({
    required String ticketId,
    String adminName = 'OUMGC Secretariat',
  }) {
    _ensureLoaded();
    final idx = _tickets.indexWhere((t) => t.ticketId == ticketId);
    if (idx == -1) return;
    final ticket = _tickets[idx];
    final optionsText = ticket.proposedSlots
        .map((s) => 'Option ${s.optionNumber}: ${s.dateDisplay} (${s.timeDisplay})')
        .join(' • ');

    sendChatMessage(
      ticketId: ticketId,
      senderName: adminName,
      senderRole: 'OUMGC Secretariat',
      message:
          'Circulating proposed ${ticket.sessionType} dates to all panel members for quorum agreement before final confirmation: $optionsText. Please reply or select your agreed option.',
      isSystemBroadcast: true,
    );

    for (final party in ticket.involvedParties) {
      OrbitNotificationService.instance.addNotification(
        OrbitNotificationItem(
          id: 'NOTIF-POLL-${ticket.ticketId}-${party.role.replaceAll(" ", "")}-${DateTime.now().microsecondsSinceEpoch}',
          personaId: party.personaId,
          title: 'Action Required: Confirm Panel Date Agreement — ${ticket.candidateName}',
          message:
              'OUMGC Secretariat shared 3 proposed ${ticket.sessionType} dates ($optionsText) in the Panel Coordination Chat. Please confirm your availability.',
          timestamp: DateTime.now(),
          destinationRoute: _resolveDestinationRouteForRole(party.role),
          targetEntityId: ticket.candidateMatric,
        ),
      );
    }
  }

  static String _inferTimeWindow(String timeText) {
    final upper = timeText.toUpperCase();
    final startPart = upper.split(RegExp(r'[-–]')).first;
    if (startPart.contains('PM') && !startPart.trim().startsWith('12:00 PM')) {
      return 'PM';
    }
    return 'AM';
  }

  /// Evaluates any single slot (including an Admin Direct Custom Date) against all involved panel members' calendars.
  AiSlotClashEvaluation evaluateCustomSlot({
    required List<SessionPanelParty> involvedParties,
    required String dateIso,
    required String dateDisplay,
    required String timeDisplay,
    int slotIndex = 0,
    int optionNumber = 1,
  }) {
    final slot = RescheduleProposedSlot(
      optionNumber: optionNumber,
      dateIso: dateIso,
      dateDisplay: dateDisplay,
      timeDisplay: timeDisplay,
    );
    final slotWindow = _inferTimeWindow(timeDisplay);
    final clashList = <String>[];
    final memberStatuses = <PartyAvailabilityStatus>[];
    int hardClashes = 0;
    int softWarnings = 0;

    for (final party in involvedParties) {
      final lowerName = party.name.toLowerCase();
      _InstitutionalCalendarCommitment? hardMatch;
      _InstitutionalCalendarCommitment? sameDayMatch;

      for (final comm in _masterCalendarCommitments) {
        if (lowerName.contains(comm.academicKeyword) && comm.dateIso == dateIso) {
          if (comm.timeWindow == 'ALL' || comm.timeWindow == slotWindow) {
            hardMatch = comm;
            break;
          } else {
            sameDayMatch = comm;
          }
        }
      }

      if (hardMatch != null) {
        hardClashes++;
        final msg = '${party.role} (${party.name}) has a direct clash: ${hardMatch.description} [${hardMatch.sessionRef}].';
        clashList.add(msg);
        memberStatuses.add(
          PartyAvailabilityStatus(
            partyName: party.name,
            partyRole: party.role,
            hasHardClash: true,
            statusNote: 'CLASH: ${hardMatch.description}',
          ),
        );
      } else if (sameDayMatch != null) {
        softWarnings++;
        final msg = '${party.role} (${party.name}) has another session earlier/later that day: ${sameDayMatch.description}.';
        clashList.add(msg);
        memberStatuses.add(
          PartyAvailabilityStatus(
            partyName: party.name,
            partyRole: party.role,
            hasHardClash: false,
            hasAdjacentLoad: true,
            statusNote: 'Same-day load: ${sameDayMatch.sessionRef}',
          ),
        );
      } else {
        memberStatuses.add(
          PartyAvailabilityStatus(
            partyName: party.name,
            partyRole: party.role,
            hasHardClash: false,
            statusNote: 'Available · Calendar Clash-Free',
          ),
        );
      }
    }

    int score = 100 - (hardClashes * 42) - (softWarnings * 14);
    if (score < 15) score = 15;

    final badge = hardClashes > 0
        ? 'PANEL CLASH DETECTED ($hardClashes)'
        : (softWarnings > 0 ? 'QUORUM AVAILABLE (BACK-TO-BACK LOAD)' : '100% CLASH-FREE QUORUM');

    return AiSlotClashEvaluation(
      slotIndex: slotIndex,
      slot: slot,
      compatibilityScore: score,
      hasHardClash: hardClashes > 0,
      hasSoftWarning: softWarnings > 0,
      isAiRecommended: hardClashes == 0,
      clashSummaries: clashList,
      memberBreakdown: memberStatuses,
      aiVerdictBadge: badge,
    );
  }

  /// Embedded MUNIRA AI Background Clash & Quorum Analysis Engine across the 3 proposed dates.
  AiRescheduleAnalysisReport analyzeTicketSlots(SessionRescheduleTicket ticket) {
    final rawEvaluations = <AiSlotClashEvaluation>[];

    for (int i = 0; i < ticket.proposedSlots.length; i++) {
      final slot = ticket.proposedSlots[i];
      rawEvaluations.add(
        evaluateCustomSlot(
          involvedParties: ticket.involvedParties,
          dateIso: slot.dateIso,
          dateDisplay: slot.dateDisplay,
          timeDisplay: slot.timeDisplay,
          slotIndex: i,
          optionNumber: slot.optionNumber,
        ),
      );
    }

    int bestIdx = 0;
    int bestScore = -1;
    for (int i = 0; i < rawEvaluations.length; i++) {
      if (rawEvaluations[i].compatibilityScore > bestScore) {
        bestScore = rawEvaluations[i].compatibilityScore;
        bestIdx = i;
      }
    }

    final finalized = rawEvaluations.map((ev) {
      final isRec = ev.slotIndex == bestIdx;
      return AiSlotClashEvaluation(
        slotIndex: ev.slotIndex,
        slot: ev.slot,
        compatibilityScore: ev.compatibilityScore,
        hasHardClash: ev.hasHardClash,
        hasSoftWarning: ev.hasSoftWarning,
        isAiRecommended: isRec,
        clashSummaries: ev.clashSummaries,
        memberBreakdown: ev.memberBreakdown,
        aiVerdictBadge: isRec && !ev.hasHardClash
            ? 'AI RECOMMENDED · ${ev.compatibilityScore}% OPTIMAL QUORUM'
            : ev.aiVerdictBadge,
      );
    }).toList();

    final recSlot = finalized[bestIdx].slot;
    final avoidedClashes = finalized.where((e) => e.hasHardClash).length;
    final summary = !finalized[bestIdx].hasHardClash
        ? 'MUNIRA AI cross-checked ${ticket.involvedParties.length} panel calendars (Supervisors, Assessors/Examiners, Chairperson & Candidate) against all active OUMGC sessions. '
            'Option ${recSlot.optionNumber} (${recSlot.dateDisplay}, ${recSlot.timeDisplay}) achieves a ${finalized[bestIdx].compatibilityScore}% Quorum Match with zero overlapping session conflicts'
            '${avoidedClashes > 0 ? ", avoiding $avoidedClashes hard panelist clash(es) detected in alternative options." : "."}'
        : 'All 3 proposed dates exhibit at least one panelist schedule overlap. Option ${recSlot.optionNumber} (${recSlot.dateDisplay}) has the lowest conflict impact (${finalized[bestIdx].compatibilityScore}% match); use Admin Custom Date Override or Panel Chat to align availability.';

    return AiRescheduleAnalysisReport(
      recommendedSlotIndex: bestIdx,
      executiveSummary: summary,
      slotEvaluations: finalized,
    );
  }

  /// Admin confirms one of the 3 proposed dates in "PD & Viva Operational Command Centre"
  /// and broadcasts official updated session notices to ALL involved parties.
  List<String> confirmScheduleAndNotifyAllParties({
    required String ticketId,
    required int selectedSlotIndex,
    String? customMeetUrl,
    String adminRemarks = 'Approved via OUMGC AI Quorum & Clash Verification.',
  }) {
    _ensureLoaded();
    final idx = _tickets.indexWhere((t) => t.ticketId == ticketId);
    if (idx == -1) return const [];

    final ticket = _tickets[idx];
    final clampedIdx = selectedSlotIndex.clamp(0, ticket.proposedSlots.length - 1);
    final chosenSlot = ticket.proposedSlots[clampedIdx];

    return _finalizeScheduleConfirmation(
      ticket: ticket,
      confirmedSlotIndex: clampedIdx,
      dateIso: chosenSlot.dateIso,
      dateDisplay: chosenSlot.dateDisplay,
      timeDisplay: chosenSlot.timeDisplay,
      customMeetUrl: customMeetUrl,
      adminRemarks: adminRemarks,
    );
  }

  /// Admin sets a brand-new date & time directly (whether or not a panelist requested a reschedule!),
  /// archives any pending reschedule tickets for that candidate to backend history, and notifies all parties.
  List<String> confirmDirectCustomScheduleAndNotifyAll({
    required String candidateId,
    required String candidateMatric,
    required String candidateName,
    required String programme,
    required String faculty,
    required String sessionType,
    required String currentDateText,
    required String currentTimeText,
    required String customDateIso,
    required String customDateDisplay,
    required String customTimeDisplay,
    required String googleMeetUrl,
    required List<SessionPanelParty> involvedParties,
    String? existingTicketId,
    String adminRemarks = 'Direct schedule set by OUMGC Admin.',
  }) {
    _ensureLoaded();
    SessionRescheduleTicket? ticket;
    if (existingTicketId != null) {
      final idx = _tickets.indexWhere((t) => t.ticketId == existingTicketId);
      if (idx != -1) ticket = _tickets[idx];
    }

    if (ticket == null) {
      // Create a backend-only audit record directly in Confirmed state (never shown as a pending request)
      ticket = SessionRescheduleTicket(
        ticketId: 'RSCH-ADMIN-${DateTime.now().millisecondsSinceEpoch}',
        candidateId: candidateId,
        candidateMatric: candidateMatric,
        candidateName: candidateName,
        programme: programme,
        faculty: faculty,
        sessionType: sessionType,
        currentDateText: currentDateText,
        currentTimeText: currentTimeText,
        googleMeetUrl: googleMeetUrl,
        requestedByName: 'OUMGC Secretariat',
        requestedByRole: 'Admin Direct Schedule',
        reason: 'Administrative Schedule Assignment / Update',
        remarks: adminRemarks,
        proposedSlots: [
          RescheduleProposedSlot(
            optionNumber: 1,
            dateIso: customDateIso,
            dateDisplay: customDateDisplay,
            timeDisplay: customTimeDisplay,
          ),
        ],
        involvedParties: involvedParties,
        submittedAt: DateTime.now(),
        status: 'Confirmed & Dispatched',
        progressStage: 'Approved',
      );
      _tickets.insert(0, ticket);
    }

    return _finalizeScheduleConfirmation(
      ticket: ticket,
      confirmedSlotIndex: null,
      dateIso: customDateIso,
      dateDisplay: customDateDisplay,
      timeDisplay: customTimeDisplay,
      customMeetUrl: googleMeetUrl,
      adminRemarks: adminRemarks,
    );
  }

  List<String> _finalizeScheduleConfirmation({
    required SessionRescheduleTicket ticket,
    required int? confirmedSlotIndex,
    required String dateIso,
    required String dateDisplay,
    required String timeDisplay,
    required String? customMeetUrl,
    required String adminRemarks,
  }) {
    final effectiveMeet = (customMeetUrl != null && customMeetUrl.trim().isNotEmpty)
        ? customMeetUrl.trim()
        : ticket.googleMeetUrl;

    // Mark ALL pending tickets for this candidate as Confirmed & Dispatched so UI request cards disappear everywhere,
    // while retaining full history in `_tickets` at the backend for records only.
    for (final t in _tickets) {
      if (t.ticketId == ticket.ticketId ||
          (t.isPending &&
              matchesCandidateIdentity(
                queryId: ticket.candidateId,
                queryName: ticket.candidateName,
                targetId: t.candidateId,
                targetMatric: t.candidateMatric,
                targetName: t.candidateName,
              ))) {
        t.status = 'Confirmed & Dispatched';
        t.progressStage = 'Approved';
        t.confirmedSlotIndex = confirmedSlotIndex;
        t.confirmedDateText = dateDisplay;
        t.confirmedTimeText = timeDisplay;
        t.confirmedMeetUrl = effectiveMeet;
        t.confirmedByAdminNote = adminRemarks;
        t.confirmedAt = DateTime.now();
      }
    }
    _persistTickets();

    final overrideRecord = ConfirmedSessionOverride(
      candidateKey: ticket.candidateId,
      candidateName: ticket.candidateName,
      sessionType: ticket.sessionType,
      confirmedDateText: dateDisplay,
      confirmedTimeText: timeDisplay,
      googleMeetUrl: effectiveMeet,
      updatedAt: DateTime.now(),
    );
    _overrides[_norm(ticket.candidateId)] = overrideRecord;
    _overrides[_norm(ticket.candidateMatric)] = overrideRecord;
    _persistOverrides();

    // Sync AssessorAppointmentService if Proposal Defence (including legacy reschedule request status)
    if (ticket.sessionType == 'Proposal Defence') {
      final parsedDate = DateTime.tryParse(dateIso);
      final isSazrin = ticket.candidateId == 'CAND-SAZRIN-MOHD' ||
          ticket.candidateId == 'CGS-2026-PROP' ||
          ticket.candidateMatric == 'CGS-2026-PROP' ||
          ticket.candidateName.toLowerCase().contains('sazrin');
      final targetCandId = isSazrin ? 'CAND-SAZRIN-MOHD' : ticket.candidateId;
      final panel = AssessorAppointmentService.getActivePanelForCandidate(targetCandId);
      for (final apt in panel) {
        if (parsedDate != null) {
          apt.sessionDate = parsedDate;
        }
        apt.sessionTime = timeDisplay;
        apt.meetingUrl = effectiveMeet;
        final legacyReq = AssessorAppointmentService.getLatestRescheduleRequest(apt.appointmentId);
        if (legacyReq != null && legacyReq.status == RescheduleStatus.submitted) {
          AssessorAppointmentService.confirmRescheduleOption(
            requestId: legacyReq.requestId,
            optionIndex: (confirmedSlotIndex ?? 0).clamp(0, legacyReq.proposedOptions.length - 1),
            adminNote: adminRemarks,
          );
        }
      }
      if (parsedDate != null && isSazrin) {
        final session = AssessorAppointmentService.getProposalDefenceSession(targetCandId);
        session.sessionDate = parsedDate;
        session.sessionTime = timeDisplay;
      }
    }

    // Dispatch notifications to ALL involved parties
    final notifiedLabels = <String>[];
    final dispatchedPersonaKeys = <String>{};

    for (final party in ticket.involvedParties) {
      notifiedLabels.add('${party.name} (${party.role})');
      final routeForRole = _resolveDestinationRouteForRole(party.role);
      final dedupeKey = '${party.personaId}::${party.role}';
      if (dispatchedPersonaKeys.add(dedupeKey)) {
        OrbitNotificationService.instance.addNotification(
          OrbitNotificationItem(
            id: 'NOTIF-RSCH-CONF-${ticket.ticketId}-${party.role.replaceAll(" ", "")}-${DateTime.now().microsecondsSinceEpoch}',
            personaId: party.personaId,
            title: 'Official ${ticket.sessionType} Schedule Notice — ${ticket.candidateName}',
            message:
                'OUMGC has confirmed the ${ticket.sessionType} session for ${ticket.candidateName} (${ticket.candidateMatric}) on $dateDisplay at $timeDisplay via Google Meet ($effectiveMeet). Role: ${party.role}.',
            timestamp: DateTime.now(),
            destinationRoute: routeForRole,
            targetEntityId: ticket.candidateMatric,
          ),
        );
      }

      if (party.email.trim().isNotEmpty) {
        AssessorAppointmentService.queueOutboundEmail(
          OutboundEmailRecord(
            id: 'OUTBOX-RSCH-${DateTime.now().microsecondsSinceEpoch}-${notifiedLabels.length}',
            recipient: party.email,
            recipientName: party.name,
            subject:
                'OFFICIAL NOTICE: ${ticket.sessionType.toUpperCase()} SCHEDULE — ${ticket.candidateName.toUpperCase()} (${ticket.candidateMatric})',
            body:
                'Dear ${party.name} (${party.role}),\n\nPlease be informed that the ${ticket.sessionType} session for ${ticket.candidateName} (${ticket.programme}) has been officially scheduled/confirmed for:\n'
                '• Confirmed Date: $dateDisplay\n'
                '• Confirmed Time: $timeDisplay\n'
                '• Meeting Link: $effectiveMeet\n\nThank you.\nOUM Graduate Centre (OUMGC)',
            timestamp: DateTime.now(),
            candidateId: ticket.candidateId,
          ),
        );
      }
    }

    notifyListeners();
    return notifiedLabels;
  }

  static String _resolveDestinationRouteForRole(String role) {
    final r = role.toLowerCase();
    if (r.contains('candidate')) return 'candidates';
    if (r.contains('chairperson')) return 'chairperson_workspace';
    if (r.contains('examiner')) return 'examiner_workspace';
    if (r.contains('assessor')) return 'assessor_workspace';
    if (r.contains('supervisor')) return 'supervisor_workspace';
    return 'pd_viva';
  }

  /// Formatting helper: formats DateTime to e.g. `01 Dec 2026`
  static String formatShortDate(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final day = d.day.toString().padLeft(2, '0');
    return '$day ${months[d.month - 1]} ${d.year}';
  }

  static String formatIsoDate(DateTime d) {
    return '${d.year}-${d.month.toString().padLeft(2, "0")}-${d.day.toString().padLeft(2, "0")}';
  }
}
