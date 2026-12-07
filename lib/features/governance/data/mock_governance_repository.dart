import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../../shared/services/shared_storage/shared_storage.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../models/governance_models.dart';

class MockGovernanceRepository {
  static const int kGovStorageSchemaVersion = 25;
  static const String kGovStorageSchemaVersionKey = 'orbit_gov_schema_version';
  static const String kGovStorageCasesKey = 'orbit_gov_cases_state';
  static const String kGovStorageCyclesKey = 'orbit_gov_cycles_state';

  /// Authoritative registry of canonical historical legacy case IDs that originated in
  /// pre-Governance 005A schemas and must be grandfathered with legacy provenance.
  static const Set<String> kAuthoritativeHistoricalLegacyCaseIds = {
    'GOV-PGC-001',
    'GOV-MJPAU-001',
  };

  /// Derives the originating PGC cycle code from authoritative evidence in priority order:
  /// 1. Persisted PGC decision snapshot cycle code (or meeting reference)
  /// 2. Legitimate persisted PGC assigned cycle
  /// 3. Canonical fixture / source record provenance
  /// 4. Other authoritative case lifecycle metadata (e.g. proposed cycle if PGC)
  /// Returns null if no authoritative PGC cycle can be derived (prevents universal literal fallback).
  static String? deriveOriginatingPgcCycle({
    GovernanceCase? initialCase,
    Map<String, dynamic>? saved,
    PgcDecisionSnapshot? pgcSnap,
    String? assignedCycle,
  }) {
    // 1. Persisted PGC decision snapshot cycle code
    if (pgcSnap != null && pgcSnap.cycleCode.trim().isNotEmpty && pgcSnap.cycleCode.toUpperCase().contains('PGC')) {
      return pgcSnap.cycleCode;
    }
    final snapMap = saved != null ? saved['pgcDecisionSnapshot'] as Map<String, dynamic>? : null;
    if (snapMap != null) {
      final code = snapMap['cycleCode'] as String?;
      if (code != null && code.trim().isNotEmpty && code.toUpperCase().contains('PGC')) {
        return code;
      }
    }
    // 2. Legitimate persisted PGC assigned cycle
    if (assignedCycle != null && assignedCycle.trim().isNotEmpty && assignedCycle.toUpperCase().contains('PGC')) {
      return assignedCycle;
    }
    if (saved != null && saved.containsKey('assignedCycleCode')) {
      final code = saved['assignedCycleCode'] as String?;
      if (code != null && code.trim().isNotEmpty && code.toUpperCase().contains('PGC')) {
        return code;
      }
    }
    // 3. Canonical fixture / source record provenance
    if (initialCase != null) {
      if (initialCase.pgcDecisionSnapshot != null &&
          initialCase.pgcDecisionSnapshot!.cycleCode.trim().isNotEmpty &&
          initialCase.pgcDecisionSnapshot!.cycleCode.toUpperCase().contains('PGC')) {
        return initialCase.pgcDecisionSnapshot!.cycleCode;
      }
      if (initialCase.assignedCycleCode != null &&
          initialCase.assignedCycleCode!.trim().isNotEmpty &&
          initialCase.assignedCycleCode!.toUpperCase().contains('PGC')) {
        return initialCase.assignedCycleCode;
      }
      if (initialCase.proposedCycleCode != null &&
          initialCase.proposedCycleCode!.trim().isNotEmpty &&
          initialCase.proposedCycleCode!.toUpperCase().contains('PGC')) {
        return initialCase.proposedCycleCode;
      }
    }
    // 4. Other authoritative case lifecycle metadata
    if (saved != null && saved.containsKey('proposedCycleCode')) {
      final code = saved['proposedCycleCode'] as String?;
      if (code != null && code.trim().isNotEmpty && code.toUpperCase().contains('PGC')) {
        return code;
      }
    }
    return null;
  }

  /// Derives the target MJPAU cycle code from authoritative evidence in priority order:
  /// 1. Legitimate persisted proposedCycleCode for MJPAU
  /// 2. Legitimate downstream MJPAU assignment or snapshot where lifecycle permits
  /// 3. Canonical fixture / source record provenance
  /// 4. Other authoritative cycle metadata
  /// Returns null if no authoritative MJPAU cycle can be derived (prevents universal literal fallback).
  static String? deriveTargetMjpauCycle({
    GovernanceCase? initialCase,
    Map<String, dynamic>? saved,
    MjpauDecisionSnapshot? mjpauSnap,
    MjpauMinutesRecord? mjpauRecord,
    String? assignedCycle,
    String? proposedCycle,
    GovernanceStage? stage,
  }) {
    // 1. Legitimate persisted proposedCycleCode for MJPAU
    if (proposedCycle != null && proposedCycle.trim().isNotEmpty && proposedCycle.toUpperCase().contains('MJPAU')) {
      return proposedCycle;
    }
    if (saved != null && saved.containsKey('proposedCycleCode')) {
      final code = saved['proposedCycleCode'] as String?;
      if (code != null && code.trim().isNotEmpty && code.toUpperCase().contains('MJPAU')) {
        return code;
      }
    }
    // 2. Legitimate downstream MJPAU assignment or snapshot where lifecycle permits
    if (mjpauSnap != null && mjpauSnap.mjpauCycle.trim().isNotEmpty && mjpauSnap.mjpauCycle.toUpperCase().contains('MJPAU')) {
      return mjpauSnap.mjpauCycle;
    }
    if (mjpauRecord != null && mjpauRecord.mjpauCycle.trim().isNotEmpty && mjpauRecord.mjpauCycle.toUpperCase().contains('MJPAU')) {
      return mjpauRecord.mjpauCycle;
    }
    if (stage != null &&
        (stage == GovernanceStage.mjpauScheduled ||
         stage == GovernanceStage.mjpauDecisionPending ||
         stage == GovernanceStage.mjpauApprovedAwaitingExecution)) {
      if (assignedCycle != null && assignedCycle.trim().isNotEmpty && assignedCycle.toUpperCase().contains('MJPAU')) {
        return assignedCycle;
      }
    }
    // 3. Canonical fixture / source record provenance
    if (initialCase != null) {
      if (initialCase.proposedCycleCode != null &&
          initialCase.proposedCycleCode!.trim().isNotEmpty &&
          initialCase.proposedCycleCode!.toUpperCase().contains('MJPAU')) {
        return initialCase.proposedCycleCode;
      }
      if (initialCase.mjpauDecisionSnapshot != null &&
          initialCase.mjpauDecisionSnapshot!.mjpauCycle.trim().isNotEmpty &&
          initialCase.mjpauDecisionSnapshot!.mjpauCycle.toUpperCase().contains('MJPAU')) {
        return initialCase.mjpauDecisionSnapshot!.mjpauCycle;
      }
      if (initialCase.assignedCycleCode != null &&
          initialCase.assignedCycleCode!.trim().isNotEmpty &&
          initialCase.assignedCycleCode!.toUpperCase().contains('MJPAU')) {
        return initialCase.assignedCycleCode;
      }
    }
    return null;
  }

  static List<CommitteeCycle>? _persistedCycles;
  static List<GovernanceCase>? _persistedCases;
  static List<SupportingEvidenceItem>? _persistedSupportingEvidence;
  static final Set<VoidCallback> _stateChangeListeners = {};
  static bool _storageListenerInitialized = false;
  static bool _isPersisting = false;

  static String? _lastKnownCasesSnapshot;
  static String? _lastKnownCyclesSnapshot;

  static void _ensureStorageListener() {
    if (_storageListenerInitialized) return;
    _storageListenerInitialized = true;
    _lastKnownCasesSnapshot = SharedStorageService.getString(kGovStorageCasesKey);
    _lastKnownCyclesSnapshot = SharedStorageService.getString(kGovStorageCyclesKey);
    SharedStorageService.addChangeListener(_onSharedStorageChanged);
  }

  static void _onSharedStorageChanged() {
    if (_isPersisting) return;
    final currentCasesRaw = SharedStorageService.getString(kGovStorageCasesKey);
    final currentCyclesRaw = SharedStorageService.getString(kGovStorageCyclesKey);
    if (currentCasesRaw == _lastKnownCasesSnapshot &&
        currentCyclesRaw == _lastKnownCyclesSnapshot) {
      return;
    }
    _lastKnownCasesSnapshot = currentCasesRaw;
    _lastKnownCyclesSnapshot = currentCyclesRaw;
    _persistedCases = null;
    _persistedCycles = null;
    _notifyStateListeners();
  }

  static void addStateListener(VoidCallback listener) {
    _ensureStorageListener();
    _stateChangeListeners.add(listener);
  }

  static void removeStateListener(VoidCallback listener) {
    _stateChangeListeners.remove(listener);
  }

  static void _notifyStateListeners() {
    for (final l in List<VoidCallback>.from(_stateChangeListeners)) {
      try {
        l();
      } catch (_) {}
    }
  }

  static Map<String, dynamic>? _serializePdEndorsement(ProgramDirectorEndorsementRecord? pd) {
    if (pd == null) return null;
    return {
      'endorserName': pd.endorserName,
      'endorserRole': pd.endorserRole,
      'programme': pd.programme,
      'faculty': pd.faculty,
      'endorsedAt': pd.endorsedAt,
      'status': pd.status.name,
      'comments': pd.comments,
      'isAlternateEndorsement': pd.isAlternateEndorsement,
      'originalProgramDirector': pd.originalProgramDirector,
      'conflictReason': pd.conflictReason,
      'alternateAuthority': pd.alternateAuthority,
      'auditEntry': pd.auditEntry,
    };
  }

  static ProgramDirectorEndorsementRecord? _deserializePdEndorsement(Map<String, dynamic>? pdMap) {
    if (pdMap == null) return null;
    final statusStr = pdMap['status'] as String?;
    final status = statusStr != null
        ? PdEndorsementStatus.values.where((s) => s.name == statusStr).firstOrNull ??
            PdEndorsementStatus.awaitingPdEndorsement
        : PdEndorsementStatus.awaitingPdEndorsement;
    return ProgramDirectorEndorsementRecord(
      endorserName: pdMap['endorserName'] ?? '',
      endorserRole: pdMap['endorserRole'] ?? '',
      programme: pdMap['programme'] ?? '',
      faculty: pdMap['faculty'] ?? '',
      endorsedAt: pdMap['endorsedAt'] ?? '',
      status: status,
      comments: pdMap['comments'],
      isAlternateEndorsement: pdMap['isAlternateEndorsement'] as bool? ?? false,
      originalProgramDirector: pdMap['originalProgramDirector'],
      conflictReason: pdMap['conflictReason'],
      alternateAuthority: pdMap['alternateAuthority'],
      auditEntry: pdMap['auditEntry'],
    );
  }

  static Map<String, dynamic>? _serializeOumgcVerification(OumgcVerificationRecord? v) {
    if (v == null) return null;
    return {
      'verifierName': v.verifierName,
      'verifiedAt': v.verifiedAt,
      'status': v.status.name,
      'notes': v.notes,
      'checksCompleted': v.checksCompleted,
      'isReadyForPgc': v.isReadyForPgc,
    };
  }

  static OumgcVerificationRecord? _deserializeOumgcVerification(Map<String, dynamic>? vMap) {
    if (vMap == null) return null;
    final statusStr = vMap['status'] as String?;
    final status = statusStr != null
        ? OumgcVerificationStatus.values.where((s) => s.name == statusStr).firstOrNull ??
            OumgcVerificationStatus.awaitingOumgcVerification
        : OumgcVerificationStatus.awaitingOumgcVerification;

    final checksRaw = vMap['checksCompleted'] as Map<String, dynamic>?;
    final checks = checksRaw != null
        ? checksRaw.map((k, val) => MapEntry(k, val as bool? ?? false))
        : const <String, bool>{
            'formType': true,
            'supportingDocuments': true,
            'supervisoryLoad': true,
            'conflictChecks': true,
            'continuityCheck': true,
            'dataCompleteness': true,
          };

    return OumgcVerificationRecord(
      verifierName: vMap['verifierName'] ?? '',
      verifiedAt: vMap['verifiedAt'] ?? '',
      status: status,
      notes: vMap['notes'],
      checksCompleted: checks,
      isReadyForPgc: vMap['isReadyForPgc'] as bool? ?? false,
    );
  }

  static void resetPersistedData() {
    _persistedCycles = null;
    _persistedCases = null;
    _persistedSupportingEvidence = null;
    _lastKnownCasesSnapshot = null;
    _lastKnownCyclesSnapshot = null;
    try {
      SharedStorageService.remove(kGovStorageCasesKey);
      SharedStorageService.remove(kGovStorageCyclesKey);
      SharedStorageService.remove(kGovStorageSchemaVersionKey);
    } catch (_) {}
    _notifyStateListeners();
  }

  static void clearMemoryCache() {
    _persistedCycles = null;
    _persistedCases = null;
    _persistedSupportingEvidence = null;
  }

  static Map<String, dynamic> _serializeCircularResolution(CircularResolutionState cr) {
    return {
      'caseId': cr.caseId,
      'cycleCode': cr.cycleCode,
      'votingOpenedAt': cr.votingOpenedAt,
      'votingDeadline': cr.votingDeadline,
      'votingClosedAt': cr.votingClosedAt,
      'isClosed': cr.isClosed,
      'amendmentClassification': cr.amendmentClassification?.name,
      'chairNotes': cr.chairNotes,
      'chairConfirmedAt': cr.chairConfirmedAt,
      'chairConfirmedBy': cr.chairConfirmedBy,
      'resolutionStatus': cr.resolutionStatus?.name,
      'votes': cr.votes.map((v) => {
        'memberId': v.memberId,
        'memberName': v.memberName,
        'memberRole': v.memberRole,
        'voteOption': v.voteOption?.name,
        'comment': v.comment,
        'timestamp': v.timestamp,
        'isRecused': v.isRecused,
        'recusalReason': v.recusalReason,
      }).toList(),
      'revisionHistory': cr.revisionHistory.map((r) => {
        'memberId': r.memberId,
        'memberName': r.memberName,
        'previousVoteOption': r.previousVoteOption.name,
        'previousComment': r.previousComment,
        'newVoteOption': r.newVoteOption.name,
        'newComment': r.newComment,
        'timestamp': r.timestamp,
      }).toList(),
    };
  }

  static Map<String, dynamic> _serializeCase(GovernanceCase c) {
    return {
      'id': c.id,
      'candidateId': c.candidateId,
      'candidateName': c.candidateName,
      'programme': c.programme,
      'faculty': c.faculty,
      'applicationType': c.applicationType,
      'orbitCaseRef': c.orbitCaseRef,
      'submissionDate': c.submissionDate,
      'verificationStatus': c.verificationStatus,
      'backupOwner': c.backupOwner,
      'managerOversight': c.managerOversight,
      'ageDays': c.ageDays,
      'waitingWith': c.waitingWith,
      'paperTitle': c.paper.paperTitle,
      'approvedResearchTitle': c.paper.approvedResearchTitle,
      'academicJustification': c.paper.academicJustification,
      'facultyRecommendation': c.paper.facultyRecommendation,
      'administrativeVerification': c.paper.administrativeVerification,
      'governanceRemarks': c.paper.governanceRemarks,
      'stage': c.stage.index,
      'pgcDecisionStatus': c.pgcDecisionStatus,
      'mjpauSubmissionStatus': c.mjpauSubmissionStatus,
      'readiness': c.readiness,
      'currentOwner': c.currentOwner,
      'team': c.team,
      'assignedCycleCode': c.assignedCycleCode,
      if (c.proposedCycleCode != null) 'proposedCycleCode': c.proposedCycleCode,
      if (c.pgcMeetingRef != null) 'pgcMeetingRef': c.pgcMeetingRef,
      if (c.mjpauMeetingRef != null) 'mjpauMeetingRef': c.mjpauMeetingRef,
      'pgcDeliberationAmendments': c.pgcDeliberationAmendments,
      'pgcDecisionMethod': c.pgcDecisionMethod,
      'isAmendmentVerified': c.isAmendmentVerified,
      'amendmentVerifiedBy': c.amendmentVerifiedBy,
      'amendmentVerifiedTimestamp': c.amendmentVerifiedTimestamp,
      'assignedProgramDirector': c.assignedProgramDirector,
      'isPdConflicted': c.isPdConflicted,
      'pdConflictReason': c.pdConflictReason,
      'supervisorEndorsementStatus': c.supervisorEndorsementStatus,
      'supervisorEndorsedAt': c.supervisorEndorsedAt,
      'supervisorEndorsedBy': c.supervisorEndorsedBy,
      'isNewTitle': c.isNewTitle,
      'isTitleAmendment': c.isTitleAmendment,
      if (c.pdEndorsement != null)
        'pdEndorsement': _serializePdEndorsement(c.pdEndorsement),
      if (c.oumgcVerification != null)
        'oumgcVerification': _serializeOumgcVerification(c.oumgcVerification),
      if (c.isLegacyMigrated) 'isLegacyMigrated': c.isLegacyMigrated,
      if (c.legacyMigrationSource != null) 'legacyMigrationSource': c.legacyMigrationSource,
      if (c.sessionScheduling != null) 'sessionScheduling': c.sessionScheduling!.toJson(),
      if (c.isStaffCandidate) 'isStaffCandidate': c.isStaffCandidate,
      if (c.panelTracking != null) 'panelTracking': c.panelTracking!.toJson(),
      'paperVersion': c.paper.version,
      'paperIsLocked': c.paper.isLocked,
      'paperStatus': c.paper.status,
      'paperPublicationState': c.paper.publicationState,
      'paperFinalisedDate': c.paper.finalisedDate,
      'paperFinalisedBy': c.paper.finalisedBy,
      'paperVersionHistory': c.paper.versionHistory.map((v) => {
        'version': v.version,
        'generatedDate': v.generatedDate,
        'finalisedDate': v.finalisedDate,
        'finalisedBy': v.finalisedBy,
        'summaryChanges': v.summaryChanges,
        'contentSummary': v.contentSummary,
        if (v.supersededBy != null) 'supersededBy': v.supersededBy,
      }).toList(),
      if (c.circularResolution != null)
        'circularResolution': _serializeCircularResolution(c.circularResolution!),
      if (c.pgcDecisionSnapshot != null)
        'pgcDecisionSnapshot': {
          'cycleCode': c.pgcDecisionSnapshot!.cycleCode,
          'decision': c.pgcDecisionSnapshot!.decision,
          'decisionNotes': c.pgcDecisionSnapshot!.decisionNotes,
          'conditions': c.pgcDecisionSnapshot!.conditions,
          'decisionDate': c.pgcDecisionSnapshot!.decisionDate,
          'recordedBy': c.pgcDecisionSnapshot!.recordedBy,
          'verifiedBy': c.pgcDecisionSnapshot!.verifiedBy,
          'snapshotTimestamp': c.pgcDecisionSnapshot!.snapshotTimestamp,
          'isLocked': c.pgcDecisionSnapshot!.isLocked,
          'decisionMethod': c.pgcDecisionSnapshot!.decisionMethod,
          'confirmedBy': c.pgcDecisionSnapshot!.confirmedBy,
          'confirmedAt': c.pgcDecisionSnapshot!.confirmedAt,
          'eligibleVoterCount': c.pgcDecisionSnapshot!.eligibleVoterCount,
          'participationCount': c.pgcDecisionSnapshot!.participationCount,
          'recusedCount': c.pgcDecisionSnapshot!.recusedCount,
          'agreeCount': c.pgcDecisionSnapshot!.agreeCount,
          'agreeWithAmendmentCount': c.pgcDecisionSnapshot!.agreeWithAmendmentCount,
          'disagreeCount': c.pgcDecisionSnapshot!.disagreeCount,
          'abstainCount': c.pgcDecisionSnapshot!.abstainCount,
          'participationPercentage': c.pgcDecisionSnapshot!.participationPercentage,
          'supportPercentage': c.pgcDecisionSnapshot!.supportPercentage,
          'votingOpenedAt': c.pgcDecisionSnapshot!.votingOpenedAt,
          'votingDeadline': c.pgcDecisionSnapshot!.votingDeadline,
          'votingClosedAt': c.pgcDecisionSnapshot!.votingClosedAt,
          'amendmentClassification': c.pgcDecisionSnapshot!.amendmentClassification,
        },
      if (c.mjpauDecisionSnapshot != null)
        'mjpauDecisionSnapshot': {
          'caseId': c.mjpauDecisionSnapshot!.caseId,
          'mjpauCycle': c.mjpauDecisionSnapshot!.mjpauCycle,
          'decision': c.mjpauDecisionSnapshot!.decision,
          'decisionDate': c.mjpauDecisionSnapshot!.decisionDate,
          'recordedBy': c.mjpauDecisionSnapshot!.recordedBy,
          if (c.mjpauDecisionSnapshot!.verifiedBy != null) 'verifiedBy': c.mjpauDecisionSnapshot!.verifiedBy,
          if (c.mjpauDecisionSnapshot!.remarks != null) 'remarks': c.mjpauDecisionSnapshot!.remarks,
          if (c.mjpauDecisionSnapshot!.conditions != null) 'conditions': c.mjpauDecisionSnapshot!.conditions,
          'sourcePaperVersion': c.mjpauDecisionSnapshot!.sourcePaperVersion,
          'snapshotTimestamp': c.mjpauDecisionSnapshot!.snapshotTimestamp,
          'isLocked': c.mjpauDecisionSnapshot!.isLocked,
          if (c.mjpauDecisionSnapshot!.sourcePgcCycle != null) 'sourcePgcCycle': c.mjpauDecisionSnapshot!.sourcePgcCycle,
          if (c.mjpauDecisionSnapshot!.sourcePgcDecision != null) 'sourcePgcDecision': c.mjpauDecisionSnapshot!.sourcePgcDecision,
          if (c.mjpauDecisionSnapshot!.decisionNotes != null) 'decisionNotes': c.mjpauDecisionSnapshot!.decisionNotes,
        },
      if (c.mjpauMinutesRecord != null)
        'mjpauMinutesRecord': {
          'mjpauCycle': c.mjpauMinutesRecord!.mjpauCycle,
          'mjpauMeetingDate': c.mjpauMinutesRecord!.mjpauMeetingDate,
          'minutesReference': c.mjpauMinutesRecord!.minutesReference,
          'dateReceived': c.mjpauMinutesRecord!.dateReceived,
          'decisionOutcome': c.mjpauMinutesRecord!.decisionOutcome,
          'minutesExcerpt': c.mjpauMinutesRecord!.minutesExcerpt,
          'remarksConditions': c.mjpauMinutesRecord!.remarksConditions,
          'sourceMinutesLink': c.mjpauMinutesRecord!.sourceMinutesLink,
          'recordedBy': c.mjpauMinutesRecord!.recordedBy,
          'recordedTimestamp': c.mjpauMinutesRecord!.recordedTimestamp,
          'verifiedBy': c.mjpauMinutesRecord!.verifiedBy,
        },
      if (c.operationalHandoff != null)
        'operationalHandoff': {
          'id': c.operationalHandoff!.id,
          'caseId': c.operationalHandoff!.caseId,
          'candidateName': c.operationalHandoff!.candidateName,
          'candidateId': c.operationalHandoff!.candidateId,
          'applicationType': c.operationalHandoff!.applicationType,
          'approvalDate': c.operationalHandoff!.approvalDate,
          'pgcCycle': c.operationalHandoff!.pgcCycle,
          if (c.operationalHandoff!.mjpauCycle != null) 'mjpauCycle': c.operationalHandoff!.mjpauCycle,
          'finalGovernanceStatus': c.operationalHandoff!.finalGovernanceStatus,
          'primaryOwner': c.operationalHandoff!.primaryOwner,
          'backupOwner': c.operationalHandoff!.backupOwner,
          'operationalTeam': c.operationalHandoff!.operationalTeam,
          'nextRequiredAction': c.operationalHandoff!.nextRequiredAction,
          'handoffDate': c.operationalHandoff!.handoffDate,
          'executionStatus': c.operationalHandoff!.executionStatus,
          if (c.operationalHandoff!.minutesReference != null) 'minutesReference': c.operationalHandoff!.minutesReference,
          'decisionMethod': c.operationalHandoff!.decisionMethod,
          if (c.operationalHandoff!.conditionFulfilledDate != null) 'conditionFulfilledDate': c.operationalHandoff!.conditionFulfilledDate,
          if (c.operationalHandoff!.conditionFulfilledBy != null) 'conditionFulfilledBy': c.operationalHandoff!.conditionFulfilledBy,
          if (c.operationalHandoff!.releasedBy != null) 'releasedBy': c.operationalHandoff!.releasedBy,
          if (c.operationalHandoff!.releasedAt != null) 'releasedAt': c.operationalHandoff!.releasedAt,
          if (c.operationalHandoff!.sessionScheduling != null) 'sessionScheduling': c.operationalHandoff!.sessionScheduling!.toJson(),
          if (c.operationalHandoff!.isStaffCandidate) 'isStaffCandidate': c.operationalHandoff!.isStaffCandidate,
          if (c.operationalHandoff!.panelTracking != null) 'panelTracking': c.operationalHandoff!.panelTracking!.toJson(),
          if (c.operationalHandoff!.sessionLogistics != null) 'sessionLogistics': c.operationalHandoff!.sessionLogistics!.toJson(),
          'tasks': c.operationalHandoff!.tasks.map((t) => {
            'id': t.id,
            'title': t.title,
            'assignee': t.assignee,
            'targetSla': t.targetSla,
            'isCompleted': t.isCompleted,
            if (t.completedAt != null) 'completedAt': t.completedAt,
            if (t.notes != null) 'notes': t.notes,
            if (t.dependsOnTaskIds.isNotEmpty) 'dependsOnTaskIds': t.dependsOnTaskIds,
            if (t.evidenceReference != null) 'evidenceReference': t.evidenceReference,
            if (t.evidenceUrl != null) 'evidenceUrl': t.evidenceUrl,
            if (t.evidenceCapturedAt != null) 'evidenceCapturedAt': t.evidenceCapturedAt,
            if (t.evidenceCapturedBy != null) 'evidenceCapturedBy': t.evidenceCapturedBy,
          }).toList(),
        },
      'reopenAuditHistory': c.reopenAuditHistory.map((a) => {
        'reopenedBy': a.reopenedBy,
        'reopenedTimestamp': a.reopenedTimestamp,
        'reopenReason': a.reopenReason,
        'previousDecision': a.previousDecision,
        if (a.previousDecisionNotes != null) 'previousDecisionNotes': a.previousDecisionNotes,
        if (a.previousAmendments != null) 'previousAmendments': a.previousAmendments,
        if (a.previousDecisionMethod != null) 'previousDecisionMethod': a.previousDecisionMethod,
      }).toList(),
      'supervisors': c.paper.supervisors.map((s) => {
        'name': s.name,
        'role': s.role,
        'faculty': s.faculty,
        'affiliation': s.affiliation,
        'institutionName': s.institutionName,
        'email': s.email,
        'qualification': s.qualification,
        'expertise': s.expertise,
        'expertiseKeywords': s.expertiseKeywords,
        'mainSupervisionCount': s.mainSupervisionCount,
        'coSupervisionCount': s.coSupervisionCount,
        'capacityStatus': s.capacityStatus,
        'coiStatus': s.coiStatus,
        'isExternal': s.isExternal,
        'cvVersion': s.cvVersion,
        'cvUrl': s.cvUrl,
        'cvVerificationStatus': s.cvVerificationStatus,
        'appointmentSource': s.appointmentSource,
      }).toList(),
      if (c.paper.originalSupervisors != null)
        'originalSupervisors': c.paper.originalSupervisors!.map((s) => {
          'name': s.name,
          'role': s.role,
          'faculty': s.faculty,
          'affiliation': s.affiliation,
          'institutionName': s.institutionName,
          'email': s.email,
          'qualification': s.qualification,
          'expertise': s.expertise,
          'expertiseKeywords': s.expertiseKeywords,
          'mainSupervisionCount': s.mainSupervisionCount,
          'coSupervisionCount': s.coSupervisionCount,
          'capacityStatus': s.capacityStatus,
          'coiStatus': s.coiStatus,
          'isExternal': s.isExternal,
          'cvVersion': s.cvVersion,
          'cvUrl': s.cvUrl,
          'cvVerificationStatus': s.cvVerificationStatus,
          'appointmentSource': s.appointmentSource,
        }).toList(),
      'assessorProposalPool': c.paper.assessorProposalPool.map(_serializeExaminerNominee).toList(),
      'examinerNominees': c.paper.examinerNominees.map(_serializeExaminerNominee).toList(),
      if (c.paper.researchAbstract != null)
        'researchAbstract': c.paper.researchAbstract,
      if (c.paper.pgcAdditionJustification != null)
        'pgcAdditionJustification': c.paper.pgcAdditionJustification,
      if (c.previousSupervisorRole != null || c.paper.previousSupervisorRole != null)
        'previousSupervisorRole': c.previousSupervisorRole ?? c.paper.previousSupervisorRole,
    };
  }

  static void deleteCase(String caseId) {
    _ensureStorageListener();
    final currentCases = List<GovernanceCase>.from(MockGovernanceRepository().getCases());
    currentCases.removeWhere((c) => c.id == caseId);
    persistCases(currentCases);
  }

  void removeCase(String caseId) => deleteCase(caseId);

  static void persistCases(List<GovernanceCase> cases) {
    _ensureStorageListener();
    _persistedCases = List.from(cases);
    if (_isPersisting) return;
    _isPersisting = true;
    try {
      final map = <String, dynamic>{};
      for (final c in cases) {
        map[c.id] = _serializeCase(c);
      }
      for (final initial in MockGovernanceRepository()._getInitialCases()) {
        if (!cases.any((c) => c.id == initial.id)) {
          map[initial.id] = {'isDeleted': true};
        }
      }
      final encodedCases = jsonEncode(map);
      _lastKnownCasesSnapshot = encodedCases;
      SharedStorageService.setString(kGovStorageCasesKey, encodedCases);
      SharedStorageService.setString(kGovStorageSchemaVersionKey, '$kGovStorageSchemaVersion');
    } catch (_) {} finally {
      _isPersisting = false;
    }
    _notifyStateListeners();
  }

  static void persistCycles(List<CommitteeCycle> cycles) {
    _ensureStorageListener();
    _persistedCycles = List.from(cycles);
    if (_isPersisting) return;
    _isPersisting = true;
    try {
      final map = <String, dynamic>{};
      for (final c in cycles) {
        map[c.cycleCode] = {
          'status': c.status.index,
          'decisionCompletionStatus': c.decisionCompletionStatus,
          'paperBundleStatus': c.paperBundleStatus,
          'caseCount': c.caseCount,
        };
      }
      final encodedCycles = jsonEncode(map);
      _lastKnownCyclesSnapshot = encodedCycles;
      SharedStorageService.setString(kGovStorageCyclesKey, encodedCycles);
    } catch (_) {} finally {
      _isPersisting = false;
    }
    _notifyStateListeners();
  }

  static void persistCasesAndCycles(List<GovernanceCase> cases, List<CommitteeCycle> cycles) {
    _ensureStorageListener();
    _persistedCases = List.from(cases);
    _persistedCycles = List.from(cycles);
    if (_isPersisting) return;
    _isPersisting = true;
    try {
      final mapCases = <String, dynamic>{};
      for (final c in cases) {
        mapCases[c.id] = _serializeCase(c);
      }
      final encodedCases = jsonEncode(mapCases);
      _lastKnownCasesSnapshot = encodedCases;
      SharedStorageService.setString(kGovStorageCasesKey, encodedCases);
      SharedStorageService.setString(kGovStorageSchemaVersionKey, '$kGovStorageSchemaVersion');

      final mapCycles = <String, dynamic>{};
      for (final c in cycles) {
        mapCycles[c.cycleCode] = {
          'status': c.status.index,
          'decisionCompletionStatus': c.decisionCompletionStatus,
          'paperBundleStatus': c.paperBundleStatus,
          'caseCount': c.caseCount,
        };
      }
      final encodedCycles = jsonEncode(mapCycles);
      _lastKnownCyclesSnapshot = encodedCycles;
      SharedStorageService.setString(kGovStorageCyclesKey, encodedCycles);
    } catch (_) {} finally {
      _isPersisting = false;
    }
    _notifyStateListeners();
  }

