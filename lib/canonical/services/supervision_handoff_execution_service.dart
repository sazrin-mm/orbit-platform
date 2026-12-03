import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../features/governance/models/governance_models.dart';
import '../../shared/services/notifications/orbit_notification_service.dart';
import '../../shared/services/shared_storage/shared_storage.dart';
import '../models/supervision_models.dart';
import '../registries/organisational_assignment_resolver.dart';
import 'supervision_resolver.dart';

/// Historical progress / consultation record transferred from an outgoing supervisor
/// to a newly appointed incoming supervisor on PGR02 Change of Supervisor.
class TransferredProgressRecord {
  const TransferredProgressRecord({
    required this.semesterOrDate,
    required this.milestoneTitle,
    required this.recordedBySupervisor,
    required this.outcomeSummary,
    required this.progressPercent,
  });

  final String semesterOrDate;
  final String milestoneTitle;
  final String recordedBySupervisor;
  final String outcomeSummary;
  final double progressPercent;

  Map<String, dynamic> toJson() => {
        'semesterOrDate': semesterOrDate,
        'milestoneTitle': milestoneTitle,
        'recordedBySupervisor': recordedBySupervisor,
        'outcomeSummary': outcomeSummary,
        'progressPercent': progressPercent,
      };

  factory TransferredProgressRecord.fromJson(Map<String, dynamic> json) =>
      TransferredProgressRecord(
        semesterOrDate: json['semesterOrDate'] as String? ?? '',
        milestoneTitle: json['milestoneTitle'] as String? ?? '',
        recordedBySupervisor: json['recordedBySupervisor'] as String? ?? '',
        outcomeSummary: json['outcomeSummary'] as String? ?? '',
        progressPercent: (json['progressPercent'] as num?)?.toDouble() ?? 0.0,
      );
}

/// Authoritative record of a post-MJPAU Supervision Appointment / Handover Execution
/// (covering PGR01 Initial Supervisor Appointment and PGR02 Change of Supervisor).
class SupervisionExecutionOffer {
  const SupervisionExecutionOffer({
    required this.offerId,
    required this.governanceCaseId,
    required this.orbitCaseRef,
    required this.applicationType,
    required this.candidateId,
    required this.candidateName,
    required this.programme,
    required this.faculty,
    required this.researchTitle,
    required this.mjpauReference,
    required this.mjpauDate,
    required this.incomingSupervisorName,
    required this.incomingAcademicId,
    required this.incomingSupervisorRole,
    required this.incomingSupervisorEmail,
    required this.incomingSupervisorInstitution,
    this.coSupervisorName,
    this.previousSupervisorName,
    this.previousAcademicId,
    this.previousSupervisorEmail,
    this.previousTenurePeriod = 'Jan 2024 – Sep 2026',
    required this.letterReference,
    this.endOfServiceNoticeRef,
    this.isDispatched = false,
    this.dispatchedAt,
    this.dispatchedBy,
    this.dispatchRemarks,
    this.isAccepted = false,
    this.acceptedAt,
    this.acceptanceSlipRef,
    this.signedAuditText,
    this.transferredProgress = const [],
  });

  final String offerId;
  final String governanceCaseId;
  final String orbitCaseRef;
  final String applicationType; // 'PGR01' or 'PGR02'
  final String candidateId;
  final String candidateName;
  final String programme;
  final String faculty;
  final String researchTitle;
  final String mjpauReference;
  final String mjpauDate;

  final String incomingSupervisorName;
  final String incomingAcademicId;
  final String incomingSupervisorRole;
  final String incomingSupervisorEmail;
  final String incomingSupervisorInstitution;
  final String? coSupervisorName;

  final String? previousSupervisorName;
  final String? previousAcademicId;
  final String? previousSupervisorEmail;
  final String previousTenurePeriod;

  final String letterReference;
  final String? endOfServiceNoticeRef;

  final bool isDispatched;
  final String? dispatchedAt;
  final String? dispatchedBy;
  final String? dispatchRemarks;

  final bool isAccepted;
  final String? acceptedAt;
  final String? acceptanceSlipRef;
  final String? signedAuditText;

  final List<TransferredProgressRecord> transferredProgress;

  bool get isChangeOfSupervisor =>
      applicationType.toUpperCase().contains('PGR02') ||
      (previousSupervisorName != null &&
          previousSupervisorName!.trim().isNotEmpty);

