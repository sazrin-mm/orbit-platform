import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../shared/services/shared_storage/shared_storage.dart';
import '../../supervision/models/academic_report_forms.dart';
import '../models/application_models.dart';

/// Authoritative persistence service for cross-faculty applications.
///
/// Ensures application states survive browser refresh (Ctrl+F5), route changes,
/// persona switching, and server hot restarts by persisting to [SharedStorageService].
class ApplicationStorageService {
  ApplicationStorageService._();

  static const String kApplicationsStorageKey = 'orbit_applications_state_v1';
  static const String kApplicationsSchemaVersionKey = 'orbit_applications_schema_version';
  static const String kSazrinSimulationResetKey = 'orbit_sazrin_pgr12_1_simulation_reset_v1';
  static const String kAuthorisedResetV1Key = 'orbit_authorised_sazrin_reset_r3_executed';
  static const String kAhmadRazakSimulationResetKey = 'orbit_ahmad_razak_pgr12_1_simulation_reset_v1';
  static const String kAuthorisedAhmadRazakResetKey = 'orbit_authorised_ahmad_razak_reset_v1_executed';
  static const int kApplicationsSchemaVersion = 1;

  static bool _isPersisting = false;

  /// Check whether persistent applications data exists in storage.
  static bool hasPersistedData() {
    final raw = SharedStorageService.getString(kApplicationsStorageKey);
    return raw != null && raw.trim().isNotEmpty;
  }

  /// Check whether Sazrin's simulation was explicitly reset.
  static bool isSazrinSimulationReset() {
    final val = SharedStorageService.getString(kSazrinSimulationResetKey);
    return val == 'true';
  }

  /// Set the simulation reset sentinel for Sazrin's PGR12-1 scenario.
  static void setSazrinSimulationReset(bool isReset) {
    if (isReset) {
      SharedStorageService.setString(kSazrinSimulationResetKey, 'true');
    } else {
      SharedStorageService.remove(kSazrinSimulationResetKey);
    }
  }

  /// Check whether Ahmad Razak's simulation was explicitly reset.
  static bool isAhmadRazakSimulationReset() {
    final val = SharedStorageService.getString(kAhmadRazakSimulationResetKey);
    return val == 'true';
  }

  /// Set the simulation reset sentinel for Ahmad Razak's PGR12-1 scenario.
  static void setAhmadRazakSimulationReset(bool isReset) {
    if (isReset) {
      SharedStorageService.setString(kAhmadRazakSimulationResetKey, 'true');
    } else {
      SharedStorageService.remove(kAhmadRazakSimulationResetKey);
    }
  }

  /// Check whether the authorised one-time reset for Sazrin's PGR12-1 has been executed.
  static bool isAuthorisedResetExecuted() {
    final val = SharedStorageService.getString(kAuthorisedResetV1Key);
    return val == 'true';
  }

  /// Set whether the authorised one-time reset has been executed.
  static void setAuthorisedResetExecuted(bool isExecuted) {
    if (isExecuted) {
      SharedStorageService.setString(kAuthorisedResetV1Key, 'true');
    } else {
      SharedStorageService.remove(kAuthorisedResetV1Key);
    }
  }

  /// Check whether the authorised one-time reset for Ahmad Razak's PGR12-1 has been executed.
  static bool isAuthorisedAhmadRazakResetExecuted() {
    final val = SharedStorageService.getString(kAuthorisedAhmadRazakResetKey);
    return val == 'true';
  }

  /// Set whether the authorised one-time reset for Ahmad Razak has been executed.
  static void setAuthorisedAhmadRazakResetExecuted(bool isExecuted) {
    if (isExecuted) {
      SharedStorageService.setString(kAuthorisedAhmadRazakResetKey, 'true');
    } else {
      SharedStorageService.remove(kAuthorisedAhmadRazakResetKey);
    }
  }