  List<CommitteeCycle> getCycles() {
    _ensureStorageListener();
    if (_persistedCycles != null) {
      return _persistedCycles!;
    }
    final initialCycles = _getInitialCycles();
    final jsonStr = SharedStorageService.getString('orbit_gov_cycles_state');
    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final map = jsonDecode(jsonStr) as Map<String, dynamic>;
        final restored = initialCycles.map((c) {
          final saved = map[c.cycleCode];
          if (saved != null && saved is Map<String, dynamic>) {
            final statusIdx = saved['status'] as int?;
            final status = statusIdx != null && statusIdx < CycleLifecycleStatus.values.length
                ? CycleLifecycleStatus.values[statusIdx]
                : c.status;
            return c.copyWith(
              status: status,
              decisionCompletionStatus: saved['decisionCompletionStatus'] as String? ?? c.decisionCompletionStatus,
              paperBundleStatus: saved['paperBundleStatus'] as String? ?? c.paperBundleStatus,
              caseCount: saved['caseCount'] as int? ?? c.caseCount,
            );
          }
          return c;
        }).toList();
        return _persistedCycles = restored;
      } catch (e) {
        debugPrint('Error restoring cycles from SharedStorage: $e');
      }
    }
    return _persistedCycles = initialCycles;
  }

  List<CommitteeCycle> _getInitialCycles() {
    return [
      const CommitteeCycle(
        id: 'pgc_09_2026',
        committee: CommitteeType.pgc,
        cycleCode: 'PGC Cycle 09/2026',
        meetingDate: '28 Sep 2026',
        meetingTime: '10:00 AM - 1:00 PM',
        venue: 'OUM Senate Meeting Room & Google Meet',
        googleMeetUrl: 'https://meet.google.com/oum-pgc-0926',
        cycleOwner: 'Secretariat Officer (Encik Hafiz bin Yusof)',
        status: CycleLifecycleStatus.meetingScheduled,
        caseCount: 10,
        agendaStatus: 'Agenda Finalised (V01)',
        paperBundleStatus: 'Bundle Ready (V01)',
        decisionCompletionStatus: '0 / 10 Decisions Recorded',
        agendaVersion: 'V01',
        paperBundleVersion: 'V01',
        chairPerson: 'Prof. Dr. Ahmad Zakaria (Dean, Faculty of Education)',
        secretariat: 'Encik Hafiz bin Yusof',
      ),
      const CommitteeCycle(
        id: 'pgc_08_2026',
        committee: CommitteeType.pgc,
        cycleCode: 'PGC Cycle 08/2026',
        meetingDate: '28 Aug 2026',
        meetingTime: '10:00 AM - 1:00 PM',
        venue: 'OUM Senate Meeting Room',
        googleMeetUrl: 'https://meet.google.com/oum-pgc-0826',
        cycleOwner: 'Secretariat Officer (Encik Hafiz bin Yusof)',
        status: CycleLifecycleStatus.completed,
        caseCount: 6,
        agendaStatus: 'Agenda Finalised (V02)',
        paperBundleStatus: 'Bundle Completed (V02)',
        decisionCompletionStatus: '6 / 6 Decisions Recorded',
        agendaVersion: 'V02',
        paperBundleVersion: 'V02',
        chairPerson: 'Prof. Dr. Ahmad Zakaria (Dean)',
        secretariat: 'Encik Hafiz bin Yusof',
      ),
      const CommitteeCycle(
        id: 'mjpau_09_2026',
        committee: CommitteeType.mjpau,
        cycleCode: 'MJPAU Cycle 09/2026',
        meetingDate: '15 Oct 2026',
        meetingTime: '2:30 PM - 5:30 PM',
        venue: 'Chancellery Council Room & Google Meet',
        googleMeetUrl: 'https://meet.google.com/oum-mjpau-0926',
        cycleOwner: 'Senior Governance Officer (Puan Roslina)',
        status: CycleLifecycleStatus.draftCycle,
        caseCount: 7,
        agendaStatus: 'Authoritative Docket (7 Cases)',
        paperBundleStatus: 'Draft Ready (V01)',
        decisionCompletionStatus: '0 / 7 Decisions Recorded',
        agendaVersion: 'V01 Draft',
        paperBundleVersion: 'V01 Draft',
        chairPerson: 'Prof. Dato’ Dr. Mansor Fadzil (Deputy Vice-Chancellor)',
        secretariat: 'Puan Roslina binti Mansor',
      ),
      const CommitteeCycle(
        id: 'mjpau_08_2026',
        committee: CommitteeType.mjpau,
        cycleCode: 'MJPAU Cycle 08/2026',
        meetingDate: '12 Sep 2026',
        meetingTime: '2:30 PM - 5:30 PM',
        venue: 'Chancellery Council Room',
        googleMeetUrl: 'https://meet.google.com/oum-mjpau-0826',
        cycleOwner: 'Senior Governance Officer (Puan Roslina)',
        status: CycleLifecycleStatus.decisionRecording,
        caseCount: 7,
        agendaStatus: 'Agenda Finalised (V01)',
        paperBundleStatus: 'Bundle Finalised (V01)',
        decisionCompletionStatus: '5 / 7 Decisions Recorded',
        agendaVersion: 'V01',
        paperBundleVersion: 'V01',
        chairPerson: 'Prof. Dato’ Dr. Mansor Fadzil',
        secretariat: 'Puan Roslina binti Mansor',
      ),
    ];
  }

  List<DecisionCatalogueOption> getDecisionCatalogue() {
    return const [
      DecisionCatalogueOption(
        id: 'approved',
        label: 'Approved',
        description: 'Case fully approved as presented by the faculty. Ready for onward progression.',
        isApproval: true,
        badgeVariant: OrbitBadgeVariant.success,
      ),
      DecisionCatalogueOption(
        id: 'approved_with_conditions',
        label: 'Approved with Minor Conditions',
        description: 'Approved subject to formal fulfillment of specified academic or administrative conditions.',
        isApproval: true,
        requiresConditions: true,
        badgeVariant: OrbitBadgeVariant.info,
      ),
      DecisionCatalogueOption(
        id: 'deferred',
        label: 'Deferred for Additional Clarification',
        description: 'Deliberation deferred to the subsequent committee cycle pending supplementary documentation.',
        isApproval: false,
        requiresConditions: true,
        badgeVariant: OrbitBadgeVariant.warning,
      ),
      DecisionCatalogueOption(
        id: 'returned_faculty',
        label: 'Returned to Faculty for Remediation',
        description: 'Returned to originating Faculty / Programme Director for substantial revision or replacement.',
        isApproval: false,
        requiresConditions: true,
        badgeVariant: OrbitBadgeVariant.secondary,
      ),
      DecisionCatalogueOption(
        id: 'not_approved',
        label: 'Not Approved (Rejected)',
        description: 'Application rejected by committee with formal governance rationale recorded.',
        isApproval: false,
        badgeVariant: OrbitBadgeVariant.critical,
      ),
    ];
  }

  static Map<String, dynamic> _serializeExaminerNominee(ExaminerNominee e) {
    return {
      if (e.id != null) 'id': e.id,
      'name': e.name,
      'role': e.role,
      'institution': e.institution,
      'designation': e.designation,
      'qualification': e.qualification,
      'expertise': e.expertise,
      'coiStatus': e.coiStatus,
      'isExternal': e.isExternal,
      'cvVersion': e.cvVersion,
      'cvUrl': e.cvUrl,
      'cvVerificationStatus': e.cvVerificationStatus,
      'appointmentSource': e.appointmentSource,
      'isNotApplicable': e.isNotApplicable,
      'isPdContinuity': e.isPdContinuity,
      'nominationStatus': e.nominationStatus,
      'activeEvaluationCount': e.activeEvaluationCount,
      'activePdAssessmentCount': e.activePdAssessmentCount,
      'activeVivaExaminationCount': e.activeVivaExaminationCount,
      'nearestDueDate': e.nearestDueDate,
      'isReplacedByPgc': e.isReplacedByPgc,
      if (e.replacementReason != null) 'replacementReason': e.replacementReason,
      if (e.replacementJustification != null) 'replacementJustification': e.replacementJustification,
      if (e.replacementExaminer != null) 'replacementExaminer': _serializeExaminerNominee(e.replacementExaminer!),
      if (e.replacedExaminer != null) 'replacedExaminer': _serializeExaminerNominee(e.replacedExaminer!),
      if (e.replacedByMember != null) 'replacedByMember': e.replacedByMember,
      if (e.replacedTimestamp != null) 'replacedTimestamp': e.replacedTimestamp,
    };
  }

  static ExaminerNominee _deserializeExaminerNominee(Map<String, dynamic> em) {
    final repMap = em['replacementExaminer'] as Map<String, dynamic>?;
    final origMap = em['replacedExaminer'] as Map<String, dynamic>?;
    return ExaminerNominee(
      id: em['id'] as String?,
      name: em['name'] ?? '',
      role: em['role'] ?? '',
      institution: em['institution'] ?? '',
      designation: em['designation'] ?? 'Assessor',
      qualification: em['qualification'] ?? 'PhD',
      expertise: em['expertise'] ?? '',
      coiStatus: em['coiStatus'] ?? 'COI Declaration Verified',
      isExternal: em['isExternal'] as bool?,
      cvVersion: em['cvVersion'] ?? 'CV V01',
      cvUrl: em['cvUrl'] ?? '',
      cvVerificationStatus: em['cvVerificationStatus'] ?? 'CV Verified',
      appointmentSource: em['appointmentSource'] ?? 'CADANGAN PENYELIA',
      isNotApplicable: em['isNotApplicable'] ?? false,
      isPdContinuity: em['isPdContinuity'] ?? false,
      nominationStatus: em['nominationStatus'] ?? 'DICADANGKAN OLEH PENYELIA',
      activeEvaluationCount: em['activeEvaluationCount'] ?? 3,
      activePdAssessmentCount: em['activePdAssessmentCount'] ?? 1,
      activeVivaExaminationCount: em['activeVivaExaminationCount'] ?? 2,
      nearestDueDate: em['nearestDueDate'] ?? '18 Sep 2026',
      isReplacedByPgc: em['isReplacedByPgc'] ?? false,
      replacementReason: em['replacementReason'],
      replacementJustification: em['replacementJustification'],
      replacementExaminer: repMap != null ? _deserializeExaminerNominee(repMap) : null,
      replacedExaminer: origMap != null ? _deserializeExaminerNominee(origMap) : null,
      replacedByMember: em['replacedByMember'],
      replacedTimestamp: em['replacedTimestamp'],
    );
  }

  static PgcDecisionSnapshot _deserializeDecisionSnapshot(Map<String, dynamic> snapMap) {
    return PgcDecisionSnapshot(
      cycleCode: snapMap['cycleCode'] ?? 'PGC Cycle 09/2026',
      decision: snapMap['decision'] ?? '',
      decisionNotes: snapMap['decisionNotes'] ?? '',
      conditions: snapMap['conditions'],
      decisionDate: snapMap['decisionDate'] ?? '',
      recordedBy: snapMap['recordedBy'] ?? '',
      verifiedBy: snapMap['verifiedBy'] ?? '',
      snapshotTimestamp: snapMap['snapshotTimestamp'] ?? '',
      isLocked: snapMap['isLocked'] ?? true,
      decisionMethod: snapMap['decisionMethod'] ?? 'Meeting',
      confirmedBy: snapMap['confirmedBy'],
      confirmedAt: snapMap['confirmedAt'],
      eligibleVoterCount: snapMap['eligibleVoterCount'] as int?,
      participationCount: snapMap['participationCount'] as int?,
      recusedCount: snapMap['recusedCount'] as int?,
      agreeCount: snapMap['agreeCount'] as int?,
      agreeWithAmendmentCount: snapMap['agreeWithAmendmentCount'] as int?,
      disagreeCount: snapMap['disagreeCount'] as int?,
      abstainCount: snapMap['abstainCount'] as int?,
      participationPercentage: (snapMap['participationPercentage'] as num?)?.toDouble(),
      supportPercentage: (snapMap['supportPercentage'] as num?)?.toDouble(),
      votingOpenedAt: snapMap['votingOpenedAt'] as String?,
      votingDeadline: snapMap['votingDeadline'] as String?,
      votingClosedAt: snapMap['votingClosedAt'] as String?,
      amendmentClassification: snapMap['amendmentClassification'] as String?,
    );
  }

  static CircularResolutionState _deserializeCircularResolution(Map<String, dynamic> crMap) {
    final votesRaw = crMap['votes'] as List<dynamic>?;
    final votes = votesRaw != null
        ? votesRaw.map((vMap) {
            final vm = vMap as Map<String, dynamic>;
            final optStr = vm['voteOption'] as String?;
            CircularVoteOption? opt;
            if (optStr != null) {
              opt = CircularVoteOption.values.where((o) => o.name == optStr).firstOrNull ??
                  CircularVoteOption.fromString(optStr);
            }
            return CircularVoteRecord(
              memberId: vm['memberId'] ?? '',
              memberName: vm['memberName'] ?? '',
              memberRole: vm['memberRole'] ?? '',
              voteOption: opt,
              comment: vm['comment'],
              timestamp: vm['timestamp'],
              isRecused: vm['isRecused'] as bool? ?? false,
              recusalReason: vm['recusalReason'],
            );
          }).toList()
        : <CircularVoteRecord>[];

    final revRaw = crMap['revisionHistory'] as List<dynamic>?;
    final revisions = revRaw != null
        ? revRaw.map((rMap) {
            final rm = rMap as Map<String, dynamic>;
            final prevStr = rm['previousVoteOption'] as String? ?? 'agree';
            final newStr = rm['newVoteOption'] as String? ?? 'agree';
            final prevOpt = CircularVoteOption.values.where((o) => o.name == prevStr).firstOrNull ??
                CircularVoteOption.fromString(prevStr) ?? CircularVoteOption.agree;
            final newOpt = CircularVoteOption.values.where((o) => o.name == newStr).firstOrNull ??
                CircularVoteOption.fromString(newStr) ?? CircularVoteOption.agree;
            return CircularVoteRevisionRecord(
              memberId: rm['memberId'] ?? '',
              memberName: rm['memberName'] ?? '',
              previousVoteOption: prevOpt,
              previousComment: rm['previousComment'],
              newVoteOption: newOpt,
              newComment: rm['newComment'],
              timestamp: rm['timestamp'] ?? '',
            );
          }).toList()
        : <CircularVoteRevisionRecord>[];

    final amendClassStr = crMap['amendmentClassification'] as String?;
    final amendClass = amendClassStr != null
        ? AmendmentClassification.values.where((a) => a.name == amendClassStr).firstOrNull
        : null;

    final statusStr = crMap['resolutionStatus'] as String?;
    final resStatus = statusStr != null
        ? CircularResolutionStatus.values.where((s) => s.name == statusStr).firstOrNull
        : null;

    return CircularResolutionState(
      caseId: crMap['caseId'] ?? '',
      cycleCode: crMap['cycleCode'] ?? '',
      votingOpenedAt: crMap['votingOpenedAt'] ?? '',
      votingDeadline: crMap['votingDeadline'] ?? '',
      votingClosedAt: crMap['votingClosedAt'],
      isClosed: crMap['isClosed'] as bool? ?? false,
      votes: votes,
      revisionHistory: revisions,
      amendmentClassification: amendClass,
      chairNotes: crMap['chairNotes'],
      chairConfirmedAt: crMap['chairConfirmedAt'],
      chairConfirmedBy: crMap['chairConfirmedBy'],
      resolutionStatus: resStatus,
    );
  }

  static MjpauDecisionSnapshot _deserializeMjpauDecisionSnapshot(Map<String, dynamic> snapMap) {
    return MjpauDecisionSnapshot(
      caseId: snapMap['caseId'] ?? '',
      mjpauCycle: snapMap['mjpauCycle'] ?? 'MJPAU Cycle 09/2026',
      decision: snapMap['decision'] ?? '',
      decisionDate: snapMap['decisionDate'] ?? '',
      recordedBy: snapMap['recordedBy'] ?? '',
      verifiedBy: snapMap['verifiedBy'],
      remarks: snapMap['remarks'],
      conditions: snapMap['conditions'],
      sourcePaperVersion: snapMap['sourcePaperVersion'] ?? 'V01',
      snapshotTimestamp: snapMap['snapshotTimestamp'] ?? '',
      isLocked: snapMap['isLocked'] ?? true,
      sourcePgcCycle: snapMap['sourcePgcCycle'],
      sourcePgcDecision: snapMap['sourcePgcDecision'],
      decisionNotes: snapMap['decisionNotes'],
    );
  }

  static MjpauMinutesRecord _deserializeMjpauMinutes(Map<String, dynamic> mjpauMap) {
    return MjpauMinutesRecord(
      mjpauCycle: mjpauMap['mjpauCycle'] ?? 'MJPAU 09/2026',
      mjpauMeetingDate: mjpauMap['mjpauMeetingDate'] ?? '15 Oct 2026',
      minutesReference: mjpauMap['minutesReference'] ?? '',
      dateReceived: mjpauMap['dateReceived'] ?? '18 Oct 2026',
      decisionOutcome: mjpauMap['decisionOutcome'] ?? 'Diluluskan',
      minutesExcerpt: mjpauMap['minutesExcerpt'] ?? '',
      remarksConditions: mjpauMap['remarksConditions'],
      sourceMinutesLink: mjpauMap['sourceMinutesLink'] ?? 'https://orbit.oum.edu.my/minutes/mjpau_09_2026.pdf',
      recordedBy: mjpauMap['recordedBy'] ?? '',
      recordedTimestamp: mjpauMap['recordedTimestamp'] ?? '',
      verifiedBy: mjpauMap['verifiedBy'],
    );
  }

  static OperationalHandoff deserializeOperationalHandoffForTesting(Map<String, dynamic> handoffMap, GovernanceCase c) =>
      _deserializeOperationalHandoff(handoffMap, c);

  static OperationalHandoff _deserializeOperationalHandoff(Map<String, dynamic> handoffMap, GovernanceCase c) {
    final tasksRaw = handoffMap['tasks'] as List<dynamic>?;
    final tasks = tasksRaw != null
        ? tasksRaw.map((tMap) {
            final tm = tMap as Map<String, dynamic>;
            return HandoffTask(
              id: tm['id'] ?? '',
              title: tm['title'] ?? '',
              assignee: tm['assignee'] ?? '',
              targetSla: tm['targetSla'] ?? '',
              isCompleted: tm['isCompleted'] as bool? ?? false,
              completedAt: tm['completedAt'],
              notes: tm['notes'],
              dependsOnTaskIds: (tm['dependsOnTaskIds'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [],
              evidenceReference: tm['evidenceReference'] as String?,
              evidenceUrl: tm['evidenceUrl'] as String?,
              evidenceCapturedAt: tm['evidenceCapturedAt'] as String?,
              evidenceCapturedBy: tm['evidenceCapturedBy'] as String?,
            );
          }).toList()
        : <HandoffTask>[];

    return OperationalHandoff(
      id: handoffMap['id'] ?? '',
      caseId: handoffMap['caseId'] ?? c.id,
      candidateName: handoffMap['candidateName'] ?? c.candidateName,
      candidateId: handoffMap['candidateId'] ?? c.candidateId,
      applicationType: handoffMap['applicationType'] ?? c.applicationType,
      approvalDate: handoffMap['approvalDate'] ?? '',
      pgcCycle: handoffMap['pgcCycle'] ?? 'PGC Cycle 09/2026',
      mjpauCycle: handoffMap['mjpauCycle'],
      finalGovernanceStatus: handoffMap['finalGovernanceStatus'] ?? '',
      primaryOwner: handoffMap['primaryOwner'] ?? '',
      backupOwner: handoffMap['backupOwner'] ?? '',
      operationalTeam: handoffMap['operationalTeam'] ?? '',
      nextRequiredAction: handoffMap['nextRequiredAction'] ?? '',
      handoffDate: handoffMap['handoffDate'] ?? '',
      executionStatus: handoffMap['executionStatus'] ?? 'Awaiting Execution',
      tasks: tasks,
      minutesReference: handoffMap['minutesReference'],
      decisionMethod: handoffMap['decisionMethod'] ?? 'Meeting',
      conditionFulfilledDate: handoffMap['conditionFulfilledDate'] as String?,
      conditionFulfilledBy: handoffMap['conditionFulfilledBy'] as String?,
      releasedBy: handoffMap['releasedBy'] as String?,
      releasedAt: handoffMap['releasedAt'] as String?,
      sessionScheduling: handoffMap['sessionScheduling'] != null
          ? SessionSchedulingState.fromJson(handoffMap['sessionScheduling'] as Map<String, dynamic>)
          : null,
      isStaffCandidate: handoffMap['isStaffCandidate'] as bool? ?? false,
      panelTracking: handoffMap['panelTracking'] != null
          ? PanelExecutionTracking.fromJson(handoffMap['panelTracking'] as Map<String, dynamic>)
          : null,
      sessionLogistics: handoffMap['sessionLogistics'] != null
          ? SessionLogisticsRecord.fromJson(handoffMap['sessionLogistics'] as Map<String, dynamic>)
          : null,
    );
  }

  static List<PgcReopenAuditRecord> _deserializeReopenAudit(List<dynamic> auditRaw) {
    return auditRaw.map((aMap) {
      final am = aMap as Map<String, dynamic>;
      return PgcReopenAuditRecord(
        reopenedBy: am['reopenedBy'] ?? '',
        reopenedTimestamp: am['reopenedTimestamp'] ?? '',
        reopenReason: am['reopenReason'] ?? '',
        previousDecision: am['previousDecision'] ?? '',
        previousDecisionNotes: am['previousDecisionNotes'],
        previousAmendments: am['previousAmendments'],
        previousDecisionMethod: am['previousDecisionMethod'],
      );
    }).toList();
  }

  static GovernanceCase? _deserializeStandaloneDynamicCase(String id, Map<String, dynamic> saved) {
    try {
      final stageIdx = saved['stage'] as int? ?? GovernanceStage.readyForPgc.index;
      final stage = stageIdx < GovernanceStage.values.length
          ? GovernanceStage.values[stageIdx]
          : GovernanceStage.readyForPgc;
      final dummyPaper = CommitteePaper(
        caseId: id,
        candidateName: saved['candidateName'] as String? ?? '',
        candidateId: saved['candidateId'] as String? ?? '',
        programme: saved['programme'] as String? ?? '',
        faculty: saved['faculty'] as String? ?? '',
        applicationType: saved['applicationType'] as String? ?? 'PGR12-1',
        paperTitle: saved['paperTitle'] as String? ??
            'Kertas Cadangan Pelantikan Panel Penilai',
        approvedResearchTitle: saved['approvedResearchTitle'] as String? ?? '',
        academicJustification: saved['academicJustification'] as String? ?? '',
        facultyRecommendation: saved['facultyRecommendation'] as String? ?? '',
        administrativeVerification:
            saved['administrativeVerification'] as String? ?? '',
        governanceRemarks: saved['governanceRemarks'] as String? ?? '',
        version: saved['paperVersion'] as String? ?? 'V01',
        status: saved['paperStatus'] as String? ?? 'Draft',
        generatedDate: '',
      );

      final baseline = GovernanceCase(
        id: id,
        candidateId: saved['candidateId'] as String? ?? '',
        candidateName: saved['candidateName'] as String? ?? '',
        programme: saved['programme'] as String? ?? '',
        faculty: saved['faculty'] as String? ?? '',
        applicationType: saved['applicationType'] as String? ?? 'PGR12-1',
        orbitCaseRef: saved['orbitCaseRef'] as String? ?? '',
        submissionDate: saved['submissionDate'] as String? ?? 'Today',
        stage: stage,
        verificationStatus:
            saved['verificationStatus'] as String? ?? '100% Verified in M02',
        currentOwner:
            saved['currentOwner'] as String? ?? 'Prototype Manager / OUMGC',
        backupOwner: saved['backupOwner'] as String? ?? 'Prototype Staff B',
        team: saved['team'] as String? ?? 'OUMGC Academic Governance',
        managerOversight: saved['managerOversight'] as String? ??
            'Prototype Manager (OUMGC)',
        ageDays: saved['ageDays'] as int? ?? 1,
        readiness: saved['readiness'] as String? ?? 'Ready for Staging',
        waitingWith: saved['waitingWith'] as String?,
        proposedCycleCode: saved['proposedCycleCode'] as String?,
        assignedCycleCode: saved['assignedCycleCode'] as String?,
        paper: dummyPaper,
      );

      return _deserializeCase(baseline, saved);
    } catch (e) {
      debugPrint('Error deserializing standalone dynamic case $id: $e');
      return null;
    }
  }

  static GovernanceCase _deserializeCase(GovernanceCase c, Map<String, dynamic> saved) {
    // Negative test case fixture MUST strictly maintain its canonical unverified / incomplete state
    if (c.id == 'GOV-PRE-007') {
      return c;
    }

    final stageIndex = saved['stage'] as int?;
    GovernanceStage stage = stageIndex != null && stageIndex < GovernanceStage.values.length
        ? GovernanceStage.values[stageIndex]
        : c.stage;

    final snapMap = saved['pgcDecisionSnapshot'] as Map<String, dynamic>?;
    final pgcSnap = snapMap != null ? _deserializeDecisionSnapshot(snapMap) : c.pgcDecisionSnapshot;

    final mjpauSnapMap = saved['mjpauDecisionSnapshot'] as Map<String, dynamic>?;
    final mjpauSnap = mjpauSnapMap != null ? _deserializeMjpauDecisionSnapshot(mjpauSnapMap) : c.mjpauDecisionSnapshot;

    final mjpauMap = saved['mjpauMinutesRecord'] as Map<String, dynamic>?;
    final mjpauRecord = mjpauMap != null ? _deserializeMjpauMinutes(mjpauMap) : c.mjpauMinutesRecord;

    final historyRaw = saved['paperVersionHistory'] as List<dynamic>?;
    final versionHistory = historyRaw != null
        ? historyRaw.map((vMap) {
            final vm = vMap as Map<String, dynamic>;
            return PaperVersionSnapshot(
              version: vm['version'] ?? 'V01',
              generatedDate: vm['generatedDate'] ?? '',
              finalisedDate: vm['finalisedDate'] ?? '',
              finalisedBy: vm['finalisedBy'] ?? '',
              summaryChanges: vm['summaryChanges'] ?? '',
              contentSummary: vm['contentSummary'] ?? '',
              supersededBy: vm['supersededBy'],
            );
          }).toList()
        : c.paper.versionHistory;

    final handoffMap = saved['operationalHandoff'] as Map<String, dynamic>?;
    final handoff = handoffMap != null ? _deserializeOperationalHandoff(handoffMap, c) : c.operationalHandoff;

    final sessionSchedMap = saved['sessionScheduling'] as Map<String, dynamic>?;
    final sessionSched = sessionSchedMap != null ? SessionSchedulingState.fromJson(sessionSchedMap) : c.sessionScheduling;
    final isStaff = saved['isStaffCandidate'] as bool? ?? c.isStaffCandidate;

    final panelTrackingMap = saved['panelTracking'] as Map<String, dynamic>?;
    final panelTracking = panelTrackingMap != null
        ? PanelExecutionTracking.fromJson(panelTrackingMap)
        : (handoff?.panelTracking ?? c.effectivePanelTracking);

    final auditRaw = saved['reopenAuditHistory'] as List<dynamic>?;
    final reopenAudit = auditRaw != null ? _deserializeReopenAudit(auditRaw) : c.reopenAuditHistory;

    final paperVer = saved['paperVersion'] as String? ?? c.paper.version;
    final paperLocked = saved['paperIsLocked'] as bool? ?? c.paper.isLocked;
    final paperStatus = saved['paperStatus'] as String? ?? c.paper.status;
    final paperFinalisedDate = saved['paperFinalisedDate'] as String? ?? c.paper.finalisedDate;
    final paperFinalisedBy = saved['paperFinalisedBy'] as String? ?? c.paper.finalisedBy;

    final supervisorsRaw = saved['supervisors'] as List<dynamic>?;
    final supervisors = supervisorsRaw != null
        ? supervisorsRaw.map((sMap) {
            final sm = sMap as Map<String, dynamic>;
            return AcademicSupervisor(
              name: sm['name'] ?? '',
              role: sm['role'] ?? '',
              faculty: sm['faculty'] ?? '',
              affiliation: sm['affiliation'] ?? 'Internal OUM',
              institutionName: sm['institutionName'] ?? 'Open University Malaysia',
              email: sm['email'] ?? '',
              qualification: sm['qualification'] ?? '',
              expertise: sm['expertise'] ?? '',
              expertiseKeywords: (sm['expertiseKeywords'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [],
              mainSupervisionCount: sm['mainSupervisionCount'] ?? 0,
              coSupervisionCount: sm['coSupervisionCount'] ?? 0,
              capacityStatus: sm['capacityStatus'] ?? '',
              coiStatus: sm['coiStatus'] ?? '',
              isExternal: sm['isExternal'] as bool?,
              cvVersion: sm['cvVersion'] ?? 'CV V01',
              cvUrl: sm['cvUrl'] ?? '',
              cvVerificationStatus: sm['cvVerificationStatus'] ?? 'CV Verified',
              appointmentSource: sm['appointmentSource'] ?? 'CADANGAN ASAL CALON',
            );
          }).toList()
        : c.paper.supervisors;

    final origSupervisorsRaw = saved['originalSupervisors'] as List<dynamic>?;
    final origSupervisors = origSupervisorsRaw != null
        ? origSupervisorsRaw.map((sMap) {
            final sm = sMap as Map<String, dynamic>;
            return AcademicSupervisor(
              name: sm['name'] ?? '',
              role: sm['role'] ?? '',
              faculty: sm['faculty'] ?? '',
              affiliation: sm['affiliation'] ?? 'Internal OUM',
              institutionName: sm['institutionName'] ?? 'Open University Malaysia',
              email: sm['email'] ?? '',
              qualification: sm['qualification'] ?? '',
              expertise: sm['expertise'] ?? '',
              expertiseKeywords: (sm['expertiseKeywords'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [],
              mainSupervisionCount: sm['mainSupervisionCount'] ?? 0,
              coSupervisionCount: sm['coSupervisionCount'] ?? 0,
              capacityStatus: sm['capacityStatus'] ?? '',
              coiStatus: sm['coiStatus'] ?? '',
              isExternal: sm['isExternal'] as bool?,
              cvVersion: sm['cvVersion'] ?? 'CV V01',
              cvUrl: sm['cvUrl'] ?? '',
              cvVerificationStatus: sm['cvVerificationStatus'] ?? 'CV Verified',
              appointmentSource: sm['appointmentSource'] ?? 'CADANGAN ASAL CALON',
            );
          }).toList()
        : c.paper.originalSupervisors;

    final poolRaw = saved['assessorProposalPool'] as List<dynamic>?;
    final rawAssessorProposalPool = poolRaw != null
        ? poolRaw.map((eMap) => _deserializeExaminerNominee(eMap as Map<String, dynamic>)).toList()
        : c.paper.assessorProposalPool;

    final examinersRaw = saved['examinerNominees'] as List<dynamic>?;
    final rawExaminerNominees = examinersRaw != null
        ? examinersRaw.map((eMap) => _deserializeExaminerNominee(eMap as Map<String, dynamic>)).toList()
        : c.paper.examinerNominees;

    final pgcDecisionStatus = saved['pgcDecisionStatus'] as String? ?? c.pgcDecisionStatus;

    // Canonical Gate: Before PGC committee has deliberated and recorded a formal decision,
    // all proposed external assessor nominees must strictly retain status 'DICADANGKAN OLEH PENYELIA'.
    final isPrePgcDeliberation = pgcSnap == null &&
        (pgcDecisionStatus == 'Menunggu Keputusan' ||
            pgcDecisionStatus == 'Menunggu Deliberasi' ||
            stage == GovernanceStage.readyForPgc ||
            stage == GovernanceStage.pgcScheduled);

    final assessorProposalPool = isPrePgcDeliberation
        ? rawAssessorProposalPool
            .map((n) => n.nominationStatus == 'DIPERAKUKAN PGC'
                ? n.copyWith(nominationStatus: 'DICADANGKAN OLEH PENYELIA')
                : n)
            .toList()
        : rawAssessorProposalPool;

    final examinerNominees = isPrePgcDeliberation
        ? rawExaminerNominees
            .map((n) => (n.isExternal && n.nominationStatus == 'DIPERAKUKAN PGC')
                ? n.copyWith(nominationStatus: 'DICADANGKAN OLEH PENYELIA')
                : n)
            .toList()
        : rawExaminerNominees;

    final pgcAdditionJustification = saved['pgcAdditionJustification'] as String? ?? c.paper.pgcAdditionJustification;
    final researchAbstract = saved['researchAbstract'] as String? ?? c.paper.researchAbstract;
    final prevSupRole = saved['previousSupervisorRole'] as String? ?? c.previousSupervisorRole ?? c.paper.previousSupervisorRole;
    final crMap = saved['circularResolution'] as Map<String, dynamic>?;
    final paperPublicationState = saved['paperPublicationState'] as String? ?? c.paper.publicationState;
    final circularResolution = crMap != null
        ? _deserializeCircularResolution(crMap)
        : ((saved.containsKey('circularResolution') || paperPublicationState == 'Draft')
            ? null
            : c.circularResolution);

    final isLegacy = _isHistoricalLegacyCase(c, saved);

    final pdMap = saved['pdEndorsement'] as Map<String, dynamic>?;
    final pdEndorsement = isLegacy
        ? null
        : (pdMap != null ? _deserializePdEndorsement(pdMap) : c.pdEndorsement);

    final oumgcMap = saved['oumgcVerification'] as Map<String, dynamic>?;
    final oumgcVerification = isLegacy
        ? null
        : (oumgcMap != null ? _deserializeOumgcVerification(oumgcMap) : c.oumgcVerification);

    final assignedPd = saved['assignedProgramDirector'] as String? ?? c.assignedProgramDirector;
    final isPdConflicted = saved['isPdConflicted'] as bool? ?? c.isPdConflicted;
    final pdConflictReason = saved['pdConflictReason'] as String? ?? c.pdConflictReason;
    final supervisorEndorsementStatus = saved['supervisorEndorsementStatus'] as String? ?? c.supervisorEndorsementStatus;
    final supervisorEndorsedAt = saved['supervisorEndorsedAt'] as String? ?? c.supervisorEndorsedAt;
    final supervisorEndorsedBy = saved['supervisorEndorsedBy'] as String? ?? c.supervisorEndorsedBy;
    final isMigrated = isLegacy || (saved['isLegacyMigrated'] as bool? ?? c.isLegacyMigrated);
    final migrationSource = isLegacy
        ? (saved['legacyMigrationSource'] as String? ?? c.legacyMigrationSource ?? 'Legacy PGC Historical Migration')
        : (saved['legacyMigrationSource'] as String? ?? c.legacyMigrationSource);

    final isEndorsed = pdEndorsement != null && pdEndorsement.isEndorsed;
    final isVerified = oumgcVerification != null && oumgcVerification.isReadyForPgc;
    final isReadyForStaging = (isEndorsed && isVerified) || isLegacy;

    final sanitizedCircular = isReadyForStaging ? circularResolution : null;
    final sanitizedPubState = !isReadyForStaging &&
            (paperPublicationState == 'Circular Resolution Open' ||
                paperPublicationState == 'Published for PGC Pre-Read' ||
                paperPublicationState == 'Circulated')
        ? 'Draft'
        : paperPublicationState;

    String? assignedCycle = saved.containsKey('assignedCycleCode')
        ? (saved['assignedCycleCode'] as String?)
        : c.assignedCycleCode;

    String? proposedCycle = saved.containsKey('proposedCycleCode')
        ? (saved['proposedCycleCode'] as String?)
        : c.proposedCycleCode;

    // Generic Lifecycle Invariant Guard:
    // BEFORE MJPAU DOCKETING (stage == readyForMjpau):
    // assignedCycleCode must be the originating PGC cycle or null (NEVER an MJPAU cycle).
    // proposedCycleCode is the target MJPAU cycle.
    if (stage == GovernanceStage.readyForMjpau) {
      if (assignedCycle != null && assignedCycle.toUpperCase().contains('MJPAU')) {
        assignedCycle = deriveOriginatingPgcCycle(
          initialCase: c,
          saved: saved,
          pgcSnap: pgcSnap,
          assignedCycle: null,
        );
      }
      proposedCycle = deriveTargetMjpauCycle(
        initialCase: c,
        saved: saved,
        proposedCycle: proposedCycle,
        stage: stage,
      ) ?? proposedCycle;
    }

    String? pgcMeetingRef = saved['pgcMeetingRef'] as String? ?? c.pgcMeetingRef;
    if (pgcMeetingRef == null) {
      final pgcCycle = deriveOriginatingPgcCycle(initialCase: c, saved: saved, pgcSnap: pgcSnap, assignedCycle: assignedCycle);
      if (pgcCycle != null) {
        pgcMeetingRef = GovernanceMeetingHelper.formatMeetingNumber(pgcCycle);
      }
    }

    String? mjpauMeetingRef = saved['mjpauMeetingRef'] as String? ?? c.mjpauMeetingRef;
    if (mjpauMeetingRef == null) {
      final mjpCycle = deriveTargetMjpauCycle(initialCase: c, saved: saved, mjpauSnap: mjpauSnap, mjpauRecord: mjpauRecord, assignedCycle: assignedCycle, proposedCycle: proposedCycle, stage: stage);
      if (mjpCycle != null) {
        mjpauMeetingRef = GovernanceMeetingHelper.formatMeetingNumber(mjpCycle);
      }
    }

    return c.copyWith(
      stage: stage,
      pgcDecisionStatus: pgcDecisionStatus,
      mjpauSubmissionStatus: saved['mjpauSubmissionStatus'] as String? ?? c.mjpauSubmissionStatus,
      readiness: saved['readiness'] as String? ?? c.readiness,
      currentOwner: saved['currentOwner'] as String? ?? c.currentOwner,
      team: saved['team'] as String? ?? c.team,
      assignedCycleCode: assignedCycle,
      clearAssignedCycleCode: assignedCycle == null,
      proposedCycleCode: proposedCycle,
      pgcMeetingRef: pgcMeetingRef,
      mjpauMeetingRef: mjpauMeetingRef,
      pgcDeliberationAmendments: saved['pgcDeliberationAmendments'] as String? ?? c.pgcDeliberationAmendments,
      pgcDecisionMethod: saved['pgcDecisionMethod'] as String? ?? c.pgcDecisionMethod,
      isAmendmentVerified: saved['isAmendmentVerified'] as bool? ?? c.isAmendmentVerified,
      amendmentVerifiedBy: saved['amendmentVerifiedBy'] as String? ?? c.amendmentVerifiedBy,
      amendmentVerifiedTimestamp: saved['amendmentVerifiedTimestamp'] as String? ?? c.amendmentVerifiedTimestamp,
      pgcDecisionSnapshot: pgcSnap,
      mjpauDecisionSnapshot: mjpauSnap,
      mjpauMinutesRecord: mjpauRecord,
      operationalHandoff: handoff?.copyWith(
        panelTracking: handoff.panelTracking ?? panelTracking,
        sessionScheduling: handoff.sessionScheduling ?? sessionSched,
      ),
      reopenAuditHistory: reopenAudit,
      candidateProposedSupervisors: origSupervisors,
      previousSupervisorRole: prevSupRole,
      circularResolution: sanitizedCircular,
      clearCircularResolution: sanitizedCircular == null,
      pdEndorsement: pdEndorsement,
      oumgcVerification: oumgcVerification,
      assignedProgramDirector: assignedPd,
      isPdConflicted: isPdConflicted,
      pdConflictReason: pdConflictReason,
      supervisorEndorsementStatus: supervisorEndorsementStatus,
      supervisorEndorsedAt: supervisorEndorsedAt,
      supervisorEndorsedBy: supervisorEndorsedBy,
      isLegacyMigrated: isMigrated,
      legacyMigrationSource: migrationSource,
      sessionScheduling: sessionSched,
      isStaffCandidate: isStaff,
      panelTracking: panelTracking,
      paper: c.paper.copyWith(
        version: paperVer,
        isLocked: paperLocked,
        status: paperStatus,
        publicationState: sanitizedPubState,
        finalisedDate: paperFinalisedDate,
        finalisedBy: paperFinalisedBy,
        versionHistory: versionHistory,
        supervisors: supervisors,
        originalSupervisors: origSupervisors,
        assessorProposalPool: assessorProposalPool,
        examinerNominees: examinerNominees,
        pgcAdditionJustification: pgcAdditionJustification,
        researchAbstract: researchAbstract,
        previousSupervisorRole: prevSupRole,
      ),
    );
  }

  /// Authoritative legacy detection helper to distinguish historical PGC cases
  /// independent of stale synthetic pdEndorsement / oumgcVerification fields in old schema data.
  /// NOTE: ID prefix alone is NEVER sufficient to classify a case as legacy.
  static bool _isHistoricalLegacyCase(GovernanceCase initialCase, Map<String, dynamic> saved) {
    final caseId = (saved['id'] as String?) ?? initialCase.id;

    // 1. Authoritative explicit registry of canonical historical legacy case IDs
    if (kAuthoritativeHistoricalLegacyCaseIds.contains(caseId) ||
        kAuthoritativeHistoricalLegacyCaseIds.contains(initialCase.id)) {
      return true;
    }

    // 2. Authoritative explicit migration metadata in initial case or saved state
    if (initialCase.isLegacyMigrated || initialCase.legacyMigrationSource != null) return true;
    if (saved['isLegacyMigrated'] == true || saved['legacyMigrationSource'] != null) return true;

    // 3. Modern circular resolution cases are NEVER historical legacy cases
    if (initialCase.circularResolution != null || saved['circularResolution'] != null) return false;

    // 4. Modern staging or pre-pgc cases are NEVER historical legacy cases
    if (caseId.startsWith('GOV-STAGE-') || caseId.startsWith('GOV-PRE-')) return false;

    // 5. Corroborating historical evidence check (e.g. historical M02 verification + historical cycle)
    // ONLY if matching the authoritative legacy case identity or initial legacy designation
    final verificationStatus = (saved['verificationStatus'] as String?) ?? initialCase.verificationStatus;
    final assignedCycle = (saved['assignedCycleCode'] as String?) ?? initialCase.assignedCycleCode;
    final hasHistoricalEvidence = (verificationStatus.contains('Verified in M02') || verificationStatus.contains('100% Verified')) &&
        (assignedCycle?.contains('PGC Cycle 09/2026') == true || assignedCycle?.contains('PGC Cycle 08/2026') == true);

    if (hasHistoricalEvidence && kAuthoritativeHistoricalLegacyCaseIds.contains(initialCase.id)) {
      return true;
    }

    // Prefix alone is NEVER sufficient to classify a record as legacy.
    return false;
  }

  /// Deterministic migration of legacy / unversioned stored governance state
  /// Refreshes obsolete structural models against canonical code while preserving user-recorded decisions.
  static GovernanceCase _migrateLegacyCase(GovernanceCase c, Map<String, dynamic> saved) {
    // Pre-PGC intake, canonical UAT staging, and candidate GOV-PGC-004/005 starting fixtures MUST always reset to canonical state during schema migration
    if (c.id.startsWith('GOV-PRE-') || c.id == 'GOV-STAGE-002' || c.id == 'GOV-PGC-004' || c.id == 'GOV-PGC-005') {
      return c;
    }

    // 1. Stage and Decision Statuses
    final stageIdx = saved['stage'] as int?;
    GovernanceStage stage = stageIdx != null && stageIdx < GovernanceStage.values.length
        ? GovernanceStage.values[stageIdx]
        : c.stage;

    // 2. Decision Snapshot
    final snapRaw = saved['pgcDecisionSnapshot'] as Map<String, dynamic>?;
    final pgcSnap = snapRaw != null ? _deserializeDecisionSnapshot(snapRaw) : null;

    final mjpauSnapRaw = saved['mjpauDecisionSnapshot'] as Map<String, dynamic>?;
    final mjpauSnap = mjpauSnapRaw != null ? _deserializeMjpauDecisionSnapshot(mjpauSnapRaw) : c.mjpauDecisionSnapshot;

    // 3. Minutes & Handoffs
    final mjpauRaw = saved['mjpauMinutesRecord'] as Map<String, dynamic>?;
    final mjpauRecord = mjpauRaw != null ? _deserializeMjpauMinutes(mjpauRaw) : c.mjpauMinutesRecord;

    final handoffRaw = saved['operationalHandoff'] as Map<String, dynamic>?;
    final handoff = handoffRaw != null ? _deserializeOperationalHandoff(handoffRaw, c) : c.operationalHandoff;

    final sessionSchedMap = saved['sessionScheduling'] as Map<String, dynamic>?;
    final sessionSched = sessionSchedMap != null ? SessionSchedulingState.fromJson(sessionSchedMap) : (handoff?.sessionScheduling ?? c.sessionScheduling);

    final panelTrackingMap = saved['panelTracking'] as Map<String, dynamic>?;
    final panelTracking = panelTrackingMap != null
        ? PanelExecutionTracking.fromJson(panelTrackingMap)
        : (handoff?.panelTracking ?? c.effectivePanelTracking);

    final reopenRaw = saved['reopenAuditHistory'] as List<dynamic>?;
    final reopenAudit = reopenRaw != null ? _deserializeReopenAudit(reopenRaw) : c.reopenAuditHistory;

    final isLegacy = _isHistoricalLegacyCase(c, saved);

    // Stale synthetic modern approval objects from older schemas are strictly discarded for historical cases
    final pdMap = saved['pdEndorsement'] as Map<String, dynamic>?;
    final pdEndorsement = isLegacy
        ? null
        : (pdMap != null ? _deserializePdEndorsement(pdMap) : c.pdEndorsement);

    final oumgcMap = saved['oumgcVerification'] as Map<String, dynamic>?;
    final oumgcVerification = isLegacy
        ? null
        : (oumgcMap != null ? _deserializeOumgcVerification(oumgcMap) : c.oumgcVerification);

    final assignedPd = saved['assignedProgramDirector'] as String? ?? c.assignedProgramDirector;
    final isPdConflicted = saved['isPdConflicted'] as bool? ?? c.isPdConflicted;
    final pdConflictReason = saved['pdConflictReason'] as String? ?? c.pdConflictReason;
    final supervisorEndorsementStatus = saved['supervisorEndorsementStatus'] as String? ?? c.supervisorEndorsementStatus;
    final supervisorEndorsedAt = saved['supervisorEndorsedAt'] as String? ?? c.supervisorEndorsedAt;
    final supervisorEndorsedBy = saved['supervisorEndorsedBy'] as String? ?? c.supervisorEndorsedBy;
    final isMigrated = isLegacy || (saved['isLegacyMigrated'] as bool? ?? c.isLegacyMigrated);
    final migrationSource = isLegacy
        ? (saved['legacyMigrationSource'] as String? ?? c.legacyMigrationSource ?? 'Legacy PGC Historical Migration')
        : (saved['legacyMigrationSource'] as String? ?? c.legacyMigrationSource);

    // 4. Preserve user-added Co-Supervisor if PGC deliberation added one
    final savedSupRaw = saved['supervisors'] as List<dynamic>?;
    final pgcAddedFromSaved = savedSupRaw
        ?.map((sMap) {
          final s = sMap as Map<String, dynamic>;
          return AcademicSupervisor(
            name: s['name'] ?? '',
            role: s['role'] ?? 'PENYELIA BERSAMA',
            faculty: s['faculty'] ?? '',
            affiliation: s['affiliation'] ?? 'Internal OUM',
            institutionName: s['institutionName'] ?? 'Open University Malaysia',
            email: s['email'] ?? '',
            qualification: s['qualification'] ?? '',
            expertise: s['expertise'] ?? '',
            mainSupervisionCount: s['mainSupervisionCount'] ?? 0,
            coSupervisionCount: s['coSupervisionCount'] ?? 0,
            appointmentSource: s['appointmentSource'] ?? 'PENAMBAHAN PGC',
          );
        })
        .where((s) => s.appointmentSource == 'PENAMBAHAN PGC')
        .firstOrNull;

    final pgcAdditionJustification = saved['pgcAdditionJustification'] as String? ?? c.paper.pgcAdditionJustification;

    List<AcademicSupervisor> supervisors = List.from(c.paper.supervisors);
    List<AcademicSupervisor>? origSupervisors = c.paper.originalSupervisors == null ? null : List.from(c.paper.originalSupervisors!);

    if (pgcAddedFromSaved != null && !supervisors.any((s) => s.name == pgcAddedFromSaved.name)) {
      origSupervisors ??= List.from(supervisors);
      supervisors.add(pgcAddedFromSaved);
    }

    // 5. Preserve PGC selected recommendation for Proposal Defence external assessor if user picked one
    List<ExaminerNominee> assessorPool = List.from(c.paper.assessorProposalPool);
    final savedPoolRaw = saved['assessorProposalPool'] as List<dynamic>?;
    if (savedPoolRaw != null && savedPoolRaw.isNotEmpty) {
      final dynamic recommendedName = savedPoolRaw.firstWhere(
        (e) => e is Map<String, dynamic> && (e['appointmentSource'] == 'CADANGAN PGC' || e['nominationStatus'] == 'DICADANGKAN OLEH PGC'),
        orElse: () => null,
      );
      if (recommendedName != null) {
        final recMap = recommendedName as Map<String, dynamic>;
        assessorPool = assessorPool.map((nominee) {
          if (nominee.name == recMap['name']) {
            return nominee.copyWith(
              appointmentSource: 'CADANGAN PGC',
              nominationStatus: 'DICADANGKAN OLEH PGC',
              isReplacedByPgc: true,
            );
          }
          return nominee;
        }).toList();
      }
    }

    // 5b. Preserve PGC examiner replacements if user replaced examiners
    List<ExaminerNominee> examinerNominees = List.from(c.paper.examinerNominees);
    final savedExaminersRaw = saved['examinerNominees'] as List<dynamic>?;
    if (savedExaminersRaw != null && savedExaminersRaw.isNotEmpty) {
      examinerNominees = examinerNominees.map((canon) {
        final savedMatch = savedExaminersRaw.firstWhere(
          (e) => (e as Map<String, dynamic>)['name'] == canon.name,
          orElse: () => null,
        );
        if (savedMatch != null) {
          final sMap = savedMatch as Map<String, dynamic>;
          if (sMap['isReplacedByPgc'] == true) {
            return _deserializeExaminerNominee(sMap);
          }
        }
        return canon;
      }).toList();
    }

    // 6. Paper locking and version metadata
    final paperVer = saved['paperVersion'] as String? ?? c.paper.version;
    bool paperLocked = saved['paperIsLocked'] as bool? ?? c.paper.isLocked;
    String paperStatus = saved['paperStatus'] as String? ?? c.paper.status;
    final paperFinalisedDate = saved['paperFinalisedDate'] as String? ?? c.paper.finalisedDate;
    final paperFinalisedBy = saved['paperFinalisedBy'] as String? ?? c.paper.finalisedBy;

    final versionHistoryRaw = saved['paperVersionHistory'] as List<dynamic>?;
    final versionHistory = versionHistoryRaw != null
        ? versionHistoryRaw.map((vMap) {
            final v = vMap as Map<String, dynamic>;
            return PaperVersionSnapshot(
              version: v['version'] ?? 'V01',
              generatedDate: v['generatedDate'] ?? '',
              finalisedDate: v['finalisedDate'] ?? '',
              finalisedBy: v['finalisedBy'] ?? '',
              summaryChanges: v['summaryChanges'] ?? '',
              contentSummary: v['contentSummary'] ?? '',
              supersededBy: v['supersededBy'],
            );
          }).toList()
        : c.paper.versionHistory;

    final crMap = saved['circularResolution'] as Map<String, dynamic>?;
    final paperPublicationState = saved['paperPublicationState'] as String? ?? c.paper.publicationState;
    final circularResolution = crMap != null
        ? _deserializeCircularResolution(crMap)
        : ((saved.containsKey('circularResolution') || paperPublicationState == 'Draft')
            ? null
            : c.circularResolution);

    final isEndorsed = pdEndorsement != null && pdEndorsement.isEndorsed;
    final isVerified = oumgcVerification != null && oumgcVerification.isReadyForPgc;
    final isReadyForStaging = (isEndorsed && isVerified) || isLegacy;

    final sanitizedCircular = isReadyForStaging ? circularResolution : null;
    final sanitizedPubState = !isReadyForStaging &&
            (paperPublicationState == 'Circular Resolution Open' ||
                paperPublicationState == 'Published for PGC Pre-Read' ||
                paperPublicationState == 'Circulated')
        ? 'Draft'
        : paperPublicationState;

    String? assignedCycle = saved['assignedCycleCode'] as String? ?? c.assignedCycleCode;
    String? proposedCycle = saved['proposedCycleCode'] as String? ?? c.proposedCycleCode;

    // Authoritative Composite Downstream MJPAU Evidence Test:
    final mjpauSubStatus = (saved['mjpauSubmissionStatus'] as String?) ?? c.mjpauSubmissionStatus;
    final paperStatusVal = (saved['paperStatus'] as String?) ?? c.paper.status;

    final bool hasExplicitMjpauArtifacts = mjpauRecord != null ||
        handoff != null ||
        mjpauSnap != null;

    final bool hasExplicitMjpauDocketEvidence = mjpauSubStatus.contains('Submitted') ||
        mjpauSubStatus.contains('In Agenda') ||
        mjpauSubStatus.contains('Selected') ||
        mjpauSubStatus.contains('Decision Recorded') ||
        mjpauSubStatus.contains('Minutes Confirmed') ||
        mjpauSubStatus.contains('Diluluskan') ||
        paperStatusVal == 'Submitted' ||
        paperStatusVal == 'In Agenda' ||
        paperStatusVal == 'Approved by MJPAU';

    final bool isLegitimateDownstreamMjpau = hasExplicitMjpauArtifacts ||
        (hasExplicitMjpauDocketEvidence &&
         (stage == GovernanceStage.mjpauScheduled ||
          stage == GovernanceStage.mjpauDecisionPending ||
          stage == GovernanceStage.mjpauApprovedAwaitingExecution));

    // 7. Decision reconciliation & Canonical Provenance Verification:
    // A. Check if user recorded a legitimate decision in saved state:
    final savedPgcStatus = saved['pgcDecisionStatus'] as String?;
    final bool hasUserRecordedDecision = (pgcSnap != null) ||
        (savedPgcStatus != null &&
         savedPgcStatus.trim().isNotEmpty &&
         savedPgcStatus != 'Pending Deliberation' &&
         savedPgcStatus != 'Pending');

    String pgcDecisionStatus;
    PgcDecisionSnapshot? finalPgcSnap;

    if (hasUserRecordedDecision) {
      // Preserve the legitimate user-recorded governance decision
      pgcDecisionStatus = savedPgcStatus ?? (pgcSnap != null ? (pgcSnap.isApproved ? 'Diperakukan' : 'Tidak Diperakukan') : c.pgcDecisionStatus);
      finalPgcSnap = pgcSnap ?? c.pgcDecisionSnapshot;
    } else {
      // Case has NO user-recorded contrary decision.
      // Determine whether the canonical fixture independently supports the intended Diperakukan state.
      final bool canonicalSupportsDiperakukan = (c.stage == GovernanceStage.readyForMjpau &&
          c.pgcDecisionSnapshot != null &&
          c.pgcDecisionSnapshot!.isApproved &&
          c.pgcDecisionStatus == 'Diperakukan');

      if (canonicalSupportsDiperakukan && !isLegitimateDownstreamMjpau) {
        // Migration restores that canonical fixture state
        pgcDecisionStatus = c.pgcDecisionStatus;
        finalPgcSnap = c.pgcDecisionSnapshot;
        stage = GovernanceStage.readyForMjpau;
        paperStatus = c.paper.status;
        paperLocked = c.paper.isLocked;
      } else {
        // Preserve the persisted pending / staged governance fact without fabricating a decision
        pgcDecisionStatus = savedPgcStatus ?? c.pgcDecisionStatus;
        finalPgcSnap = c.pgcDecisionSnapshot;
      }
    }

    // Check if case is approved for PGC
    final bool isApprovedPgc = (pgcDecisionStatus.toLowerCase().contains('diperakukan') &&
            !pgcDecisionStatus.toLowerCase().contains('tidak') &&
            !pgcDecisionStatus.toLowerCase().contains('pindaan')) ||
        (finalPgcSnap != null && finalPgcSnap.isApproved && !finalPgcSnap.isConditional);

    if (isApprovedPgc && !isLegitimateDownstreamMjpau) {
      stage = GovernanceStage.readyForMjpau;
    }

    // 8. Lifecycle Invariant Normalization
    if (stage == GovernanceStage.readyForMjpau) {
      // BEFORE MJPAU DOCKETING:
      // assignedCycleCode must be the originating PGC cycle or null (NEVER an MJPAU cycle).
      // proposedCycleCode is the target MJPAU cycle.
      assignedCycle = deriveOriginatingPgcCycle(
        initialCase: c,
        saved: saved,
        pgcSnap: finalPgcSnap,
        assignedCycle: assignedCycle != null && !assignedCycle.toUpperCase().contains('MJPAU') ? assignedCycle : null,
      );
      proposedCycle = deriveTargetMjpauCycle(
        initialCase: c,
        saved: saved,
        proposedCycle: proposedCycle,
        stage: stage,
      ) ?? proposedCycle;
    } else if (isLegitimateDownstreamMjpau) {
      // AFTER MJPAU DOCKETING:
      assignedCycle = deriveTargetMjpauCycle(
        initialCase: c,
        saved: saved,
        mjpauSnap: mjpauSnap,
        mjpauRecord: mjpauRecord,
        assignedCycle: assignedCycle,
        stage: stage,
      ) ?? assignedCycle;
    }

    // Derive meeting references from authoritative cycles
    String? pgcMeetingRef = saved['pgcMeetingRef'] as String? ?? c.pgcMeetingRef;
    if (pgcMeetingRef == null) {
      final pgcCycle = deriveOriginatingPgcCycle(initialCase: c, saved: saved, pgcSnap: finalPgcSnap, assignedCycle: assignedCycle);
      if (pgcCycle != null) {
        pgcMeetingRef = GovernanceMeetingHelper.formatMeetingNumber(pgcCycle);
      }
    }

    String? mjpauMeetingRef = saved['mjpauMeetingRef'] as String? ?? c.mjpauMeetingRef;
    if (mjpauMeetingRef == null) {
      final mjpCycle = deriveTargetMjpauCycle(initialCase: c, saved: saved, mjpauSnap: mjpauSnap, mjpauRecord: mjpauRecord, assignedCycle: assignedCycle, proposedCycle: proposedCycle, stage: stage);
      if (mjpCycle != null) {
        mjpauMeetingRef = GovernanceMeetingHelper.formatMeetingNumber(mjpCycle);
      }
    }

    return c.copyWith(
      stage: stage,
      pgcDecisionStatus: pgcDecisionStatus,
      mjpauSubmissionStatus: saved['mjpauSubmissionStatus'] as String? ?? c.mjpauSubmissionStatus,
      readiness: saved['readiness'] as String? ?? c.readiness,
      assignedCycleCode: assignedCycle,
      clearAssignedCycleCode: assignedCycle == null,
      proposedCycleCode: proposedCycle,
      pgcMeetingRef: pgcMeetingRef,
      mjpauMeetingRef: mjpauMeetingRef,
      pgcDeliberationAmendments: saved['pgcDeliberationAmendments'] as String? ?? c.pgcDeliberationAmendments,
      pgcDecisionMethod: saved['pgcDecisionMethod'] as String? ?? c.pgcDecisionMethod,
      isAmendmentVerified: saved['isAmendmentVerified'] as bool? ?? c.isAmendmentVerified,
      amendmentVerifiedBy: saved['amendmentVerifiedBy'] as String? ?? c.amendmentVerifiedBy,
      amendmentVerifiedTimestamp: saved['amendmentVerifiedTimestamp'] as String? ?? c.amendmentVerifiedTimestamp,
      pgcDecisionSnapshot: finalPgcSnap,
      mjpauDecisionSnapshot: mjpauSnap,
      mjpauMinutesRecord: mjpauRecord,
      operationalHandoff: handoff?.copyWith(
        panelTracking: handoff.panelTracking ?? panelTracking,
        sessionScheduling: handoff.sessionScheduling ?? sessionSched,
      ),
      reopenAuditHistory: reopenAudit,
      candidateProposedSupervisors: origSupervisors,
      previousSupervisorRole: c.previousSupervisorRole ?? c.paper.previousSupervisorRole,
      circularResolution: sanitizedCircular,
      clearCircularResolution: sanitizedCircular == null,
      pdEndorsement: pdEndorsement,
      oumgcVerification: oumgcVerification,
      assignedProgramDirector: assignedPd,
      isPdConflicted: isPdConflicted,
      pdConflictReason: pdConflictReason,
      supervisorEndorsementStatus: supervisorEndorsementStatus,
      supervisorEndorsedAt: supervisorEndorsedAt,
      supervisorEndorsedBy: supervisorEndorsedBy,
      isNewTitle: saved['isNewTitle'] as bool? ?? c.isNewTitle,
      isTitleAmendment: saved['isTitleAmendment'] as bool? ?? c.isTitleAmendment,
      isLegacyMigrated: isMigrated,
      legacyMigrationSource: migrationSource,
      sessionScheduling: handoff?.sessionScheduling ?? sessionSched,
      panelTracking: panelTracking,
      paper: c.paper.copyWith(
        version: paperVer,
        isLocked: paperLocked,
        status: paperStatus,
        publicationState: sanitizedPubState,
        finalisedDate: paperFinalisedDate,
        finalisedBy: paperFinalisedBy,
        versionHistory: versionHistory,
        supervisors: supervisors,
        originalSupervisors: origSupervisors,
        assessorProposalPool: assessorPool,
        examinerNominees: examinerNominees,
        pgcAdditionJustification: pgcAdditionJustification,
        previousSupervisorRole: c.paper.previousSupervisorRole,
      ),
    );
  }

  List<GovernanceCase> getCases() {
    _ensureStorageListener();
    if (_persistedCases != null) {
      return _persistedCases!;
    }
    final initialCases = _getInitialCases();
    final storedVersion = int.tryParse(SharedStorageService.getString(kGovStorageSchemaVersionKey) ?? '') ?? 0;
    final jsonStr = SharedStorageService.getString(kGovStorageCasesKey);

    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final map = jsonDecode(jsonStr) as Map<String, dynamic>;
        bool needsRepersist = storedVersion < kGovStorageSchemaVersion;

        final cases = <GovernanceCase>[];
        for (final c in initialCases) {
          final saved = map[c.id];
          if (saved != null && saved is Map<String, dynamic>) {
            if (saved['isDeleted'] == true) {
              continue;
            }
            if (storedVersion < kGovStorageSchemaVersion) {
              cases.add(_migrateLegacyCase(c, saved));
            } else {
              cases.add(_deserializeCase(c, saved));
            }
          } else {
            cases.add(c);
          }
        }

        // Deserialize standalone dynamic cases (e.g. dynamically synced applications)
        final initialIds = initialCases.map((c) => c.id).toSet();
        for (final entry in map.entries) {
          if (!initialIds.contains(entry.key)) {
            final saved = entry.value;
            if (saved is Map<String, dynamic> && saved['isDeleted'] != true) {
              final standaloneCase = _deserializeStandaloneDynamicCase(entry.key, saved);
              if (standaloneCase != null) {
                cases.add(standaloneCase);
              }
            }
          }
        }

        // Idempotently ensure clean state across legacy and modern cases
        for (int i = 0; i < cases.length; i++) {
          final c = cases[i];
          if (c.isGrandfatheredLegacyCase || kAuthoritativeHistoricalLegacyCaseIds.contains(c.id)) {
            if (c.pdEndorsement != null || c.oumgcVerification != null || !c.isLegacyMigrated) {
              cases[i] = c.copyWith(
                pdEndorsement: null,
                oumgcVerification: null,
                isLegacyMigrated: true,
                legacyMigrationSource: c.legacyMigrationSource ?? 'Legacy PGC Historical Migration',
              );
              needsRepersist = true;
            }
          } else if (!c.isReadyForPgcStaging && c.stage == GovernanceStage.readyForPgc) {
            // Unverified or unendorsed modern cases cannot have active circular resolution or published pre-read state
            if (c.circularResolution != null ||
                c.paper.publicationState == 'Circular Resolution Open' ||
                c.paper.publicationState == 'Published for PGC Pre-Read' ||
                c.paper.publicationState == 'Circulated') {
              cases[i] = c.copyWith(
                circularResolution: null,
                clearCircularResolution: true,
                clearAssignedCycleCode: true,
                paper: c.paper.copyWith(
                  publicationState: 'Draft',
                  status: c.paper.status == 'Circulated' || c.paper.status == 'Published' ? 'Draft' : c.paper.status,
                  isLocked: false,
                ),
              );
              needsRepersist = true;
            }
          }
        }

        // Hard Gate: Unverified modern cases cannot be published or circulated
        for (int i = 0; i < cases.length; i++) {
          final c = cases[i];
          if (!c.isGrandfatheredLegacyCase &&
              !kAuthoritativeHistoricalLegacyCaseIds.contains(c.id) &&
              (!c.isReadyForPgcStaging || !c.isOumgcVerified)) {
            if (c.paper.publicationState?.toLowerCase().contains('publish') == true ||
                c.paper.status == 'Published' ||
                c.paper.status == 'Circulated' ||
                c.stage == GovernanceStage.pgcScheduled) {
              cases[i] = c.copyWith(
                stage: GovernanceStage.readyForPgc,
                paper: c.paper.copyWith(
                  publicationState: 'Draft',
                  status: 'Draft',
                  isLocked: false,
                ),
              );
              needsRepersist = true;
            }
          }
        }

        // Hard Gate: Before PGC deliberation, proposed external assessor nominees cannot be 'DIPERAKUKAN PGC'
        for (int i = 0; i < cases.length; i++) {
          final c = cases[i];
          if (c.pgcDecisionSnapshot == null &&
              c.pgcOutcome == PgcDeliberationOutcome.pending &&
              (c.pgcDecisionStatus == 'Menunggu Keputusan' ||
                  c.pgcDecisionStatus == 'Menunggu Deliberasi' ||
                  c.stage == GovernanceStage.readyForPgc ||
                  c.stage == GovernanceStage.pgcScheduled)) {
            final pool = c.paper.assessorProposalPool;
            final examiners = c.paper.examinerNominees;
            final hasPrematureEndorsement = pool.any((n) => n.nominationStatus == 'DIPERAKUKAN PGC') ||
                examiners.any((n) => n.isExternal && n.nominationStatus == 'DIPERAKUKAN PGC');
            if (hasPrematureEndorsement) {
              cases[i] = c.copyWith(
                paper: c.paper.copyWith(
                  assessorProposalPool: pool
                      .map((n) => n.nominationStatus == 'DIPERAKUKAN PGC'
                          ? n.copyWith(nominationStatus: 'DICADANGKAN OLEH PENYELIA')
                          : n)
                      .toList(),
                  examinerNominees: examiners
                      .map((n) => (n.isExternal && n.nominationStatus == 'DIPERAKUKAN PGC')
                          ? n.copyWith(nominationStatus: 'DICADANGKAN OLEH PENYELIA')
                          : n)
                      .toList(),
                ),
              );
              needsRepersist = true;
            }
          }
        }

        // Canonical Self-Healing Normalization for FCA & FBM Governance Fixtures:
        // Ensures persisted browser localStorage records satisfy PD, OUMGC, and Panel Composition business rules.
        final initialById = {for (final ic in initialCases) ic.id: ic};
        for (int i = 0; i < cases.length; i++) {
          final c = cases[i];
          final seed = initialById[c.id];
          if (seed == null) continue;

          // 1. PhD PGR12-1 cases whose seed has >=3 external assessors (Harun bin Mat, Tan Siew Ling, Nurul Ain):
          // Backfill 3rd external nominee if stale localStorage only stored 2, and heal readiness when verified.
          if ((c.id == 'GOV-STAGE-002' || c.id == 'GOV-PGC-012' || c.id == 'GOV-PRE-003') &&
              c.paper.assessorProposalPool.length < seed.paper.assessorProposalPool.length) {
            final healedVerification = (c.id == 'GOV-STAGE-002' || c.id == 'GOV-PGC-012')
                ? ((c.oumgcVerification != null && c.oumgcVerification!.isReadyForPgc)
                    ? c.oumgcVerification
                    : seed.oumgcVerification)
                : c.oumgcVerification;
            final isNowVerified = healedVerification != null && healedVerification.isReadyForPgc;
            cases[i] = c.copyWith(
              oumgcVerification: healedVerification,
              verificationStatus: isNowVerified ? 'OUMGC Verified — Ready for PGC' : c.verificationStatus,
              readiness: isNowVerified ? 'Ready for Staging' : c.readiness,
              paper: c.paper.copyWith(
                assessorProposalPool: seed.paper.assessorProposalPool,
                examinerNominees: c.paper.examinerNominees.length < seed.paper.examinerNominees.length
                    ? seed.paper.examinerNominees
                    : c.paper.examinerNominees,
              ),
            );
            needsRepersist = true;
          } else if ((c.id == 'GOV-STAGE-002' || c.id == 'GOV-PGC-012') &&
              (c.oumgcVerification == null || !c.oumgcVerification!.isReadyForPgc)) {
            cases[i] = c.copyWith(
              oumgcVerification: seed.oumgcVerification,
              verificationStatus: 'OUMGC Verified — Ready for PGC',
              readiness: 'Ready for Staging',
            );
            needsRepersist = true;
          }
          if (c.id == 'GOV-PGC-012' &&
              cases[i].stage == GovernanceStage.readyForPgc &&
              (cases[i].circularResolution != null ||
                  cases[i].paper.publicationState == 'Circular Resolution Open')) {
            cases[i] = cases[i].copyWith(
              clearCircularResolution: true,
              paper: cases[i].paper.copyWith(publicationState: 'Draft'),
            );
            needsRepersist = true;
          }

          // 2. Ahmad Farhan bin Osman (GOV-MJPAU-003) & Siti Sarah binti Idris (GOV-MJPAU-002):
          // Must never be Diperakukan / on MJPAU Paper without PD Endorsement, OUMGC Verification, Penyelia, and Penilai 1..3.
          if (c.id == 'GOV-MJPAU-003' || c.id == 'GOV-MJPAU-002') {
            final currentCase = cases[i];
            final needsPd = !currentCase.isPdEndorsed;
            final needsOumgc = !currentCase.isOumgcVerified;
            final needsSupervisors = currentCase.paper.supervisors.isEmpty && seed.paper.supervisors.isNotEmpty;
            final needsNominees = currentCase.paper.examinerNominees.isEmpty && seed.paper.examinerNominees.isNotEmpty;
            final needsPool = currentCase.paper.assessorProposalPool.length < seed.paper.assessorProposalPool.length;

            if (needsPd || needsOumgc || needsSupervisors || needsNominees || needsPool) {
              final updatedPaper = currentCase.paper.copyWith(
                supervisors: needsSupervisors ? seed.paper.supervisors : currentCase.paper.supervisors,
                examinerNominees: needsNominees ? seed.paper.examinerNominees : currentCase.paper.examinerNominees,
                assessorProposalPool: needsPool ? seed.paper.assessorProposalPool : currentCase.paper.assessorProposalPool,
                previousSupervisor: currentCase.paper.previousSupervisor ?? seed.paper.previousSupervisor,
                previousSupervisorRole: currentCase.paper.previousSupervisorRole ?? seed.paper.previousSupervisorRole,
              );
              OperationalHandoff? healedHandoff = currentCase.operationalHandoff;
              PanelExecutionTracking? healedTracking = currentCase.panelTracking;
              if (c.id == 'GOV-MJPAU-003' &&
                  updatedPaper.examinerNominees.isNotEmpty &&
                  (healedTracking == null || healedTracking.members.isEmpty)) {
                healedTracking = PanelExecutionTracking(
                  members: updatedPaper.examinerNominees
                      .asMap()
                      .entries
                      .map((entry) => MemberExecutionRecord(
                            nomineeId: 'PM-${currentCase.id}-${entry.key + 1}',
                            displayName: entry.value.name,
                            role: entry.value.role,
                            isExternal: entry.value.isExternal,
                            appointmentStatus: NomineeAppointmentStatus.readyToRelease,
                          ))
                      .toList(),
                );
                if (healedHandoff != null) {
                  healedHandoff = healedHandoff.copyWith(
                    panelTracking: healedTracking,
                    nextRequiredAction: 'Schedule Proposal Defence Session & Release Assessor Appointments (3 Approved)',
                  );
                }
              }
              cases[i] = currentCase.copyWith(
                pdEndorsement: needsPd ? seed.pdEndorsement : currentCase.pdEndorsement,
                oumgcVerification: needsOumgc ? seed.oumgcVerification : currentCase.oumgcVerification,
                previousSupervisor: currentCase.previousSupervisor ?? seed.previousSupervisor,
                previousSupervisorRole: currentCase.previousSupervisorRole ?? seed.previousSupervisorRole,
                panelTracking: healedTracking,
                operationalHandoff: healedHandoff,
                paper: updatedPaper,
              );
              needsRepersist = true;
            }
          }

          // 3. Mohd Hafiz bin Zainal (GOV-MJPAU-004):
          // Must NEVER hold PGC Diperakukan / Decision Recorded / MJPAU artifacts while upstream PD or OUMGC verification is incomplete.
          if (c.id == 'GOV-MJPAU-004') {
            final currentCase = cases[i];
            if ((!currentCase.isPdEndorsed || !currentCase.isOumgcVerified) &&
                (currentCase.stage != GovernanceStage.readyForPgc ||
                    currentCase.pgcDecisionSnapshot != null ||
                    currentCase.mjpauDecisionSnapshot != null ||
                    currentCase.mjpauMinutesRecord != null ||
                    currentCase.operationalHandoff != null ||
                    currentCase.pgcDecisionStatus == 'Diperakukan')) {
              cases[i] = currentCase.copyWith(
                stage: GovernanceStage.readyForPgc,
                pgcDecisionStatus: 'Pending',
                clearPgcDecisionSnapshot: true,
                clearMjpauDecisionSnapshot: true,
                clearMjpauMinutesRecord: true,
                clearOperationalHandoff: true,
                clearAssignedCycleCode: true,
                clearMjpauMeetingRef: true,
                proposedCycleCode: 'PGC Cycle 09/2026',
                verificationStatus: currentCase.isPdEndorsed
                    ? 'Program Director Endorsed — Awaiting OUMGC Verification'
                    : 'Awaiting Program Director Endorsement',
                readiness: currentCase.isPdEndorsed
                    ? 'Awaiting OUMGC Verification'
                    : 'Awaiting Program Director Endorsement',
                mjpauSubmissionStatus: 'Not Submitted',
                assignedProgramDirector: seed.assignedProgramDirector,
                pdEndorsement: currentCase.pdEndorsement ?? seed.pdEndorsement,
                paper: currentCase.paper.copyWith(
                  supervisors: currentCase.paper.supervisors.isEmpty
                      ? seed.paper.supervisors
                      : currentCase.paper.supervisors,
                  examinerNominees: currentCase.paper.examinerNominees.isEmpty
                      ? seed.paper.examinerNominees
                      : currentCase.paper.examinerNominees,
                  status: 'Draft',
                  publicationState: 'Draft',
                  isLocked: false,
                ),
              );
              needsRepersist = true;
            }
          }

          // 4. Mohd Hafiz bin Yusof (GOV-PRE-007):
          // Must have Supervisor & at least 3 Nominated External PhD Assessors before PD Endorsement / OUMGC Verification.
          if (c.id == 'GOV-PRE-007') {
            final currentCase = cases[i];
            if (currentCase.paper.supervisors.isEmpty ||
                currentCase.paper.assessorProposalPool.length < seed.paper.assessorProposalPool.length ||
                currentCase.paper.examinerNominees.length < seed.paper.examinerNominees.length) {
              cases[i] = currentCase.copyWith(
                pdEndorsement: seed.pdEndorsement,
                paper: currentCase.paper.copyWith(
                  supervisors: currentCase.paper.supervisors.isEmpty
                      ? seed.paper.supervisors
                      : currentCase.paper.supervisors,
                  assessorProposalPool: currentCase.paper.assessorProposalPool.length <
                          seed.paper.assessorProposalPool.length
                      ? seed.paper.assessorProposalPool
                      : currentCase.paper.assessorProposalPool,
                  examinerNominees: currentCase.paper.examinerNominees.length <
                          seed.paper.examinerNominees.length
                      ? seed.paper.examinerNominees
                      : currentCase.paper.examinerNominees,
                ),
              );
              needsRepersist = true;
            }
          }

          // 5. Heal Circular Resolution cases (FCA / FTAS) that were stuck in `pgcScheduled`
          // without `circularResolution` or `'Circular Resolution Open'` by the old dual staging button.
          if (cases[i].isCircularResolution &&
              cases[i].stage == GovernanceStage.pgcScheduled &&
              cases[i].circularResolution == null &&
              cases[i].paper.publicationState != 'Circular Resolution Open' &&
              cases[i].paper.publicationState != 'Circulated' &&
              !FacultyWorkspaceStageHelper.hasPgcDecisionRecorded(cases[i])) {
            cases[i] = cases[i].copyWith(
              stage: GovernanceStage.readyForPgc,
              clearAssignedCycleCode: true,
              readiness: 'Ready for Staging',
              paper: cases[i].paper.copyWith(
                status: 'Draft',
                publicationState: 'Draft',
                isLocked: false,
              ),
            );
            needsRepersist = true;
          }
        }

        _persistedCases = cases;
        if (needsRepersist) {
          persistCases(cases);
        }
        return _persistedCases!;
      } catch (e) {
        debugPrint('Error restoring cases from SharedStorage: $e');
      }
    }
    final cases = initialCases;
    assertDataIntegrity(cases);
    _persistedCases = cases;
    return _persistedCases!;
  }

  void saveCase(GovernanceCase c) {
    if (!c.isGrandfatheredLegacyCase && !kAuthoritativeHistoricalLegacyCaseIds.contains(c.id)) {
      if (!c.isOumgcVerified || !c.isReadyForPgcStaging) {
        if (c.stage == GovernanceStage.pgcScheduled ||
            c.paper.publicationState?.toLowerCase().contains('publish') == true ||
            c.paper.status == 'Published' ||
            c.paper.status == 'Circulated') {
          throw StateError('PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.');
        }
      }
    }
    final list = List<GovernanceCase>.from(getCases());
    final idx = list.indexWhere((item) => item.id == c.id);
    if (idx != -1) {
      list[idx] = c;
    } else {
      list.add(c);
    }
    persistCases(list);
  }

  GovernanceCase? getCaseById(String caseId) {
    final list = getCases();
    final idx = list.indexWhere((c) => c.id == caseId);
    return idx != -1 ? list[idx] : null;
  }

  /// Automated data integrity validation for governance cases
  static void assertDataIntegrity(List<GovernanceCase> cases) {
    final seenCaseIds = <String>{};
    final seenOrbitRefs = <String>{};
    final candidateIdToName = <String, String>{};

    for (final c in cases) {
      if (!seenCaseIds.add(c.id)) {
        throw StateError('Duplicate Case ID detected: ${c.id}');
      }
      if (!seenOrbitRefs.add(c.orbitCaseRef)) {
        throw StateError('Duplicate ORBIT Case Ref detected: ${c.orbitCaseRef}');
      }
      final existingName = candidateIdToName[c.candidateId];
      if (existingName != null && existingName != c.candidateName) {
        throw StateError(
          'Candidate ID Collision: ${c.candidateId} is used for both "$existingName" and "${c.candidateName}".',
        );
      }
      candidateIdToName[c.candidateId] = c.candidateName;
    }
  }

  List<GovernanceCase> _getInitialCases() {
    return [

      // 1. Ready for PGC (Staging Area - 3 cases)
      GovernanceCase(
        id: 'GOV-STAGE-001',
        candidateId: 'CAND-8821',
        candidateName: 'Chong Mei Ling',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-FED-0145',
        submissionDate: '20 Sep 2026',
        stage: GovernanceStage.readyForPgc,
        verificationStatus: '100% Verified in M02 (6/6 Checks)',
        currentOwner: 'Nor Munira Binti Mahmood',
        backupOwner: 'Muhammad Azrul Bin Mosri',
        team: 'Postgraduate Admissions & Supervision',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 2,
        proposedCycleCode: 'PGC Cycle 09/2026',
        readiness: 'Ready for Staging',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Assoc. Prof. Dr. Siti Hawa (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          endorsedAt: '20 Sep 2026',
          status: PdEndorsementStatus.pdEndorsed,
          comments: 'Academic requirements and supervisor suitability verified.',
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Senior Governance Officer (Puan Roslina)',
          verifiedAt: '21 Sep 2026',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
          notes: 'Administrative checks satisfied. Ready for PGC staging.',
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-STAGE-001',
          candidateName: 'Chong Mei Ling',
          candidateId: 'CAND-8821',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR01 Supervisor Nomination',
          paperTitle: 'Kertas Cadangan Pelantikan Penyelia Utama dan Bersama',
          approvedResearchTitle: 'Hybrid Learning Pedagogical Models in Malaysian Higher Education',
          supervisors: [
            AcademicSupervisor(
              name: 'Prof. Dr. Ahmad Zakaria',
              role: 'Main Supervisor',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'ahmad_zakaria@oum.edu.my',
              qualification: 'PhD in Education (UM)',
              expertiseKeywords: ['Higher Education Pedagogy', 'Curriculum Design'],
              mainSupervisionCount: 3,
              coSupervisionCount: 1,
            ),
          ],
          academicJustification: 'Research scope aligns with faculty focus on hybrid distance learning.',
          facultyRecommendation: 'Recommended for PGC staging by Dean.',
          administrativeVerification: 'Supervisory load verified compliant.',
          governanceRemarks: 'All M02 checkpoints cleared.',
          version: 'V01',
          status: 'Draft',
          generatedDate: '21 Sep 2026, 10:00 AM',
        ),
      ),
      GovernanceCase(
        id: 'GOV-STAGE-002',
        candidateId: 'CAND-8822',
        candidateName: 'Harun bin Mat',
        programme: 'Doctor of Philosophy (Information Technology)',
        faculty: 'Faculty of Computing and Analytics (FCA)',
        applicationType: 'PGR12-1',
        orbitCaseRef: 'ORB-2026-FCA-0231',
        submissionDate: '18 Sep 2026',
        stage: GovernanceStage.readyForPgc,
        verificationStatus: 'OUMGC Verified — Ready for PGC',
        currentOwner: 'Muhammad Azrul Bin Mosri',
        backupOwner: 'Nor Munira Binti Mahmood',
        team: 'Progressions & Candidature Support',
        managerOversight: 'Prototype Senior Officer E',
        ageDays: 4,
        proposedCycleCode: 'PGC Cycle 09/2026',
        readiness: 'Ready for Staging',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Assoc. Prof. Dr. Wong (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Information Technology)',
          faculty: 'Faculty of Computing and Analytics (FCA)',
          endorsedAt: '18 Sep 2026',
          status: PdEndorsementStatus.pdEndorsed,
          comments: 'Candidate meets proposal defence readiness criteria. All 3 external assessor nominees vetted.',
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Senior Governance Officer (Puan Roslina)',
          verifiedAt: '19 Sep 2026',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
          notes: 'All 6 M02 administrative checks and 3 proposed external PhD assessors verified. Ready for PGC staging.',
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-STAGE-002',
          candidateName: 'Harun bin Mat',
          candidateId: 'CAND-8822',
          programme: 'Doctor of Philosophy (Information Technology)',
          faculty: 'Faculty of Computing and Analytics (FCA)',
          applicationType: 'PGR12-1 Proposal Defence Application',
          paperTitle: 'Kertas Cadangan Pelantikan Panel Penilai Proposal Defence',
          approvedResearchTitle: 'Zero-Trust Architecture for Cloud Healthcare Infrastructure Security',
          researchAbstract: 'This research develops a zero-trust cryptographic architectural framework specifically optimized for multi-tenant cloud healthcare systems. The study formulates continuous mutual authentication, micro-segmentation policies, and real-time anomaly detection protocols compliant with international health data protection mandates.',
          supervisors: [
            AcademicSupervisor(
              name: 'Assoc. Prof. Dr. Zulkifli bin Rahman',
              role: 'PENYELIA UTAMA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'zulkifli_rahman@oum.edu.my',
              qualification: 'PhD in Information Technology (UTM)',
              expertiseKeywords: ['Cloud Security', 'Network Architecture'],
              mainSupervisionCount: 2,
              coSupervisionCount: 1,
            ),
          ],
          assessorProposalPool: [
            ExaminerNominee(
              name: 'Prof. Dr. Mazlan bin Hashim',
              role: 'Penilai Luar',
              institution: 'Universiti Teknologi Malaysia (UTM)',
              designation: 'Professor',
              qualification: 'PhD in Information Security (UTM)',
              expertise: 'Zero-Trust Architecture, Cloud Security',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/mhashim_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Prof. Madya Dr. Azman bin Kassim',
              role: 'Penilai Luar',
              institution: 'Universiti Teknologi Malaysia (UTM)',
              designation: 'Associate Professor',
              qualification: 'PhD in Data Mining (UTM)',
              expertise: 'Cloud Security, Data Mining, Zero-Trust',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/akassim_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Prof. Ts. Dr. Kamarulnizam bin Abu Bakar',
              role: 'Penilai Luar',
              institution: 'Universiti Kebangsaan Malaysia (UKM)',
              designation: 'Professor of Cybersecurity',
              qualification: 'PhD in Distributed Network Security (Loughborough)',
              expertise: 'Healthcare Cloud Security, Cryptographic Access Control',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/kabubakar_v01.pdf',
            ),
          ],
          examinerNominees: [
            ExaminerNominee(
              name: 'Prof. Dr. Mazlan bin Hashim',
              role: 'External Assessor',
              institution: 'Universiti Teknologi Malaysia (UTM)',
              designation: 'Professor',
              qualification: 'PhD in Information Security (UTM)',
              expertise: 'Zero-Trust Architecture, Cloud Security',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/mhashim_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Prof. Madya Dr. Azman bin Kassim',
              role: 'External Assessor',
              institution: 'Universiti Teknologi Malaysia (UTM)',
              designation: 'Associate Professor',
              qualification: 'PhD in Data Mining (UTM)',
              expertise: 'Cloud Security, Data Mining, Zero-Trust',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/akassim_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Dr. Salimah binti Omar',
              role: 'Internal Assessor',
              institution: 'Open University Malaysia',
              designation: 'Senior Lecturer',
              qualification: 'PhD in Cybersecurity (UTM)',
              expertise: 'Cloud Security, Zero Trust',
              isExternal: false,
            ),
          ],
          academicJustification: 'Proposal completed with distinction in literature synthesis.',
          facultyRecommendation: 'Faculty of Computing and Analytics (FCA) endorsed for PGC staging.',
          administrativeVerification: 'Assessor COI cleared.',
          governanceRemarks: 'Turnitin similarity 11% compliant.',
          version: 'V01',
          status: 'Draft',
          generatedDate: '19 Sep 2026, 02:00 PM',
        ),
      ),
      GovernanceCase(
        id: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        candidateName: 'Sazrin bin Mohd',
        programme: 'Doctor of Business Administration (DBA)',
        faculty: 'Faculty of Business and Management (FBM)',
        applicationType: 'PGR12-1',
        orbitCaseRef: 'ORB-PGR12-1-2026-088',
        submissionDate: '14 Oct 2026',
        stage: GovernanceStage.readyForPgc,
        verificationStatus: '100% Verified in M02',
        currentOwner: 'Prototype Manager / OUMGC',
        backupOwner: 'Prototype Staff B',
        team: 'OUMGC Academic Governance',
        managerOversight: 'Prototype Manager (OUMGC)',
        ageDays: 8,
        proposedCycleCode: 'PGC Cycle 09/2026',
        readiness: 'Ready for Staging',
        waitingWith: 'PGC Committee / PGC Secretariat',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Dr. Nusrah binti Samat (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Business Administration (DBA)',
          faculty: 'Faculty of Business and Management (FBM)',
          endorsedAt: '14 Oct 2026',
          status: PdEndorsementStatus.pdEndorsed,
          comments: 'Candidate meets all proposal defence readiness criteria and research proposal is endorsed.',
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Prototype Manager / OUMGC',
          verifiedAt: '14 Oct 2026',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
          notes: 'Administrative and compliance checks verified. Candidate eligible for PGC staging.',
        ),
        paper: const CommitteePaper(
          caseId: 'APP-2026-SAZRIN-PGR12-1',
          candidateName: 'Sazrin bin Mohd',
          candidateId: 'CGS-2026-PROP',
          programme: 'Doctor of Business Administration (DBA)',
          faculty: 'Faculty of Business and Management (FBM)',
          applicationType: 'PGR12-1 Proposal Defence Application',
          paperTitle: 'Kertas Cadangan Pelantikan Panel Penilai Proposal Defence',
          approvedResearchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
          researchAbstract:
              'This research examines the critical determinants of job performance among Malaysian public sector personnel, evaluating organizational culture, leadership styles, and intrinsic motivation models in driving public sector delivery and governance standards.',
          supervisors: [
            AcademicSupervisor(
              name: 'Prof. Dr. Ahmad Zaidi',
              role: 'Main Supervisor',
              faculty: 'Faculty of Business and Management (FBM)',
              affiliation: 'Internal OUM Academic',
              institutionName: 'Open University Malaysia',
              email: 'ahmad_zaidi@oum.edu.my',
              qualification: 'PhD in Human Resource Management (UM), MBA (UKM)',
              expertise: 'Human Resource Management, Job Performance, Public Sector Management',
              expertiseKeywords: [
                'Human Resource Management',
                'Job Performance',
                'Public Sector',
                'Organisational Behaviour'
              ],
              mainSupervisionCount: 1,
              coSupervisionCount: 0,
            ),
          ],
          assessorProposalPool: [
            ExaminerNominee(
              name: 'Prof. Dr. Kenneth Tan',
              role: 'Penilai Luar',
              institution: 'Universiti Malaya',
              designation: 'Professor',
              qualification:
                  'PhD in Strategic Human Resource Management & Public Governance',
              expertise: 'Public Sector Workforce Productivity',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
            ),
            ExaminerNominee(
              name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
              role: 'Penilai Luar',
              institution: 'International Islamic University Malaysia',
              designation: 'Associate Professor',
              qualification: 'PhD in Business Administration / Management',
              expertise: 'Public Sector Management, Job Performance',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
            ),
          ],
          examinerNominees: [
            ExaminerNominee(
              name: 'Dr. Nusrah binti Samat',
              role: 'Internal Assessor',
              institution: 'Open University Malaysia',
              designation: 'Senior Lecturer',
              qualification: 'PhD in Management & Organisational Behaviour',
              expertise: 'Public Sector Performance & Governance',
              isExternal: false,
              appointmentSource: 'PANEL PGC / OUMGC',
              nominationStatus: 'DISYORKAN',
            ),
            ExaminerNominee(
              name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
              role: 'External Assessor 1',
              institution: 'International Islamic University Malaysia',
              designation: 'Associate Professor',
              qualification: 'PhD in Business Administration / Management',
              expertise: 'Public Sector Management, Job Performance',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
            ),
            ExaminerNominee(
              name: 'Prof. Dr. Kenneth Tan',
              role: 'External Assessor 2',
              institution: 'Universiti Malaya',
              designation: 'Professor',
              qualification:
                  'PhD in Strategic Human Resource Management & Public Governance',
              expertise: 'Public Sector Workforce Productivity',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
            ),
          ],
          academicJustification: 'Proposal completed with thorough literature synthesis and rigorous methodology.',
          facultyRecommendation: 'Faculty of Business and Management endorsed for PGC staging.',
          administrativeVerification: 'Assessor COI cleared. Turnitin similarity 14.5% compliant.',
          governanceRemarks: 'All M02 checkpoints cleared.',
          version: 'V01',
          status: 'Draft',
          generatedDate: '14 Oct 2026, 11:00 AM',
        ),
      ),
      GovernanceCase(
        id: 'GOV-STAGE-003',
        candidateId: 'CAND-8823',
        candidateName: 'Siti Sarah binti Wan',
        programme: 'Doctor of Philosophy (Business Administration)',
        faculty: 'Faculty of Business and Management (FBM)',
        applicationType: 'PGR02',
        orbitCaseRef: 'ORB-2026-FBM-0377',
        submissionDate: '16 Sep 2026',
        stage: GovernanceStage.readyForPgc,
        verificationStatus: '100% Verified in M02 (6/6 Checks)',
        currentOwner: 'Nor Munira Binti Mahmood',
        backupOwner: 'Siti Aminah binti Razali (Temp)',
        team: 'Postgraduate Admissions & Supervision',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 6,
        proposedCycleCode: 'PGC Cycle 09/2026',
        readiness: 'Ready for Staging',
        previousSupervisor: 'Prof. Dr. Ismail bin Zakaria',
        previousSupervisorRole: 'PENYELIA UTAMA',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Dr. Nusrah binti Samat (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Business Administration)',
          faculty: 'Faculty of Business and Management (FBM)',
          endorsedAt: '16 Sep 2026',
          status: PdEndorsementStatus.pdEndorsed,
          comments: 'Supervisor change justified. Expertise aligns with topic.',
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Senior Governance Officer (Puan Roslina)',
          verifiedAt: '17 Sep 2026',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
          notes: 'Handover report verified. Ready for PGC staging.',
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-STAGE-003',
          candidateName: 'Siti Sarah binti Wan',
          candidateId: 'CAND-8823',
          programme: 'Doctor of Philosophy (Business Administration)',
          faculty: 'Faculty of Business and Management (FBM)',
          applicationType: 'PGR02 Change of Supervisor',
          paperTitle: 'Kertas Cadangan Pertukaran Penyelia Utama',
          approvedResearchTitle: 'Fintech Adoption in Micro-Enterprises Across ASEAN Markets',
          previousSupervisor: 'Prof. Dr. Ismail bin Zakaria',
          previousSupervisorRole: 'PENYELIA UTAMA',
          supervisors: [
            AcademicSupervisor(
              name: 'Assoc. Prof. Dr. Siti Rahmah',
              role: 'PENYELIA UTAMA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'siti.rahmah@oum.edu.my',
              qualification: 'DBA (Melbourne), MBA (UM)',
              expertise: 'Fintech Adoption, Strategic Management & SME Business',
              expertiseKeywords: ['Fintech', 'Microfinance', 'Strategic Management'],
              mainSupervisionCount: 2,
              coSupervisionCount: 1,
              appointmentSource: 'CADANGAN ASAL CALON',
              isExternal: false,
              cvVersion: 'CV V02',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/siti_rahmah_v02.pdf',
            ),
          ],
          academicJustification: 'Incoming supervisor has domain expertise in financial technology.',
          facultyRecommendation: 'FBM Dean recommended.',
          administrativeVerification: 'Supervisory load verified within institutional caps.',
          governanceRemarks: 'Handover report verified in M02.',
          version: 'V01',
          status: 'Draft',
          generatedDate: '17 Sep 2026, 11:30 AM',
        ),
      ),

      // 1b. Upstream Pre-PGC Stage Mock Cases (Awaiting Endorsement, Conflict, Verification)
      GovernanceCase(
        id: 'GOV-PRE-001',
        candidateId: 'CAND-8835',
        candidateName: 'Farah binti Jamil',
        programme: 'Doctor of Philosophy (Business Administration)',
        faculty: 'Faculty of Business and Management (FBM)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-FBM-0412',
        submissionDate: '22 Sep 2026',
        stage: GovernanceStage.readyForPgc,
        verificationStatus: 'Awaiting Program Director Endorsement',
        currentOwner: 'Nor Munira Binti Mahmood',
        backupOwner: 'Siti Aminah binti Razali (Temp)',
        team: 'Postgraduate Admissions & Supervision',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 1,
        readiness: 'Awaiting Program Director Endorsement',
        assignedProgramDirector: 'Dr. Nusrah binti Samat (Program Director)',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Dr. Nusrah binti Samat (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Business Administration)',
          faculty: 'Faculty of Business and Management (FBM)',
          endorsedAt: '',
          status: PdEndorsementStatus.awaitingPdEndorsement,
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-PRE-001',
          candidateName: 'Farah binti Jamil',
          candidateId: 'CAND-8835',
          programme: 'Doctor of Philosophy (Business Administration)',
          faculty: 'Faculty of Business and Management (FBM)',
          applicationType: 'PGR01 Supervisor Nomination',
          paperTitle: 'Kertas Cadangan Pelantikan Penyelia Utama',
          approvedResearchTitle: 'Digital Transformation in Malaysian Logistics SMEs',
          supervisors: [
            AcademicSupervisor(
              name: 'Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal',
              role: 'Main Supervisor',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'shishikumar@oum.edu.my',
              qualification: 'PhD in Supply Chain Management (USM)',
              expertise: 'SME Digital Transformation, Logistics & Supply Chain Operations',
              expertiseKeywords: ['SME Operations', 'Digital Logistics', 'Supply Chain Management'],
              mainSupervisionCount: 1,
              coSupervisionCount: 2,
            ),
          ],
          academicJustification: 'Research aligns with national SME digitalization roadmap.',
          facultyRecommendation: 'Dean and Program Director recommend approval.',
          administrativeVerification: 'Awaiting OUMGC compliance verification.',
          governanceRemarks: 'Nominated Main Supervisor is active faculty member.',
          version: 'V01',
          status: 'Draft',
          generatedDate: '22 Sep 2026, 09:00 AM',
        ),
      ),
      GovernanceCase(
        id: 'GOV-PRE-002',
        candidateId: 'CAND-8836',
        candidateName: 'Mohd Faiz bin Ramli',
        programme: 'Doctor of Philosophy (Social Sciences)',
        faculty: 'Faculty of Social Sciences and Humanities (FSSH)',
        applicationType: 'PGR02',
        orbitCaseRef: 'ORB-2026-FSSH-0199',
        submissionDate: '21 Sep 2026',
        stage: GovernanceStage.readyForPgc,
        verificationStatus: 'Awaiting Alternate Endorsement (Program Director COI)',
        currentOwner: 'Muhammad Azrul Bin Mosri',
        backupOwner: 'Nor Munira Binti Mahmood',
        team: 'Postgraduate Admissions & Supervision',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 2,
        readiness: 'Program Director COI',
        assignedProgramDirector: 'Assoc. Prof. Dr. Zainal Abidin (Program Director)',
        isPdConflicted: true,
        pdConflictReason: 'Program Director is candidate Main Supervisor',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Prof. Dr. Fatimah (Dean / Authorised Delegate)',
          endorserRole: 'Dean / Delegate',
          programme: 'Doctor of Philosophy (Social Sciences)',
          faculty: 'Faculty of Social Sciences and Humanities (FSSH)',
          endorsedAt: '',
          status: PdEndorsementStatus.awaitingPdEndorsement,
          isAlternateEndorsement: true,
          conflictReason: 'Program Director Conflict Detected — Alternate Endorsement Required',
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-PRE-002',
          candidateName: 'Mohd Faiz bin Ramli',
          candidateId: 'CAND-8836',
          programme: 'Doctor of Philosophy (Social Sciences)',
          faculty: 'Faculty of Social Sciences and Humanities (FSSH)',
          applicationType: 'PGR02 Change of Supervisor',
          paperTitle: 'Kertas Cadangan Pertukaran Penyelia Bersama',
          approvedResearchTitle: 'Socio-Economic Impacts of Gig Economy on Urban Youths in Klang Valley',
          academicJustification: 'Change of co-supervisor due to specialization in quantitative sociology.',
          facultyRecommendation: 'Faculty recommends approval of proposed co-supervisor.',
          administrativeVerification: 'Pending Dean alternate endorsement clearance.',
          governanceRemarks: 'Integrity rule: PD conflicted, routed to Dean.',
          version: 'V01',
          status: 'Draft',
          generatedDate: '21 Sep 2026, 02:00 PM',
        ),
      ),
      GovernanceCase(
        id: 'GOV-PRE-003',
        candidateId: 'CAND-8837',
        candidateName: 'Nurul Ain binti Hassan',
        programme: 'Doctor of Philosophy (Information Technology)',
        faculty: 'Faculty of Computing and Analytics (FCA)',
        applicationType: 'PGR12-1',
        orbitCaseRef: 'ORB-2026-FCA-0255',
        submissionDate: '19 Sep 2026',
        stage: GovernanceStage.readyForPgc,
        verificationStatus: 'Program Director Endorsed — Awaiting OUMGC Verification',
        currentOwner: 'Muhammad Azrul Bin Mosri',
        backupOwner: 'Nor Munira Binti Mahmood',
        team: 'Progressions & Candidature Support',
        managerOversight: 'Prototype Senior Officer E',
        ageDays: 3,
        proposedCycleCode: 'PGC Cycle 09/2026',
        readiness: 'Awaiting OUMGC Verification',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Assoc. Prof. Dr. Wong (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Information Technology)',
          faculty: 'Faculty of Computing and Analytics (FCA)',
          endorsedAt: '19 Sep 2026',
          status: PdEndorsementStatus.pdEndorsed,
          comments: 'Assessor suitability and proposal rigor confirmed.',
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Senior Governance Officer (Puan Roslina)',
          verifiedAt: '',
          status: OumgcVerificationStatus.awaitingOumgcVerification,
          isReadyForPgc: false,
          notes: 'Pending administrative verification checks.',
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-PRE-003',
          candidateName: 'Nurul Ain binti Hassan',
          candidateId: 'CAND-8837',
          programme: 'Doctor of Philosophy (Information Technology)',
          faculty: 'Faculty of Computing and Analytics (FCA)',
          applicationType: 'PGR12-1 Proposal Defence Application',
          paperTitle: 'Kertas Cadangan Pelantikan Panel Penilai Proposal Defence',
          approvedResearchTitle: 'Federated Edge Learning for Privacy-Preserving Smart City Sensor Networks',
          researchAbstract: 'This study investigates federated learning architectures deployed across edge nodes in municipal IoT sensor ecosystems. It designs privacy-preserving differential noise models and model parameter aggregation algorithms that minimize network overhead while safeguarding citizen privacy.',
          supervisors: [
            AcademicSupervisor(
              name: 'Assoc. Prof. Dr. Siti Aminah binti Ahmad',
              role: 'PENYELIA UTAMA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'siti_aminah@oum.edu.my',
              qualification: 'PhD in Computer Science (UTM)',
              expertiseKeywords: ['Edge Computing', 'Privacy-Preserving AI'],
              mainSupervisionCount: 2,
              coSupervisionCount: 1,
              appointmentSource: 'CADANGAN ASAL CALON',
            ),
          ],
          assessorProposalPool: const [
            ExaminerNominee(
              name: 'Prof. Dr. Wan Azlan bin Wan Ismail',
              role: 'Penilai Luar',
              institution: 'Universiti Malaya',
              designation: 'Professor',
              qualification: 'PhD in Network Security (UM)',
              expertise: 'Network Security, Cryptography',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/wazlan_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Prof. Dr. Lee Chee Keong',
              role: 'Penilai Luar',
              institution: 'Universiti Malaya',
              designation: 'Professor of Computer Science',
              qualification: 'PhD in AI (Imperial)',
              expertise: 'Federated Learning, Edge Computing',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/cklee_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Assoc. Prof. Dr. Roshidi bin Din',
              role: 'Penilai Luar',
              institution: 'Universiti Utara Malaysia (UUM)',
              designation: 'Associate Professor of Distributed Computing',
              qualification: 'PhD in Computer Networks (UUM)',
              expertise: 'IoT Sensor Networks, Privacy-Preserving Edge Systems',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/rdin_v01.pdf',
            ),
          ],
          examinerNominees: const [
            ExaminerNominee(
              name: 'Prof. Dr. Wan Azlan bin Wan Ismail',
              role: 'External Assessor',
              institution: 'Universiti Malaya',
              designation: 'Professor',
              qualification: 'PhD in Network Security (UM)',
              expertise: 'Network Security, Cryptography',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/wazlan_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Prof. Dr. Lee Chee Keong',
              role: 'External Assessor',
              institution: 'Universiti Malaya',
              designation: 'Professor of Computer Science',
              qualification: 'PhD in AI (Imperial)',
              expertise: 'Federated Learning, Edge Computing',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/cklee_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Dr. Salimah binti Omar',
              role: 'Internal Assessor',
              institution: 'Open University Malaysia',
              designation: 'Senior Lecturer',
              qualification: 'PhD in Cybersecurity (UTM)',
              expertise: 'Cloud Security, Zero Trust',
              isExternal: false,
            ),
          ],
          academicJustification: 'Proposal defense assessors meet subject area and methodology standards.',
          facultyRecommendation: 'Faculty of Computing and Analytics (FCA) endorsed for PGC staging.',
          administrativeVerification: 'Awaiting final administrative verification by OUMGC.',
          governanceRemarks: 'PD endorsement verified complete.',
          version: 'V01',
          status: 'Draft',
          generatedDate: '20 Sep 2026, 11:00 AM',
        ),
      ),
      GovernanceCase(
        id: 'GOV-PRE-004',
        candidateId: 'CAND-8838',
        candidateName: 'Tan Kah Seng',
        programme: 'Doctor of Philosophy (Information Technology)',
        faculty: 'Faculty of Computing and Analytics (FCA)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-FCA-0108',
        submissionDate: '17 Sep 2026',
        stage: GovernanceStage.readyForPgc,
        verificationStatus: 'Returned for Clarification',
        currentOwner: 'Nor Munira Binti Mahmood',
        backupOwner: 'Siti Aminah binti Razali (Temp)',
        team: 'Postgraduate Admissions & Supervision',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 5,
        readiness: 'Returned for Clarification',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Assoc. Prof. Dr. Wong (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Information Technology)',
          faculty: 'Faculty of Computing and Analytics (FCA)',
          endorsedAt: '18 Sep 2026',
          status: PdEndorsementStatus.pdEndorsedWithComments,
          comments: 'Topic requires external co-supervisor with GPU clustering expertise.',
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Senior Governance Officer (Puan Roslina)',
          verifiedAt: '18 Sep 2026',
          status: OumgcVerificationStatus.returnedForClarification,
          isReadyForPgc: false,
          notes: 'Please attach verified CV and appointment letter for nominated external co-supervisor.',
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-PRE-004',
          candidateName: 'Tan Kah Seng',
          candidateId: 'CAND-8838',
          programme: 'Doctor of Philosophy (Information Technology)',
          faculty: 'Faculty of Computing and Analytics (FCA)',
          applicationType: 'PGR01 Supervisor Nomination',
          paperTitle: 'Kertas Cadangan Pelantikan Penyelia Utama dan Bersama',
          approvedResearchTitle: 'Distributed Graph Neural Networks for Financial Fraud Topology Detection',
          researchAbstract: 'This research explores high-throughput distributed graph neural networks (GNNs) for detecting subtle money laundering topologies in financial transaction graphs. The study proposes GPU-accelerated neighborhood sampling and privacy-preserving subgraph embedding mechanisms.',
          academicJustification: 'Specialized graph learning methodology requiring external industry co-supervisor.',
          facultyRecommendation: 'Faculty recommends conditional appointment pending CV verification.',
          administrativeVerification: 'Returned for clarification pending external co-supervisor CV.',
          governanceRemarks: 'Clarification notice sent.',
          version: 'V01',
          status: 'Draft',
          generatedDate: '18 Sep 2026, 04:00 PM',
        ),
      ),
      GovernanceCase(
        id: 'GOV-PRE-007',
        candidateId: 'CAND-8839',
        candidateName: 'Mohd Hafiz bin Yusof',
        programme: 'Doctor of Philosophy (Information Technology)',
        programmeShortForm: 'PHD (IT)',
        intake: '182',
        faculty: 'Faculty of Computing and Analytics (FCA)',
        applicationType: 'PGR12-1',
        orbitCaseRef: 'ORB-2026-FCA-0288',
        submissionDate: '23 Sep 2026',
        stage: GovernanceStage.readyForPgc,
        verificationStatus: 'Program Director Endorsed — Awaiting OUMGC Verification',
        currentOwner: 'Muhammad Azrul Bin Mosri',
        backupOwner: 'Nor Munira Binti Mahmood',
        team: 'Progressions & Candidature Support',
        managerOversight: 'Prototype Senior Officer E',
        ageDays: 1,
        readiness: 'Awaiting OUMGC Verification',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Dr. Hazalina binti Hashim (Program Director, PhD IT)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Information Technology)',
          faculty: 'Faculty of Computing and Analytics (FCA)',
          endorsedAt: '23 Sep 2026',
          status: PdEndorsementStatus.pdEndorsed,
          comments: 'Academic prerequisites and 3 nominated external PhD assessors vetted and endorsed for OUMGC verification.',
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Senior Governance Officer (Puan Roslina)',
          verifiedAt: '',
          status: OumgcVerificationStatus.awaitingOumgcVerification,
          isReadyForPgc: false,
          notes: 'Pending administrative verification checks.',
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-PRE-007',
          candidateName: 'Mohd Hafiz bin Yusof',
          candidateId: 'CAND-8839',
          programme: 'Doctor of Philosophy (Information Technology)',
          faculty: 'Faculty of Computing and Analytics (FCA)',
          applicationType: 'PGR12-1 Proposal Defence Application',
          paperTitle: 'Kertas Cadangan Pelantikan Panel Penilai Proposal Defence',
          approvedResearchTitle: 'Blockchain-Enabled Secure Distributed Ledger for Smart Logistics',
          researchAbstract: 'This thesis proposal formulates an enterprise consortium blockchain framework with optimized Byzantine Fault Tolerant consensus to track high-value multimodal freight logistics with non-repudiable smart contract escrow.',
          supervisors: [
            AcademicSupervisor(
              name: 'Prof. Dr. David Wong',
              role: 'PENYELIA UTAMA',
              faculty: 'FCA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'david.wong@oum.edu.my',
              qualification: 'PhD in Computer Science (NUS)',
              expertise: 'Distributed Systems, Blockchain Governance',
              expertiseKeywords: ['Blockchain Security', 'Distributed Consensus'],
              mainSupervisionCount: 3,
              coSupervisionCount: 1,
              appointmentSource: 'LANTIKAN SEDIA ADA',
              isExternal: false,
            ),
            AcademicSupervisor(
              name: 'Assoc. Prof. Dr. Harun bin Ahmad',
              role: 'PENYELIA BERSAMA',
              faculty: 'FCA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'harun_ahmad@oum.edu.my',
              qualification: 'PhD in Computer Science (UTM)',
              expertise: 'Enterprise Architecture, Logistics Optimization',
              expertiseKeywords: ['Smart Logistics', 'Enterprise Systems'],
              mainSupervisionCount: 2,
              coSupervisionCount: 2,
              appointmentSource: 'LANTIKAN SEDIA ADA',
              isExternal: false,
            ),
          ],
          assessorProposalPool: [
            ExaminerNominee(
              name: 'Prof. Dr. Noor Habibah binti Arshad',
              role: 'Penilai Luar 1',
              institution: 'Universiti Teknologi MARA (UiTM)',
              designation: 'Professor of Computer Science',
              qualification: 'PhD in Information Technology (UiTM)',
              expertise: 'Blockchain Security, Distributed Ledger Governance',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/nharshad_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Prof. Ts. Dr. Miss Laiha binti Mat Kiah',
              role: 'Penilai Luar 2',
              institution: 'Universiti Malaya (UM)',
              designation: 'Professor of Information Security',
              qualification: 'PhD in Computer Science (Royal Holloway)',
              expertise: 'Cryptographic Consensus, Smart Contract Security',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/mlmatkiah_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Assoc. Prof. Dr. Suhaidi bin Hassan',
              role: 'Penilai Luar Simpanan',
              institution: 'Universiti Utara Malaysia (UUM)',
              designation: 'Associate Professor of Computer Networks',
              qualification: 'PhD in Computing (Leeds)',
              expertise: 'Distributed Systems, Network Protocols',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/shassan_v01.pdf',
            ),
          ],
          examinerNominees: [
            ExaminerNominee(
              name: 'Dr. Karen Lee',
              role: 'Penilai Dalam (Penilai 1)',
              institution: 'Open University Malaysia',
              designation: 'Senior Lecturer, FCA',
              qualification: 'PhD in Computer Science (UM)',
              expertise: 'Distributed Databases, Network Reliability',
              isExternal: false,
              appointmentSource: 'LANTIKAN FAKULTI',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
            ),
            ExaminerNominee(
              name: 'Prof. Dr. Noor Habibah binti Arshad',
              role: 'Penilai Luar 1 (Penilai 2)',
              institution: 'Universiti Teknologi MARA (UiTM)',
              designation: 'Professor of Computer Science',
              qualification: 'PhD in Information Technology (UiTM)',
              expertise: 'Blockchain Security, Distributed Ledger Governance',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/nharshad_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Prof. Ts. Dr. Miss Laiha binti Mat Kiah',
              role: 'Penilai Luar 2 (Penilai 3)',
              institution: 'Universiti Malaya (UM)',
              designation: 'Professor of Information Security',
              qualification: 'PhD in Computer Science (Royal Holloway)',
              expertise: 'Cryptographic Consensus, Smart Contract Security',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/mlmatkiah_v01.pdf',
            ),
          ],
          academicJustification: 'Proposal completed and 3 external PhD assessors nominated by Main Supervisor for FCA PGC consideration.',
          facultyRecommendation: 'Program Director endorsed supervisory & assessor panel subject to OUMGC verification.',
          administrativeVerification: 'Pending OUMGC administrative verification checks.',
          governanceRemarks: 'Supervisor & 3 external assessor nominees attached.',
          version: 'V01',
          status: 'Draft',
          generatedDate: '23 Sep 2026, 09:00 AM',
        ),
      ),

      // 2. Current PGC Cycle Agenda (PGC Cycle 09/2026 - 10 Cases)
      // Category 1: Supervisor Appointment (PGR01) - 2 cases
      GovernanceCase(
        id: 'GOV-PGC-001',
        candidateId: 'CAND-8801',
        candidateName: 'Aminah binti Razak',
        programme: 'Doctor of Philosophy (Education)',
        programmeShortForm: 'PHD (EDU)',
        intake: '202409',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-FED-0112',
        submissionDate: '12 Sep 2026',
        stage: GovernanceStage.pgcScheduled,
        verificationStatus: '100% Verified in M02 (6/6 Checks)',
        currentOwner: 'Nor Munira Binti Mahmood',
        backupOwner: 'Muhammad Azrul Bin Mosri',
        team: 'Postgraduate Admissions & Supervision',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 8,
        assignedCycleCode: 'PGC Cycle 09/2026',
        agendaSequence: 1,
        readiness: 'Agenda Ready (V01)',
        isLegacyMigrated: true,
        legacyMigrationSource: 'Legacy PGC Historical Seed',
        paper: const CommitteePaper(
          caseId: 'GOV-PGC-001',
          candidateName: 'Aminah binti Razak',
          candidateId: 'CAND-8801',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR01 Supervisor Nomination',
          paperTitle: 'Kertas Bil. 01/09/2026: Pelantikan Penyelia Utama dan Penyelia Bersama',
          approvedResearchTitle: 'Transformative Leadership Practices in Malaysian Digital Classrooms',
          supervisors: [
            AcademicSupervisor(
              name: 'Assoc. Prof. Dr. Siti Mariam binti Abdullah',
              role: 'PENYELIA UTAMA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'mariam@oum.edu.my',
              qualification: 'PhD in Educational Leadership (UM)',
              expertiseKeywords: ['Digital Pedagogies', 'Transformational Leadership', 'Higher Education'],
              mainSupervisionCount: 3,
              coSupervisionCount: 2,
              appointmentSource: 'CADANGAN ASAL CALON',
            ),
            AcademicSupervisor(
              name: 'Dr. Johnathan Lee',
              role: 'PENYELIA BERSAMA',
              affiliation: 'External',
              institutionName: 'Universiti Malaya',
              email: 'jlee@um.edu.my',
              qualification: 'PhD in Education Technology (UTM)',
              expertiseKeywords: ['Smart Classrooms', 'Instructional Design'],
              mainSupervisionCount: 0,
              coSupervisionCount: 1,
              appointmentSource: 'CADANGAN ASAL CALON',
            ),
          ],
          academicJustification: 'Candidate exhibits high research readiness. Proposed supervisory team demonstrates direct alignment with research questions.',
          facultyRecommendation: 'Recommended with full endorsement by Faculty of Education Dean & Postgraduate Committee.',
          administrativeVerification: 'Supervisory load verified compliant with institutional maximum policy. COI declarations cleared.',
          governanceRemarks: 'All 6 checkpoints verified without exception in M02.',
          version: 'V01',
          status: 'Draft',
          generatedDate: '14 Sep 2026, 09:30 AM',
        ),
      ),
      GovernanceCase(
        id: 'GOV-PGC-002',
        candidateId: 'CAND-8807',
        candidateName: 'Mohd Rizal bin Hashim',
        programme: 'Doctor of Education',
        programmeShortForm: 'EDD',
        intake: '202501',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-FED-0389',
        submissionDate: '11 Sep 2026',
        stage: GovernanceStage.pgcScheduled,
        verificationStatus: '100% Verified in M02 (6/6 Checks)',
        currentOwner: 'Muhammad Azrul Bin Mosri',
        backupOwner: 'Nor Munira Binti Mahmood',
        team: 'Postgraduate Admissions & Supervision',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 9,
        assignedCycleCode: 'PGC Cycle 09/2026',
        agendaSequence: 2,
        readiness: 'Agenda Ready (V01)',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Assoc. Prof. Dr. Siti Hawa (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Education',
          faculty: 'Faculty of Education (FoE)',
          endorsedAt: '10 Sep 2026',
          status: PdEndorsementStatus.pdEndorsed,
          comments: 'Supervisory suitability and academic prerequisites verified.',
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Senior Governance Officer (Puan Roslina)',
          verifiedAt: '11 Sep 2026',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
          notes: 'Administrative checks satisfied. Staged for PGC Cycle 09/2026.',
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-PGC-002',
          candidateName: 'Mohd Rizal bin Hashim',
          candidateId: 'CAND-8807',
          programme: 'Doctor of Education',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR01 Supervisor Nomination',
          paperTitle: 'Kertas Bil. 02/09/2026: Pelantikan Penyelia Utama',
          approvedResearchTitle: 'Agile Governance Framework in Malaysian Educational Transformation',
          supervisors: [
            AcademicSupervisor(
              name: 'Prof. Dr. Ismail bin Zakaria',
              role: 'PENYELIA UTAMA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'ismail_z@oum.edu.my',
              qualification: 'PhD in Educational Leadership (UKM)',
              expertise: 'Educational Management, Policy Analysis',
              expertiseKeywords: ['Educational Leadership', 'Agile Governance'],
              mainSupervisionCount: 2,
              coSupervisionCount: 1,
              appointmentSource: 'CADANGAN ASAL CALON',
            ),
          ],
          originalSupervisors: [
            AcademicSupervisor(
              name: 'Prof. Dr. Ismail bin Zakaria',
              role: 'PENYELIA UTAMA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'ismail_z@oum.edu.my',
              qualification: 'PhD in Educational Leadership (UKM)',
              expertise: 'Educational Management, Policy Analysis',
              expertiseKeywords: ['Educational Leadership', 'Agile Governance'],
              mainSupervisionCount: 2,
              coSupervisionCount: 1,
              appointmentSource: 'CADANGAN ASAL CALON',
            ),
          ],
          academicJustification: 'Candidate proposed comprehensive research methodology for educational policy enhancement.',
          facultyRecommendation: 'Recommended with full endorsement by FoE Board.',
          administrativeVerification: 'Supervisory load verified compliant.',
          governanceRemarks: 'Title is 8 words, satisfying 16-word policy.',
          version: 'V01',
          status: 'Draft',
          publicationState: 'Published for PGC Pre-Read',
          generatedDate: '13 Sep 2026, 11:00 AM',
        ),
      ),

      // Category 2: Supervisor Change (PGR02) - 1 case
      GovernanceCase(
        id: 'GOV-PGC-003',
        candidateId: 'CAND-8806',
        candidateName: 'Nursyahirah binti Radzi',
        programme: 'Doctor of Philosophy (Education)',
        programmeShortForm: 'PHD (EDU)',
        intake: '202401',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR02',
        orbitCaseRef: 'ORB-2026-FED-0299',
        submissionDate: '10 Sep 2026',
        stage: GovernanceStage.pgcScheduled,
        verificationStatus: '100% Verified in M02 (6/6 Checks)',
        currentOwner: 'Nor Munira Binti Mahmood',
        backupOwner: 'Siti Aminah binti Razali (Temp)',
        team: 'Progressions & Candidature Support',
        managerOversight: 'Prototype Senior Officer E',
        ageDays: 10,
        assignedCycleCode: 'PGC Cycle 09/2026',
        agendaSequence: 3,
        readiness: 'Agenda Ready (V01)',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Assoc. Prof. Dr. Siti Hawa (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          endorsedAt: '09 Sep 2026',
          status: PdEndorsementStatus.pdEndorsed,
          comments: 'Supervisor change justification and handover report verified.',
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Senior Governance Officer (Puan Roslina)',
          verifiedAt: '10 Sep 2026',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
          notes: 'Supervision cap and clearance verified. Staged for PGC Cycle 09/2026.',
        ),
        previousResearchTitle: 'Consumer Neuro-Marketing Adoption in Digital Retail Ecosystems',
        previousSupervisor: 'Prof. Dr. Ismail bin Zakaria',
        previousSupervisorRole: 'PENYELIA UTAMA',
        paper: const CommitteePaper(
          caseId: 'GOV-PGC-003',
          candidateName: 'Nursyahirah binti Radzi',
          candidateId: 'CAND-8806',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR02 Change of Supervisor',
          paperTitle: 'Kertas Bil. 03/09/2026: Permohonan Pertukaran Penyelia Utama',
          previousResearchTitle: 'Consumer Neuro-Marketing Adoption in Digital Retail Ecosystems',
          approvedResearchTitle: 'Educational Technology Adoption in Digital Learning Environments',
          previousSupervisor: 'Prof. Dr. Ismail bin Zakaria',
          previousSupervisorRole: 'PENYELIA UTAMA',
          supervisors: [
            AcademicSupervisor(
              name: 'Assoc. Prof. Dr. Lee Kuan Yew',
              role: 'PENYELIA UTAMA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'kylee@oum.edu.my',
              qualification: 'PhD in Educational Technology (NUS)',
              expertise: 'Educational Technology, Digital Pedagogies',
              expertiseKeywords: ['Digital Pedagogies', 'EdTech Analytics'],
              mainSupervisionCount: 2,
              coSupervisionCount: 1,
              appointmentSource: 'CADANGAN ASAL CALON',
            ),
          ],
          academicJustification: 'Previous supervisor relocated abroad. Handover report verified by Dean of FoE.',
          facultyRecommendation: 'PGC and Dean recommend approval of replacement supervisor.',
          administrativeVerification: 'Incoming supervisor load verified compliant.',
          governanceRemarks: 'Formal PGR02 handover report signed and authenticated.',
          version: 'V01',
          status: 'Draft',
          publicationState: 'Published for PGC Pre-Read',
          generatedDate: '12 Sep 2026, 03:00 PM',
        ),
      ),

      // Category 3: Proposal Defence Assessor Appointment (PGR12-1) - 2 cases
      GovernanceCase(
        id: 'GOV-PGC-004',
        candidateId: 'CAND-8804',
        candidateName: 'Farid bin Zainal',
        programme: 'Doctor of Education',
        programmeShortForm: 'EDD',
        intake: '202309',
        repeatExamIndicator: 'RE-PD',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR12-1',
        orbitCaseRef: 'ORB-2026-FED-0188',
        submissionDate: '01 Sep 2026',
        stage: GovernanceStage.pgcScheduled,
        verificationStatus: '100% Verified in M02 (7/7 Checks)',
        currentOwner: 'Nor Munira Binti Mahmood',
        backupOwner: 'Muhammad Azrul Bin Mosri',
        team: 'Progressions & Candidature Support',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 14,
        assignedCycleCode: 'PGC Cycle 09/2026',
        agendaSequence: 4,
        readiness: 'Agenda Ready (V01)',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Assoc. Prof. Dr. Siti Hawa (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Education',
          faculty: 'Faculty of Education (FoE)',
          endorsedAt: '31 Aug 2026',
          status: PdEndorsementStatus.pdEndorsed,
          comments: 'Proposal defence assessor pool vetted and endorsed.',
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Senior Governance Officer (Puan Roslina)',
          verifiedAt: '01 Sep 2026',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
          notes: 'Assessor criteria and non-conflict authenticated. Staged for PGC Cycle 09/2026.',
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-PGC-004',
          candidateName: 'Farid bin Zainal',
          candidateId: 'CAND-8804',
          programme: 'Doctor of Education',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR12-1 Proposal Defence Application',
          paperTitle: 'Kertas Bil. 04/09/2026: Pelantikan Panel Penilai Proposal Defence',
          approvedResearchTitle: 'Federated Learning Pedagogies for Privacy-Preserving Higher Education',
          researchAbstract:
              'Kajian ini menyiasat integrasi pedagogi pembelajaran bersekutu (federated learning) dalam persekitaran pendidikan tinggi untuk memelihara privasi data pelajar sambil membolehkan analisis pembelajaran kolaboratif merentas institusi...',
          supervisors: [
            AcademicSupervisor(
              name: 'Assoc. Prof. Dr. Hamdan bin Ali',
              role: 'PENYELIA UTAMA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'hamdan@oum.edu.my',
              qualification: 'PhD in Educational Informatics (UTM)',
              expertise: 'Educational Informatics, Learning Technologies',
              expertiseKeywords: ['Healthcare Informatics'],
              mainSupervisionCount: 3,
              coSupervisionCount: 0,
            ),
          ],
          assessorProposalPool: [
            ExaminerNominee(
              name: 'Prof. Dr. Azman bin Kassim',
              role: 'Penilai Luar',
              institution: 'Universiti Teknologi Malaysia',
              designation: 'Professor of Educational AI',
              qualification: 'PhD in AI & Education (Imperial)',
              expertise: 'Artificial Intelligence in Education, Learning Analytics',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/akassim_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Prof. Dr. Norazah Mohd Nordin',
              role: 'Penilai Luar',
              institution: 'Universiti Kebangsaan Malaysia',
              designation: 'Professor of Educational Technology',
              qualification: 'PhD in Educational Technology (UKM)',
              expertise: 'Digital Pedagogies, Learning Analytics & Intelligent Classrooms',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/norazah_v01.pdf',
            ),
          ],
          examinerNominees: const [],
          academicJustification: 'Proposal completed with distinction in literature synthesis and method validation.',
          facultyRecommendation: 'Faculty Dean endorsed panel for PGC Cycle 09/2026 consideration.',
          administrativeVerification: 'Nominees confirmed available and non-conflicting.',
          governanceRemarks: 'Turnitin similarity 9% satisfies institutional requirement.',
          version: 'V01',
          status: 'Draft',
          publicationState: 'Published for PGC Pre-Read',
          generatedDate: '05 Sep 2026, 10:00 AM',
          finalisedDate: null,
          finalisedBy: null,
          isLocked: false,
        ),
      ),
      GovernanceCase(
        id: 'GOV-PGC-005',
        candidateId: 'CAND-8802',
        candidateName: 'Tan Wei Ming',
        programme: 'Doctor of Education',
        programmeShortForm: 'EDD',
        intake: '202409',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR12-1',
        orbitCaseRef: 'ORB-2026-FED-0341',
        submissionDate: '05 Sep 2026',
        stage: GovernanceStage.pgcScheduled,
        verificationStatus: '100% Verified in M02 (7/7 Checks)',
        currentOwner: 'Muhammad Azrul Bin Mosri',
        backupOwner: 'Nor Munira Binti Mahmood',
        team: 'Progressions & Candidature Support',
        managerOversight: 'Prototype Senior Officer E',
        ageDays: 12,
        assignedCycleCode: 'PGC Cycle 09/2026',
        agendaSequence: 5,
        readiness: 'Agenda Ready (V01)',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Assoc. Prof. Dr. Siti Hawa (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Education',
          faculty: 'Faculty of Education (FoE)',
          endorsedAt: '04 Sep 2026',
          status: PdEndorsementStatus.pdEndorsed,
          comments: 'Proposal defence assessor panel endorsed.',
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Senior Governance Officer (Puan Roslina)',
          verifiedAt: '05 Sep 2026',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
          notes: 'Assessor eligibility verified. Staged for PGC Cycle 09/2026.',
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-PGC-005',
          candidateName: 'Tan Wei Ming',
          candidateId: 'CAND-8802',
          programme: 'Doctor of Education',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR12-1 Proposal Defence Application',
          paperTitle: 'Kertas Bil. 05/09/2026: Pelantikan Panel Penilai Seminar Proposal Defence',
          approvedResearchTitle: 'Educational Leadership Resilience in ASEAN Post-Disruption Schools',
          researchAbstract:
              'Kajian ini menyelidik daya tahan kepimpinan pendidikan di sekolah-sekolah pasca gangguan di rantau ASEAN, dengan tumpuan kepada amalan kepimpinan adaptif, pengurusan krisis institusi, dan strategi pengupayaan pedagogi transformasional berasaskan teknologi.',
          supervisors: [
            AcademicSupervisor(
              name: 'Prof. Dr. Ramli bin Ahmad',
              role: 'PENYELIA UTAMA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'ramli@oum.edu.my',
              qualification: 'PhD in Educational Management (Manchester)',
              expertise: 'School Management, Strategic Planning',
              expertiseKeywords: ['School Leadership', 'Strategic Planning'],
              mainSupervisionCount: 4,
              coSupervisionCount: 1,
            ),
          ],
          assessorProposalPool: [
            ExaminerNominee(
              name: 'Prof. Dr. David Wong',
              role: 'Penilai Luar',
              institution: 'Universiti Putra Malaysia',
              designation: 'Professor of Educational Leadership',
              qualification: 'PhD in Educational Leadership (NUS)',
              expertise: 'Educational Leadership, School Management',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/dwong_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Prof. Madya Dr. Roslan bin Samsudin',
              role: 'Penilai Luar',
              institution: 'Universiti Sains Malaysia',
              designation: 'Associate Professor of School Leadership',
              qualification: 'PhD in Educational Leadership (USM)',
              expertise: 'School Strategic Management, Transformational Education',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/roslan_v01.pdf',
            ),
          ],
          examinerNominees: const [],
          academicJustification: 'Proposal draft verified by Main Supervisor. Turnitin score 12% compliant.',
          facultyRecommendation: 'Faculty Dean (FoE) endorses proposed assessor panel.',
          administrativeVerification: 'Assessor eligibility criteria and COI declarations fully authenticated.',
          governanceRemarks: 'Title is 9 words, satisfying 16-word limit.',
          version: 'V01',
          status: 'Draft',
          publicationState: 'Published for PGC Pre-Read',
          generatedDate: '08 Sep 2026, 11:00 AM',
        ),
      ),

      // Category 4: Viva Voce Examiner Appointment (PGR12-2) - 2 cases
      GovernanceCase(
        id: 'GOV-PGC-006',
        candidateId: 'CAND-8803',
        candidateName: 'Kavitha a/p Subramaniam',
        programme: 'Doctor of Philosophy (Education)',
        programmeShortForm: 'PHD (EDU)',
        intake: '202301',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR12-2',
        orbitCaseRef: 'ORB-2026-FED-0209',
        submissionDate: '03 Sep 2026',
        stage: GovernanceStage.pgcScheduled,
        verificationStatus: '100% Verified in M02 (8/8 Checks)',
        currentOwner: 'Nor Munira Binti Mahmood',
        backupOwner: 'Siti Aminah binti Razali (Temp)',
        team: 'Examinations & Governance Secretariat',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 13,
        assignedCycleCode: 'PGC Cycle 09/2026',
        agendaSequence: 6,
        readiness: 'Agenda Ready (V01)',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Assoc. Prof. Dr. Siti Hawa (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          endorsedAt: '02 Sep 2026',
          status: PdEndorsementStatus.pdEndorsed,
          comments: 'Viva examination panel vetted and endorsed for PGC Cycle 09/2026.',
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Senior Governance Officer (Puan Roslina)',
          verifiedAt: '03 Sep 2026',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
          notes: 'Pre-viva requirements cleared. Staged for PGC Cycle 09/2026.',
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-PGC-006',
          candidateName: 'Kavitha a/p Subramaniam',
          candidateId: 'CAND-8803',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR12-2 Viva Voce Application',
          paperTitle: 'Kertas Bil. 06/09/2026: Pelantikan Panel Pemeriksa Viva Voce',
          approvedResearchTitle: 'Deep Learning for Automated Anomaly Detection in STEM Classrooms',
          researchAbstract: 'This research develops a multi-modal computer vision and deep sequence neural architecture to detect student disengagement and collaborative anomalies in digital STEM learning environments. Empirical evaluations across 24 Malaysian secondary classrooms demonstrate high classification reliability and pedagogical utility.',
          supervisors: [
            AcademicSupervisor(
              name: 'Assoc. Prof. Dr. Hamdan bin Ali',
              role: 'PENYELIA UTAMA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'hamdan@oum.edu.my',
              qualification: 'PhD in Educational Informatics (UTM)',
              expertise: 'Educational Informatics, STEM Pedagogies',
              expertiseKeywords: ['STEM Education', 'Deep Learning'],
              mainSupervisionCount: 3,
              coSupervisionCount: 0,
            ),
          ],
          examinerNominees: [
            ExaminerNominee(
              name: 'Assoc. Prof. Dr. Zulkifli bin Ismail',
              role: 'Internal Examiner',
              institution: 'Open University Malaysia',
              designation: 'Associate Professor',
              qualification: 'PhD in Science Education (UTM)',
              expertise: 'Science Education, Educational Assessment',
              appointmentSource: 'LANTIKAN PD',
              isExternal: false,
              isPdContinuity: true,
              nominationStatus: 'DIPERAKUKAN PGC',
            ),
            ExaminerNominee(
              name: 'Prof. Ir. Dr. Charles Tan',
              role: 'External Examiner 1',
              institution: 'Universiti Sains Malaysia',
              designation: 'Professor of STEM Pedagogies',
              qualification: 'PhD in Education Technology (NTU)',
              expertise: 'STEM Pedagogies, Digital Learning Architecture',
              isExternal: true,
              appointmentSource: 'LANTIKAN PD',
              isPdContinuity: true,
              nominationStatus: 'DIPERAKUKAN PGC',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/ctan_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Prof. Dr. Halimah binti Hassan',
              role: 'External Examiner 2',
              institution: 'Universiti Kebangsaan Malaysia',
              designation: 'Professor of Educational Systems',
              qualification: 'PhD in Education (UM)',
              expertise: 'Educational Systems Reliability & Evaluation',
              isExternal: true,
              appointmentSource: 'LANTIKAN PD',
              isNotApplicable: false,
              isPdContinuity: true,
              nominationStatus: 'DIPERAKUKAN PGC',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/hhassan_v01.pdf',
            ),
          ],
          academicJustification: 'Full thesis submitted and reviewed by supervisory committee. Turnitin 9%.',
          facultyRecommendation: 'FoE Postgraduate Board recommends appointed examiners.',
          administrativeVerification: 'Publication criteria satisfied with 1 Scopus-indexed paper.',
          governanceRemarks: 'Passed Proposal Defence in Semester Jan 2026.',
          version: 'V01',
          status: 'Draft',
          publicationState: 'Published for PGC Pre-Read',
          generatedDate: '06 Sep 2026, 02:15 PM',
        ),
      ),
      GovernanceCase(
        id: 'GOV-PGC-007',
        candidateId: 'CAND-8808',
        candidateName: 'Ahmad Danial bin Yusof',
        programme: 'Doctor of Education',
        programmeShortForm: 'EDD',
        intake: '202209',
        repeatExamIndicator: 'RE-VIVA',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR12-2',
        orbitCaseRef: 'ORB-2026-FED-0199',
        submissionDate: '02 Sep 2026',
        stage: GovernanceStage.pgcScheduled,
        verificationStatus: '100% Verified in M02 (8/8 Checks)',
        currentOwner: 'Siti Aminah binti Razali (Temp)',
        backupOwner: 'Nor Munira Binti Mahmood',
        team: 'Examinations & Governance Secretariat',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 15,
        assignedCycleCode: 'PGC Cycle 09/2026',
        agendaSequence: 7,
        readiness: 'Agenda Ready (V01)',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Assoc. Prof. Dr. Siti Hawa (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Education',
          faculty: 'Faculty of Education (FoE)',
          endorsedAt: '01 Sep 2026',
          status: PdEndorsementStatus.pdEndorsed,
          comments: 'Viva voce examiner appointments endorsed.',
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Senior Governance Officer (Puan Roslina)',
          verifiedAt: '02 Sep 2026',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
          notes: 'Pre-viva criteria authenticated. Staged for PGC Cycle 09/2026.',
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-PGC-007',
          candidateName: 'Ahmad Danial bin Yusof',
          candidateId: 'CAND-8808',
          programme: 'Doctor of Education',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR12-2 Viva Voce Application',
          paperTitle: 'Kertas Bil. 07/09/2026: Pelantikan Panel Pemeriksa Viva Voce',
          approvedResearchTitle: 'Biodegradable Environmental Curricula in Malaysian Tropical Secondary Schools',
          supervisors: [
            AcademicSupervisor(
              name: 'Prof. Dr. Noraini binti Idris',
              role: 'Main Supervisor',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'noraini_idris@oum.edu.my',
              qualification: 'PhD in Science Education (Bristol)',
              expertise: 'Curriculum Development, Science Education',
              expertiseKeywords: ['Science Education', 'Curriculum Design'],
              mainSupervisionCount: 3,
              coSupervisionCount: 1,
            ),
          ],
          examinerNominees: [
            ExaminerNominee(
              name: 'Prof. Dr. Richard Evans',
              role: 'External Examiner',
              institution: 'Monash University Malaysia',
              designation: 'Professor of Environmental Education',
              qualification: 'PhD in Comparative Education (Cambridge)',
              expertise: 'Environmental Education, Tropical Curricula',
              isExternal: true,
              appointmentSource: 'LANTIKAN PD',
            ),
            ExaminerNominee(
              name: 'Dr. Shamsul Bahri',
              role: 'Internal Examiner',
              institution: 'Open University Malaysia',
              designation: 'Senior Lecturer',
              qualification: 'PhD in Science Pedagogy (UM)',
              expertise: 'Educational Testing, Science Pedagogy',
              appointmentSource: 'LANTIKAN PD',
            ),
            ExaminerNominee(
              name: 'Prof. Dr. Lee Chee Keong',
              role: 'External Examiner (Alternate)',
              institution: 'Universiti Malaya',
              designation: 'Professor of Education Technology',
              qualification: 'PhD in Higher Education (Imperial)',
              expertise: 'Green Educational Technologies',
              isNotApplicable: true,
            ),
          ],
          academicJustification: 'Full thesis submitted and verified with 2 Q1 journal publications.',
          facultyRecommendation: 'FoE Postgraduate Board strongly recommends nominated examiners.',
          administrativeVerification: 'Turnitin similarity index 8% authenticated.',
          governanceRemarks: 'All pre-viva requirements fulfilled.',
          version: 'V01',
          status: 'Draft',
          publicationState: 'Published for PGC Pre-Read',
          generatedDate: '05 Sep 2026, 03:30 PM',
        ),
      ),
      GovernanceCase(
        id: 'GOV-PGC-008',
        candidateId: 'CAND-8809',
        candidateName: 'Nurul Huda binti Mansor',
        programme: 'Doctor of Education',
        programmeShortForm: 'EDD',
        intake: '202501',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-FED-0158',
        submissionDate: '09 Sep 2026',
        stage: GovernanceStage.readyForMjpau,
        verificationStatus: 'PGC Endorsed (Cycle 09/2026)',
        pgcDecisionStatus: 'Diperakukan',
        pgcMeetingRef: 'Bil. 09/2026',
        mjpauMeetingRef: 'Bil. 09/2026',
        currentOwner: 'Nor Munira Binti Mahmood',
        backupOwner: 'Muhammad Azrul Bin Mosri',
        team: 'Postgraduate Admissions & Supervision',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 11,
        assignedCycleCode: 'PGC Cycle 09/2026',
        proposedCycleCode: 'MJPAU Cycle 09/2026',
        agendaSequence: 8,
        readiness: 'Ready for Staging',
        pgcDecisionSnapshot: const PgcDecisionSnapshot(
          cycleCode: 'PGC Cycle 09/2026',
          decision: 'Approved',
          decisionNotes: 'Penyeliaan diluluskan sebulat suara oleh jawatankuasa PGC.',
          decisionDate: '09 Sep 2026',
          recordedBy: 'Senior Governance Officer (Puan Roslina)',
          verifiedBy: 'Assoc. Prof. Dr. Siti Hawa (Program Director)',
          snapshotTimestamp: '2026-09-09T14:30:00Z',
          isLocked: true,
        ),
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Assoc. Prof. Dr. Siti Hawa (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Education',
          faculty: 'Faculty of Education (FoE)',
          endorsedAt: '08 Sep 2026',
          status: PdEndorsementStatus.pdEndorsed,
          comments: 'Supervisory suitability verified.',
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Senior Governance Officer (Puan Roslina)',
          verifiedAt: '09 Sep 2026',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
          notes: 'All checks cleared. Staged for PGC Cycle 09/2026.',
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-PGC-008',
          candidateName: 'Nurul Huda binti Mansor',
          candidateId: 'CAND-8809',
          programme: 'Doctor of Education',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR01 Supervisor Nomination',
          paperTitle: 'Kertas Bil. 08/09/2026: Pelantikan Penyelia Utama',
          approvedResearchTitle: 'Developing Blended Learning Competency Models for In-Service Teachers',
          supervisors: [
            AcademicSupervisor(
              name: 'Prof. Dr. Siti Mariam binti Abdullah',
              role: 'Main Supervisor',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'mariam@oum.edu.my',
              qualification: 'PhD in Educational Leadership (UM)',
              expertise: 'Teacher Training, Blended Learning Competencies',
              expertiseKeywords: ['Teacher Training', 'Blended Learning'],
              mainSupervisionCount: 3,
              coSupervisionCount: 2,
            ),
          ],
          academicJustification: 'Candidate demonstrates strong pedagogical background in in-service training.',
          facultyRecommendation: 'FoE Dean & Postgraduate Committee endorse proposal.',
          administrativeVerification: 'Supervisory load verified compliant.',
          governanceRemarks: 'Title is 9 words, satisfying 16-word limit.',
          version: 'V01',
          status: 'Diperakukan',
          publicationState: 'Published for PGC Pre-Read',
          isLocked: true,
          generatedDate: '10 Sep 2026, 11:15 AM',
        ),
      ),
      GovernanceCase(
        id: 'GOV-PGC-009',
        candidateId: 'CAND-8810',
        candidateName: 'Kamarul Ariffin bin Daud',
        programme: 'Doctor of Philosophy (Education)',
        programmeShortForm: 'PHD (EDU)',
        intake: '202401',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR02',
        orbitCaseRef: 'ORB-2026-FED-0312',
        submissionDate: '08 Sep 2026',
        stage: GovernanceStage.pgcScheduled,
        verificationStatus: '100% Verified in M02 (6/6 Checks)',
        currentOwner: 'Muhammad Azrul Bin Mosri',
        backupOwner: 'Nor Munira Binti Mahmood',
        team: 'Progressions & Candidature Support',
        managerOversight: 'Prototype Senior Officer E',
        ageDays: 12,
        assignedCycleCode: 'PGC Cycle 09/2026',
        agendaSequence: 9,
        readiness: 'Agenda Ready (V01)',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Assoc. Prof. Dr. Siti Hawa (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          endorsedAt: '07 Sep 2026',
          status: PdEndorsementStatus.pdEndorsed,
          comments: 'Replacement supervisor endorsed.',
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Senior Governance Officer (Puan Roslina)',
          verifiedAt: '08 Sep 2026',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
          notes: 'Supervision load verified. Staged for PGC Cycle 09/2026.',
        ),
        previousResearchTitle: 'Sustainable Educational Practices in Distance Learning Models',
        previousSupervisor: 'Prof. Dr. Ismail bin Zakaria',
        previousSupervisorRole: 'PENYELIA UTAMA',
        paper: const CommitteePaper(
          caseId: 'GOV-PGC-009',
          candidateName: 'Kamarul Ariffin bin Daud',
          candidateId: 'CAND-8810',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR02 Change of Supervisor',
          paperTitle: 'Kertas Bil. 09/09/2026: Permohonan Pertukaran Penyelia Utama',
          previousResearchTitle: 'Sustainable Educational Practices in Distance Learning Models',
          approvedResearchTitle: 'Inclusive Pedagogy Frameworks for Online Vocational Education',
          previousSupervisor: 'Prof. Dr. Ismail bin Zakaria',
          previousSupervisorRole: 'PENYELIA UTAMA',
          supervisors: [
            AcademicSupervisor(
              name: 'Assoc. Prof. Dr. Lee Kuan Yew',
              role: 'PENYELIA UTAMA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'kylee@oum.edu.my',
              qualification: 'PhD in Educational Technology (NUS)',
              expertise: 'Online Vocational Pedagogy, Inclusive Education',
              expertiseKeywords: ['Inclusive Education', 'Vocational Pedagogy'],
              mainSupervisionCount: 2,
              coSupervisionCount: 2,
              appointmentSource: 'CADANGAN ASAL CALON',
            ),
          ],
          academicJustification: 'Previous supervisor on medical sabbatical. Handover report verified by Dean.',
          facultyRecommendation: 'PGC and Dean recommend approval of replacement supervisor.',
          administrativeVerification: 'Incoming supervisor load verified compliant.',
          governanceRemarks: 'Formal PGR02 handover report signed and authenticated.',
          version: 'V01',
          status: 'Draft',
          publicationState: 'Published for PGC Pre-Read',
          generatedDate: '10 Sep 2026, 02:00 PM',
        ),
      ),
      GovernanceCase(
        id: 'GOV-PGC-010',
        candidateId: 'CAND-8811',
        candidateName: 'Dr. Melissa Lee Siew Ling',
        programme: 'Doctor of Education',
        programmeShortForm: 'EDD',
        intake: '202309',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR12-2',
        orbitCaseRef: 'ORB-2026-FED-0177',
        submissionDate: '01 Sep 2026',
        stage: GovernanceStage.pgcScheduled,
        verificationStatus: '100% Verified in M02 (8/8 Checks)',
        currentOwner: 'Nor Munira Binti Mahmood',
        backupOwner: 'Siti Aminah binti Razali (Temp)',
        team: 'Examinations & Governance Secretariat',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 16,
        assignedCycleCode: 'PGC Cycle 09/2026',
        agendaSequence: 10,
        readiness: 'Agenda Ready (V01)',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Assoc. Prof. Dr. Siti Hawa (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Education',
          faculty: 'Faculty of Education (FoE)',
          endorsedAt: '31 Aug 2026',
          status: PdEndorsementStatus.pdEndorsed,
          comments: 'Viva panel nominations vetted and endorsed.',
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Senior Governance Officer (Puan Roslina)',
          verifiedAt: '01 Sep 2026',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
          notes: 'Pre-viva checklist verified. Staged for PGC Cycle 09/2026.',
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-PGC-010',
          candidateName: 'Dr. Melissa Lee Siew Ling',
          candidateId: 'CAND-8811',
          programme: 'Doctor of Education',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR12-2 Viva Voce Application',
          paperTitle: 'Kertas Bil. 10/09/2026: Pelantikan Panel Pemeriksa Viva Voce',
          approvedResearchTitle: 'Transformational Leadership Styles in International School Curricula',
          supervisors: [
            AcademicSupervisor(
              name: 'Prof. Dr. Ahmad Zakaria',
              role: 'Main Supervisor',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'ahmad_zakaria@oum.edu.my',
              qualification: 'PhD in Education (UM)',
              expertise: 'International Education, Curriculum Leadership',
              expertiseKeywords: ['International Education', 'Curriculum Leadership'],
              mainSupervisionCount: 3,
              coSupervisionCount: 1,
            ),
          ],
          examinerNominees: [
            ExaminerNominee(
              name: 'Prof. Dr. Richard Evans',
              role: 'External Examiner',
              institution: 'Monash University Malaysia',
              designation: 'Professor of Education Leadership',
              qualification: 'PhD in Comparative Education (Oxford)',
              expertise: 'Leadership Models, International Schools',
              isExternal: true,
              appointmentSource: 'LANTIKAN PD',
            ),
            ExaminerNominee(
              name: 'Dr. Salimah binti Omar',
              role: 'Internal Examiner',
              institution: 'Open University Malaysia',
              designation: 'Senior Lecturer',
              qualification: 'PhD in Education Pedagogy (UKM)',
              expertise: 'Curriculum Implementation, Educational Pedagogy',
              appointmentSource: 'LANTIKAN PD',
            ),
            ExaminerNominee(
              name: 'Dr. Kenneth Tan',
              role: 'Internal Examiner (Alternate)',
              institution: 'Open University Malaysia',
              designation: 'Senior Lecturer',
              qualification: 'PhD in Educational Assessment (USM)',
              expertise: 'Assessment in Higher Education',
              isNotApplicable: true,
            ),
          ],
          academicJustification: 'Full doctoral thesis submitted with 2 Scopus Q1 journal articles.',
          facultyRecommendation: 'FED Postgraduate Board strongly recommends nominated examiners.',
          administrativeVerification: 'Turnitin similarity 7% verified.',
          governanceRemarks: 'All pre-viva progression criteria cleared in M02.',
          version: 'V01',
          status: 'Draft',
          publicationState: 'Published for PGC Pre-Read',
          generatedDate: '04 Sep 2026, 04:00 PM',
        ),
      ),

      // 2b. Scheduled PGC Agenda Cases — PGC Circular Resolution (FTAS & FCA)
      GovernanceCase(
        id: 'GOV-PGC-011',
        candidateId: 'CAND-8812',
        candidateName: 'Syed Farhan bin Syed Ali',
        programme: 'Doctor of Philosophy (Science)',
        programmeShortForm: 'PHD (SC)',
        intake: '202409',
        faculty: 'Faculty of Technology and Applied Sciences (FTAS)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-FTAS-0199',
        submissionDate: '03 Sep 2026',
        stage: GovernanceStage.pgcScheduled,
        verificationStatus: '100% Verified in M02 (6/6 Checks)',
        currentOwner: 'Nor Munira Binti Mahmood',
        backupOwner: 'Siti Aminah binti Razali (Temp)',
        team: 'Postgraduate Admissions & Supervision',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 14,
        assignedCycleCode: 'PGC Cycle 09/2026',
        agendaSequence: 11,
        readiness: 'Agenda Ready (Circular V01)',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Assoc. Prof. Dr. Noor Aini (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Science)',
          faculty: 'Faculty of Technology and Applied Sciences (FTAS)',
          endorsedAt: '02 Sep 2026',
          status: PdEndorsementStatus.pdEndorsed,
          comments: 'Supervisors vetted and endorsed for FTAS circular resolution.',
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Senior Governance Officer (Puan Roslina)',
          verifiedAt: '03 Sep 2026',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
          notes: 'Administrative and COI checks cleared. Staged for Circular Resolution.',
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-PGC-011',
          candidateName: 'Syed Farhan bin Syed Ali',
          candidateId: 'CAND-8812',
          programme: 'Doctor of Philosophy (Science)',
          faculty: 'Faculty of Technology and Applied Sciences (FTAS)',
          applicationType: 'PGR01 Supervisor Nomination',
          paperTitle: 'Kertas Bil. 11/09/2026: Pelantikan Penyelia Utama dan Penyelia Bersama',
          approvedResearchTitle: 'Federated Edge Learning Architectures for Privacy-Preserving Health IoT',
          publicationState: 'Circular Resolution Open',
          supervisors: [
            AcademicSupervisor(
              name: 'Assoc. Prof. Dr. Harun bin Ahmad',
              role: 'PENYELIA UTAMA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'harun_ahmad@oum.edu.my',
              qualification: 'PhD in Computer Science (UTM)',
              expertise: 'Edge Computing, Distributed Systems',
              expertiseKeywords: ['Edge Computing', 'IoT Architectures'],
              mainSupervisionCount: 2,
              coSupervisionCount: 1,
              appointmentSource: 'CADANGAN ASAL CALON',
            ),
            AcademicSupervisor(
              name: 'Dr. Wendy Lim',
              role: 'PENYELIA BERSAMA',
              affiliation: 'External',
              institutionName: 'Universiti Sains Malaysia',
              email: 'wendylim@usm.my',
              qualification: 'PhD in Information Security (USM)',
              expertise: 'Health IoT Security, Privacy-Preserving AI',
              expertiseKeywords: ['Health IoT Security', 'Privacy-Preserving AI'],
              mainSupervisionCount: 0,
              coSupervisionCount: 2,
              appointmentSource: 'CADANGAN ASAL CALON',
              isExternal: true,
            ),
          ],
          academicJustification: 'Proposed supervisory pair offers specialized expertise in health IoT architecture and distributed AI privacy.',
          facultyRecommendation: 'FTAS Postgraduate Committee circular paper recommended for approval.',
          administrativeVerification: 'Supervisory load verified within institutional caps.',
          governanceRemarks: 'All 6 checkpoints authenticated.',
          version: 'V01',
          status: 'Draft',
          generatedDate: '03 Sep 2026, 09:30 AM',
        ),
        circularResolution: const CircularResolutionState(
          caseId: 'GOV-PGC-011',
          cycleCode: 'PGC Cycle 09/2026',
          votingOpenedAt: '03 Sep 2026, 10:00 AM',
          votingDeadline: '10 Sep 2026, 05:00 PM',
          votes: [
            CircularVoteRecord(
              memberId: 'MEM-001',
              memberName: 'Prof. Dr. Mansor Fadzil',
              memberRole: 'PGC Chair / Dean',
              voteOption: CircularVoteOption.agree,
              comment: 'Strong proposal and credible external co-supervisor.',
              timestamp: '04 Sep 2026, 11:20 AM',
            ),
            CircularVoteRecord(
              memberId: 'MEM-002',
              memberName: 'Assoc. Prof. Dr. Siti Mariam',
              memberRole: 'Internal Member',
              voteOption: CircularVoteOption.agreeWithAmendment,
              comment: 'Please ensure USM institutional MoU/consent letter for Dr. Wendy Lim is filed before student registration.',
              timestamp: '04 Sep 2026, 02:45 PM',
            ),
            CircularVoteRecord(
              memberId: 'MEM-003',
              memberName: 'Assoc. Prof. Dr. Harun bin Ahmad',
              memberRole: 'Proposed Main Supervisor',
              isRecused: true,
              recusalReason: 'Conflict of Interest (Nominated as Main Supervisor)',
              timestamp: '03 Sep 2026, 10:15 AM',
            ),
            CircularVoteRecord(
              memberId: 'MEM-004',
              memberName: 'Dr. Salimah binti Omar',
              memberRole: 'Internal Member',
              voteOption: CircularVoteOption.agree,
              comment: 'Approved.',
              timestamp: '05 Sep 2026, 09:10 AM',
            ),
            CircularVoteRecord(
              memberId: 'MEM-005',
              memberName: 'Dr. Kenneth Tan',
              memberRole: 'Internal Member',
            ),
          ],
        ),
      ),
      GovernanceCase(
        id: 'GOV-PGC-012',
        candidateId: 'CAND-8813',
        candidateName: 'Tan Siew Ling',
        programme: 'Doctor of Philosophy (Information Technology)',
        programmeShortForm: 'PHD (IT)',
        intake: '202401',
        faculty: 'Faculty of Computing and Analytics (FCA)',
        applicationType: 'PGR12-1',
        orbitCaseRef: 'ORB-2026-FCA-0087',
        submissionDate: '04 Sep 2026',
        stage: GovernanceStage.readyForPgc,
        verificationStatus: 'OUMGC Verified — Ready for PGC',
        currentOwner: 'Nor Munira Binti Mahmood',
        backupOwner: 'Muhammad Azrul Bin Mosri',
        team: 'Examinations & Governance Secretariat',
        managerOversight: 'Prototype Senior Officer E',
        ageDays: 13,
        proposedCycleCode: 'PGC Cycle 09/2026',
        readiness: 'Ready for Staging',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Assoc. Prof. Dr. Wong (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Information Technology)',
          faculty: 'Faculty of Computing and Analytics (FCA)',
          endorsedAt: '03 Sep 2026',
          status: PdEndorsementStatus.pdEndorsed,
          comments: 'All 3 external PhD assessor nominations vetted and endorsed for PGC.',
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Senior Governance Officer (Puan Roslina)',
          verifiedAt: '04 Sep 2026',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
          notes: 'All M02 administrative checks and 3 external PhD assessor CVs verified.',
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-PGC-012',
          candidateName: 'Tan Siew Ling',
          candidateId: 'CAND-8813',
          programme: 'Doctor of Philosophy (Information Technology)',
          faculty: 'Faculty of Computing and Analytics (FCA)',
          applicationType: 'PGR12-1 Proposal Defence Application',
          paperTitle: 'Kertas Bil. 12/09/2026: Pelantikan Penilai Proposal Defense',
          approvedResearchTitle: 'Predictive Churn Modelling in Subscription Streaming Services using Hybrid Graph Networks',
          publicationState: 'Draft',
          supervisors: [
            AcademicSupervisor(
              name: 'Prof. Dr. David Wong',
              role: 'Main Supervisor',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'dwong@oum.edu.my',
              qualification: 'PhD in Data Science (NUS)',
              expertise: 'Graph Machine Learning, Predictive Analytics',
              expertiseKeywords: ['Graph Networks', 'Predictive Analytics'],
              mainSupervisionCount: 3,
              coSupervisionCount: 1,
            ),
          ],
          assessorProposalPool: [
            ExaminerNominee(
              name: 'Prof. Dr. Lee Chee Keong',
              role: 'Penilai Luar',
              institution: 'Universiti Malaya',
              designation: 'Professor of Computer Science',
              qualification: 'PhD in AI (Imperial)',
              expertise: 'Graph Representation Learning, Big Data Analytics',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/cklee_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Prof. Madya Dr. Azman bin Kassim',
              role: 'Penilai Luar',
              institution: 'Universiti Teknologi Malaysia',
              designation: 'Associate Professor of Data Engineering',
              qualification: 'PhD in Data Mining (UTM)',
              expertise: 'Streaming Analytics, Graph Data Mining',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/akassim_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Assoc. Prof. Dr. Nurulhuda binti Firdaus',
              role: 'Penilai Luar',
              institution: 'Universiti Kebangsaan Malaysia (UKM)',
              designation: 'Associate Professor of Data Science',
              qualification: 'PhD in Machine Learning (Manchester)',
              expertise: 'Predictive Churn Modelling, Temporal Graph Networks',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/nfirdaus_v01.pdf',
            ),
          ],
          examinerNominees: [
            ExaminerNominee(
              name: 'Prof. Dr. Lee Chee Keong',
              role: 'Penilai Luar',
              institution: 'Universiti Malaya',
              designation: 'Professor of Computer Science',
              qualification: 'PhD in AI (Imperial)',
              expertise: 'Graph Representation Learning, Big Data Analytics',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/cklee_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Prof. Madya Dr. Azman bin Kassim',
              role: 'Penilai Luar',
              institution: 'Universiti Teknologi Malaysia',
              designation: 'Associate Professor of Data Engineering',
              qualification: 'PhD in Data Mining (UTM)',
              expertise: 'Streaming Analytics, Graph Data Mining',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/akassim_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Dr. Rahimah binti Othman',
              role: 'Penilai Dalam',
              institution: 'Open University Malaysia',
              designation: 'Senior Lecturer',
              qualification: 'PhD in Information Systems (UKM)',
              expertise: 'Applied Predictive Analytics',
              isExternal: false,
              appointmentSource: 'LANTIKAN BAHARU',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
            ),
          ],
          academicJustification: 'Proposal completed. Nominated assessors are leading scholars in graph analytics.',
          facultyRecommendation: 'FCA Dean circular endorsement requested.',
          administrativeVerification: 'COI cleared for all nominated assessors.',
          governanceRemarks: 'All M02 checks verified.',
          version: 'V01',
          status: 'Draft',
          generatedDate: '04 Sep 2026, 11:00 AM',
        ),
      ),

      // 3. Ready for MJPAU (4 cases across faculties)
      GovernanceCase(
        id: 'GOV-MJPAU-001',
        candidateId: 'CAND-8841',
        candidateName: 'Ahmad bin Abdullah',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-FED-0095',
        submissionDate: '15 Aug 2026',
        stage: GovernanceStage.mjpauApprovedAwaitingExecution,
        verificationStatus: 'PGC Endorsed (Cycle 08/2026)',
        pgcDecisionStatus: 'Diperakukan',
        mjpauSubmissionStatus: 'Diluluskan',
        isLegacyMigrated: true,
        legacyMigrationSource: 'Cycle 08/2026 Historical Archive',
        pgcMeetingRef: 'Bil. 08/2026',
        mjpauMeetingRef: 'Bil. 08/2026',
        currentOwner: 'Muhammad Azrul Bin Mosri',
        backupOwner: 'Nor Munira Binti Mahmood',
        team: 'Postgraduate Admissions & Supervision',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 20,
        assignedCycleCode: 'MJPAU Cycle 08/2026',
        proposedCycleCode: 'MJPAU Cycle 08/2026',
        readiness: 'Completed',
        pgcDecisionSnapshot: const PgcDecisionSnapshot(
          cycleCode: 'PGC Cycle 08/2026',
          decision: 'Approved',
          decisionNotes: 'PGC recommends supervisory appointment for MJPAU endorsement.',
          decisionDate: '28 Aug 2026',
          recordedBy: 'Encik Hafiz bin Yusof',
          verifiedBy: 'Prof. Dr. Ahmad Zakaria (Dean)',
          snapshotTimestamp: '2026-08-28T11:45:00Z',
          isLocked: true,
        ),
        mjpauDecisionSnapshot: const MjpauDecisionSnapshot(
          caseId: 'GOV-MJPAU-001',
          mjpauCycle: 'MJPAU Cycle 08/2026',
          decision: 'Approved',
          decisionDate: '30 Aug 2026',
          recordedBy: 'Puan Roslina',
          verifiedBy: 'Prof. Dato’ Dr. Mansor Fadzil',
          sourcePaperVersion: 'V01',
          snapshotTimestamp: '2026-08-30T10:00:00Z',
          decisionNotes: 'Supervisory appointment endorsed without conditions.',
        ),
        mjpauMinutesRecord: const MjpauMinutesRecord(
          mjpauCycle: 'MJPAU Cycle 08/2026',
          mjpauMeetingDate: '30 Aug 2026',
          minutesReference: 'MIN-MJPAU-2026/08-01',
          dateReceived: '01 Sep 2026',
          decisionOutcome: 'Diluluskan',
          minutesExcerpt: 'Mesyuarat meluluskan pelantikan penyelia utama.',
          recordedBy: 'Puan Roslina',
          recordedTimestamp: '2026-09-01T09:00:00Z',
          verifiedBy: 'Prof. Dato’ Dr. Mansor Fadzil',
        ),
        operationalHandoff: const OperationalHandoff(
          id: 'HND-GOV-MJPAU-001',
          caseId: 'GOV-MJPAU-001',
          candidateName: 'Ahmad bin Abdullah',
          candidateId: 'CAND-8841',
          applicationType: 'PGR01',
          approvalDate: '30 Aug 2026',
          pgcCycle: 'PGC Cycle 08/2026',
          mjpauCycle: 'MJPAU Cycle 08/2026',
          finalGovernanceStatus: 'Approved',
          primaryOwner: 'Muhammad Azrul Bin Mosri',
          backupOwner: 'Nor Munira Binti Mahmood',
          operationalTeam: 'Postgraduate Admissions & Supervision',
          nextRequiredAction: 'Generate and issue appointment letter to Main Supervisor',
          handoffDate: '01 Sep 2026',
          executionStatus: 'Completed',
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-MJPAU-001',
          candidateName: 'Ahmad bin Abdullah',
          candidateId: 'CAND-8841',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR01 Supervisor Nomination',
          paperTitle: 'Kertas Cadangan MJPAU: Pengesahan Pelantikan Penyelia Utama',
          approvedResearchTitle: 'Pedagogical Shift in Micro-Credentials at Open Universities',
          supervisors: [
            AcademicSupervisor(
              name: 'Prof. Dr. Ramli bin Ahmad',
              role: 'Main Supervisor',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'ramli@oum.edu.my',
              qualification: 'PhD in Open Learning (Manchester)',
              expertiseKeywords: ['Micro-Credentials', 'Flexible Learning'],
              mainSupervisionCount: 4,
              coSupervisionCount: 1,
            ),
          ],
          academicJustification: 'Candidate research proposal validated. Main supervisor capacity approved by PGC.',
          facultyRecommendation: 'PGC Cycle 08/2026 formal recommendation submitted.',
          administrativeVerification: 'Supervisory load verified within institutional caps.',
          governanceRemarks: 'PGC snapshot attached without retyping.',
          version: 'V01',
          status: 'Diluluskan',
          isLocked: true,
          generatedDate: '01 Sep 2026, 09:00 AM',
        ),
      ),
      GovernanceCase(
        id: 'GOV-MJPAU-002',
        candidateId: 'CAND-8842',
        candidateName: 'Siti Sarah binti Idris',
        programme: 'Doctor of Philosophy (Business Administration)',
        faculty: 'Faculty of Business and Management (FBM)',
        applicationType: 'PGR02',
        orbitCaseRef: 'ORB-2026-FBM-0299',
        submissionDate: '18 Aug 2026',
        stage: GovernanceStage.readyForMjpau,
        verificationStatus: 'PGC Endorsed (Cycle 09/2026)',
        pgcDecisionStatus: 'Diperakukan',
        pgcMeetingRef: 'Bil. 09/2026',
        mjpauMeetingRef: 'Bil. 09/2026',
        currentOwner: 'Nor Munira Binti Mahmood',
        backupOwner: 'Siti Aminah binti Razali (Temp)',
        team: 'Progressions & Candidature Support',
        managerOversight: 'Prototype Senior Officer E (Delegated Operational Authority)',
        ageDays: 18,
        proposedCycleCode: 'MJPAU Cycle 09/2026',
        readiness: 'Ready for Staging',
        previousSupervisor: 'Prof. Dr. Ismail bin Zakaria',
        previousSupervisorRole: 'PENYELIA UTAMA',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Dr. Nusrah binti Samat (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Business Administration)',
          faculty: 'Faculty of Business and Management (FBM)',
          endorsedAt: '20 Aug 2026',
          status: PdEndorsementStatus.pdEndorsed,
          comments: 'Supervisor transition endorsed for continuity of research.',
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Senior Governance Officer (Puan Roslina)',
          verifiedAt: '22 Aug 2026',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
          notes: 'Handover documentation and incoming supervisor load verified.',
        ),
        pgcDecisionSnapshot: const PgcDecisionSnapshot(
          cycleCode: 'PGC Cycle 09/2026',
          decision: 'Approved',
          decisionNotes: 'Change of main supervisor approved following departure of previous faculty member.',
          decisionDate: '28 Aug 2026',
          recordedBy: 'Encik Hafiz bin Yusof',
          verifiedBy: 'Prof. Dr. Ahmad Zakaria (Dean)',
          snapshotTimestamp: '2026-08-28T11:50:00Z',
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-MJPAU-002',
          candidateName: 'Siti Sarah binti Idris',
          candidateId: 'CAND-8842',
          programme: 'Doctor of Philosophy (Business Administration)',
          faculty: 'Faculty of Business and Management (FBM)',
          applicationType: 'PGR02 Change of Supervisor',
          paperTitle: 'Kertas Cadangan MJPAU: Pertukaran Penyelia Utama',
          approvedResearchTitle: 'Consumer Neuro-Marketing Adoption in Digital Retail Ecosystems',
          previousSupervisor: 'Prof. Dr. Ismail bin Zakaria',
          previousSupervisorRole: 'PENYELIA UTAMA',
          supervisors: [
            AcademicSupervisor(
              name: 'Assoc. Prof. Dr. Siti Rahmah',
              role: 'PENYELIA UTAMA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'siti.rahmah@oum.edu.my',
              qualification: 'DBA (Melbourne), MBA (UM)',
              expertise: 'Digital Marketing, Strategic Management & Consumer Behaviour',
              expertiseKeywords: ['Neuro-Marketing', 'Digital Retail', 'Strategic Management'],
              mainSupervisionCount: 2,
              coSupervisionCount: 1,
              appointmentSource: 'CADANGAN ASAL CALON',
              isExternal: false,
              cvVersion: 'CV V02',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/siti_rahmah_v02.pdf',
            ),
          ],
          academicJustification: 'Handover report signed by outgoing supervisor. Incoming supervisor agrees to supervise.',
          facultyRecommendation: 'FBM Dean and PGC recommend approval.',
          administrativeVerification: 'Historical supervision records preserved.',
          governanceRemarks: 'PGC snapshot attached.',
          version: 'V01',
          status: 'Draft',
          generatedDate: '02 Sep 2026, 02:00 PM',
        ),
      ),
      GovernanceCase(
        id: 'GOV-MJPAU-003',
        candidateId: 'CAND-8843',
        candidateName: 'Ahmad Farhan bin Osman',
        programme: 'Doctor of Philosophy (Information Technology)',
        programmeShortForm: 'PHD (IT)',
        intake: '183',
        faculty: 'Faculty of Computing and Analytics (FCA)',
        applicationType: 'PGR12-1',
        orbitCaseRef: 'ORB-2026-FCA-0144',
        submissionDate: '12 Aug 2026',
        stage: GovernanceStage.readyForMjpau,
        verificationStatus: 'PGC Endorsed (Cycle 09/2026)',
        pgcDecisionStatus: 'Diperakukan',
        pgcMeetingRef: 'Bil. 09/2026',
        mjpauMeetingRef: 'Bil. 09/2026',
        currentOwner: 'Nor Munira Binti Mahmood',
        backupOwner: 'Muhammad Azrul Bin Mosri',
        team: 'Progressions & Candidature Support',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 24,
        proposedCycleCode: 'MJPAU Cycle 09/2026',
        readiness: 'Ready for Staging',
        mjpauSubmissionStatus: 'Eligible (Awaiting Selection)',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Assoc. Prof. Dr. Wong (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Information Technology)',
          faculty: 'Faculty of Computing and Analytics (FCA)',
          endorsedAt: '16 Aug 2026',
          status: PdEndorsementStatus.pdEndorsed,
          comments: 'Proposal defence readiness and 3 external PhD assessor nominations vetted.',
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Nor Munira Binti Mahmood',
          verifiedAt: '20 Aug 2026',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
          notes: 'All M02 administrative checks, Turnitin report, and panel COI declarations verified.',
        ),
        pgcDecisionSnapshot: const PgcDecisionSnapshot(
          cycleCode: 'PGC Cycle 09/2026',
          decision: 'Approved',
          decisionNotes: 'Proposal Defence supervisory & assessor panel endorsed by FCA PGC.',
          decisionDate: '28 Aug 2026',
          recordedBy: 'Encik Hafiz bin Yusof',
          verifiedBy: 'Prof. Dr. Nantha Kumar a/l Subramaniam (Dean, FCA)',
          snapshotTimestamp: '2026-08-28T12:00:00Z',
          isLocked: true,
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-MJPAU-003',
          candidateName: 'Ahmad Farhan bin Osman',
          candidateId: 'CAND-8843',
          programme: 'Doctor of Philosophy (Information Technology)',
          faculty: 'Faculty of Computing and Analytics (FCA)',
          applicationType: 'PGR12-1 Proposal Defence Application',
          paperTitle: 'Kertas Cadangan MJPAU: Pelantikan Penilai Proposal Defence',
          approvedResearchTitle: 'Quantum-Resilient Key Exchange in Edge Cloud Computing',
          researchAbstract: 'This research designs and validates a lattice-based post-quantum cryptographic key exchange protocol tailored for resource-constrained edge cloud computing nodes, evaluating latency, memory footprint, and resistance against quantum cryptanalysis.',
          supervisors: [
            AcademicSupervisor(
              name: 'Prof. Dr. David Wong',
              role: 'PENYELIA UTAMA',
              faculty: 'FCA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'dwong@oum.edu.my',
              qualification: 'PhD in Computer Science (NUS)',
              expertise: 'Post-Quantum Cryptography, Edge Cloud Security',
              expertiseKeywords: ['Post-Quantum Cryptography', 'Edge Computing'],
              mainSupervisionCount: 3,
              coSupervisionCount: 1,
              appointmentSource: 'LANTIKAN SEDIA ADA',
              isExternal: false,
            ),
            AcademicSupervisor(
              name: 'Dr. Faridah Binti Hassan',
              role: 'PENYELIA BERSAMA',
              faculty: 'FCA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'faridah_hassan@oum.edu.my',
              qualification: 'PhD in Applied Cryptography (UKM)',
              expertise: 'Lattice Cryptography, Network Security Protocols',
              expertiseKeywords: ['Lattice Cryptography', 'Key Exchange'],
              mainSupervisionCount: 1,
              coSupervisionCount: 2,
              appointmentSource: 'LANTIKAN SEDIA ADA',
              isExternal: false,
            ),
          ],
          assessorProposalPool: [
            ExaminerNominee(
              name: 'Prof. Dr. Ahmad Kamil bin Mahmud',
              role: 'Penilai Luar 1',
              institution: 'Universiti Putra Malaysia (UPM)',
              designation: 'Professor of Information Security',
              qualification: 'PhD in Cryptography (Royal Holloway)',
              expertise: 'Post-Quantum Cryptography, Key Exchange Protocols',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DIPERAKUKAN PGC',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/akmahmud_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Prof. Ts. Dr. Rabiah binti Ahmad',
              role: 'Penilai Luar 2',
              institution: 'Universiti Tun Hussein Onn Malaysia (UTHM)',
              designation: 'Professor of Cybersecurity',
              qualification: 'PhD in Information Security (UTM)',
              expertise: 'Edge Cloud Security, Cryptographic Engineering',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DIPERAKUKAN PGC',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/rahmad_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Assoc. Prof. Dr. Roshidi bin Din',
              role: 'Penilai Luar Simpanan',
              institution: 'Universiti Utara Malaysia (UUM)',
              designation: 'Associate Professor',
              qualification: 'PhD in Computer Networks (UUM)',
              expertise: 'Cloud & Network Security',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/rdin_v01.pdf',
            ),
          ],
          examinerNominees: [
            ExaminerNominee(
              name: 'Prof. Dr. Nantha Kumar a/l Subramaniam',
              role: 'Penilai Dalam (Penilai 1)',
              institution: 'Open University Malaysia',
              designation: 'Professor, Faculty of Computing and Analytics',
              qualification: 'PhD in Computer Science (UM)',
              expertise: 'Cloud Computing Architectures, Distributed Systems',
              isExternal: false,
              appointmentSource: 'LANTIKAN FAKULTI',
              nominationStatus: 'DIPERAKUKAN PGC',
              cvVersion: 'CV V02',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/nanthakumar_v02.pdf',
            ),
            ExaminerNominee(
              name: 'Prof. Dr. Ahmad Kamil bin Mahmud',
              role: 'Penilai Luar 1 (Penilai 2)',
              institution: 'Universiti Putra Malaysia (UPM)',
              designation: 'Professor of Information Security',
              qualification: 'PhD in Cryptography (Royal Holloway)',
              expertise: 'Post-Quantum Cryptography, Key Exchange Protocols',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DIPERAKUKAN PGC',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/akmahmud_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Prof. Ts. Dr. Rabiah binti Ahmad',
              role: 'Penilai Luar 2 (Penilai 3)',
              institution: 'Universiti Tun Hussein Onn Malaysia (UTHM)',
              designation: 'Professor of Cybersecurity',
              qualification: 'PhD in Information Security (UTM)',
              expertise: 'Edge Cloud Security, Cryptographic Engineering',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DIPERAKUKAN PGC',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/rahmad_v01.pdf',
            ),
          ],
          academicJustification: 'Assessor panel verified and endorsed by FCA PGC.',
          facultyRecommendation: 'PGC Cycle 09/2026 endorsed.',
          administrativeVerification: 'COI declarations verified clear.',
          governanceRemarks: 'PGC snapshot attached.',
          version: 'V01',
          status: 'Draft',
          generatedDate: '02 Sep 2026, 03:30 PM',
        ),
      ),
      GovernanceCase(
        id: 'GOV-MJPAU-004',
        candidateId: 'CAND-8844',
        candidateName: 'Mohd Hafiz bin Zainal',
        programme: 'Doctor of Philosophy (Information Technology)',
        programmeShortForm: 'PHD (IT)',
        intake: '181',
        faculty: 'Faculty of Computing and Analytics (FCA)',
        applicationType: 'PGR12-2',
        orbitCaseRef: 'ORB-2026-FCA-0155',
        submissionDate: '10 Sep 2026',
        stage: GovernanceStage.readyForPgc,
        verificationStatus: 'Awaiting Program Director Endorsement',
        pgcDecisionStatus: 'Pending',
        currentOwner: 'Siti Aminah binti Razali (Temp)',
        backupOwner: 'Nor Munira Binti Mahmood',
        team: 'Examinations & Governance Secretariat',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 6,
        proposedCycleCode: 'PGC Cycle 09/2026',
        readiness: 'Awaiting Program Director Endorsement',
        mjpauSubmissionStatus: 'Not Submitted',
        assignedProgramDirector: 'Assoc. Prof. Dr. Wong (Program Director)',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Assoc. Prof. Dr. Wong (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Information Technology)',
          faculty: 'Faculty of Computing and Analytics (FCA)',
          endorsedAt: '',
          status: PdEndorsementStatus.awaitingPdEndorsement,
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-MJPAU-004',
          candidateName: 'Mohd Hafiz bin Zainal',
          candidateId: 'CAND-8844',
          programme: 'Doctor of Philosophy (Information Technology)',
          faculty: 'Faculty of Computing and Analytics (FCA)',
          applicationType: 'PGR12-2 Viva Voce Application',
          paperTitle: 'Kertas Cadangan Pelantikan Panel Pemeriksa Viva Voce',
          approvedResearchTitle: 'Automated Code Vulnerability Discovery Using Large Language Models',
          researchAbstract: 'This doctoral thesis presents a transformer-based security analysis pipeline to detect zero-day vulnerabilities in source code. Combining static abstract syntax tree parsing with neural semantic code representations, the model achieves high precision while minimizing false alarm rates in enterprise software audits.',
          supervisors: [
            AcademicSupervisor(
              name: 'Assoc. Prof. Dr. Wong',
              role: 'PENYELIA UTAMA',
              faculty: 'FCA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'wong_fca@oum.edu.my',
              qualification: 'PhD in Software Security (UNSW)',
              expertise: 'Automated Vulnerability Analysis, Secure Software Engineering',
              expertiseKeywords: ['Software Security', 'LLM Code Analysis'],
              mainSupervisionCount: 2,
              coSupervisionCount: 1,
              appointmentSource: 'LANTIKAN SEDIA ADA',
              isExternal: false,
            ),
          ],
          examinerNominees: [
            ExaminerNominee(
              name: 'Dr. Rahimah binti Othman',
              role: 'Pemeriksa Dalam (Penilai 1)',
              institution: 'Open University Malaysia',
              designation: 'Senior Lecturer, FCA',
              qualification: 'PhD in Information Systems (UKM)',
              expertise: 'Empirical Software Engineering, AI Systems',
              isExternal: false,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
            ),
            ExaminerNominee(
              name: 'Prof. Ir. Dr. Charles Tan',
              role: 'Pemeriksa Luar 1 (Penilai 2)',
              institution: 'Universiti Sains Malaysia (USM)',
              designation: 'Professor of Software Engineering',
              qualification: 'PhD in Computer Science (Edinburgh)',
              expertise: 'Program Analysis, Automated Vulnerability Detection',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/ctan_v01.pdf',
            ),
            ExaminerNominee(
              name: 'Prof. Dr. Lee Chee Keong',
              role: 'Pemeriksa Luar 2 (Penilai 3)',
              institution: 'Universiti Malaya (UM)',
              designation: 'Professor of Computer Science',
              qualification: 'PhD in Artificial Intelligence (Imperial)',
              expertise: 'Large Language Models, Deep Code Representation',
              isExternal: true,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: 'https://orbit.oum.edu.my/evidence/cv/cklee_v01.pdf',
            ),
          ],
          academicJustification: 'Thesis ready for oral examination; awaiting Program Director endorsement.',
          facultyRecommendation: 'Pending Program Director endorsement prior to OUMGC verification.',
          administrativeVerification: 'Turnitin similarity verified compliant (11%).',
          governanceRemarks: 'Awaiting upstream Program Director endorsement.',
          version: 'V01',
          status: 'Draft',
          generatedDate: '10 Sep 2026, 10:15 AM',
        ),
      ),

      // 4. Historical MJPAU Deliberation (1 case from previous completed cycle)
      GovernanceCase(
        id: 'GOV-MJPAU-005',
        candidateId: 'CAND-8827',
        candidateName: 'Nurul Huda binti Salleh',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR12-1',
        orbitCaseRef: 'ORB-2026-FED-0081',
        submissionDate: '05 Aug 2026',
        stage: GovernanceStage.mjpauDecisionPending,
        verificationStatus: 'Deliberated in historical MJPAU Cycle 03/2026',
        currentOwner: 'Muhammad Azrul Bin Mosri',
        backupOwner: 'Nor Munira Binti Mahmood',
        team: 'Examinations & Governance Secretariat',
        managerOversight: 'Prototype Senior Officer E (Delegated Operational Authority)',
        ageDays: 30,
        assignedCycleCode: 'MJPAU Cycle 03/2026',
        agendaSequence: 1,
        readiness: 'Awaiting Official Minutes Recording',
        pgcDecisionSnapshot: const PgcDecisionSnapshot(
          cycleCode: 'PGC Cycle 07/2026',
          decision: 'Approved',
          decisionNotes: 'Proposal Defence assessor panel approved.',
          decisionDate: '25 Jul 2026',
          recordedBy: 'Encik Hafiz bin Yusof',
          verifiedBy: 'Prof. Dr. Ahmad Zakaria (Dean)',
          snapshotTimestamp: '2026-07-25T11:00:00Z',
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-MJPAU-005',
          candidateName: 'Nurul Huda binti Salleh',
          candidateId: 'CAND-8827',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR12-1 Proposal Defence Application',
          paperTitle: 'Kertas Bil. 01/03/2026: Pelantikan Panel Penilai Proposal Defence',
          approvedResearchTitle: 'Special Needs Pedagogical Strategies in Blended Learning Settings',
          academicJustification: 'Endorsed by FED and PGC.',
          facultyRecommendation: 'Final approval sought from MJPAU.',
          administrativeVerification: 'Full documentation attached.',
          governanceRemarks: 'Deliberated in historical MJPAU Cycle 03/2026 (from completed PGC Cycle 07/2026).',
          version: 'V01',
          status: 'Finalised',
          generatedDate: '10 Aug 2026, 09:00 AM',
          finalisedDate: '12 Sep 2026, 03:00 PM',
          finalisedBy: 'Puan Roslina binti Mansor',
          isLocked: true,
        ),
      ),

      // 5. MJPAU Decision Pending (2 cases)
      GovernanceCase(
        id: 'GOV-MJPAU-006',
        candidateId: 'CAND-8828',
        candidateName: 'Muhammad Afiq bin Yusof',
        programme: 'Doctor of Philosophy (Business Administration)',
        faculty: 'Faculty of Business and Management (FBM)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-FBM-0210',
        submissionDate: '20 Jul 2026',
        stage: GovernanceStage.mjpauDecisionPending,
        verificationStatus: 'Deliberated in MJPAU Cycle 03/2026',
        currentOwner: 'Nor Munira Binti Mahmood',
        backupOwner: 'Siti Aminah binti Razali (Temp)',
        team: 'Postgraduate Admissions & Supervision',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 45,
        assignedCycleCode: 'MJPAU Cycle 03/2026',
        agendaSequence: 1,
        readiness: 'Awaiting Decision Recording',
        paper: const CommitteePaper(
          caseId: 'GOV-MJPAU-006',
          candidateName: 'Muhammad Afiq bin Yusof',
          candidateId: 'CAND-8828',
          programme: 'Doctor of Philosophy (Business Administration)',
          faculty: 'Faculty of Business and Management (FBM)',
          applicationType: 'PGR01 Supervisor Nomination',
          paperTitle: 'Kertas Bil. 01/03/2026: Pelantikan Penyelia Utama',
          approvedResearchTitle: 'Fintech Adoption Models for Unbanked Micro-Enterprises in Rural Malaysia',
          academicJustification: 'Supervisory load verified.',
          facultyRecommendation: 'FBM PGC endorsed.',
          administrativeVerification: 'Deliberated at meeting on 12 Sep 2026.',
          governanceRemarks: 'Secretariat recording pending formal confirmation.',
          version: 'V01',
          status: 'Finalised',
          generatedDate: '01 Aug 2026, 11:00 AM',
          isLocked: true,
        ),
      ),
      GovernanceCase(
        id: 'GOV-MJPAU-007',
        candidateId: 'CAND-8829',
        candidateName: 'Siti Sarah binti Ahmad',
        programme: 'Doctor of Philosophy (Information Technology)',
        faculty: 'Faculty of Computing and Analytics (FCA)',
        applicationType: 'PGR12-2',
        orbitCaseRef: 'ORB-2026-FCA-0099',
        submissionDate: '15 Jul 2026',
        stage: GovernanceStage.mjpauDecisionPending,
        verificationStatus: 'Deliberated in MJPAU Cycle 03/2026',
        currentOwner: 'Siti Aminah binti Razali (Temp)',
        backupOwner: 'Nor Munira Binti Mahmood',
        team: 'Examinations & Governance Secretariat',
        managerOversight: 'Prototype Senior Officer E (Delegated Operational Authority)',
        ageDays: 50,
        assignedCycleCode: 'MJPAU Cycle 03/2026',
        agendaSequence: 2,
        readiness: 'Awaiting Decision Recording',
        paper: const CommitteePaper(
          caseId: 'GOV-MJPAU-007',
          candidateName: 'Siti Sarah binti Ahmad',
          candidateId: 'CAND-8829',
          programme: 'Doctor of Philosophy (Information Technology)',
          faculty: 'Faculty of Computing and Analytics (FCA)',
          applicationType: 'PGR12-2 Viva Voce Application',
          paperTitle: 'Kertas Bil. 02/03/2026: Pelantikan Panel Pemeriksa Viva Voce',
          approvedResearchTitle: 'AI-Driven Phishing Detection Systems in Mobile Banking Applications',
          academicJustification: 'External examiner from UTM nominated.',
          facultyRecommendation: 'FTAS PGC endorsed.',
          administrativeVerification: 'Deliberated at meeting on 12 Sep 2026.',
          governanceRemarks: 'Secretariat recording pending formal confirmation.',
          version: 'V01',
          status: 'Finalised',
          generatedDate: '01 Aug 2026, 02:00 PM',
          isLocked: true,
        ),
      ),

      // 6. MJPAU Approved — Awaiting Execution (5 cases)
      GovernanceCase(
        id: 'GOV-APP-001',
        candidateId: 'CAND-8830',
        candidateName: 'Zulfaqar bin Osman',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-FED-0096',
        submissionDate: '15 Aug 2026',
        stage: GovernanceStage.mjpauApprovedAwaitingExecution,
        verificationStatus: 'MJPAU Approved in Cycle 03/2026',
        currentOwner: 'Nor Munira Binti Mahmood',
        backupOwner: 'Muhammad Azrul Bin Mosri',
        team: 'Postgraduate Admissions & Supervision',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 20,
        assignedCycleCode: 'MJPAU Cycle 03/2026',
        readiness: 'Execution Ready',
        paper: const CommitteePaper(
          caseId: 'GOV-APP-001',
          candidateName: 'Zulfaqar bin Osman',
          candidateId: 'CAND-8830',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR01 Supervisor Nomination',
          paperTitle: 'Kertas Pertimbangan MJPAU Bil. 03/2026',
          approvedResearchTitle: 'Pedagogical Shift in Micro-Credentials at Open Universities',
          academicJustification: 'Full MJPAU endorsement confirmed.',
          facultyRecommendation: 'Approved without conditions.',
          administrativeVerification: 'Handoff package prepared for OUMGC operations.',
          governanceRemarks: 'Routed to M01 Operational Handoff.',
          version: 'V01',
          status: 'Finalised',
          generatedDate: '01 Aug 2026, 09:00 AM',
          isLocked: true,
        ),
        operationalHandoff: const OperationalHandoff(
          id: 'HANDOFF-001',
          caseId: 'GOV-APP-001',
          candidateName: 'Zulfaqar bin Osman',
          candidateId: 'CAND-8830',
          applicationType: 'Supervisor Appointment (PGR01)',
          approvalDate: '12 Sep 2026',
          pgcCycle: 'PGC Cycle 08/2026',
          mjpauCycle: 'MJPAU Cycle 03/2026',
          finalGovernanceStatus: 'Approved by MJPAU',
          primaryOwner: 'Nor Munira Binti Mahmood',
          backupOwner: 'Muhammad Azrul Bin Mosri',
          operationalTeam: 'Postgraduate Admissions & Supervision',
          nextRequiredAction: 'Generate and issue formal supervisor appointment letter',
          handoffDate: '13 Sep 2026',
          executionStatus: 'Awaiting Execution',
        ),
      ),
      GovernanceCase(
        id: 'GOV-APP-002',
        candidateId: 'CAND-8831',
        candidateName: 'Fatimah binti Hassan',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR12-1',
        orbitCaseRef: 'ORB-2026-FED-0072',
        submissionDate: '02 Jul 2026',
        stage: GovernanceStage.mjpauApprovedAwaitingExecution,
        verificationStatus: 'MJPAU Approved in Cycle 03/2026',
        currentOwner: 'Muhammad Azrul Bin Mosri',
        backupOwner: 'Nor Munira Binti Mahmood',
        team: 'Progressions & Candidature Support',
        managerOversight: 'Prototype Senior Officer E (Delegated Operational Authority)',
        ageDays: 60,
        assignedCycleCode: 'MJPAU Cycle 03/2026',
        readiness: 'Execution Ready',
        paper: const CommitteePaper(
          caseId: 'GOV-APP-002',
          candidateName: 'Fatimah binti Hassan',
          candidateId: 'CAND-8831',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR12-1 Proposal Defence Application',
          paperTitle: 'Kertas Pertimbangan MJPAU Bil. 03/2026',
          approvedResearchTitle: 'Gamified Assessment Models for Adult Distance Learners',
          academicJustification: 'Assessor panel endorsed.',
          facultyRecommendation: 'Approved without conditions.',
          administrativeVerification: 'Ready for assessor package release.',
          governanceRemarks: 'Routed to M01 Operational Handoff.',
          version: 'V01',
          status: 'Finalised',
          generatedDate: '15 Jul 2026, 10:00 AM',
          isLocked: true,
          examinerNominees: [
            ExaminerNominee(
              id: 'NOM-PD-1',
              name: 'Assoc. Prof. Dr. Internal Assessor',
              role: 'Internal Assessor',
              institution: 'Open University Malaysia',
              isExternal: false,
            ),
            ExaminerNominee(
              id: 'NOM-PD-2',
              name: 'Prof. Dr. External Assessor',
              role: 'External Assessor',
              institution: 'Universiti Malaya',
              isExternal: true,
            ),
          ],
          supervisors: [
            AcademicSupervisor(
              name: 'Assoc. Prof. Dr. Main Supervisor FoE',
              role: 'Main Supervisor',
              institutionName: 'Open University Malaysia (OUM)',
              email: 'main.supervisor.foe@oum.edu.my',
            ),
          ],
        ),
        operationalHandoff: const OperationalHandoff(
          id: 'HANDOFF-002',
          caseId: 'GOV-APP-002',
          candidateName: 'Fatimah binti Hassan',
          candidateId: 'CAND-8831',
          applicationType: 'PD Assessor Appointment (PGR12-1)',
          approvalDate: '12 Sep 2026',
          pgcCycle: 'PGC Cycle 08/2026',
          mjpauCycle: 'MJPAU Cycle 03/2026',
          finalGovernanceStatus: 'Approved by MJPAU',
          primaryOwner: 'Muhammad Azrul Bin Mosri',
          backupOwner: 'Nor Munira Binti Mahmood',
          operationalTeam: 'Progressions & Candidature Support',
          nextRequiredAction: 'Establish Proposal Defence session date & time',
          handoffDate: '13 Sep 2026',
          executionStatus: 'Awaiting Execution',
        ),
      ),
      GovernanceCase(
        id: 'GOV-APP-003',
        candidateId: 'CAND-8832',
        candidateName: 'Lim Chee Seng',
        programme: 'Doctor of Philosophy (Business Administration)',
        faculty: 'Faculty of Business and Management (FBM)',
        applicationType: 'PGR12-2',
        orbitCaseRef: 'ORB-2026-FBM-0182',
        submissionDate: '10 Jul 2026',
        stage: GovernanceStage.mjpauApprovedAwaitingExecution,
        verificationStatus: 'MJPAU Approved in Cycle 03/2026',
        currentOwner: 'Nor Munira Binti Mahmood',
        backupOwner: 'Siti Aminah binti Razali (Temp)',
        team: 'Examinations & Governance Secretariat',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 55,
        assignedCycleCode: 'MJPAU Cycle 03/2026',
        readiness: 'Execution Ready',
        paper: const CommitteePaper(
          caseId: 'GOV-APP-003',
          candidateName: 'Lim Chee Seng',
          candidateId: 'CAND-8832',
          programme: 'Doctor of Philosophy (Business Administration)',
          faculty: 'Faculty of Business and Management (FBM)',
          applicationType: 'PGR12-2 Viva Voce Application',
          paperTitle: 'Kertas Pertimbangan MJPAU Bil. 03/2026',
          approvedResearchTitle: 'Digital Transformation in ASEAN Islamic Banking Institutions',
          academicJustification: 'External and Internal examiners approved.',
          facultyRecommendation: 'Approved without conditions.',
          administrativeVerification: 'Thesis ready for dispatch to examiners.',
          governanceRemarks: 'Routed to M01 Operational Handoff.',
          version: 'V01',
          status: 'Finalised',
          generatedDate: '20 Jul 2026, 03:00 PM',
          isLocked: true,
          examinerNominees: [
            ExaminerNominee(
              id: 'NOM-VIVA-1',
              name: 'Prof. Dr. External Examiner 1',
              role: 'External Examiner',
              institution: 'Universiti Malaya',
              isExternal: true,
            ),
            ExaminerNominee(
              id: 'NOM-VIVA-2',
              name: 'Assoc. Prof. Dr. Internal Examiner',
              role: 'Internal Examiner',
              institution: 'Open University Malaysia',
              isExternal: false,
            ),
          ],
          supervisors: [
            AcademicSupervisor(
              name: 'Prof. Dr. Main Supervisor FBM',
              role: 'Main Supervisor',
              institutionName: 'Open University Malaysia (OUM)',
              email: 'supervisor.fbm@oum.edu.my',
            ),
          ],
        ),
        operationalHandoff: const OperationalHandoff(
          id: 'HANDOFF-003',
          caseId: 'GOV-APP-003',
          candidateName: 'Lim Chee Seng',
          candidateId: 'CAND-8832',
          applicationType: 'Viva Examiner Appointment (PGR12-2)',
          approvalDate: '12 Sep 2026',
          pgcCycle: 'PGC Cycle 08/2026',
          mjpauCycle: 'MJPAU Cycle 03/2026',
          finalGovernanceStatus: 'Approved by MJPAU',
          primaryOwner: 'Nor Munira Binti Mahmood',
          backupOwner: 'Siti Aminah binti Razali (Temp)',
          operationalTeam: 'Examinations & Governance Secretariat',
          nextRequiredAction: 'Establish Viva Voce session date & time',
          handoffDate: '13 Sep 2026',
          executionStatus: 'Awaiting Execution',
        ),
      ),
      GovernanceCase(
        id: 'GOV-APP-004',
        candidateId: 'CAND-8833',
        candidateName: 'Devi a/p Murugan',
        programme: 'Doctor of Philosophy (Information Technology)',
        faculty: 'Faculty of Computing and Analytics (FCA)',
        applicationType: 'PGR12-1',
        orbitCaseRef: 'ORB-2026-FCA-0077',
        submissionDate: '28 Jun 2026',
        stage: GovernanceStage.mjpauApprovedAwaitingExecution,
        verificationStatus: 'MJPAU Approved in Cycle 03/2026',
        currentOwner: 'Siti Aminah binti Razali (Temp)',
        backupOwner: 'Nor Munira Binti Mahmood',
        team: 'Progressions & Candidature Support',
        managerOversight: 'Prototype Senior Officer E (Delegated Operational Authority)',
        ageDays: 70,
        assignedCycleCode: 'MJPAU Cycle 03/2026',
        readiness: 'Execution Ready',
        paper: const CommitteePaper(
          caseId: 'GOV-APP-004',
          candidateName: 'Devi a/p Murugan',
          candidateId: 'CAND-8833',
          programme: 'Doctor of Philosophy (Information Technology)',
          faculty: 'Faculty of Computing and Analytics (FCA)',
          applicationType: 'PGR12-1 Proposal Defence Application',
          paperTitle: 'Kertas Pertimbangan MJPAU Bil. 03/2026',
          approvedResearchTitle: 'Secure Enclave Architectures for Decentralised Cloud Storage',
          academicJustification: 'Panel endorsed by MJPAU.',
          facultyRecommendation: 'Approved without conditions.',
          administrativeVerification: 'Ready for session scheduling workspace coordination.',
          governanceRemarks: 'Routed to M01 Operational Handoff.',
          version: 'V01',
          status: 'Finalised',
          generatedDate: '10 Jul 2026, 04:30 PM',
          isLocked: true,
          examinerNominees: [
            ExaminerNominee(
              id: 'NOM-PD-3',
              name: 'Assoc. Prof. Dr. Internal Assessor FTAS',
              role: 'Internal Assessor',
              institution: 'Open University Malaysia',
              isExternal: false,
            ),
            ExaminerNominee(
              id: 'NOM-PD-4',
              name: 'Prof. Dr. External Assessor USM',
              role: 'External Assessor',
              institution: 'Universiti Sains Malaysia',
              isExternal: true,
            ),
          ],
          supervisors: [
            AcademicSupervisor(
              name: 'Prof. Dr. Main Supervisor FTAS',
              role: 'Main Supervisor',
              institutionName: 'Open University Malaysia (OUM)',
              email: 'supervisor.ftas@oum.edu.my',
            ),
          ],
        ),
        operationalHandoff: const OperationalHandoff(
          id: 'HANDOFF-004',
          caseId: 'GOV-APP-004',
          candidateName: 'Devi a/p Murugan',
          candidateId: 'CAND-8833',
          applicationType: 'PD Scheduling Coordination (PGR12-1)',
          approvalDate: '12 Sep 2026',
          pgcCycle: 'PGC Cycle 08/2026',
          mjpauCycle: 'MJPAU Cycle 03/2026',
          finalGovernanceStatus: 'Approved by MJPAU',
          primaryOwner: 'Siti Aminah binti Razali (Temp)',
          backupOwner: 'Nor Munira Binti Mahmood',
          operationalTeam: 'Progressions & Candidature Support',
          nextRequiredAction: 'Establish Proposal Defence session date & time',
          handoffDate: '13 Sep 2026',
          executionStatus: 'Awaiting Execution',
        ),
      ),
      GovernanceCase(
        id: 'GOV-APP-005',
        candidateId: 'CAND-8834',
        candidateName: 'Ahmad Faizal bin Rashid',
        programme: 'Doctor of Philosophy (Business Administration)',
        faculty: 'Faculty of Business and Management (FBM)',
        applicationType: 'PGR02',
        orbitCaseRef: 'ORB-2026-FBM-0119',
        submissionDate: '15 Jun 2026',
        stage: GovernanceStage.mjpauApprovedAwaitingExecution,
        verificationStatus: 'MJPAU Approved in Cycle 03/2026',
        currentOwner: 'Nor Munira Binti Mahmood',
        backupOwner: 'Nor Munira Binti Mahmood',
        team: 'Postgraduate Admissions & Supervision',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 80,
        assignedCycleCode: 'MJPAU Cycle 03/2026',
        readiness: 'Execution Ready',
        paper: const CommitteePaper(
          caseId: 'GOV-APP-005',
          candidateName: 'Ahmad Faizal bin Rashid',
          candidateId: 'CAND-8834',
          programme: 'Doctor of Philosophy (Business Administration)',
          faculty: 'Faculty of Business and Management (FBM)',
          applicationType: 'PGR02 Change of Supervisor',
          paperTitle: 'Kertas Pertimbangan MJPAU Bil. 03/2026',
          approvedResearchTitle: 'ESG Compliance and Capital Allocation Strategies in ASEAN Listed Firms',
          academicJustification: 'Change of supervisor approved.',
          facultyRecommendation: 'Approved without conditions.',
          administrativeVerification: 'Student records ready for database update.',
          governanceRemarks: 'Routed to M01 Operational Handoff.',
          version: 'V01',
          status: 'Finalised',
          generatedDate: '25 Jun 2026, 11:30 AM',
          isLocked: true,
        ),
        operationalHandoff: const OperationalHandoff(
          id: 'HANDOFF-005',
          caseId: 'GOV-APP-005',
          candidateName: 'Ahmad Faizal bin Rashid',
          candidateId: 'CAND-8815',
          applicationType: 'Supervision Handover & Records Update (PGR02)',
          approvalDate: '12 Sep 2026',
          pgcCycle: 'PGC Cycle 08/2026',
          mjpauCycle: 'MJPAU Cycle 03/2026',
          finalGovernanceStatus: 'Approved by MJPAU',
          primaryOwner: 'Nor Munira Binti Mahmood',
          backupOwner: 'Nor Munira Binti Mahmood',
          operationalTeam: 'Postgraduate Admissions & Supervision',
          nextRequiredAction: 'Update academic registry and issue formal endorsement notification',
          handoffDate: '13 Sep 2026',
          executionStatus: 'Awaiting Execution',
        ),
      ),
    ];
  }

  List<MeetingRecord> getMeetingRecords() {
    return const [
      MeetingRecord(
        cycleId: 'pgc_08_2026',
        committee: CommitteeType.pgc,
        cycleCode: 'PGC Cycle 08/2026',
        meetingDate: '28 Aug 2026',
        meetingTime: '10:00 AM - 1:00 PM',
        agendaVersion: 'V02',
        paperBundleVersion: 'V02',
        totalCases: 6,
        decisionsCompleted: 6,
        meetingStatus: 'Completed',
        minutesStatus: 'Minutes Confirmed',
        authorisedRecorder: 'Encik Hafiz bin Yusof (Secretariat Officer)',
      ),
      MeetingRecord(
        cycleId: 'mjpau_08_2026',
        committee: CommitteeType.mjpau,
        cycleCode: 'MJPAU Cycle 08/2026',
        meetingDate: '12 Sep 2026',
        meetingTime: '2:30 PM - 5:30 PM',
        agendaVersion: 'V01',
        paperBundleVersion: 'V01',
        totalCases: 7,
        decisionsCompleted: 5,
        meetingStatus: 'Completed',
        minutesStatus: 'Draft Minutes Ready',
        authorisedRecorder: 'Puan Roslina binti Mansor (Senior Governance Officer)',
      ),
      MeetingRecord(
        cycleId: 'pgc_09_2026',
        committee: CommitteeType.pgc,
        cycleCode: 'PGC Cycle 09/2026',
        meetingDate: '28 Sep 2026',
        meetingTime: '10:00 AM - 1:00 PM',
        agendaVersion: 'V01',
        paperBundleVersion: 'V01',
        totalCases: 4,
        decisionsCompleted: 0,
        meetingStatus: 'Scheduled',
        minutesStatus: 'Pending Meeting',
        authorisedRecorder: 'Encik Hafiz bin Yusof',
      ),
      MeetingRecord(
        cycleId: 'mjpau_09_2026',
        committee: CommitteeType.mjpau,
        cycleCode: 'MJPAU Cycle 09/2026',
        meetingDate: '15 Oct 2026',
        meetingTime: '2:30 PM - 5:30 PM',
        agendaVersion: 'V01',
        paperBundleVersion: 'V01',
        totalCases: 5,
        decisionsCompleted: 0,
        meetingStatus: 'Scheduled',
        minutesStatus: 'Pending Meeting',
        authorisedRecorder: 'Puan Roslina binti Mansor',
      ),
    ];
  }

  List<GovernanceTimelineEvent> getTimelineEvents() {
    return const [
      GovernanceTimelineEvent(
        id: 'EVT-001',
        caseId: 'GOV-APP-001',
        timestamp: '13 Sep 2026, 09:00 AM',
        title: 'Operational Handoff Created',
        description: 'Case approved by MJPAU Cycle 08/2026. Routed to M01 MJPAU Approved — Operational Handoff queue.',
        actor: 'Puan Roslina (Secretariat)',
        eventType: 'handoff',
        badgeVariant: OrbitBadgeVariant.success,
      ),
      GovernanceTimelineEvent(
        id: 'EVT-002',
        caseId: 'GOV-APP-001',
        timestamp: '12 Sep 2026, 04:30 PM',
        title: 'MJPAU Decision Recorded: Approved',
        description: 'Committee formally approved supervisor nomination without amendment.',
        actor: 'Prof. Dato’ Dr. Mansor Fadzil (Chair)',
        eventType: 'decision',
        badgeVariant: OrbitBadgeVariant.success,
      ),
      GovernanceTimelineEvent(
        id: 'EVT-003',
        caseId: 'GOV-APP-001',
        timestamp: '01 Sep 2026, 09:00 AM',
        title: 'MJPAU Paper V01 Compiled',
        description: 'Source application data and PGC decision snapshot compiled into MJPAU Paper V01 without retyping.',
        actor: 'Automatic Paper Engine (ORBIT)',
        eventType: 'paper',
        badgeVariant: OrbitBadgeVariant.primary,
      ),
      GovernanceTimelineEvent(
        id: 'EVT-004',
        caseId: 'GOV-APP-001',
        timestamp: '28 Aug 2026, 11:45 AM',
        title: 'PGC Decision Snapshot Locked',
        description: 'PGC Cycle 08/2026 recorded endorsement. Decision snapshot locked for MJPAU submission.',
        actor: 'Encik Hafiz bin Yusof',
        eventType: 'snapshot',
        badgeVariant: OrbitBadgeVariant.info,
      ),
      GovernanceTimelineEvent(
        id: 'EVT-005',
        caseId: 'GOV-APP-001',
        timestamp: '15 Aug 2026, 02:00 PM',
        title: 'Handed over from M02 to Ready for PGC',
        description: 'All 6 verification checkpoints verified 100% in Applications Management Centre.',
        actor: 'Nor Munira Binti Mahmood',
        eventType: 'stage',
        badgeVariant: OrbitBadgeVariant.warning,
      ),
    ];
  }

  List<CommitteeMember> getFacultyPgcMembers([String? faculty]) {
    final fac = (faculty ?? '').toLowerCase();
    if (fac.contains('business') || fac.contains('fbm') || fac.contains('pengurusan')) {
      return const [
        CommitteeMember(
          name: 'Assoc. Prof. Dr. Zahir bin Osman',
          role: 'Pengerusi',
          isChairperson: true,
          designation: 'Associate Professor & Dean',
          faculty: 'Faculty of Business and Management (FBM)',
        ),
        CommitteeMember(
          name: 'Dr. Nusrah Samat',
          role: 'Penyelaras Program Pascasiswazah',
          designation: 'Senior Lecturer',
          faculty: 'Faculty of Business and Management (FBM)',
        ),
        CommitteeMember(
          name: 'Prof. Dr. Ahmad Zaidi',
          role: 'Ahli Jawatankuasa',
          designation: 'Professor',
          faculty: 'Faculty of Business and Management (FBM)',
        ),
        CommitteeMember(
          name: 'Dr. David Lim',
          role: 'Ahli Jawatankuasa',
          designation: 'Senior Lecturer',
          faculty: 'Faculty of Business and Management (FBM)',
        ),
        CommitteeMember(
          name: 'Encik Hafiz bin Yusof',
          role: 'Pegawai Eksekutif (Urus Setia)',
          isSecretariat: true,
          designation: 'OUM Graduate Centre',
          faculty: 'OUM Graduate Centre',
        ),
        CommitteeMember(
          name: 'Puan Noraini binti Ramli',
          role: 'Penolong Pegawai Tadbir (Urus Setia)',
          isSecretariat: true,
          designation: 'OUM Graduate Centre',
          faculty: 'OUM Graduate Centre',
        ),
      ];
    } else if (fac.contains('technology') || fac.contains('applied') || fac.contains('ftas') || fac.contains('sains')) {
      return const [
        CommitteeMember(
          name: 'Assoc. Prof. Dr. Raziana binti Che Aziz',
          role: 'Pengerusi',
          isChairperson: true,
          designation: 'Associate Professor & Dean',
          faculty: 'Faculty of Technology & Applied Sciences (FTAS)',
        ),
        CommitteeMember(
          name: 'Assoc. Prof. Dr. Noor Aini',
          role: 'Penyelaras Program Pascasiswazah',
          designation: 'Associate Professor',
          faculty: 'Faculty of Technology & Applied Sciences (FTAS)',
        ),
        CommitteeMember(
          name: 'Dr. Lim Boon Keng',
          role: 'Ahli Jawatankuasa',
          designation: 'Senior Lecturer',
          faculty: 'Faculty of Technology & Applied Sciences (FTAS)',
        ),
        CommitteeMember(
          name: 'Encik Hafiz bin Yusof',
          role: 'Pegawai Eksekutif (Urus Setia)',
          isSecretariat: true,
          designation: 'OUM Graduate Centre',
          faculty: 'OUM Graduate Centre',
        ),
      ];
    } else if (fac.contains('computing') || fac.contains('analytics') || fac.contains('fca') || fac.contains('komputer')) {
      return const [
        CommitteeMember(
          name: 'Prof. Dr. Nantha Kumar a/l Subramaniam',
          role: 'Pengerusi',
          isChairperson: true,
          designation: 'Professor & Dean',
          faculty: 'Faculty of Computing & Analytics (FCA)',
        ),
        CommitteeMember(
          name: 'Dr. Hazalina binti Hashim',
          role: 'Penyelaras Program PhD (IT) / Ahli Jawatankuasa PGC',
          designation: 'Programme Director (PhD IT)',
          faculty: 'Faculty of Computing & Analytics (FCA)',
        ),
        CommitteeMember(
          name: 'Assoc. Prof. Dr. Wong',
          role: 'Penyelaras Program Pascasiswazah',
          designation: 'Associate Professor',
          faculty: 'Faculty of Computing & Analytics (FCA)',
        ),
        CommitteeMember(
          name: 'Dr. Karen Lee',
          role: 'Ahli Jawatankuasa',
          designation: 'Senior Lecturer',
          faculty: 'Faculty of Computing & Analytics (FCA)',
        ),
        CommitteeMember(
          name: 'Encik Hafiz bin Yusof',
          role: 'Pegawai Eksekutif (Urus Setia)',
          isSecretariat: true,
          designation: 'OUM Graduate Centre',
          faculty: 'OUM Graduate Centre',
        ),
      ];
    } else if (fac.contains('social') || fac.contains('humanities') || fac.contains('fssh') || fac.contains('kemasyarakatan')) {
      return const [
        CommitteeMember(
          name: 'Assoc. Prof. Dr. Hamidah binti Mat',
          role: 'Pengerusi',
          isChairperson: true,
          designation: 'Associate Professor & Dean',
          faculty: 'Faculty of Social Sciences & Humanities (FSSH)',
        ),
        CommitteeMember(
          name: 'Dr. Zainal Abidin',
          role: 'Penyelaras Program Pascasiswazah',
          designation: 'Senior Lecturer',
          faculty: 'Faculty of Social Sciences & Humanities (FSSH)',
        ),
        CommitteeMember(
          name: 'Encik Hafiz bin Yusof',
          role: 'Pegawai Eksekutif (Urus Setia)',
          isSecretariat: true,
          designation: 'OUM Graduate Centre',
          faculty: 'OUM Graduate Centre',
        ),
      ];
    }

    return const [
      CommitteeMember(
        name: 'Prof. Dr. Ahmad Zakaria',
        role: 'Pengerusi',
        isChairperson: true,
        designation: 'Professor & Dean',
        faculty: 'Faculty of Education (FoE)',
      ),
      CommitteeMember(
        name: 'Assoc. Prof. Dr. Siti Mariam binti Abdullah',
        role: 'Penyelaras Program Pascasiswazah',
        designation: 'Associate Professor',
        faculty: 'Faculty of Education (FoE)',
      ),
      CommitteeMember(
        name: 'Dr. Salimah binti Omar',
        role: 'Ahli Jawatankuasa',
        designation: 'Senior Lecturer',
        faculty: 'Faculty of Education (FoE)',
      ),
      CommitteeMember(
        name: 'Dr. Wong Mei Yee',
        role: 'Ahli Jawatankuasa',
        designation: 'Senior Lecturer',
        faculty: 'Faculty of Education (FoE)',
      ),
      CommitteeMember(
        name: 'Dr. Shamsul Bahri',
        role: 'Ahli Jawatankuasa',
        designation: 'Senior Lecturer',
        faculty: 'Faculty of Education (FoE)',
      ),
      CommitteeMember(
        name: 'Prof. Madya Dr. Zulkifli bin Ismail',
        role: 'Cuti Sabatikal Perubatan',
        isPresent: false,
        designation: 'Associate Professor',
        faculty: 'Faculty of Education (FoE)',
      ),
      CommitteeMember(
        name: 'Encik Hafiz bin Yusof',
        role: 'OUM Graduate Centre',
        isSecretariat: true,
        designation: 'Executive Officer',
        faculty: 'Faculty of Education (FoE)',
      ),
      CommitteeMember(
        name: 'Puan Noraini binti Ramli',
        role: 'OUM Graduate Centre',
        isSecretariat: true,
        designation: 'Assistant Administrative Officer',
        faculty: 'Faculty of Education (FoE)',
      ),
    ];
  }

  List<SupportingEvidenceItem> getSupportingEvidenceItems() {
    return _persistedSupportingEvidence ??= _getInitialSupportingEvidenceItems();
  }

  List<SupportingEvidenceItem> _getInitialSupportingEvidenceItems() {
    return const [
      SupportingEvidenceItem(
        caseId: 'GOV-PGC-001',
        candidateName: 'Aminah binti Razak',
        agendaCategory: 'Pelantikan Penyelia',
        academicName: 'Dr. Johnathan Lee',
        role: 'Penyelia Bersama (Luar)',
        institution: 'Universiti Malaya (UM)',
        expertise: 'Smart Classrooms, Instructional Design',
        cvVersion: 'CV V01',
        cvUrl: 'https://orbit.oum.edu.my/evidence/cv/jlee_v01.pdf',
        accessStatus: 'CV Verified',
        verifiedDate: '15 Sep 2026',
        verifiedBy: 'Encik Hafiz bin Yusof (Secretariat)',
      ),
      SupportingEvidenceItem(
        caseId: 'GOV-PGC-004',
        candidateName: 'Farid bin Zainal',
        agendaCategory: 'Pelantikan Penilai',
        academicName: 'Prof. Dr. Azman bin Kassim',
        role: 'Penilai Luar Proposal Defence',
        institution: 'Universiti Teknologi Malaysia (UTM)',
        expertise: 'Federated Learning, Differential Privacy',
        cvVersion: 'CV V01',
        cvUrl: 'https://orbit.oum.edu.my/evidence/cv/akassim_v01.pdf',
        accessStatus: 'CV Verified',
        verifiedDate: '15 Sep 2026',
        verifiedBy: 'Encik Hafiz bin Yusof (Secretariat)',
      ),
      SupportingEvidenceItem(
        caseId: 'GOV-PGC-005',
        candidateName: 'Tan Wei Ming',
        agendaCategory: 'Pelantikan Penilai',
        academicName: 'Prof. Dr. David Wong',
        role: 'Penilai Luar Proposal Defence',
        institution: 'Universiti Putra Malaysia (UPM)',
        expertise: 'Supply Chain Agility, Logistics Strategy',
        cvVersion: 'CV V01',
        cvUrl: 'https://orbit.oum.edu.my/evidence/cv/dwong_v01.pdf',
        accessStatus: 'CV Verified',
        verifiedDate: '15 Sep 2026',
        verifiedBy: 'Encik Hafiz bin Yusof (Secretariat)',
      ),
      SupportingEvidenceItem(
        caseId: 'GOV-PGC-006',
        candidateName: 'Kavitha a/p Subramaniam',
        agendaCategory: 'Pelantikan Pemeriksa',
        academicName: 'Prof. Ir. Dr. Charles Tan',
        role: 'Pemeriksa Luar 1 (Viva Voce)',
        institution: 'Universiti Sains Malaysia (USM)',
        expertise: 'Distributed Systems, Cloud Architecture',
        cvVersion: 'CV V01',
        cvUrl: 'https://orbit.oum.edu.my/evidence/cv/ctan_v01.pdf',
        accessStatus: 'CV Verified',
        verifiedDate: '15 Sep 2026',
        verifiedBy: 'Encik Hafiz bin Yusof (Secretariat)',
      ),
      SupportingEvidenceItem(
        caseId: 'GOV-PGC-006',
        candidateName: 'Kavitha a/p Subramaniam',
        agendaCategory: 'Pelantikan Pemeriksa',
        academicName: 'Prof. Dr. Halimah binti Hassan',
        role: 'Pemeriksa Luar 2 (Viva Voce)',
        institution: 'Universiti Kebangsaan Malaysia (UKM)',
        expertise: 'Educational Systems Reliability & Evaluation',
        cvVersion: 'CV V01',
        cvUrl: 'https://orbit.oum.edu.my/evidence/cv/hhassan_v01.pdf',
        accessStatus: 'CV Verified',
        verifiedDate: '15 Sep 2026',
        verifiedBy: 'Encik Hafiz bin Yusof (Secretariat)',
      ),
      SupportingEvidenceItem(
        caseId: 'GOV-PGC-007',
        candidateName: 'Ahmad Danial bin Yusof',
        agendaCategory: 'Pelantikan Pemeriksa',
        academicName: 'Prof. Dr. Richard Evans',
        role: 'Pemeriksa Luar Viva Voce',
        institution: 'Monash University Malaysia',
        expertise: 'Polymer Degradation, Tropical Polymers',
        cvVersion: 'CV V01',
        cvUrl: 'https://orbit.oum.edu.my/evidence/cv/revans_v01.pdf',
        accessStatus: 'CV Verified',
        verifiedDate: '15 Sep 2026',
        verifiedBy: 'Encik Hafiz bin Yusof (Secretariat)',
      ),
      SupportingEvidenceItem(
        caseId: 'GOV-PGC-007',
        candidateName: 'Ahmad Danial bin Yusof',
        agendaCategory: 'Pelantikan Pemeriksa',
        academicName: 'Prof. Dr. Lee Chee Keong',
        role: 'Pemeriksa Luar (Pemeriksa 3)',
        institution: 'Universiti Malaya (UM)',
        expertise: 'Chemical Technology, Green Composites',
        cvVersion: 'CV V01',
        cvUrl: 'https://orbit.oum.edu.my/evidence/cv/cklee_v01.pdf',
        accessStatus: 'CV Verified',
        verifiedDate: '15 Sep 2026',
        verifiedBy: 'Encik Hafiz bin Yusof (Secretariat)',
      ),
      SupportingEvidenceItem(
        caseId: 'GOV-PGC-010',
        candidateName: 'Dr. Melissa Lee Siew Ling',
        agendaCategory: 'Pelantikan Pemeriksa',
        academicName: 'Prof. Dr. Richard Evans',
        role: 'Pemeriksa Luar Viva Voce',
        institution: 'Monash University Malaysia',
        expertise: 'Comparative Education, Leadership Models',
        cvVersion: 'CV V01',
        cvUrl: 'https://orbit.oum.edu.my/evidence/cv/revans_v01.pdf',
        accessStatus: 'CV Verified',
        verifiedDate: '15 Sep 2026',
        verifiedBy: 'Encik Hafiz bin Yusof (Secretariat)',
      ),
    ];
  }
}