  SupervisionExecutionOffer copyWith({
    bool? isDispatched,
    String? dispatchedAt,
    String? dispatchedBy,
    String? dispatchRemarks,
    bool? isAccepted,
    String? acceptedAt,
    String? acceptanceSlipRef,
    String? signedAuditText,
    String? endOfServiceNoticeRef,
    List<TransferredProgressRecord>? transferredProgress,
  }) {
    return SupervisionExecutionOffer(
      offerId: offerId,
      governanceCaseId: governanceCaseId,
      orbitCaseRef: orbitCaseRef,
      applicationType: applicationType,
      candidateId: candidateId,
      candidateName: candidateName,
      programme: programme,
      faculty: faculty,
      researchTitle: researchTitle,
      mjpauReference: mjpauReference,
      mjpauDate: mjpauDate,
      incomingSupervisorName: incomingSupervisorName,
      incomingAcademicId: incomingAcademicId,
      incomingSupervisorRole: incomingSupervisorRole,
      incomingSupervisorEmail: incomingSupervisorEmail,
      incomingSupervisorInstitution: incomingSupervisorInstitution,
      coSupervisorName: coSupervisorName,
      previousSupervisorName: previousSupervisorName,
      previousAcademicId: previousAcademicId,
      previousSupervisorEmail: previousSupervisorEmail,
      previousTenurePeriod: previousTenurePeriod,
      letterReference: letterReference,
      endOfServiceNoticeRef:
          endOfServiceNoticeRef ?? this.endOfServiceNoticeRef,
      isDispatched: isDispatched ?? this.isDispatched,
      dispatchedAt: dispatchedAt ?? this.dispatchedAt,
      dispatchedBy: dispatchedBy ?? this.dispatchedBy,
      dispatchRemarks: dispatchRemarks ?? this.dispatchRemarks,
      isAccepted: isAccepted ?? this.isAccepted,
      acceptedAt: acceptedAt ?? this.acceptedAt,
      acceptanceSlipRef: acceptanceSlipRef ?? this.acceptanceSlipRef,
      signedAuditText: signedAuditText ?? this.signedAuditText,
      transferredProgress: transferredProgress ?? this.transferredProgress,
    );
  }

  Map<String, dynamic> toJson() => {
        'offerId': offerId,
        'governanceCaseId': governanceCaseId,
        'orbitCaseRef': orbitCaseRef,
        'applicationType': applicationType,
        'candidateId': candidateId,
        'candidateName': candidateName,
        'programme': programme,
        'faculty': faculty,
        'researchTitle': researchTitle,
        'mjpauReference': mjpauReference,
        'mjpauDate': mjpauDate,
        'incomingSupervisorName': incomingSupervisorName,
        'incomingAcademicId': incomingAcademicId,
        'incomingSupervisorRole': incomingSupervisorRole,
        'incomingSupervisorEmail': incomingSupervisorEmail,
        'incomingSupervisorInstitution': incomingSupervisorInstitution,
        'coSupervisorName': coSupervisorName,
        'previousSupervisorName': previousSupervisorName,
        'previousAcademicId': previousAcademicId,
        'previousSupervisorEmail': previousSupervisorEmail,
        'previousTenurePeriod': previousTenurePeriod,
        'letterReference': letterReference,
        'endOfServiceNoticeRef': endOfServiceNoticeRef,
        'isDispatched': isDispatched,
        'dispatchedAt': dispatchedAt,
        'dispatchedBy': dispatchedBy,
        'dispatchRemarks': dispatchRemarks,
        'isAccepted': isAccepted,
        'acceptedAt': acceptedAt,
        'acceptanceSlipRef': acceptanceSlipRef,
        'signedAuditText': signedAuditText,
        'transferredProgress':
            transferredProgress.map((p) => p.toJson()).toList(),
      };