  /// Load and deserialize applications from persistent storage.
  /// Returns null if no valid persisted applications exist.
  static List<ApplicationCase>? loadApplications() {
    final raw = SharedStorageService.getString(kApplicationsStorageKey);
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;

      final apps = <ApplicationCase>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          final app = deserializeApplication(item);
          if (app != null) {
            apps.add(app);
          }
        }
      }

      // Guard against stale entries if Sazrin's PGR12-1 simulation is reset
      if (isSazrinSimulationReset()) {
        apps.removeWhere((a) =>
            (a.id == 'APP-2026-SAZRIN-PGR12-1' ||
             a.id.startsWith('APP-2026-SAZRIN-PGR12-1-REV') ||
             a.id.contains('SAZRIN-PGR12-1') ||
             (a.candidateId == 'CGS-2026-PROP' && a.applicationType == ApplicationType.pgr12_1ProposalDefence)));
      }

      if (apps.isEmpty) return null;

      // Authoritative migration gate on loaded state:
      // Guarantee APP-2026-SAZRIN-PGR01 is always strictly historical and both supervisors are present
      bool needsReSave = false;
      for (int i = 0; i < apps.length; i++) {
        if (apps[i].id == 'APP-2026-SAZRIN-PGR01') {
          final migrated = enforceSazrinPgr01Historical(apps[i]);
          if (apps[i] != migrated) {
            apps[i] = migrated;
            needsReSave = true;
          }
        }
        final isSazrinApp = apps[i].id.contains('SAZRIN') || apps[i].candidateId == 'CGS-2026-PROP';
        if (isSazrinApp) {
          final hasZabeda = apps[i].supervisors.any((s) => s.name.contains('Zabeda'));
          if (!hasZabeda) {
            final sups = List<AcademicSupervisor>.from(apps[i].supervisors);
            sups.add(const AcademicSupervisor(
              name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
              canonicalAcademicId: 'assessor_zabeda',
              role: 'Co-Supervisor',
              affiliation: 'Internal OUM Academic',
              institutionName: 'Open University Malaysia',
              email: 'zabeda@oum.edu.my',
              qualification: 'PhD in Management (UKM)',
              expertiseKeywords: [
                'Strategic Management',
                'Public Sector Governance',
                'Organizational Leadership'
              ],
              mainSupervisionCount: 2,
              coSupervisionCount: 4,
              hasFullCv: true,
              cvDocumentUrl: 'CV_AssocProf_Zabeda.pdf',
              coiStatus: 'COI Declaration Complete',
              coiDeclarationCleared: true,
              isExternalEligible: false,
            ));
            apps[i] = apps[i].copyWith(supervisors: sups);
            needsReSave = true;
          }
        }
      }

      if (needsReSave) {
        saveApplications(apps);
      }

      return apps;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ApplicationStorageService] Error loading applications: $e');
      }
      return null;
    }
  }

  /// Persist applications to persistent storage synchronously.
  /// Returns true if write succeeded to durable storage, false if write failed.
  static bool saveApplications(List<ApplicationCase> applications) {
    if (_isPersisting) return true;
    _isPersisting = true;
    try {
      var appsToSave = applications;
      if (isSazrinSimulationReset()) {
        appsToSave = applications.where((a) =>
            !(a.id == 'APP-2026-SAZRIN-PGR12-1' ||
              a.id.startsWith('APP-2026-SAZRIN-PGR12-1-REV') ||
              a.id.contains('SAZRIN-PGR12-1') ||
              (a.candidateId == 'CGS-2026-PROP' && a.applicationType == ApplicationType.pgr12_1ProposalDefence))
        ).toList();
      }

      final serialized = appsToSave.map((a) {
        if (a.id == 'APP-2026-SAZRIN-PGR01') {
          return serializeApplication(enforceSazrinPgr01Historical(a));
        }
        return serializeApplication(a);
      }).toList();

      final ok1 = SharedStorageService.setString(
        kApplicationsStorageKey,
        jsonEncode(serialized),
      );
      final ok2 = SharedStorageService.setString(
        kApplicationsSchemaVersionKey,
        '$kApplicationsSchemaVersion',
      );
      return ok1 && ok2;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ApplicationStorageService] Error saving applications: $e');
      }
      return false;
    } finally {
      _isPersisting = false;
    }
  }

  /// Clear all stored application state (used in testing or factory resets).
  static void clearStorage() {
    SharedStorageService.remove(kApplicationsStorageKey);
    SharedStorageService.remove(kApplicationsSchemaVersionKey);
    SharedStorageService.remove(kSazrinSimulationResetKey);
  }

  /// Enforce authoritative historical invariants on Sazrin's completed PGR01 record.
  static ApplicationCase enforceSazrinPgr01Historical(ApplicationCase app) {
    return app.copyWith(
      stage: ApplicationStage.approved,
      readiness: ReadinessStatus.completedHistorical,
      waitingWith: WaitingWithParty.none,
      completedDate: '18 January 2026',
      queueVisibility: 'archived',
      isCompleted: true,
      isHistorical: true,
      targetPgcCycle: '',
      committeePaperStatus: 'Completed / Historical',
      nextAction: 'Supervisory appointment confirmed (SVN-AHMAD-ZAIDI-SAZRIN) — Preserved Historical Record',
      nominees: const [],
      ownership: const CaseOwnership(
        team: 'OUMGC Academic Governance',
        primaryOwner: '',
        backupOwner: '',
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Serialization
  // ---------------------------------------------------------------------------

  static Map<String, dynamic> serializeApplication(ApplicationCase a) {
    return {
      'id': a.id,
      'orbitCaseRef': a.orbitCaseRef,
      'applicationType': a.applicationType.name,
      'candidateId': a.candidateId,
      'candidateName': a.candidateName,
      if (a.candidateEmail != null) 'candidateEmail': a.candidateEmail,
      'faculty': a.faculty,
      'programme': a.programme,
      'stage': a.stage.name,
      'readiness': a.readiness.name,
      'waitingWith': a.waitingWith.name,
      'submittedDate': a.submittedDate,
      if (a.completedDate != null) 'completedDate': a.completedDate,
      'queueVisibility': a.queueVisibility,
      'isCompleted': a.isCompleted,
      'isHistorical': a.isHistorical,
      'ageDays': a.ageDays,
      'dueDays': a.dueDays,
      'isOverdue': a.isOverdue,
      'targetPgcCycle': a.targetPgcCycle,
      'committeePaperStatus': a.committeePaperStatus,
      'titleControl': {
        'approvedTitle': a.titleControl.approvedTitle,
        if (a.titleControl.proposedTitle != null)
          'proposedTitle': a.titleControl.proposedTitle,
        'hasTitleAmendment': a.titleControl.hasTitleAmendment,
        'maxWordLimit': a.titleControl.maxWordLimit,
      },
      'ownership': {
        'team': a.ownership.team,
        'primaryOwner': a.ownership.primaryOwner,
        'backupOwner': a.ownership.backupOwner,
        'managerOversight': a.ownership.managerOversight,
      },
      if (a.actualWordCount != null) 'actualWordCount': a.actualWordCount,
      'isCandidateDeclared': a.isCandidateDeclared,
      if (a.proposalChecklist != null)
        'proposalChecklist': a.proposalChecklist!.map((i) => {
          'number': i.number,
          'item': i.item,
          'specification': i.specification,
          'isCandidateCompliant': i.isCandidateCompliant,
          'supervisorStatus': i.supervisorStatus.name,
          if (i.supervisorRemarks != null) 'supervisorRemarks': i.supervisorRemarks,
          'isOfficeVerified': i.isOfficeVerified,
          if (i.officeRemarks != null) 'officeRemarks': i.officeRemarks,
          'isOptional': i.isOptional,
        }).toList(),
      if (a.turnitinSimilarity != null) 'turnitinSimilarity': a.turnitinSimilarity,
      if (a.hasPublicationsMet != null) 'hasPublicationsMet': a.hasPublicationsMet,
      'publicationStatus': a.publicationStatus.name,
      'isStaffCandidate': a.isStaffCandidate,
      'hasConflictRouting': a.hasConflictRouting,
      if (a.conflictRoutingExplanation != null)
        'conflictRoutingExplanation': a.conflictRoutingExplanation,
      'isReturnedResubmission': a.isReturnedResubmission,
      'resubmissionVersion': a.resubmissionVersion,
      if (a.blockerReason != null) 'blockerReason': a.blockerReason,
      if (a.blockerResponsibleParty != null)
        'blockerResponsibleParty': a.blockerResponsibleParty,
      'nextAction': a.nextAction,
      if (a.lastSavedAt != null) 'lastSavedAt': a.lastSavedAt!.toIso8601String(),
      'supervisors': a.supervisors.map(_serializeSupervisor).toList(),
      'previousSupervisors': a.previousSupervisors.map(_serializeSupervisor).toList(),
      if (a.changeReason != null) 'changeReason': a.changeReason,
      'nominees': a.nominees.map(_serializeNominee).toList(),
      'verification': {
        if (a.verification.verifiedBy != null)
          'verifiedBy': a.verification.verifiedBy,
        if (a.verification.verifiedAt != null)
          'verifiedAt': a.verification.verifiedAt!.toIso8601String(),
        if (a.verification.verificationNotes != null)
          'verificationNotes': a.verification.verificationNotes,
        'items': a.verification.items.map((i) => {
          'id': i.id,
          'label': i.label,
          'description': i.description,
          'isCompleted': i.isCompleted,
          'category': i.category,
          'requirementType': i.requirementType.name,
          'isRequired': i.isRequired,
        }).toList(),
      },
      'documents': a.documents.map((d) => {
        'id': d.id,
        'name': d.name,
        'fileType': d.fileType,
        'version': d.version,
        'uploadedBy': d.uploadedBy,
        'uploadedDate': d.uploadedDate,
        'sizeBytesString': d.sizeBytesString,
        'status': d.status.name,
        if (d.notes != null) 'notes': d.notes,
      }).toList(),
      'timeline': a.timeline.map((t) => {
        'id': t.id,
        'timestamp': t.timestamp,
        'title': t.title,
        'description': t.description,
        'actor': t.actor,
        'actorRole': t.actorRole,
        'stage': t.stage.name,
        'isKeyMilestone': t.isKeyMilestone,
      }).toList(),
    };
  }

  static Map<String, dynamic> _serializeSupervisor(AcademicSupervisor s) {
    return {
      'name': s.name,
      'role': s.role,
      'affiliation': s.affiliation,
      if (s.institutionName != null) 'institutionName': s.institutionName,
      if (s.email != null) 'email': s.email,
      'qualification': s.qualification,
      if (s.academicCategory != null) 'academicCategory': s.academicCategory,
      'expertiseKeywords': s.expertiseKeywords,
      'mainSupervisionCount': s.mainSupervisionCount,
      'coSupervisionCount': s.coSupervisionCount,
      'hasFullCv': s.hasFullCv,
      if (s.cvDocumentUrl != null) 'cvDocumentUrl': s.cvDocumentUrl,
      'coiStatus': s.coiStatus,
      'coiDeclarationCleared': s.coiDeclarationCleared,
      if (s.coiNotes != null) 'coiNotes': s.coiNotes,
      'isExternalEligible': s.isExternalEligible,
      if (s.eligibilityRationale != null) 'eligibilityRationale': s.eligibilityRationale,
      if (s.previousSupervisionHistory != null)
        'previousSupervisionHistory': s.previousSupervisionHistory,
      if (s.replacementJustification != null)
        'replacementJustification': s.replacementJustification,
      if (s.canonicalAcademicId != null) 'canonicalAcademicId': s.canonicalAcademicId,
    };
  }

  static Map<String, dynamic> _serializeNominee(ExaminerNominee n) {
    return {
      'name': n.name,
      'role': n.role,
      'institution': n.institution,
      'designation': n.designation,
      'qualification': n.qualification,
      'expertise': n.expertise,
      'isCvAttached': n.isCvAttached,
      if (n.cvFileName != null) 'cvFileName': n.cvFileName,
      'coiStatus': n.coiStatus,
      'isCoiCleared': n.isCoiCleared,
      if (n.coiDetails != null) 'coiDetails': n.coiDetails,
      'isPriorPdAssessor': n.isPriorPdAssessor,
      if (n.continuityRationale != null) 'continuityRationale': n.continuityRationale,
      'nominationSource': n.nominationSource,
      if (n.email != null) 'email': n.email,
      if (n.phone != null) 'phone': n.phone,
      if (n.remarks != null) 'remarks': n.remarks,
      if (n.governanceStatus != null) 'governanceStatus': n.governanceStatus,
      'isExternal': n.isExternal,
    };
  }

  // ---------------------------------------------------------------------------
  // Deserialization
  // ---------------------------------------------------------------------------

  static ApplicationCase? deserializeApplication(Map<String, dynamic> json) {
    try {
      final id = json['id'] as String;

      final typeName = json['applicationType'] as String? ?? 'pgr01Nomination';
      final appType = ApplicationType.values.firstWhere(
        (e) => e.name == typeName,
        orElse: () => ApplicationType.pgr01Nomination,
      );

      final stageName = json['stage'] as String? ?? 'approved';
      final stage = ApplicationStage.values.firstWhere(
        (e) => e.name == stageName,
        orElse: () => ApplicationStage.approved,
      );

      final readinessName = json['readiness'] as String? ?? 'completedHistorical';
      final readiness = ReadinessStatus.values.firstWhere(
        (e) => e.name == readinessName,
        orElse: () => ReadinessStatus.completedHistorical,
      );

      final waitingName = json['waitingWith'] as String? ?? 'none';
      final waitingWith = WaitingWithParty.values.firstWhere(
        (e) => e.name == waitingName,
        orElse: () => WaitingWithParty.none,
      );

      final pubName = json['publicationStatus'] as String? ?? 'verified';
      final pubStatus = PublicationRequirementStatus.values.firstWhere(
        (e) => e.name == pubName,
        orElse: () => PublicationRequirementStatus.verified,
      );

      final titleMap = json['titleControl'] as Map<String, dynamic>? ?? {};
      final titleControl = TitleControlData(
        approvedTitle: titleMap['approvedTitle'] as String? ?? '',
        proposedTitle: titleMap['proposedTitle'] as String?,
        hasTitleAmendment: titleMap['hasTitleAmendment'] as bool? ?? false,
        maxWordLimit: titleMap['maxWordLimit'] as int? ?? 16,
      );

      final ownMap = json['ownership'] as Map<String, dynamic>? ?? {};
      final ownership = CaseOwnership(
        team: ownMap['team'] as String? ?? 'OUMGC Academic Governance',
        primaryOwner: ownMap['primaryOwner'] as String? ?? '',
        backupOwner: ownMap['backupOwner'] as String? ?? '',
        managerOversight: ownMap['managerOversight'] as String? ?? 'Prototype Manager (OUMGC)',
      );

      final supervisors = (json['supervisors'] as List<dynamic>? ?? [])
          .map((s) => _deserializeSupervisor(s as Map<String, dynamic>))
          .toList();

      final prevSupervisors = (json['previousSupervisors'] as List<dynamic>? ?? [])
          .map((s) => _deserializeSupervisor(s as Map<String, dynamic>))
          .toList();

      final nominees = (json['nominees'] as List<dynamic>? ?? [])
          .map((n) => _deserializeNominee(n as Map<String, dynamic>))
          .toList();

      final verMap = json['verification'] as Map<String, dynamic>? ?? {};
      final verItems = (verMap['items'] as List<dynamic>? ?? []).map((i) {
        final itemMap = i as Map<String, dynamic>;
        final reqName = itemMap['requirementType'] as String? ?? 'mandatory';
        return VerificationItem(
          id: itemMap['id'] as String? ?? '',
          label: itemMap['label'] as String? ?? '',
          description: itemMap['description'] as String? ?? '',
          isCompleted: itemMap['isCompleted'] as bool? ?? false,
          category: itemMap['category'] as String? ?? 'Administrative',
          requirementType: CheckpointRequirementType.values.firstWhere(
            (e) => e.name == reqName,
            orElse: () => CheckpointRequirementType.mandatory,
          ),
          isRequired: itemMap['isRequired'] as bool? ?? true,
        );
      }).toList();

      final verification = VerificationChecklist(
        items: verItems,
        verifiedBy: verMap['verifiedBy'] as String?,
        verifiedAt: verMap['verifiedAt'] != null
            ? DateTime.tryParse(verMap['verifiedAt'] as String)
            : null,
        verificationNotes: verMap['verificationNotes'] as String?,
      );

      final documents = (json['documents'] as List<dynamic>? ?? []).map((d) {
        final docMap = d as Map<String, dynamic>;
        final statusName = docMap['status'] as String? ?? 'verified';
        return VersionedDocument(
          id: docMap['id'] as String? ?? '',
          name: docMap['name'] as String? ?? '',
          fileType: docMap['fileType'] as String? ?? 'PDF',
          version: docMap['version'] as String? ?? 'v1.0',
          uploadedBy: docMap['uploadedBy'] as String? ?? 'System',
          uploadedDate: docMap['uploadedDate'] as String? ?? '',
          sizeBytesString: docMap['sizeBytesString'] as String? ?? '1.2 MB',
          status: DocumentStatus.values.firstWhere(
            (e) => e.name == statusName,
            orElse: () => DocumentStatus.verified,
          ),
          notes: docMap['notes'] as String?,
        );
      }).toList();

      final timeline = (json['timeline'] as List<dynamic>? ?? []).map((t) {
        final timeMap = t as Map<String, dynamic>;
        final sName = timeMap['stage'] as String? ?? 'approved';
        return TimelineEvent(
          id: timeMap['id'] as String? ?? '',
          timestamp: timeMap['timestamp'] as String? ?? '',
          title: timeMap['title'] as String? ?? '',
          description: timeMap['description'] as String? ?? '',
          actor: timeMap['actor'] as String? ?? '',
          actorRole: timeMap['actorRole'] as String? ?? '',
          stage: ApplicationStage.values.firstWhere(
            (e) => e.name == sName,
            orElse: () => ApplicationStage.approved,
          ),
          isKeyMilestone: timeMap['isKeyMilestone'] as bool? ?? false,
        );
      }).toList();

      final candId = json['candidateId'] as String? ?? '';
      final isSazrinPgr01 = id == 'APP-2026-SAZRIN-PGR01';
      final isAhmadRazakPgr01 = id == 'APP-2026-0101' ||
          (candId == 'CGS-2023-8819' && appType == ApplicationType.pgr01Nomination);
      final isHistoricalPgr01 = isSazrinPgr01 || isAhmadRazakPgr01;

      final queueVisibility = isHistoricalPgr01
          ? 'archived'
          : (json['queueVisibility'] as String? ?? 'operational');

      final isHistorical = isHistoricalPgr01
          ? true
          : (json['isHistorical'] as bool? ?? (queueVisibility == 'archived'));

      final isCompleted = isHistoricalPgr01
          ? true
          : (json['isCompleted'] as bool? ?? isHistorical);

      final effectiveWaitingWith = isHistoricalPgr01
          ? WaitingWithParty.none
          : waitingWith;

      final effectiveStage = isHistoricalPgr01
          ? ApplicationStage.approved
          : stage;

      final effectiveReadiness = isHistoricalPgr01
          ? ReadinessStatus.completedHistorical
          : readiness;

      final effectiveCompletedDate = isSazrinPgr01
          ? (json['completedDate'] as String? ?? '18 January 2026')
          : isAhmadRazakPgr01
              ? (json['completedDate'] as String? ?? '24 August 2026')
              : json['completedDate'] as String?;

      final effectiveNominees = isHistoricalPgr01
          ? const <ExaminerNominee>[]
          : nominees;

      final effectiveOwnership = isHistoricalPgr01
          ? const CaseOwnership(
              team: 'OUMGC Academic Governance',
              primaryOwner: '',
              backupOwner: '',
            )
          : ownership;

      final isPgr12Submitted = appType == ApplicationType.pgr12_1ProposalDefence &&
          effectiveStage != ApplicationStage.draft;
      final isPastSupervisorStage = isPgr12Submitted &&
          (effectiveStage == ApplicationStage.facultyReview ||
              effectiveStage == ApplicationStage.oumgcVerification ||
              effectiveStage == ApplicationStage.readyForPgc ||
              effectiveStage == ApplicationStage.submittedToPgc ||
              effectiveStage == ApplicationStage.approved);
      final isOumgcCleared = isPgr12Submitted &&
          (effectiveStage == ApplicationStage.readyForPgc ||
              effectiveStage == ApplicationStage.submittedToPgc ||
              effectiveStage == ApplicationStage.approved);

      final isCandidateDeclared = isPgr12Submitted
          ? true
          : (json['isCandidateDeclared'] as bool? ?? false);
      final rawChecklist = json['proposalChecklist'] as List<dynamic>?;
      List<ProposalFormattingChecklistItem>? proposalChecklist;
      if (rawChecklist != null) {
        proposalChecklist = authoritativeProposalFormattingChecklist.map<ProposalFormattingChecklistItem>((authItem) {
          final savedMatch = rawChecklist.whereType<Map>().where(
            (m) => m['number'] == authItem.number,
          ).firstOrNull;
          if (savedMatch != null) {
            final supStatusStr = savedMatch['supervisorStatus'] as String? ?? 'pendingReview';
            var supStatus = SupervisorItemVerificationStatus.values.where(
              (s) => s.name == supStatusStr,
            ).firstOrNull ?? SupervisorItemVerificationStatus.pendingReview;
            if (isPastSupervisorStage && supStatus == SupervisorItemVerificationStatus.pendingReview) {
              supStatus = SupervisorItemVerificationStatus.verified;
            }
            return authItem.copyWith(
              isCandidateCompliant: isPgr12Submitted
                  ? true
                  : (savedMatch['isCandidateCompliant'] as bool? ?? false),
              supervisorStatus: supStatus,
              supervisorRemarks: savedMatch['supervisorRemarks'] as String?,
              isOfficeVerified: isOumgcCleared
                  ? true
                  : (savedMatch['isOfficeVerified'] as bool? ?? false),
              officeRemarks: savedMatch['officeRemarks'] as String?,
              isOptional: savedMatch['isOptional'] as bool? ?? authItem.isOptional,
            );
          }
          return authItem.copyWith(
            isCandidateCompliant: isPgr12Submitted ? true : authItem.isCandidateCompliant,
            supervisorStatus: isPastSupervisorStage
                ? SupervisorItemVerificationStatus.verified
                : authItem.supervisorStatus,
            isOfficeVerified: isOumgcCleared ? true : authItem.isOfficeVerified,
          );
        }).toList();
      } else if (isPgr12Submitted) {
        proposalChecklist = authoritativeProposalFormattingChecklist
            .map((authItem) => authItem.copyWith(
                  isCandidateCompliant: true,
                  supervisorStatus: isPastSupervisorStage
                      ? SupervisorItemVerificationStatus.verified
                      : authItem.supervisorStatus,
                  isOfficeVerified: isOumgcCleared,
                ))
            .toList();
      }

      return ApplicationCase(
        id: id,
        orbitCaseRef: json['orbitCaseRef'] as String? ?? '',
        applicationType: appType,
        candidateId: json['candidateId'] as String? ?? '',
        candidateName: json['candidateName'] as String? ?? '',
        candidateEmail: json['candidateEmail'] as String?,
        faculty: json['faculty'] as String? ?? '',
        programme: json['programme'] as String? ?? '',
        stage: effectiveStage,
        readiness: effectiveReadiness,
        waitingWith: effectiveWaitingWith,
        submittedDate: json['submittedDate'] as String? ?? '',
        completedDate: effectiveCompletedDate,
        queueVisibility: queueVisibility,
        isCompleted: isCompleted,
        isHistorical: isHistorical,
        ageDays: json['ageDays'] as int? ?? 0,
        dueDays: json['dueDays'] as int? ?? 0,
        isOverdue: json['isOverdue'] as bool? ?? false,
        targetPgcCycle: isHistoricalPgr01 ? '' : (json['targetPgcCycle'] as String? ?? ''),
        committeePaperStatus: isHistoricalPgr01 ? 'Completed / Historical' : (json['committeePaperStatus'] as String? ?? ''),
        titleControl: titleControl,
        ownership: effectiveOwnership,
        supervisors: supervisors,
        previousSupervisors: prevSupervisors,
        changeReason: json['changeReason'] as String?,
        nominees: effectiveNominees,
        actualWordCount: json['actualWordCount'] as int?,
        isCandidateDeclared: isCandidateDeclared,
        proposalChecklist: proposalChecklist,
        turnitinSimilarity: (json['turnitinSimilarity'] as num?)?.toDouble(),
        hasPublicationsMet: json['hasPublicationsMet'] as bool?,
        publicationStatus: pubStatus,
        isStaffCandidate: json['isStaffCandidate'] as bool? ?? false,
        hasConflictRouting: json['hasConflictRouting'] as bool? ?? false,
        conflictRoutingExplanation: json['conflictRoutingExplanation'] as String?,
        isReturnedResubmission: json['isReturnedResubmission'] as bool? ?? false,
        resubmissionVersion: json['resubmissionVersion'] as int? ?? 1,
        blockerReason: json['blockerReason'] as String?,
        blockerResponsibleParty: json['blockerResponsibleParty'] as String?,
        nextAction: json['nextAction'] as String? ?? '',
        verification: verification,
        documents: documents,
        timeline: timeline,
        lastSavedAt: json['lastSavedAt'] != null
            ? DateTime.tryParse(json['lastSavedAt'] as String)
            : null,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ApplicationStorageService] Error deserializing application: $e');
      }
      return null;
    }
  }

  static AcademicSupervisor _deserializeSupervisor(Map<String, dynamic> s) {
    return AcademicSupervisor(
      name: s['name'] as String? ?? '',
      role: s['role'] as String? ?? 'Main Supervisor',
      affiliation: s['affiliation'] as String? ?? 'Internal OUM Academic',
      institutionName: s['institutionName'] as String?,
      email: s['email'] as String?,
      qualification: s['qualification'] as String? ?? '',
      academicCategory: s['academicCategory'] as String?,
      expertiseKeywords: (s['expertiseKeywords'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      mainSupervisionCount: s['mainSupervisionCount'] as int? ?? 0,
      coSupervisionCount: s['coSupervisionCount'] as int? ?? 0,
      hasFullCv: s['hasFullCv'] as bool? ?? true,
      cvDocumentUrl: s['cvDocumentUrl'] as String?,
      coiStatus: s['coiStatus'] as String? ?? 'COI Declaration Complete',
      coiDeclarationCleared: s['coiDeclarationCleared'] as bool? ?? true,
      coiNotes: s['coiNotes'] as String?,
      isExternalEligible: s['isExternalEligible'] as bool? ?? true,
      eligibilityRationale: s['eligibilityRationale'] as String?,
      previousSupervisionHistory: s['previousSupervisionHistory'] as String?,
      replacementJustification: s['replacementJustification'] as String?,
      canonicalAcademicId: s['canonicalAcademicId'] as String?,
    );
  }

  static ExaminerNominee _deserializeNominee(Map<String, dynamic> n) {
    return ExaminerNominee(
      name: n['name'] as String? ?? '',
      role: n['role'] as String? ?? 'External Assessor',
      institution: n['institution'] as String? ?? '',
      designation: n['designation'] as String? ?? 'Professor',
      qualification: n['qualification'] as String? ?? '',
      expertise: n['expertise'] as String? ?? '',
      email: n['email'] as String?,
      phone: n['phone'] as String?,
      nominationSource: n['nominationSource'] as String? ?? 'Main Supervisor',
      isCvAttached: n['isCvAttached'] as bool? ?? true,
      cvFileName: n['cvFileName'] as String?,
      coiStatus: n['coiStatus'] as String? ?? 'COI Declaration Complete',
      isCoiCleared: n['isCoiCleared'] as bool? ?? true,
      coiDetails: n['coiDetails'] as String?,
      isPriorPdAssessor: n['isPriorPdAssessor'] as bool? ?? false,
      continuityRationale: n['continuityRationale'] as String?,
      governanceStatus: n['governanceStatus'] as String?,
      remarks: n['remarks'] as String?,
      isExternal: n['isExternal'] as bool? ?? true,
    );
  }
}