  factory SupervisionExecutionOffer.fromJson(Map<String, dynamic> json) =>
      SupervisionExecutionOffer(
        offerId: json['offerId'] as String,
        governanceCaseId: json['governanceCaseId'] as String,
        orbitCaseRef: json['orbitCaseRef'] as String? ?? '',
        applicationType: json['applicationType'] as String? ?? 'PGR01',
        candidateId: json['candidateId'] as String,
        candidateName: json['candidateName'] as String,
        programme: json['programme'] as String? ?? '',
        faculty: json['faculty'] as String? ?? '',
        researchTitle: json['researchTitle'] as String? ?? '',
        mjpauReference: json['mjpauReference'] as String? ?? '',
        mjpauDate: json['mjpauDate'] as String? ?? '',
        incomingSupervisorName: json['incomingSupervisorName'] as String,
        incomingAcademicId: json['incomingAcademicId'] as String,
        incomingSupervisorRole:
            json['incomingSupervisorRole'] as String? ?? 'Main Supervisor',
        incomingSupervisorEmail:
            json['incomingSupervisorEmail'] as String? ?? '',
        incomingSupervisorInstitution:
            json['incomingSupervisorInstitution'] as String? ??
                'Open University Malaysia',
        coSupervisorName: json['coSupervisorName'] as String?,
        previousSupervisorName: json['previousSupervisorName'] as String?,
        previousAcademicId: json['previousAcademicId'] as String?,
        previousSupervisorEmail: json['previousSupervisorEmail'] as String?,
        previousTenurePeriod:
            json['previousTenurePeriod'] as String? ?? 'Jan 2024 – Sep 2026',
        letterReference: json['letterReference'] as String? ?? '',
        endOfServiceNoticeRef: json['endOfServiceNoticeRef'] as String?,
        isDispatched: json['isDispatched'] as bool? ?? false,
        dispatchedAt: json['dispatchedAt'] as String?,
        dispatchedBy: json['dispatchedBy'] as String?,
        dispatchRemarks: json['dispatchRemarks'] as String?,
        isAccepted: json['isAccepted'] as bool? ?? false,
        acceptedAt: json['acceptedAt'] as String?,
        acceptanceSlipRef: json['acceptanceSlipRef'] as String?,
        signedAuditText: json['signedAuditText'] as String?,
        transferredProgress: (json['transferredProgress'] as List<dynamic>?)
                ?.map(
                  (e) => TransferredProgressRecord.fromJson(
                    e as Map<String, dynamic>,
                  ),
                )
                .toList() ??
            const [],
      );
}

/// Manages post-MJPAU Supervision Appointment & Handover Execution:
/// 1. Builds live preview packages (Incoming Appointment Letter + Outgoing End-of-Service Statement)
///    before Admin dispatches Step 1.
/// 2. Delivers Appointment Offers & End-of-Service Statements to Supervisor Personas.
/// 3. Handles Digital Acceptance by incoming supervisor (e.g. Assoc. Prof. Dr. Siti Rahmah),
///    filing the Signed Acceptance Slip strictly under the Admin Candidate Folder (hidden from Candidate),
///    reassigning the candidate with full historical progress continuity, and archiving the candidate
///    under the outgoing supervisor for personal credentials/claims.
class SupervisionHandoffExecutionService extends ChangeNotifier {
  SupervisionHandoffExecutionService._() {
    _loadFromStorage();
  }

  static final SupervisionHandoffExecutionService instance =
      SupervisionHandoffExecutionService._();

  static const String _kStorageKey = 'orbit_supervision_execution_offers_v1';

  final Map<String, SupervisionExecutionOffer> _offersByCaseId = {};

  List<SupervisionExecutionOffer> get allOffers =>
      List.unmodifiable(_offersByCaseId.values);

  List<SupervisionExecutionOffer> get acceptedOffers =>
      _offersByCaseId.values.where((o) => o.isAccepted).toList();

  static bool isSupervisionGovernanceCase(GovernanceCase c) {
    final appUpper = c.applicationType.toUpperCase();
    return appUpper.contains('PGR01') ||
        appUpper.contains('PGR02') ||
        appUpper.contains('SUPERVISOR');
  }

  void _loadFromStorage() {
    final raw = SharedStorageService.getString(_kStorageKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      for (final item in decoded) {
        final offer = SupervisionExecutionOffer.fromJson(
          item as Map<String, dynamic>,
        );
        _offersByCaseId[offer.governanceCaseId] = offer;
        if (offer.isAccepted) {
          _syncResolverForAcceptedOffer(offer);
        }
      }
    } catch (e) {
      debugPrint('Failed to load SupervisionHandoffExecutionService state: $e');
    }
  }

  void _saveToStorage() {
    try {
      final list = _offersByCaseId.values.map((o) => o.toJson()).toList();
      SharedStorageService.setString(_kStorageKey, jsonEncode(list));
    } catch (e) {
      debugPrint('Failed to save SupervisionHandoffExecutionService state: $e');
    }
  }

  void _syncResolverForAcceptedOffer(SupervisionExecutionOffer offer) {
    final isCo = offer.incomingSupervisorRole.toLowerCase().contains('co-') ||
        offer.incomingSupervisorRole.toLowerCase().contains('bersama');
    SupervisionResolver.applyAcceptedSupervisionHandover(
      candidateId: offer.candidateId,
      newSupervisorAcademicId: offer.incomingAcademicId,
      previousSupervisorAcademicId: offer.previousAcademicId,
      role: isCo ? SupervisionRole.coSupervisor : SupervisionRole.mainSupervisor,
    );
  }

  static List<TransferredProgressRecord> _buildDefaultTransferredProgress(
    String candidateName,
    String previousSupervisor,
  ) {
    final prev = previousSupervisor.isNotEmpty
        ? previousSupervisor
        : 'Previous Main Supervisor';
    return [
      TransferredProgressRecord(
        semesterOrDate: 'Jan 2024 (Semester 1)',
        milestoneTitle: 'PGR03 Progress Report #1 & Research Topic Scoping',
        recordedBySupervisor: prev,
        outcomeSummary:
            'Satisfactory (25%). Problem statement, ASEAN micro-enterprise sampling frame, and conceptual model endorsed.',
        progressPercent: 25.0,
      ),
      TransferredProgressRecord(
        semesterOrDate: 'Sep 2024 (Semester 2)',
        milestoneTitle: 'PGR03 Progress Report #2 & Chapter 2 Literature Review',
        recordedBySupervisor: prev,
        outcomeSummary:
            'Satisfactory (45%). Critical literature synthesis on fintech adoption determinants completed (6 consultations logged).',
        progressPercent: 45.0,
      ),
      TransferredProgressRecord(
        semesterOrDate: 'May 2025 (Semester 3)',
        milestoneTitle:
            'PGR03 Progress Report #3 & Chapter 3 Methodology Draft',
        recordedBySupervisor: prev,
        outcomeSummary:
            'Satisfactory (60%). Survey instrument & PLS-SEM measurement items drafted and pre-tested.',
        progressPercent: 60.0,
      ),
      TransferredProgressRecord(
        semesterOrDate: 'Sep 2026 (Handover Checkpoint)',
        milestoneTitle:
            'PGR02 Official Supervision Handover Summary & Continuity Dossier',
        recordedBySupervisor: prev,
        outcomeSummary:
            'Verified at 65% Proposal Readiness. All prior supervision logs, drafts, and ethics notes transferred to incoming Main Supervisor.',
        progressPercent: 65.0,
      ),
    ];
  }

  static String _resolveEmail(String name, String? explicitEmail) {
    if (explicitEmail != null && explicitEmail.trim().isNotEmpty) {
      return explicitEmail.trim();
    }
    final lower = name.toLowerCase();
    if (lower.contains('siti rahmah')) return 'siti.rahmah@oum.edu.my';
    if (lower.contains('ismail')) return 'ismail.zakaria@oum.edu.my';
    final slug = lower
        .replaceAll(RegExp(r'(assoc\.|prof\.|dr\.|ts\.|ir\.|dato’|datuk)'), '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty && t != 'bin' && t != 'binti')
        .take(2)
        .join('.');
    return '${slug.isNotEmpty ? slug : 'academic'}@oum.edu.my';
  }

  /// Builds a rich preview offer from [c], or returns the stored offer.
  /// If Step 1 of [c.operationalHandoff] was already marked completed prior to opening,
  /// automatically synchronizes the offer as dispatched so the supervisor persona receives it.
  SupervisionExecutionOffer previewOrSyncFromCase(GovernanceCase c) {
    final existing = _offersByCaseId[c.id];
    final step1AlreadyDone = c.operationalHandoff != null &&
        c.operationalHandoff!.tasks.isNotEmpty &&
        c.operationalHandoff!.tasks.first.isCompleted;

    if (existing != null) {
      if (step1AlreadyDone && !existing.isDispatched) {
        return dispatchSupervisionPackage(
          c,
          actor: c.operationalHandoff!.tasks.first.evidenceCapturedBy ??
              'OUMGC Secretariat / Prototype Manager',
        );
      }
      return existing;
    }

    final primarySup = c.paper.supervisors.firstOrNull;
    final coSup =
        c.paper.supervisors.length > 1 ? c.paper.supervisors[1] : null;
    final incomingName = primarySup?.name ?? 'Assoc. Prof. Dr. Siti Rahmah';
    final incomingAcademicId = OrganisationalAssignmentResolver.resolveAcademicId(
          name: incomingName,
        ) ??
        incomingName;
    final isCo = primarySup != null && !c.paper.isSupervisorMain(primarySup, 0);
    final incomingRole = isCo ? 'Co-Supervisor' : 'Main Supervisor';
    final prevNameRaw = c.previousSupervisor ?? c.paper.previousSupervisor;
    final prevName =
        (prevNameRaw != null && prevNameRaw.trim().isNotEmpty)
            ? prevNameRaw.trim()
            : null;
    final prevAcademicId = prevName != null
        ? (OrganisationalAssignmentResolver.resolveAcademicId(name: prevName) ??
            prevName)
        : null;

    final shortRef = c.orbitCaseRef.isNotEmpty ? c.orbitCaseRef : c.id;
    final mjpauRef = c.mjpauMinutesRecord?.minutesReference ??
        c.operationalHandoff?.minutesReference ??
        c.mjpauDecisionSnapshot?.mjpauCycle ??
        'MIN-MJPAU-2026/09-ITEM-6.2';
    final mjpauDate = c.mjpauMinutesRecord?.mjpauMeetingDate ??
        c.operationalHandoff?.approvalDate ??
        '15 Oct 2026';

    final preview = SupervisionExecutionOffer(
      offerId: 'OFFER-SVN-${c.id}',
      governanceCaseId: c.id,
      orbitCaseRef: shortRef,
      applicationType: c.applicationType.contains('PGR02') ? 'PGR02' : 'PGR01',
      candidateId: c.candidateId,
      candidateName: c.candidateName,
      programme: c.programme,
      faculty: c.faculty,
      researchTitle: c.paper.activeTitle,
      mjpauReference: mjpauRef,
      mjpauDate: mjpauDate,
      incomingSupervisorName: incomingName,
      incomingAcademicId: incomingAcademicId,
      incomingSupervisorRole: incomingRole,
      incomingSupervisorEmail: _resolveEmail(incomingName, primarySup?.email),
      incomingSupervisorInstitution:
          primarySup?.institutionName ?? 'Open University Malaysia',
      coSupervisorName: coSup?.name,
      previousSupervisorName: prevName,
      previousAcademicId: prevAcademicId,
      previousSupervisorEmail:
          prevName != null ? _resolveEmail(prevName, null) : null,
      letterReference: 'OUM/OUMGC/SVN/2026/$shortRef',
      endOfServiceNoticeRef:
          prevName != null ? 'OUM/OUMGC/EOS/2026/$shortRef' : null,
      transferredProgress: prevName != null
          ? _buildDefaultTransferredProgress(c.candidateName, prevName)
          : const [],
    );

    if (step1AlreadyDone) {
      _offersByCaseId[c.id] = preview;
      return dispatchSupervisionPackage(
        c,
        actor: c.operationalHandoff!.tasks.first.evidenceCapturedBy ??
            'OUMGC Secretariat / Prototype Manager',
      );
    }

    return preview;
  }

  /// Dispatches the official Supervision Appointment Letter & Digital Acceptance Form
  /// to the incoming supervisor, and (for PGR02) sends the Official End-of-Service Statement
  /// to the outgoing supervisor.
  SupervisionExecutionOffer dispatchSupervisionPackage(
    GovernanceCase c, {
    required String actor,
    String? remarks,
  }) {
    final base = _offersByCaseId[c.id] ?? previewOrSyncFromCase(c);
    final nowDisplay = '29 Sep 2026, 10:15 AM';
    final updated = base.copyWith(
      isDispatched: true,
      dispatchedAt: base.dispatchedAt ?? nowDisplay,
      dispatchedBy: base.dispatchedBy ?? actor,
      dispatchRemarks: remarks ?? base.dispatchRemarks,
      endOfServiceNoticeRef: base.endOfServiceNoticeRef ??
          (base.previousSupervisorName != null
              ? 'OUM/OUMGC/EOS/2026/${base.orbitCaseRef}'
              : null),
    );
    _offersByCaseId[c.id] = updated;
    _saveToStorage();

    // 1. Deliver Official Appointment Offer Notification to Incoming Supervisor (e.g. Assoc. Prof. Dr. Siti Rahmah)
    OrbitNotificationService.instance.addNotification(
      OrbitNotificationItem(
        id: 'NOTIF-SVN-OFFER-${c.id}-R1',
        personaId: updated.incomingAcademicId,
        title:
            'Official Supervision Appointment Offer (${updated.applicationType}) — ${updated.candidateName}',
        message:
            'MJPAU (${updated.mjpauReference}) has approved your appointment as ${updated.incomingSupervisorRole} for ${updated.candidateName} (${updated.candidateId}). Please review the official letter and submit your digital acceptance.',
        timestamp: DateTime.now(),
        destinationRoute: 'supervisor_workspace',
        subTab: 'appointments',
        targetEntityId: updated.candidateId,
        requiredRole: 'supervisor',
      ),
    );

    // 2. For PGR02 Change of Supervisor: Deliver Official End-of-Service & Credential Archive Statement to Outgoing Supervisor
    if (updated.isChangeOfSupervisor &&
        updated.previousAcademicId != null &&
        updated.previousAcademicId!.isNotEmpty) {
      OrbitNotificationService.instance.addNotification(
        OrbitNotificationItem(
          id: 'NOTIF-SVN-EOS-${c.id}-R1',
          personaId: updated.previousAcademicId!,
          title:
              'Official End-of-Service Statement & Supervision Record Archived — ${updated.candidateName}',
          message:
              'Following MJPAU (${updated.mjpauReference}) approval of PGR02 Change of Supervisor for ${updated.candidateName} (${updated.candidateId}), your official Statement of Supervisory Service (${updated.endOfServiceNoticeRef}) has been issued. The candidate record remains archived in your workspace for personal credentials and claims.',
          timestamp: DateTime.now(),
          destinationRoute: 'supervisor_workspace',
          subTab: 'appointments',
          targetEntityId: updated.candidateId,
          requiredRole: 'supervisor',
        ),
      );
    }

    notifyListeners();
    return updated;
  }

  /// Digitally accepts the supervision appointment as the incoming supervisor:
  /// - Records the Signed Acceptance Slip for Admin's Candidate Folder (strictly hidden from Candidate view).
  /// - Reassigns the candidate to the incoming supervisor with full prior progress continuity.
  /// - Retains & archives the candidate record under the previous supervisor for personal credentials/claims.
  /// - Sends automatic notifications to OUMGC Manager & Governance Officer.
  SupervisionExecutionOffer? acceptSupervisionOffer(
    String offerIdOrCaseId, {
    required String supervisorName,
  }) {
    SupervisionExecutionOffer? target;
    for (final o in _offersByCaseId.values) {
      if (o.offerId == offerIdOrCaseId ||
          o.governanceCaseId == offerIdOrCaseId ||
          o.candidateId == offerIdOrCaseId) {
        target = o;
        break;
      }
    }
    if (target == null) return null;
    if (target.isAccepted) return target;

    final slipRef = 'SLIP-SVN-${target.candidateId}-MJPAU09';
    final nowStr = '30 Sep 2026, 09:42 AM';
    final accepted = target.copyWith(
      isDispatched: true,
      isAccepted: true,
      acceptedAt: nowStr,
      acceptanceSlipRef: slipRef,
      signedAuditText:
          'Digitally accepted & signed by $supervisorName via ORBIT Academic Portal on $nowStr (Ref: $slipRef)',
    );
    _offersByCaseId[target.governanceCaseId] = accepted;
    _syncResolverForAcceptedOffer(accepted);
    _saveToStorage();

    // Notify OUMGC Manager & Governance Officer automatically
    final adminMessage =
        '$supervisorName has accepted the ${accepted.applicationType} appointment as ${accepted.incomingSupervisorRole} for ${accepted.candidateName} (${accepted.candidateId}). Signed Acceptance Slip ($slipRef) has been filed in the Admin Candidate Folder, and candidate supervision has been transferred.';

    OrbitNotificationService.instance.addNotification(
      OrbitNotificationItem(
        id: 'NOTIF-ADMIN-SVN-ACCEPTED-${accepted.governanceCaseId}-MGR-R1',
        personaId: 'manager',
        title:
            'Supervision Appointment Accepted — ${accepted.candidateName} (${accepted.candidateId})',
        message: adminMessage,
        timestamp: DateTime.now(),
        destinationRoute: 'candidates',
        targetEntityId: accepted.candidateId,
        requiredRole: 'manager',
      ),
    );

    OrbitNotificationService.instance.addNotification(
      OrbitNotificationItem(
        id: 'NOTIF-ADMIN-SVN-ACCEPTED-${accepted.governanceCaseId}-OFF-R1',
        personaId: 'officer_munira',
        title:
            'Signed Acceptance Slip Filed — ${accepted.candidateName} (${accepted.candidateId})',
        message: adminMessage,
        timestamp: DateTime.now(),
        destinationRoute: 'candidates',
        targetEntityId: accepted.candidateId,
        requiredRole: 'officer',
      ),
    );

    // Ensure outgoing supervisor receives final confirmation of handover completion & archival
    if (accepted.isChangeOfSupervisor &&
        accepted.previousAcademicId != null &&
        accepted.previousAcademicId!.isNotEmpty) {
      OrbitNotificationService.instance.addNotification(
        OrbitNotificationItem(
          id: 'NOTIF-SVN-HANDOVER-COMPLETE-${accepted.governanceCaseId}-R1',
          personaId: accepted.previousAcademicId!,
          title:
              'Supervision Handover Completed & Credential Record Archived — ${accepted.candidateName}',
          message:
              'Incoming supervisor ${accepted.incomingSupervisorName} has completed formal acceptance for ${accepted.candidateName} (${accepted.candidateId}). Your supervision record (${accepted.previousTenurePeriod}) is permanently archived in your Supervisor Workspace for credential and claim verification.',
          timestamp: DateTime.now(),
          destinationRoute: 'supervisor_workspace',
          subTab: 'overview',
          targetEntityId: accepted.candidateId,
          requiredRole: 'supervisor',
        ),
      );
    }

    notifyListeners();
    return accepted;
  }

  /// Returns all dispatched offers (pending or accepted) addressed to [academicIdOrName].
  List<SupervisionExecutionOffer> getOffersForSupervisor(
    String academicIdOrName,
  ) {
    final resolved = OrganisationalAssignmentResolver.resolveAcademicId(
          academicId: academicIdOrName,
          name: academicIdOrName,
        ) ??
        academicIdOrName.trim();
    final nameClean = academicIdOrName.trim().toLowerCase();

    return _offersByCaseId.values.where((o) {
      if (!o.isDispatched) return false;
      if (o.incomingAcademicId.toUpperCase() == resolved.toUpperCase()) {
        return true;
      }
      return nameClean.isNotEmpty &&
          o.incomingSupervisorName.toLowerCase().contains(nameClean);
    }).toList();
  }

  /// Returns all dispatched/completed PGR02 handovers where [academicIdOrName] is the outgoing/previous supervisor.
  List<SupervisionExecutionOffer> getArchivedHandoversForPreviousSupervisor(
    String academicIdOrName,
  ) {
    final resolved = OrganisationalAssignmentResolver.resolveAcademicId(
          academicId: academicIdOrName,
          name: academicIdOrName,
        ) ??
        academicIdOrName.trim();
    final nameClean = academicIdOrName.trim().toLowerCase();

    return _offersByCaseId.values.where((o) {
      if (!o.isDispatched || !o.isChangeOfSupervisor) return false;
      if (o.previousAcademicId != null &&
          o.previousAcademicId!.toUpperCase() == resolved.toUpperCase()) {
        return true;
      }
      return nameClean.isNotEmpty &&
          (o.previousSupervisorName?.toLowerCase().contains(nameClean) ??
              false);
    }).toList();
  }

  /// Returns the accepted offer for [candidateId], if any.
  SupervisionExecutionOffer? getAcceptedOfferForCandidate(String candidateId) {
    for (final o in _offersByCaseId.values) {
      if (o.candidateId.toUpperCase() == candidateId.toUpperCase() &&
          o.isAccepted) {
        return o;
      }
    }
    return null;
  }

  /// Returns any stored offer (dispatched or accepted) for [candidateId].
  SupervisionExecutionOffer? getOfferForCandidate(String candidateId) {
    for (final o in _offersByCaseId.values) {
      if (o.candidateId.toUpperCase() == candidateId.toUpperCase()) {
        return o;
      }
    }
    return null;
  }

  /// Clears stored state for isolated unit/widget testing.
  @visibleForTesting
  void resetForTesting() {
    _offersByCaseId.clear();
    SharedStorageService.remove(_kStorageKey);
    SupervisionResolver.resetDynamicHandoversForTesting();
    notifyListeners();
  }
}
