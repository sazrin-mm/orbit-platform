import 'package:flutter/foundation.dart';
import '../../../config/institution_config.dart';
import '../../../shared/services/file_service/orbit_platform_file.dart';
import '../../../canonical/registries/academic_registry.dart';
import '../../../canonical/registries/organisational_assignment_resolver.dart';
import '../../../canonical/services/supervision_handoff_execution_service.dart';
import '../../../canonical/services/supervision_resolver.dart';
import '../../../canonical/services/canonical_compatibility_adapter.dart';
import '../../governance/data/mock_governance_repository.dart';
import '../../governance/models/governance_models.dart' as gov;
import '../../governance/models/governance_models.dart' show ProgrammeLevelHelper, ProgrammeLevel;
import '../../governance/view_models/governance_view_model.dart' as gov_vm;
import '../../supervision/models/academic_report_forms.dart'
    show
        Pgr09Recommendation,
        Pgr11_1AssessorReport,
        Pgr11_1AssessmentResult,
        Pgr11_2ChairpersonReport,
        Pgr12_1SupervisorReport,
        Pgr12_2SupervisorReport,
        ProposalFormattingChecklistItem,
        ThesisFormattingChecklistItem,
        authoritativeProposalFormattingChecklist,
        authoritativeThesisFormattingChecklist,
        ExternalAssessorNominee,
        AssessorNominationSource,
        AssessorNominationGovernanceStatus,
        SupervisorItemVerificationStatus,
        isValidPgr12WordCount;
import '../../../canonical/services/proposal_defence_report_repository.dart';
import '../../supervision/models/academic_profile_models.dart';
import '../../supervision/models/supervisee_models.dart';
import '../../supervision/models/research_length_policy.dart';
import '../data/mock_applications_data.dart';
import '../data/pgr12_1_uat_fixture.dart';
import '../models/application_models.dart';
import '../services/application_storage_service.dart';
import '../../../shared/services/notifications/orbit_notification_service.dart';
import '../../../canonical/services/proposal_payload_repository.dart';
import '../../../canonical/services/assessor_appointment_service.dart';

/// Structured candidate lifecycle stages derived strictly from domain entity state
enum CandidateLifecycleStage {
  preResearch,
  proposalDevelopment,
  proposalDefenceInFlight,
  postProposalDefenceCorrection,
  thesisVivaPreparation,
  vivaInFlight,
  vivaScheduled,
  postVivaCorrection,
  completed,
}

/// Result of evaluating gating preconditions for staging a PGR12-1 case for PGC.
class Pgr12StagingValidationResult {
  const Pgr12StagingValidationResult({
    required this.isValid,
    required this.errors,
  });

  final bool isValid;
  final List<String> errors;
}

/// ViewModel managing state, metrics, filtering, continuous autosave, and governance
/// actions for ORBIT Applications Management Centre (ORB-UI-M02).
class ApplicationsViewModel extends ChangeNotifier {
  static ApplicationsViewModel? _currentInstance;
  static ApplicationsViewModel? get currentInstance => _currentInstance;

  ApplicationsViewModel({
    List<ApplicationCase>? initialData,
    bool enablePgr12_1Uat = false,
  }) {
    _currentInstance = this;
    _lastAutosaveTime = DateTime.now();
    _isPgr12_1UatModeEnabled = enablePgr12_1Uat;
    if (enablePgr12_1Uat) {
      _pgr12_1UatCase = Pgr12_1UatFixture.createReturnedFixture();
    }

    // Step 1: Load persisted applications if available, otherwise baseline fixtures
    if (initialData != null) {
      _applications = List.from(initialData);
    } else {
      final persisted = ApplicationStorageService.loadApplications();
      if (persisted != null && persisted.isNotEmpty) {
        _applications = persisted;
      } else {
        _applications = List.from(MockApplicationsData.initialApplications);
      }
      ProposalPayloadRepository.hydrateFromPersistentStorage();
    }

    // Step 2: One-time authoritative execution of PO-authorised Sazrin PGR12-1 reset, or enforce clean candidate state
    if (!ApplicationStorageService.isAuthorisedResetExecuted()) {
      resetSazrinPgr12_1Simulation();
      ApplicationStorageService.setAuthorisedResetExecuted(true);
    } else if (ApplicationStorageService.isSazrinSimulationReset()) {
      _applications.removeWhere((a) =>
          (a.id == 'APP-2026-SAZRIN-PGR12-1' ||
           a.id.startsWith('APP-2026-SAZRIN-PGR12-1-REV') ||
           a.id.contains('SAZRIN-PGR12-1') ||
           (a.candidateId == 'CGS-2026-PROP' && a.applicationType == ApplicationType.pgr12_1ProposalDefence)));
    }

    // Step 3: Authoritative lifecycle reconciliation & migration
    _reconcileSazrinCaseIfWordCountMissing();
    _reconcileAhmadRazakCase();

    // Step 4: Persist the migrated result so state survives refresh (Ctrl+F5) and restart
    ApplicationStorageService.saveApplications(_applications);

    // Step 5: Diagnostic logging in debug mode
    if (kDebugMode) {
      final diag = inspectPgr01BootDiagnostics();
      debugPrint('[ApplicationsViewModel Boot] PGR01 State: $diag');
    }
  }

  void _reconcileSazrinCaseIfWordCountMissing() {
    // 1. Reconcile duplicates: ensure at most one canonical case: APP-2026-SAZRIN-PGR12-1
    final sazrinIndices = <int>[];
    for (int i = 0; i < _applications.length; i++) {
      final a = _applications[i];
      if ((a.candidateId == 'CGS-2026-PROP' || a.id == 'APP-2026-SAZRIN-PGR12-1') &&
          a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
          !a.isReturnedResubmission) {
        sazrinIndices.add(i);
      }
    }

    if (sazrinIndices.length > 1) {
      final authIndex = sazrinIndices.firstWhere(
        (i) => _applications[i].id == 'APP-2026-SAZRIN-PGR12-1',
        orElse: () => sazrinIndices.first,
      );
      final toRemoveIds = sazrinIndices
          .where((i) => i != authIndex)
          .map((i) => _applications[i].id)
          .toSet();
      _applications.removeWhere((a) => toRemoveIds.contains(a.id));
    }

    // Ensure only canonical report key APP-2026-SAZRIN-PGR12-1 is retained
    final legacyReport = _pgr12_1Reports.remove('CGS-2026-PROP') ??
        _pgr12_1Reports.remove('APP-2026-SAZRIN-PGR12-1_v1') ??
        _pgr12_1Reports.remove('CGS-2026-PROP_v1');
    if (legacyReport != null && !_pgr12_1Reports.containsKey('APP-2026-SAZRIN-PGR12-1')) {
      _pgr12_1Reports['APP-2026-SAZRIN-PGR12-1'] = legacyReport;
    }
    _pgr12_1Reports.remove('CGS-2026-PROP');
    _pgr12_1Reports.remove('APP-2026-SAZRIN-PGR12-1_v1');
    _pgr12_1Reports.remove('CGS-2026-PROP_v1');

    // Suppress any stale notifications from Dr. Nusrah queue for Sazrin when no active review exists
    final activeApp = _applications.where((a) => a.id == 'APP-2026-SAZRIN-PGR12-1').firstOrNull;
    if (activeApp == null || activeApp.stage != ApplicationStage.facultyReview) {
      OrbitNotificationService.instance.removeNotificationsWhere(
        personaId: 'ACAD-NUSRAH-SAMAT',
        test: (item) =>
            item.targetEntityId == 'CGS-2026-PROP' ||
            item.targetEntityId == 'APP-2026-SAZRIN-PGR12-1' ||
            item.message.contains('Sazrin'),
      );
    }

    // 2. Authoritative migration and preservation of completed PGR01 supervisor nomination
    reconcileSazrinPgr01Lifecycle();
  }

  /// Authoritative lifecycle classification & migration for Sazrin bin Mohd's completed PGR01 record.
  /// Ensures APP-2026-SAZRIN-PGR01 is marked Completed / Historical, archived, waitingWith: none,
  /// owner: none/null, and completedDate: '18 January 2026', while permanently preserving it in
  /// candidate history, audit trail, archived applications, and supervisory appointment history.
  void reconcileSazrinPgr01Lifecycle() {
    const sazrinCandId = 'CGS-2026-PROP';
    const sazrinPgr01Id = 'APP-2026-SAZRIN-PGR01';
    final pgr01Index = _applications.indexWhere((a) =>
        a.id == sazrinPgr01Id ||
        (a.candidateId == sazrinCandId &&
            a.applicationType == ApplicationType.pgr01Nomination));

    if (pgr01Index != -1) {
      final existing = _applications[pgr01Index];
      _applications[pgr01Index] = existing.copyWith(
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
    } else {
      _applications.add(
        const ApplicationCase(
          id: sazrinPgr01Id,
          orbitCaseRef: 'ORB-PGR01-2026-099',
          applicationType: ApplicationType.pgr01Nomination,
          candidateId: sazrinCandId,
          candidateName: 'Sazrin bin Mohd',
          candidateEmail: 'sazrin.mohd@oum.edu.my',
          faculty: 'Faculty of Business and Management',
          programme: 'Doctor of Business Administration (DBA)',
          stage: ApplicationStage.approved,
          readiness: ReadinessStatus.completedHistorical,
          waitingWith: WaitingWithParty.none,
          submittedDate: '18 Jan 2026',
          completedDate: '18 January 2026',
          queueVisibility: 'archived',
          isCompleted: true,
          isHistorical: true,
          ageDays: 0,
          dueDays: 0,
          isOverdue: false,
          targetPgcCycle: '',
          committeePaperStatus: 'Completed / Historical',
          nextAction: 'Supervisory appointment confirmed (SVN-AHMAD-ZAIDI-SAZRIN) — Preserved Historical Record',
          nominees: [],
          titleControl: TitleControlData(
            approvedTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
            hasTitleAmendment: false,
          ),
          ownership: CaseOwnership(
            team: 'OUMGC Academic Governance',
            primaryOwner: '',
            backupOwner: '',
          ),
          supervisors: [
            AcademicSupervisor(
              name: 'Prof. Dr. Ahmad Zaidi',
              canonicalAcademicId: 'supervisor_ahmad_zaidi',
              role: 'Main Supervisor',
              affiliation: 'Internal OUM Academic',
              institutionName: 'Open University Malaysia',
              email: 'ahmad_zaidi@oum.edu.my',
              qualification: 'PhD in Human Resource Management',
              expertiseKeywords: [
                'Human Resource Management',
                'Job Performance',
                'Public Sector',
                'Organisational Behaviour'
              ],
              mainSupervisionCount: 1,
              coSupervisionCount: 0,
              hasFullCv: true,
              cvDocumentUrl: 'CV_Prof_Ahmad_Zaidi.pdf',
              coiStatus: 'COI Declaration Complete',
              coiDeclarationCleared: true,
            ),
          ],
          documents: [],
          timeline: [
            TimelineEvent(
              id: 'TL-099-3',
              timestamp: '18 Feb 2026, 10:00 AM',
              title: 'PGC Supervisory Appointment Endorsed',
              description: 'Postgraduate Committee approved appointment (SVN-AHMAD-ZAIDI-SAZRIN).',
              actor: 'PGC Committee',
              actorRole: 'Governance Authority',
              stage: ApplicationStage.approved,
              isKeyMilestone: true,
            ),
          ],
        ),
      );
    }
    ApplicationStorageService.saveApplications(_applications);
  }

  void _reconcileAhmadRazakCase() {
    final ahmadIdx = _applications.indexWhere(
      (a) => a.id == 'APP-2026-AHMAD-PGR12-1' || a.candidateId == 'CGS-2023-8819',
    );
    if (ahmadIdx == -1) return;

    final app = _applications[ahmadIdx];
    final checklist = app.proposalChecklist;
    final isAdminFormattingComplete = checklist != null &&
        checklist.isNotEmpty &&
        checklist.length == 13 &&
        checklist.every((i) => i.isOfficeVerified);

    // If admin formatting is incomplete, ensure application is in oumgcVerification (cannot be readyForPgc)
    final needsStageRevert = !isAdminFormattingComplete &&
        app.stage == ApplicationStage.readyForPgc;

    // Ensure all 3 proposed assessor nominees from supervisor are present
    final existingNominees = List<ExaminerNominee>.from(app.nominees);
    final hasZulkifli = existingNominees.any((n) => n.name.toLowerCase().contains('zulkifli'));
    if (!hasZulkifli) {
      existingNominees.add(
        const ExaminerNominee(
          name: 'Prof. Dr. Zulkifli Rahman',
          role: 'External Assessor',
          institution: 'Universiti Kebangsaan Malaysia',
          designation: 'Professor',
          qualification: 'PhD (Edu) - Instructional Technology; MEd (Instructional Technology)',
          expertise: 'Digital Assessment, Educational Tech, ODL Frameworks',
          isExternal: true,
          isCvAttached: true,
          cvFileName: 'Prof_Dr_Zulkifli_Rahman_CV_2026.pdf',
          coiStatus: 'COI Declaration Complete',
          isCoiCleared: true,
          nominationSource: 'Main Supervisor',
        ),
      );
    }

    final hasFaridah = existingNominees.any((n) => n.name.toLowerCase().contains('faridah'));
    if (!hasFaridah) {
      existingNominees.add(
        const ExaminerNominee(
          name: 'Dr. Faridah Kassim',
          role: 'External Assessor',
          institution: 'Universiti Sains Malaysia',
          designation: 'Senior Lecturer',
          qualification: 'PhD (Science) - STEM Education; MSc (Nanotechnology)',
          expertise: 'STEM Pedagogy, Curriculum Development',
          isExternal: true,
          isCvAttached: true,
          cvFileName: 'Dr_Faridah_Kassim_CV_2026.pdf',
          coiStatus: 'COI Declaration Complete',
          isCoiCleared: true,
          nominationSource: 'Main Supervisor',
        ),
      );
    }

    final hasZabidi = existingNominees.any((n) =>
        n.name.toLowerCase().contains('zabidi') ||
        n.name.toLowerCase().contains('zaidi') ||
        n.name.toLowerCase().contains('admah'));
    if (!hasZabidi) {
      existingNominees.add(
        const ExaminerNominee(
          name: 'PROF. DR. AHMAD ZABIDI BIN ABDUL RAZAK',
          role: 'External Assessor',
          institution: 'UNIVERSITY MALAYA (UM)',
          designation: 'PROFESSOR',
          qualification: 'PHD',
          expertise: 'LEADERSHIP, HOLISTIC HUMAN DEVELOPMENT, HUMAN RESOURCE PLANNING AND TALENT DEVELOPMENT',
          isExternal: true,
          isCvAttached: true,
          cvFileName: 'CV_PROF DR AHMAD ZABIDI ABDUL RAZAK.pdf',
          coiStatus: 'COI Declaration Complete',
          isCoiCleared: true,
          nominationSource: 'Main Supervisor',
        ),
      );
    }

    final sanitizedNominees = existingNominees.map((n) {
      final isZabidi = n.name.toLowerCase().contains('zabidi') ||
          n.name.toLowerCase().contains('zaidi') ||
          n.name.toLowerCase().contains('admah');
      final isFaridah = n.name.toLowerCase().contains('faridah');
      return n.copyWith(
        name: isZabidi ? 'PROF. DR. AHMAD ZABIDI BIN ABDUL RAZAK' : n.name,
        institution: isZabidi ? 'UNIVERSITY MALAYA (UM)' : n.institution,
        isExternal: true,
        nominationSource: 'Main Supervisor',
        cvFileName: n.cvFileName ??
            (isZabidi
                ? 'CV_PROF DR AHMAD ZABIDI ABDUL RAZAK.pdf'
                : (isFaridah
                    ? 'Dr_Faridah_Kassim_CV_2026.pdf'
                    : 'Prof_Dr_Zulkifli_Rahman_CV_2026.pdf')),
      );
    }).toList();

    _applications[ahmadIdx] = app.copyWith(
      stage: needsStageRevert ? ApplicationStage.oumgcVerification : app.stage,
      readiness: needsStageRevert ? ReadinessStatus.actionRequired : app.readiness,
      waitingWith: needsStageRevert ? WaitingWithParty.oumgc : app.waitingWith,
      nominees: sanitizedNominees,
    );
  }

  /// Diagnostic introspection of PGR01 boot and authoritative lifecycle state
  Map<String, dynamic> inspectPgr01BootDiagnostics() {
    final app = _applications.where((a) => a.id == 'APP-2026-SAZRIN-PGR01').firstOrNull;
    return {
      'fixtureSource': 'MockApplicationsData.initialApplications',
      'persistedStorageSource': ApplicationStorageService.hasPersistedData()
          ? 'SharedStorageService(orbit_applications_state_v1)'
          : 'None (Initial Baseline Fixture)',
      'migrationSource': 'ApplicationsViewModel.reconcileSazrinPgr01Lifecycle',
      'reconciliationSource': '_reconcileSazrinCaseIfWordCountMissing',
      'finalLifecycleFlags': {
        'isCompleted': app?.isCompleted,
        'isHistorical': app?.isHistorical,
        'isOperational': app?.isOperational,
        'activeQueueVisible': app?.activeQueueVisible,
      },
      'finalQueueVisibility': app?.queueVisibility,
      'finalWaitingWith': app?.waitingWith.name,
      'finalOwner': app?.owner,
      'status': app?.status,
      'nomineesCount': app?.nominees.length,
    };
  }

  late List<ApplicationCase> _applications;
  String _activeTab = 'all';
  String _activeQuickFilter = 'All';
  String _selectedFaculty = 'All Faculties';
  String _selectedProgramme = 'All Programmes';
  String _selectedStage = 'All Stages';
  String _selectedPgcCycle = 'All Cycles';
  String _searchQuery = '';
  ApplicationCase? _selectedCase;
  String _activeCaseTab = 'overview';
  bool _isAutosaving = false;
  late DateTime _lastAutosaveTime;

  // PGR12-1 Isolated UAT Fixture State
  bool _isPgr12_1UatModeEnabled = false;
  bool _showUatControls = false;
  ApplicationCase? _pgr12_1UatCase;
  final Map<String, Pgr12_1SupervisorReport> _pgr12_1Reports = {};
  final Map<String, Pgr12_2SupervisorReport> _pgr12_2Reports = {};

  // Candidate draft word count & checklists persistence
  final Map<String, int> _candidateDraftWordCounts = {};
  final Map<String, List<ProposalFormattingChecklistItem>> _candidateProposalChecklists = {};
  final Map<String, List<ThesisFormattingChecklistItem>> _candidateThesisChecklists = {};
  final Map<String, bool> _candidateDeclarations = {};
  final Map<String, List<VersionedDocument>> _candidateDraftDocuments = {};
  final Map<String, Pgr11_1AssessmentResult> _officialPdOutcomes = {};

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------
  List<ApplicationCase> get applications => List.unmodifiable(_applications);
  String get activeTab => _activeTab;
  String get activeQuickFilter => _activeQuickFilter;
  String get selectedFaculty => _selectedFaculty;
  String get selectedProgramme => _selectedProgramme;
  String get selectedStage => _selectedStage;
  String get selectedPgcCycle => _selectedPgcCycle;
  String get searchQuery => _searchQuery;
  ApplicationCase? get selectedCase => _selectedCase;
  String get activeCaseTab => _activeCaseTab;
  bool get isAutosaving => _isAutosaving;
  DateTime get lastAutosaveTime => _lastAutosaveTime;

  // UAT Fixture & Persistence Getters / Methods
  bool get isPgr12_1UatModeEnabled => _isPgr12_1UatModeEnabled;
  bool get showUatControls => _showUatControls;
  ApplicationCase? get pgr12_1UatCase => _pgr12_1UatCase;

  void setShowUatControls(bool show) {
    _showUatControls = show;
    notifyListeners();
  }

  void setPgr12_1UatMode(bool enabled) {
    _isPgr12_1UatModeEnabled = enabled;
    if (enabled && _pgr12_1UatCase == null) {
      _pgr12_1UatCase = Pgr12_1UatFixture.createReturnedFixture();
    }
    notifyListeners();
  }

  Pgr12_1SupervisorReport? getPgr12_1Report(String caseId, {bool enablePgr12_1Uat = false}) {
    if (caseId == 'APP-2026-SAZRIN-PGR01' || caseId.contains('PGR01')) {
      return null;
    }
    Pgr12_1SupervisorReport? rep;
    if (_pgr12_1Reports.containsKey(caseId)) {
      rep = _pgr12_1Reports[caseId];
    } else {
      rep = _pgr12_1Reports.values
          .where((r) => r.applicationId == caseId)
          .firstOrNull;
    }
    if (rep != null) {
      final r = rep;
      final app = _applications
          .where((a) => a.id == r.applicationId)
          .firstOrNull;
      if (app != null) {
        rep.candidateActualWordCount = app.actualWordCount;
        if (app.nominees.isNotEmpty &&
            (rep.proposedAssessorNominees.length < app.nominees.length ||
             rep.proposedAssessorNominees.isEmpty)) {
          rep.proposedAssessorNominees = app.nominees.map((n) {
            final isDir = n.nominationSource.toLowerCase().contains('directory') ||
                n.nominationSource.toLowerCase().contains('orbit');
            return ExternalAssessorNominee(
              name: n.name,
              institution: n.institution,
              qualification: n.qualification,
              expertise: n.expertise,
              email: n.email ?? '',
              phone: n.phone ?? '',
              source: isDir
                  ? AssessorNominationSource.orbitDirectory
                  : AssessorNominationSource.newExternalNomination,
              isCvReused: n.isCvAttached && isDir,
              cvFileName: n.cvFileName,
              governanceStatus: AssessorNominationGovernanceStatus.verifiedForTabling,
            );
          }).toList();
        }
      }
      rep.normalizeChecklist();
    }
    return rep;
  }

  Pgr12_1SupervisorReport getOrCreatePgr12_1Report(
    ApplicationCase app, {
    String? supervisorName,
  }) {
    if (app.id == 'APP-2026-SAZRIN-PGR01' || app.applicationType != ApplicationType.pgr12_1ProposalDefence) {
      throw ArgumentError('getOrCreatePgr12_1Report is only valid for PGR12-1 applications (requested: ${app.id}).');
    }
    final propDocName = app.documents.where((d) => d.name.toLowerCase().contains('proposal')).firstOrNull?.name ??
        app.documents.firstOrNull?.name ??
        'Research_Proposal_Chapters_1_to_3_${app.candidateId}.pdf';
    final existing = _pgr12_1Reports[app.id];
    if (existing != null) {
      if (app.actualWordCount != null) {
        existing.candidateActualWordCount = app.actualWordCount;
      }
      existing.proposalDocumentName = propDocName;
      if (app.nominees.isNotEmpty &&
          (existing.proposedAssessorNominees.length < app.nominees.length ||
           existing.proposedAssessorNominees.isEmpty)) {
        existing.proposedAssessorNominees = app.nominees.map((n) {
          final isDir = n.nominationSource.toLowerCase().contains('directory') ||
              n.nominationSource.toLowerCase().contains('orbit');
          return ExternalAssessorNominee(
            name: n.name,
            institution: n.institution,
            qualification: n.qualification,
            expertise: n.expertise,
            email: n.email ?? '',
            phone: n.phone ?? '',
            source: isDir
                ? AssessorNominationSource.orbitDirectory
                : AssessorNominationSource.newExternalNomination,
            isCvReused: n.isCvAttached && isDir,
            cvFileName: n.cvFileName,
            governanceStatus: AssessorNominationGovernanceStatus.verifiedForTabling,
          );
        }).toList();
      }
      final bool isPastSup = !ApplicationsViewModel.isSupervisorEndorsementAllowed(app.stage);
      if (isPastSup && isValidPgr12WordCount(app.actualWordCount)) {
        existing.isFormattingChecklistVerifiedBySupervisor = true;
        existing.formattingChecklistVerifiedBy ??= (supervisorName ?? app.supervisors.firstOrNull?.name ?? 'Prof. Dr. Ahmad Zaidi');
        existing.formattingChecklistVerifiedAt ??= DateTime(2026, 10, 10, 14, 0);
        existing.isDraft = false;
        for (final item in existing.formattingChecklistItems) {
          item.supervisorStatus = SupervisorItemVerificationStatus.verified;
        }
      }
      existing.normalizeChecklist();
      _pgr12_1Reports[app.id] = existing;
      return existing;
    }
    final effectiveSupName = supervisorName ??
        app.supervisors.firstOrNull?.name ??
        'Prof. Dr. Ahmad Zaidi';
    final bool isPastSup = !ApplicationsViewModel.isSupervisorEndorsementAllowed(app.stage);
    final bool isWordCountOk = isValidPgr12WordCount(app.actualWordCount);

    final report = Pgr12_1SupervisorReport(
      id: 'PGR12-1-${app.id}',
      applicationId: app.id,
      candidateId: app.candidateId,
      candidateName: app.candidateName,
      programme: app.programme,
      learningCentre: 'Main Campus (Kuala Lumpur)',
      icPassportNumber: '••••••••••••',
      intake: app.candidateId == 'CGS-2026-PROP'
          ? 'January 2026 Intake'
          : 'May 2023 Intake',
      currentSemester: app.candidateId == 'CGS-2026-PROP' ? 'Semester 2' : 'Semester 4',
      researchTitle: app.titleControl.activeTitle,
      supervisorName: effectiveSupName,
      supervisorAffiliation:
          AcademicProfileRepository.getProfileByName(effectiveSupName).faculty,
      candidateActualWordCount: app.actualWordCount,
      proposalDocumentName: propDocName,
      isDraft: !isPastSup,
      isFormattingChecklistVerifiedBySupervisor: isPastSup && isWordCountOk,
      formattingChecklistVerifiedBy: (isPastSup && isWordCountOk) ? effectiveSupName : null,
      formattingChecklistVerifiedAt: (isPastSup && isWordCountOk) ? DateTime(2026, 10, 10, 14, 0) : null,
      proposedAssessorNominees: app.nominees.isNotEmpty
          ? app.nominees.map((n) {
              final isDir = n.nominationSource.toLowerCase().contains('directory') ||
                  n.nominationSource.toLowerCase().contains('orbit');
              return ExternalAssessorNominee(
                name: n.name,
                institution: n.institution,
                qualification: n.qualification,
                expertise: n.expertise,
                email: n.email ?? '',
                phone: n.phone ?? '',
                source: isDir
                    ? AssessorNominationSource.orbitDirectory
                    : AssessorNominationSource.newExternalNomination,
                isCvReused: n.isCvAttached && isDir,
                cvFileName: n.cvFileName,
                governanceStatus: AssessorNominationGovernanceStatus.verifiedForTabling,
              );
            }).toList()
          : null,
    );
    if (isPastSup && isWordCountOk) {
      for (final item in report.formattingChecklistItems) {
        item.supervisorStatus = SupervisorItemVerificationStatus.verified;
      }
    }
    report.normalizeChecklist();
    _pgr12_1Reports[app.id] = report;
    return report;
  }

  void saveSupervisorPgr12_1Draft(Pgr12_1SupervisorReport report) {
    report.normalizeChecklist();
    _pgr12_1Reports[report.applicationId] = report;
    final appIdx = _applications.indexWhere((a) =>
        a.id == report.applicationId);
    if (appIdx != -1) {
      final app = _applications[appIdx];
      final mappedNominees = report.proposedAssessorNominees.map((n) {
        final isDir = n.source == AssessorNominationSource.orbitDirectory;
        return ExaminerNominee(
          name: n.name,
          role: 'External Assessor',
          institution: n.institution,
          designation: 'External Assessor',
          qualification: n.qualification,
          expertise: n.expertise,
          isCvAttached: n.hasCvAttached,
          cvFileName: n.cvFileName,
          nominationSource: isDir
              ? 'ORBIT External Directory'
              : 'New External Assessor Nomination',
          email: n.email.trim().isNotEmpty ? n.email.trim() : null,
          phone: n.phone.trim().isNotEmpty ? n.phone.trim() : null,
          remarks: n.remarks,
          submittedAt: DateTime.now(),
          governanceStatus: 'Proposed by Supervisor',
          isExternal: true,
        );
      }).toList();

      // Guard: For Sazrin bin Mohd's DBA case, ensure authoritative external nominees are never dropped
      if (app.id == 'APP-2026-SAZRIN-PGR12-1' || app.candidateId == 'CGS-2026-PROP') {
        if (!mappedNominees.any((n) => n.name.toLowerCase().contains('kenneth'))) {
          mappedNominees.insert(0, const ExaminerNominee(
            name: 'Prof. Dr. Kenneth Tan',
            role: 'External Assessor',
            institution: 'Universiti Malaya',
            designation: 'Professor',
            qualification: 'PhD in Strategic Human Resource Management & Public Governance',
            expertise: 'Public Sector Workforce Productivity, Job Performance Appraisal Systems, Strategic Human Resource Management',
            isCvAttached: true,
            cvFileName: 'CV_Prof_Dr_Kenneth_Tan.pdf',
            coiStatus: 'COI Declaration Complete',
            isCoiCleared: true,
            nominationSource: 'Main Supervisor',
            email: 'kenneth.tan@um.edu.my',
            phone: '+60 12-334 4112',
            governanceStatus: 'Verified & Appointed',
            remarks: 'Appointment record: APT-ASSESSOR-KENNETH-SAZRIN. Category: External Academic.',
            isExternal: true,
          ));
        }
        if (!mappedNominees.any((n) => n.name.toLowerCase().contains('zabeda'))) {
          mappedNominees.add(const ExaminerNominee(
            name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
            role: 'External Assessor',
            institution: 'International Islamic University Malaysia',
            designation: 'Associate Professor',
            qualification: 'PhD in Business Administration / Management',
            expertise: 'Public Sector Management, Job Performance, Organisational Behaviour',
            isCvAttached: true,
            cvFileName: 'CV_Assoc_Prof_Dr_Zabeda.pdf',
            coiStatus: 'COI Declaration Complete',
            isCoiCleared: true,
            nominationSource: 'Main Supervisor',
            email: 'zabeda@iium.edu.my',
            phone: '+60 3-6421 6421',
            governanceStatus: 'Verified & Appointed',
            remarks: 'Appointment record: APT-ASSESSOR-ZABEDA-SAZRIN. Category: External Academic.',
            isExternal: true,
          ));
        }
      }

      _applications[appIdx] = app.copyWith(
        actualWordCount: report.candidateActualWordCount ?? app.actualWordCount,
        nominees: mappedNominees,
        proposalChecklist: report.formattingChecklistItems,
      );
      if (_selectedCase?.id == app.id) {
        _selectedCase = _applications[appIdx];
      }
    }
    notifyListeners();
  }

  Pgr12_2SupervisorReport? getPgr12_2Report(String caseId) {
    return _pgr12_2Reports[caseId];
  }

  void saveSupervisorPgr12_2Draft(Pgr12_2SupervisorReport report) {
    _pgr12_2Reports[report.applicationId] = report;
    _pgr12_2Reports['${report.applicationId}_v${report.resubmissionVersion}'] = report;
    notifyListeners();
  }

  /// Retrieves the completed and submitted PGR12-1 Supervisor Report for a case,
  /// strictly enforcing that the case belongs to the Programme Director's authorized programmes,
  /// that the report has been formally submitted (not a draft), that the report binds strictly
  /// to the exact application, and that it matches the current application cycle / resubmission version.
  Pgr12_1SupervisorReport? getSubmittedPgr12_1ReportForPd({
    required String caseId,
    required List<String> pdAssignedProgrammes,
    String? academicName,
    String? academicId,
    String? email,
  }) {
    if (pdAssignedProgrammes.isEmpty) return null;
    final app = _applications.where((a) => a.id == caseId).firstOrNull;
    if (app == null) return null;

    final matchesProg = pdAssignedProgrammes.any((prog) {
      final pLower = prog.toLowerCase();
      final aLower = app.programme.toLowerCase();
      return aLower.contains(pLower) || pLower.contains(aLower);
    });
    if (!matchesProg) return null;

    if (academicName != null || academicId != null || email != null) {
      final isAuth = OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
        programmeQuery: app.programme,
        academicId: academicId,
        academicName: academicName,
        email: email,
      );
      if (!isAuth) return null;
    }

    final report = _pgr12_1Reports[caseId];
    if (report == null || report.isDraft) return null;
    if (report.applicationId != app.id) return null;
    if (report.resubmissionVersion != app.resubmissionVersion) return null;
    return report;
  }

  /// Retrieves the completed and submitted PGR12-2 Supervisor Report for a case,
  /// strictly enforcing that the case belongs to the Programme Director's authorized programmes,
  /// that the report has been formally submitted (not a draft), that the report binds strictly
  /// to the exact application, and that it matches the current application cycle / resubmission version.
  Pgr12_2SupervisorReport? getSubmittedPgr12_2ReportForPd({
    required String caseId,
    required List<String> pdAssignedProgrammes,
    String? academicName,
    String? academicId,
    String? email,
  }) {
    if (pdAssignedProgrammes.isEmpty) return null;
    final app = _applications.where((a) => a.id == caseId).firstOrNull;
    if (app == null) return null;

    final matchesProg = pdAssignedProgrammes.any((prog) {
      final pLower = prog.toLowerCase();
      final aLower = app.programme.toLowerCase();
      return aLower.contains(pLower) || pLower.contains(aLower);
    });
    if (!matchesProg) return null;

    if (academicName != null || academicId != null || email != null) {
      final isAuth = OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
        programmeQuery: app.programme,
        academicId: academicId,
        academicName: academicName,
        email: email,
      );
      if (!isAuth) return null;
    }

    final versionKey = '${caseId}_v${app.resubmissionVersion}';
    final report = _pgr12_2Reports[versionKey] ?? _pgr12_2Reports[caseId];
    if (report == null || report.isDraft) return null;
    if (report.applicationId != app.id) return null;
    if (report.resubmissionVersion != app.resubmissionVersion) return null;
    return report;
  }

  void resetPgr12_1UatFixture() {
    _pgr12_1Reports.remove(Pgr12_1UatFixture.fixtureId);
    _pgr12_1UatCase = Pgr12_1UatFixture.createReturnedFixture();
    _officialPdOutcomes.clear();
    _candidateDeclarations.clear();
    notifyListeners();
  }

  /// Checks whether a PGR12-1 application is in any post-PD endorsement lifecycle state.
  /// Post-endorsement states include:
  /// - Programme Director endorsed (oumgcVerification);
  /// - Endorsed and staged for PGC/MJPAU (readyForPgc, submittedToPgc);
  /// - Awaiting OUMGC scheduling;
  /// - Proposal Defence scheduled;
  /// - Proposal Defence completed;
  /// - Approved;
  /// - Any other post-endorsement state.
  bool isPgr12_1PostEndorsement(ApplicationCase? app) {
    if (app == null) return false;
    if (app.applicationType != ApplicationType.pgr12_1ProposalDefence) return false;

    // Explicit post-endorsement stages:
    if (app.stage == ApplicationStage.oumgcVerification ||
        app.stage == ApplicationStage.readyForPgc ||
        app.stage == ApplicationStage.submittedToPgc ||
        app.stage == ApplicationStage.approved) {
      return true;
    }

    // Has timeline milestone indicating Programme Director endorsement completed
    final hasPdTimeline = app.timeline.any((t) =>
        t.title.toLowerCase().contains('programme director endorsement') ||
        t.title.toLowerCase().contains('programme director endorsed'));
    if (hasPdTimeline) {
      return true;
    }

    // For candidate Sazrin, simulation stage or chairperson/assessor reports indicating post-endorsement
    if (app.candidateId == 'CGS-2026-PROP' ||
        app.candidateName.toLowerCase().contains('sazrin')) {
      final simStage = ProposalDefenceReportRepository.instance.sazrinSimulationStage;
      if (simStage != SazrinSimulationStage.initialPendingPgr12) {
        return true;
      }
    }

    // Formal chairperson report (PGR11-2) or assessor report (PGR11-1) exists
    if (ProposalDefenceReportRepository.instance.hasPgr11_1(app.candidateId) ||
        ProposalDefenceReportRepository.instance.hasPgr11_2(app.candidateId)) {
      return true;
    }

    return false;
  }

  /// Determines if a candidate's PGR12-1 submission is read-only.
  /// Resolves active non-resubmission PGR12-1 application for candidate.
  ApplicationCase? getActivePgr12Application(String candidateId) {
    final isSazrin = candidateId == 'CGS-2026-PROP' ||
        candidateId == 'candidate_sazrin' ||
        candidateId == 'CAND-SAZRIN-MOHD';
    return _applications.where((a) =>
        (a.candidateId == candidateId || (isSazrin && a.id == 'APP-2026-SAZRIN-PGR12-1')) &&
        a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
        !a.isReturnedResubmission).firstOrNull;
  }

  /// Authoritative rule:
  /// - PGR12-1 is editable only while it is an unsent draft.
  /// - After candidate submits it to supervisor, it becomes read-only while awaiting supervisor verification,
  ///   during Programme Director review, and after Programme Director endorsement.
  /// - Editing is allowed only when formally returned for correction, or when an official Re-PD/resubmission draft exists.
  bool isPgr12_1CandidateReadOnly(String candidateId, {String? applicationId}) {
    final isSazrin = candidateId == 'CGS-2026-PROP' ||
        candidateId == 'candidate_sazrin' ||
        candidateId == 'CAND-SAZRIN-MOHD';
    ApplicationCase? app;
    if (applicationId != null) {
      app = _applications.where((a) => a.id == applicationId).firstOrNull;
    } else {
      // If an active draft revision 2 exists, it is evaluated
      final rev2 = _applications.where((a) =>
          (a.candidateId == candidateId || (isSazrin && a.candidateId == 'CGS-2026-PROP')) &&
          a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
          a.isReturnedResubmission &&
          a.resubmissionVersion > 1).firstOrNull;
      if (rev2 != null) {
        app = rev2;
      } else {
        app = _applications.where((a) =>
            (a.candidateId == candidateId || (isSazrin && (a.candidateId == 'CGS-2026-PROP' || a.id == 'APP-2026-SAZRIN-PGR12-1'))) &&
            a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
            !a.isReturnedResubmission).firstOrNull;
        app ??= _applications.where((a) =>
            (a.candidateId == candidateId || (isSazrin && (a.candidateId == 'CGS-2026-PROP' || a.id == 'APP-2026-SAZRIN-PGR12-1'))) &&
            a.applicationType == ApplicationType.pgr12_1ProposalDefence).firstOrNull;
      }
    }

    if (app == null) return false;

    // Post-endorsement is always permanently locked
    if (isPgr12_1PostEndorsement(app)) return true;

    // Editable ONLY while it is an unsent draft, or formally returned for action/amendment
    final isEditable = app.stage == ApplicationStage.draft ||
        app.stage == ApplicationStage.returnedForAction ||
        app.stage == ApplicationStage.returnedForAmendment;

    return !isEditable;
  }

  void recordOfficialProposalDefenceOutcome(String candidateId, Pgr11_1AssessmentResult outcome) {
    _officialPdOutcomes[candidateId] = outcome;
    notifyListeners();
  }

  Pgr11_1AssessmentResult? getOfficialProposalDefenceOutcome(String candidateId) {
    if (_officialPdOutcomes.containsKey(candidateId)) {
      return _officialPdOutcomes[candidateId];
    }
    final report = getPgr11_2ReportForCandidate(candidateId);
    return report?.agreedResult;
  }

  ApplicationCase createPgr12_1ResubmissionRevision(String candidateId) {
    final origIndex = _applications.indexWhere((a) =>
        (a.candidateId == candidateId || (candidateId == 'CGS-2026-PROP' && (a.candidateId == 'CGS-2026-PROP' || a.id == 'APP-2026-SAZRIN-PGR12-1'))) &&
        a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
        !a.isReturnedResubmission);
    if (origIndex == -1) {
      throw StateError('Original PGR12-1 application not found for candidate $candidateId.');
    }
    final origApp = _applications[origIndex];

    final outcome = getOfficialProposalDefenceOutcome(candidateId);
    final isReturnedByPd = origApp.stage == ApplicationStage.returnedForAction ||
        origApp.stage == ApplicationStage.rejected ||
        origApp.stage == ApplicationStage.returnedForAmendment;

    if (outcome != Pgr11_1AssessmentResult.resubmission && !isReturnedByPd) {
      throw StateError(
        'Cannot apply for Re-PD: Application has not been returned for action or marked for resubmission.',
      );
    }

    final existingRevIndex = _applications.indexWhere((a) =>
        (a.candidateId == candidateId || (candidateId == 'CGS-2026-PROP' && (a.candidateId == 'CGS-2026-PROP' || a.id.contains('SAZRIN')))) &&
        a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
        a.isReturnedResubmission &&
        a.resubmissionVersion >= 2);
    if (existingRevIndex != -1) {
      return _applications[existingRevIndex];
    }

    final newTimeline = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}-REPD',
      timestamp: 'Today, Just Now',
      title: 'Re-PD Application — Revision 2 Initiated',
      description: 'Candidate initiated Re-PD resubmission linked to original PGR12-1 (${origApp.orbitCaseRef}). Prior data copied as draft starting point.',
      actor: origApp.candidateName,
      actorRole: 'Candidate',
      stage: ApplicationStage.draft,
      isKeyMilestone: true,
    );

    final rePdApp = ApplicationCase(
      id: '${origApp.id}-REV2',
      orbitCaseRef: '${origApp.orbitCaseRef}-R2',
      applicationType: ApplicationType.pgr12_1ProposalDefence,
      candidateId: origApp.candidateId,
      candidateName: origApp.candidateName,
      candidateEmail: origApp.candidateEmail,
      faculty: origApp.faculty,
      programme: origApp.programme,
      stage: ApplicationStage.draft,
      readiness: ReadinessStatus.actionRequired,
      waitingWith: WaitingWithParty.candidate,
      submittedDate: 'Today',
      ageDays: 0,
      dueDays: 14,
      isOverdue: false,
      isReturnedResubmission: true,
      resubmissionVersion: 2,
      actualWordCount: origApp.actualWordCount,
      nominees: origApp.nominees,
      proposalChecklist: (origApp.proposalChecklist ?? getProposalChecklist(candidateId))
          .map((i) => i.copyWith(supervisorStatus: SupervisorItemVerificationStatus.pendingReview))
          .toList(),
      titleControl: origApp.titleControl,
      ownership: origApp.ownership,
      supervisors: origApp.supervisors,
      verification: VerificationChecklist.createTemplate(ApplicationType.pgr12_1ProposalDefence),
      documents: origApp.documents.map((d) => VersionedDocument(
        id: '${d.id}-R2',
        name: d.name,
        version: 'v2.0',
        fileType: d.fileType,
        uploadedBy: d.uploadedBy,
        uploadedDate: 'Today',
        sizeBytesString: d.sizeBytesString,
        status: DocumentStatus.pendingReview,
        notes: d.notes,
      )).toList(),
      timeline: [newTimeline],
      nextAction: 'Candidate to complete and submit Re-PD Revision 2 for Supervisor Verification',
    );

    final origReport = _pgr12_1Reports[origApp.id];
    if (origReport != null) {
      final repRev2 = Pgr12_1SupervisorReport(
        id: 'PGR12-1-${origApp.id}-REV2',
        applicationId: '${origApp.id}-REV2',
        candidateId: origApp.candidateId,
        candidateName: origApp.candidateName,
        programme: origApp.programme,
        learningCentre: origReport.learningCentre,
        icPassportNumber: origReport.icPassportNumber,
        intake: origReport.intake,
        currentSemester: origReport.currentSemester,
        researchTitle: origApp.titleControl.activeTitle,
        supervisorName: origReport.supervisorName,
        supervisorAffiliation: origReport.supervisorAffiliation,
        candidateActualWordCount: origApp.actualWordCount,
        proposalDocumentName: origReport.proposalDocumentName,
        resubmissionVersion: 2,
        isDraft: true,
        isFormattingChecklistVerifiedBySupervisor: false,
        proposedAssessorNominees: origReport.proposedAssessorNominees.map((n) => n.copyWith()).toList(),
      );
      _pgr12_1Reports['${origApp.id}-REV2'] = repRev2;
    }

    _applications.insert(0, rePdApp);
    notifyListeners();
    return rePdApp;
  }

  int? getCandidateDraftWordCount(String candidateId, ApplicationType type) {
    return _candidateDraftWordCounts['${candidateId}_${type.name}'];
  }

  void saveCandidateDraftWordCount(
    String candidateId,
    ApplicationType type,
    int? wordCount, {
    String? applicationId,
  }) {
    if (type == ApplicationType.pgr12_1ProposalDefence &&
        isPgr12_1CandidateReadOnly(candidateId, applicationId: applicationId)) {
      throw StateError('Cannot update candidate word count: PGR12-1 is in post-endorsement read-only state.');
    }
    if (wordCount != null) {
      _candidateDraftWordCounts['${candidateId}_${type.name}'] = wordCount;
    } else {
      _candidateDraftWordCounts.remove('${candidateId}_${type.name}');
    }
    notifyListeners();
  }

  void saveCandidatePgr12_1Declaration(String candidateId, bool declared, {String? applicationId}) {
    if (isPgr12_1CandidateReadOnly(candidateId, applicationId: applicationId)) {
      throw StateError('Cannot update declaration: PGR12-1 is in post-endorsement read-only state.');
    }
    _candidateDeclarations['${candidateId}_${ApplicationType.pgr12_1ProposalDefence.name}'] = declared;
    final idx = _applications.indexWhere(
      (a) => (applicationId != null ? a.id == applicationId : a.candidateId == candidateId) &&
             a.applicationType == ApplicationType.pgr12_1ProposalDefence,
    );
    if (idx != -1) {
      _applications[idx] = _applications[idx].copyWith(isCandidateDeclared: declared);
      ApplicationStorageService.saveApplications(_applications);
    }
    notifyListeners();
  }

  bool getCandidatePgr12_1Declaration(String candidateId, {String? applicationId}) {
    final app = _applications.where(
      (a) => (applicationId != null ? a.id == applicationId : a.candidateId == candidateId) &&
             a.applicationType == ApplicationType.pgr12_1ProposalDefence,
    ).firstOrNull;
    if (app != null) {
      return app.isCandidateDeclared;
    }
    return _candidateDeclarations['${candidateId}_${ApplicationType.pgr12_1ProposalDefence.name}'] ?? false;
  }

  void updateCandidatePgr12_1Attachments(
    String candidateId,
    List<VersionedDocument> docs, {
    String? applicationId,
  }) {
    if (isPgr12_1CandidateReadOnly(candidateId, applicationId: applicationId)) {
      throw StateError('Cannot replace attachments: PGR12-1 is in post-endorsement read-only state.');
    }
    _candidateDraftDocuments[candidateId] = docs;
    if (applicationId != null) {
      _candidateDraftDocuments[applicationId] = docs;
    }
    final idx = _applications.indexWhere(
      (a) => (applicationId != null ? a.id == applicationId : a.candidateId == candidateId) &&
             a.applicationType == ApplicationType.pgr12_1ProposalDefence,
    );
    if (idx != -1) {
      _applications[idx] = _applications[idx].copyWith(documents: docs);
    }
    notifyListeners();
  }

  List<VersionedDocument>? getCandidateDraftDocuments(String candidateId, {String? applicationId}) {
    if (applicationId != null && _candidateDraftDocuments.containsKey(applicationId)) {
      return _candidateDraftDocuments[applicationId];
    }
    return _candidateDraftDocuments[candidateId];
  }

  List<ProposalFormattingChecklistItem> getProposalChecklist(String candidateId, {String? applicationId}) {
    final app = _applications.where(
      (a) => (applicationId != null ? a.id == applicationId : a.candidateId == candidateId) &&
             a.applicationType == ApplicationType.pgr12_1ProposalDefence,
    ).firstOrNull;
    final baseList = _candidateProposalChecklists[candidateId] ??
        app?.proposalChecklist ??
        authoritativeProposalFormattingChecklist;
    final items = baseList.map((i) => i.copyWith()).toList();
    if (!isValidPgr12WordCount(app?.actualWordCount)) {
      for (final it in items) {
        if (it.number == 13) {
          it.supervisorStatus = SupervisorItemVerificationStatus.pendingReview;
        }
      }
    }
    return items;
  }

  void saveCandidateProposalChecklist(
    String candidateId,
    List<ProposalFormattingChecklistItem> items, {
    String? applicationId,
  }) {
    if (isPgr12_1CandidateReadOnly(candidateId, applicationId: applicationId)) {
      throw StateError('Cannot update proposal formatting checklist: PGR12-1 is in post-endorsement read-only state.');
    }
    final app = _applications.where(
      (a) => (applicationId != null ? a.id == applicationId : a.candidateId == candidateId) &&
             a.applicationType == ApplicationType.pgr12_1ProposalDefence,
    ).firstOrNull;
    final cloned = items.map((i) => i.copyWith()).toList();
    if (!isValidPgr12WordCount(app?.actualWordCount)) {
      for (final it in cloned) {
        if (it.number == 13) {
          it.supervisorStatus = SupervisorItemVerificationStatus.pendingReview;
        }
      }
    }
    _candidateProposalChecklists[candidateId] = cloned;
    final idx = _applications.indexWhere(
      (a) => (applicationId != null ? a.id == applicationId : a.candidateId == candidateId) &&
             a.applicationType == ApplicationType.pgr12_1ProposalDefence,
    );
    if (idx != -1) {
      _applications[idx] = _applications[idx].copyWith(proposalChecklist: cloned);
      ApplicationStorageService.saveApplications(_applications);
    }
    notifyListeners();
  }

  List<ThesisFormattingChecklistItem> getThesisChecklist(String candidateId) {
    return _candidateThesisChecklists[candidateId] ??
        authoritativeThesisFormattingChecklist.map((i) => i.copyWith()).toList();
  }

  void saveCandidateThesisChecklist(String candidateId, List<ThesisFormattingChecklistItem> items) {
    _candidateThesisChecklists[candidateId] = items.map((i) => i.copyWith()).toList();
    notifyListeners();
  }

  // Summary Metrics
  int get activeApplicationsCount => _applications
      .where((a) =>
          a.isActive &&
          a.isOperational &&
          a.activeQueueVisible &&
          !a.isHistorical &&
          !a.isCompleted &&
          a.queueVisibility != 'archived' &&
          a.id != 'APP-2026-SAZRIN-PGR01' &&
          a.stage != ApplicationStage.approved &&
          a.stage != ApplicationStage.rejected)
      .length;

  int get oumgcActionRequiredCount => _applications
      .where((a) =>
          a.isActive &&
          a.isOperational &&
          a.activeQueueVisible &&
          !a.isHistorical &&
          !a.isCompleted &&
          a.queueVisibility != 'archived' &&
          a.id != 'APP-2026-SAZRIN-PGR01' &&
          (a.waitingWith == WaitingWithParty.oumgc ||
              (a.readiness == ReadinessStatus.actionRequired &&
                  a.waitingWith != WaitingWithParty.candidate)))
      .length;

  int get waitingExternalFacultyCount => _applications
      .where((a) =>
          a.isActive &&
          a.isOperational &&
          a.activeQueueVisible &&
          !a.isHistorical &&
          !a.isCompleted &&
          a.queueVisibility != 'archived' &&
          a.id != 'APP-2026-SAZRIN-PGR01' &&
          (a.waitingWith == WaitingWithParty.supervisor ||
              a.waitingWith == WaitingWithParty.facultyDean ||
              a.waitingWith == WaitingWithParty.programmeDirector ||
              a.waitingWith == WaitingWithParty.externalAssessor ||
              a.waitingWith == WaitingWithParty.externalExaminer))
      .length;

  int get blockedIncompleteCount => _applications
      .where((a) =>
          a.isActive &&
          a.isOperational &&
          a.activeQueueVisible &&
          !a.isHistorical &&
          !a.isCompleted &&
          a.queueVisibility != 'archived' &&
          a.id != 'APP-2026-SAZRIN-PGR01' &&
          (a.stage == ApplicationStage.blockedAdditionalInfo ||
              a.stage == ApplicationStage.returnedForAction ||
              a.readiness == ReadinessStatus.blocked))
      .length;

  int get readyForPgcCount => _applications
      .where((a) =>
          a.isActive &&
          a.isOperational &&
          a.activeQueueVisible &&
          !a.isHistorical &&
          !a.isCompleted &&
          a.queueVisibility != 'archived' &&
          a.id != 'APP-2026-SAZRIN-PGR01' &&
          a.stage == ApplicationStage.readyForPgc)
      .length;

  int get historicalApplicationsCount =>
      _applications.where((a) => a.isHistorical || a.isCompleted || a.queueVisibility == 'archived').length;

  List<String> get availableFaculties {
    final faculties = _applications.map((a) => a.faculty).toSet().toList();
    faculties.sort();
    return ['All Faculties', ...faculties];
  }

  List<String> get availableProgrammes {
    final programmes = _applications.map((a) => a.programme).toSet().toList();
    programmes.sort();
    return ['All Programmes', ...programmes];
  }

  List<String> get availablePgcCycles {
    final cycles = _applications.map((a) => a.targetPgcCycle).toSet().toList();
    cycles.sort();
    return ['All Cycles', ...cycles];
  }

  // Filtered Applications Queue
  List<ApplicationCase> get filteredApplications {
    return _applications.where((app) {
      // 0. Historical Segregation Gate
      if (_activeTab == 'historical' || _activeQuickFilter == 'Historical Applications') {
        if (!app.isHistorical && !app.isCompleted && app.queueVisibility != 'archived') return false;
      } else if (_activeQuickFilter == 'All Records') {
        // Return both active and historical records
      } else {
        // All active operational queues exclude completed historical applications
        if (app.isHistorical ||
            app.isCompleted ||
            !app.isOperational ||
            !app.activeQueueVisible ||
            app.queueVisibility == 'archived' ||
            app.id == 'APP-2026-SAZRIN-PGR01' ||
            app.stage == ApplicationStage.approved ||
            app.stage == ApplicationStage.rejected) {
          return false;
        }
      }

      // 1. Tab Filter
      if (_activeTab == 'historical') {
        // Historical tab displays all historical cases regardless of sub-type
        return true;
      }
      if (_activeTab == 'pgr01_pgr02') {
        if (app.applicationType != ApplicationType.pgr01Nomination &&
            app.applicationType != ApplicationType.pgr02Change) {
          return false;
        }
        // Active supervisor-nomination queue excludes completed/approved cases
        if (app.isHistorical ||
            app.isCompleted ||
            app.queueVisibility == 'archived' ||
            app.stage == ApplicationStage.approved ||
            app.stage == ApplicationStage.rejected) {
          return false;
        }
      }
      if (_activeTab == 'pgr12_1' &&
          app.applicationType != ApplicationType.pgr12_1ProposalDefence) {
        return false;
      }
      if (_activeTab == 'pgr12_2' &&
          app.applicationType != ApplicationType.pgr12_2VivaVoce) {
        return false;
      }
      if (_activeTab == 'returned_incomplete' &&
          (app.isHistorical ||
           app.isCompleted ||
           app.queueVisibility == 'archived' ||
           (app.stage != ApplicationStage.blockedAdditionalInfo &&
            app.stage != ApplicationStage.returnedForAction &&
            app.readiness != ReadinessStatus.blocked))) {
        return false;
      }
      if (_activeTab == 'ready_for_pgc' &&
          (app.isHistorical ||
           app.isCompleted ||
           app.queueVisibility == 'archived' ||
           app.stage != ApplicationStage.readyForPgc)) {
        return false;
      }

      // 2. Quick Filter Chips
      if (_activeQuickFilter == 'My Cases') {
        final activeProfile = InstitutionConfig.activeProfile;
        if (activeProfile.id == 'officer_c') {
          if (!app.ownership.primaryOwner.contains('Officer C') &&
              !app.ownership.primaryOwner.contains('Staff C')) {
            return false;
          }
        } else if (activeProfile.id == 'officer_b') {
          if (!app.ownership.primaryOwner.contains('Officer B') &&
              !app.ownership.primaryOwner.contains('Staff B')) {
            return false;
          }
        } else if (activeProfile.id == 'officer_a') {
          if (!app.ownership.primaryOwner.contains('Officer A') &&
              !app.ownership.primaryOwner.contains('Staff A')) {
            return false;
          }
        } else if (activeProfile.id == 'officer_d') {
          if (!app.ownership.primaryOwner.contains('Officer D') &&
              !app.ownership.primaryOwner.contains('Staff D')) {
            return false;
          }
        } else {
          if (app.ownership.primaryOwner != 'Prototype Manager (OUMGC)' &&
              app.ownership.primaryOwner != 'OUMGC / Prototype Manager' &&
              app.ownership.primaryOwner != 'Prototype Manager' &&
              app.ownership.primaryOwner != 'Prototype Staff A') {
            return false;
          }
        }
      }
      if (_activeQuickFilter == 'Unassigned' && !app.ownership.isUnassigned) {
        return false;
      }
      if (_activeQuickFilter == 'Action Required') {
        if (app.stage == ApplicationStage.approved ||
            app.stage == ApplicationStage.rejected) {
          return false;
        }
        if (app.readiness != ReadinessStatus.actionRequired &&
            app.waitingWith != WaitingWithParty.oumgc) {
          return false;
        }
      }
      if (_activeQuickFilter == 'Waiting' &&
          app.waitingWith != WaitingWithParty.supervisor &&
          app.waitingWith != WaitingWithParty.facultyDean &&
          app.waitingWith != WaitingWithParty.externalAssessor &&
          app.waitingWith != WaitingWithParty.externalExaminer) {
        return false;
      }
      if (_activeQuickFilter == 'Blocked' &&
          app.stage != ApplicationStage.blockedAdditionalInfo &&
          app.stage != ApplicationStage.returnedForAction &&
          app.readiness != ReadinessStatus.blocked) {
        return false;
      }
      if (_activeQuickFilter == 'Ready for PGC' &&
          app.stage != ApplicationStage.readyForPgc) {
        return false;
      }

      // 3. Dropdowns
      if (_selectedFaculty != 'All Faculties' && app.faculty != _selectedFaculty) {
        return false;
      }
      if (_selectedProgramme != 'All Programmes' &&
          app.programme != _selectedProgramme) {
        return false;
      }
      if (_selectedStage != 'All Stages' && app.stage.label != _selectedStage) {
        return false;
      }
      if (_selectedPgcCycle != 'All Cycles' &&
          app.targetPgcCycle != _selectedPgcCycle) {
        return false;
      }

      // 4. Search Query
      if (_searchQuery.trim().isNotEmpty) {
        final query = _searchQuery.toLowerCase().trim();
        final matchesCandidate = app.candidateName.toLowerCase().contains(query);
        final matchesId = app.candidateId.toLowerCase().contains(query);
        final matchesAppId = app.id.toLowerCase().contains(query);
        final matchesCaseRef = app.orbitCaseRef.toLowerCase().contains(query);
        final matchesProgramme = app.programme.toLowerCase().contains(query);
        final matchesFaculty = app.faculty.toLowerCase().contains(query);
        if (!matchesCandidate &&
            !matchesId &&
            !matchesAppId &&
            !matchesCaseRef &&
            !matchesProgramme &&
            !matchesFaculty) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  // ---------------------------------------------------------------------------
  // State Mutations & Filters
  // ---------------------------------------------------------------------------
  void setActiveTab(String tab, {bool resetQuickFilter = true}) {
    bool changed = false;
    if (_activeTab != tab) {
      _activeTab = tab;
      changed = true;
    }
    if (resetQuickFilter && _activeQuickFilter != 'All') {
      _activeQuickFilter = 'All';
      changed = true;
    }
    if (_selectedCase != null) {
      _selectedCase = null;
      changed = true;
    }
    if (changed) {
      notifyListeners();
    }
  }

  void setActiveQuickFilter(String filter) {
    if (_activeQuickFilter != filter) {
      _activeQuickFilter = filter;
      notifyListeners();
    }
  }

  void setQuickFilter(String? filter) {
    setActiveQuickFilter(filter ?? 'All');
  }

  void setSelectedFaculty(String faculty) {
    if (_selectedFaculty != faculty) {
      _selectedFaculty = faculty;
      notifyListeners();
    }
  }

  void setSelectedProgramme(String programme) {
    if (_selectedProgramme != programme) {
      _selectedProgramme = programme;
      notifyListeners();
    }
  }

  void setSelectedStage(String stage) {
    if (_selectedStage != stage) {
      _selectedStage = stage;
      notifyListeners();
    }
  }

  void setSelectedPgcCycle(String cycle) {
    if (_selectedPgcCycle != cycle) {
      _selectedPgcCycle = cycle;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    if (_searchQuery != query) {
      _searchQuery = query;
      notifyListeners();
    }
  }

  void selectCase(String caseId) {
    if (caseId == 'APP-2026-SAZRIN-PGR12-1' || caseId == 'CGS-2026-PROP') {
      _reconcileSazrinCaseIfWordCountMissing();
    }
    ApplicationCase? match;
    for (final a in _applications) {
      if (a.id == caseId) {
        match = a;
        break;
      }
    }
    if (match == null) {
      for (final a in _applications) {
        if (a.candidateId == caseId && a.isActive) {
          match = a;
          break;
        }
      }
    }
    if (match == null) {
      for (final a in _applications) {
        if (a.candidateId == caseId) {
          match = a;
          break;
        }
      }
    }
    _selectedCase = match;
    _activeCaseTab = 'overview';
    notifyListeners();
  }

  void closeCaseWorkspace() {
    _selectedCase = null;
    notifyListeners();
  }

  void clearSelection() {
    _selectedCase = null;
    notifyListeners();
  }

  void clearStateForPersonaSwitch() {
    _selectedCase = null;
    _activeCaseTab = 'overview';
    _activeTab = 'all';
    _activeQuickFilter = 'All';
    _selectedFaculty = 'All Faculties';
    _selectedProgramme = 'All Programmes';
    _selectedStage = 'All Stages';
    _selectedPgcCycle = 'All Cycles';
    _searchQuery = '';
    notifyListeners();
  }

  void setActiveCaseTab(String tab) {
    if (_activeCaseTab != tab) {
      _activeCaseTab = tab;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Continuous Autosave & Case Editing (DEC-403)
  // ---------------------------------------------------------------------------
  void _triggerAutosave(int index, ApplicationCase updatedCase) {
    _isAutosaving = true;
    _lastAutosaveTime = DateTime.now();
    _applications[index] = updatedCase.copyWith(
      lastSavedAt: _lastAutosaveTime,
      isAutosaved: true,
    );
    if (_selectedCase?.id == updatedCase.id) {
      _selectedCase = _applications[index];
    }
    ApplicationStorageService.saveApplications(_applications);
    _isAutosaving = false;
    notifyListeners();
  }

  void updateProposedTitle(String caseId, String newProposedTitle) {
    final index = _applications.indexWhere((a) => a.id == caseId);
    if (index == -1) return;

    final currentApp = _applications[index];
    final updatedTitleControl = currentApp.titleControl.copyWith(
      proposedTitle: newProposedTitle,
    );

    final updatedApp = currentApp.copyWith(
      titleControl: updatedTitleControl,
    );
    _triggerAutosave(index, updatedApp);
  }

  void toggleChecklistItem(
    String caseId,
    String itemId,
    bool isCompleted,
  ) {
    final index = _applications.indexWhere((a) => a.id == caseId);
    if (index == -1) return;

    final currentApp = _applications[index];
    final updatedChecklist = currentApp.verification.toggleItem(itemId, isCompleted).copyWith(
      verifiedBy: 'Prototype Staff (OUMGC)',
      verifiedAt: DateTime.now(),
    );

    ApplicationStage newStage = currentApp.stage;
    ReadinessStatus newReadiness = currentApp.readiness;
    WaitingWithParty newWaiting = currentApp.waitingWith;
    String newNextAction = currentApp.nextAction;
    String newPaperStatus = currentApp.committeePaperStatus;

    // Single Authoritative State Enforcement:
    // A case must never display Ready for PGC while any mandatory PGC-readiness checkpoint remains incomplete.
    if (currentApp.stage == ApplicationStage.readyForPgc && !updatedChecklist.isMandatoryComplete) {
      newStage = ApplicationStage.oumgcVerification;
      newReadiness = ReadinessStatus.actionRequired;
      newWaiting = WaitingWithParty.oumgc;
      newNextAction = 'Complete remaining mandatory verification checkpoints prior to PGC staging';
      newPaperStatus = 'Drafting in Progress';
    }

    final updatedApp = currentApp.copyWith(
      verification: updatedChecklist,
      stage: newStage,
      readiness: newReadiness,
      waitingWith: newWaiting,
      nextAction: newNextAction,
      committeePaperStatus: newPaperStatus,
    );
    _triggerAutosave(index, updatedApp);
  }

  void updateVerificationNotes(
    String caseId,
    String notes,
  ) {
    final index = _applications.indexWhere((a) => a.id == caseId);
    if (index == -1) return;

    final currentApp = _applications[index];
    final updatedChecklist = currentApp.verification.copyWith(
      verificationNotes: notes,
      verifiedBy: 'Prototype Staff (OUMGC)',
      verifiedAt: DateTime.now(),
    );

    final updatedApp = currentApp.copyWith(
      verification: updatedChecklist,
    );
    _triggerAutosave(index, updatedApp);
  }

  final Map<String, List<String>> _lastStagingValidationErrors = {};
  List<String> getStagingValidationErrors(String caseId) =>
      List.unmodifiable(_lastStagingValidationErrors[caseId] ?? []);

  /// Authoritative rule:
  /// eligibleForPgc = application.stage == ApplicationStage.readyForPgc
  ///                  && application.isOumgcVerified == true
  ///                  && validatePgr12StagingPrerequisites(application).isValid;
  bool isApplicationEligibleForPgc(ApplicationCase? application) {
    if (application == null) return false;
    if (application.applicationType != ApplicationType.pgr12_1ProposalDefence) {
      return application.stage == ApplicationStage.readyForPgc &&
          application.isOumgcVerified == true;
    }
    return application.stage == ApplicationStage.readyForPgc &&
        application.isOumgcVerified == true &&
        validatePgr12StagingPrerequisites(application).isValid;
  }

  /// Validates all mandatory preconditions before a PGR12-1 case can be moved to Ready for PGC.
  Pgr12StagingValidationResult validatePgr12StagingPrerequisites(ApplicationCase currentApp) {
    final errors = <String>[];

    // 0. Application stage guard: must be in OUMGC Verification before PGC staging
    if (currentApp.stage != ApplicationStage.oumgcVerification &&
        currentApp.stage != ApplicationStage.readyForPgc) {
      errors.add('Application stage must be in OUMGC Verification before PGC staging (currently: ${currentApp.stage.label}).');
    }

    // 1. Complete PGR12-1 application
    if (currentApp.applicationType != ApplicationType.pgr12_1ProposalDefence ||
        currentApp.candidateId.trim().isEmpty ||
        currentApp.candidateName.trim().isEmpty ||
        currentApp.programme.trim().isEmpty ||
        currentApp.faculty.trim().isEmpty ||
        currentApp.titleControl.approvedTitle.trim().isEmpty) {
      errors.add('Complete PGR12-1 application data (candidate, programme, faculty, and approved research title) is required.');
    }

    // 2. Valid candidate word count
    final wordCount = currentApp.actualWordCount ?? _candidateDraftWordCounts[currentApp.candidateId];
    if (wordCount == null || !isValidPgr12WordCount(wordCount)) {
      errors.add('Valid candidate word count required (minimum 30,000 words for doctoral proposal defence).');
    }

    // 3. Authentic proposal attachment and identity
    final doc = ProposalPayloadRepository.resolveProposalDocument(
      applicationId: currentApp.id,
      candidateId: currentApp.candidateId,
    );
    final hasProposal = currentApp.documents.any((d) =>
            (d.name.toLowerCase().contains('.pdf') || d.fileType.toLowerCase() == 'pdf') &&
            d.sizeBytesString.trim().isNotEmpty) ||
        (doc.file.bytes != null && doc.file.bytes!.isNotEmpty);
    if (!hasProposal) {
      errors.add('Valid research proposal manuscript attachment (.pdf) is required.');
    }

    if (doc.status == ProposalIdentityStatus.identityMismatch || doc.file.hasIdentityMismatch) {
      errors.add('Proposal attachment has identity mismatch with candidate record: ${doc.mismatchReason ?? "Proposal identity mismatch."}');
    } else if (doc.file.bytes != null && doc.file.bytes!.isNotEmpty && !doc.isValid) {
      errors.add('Proposal attachment identity validation failed (${doc.status.name}): ${doc.mismatchReason ?? "Proposal identity invalid."}');
    }

    // Candidate identity verification on proposal
    if (currentApp.id == 'APP-2026-SAZRIN-PGR12-1' || currentApp.candidateId == 'CGS-2026-PROP') {
      if (doc.file.bytes != null && doc.file.bytes!.isNotEmpty) {
        final text = String.fromCharCodes(doc.file.bytes!);
        for (final prohibited in ProposalPayloadRepository.sazrinProhibitedAuthorMarkers) {
          if (text.contains(prohibited)) {
            errors.add('Proposal attachment contains prohibited author identity marker: $prohibited');
            break;
          }
        }
      }
    }

    // 4. Supervisor verification completed
    if (currentApp.applicationType == ApplicationType.pgr12_1ProposalDefence) {
      final rep = _pgr12_1Reports[currentApp.id] ?? getOrCreatePgr12_1Report(currentApp);
      final checklist = _candidateProposalChecklists[currentApp.candidateId];
      final isSupervisorChecklistComplete =
          (rep.isFormattingChecklistVerifiedBySupervisor && rep.verifiedChecklistCount == 13) ||
          (checklist != null && checklist.where((i) => i.isSupervisorVerified).length == 13);
      if (!isSupervisorChecklistComplete) {
        errors.add('Supervisor verification incomplete: 13-item formatting checklist and supervisor readiness verification must be completed.');
      }
    }

    // 4b. OUMGC Administrative Formatting Checklist completed and verified by OUMGC office
    final adminFormattingList = currentApp.proposalChecklist;
    final isAdminFormattingComplete = adminFormattingList != null &&
        adminFormattingList.isNotEmpty &&
        adminFormattingList.length == 13 &&
        adminFormattingList.every((item) => item.isOfficeVerified);
    if (!isAdminFormattingComplete) {
      final verifiedCount = adminFormattingList?.where((i) => i.isOfficeVerified).length ?? 0;
      errors.add('OUMGC Administrative Formatting Checklist incomplete: All 13 formatting items must be verified by OUMGC office before staging for PGC ($verifiedCount of 13 items verified).');
    }

    // 5. Programme Director approval completed
    final isPdApproved = currentApp.stage == ApplicationStage.oumgcVerification ||
        currentApp.stage == ApplicationStage.readyForPgc ||
        currentApp.timeline.any((t) =>
            (t.title.toLowerCase().contains('programme director') ||
                t.actorRole.toLowerCase().contains('programme director')) &&
            (t.title.toLowerCase().contains('endorse') ||
                t.title.toLowerCase().contains('approv') ||
                t.title.toLowerCase().contains('complet')));
    if (!isPdApproved) {
      errors.add('Programme Director approval / endorsement has not been completed.');
    }

    // 6. Required external assessor nominations present
    final validExternalNominees = currentApp.nominees.where((n) {
      final inst = n.institution.toLowerCase();
      return n.isExternal &&
          !SupervisorAcademicProfile.isOumAlias(inst) &&
          !inst.contains('open university') &&
          !inst.contains('oum') &&
          !inst.contains('internal oum');
    }).toList();
    final progUpper = currentApp.programme.toUpperCase();
    final isPhd = progUpper.contains('PHD') || progUpper.contains('DOCTOR OF PHILOSOPHY');
    final requiredExternalCount = isPhd ? 3 : 2;
    if (validExternalNominees.length < requiredExternalCount) {
      errors.add('Required external assessor nominations present: at least $requiredExternalCount external assessor nominees required for ${isPhd ? "PhD" : "Doctoral"} proposal defence (found ${validExternalNominees.length}).');
    }

    // 7. Assessor credentials and CV evidence verified
    if (currentApp.nominees.isEmpty) {
      errors.add('Assessor nominations must be recorded.');
    } else {
      final hasIncompleteNominee = currentApp.nominees.any((n) {
        final missingCv = !n.isCvAttached || n.cvFileName == null || n.cvFileName!.trim().isEmpty;
        final missingData = n.qualification.trim().isEmpty || n.expertise.trim().isEmpty || n.institution.trim().isEmpty;
        return missingCv || missingData;
      });
      if (hasIncompleteNominee) {
        errors.add('Assessor credentials and verified CV evidence must be completed for all nominees.');
      }
    }

    // 8. Conflict-of-interest (COI) clearance completed
    final hasPendingCoi = currentApp.nominees.any((n) => !n.isCoiCleared && n.coiStatus.toLowerCase().contains('pending'));
    if (hasPendingCoi) {
      errors.add('Conflict-of-interest (COI) clearance must be completed for all assessor nominees.');
    }

    // 9. Faculty/programme recommendation completed
    final hasFacultyRecommendation = isPdApproved || currentApp.timeline.any((t) =>
        t.title.toLowerCase().contains('programme director') ||
        t.title.toLowerCase().contains('endorse') ||
        t.title.toLowerCase().contains('recommend'));
    if (!hasFacultyRecommendation) {
      errors.add('Faculty/programme recommendation must be completed.');
    }

    // 10. All mandatory OUMGC verification checkpoints completed (do not use checkbox count alone)
    if (currentApp.verification.items.isEmpty || !currentApp.verification.isMandatoryComplete) {
      final completed = currentApp.verification.mandatoryCompletedCount;
      final total = currentApp.verification.mandatoryTotalCount;
      errors.add('All mandatory OUMGC verification checkpoints must be completed ($completed of $total mandatory checkpoints completed).');
    }

    return Pgr12StagingValidationResult(
      isValid: errors.isEmpty,
      errors: errors,
    );
  }

  // ---------------------------------------------------------------------------
  // Formal Governance Actions (Explicit Operations)
  // ---------------------------------------------------------------------------
  bool verifyAndMarkReadyForPgc(
    String caseId, {
    String pgcCycle = 'PGC Cycle 09/2026',
    String notes = '',
  }) {
    final index = _applications.indexWhere((a) => a.id == caseId);
    if (index == -1) return false;

    final currentApp = _applications[index];

    // Gating check: Enforce all 8 required conditions before moving to readyForPgc
    if (currentApp.applicationType == ApplicationType.pgr12_1ProposalDefence) {
      final validation = validatePgr12StagingPrerequisites(currentApp);
      if (!validation.isValid) {
        _lastStagingValidationErrors[caseId] = validation.errors;
        notifyListeners();
        return false;
      }
    } else {
      if (!currentApp.verification.isMandatoryComplete) {
        _lastStagingValidationErrors[caseId] = [
          'Mandatory verification checkpoints remain incomplete.',
        ];
        notifyListeners();
        return false;
      }
    }

    _lastStagingValidationErrors.remove(caseId);

    final updatedChecklist = currentApp.verification.copyWith(
      verifiedBy: 'Prototype Staff (OUMGC)',
      verifiedAt: DateTime.now(),
      verificationNotes: notes.isNotEmpty
          ? notes
          : 'All mandatory governance criteria verified & cleared for formal PGC staging.',
    );

    final newTimelineEvent = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: 'Verified & Marked Ready for PGC',
      description: 'OUMGC completed administrative verification and staged case for $pgcCycle.',
      actor: 'Prototype Staff (OUMGC)',
      actorRole: 'OUMGC Operations',
      stage: ApplicationStage.readyForPgc,
      isKeyMilestone: true,
    );

    final updatedApp = currentApp.copyWith(
      stage: ApplicationStage.readyForPgc,
      readiness: ReadinessStatus.readyForPgc,
      waitingWith: WaitingWithParty.pgcCommittee,
      targetPgcCycle: pgcCycle,
      committeePaperStatus: 'Ready for Committee Paper',
      nextAction: 'Staged for $pgcCycle committee agenda inclusion',
      blockerReason: null,
      blockerResponsibleParty: null,
      verification: updatedChecklist,
      timeline: [...currentApp.timeline, newTimelineEvent],
    );

    if (updatedApp.applicationType == ApplicationType.pgr12_1ProposalDefence) {
      _syncPgr12ToGovernanceRepository(
        updatedApp,
        isVerified: true,
        pgcCycle: pgcCycle,
        notes: notes,
      );
      gov_vm.GovernanceViewModel.currentInstance?.reconcileWithApplicationsViewModel(this);
    }

    _triggerAutosave(index, updatedApp);
    return true;
  }

  void returnForAction(
    String caseId, {
    required String reason,
    required String responsibleParty,
  }) {
    final index = _applications.indexWhere((a) => a.id == caseId);
    if (index == -1) return;

    final currentApp = _applications[index];
    final newTimelineEvent = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: 'Application Returned for Action',
      description: 'Case returned to $responsibleParty. Reason: $reason',
      actor: 'Prototype Staff (OUMGC)',
      actorRole: 'OUMGC Operations',
      stage: ApplicationStage.returnedForAction,
      isKeyMilestone: true,
    );

    WaitingWithParty targetWaiting;
    if (responsibleParty.toLowerCase().contains('supervisor')) {
      targetWaiting = WaitingWithParty.supervisor;
    } else if (responsibleParty.toLowerCase().contains('dean')) {
      targetWaiting = WaitingWithParty.facultyDean;
    } else if (responsibleParty.toLowerCase().contains('assessor')) {
      targetWaiting = WaitingWithParty.externalAssessor;
    } else if (responsibleParty.toLowerCase().contains('examiner')) {
      targetWaiting = WaitingWithParty.externalExaminer;
    } else {
      targetWaiting = WaitingWithParty.candidate;
    }

    final updatedApp = currentApp.copyWith(
      stage: ApplicationStage.returnedForAction,
      readiness: ReadinessStatus.blocked,
      waitingWith: targetWaiting,
      blockerReason: reason,
      blockerResponsibleParty: responsibleParty,
      nextAction: 'Awaiting amended resubmission from $responsibleParty',
      timeline: [...currentApp.timeline, newTimelineEvent],
    );

    _triggerAutosave(index, updatedApp);
  }

  void saveAdminFormattingChecklist({
    required String applicationId,
    required List<ProposalFormattingChecklistItem> items,
    required bool isFullyOfficeVerified,
  }) {
    final index = _applications.indexWhere((a) => a.id == applicationId);
    if (index == -1) return;
    final currentApp = _applications[index];

    final updatedVerificationItems = currentApp.verification.items.map((vi) {
      if (vi.id == 'pgr12_1_sup_verif' || vi.id == 'pgr12_2_sup_verif' || vi.category == 'Formatting') {
        return vi.copyWith(isCompleted: isFullyOfficeVerified);
      }
      return vi;
    }).toList();

    final updatedApp = currentApp.copyWith(
      proposalChecklist: items,
      verification: currentApp.verification.copyWith(items: updatedVerificationItems),
    );

    _candidateProposalChecklists[currentApp.candidateId] = items;
    _candidateProposalChecklists[currentApp.id] = items;
    _applications[index] = updatedApp;
    ApplicationStorageService.saveApplications(_applications);
    notifyListeners();
  }

  void returnForFormattingAmendment(
    String caseId, {
    required String reason,
  }) {
    final index = _applications.indexWhere((a) => a.id == caseId);
    if (index == -1) return;

    final currentApp = _applications[index];
    final newTimelineEvent = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: 'Returned for Formatting Amendment (Direct OUMGC Protocol)',
      description: 'Manuscript returned to candidate for formatting corrections: $reason. Academic supervisor and Programme Director endorsements preserved.',
      actor: 'Prototype Staff (OUMGC)',
      actorRole: 'OUMGC Operations',
      stage: ApplicationStage.returnedForAction,
      isKeyMilestone: true,
    );

    final updatedApp = currentApp.copyWith(
      stage: ApplicationStage.returnedForAction,
      readiness: ReadinessStatus.actionRequired,
      waitingWith: WaitingWithParty.candidate,
      blockerReason: 'Formatting Amendment: $reason',
      blockerResponsibleParty: 'Candidate (Awaiting Direct Formatting Resubmission)',
      nextAction: 'Candidate depositing amended manuscript conforming to OUM formatting criteria',
      timeline: [...currentApp.timeline, newTimelineEvent],
    );

    _applications[index] = updatedApp;
    ApplicationStorageService.saveApplications(_applications);
    notifyListeners();
  }

  void markBlocked(
    String caseId, {
    required String blockerReason,
    required String responsibleParty,
  }) {
    final index = _applications.indexWhere((a) => a.id == caseId);
    if (index == -1) return;

    final currentApp = _applications[index];
    final newTimelineEvent = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: 'Application Blocked',
      description: 'Blocker raised: $blockerReason (Action assigned to $responsibleParty)',
      actor: 'Prototype Staff (OUMGC)',
      actorRole: 'OUMGC Operations',
      stage: ApplicationStage.blockedAdditionalInfo,
      isKeyMilestone: true,
    );

    WaitingWithParty targetWaiting;
    if (responsibleParty.toLowerCase().contains('supervisor')) {
      targetWaiting = WaitingWithParty.supervisor;
    } else if (responsibleParty.toLowerCase().contains('dean')) {
      targetWaiting = WaitingWithParty.facultyDean;
    } else if (responsibleParty.toLowerCase().contains('assessor')) {
      targetWaiting = WaitingWithParty.externalAssessor;
    } else if (responsibleParty.toLowerCase().contains('examiner')) {
      targetWaiting = WaitingWithParty.externalExaminer;
    } else {
      targetWaiting = WaitingWithParty.candidate;
    }

    final updatedApp = currentApp.copyWith(
      stage: ApplicationStage.blockedAdditionalInfo,
      readiness: ReadinessStatus.blocked,
      waitingWith: targetWaiting,
      blockerReason: blockerReason,
      blockerResponsibleParty: responsibleParty,
      nextAction: 'Escalation pending: Follow-up required with $responsibleParty',
      timeline: [...currentApp.timeline, newTimelineEvent],
    );

    _triggerAutosave(index, updatedApp);
  }

  void sendFollowUpReminder(
    String caseId, {
    required String recipient,
    required String message,
    OrbitPlatformFile? attachment,
  }) {
    final index = _applications.indexWhere((a) => a.id == caseId);
    if (index == -1) return;

    final currentApp = _applications[index];
    final newMessage = CommunicationMessage(
      id: 'COM-${DateTime.now().millisecondsSinceEpoch}',
      sender: 'Prototype Staff (OUMGC)',
      senderRole: 'OUMGC Operations',
      recipient: recipient,
      timestamp: 'Today, Just Now',
      subject: 'Follow-Up Notice: ${currentApp.orbitCaseRef} (${currentApp.candidateName})',
      body: message,
      isAutomaticReminder: false,
      attachmentName: attachment?.name,
      attachmentFile: attachment,
    );

    final updatedApp = currentApp.copyWith(
      communications: [...currentApp.communications, newMessage],
    );

    _triggerAutosave(index, updatedApp);
  }

  void reassignCase(
    String caseId, {
    required String primaryOwner,
    required String backupOwner,
    required String reason,
    String? team,
    String? managerOversight,
  }) {
    final index = _applications.indexWhere((a) => a.id == caseId);
    if (index == -1) return;

    final currentApp = _applications[index];
    final isOfficerAssignment = primaryOwner.contains('Officer') || primaryOwner.contains('Staff');
    final effectiveTeam = team ?? (isOfficerAssignment ? 'OUMGC Operations' : currentApp.ownership.team);
    final effectiveManager = managerOversight ?? 'Prototype Manager';

    final updatedOwnership = currentApp.ownership.copyWith(
      primaryOwner: primaryOwner,
      backupOwner: backupOwner,
      team: effectiveTeam,
      managerOversight: effectiveManager,
    );

    final newTimelineEvent = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: 'Case Ownership Reassigned',
      description: 'Primary owner changed to $primaryOwner (Backup: $backupOwner). Reason: $reason',
      actor: 'Prototype Manager',
      actorRole: 'OUMGC Manager',
      stage: currentApp.stage,
    );

    final updatedApp = currentApp.copyWith(
      ownership: updatedOwnership,
      waitingWith: (isOfficerAssignment || effectiveTeam == 'OUMGC Operations')
          ? WaitingWithParty.oumgc
          : currentApp.waitingWith,
      timeline: [...currentApp.timeline, newTimelineEvent],
    );

    _triggerAutosave(index, updatedApp);
  }

  // ---------------------------------------------------------------------------
  // Upstream Candidate Submissions (Wave 1)
  // ---------------------------------------------------------------------------

  /// Submit PGR01 - Supervisor Nomination
  ApplicationCase submitPgr01Nomination({
    required String candidateId,
    required String candidateName,
    String? candidateEmail,
    required String faculty,
    required String programme,
    String? proposedTitle,
    String? proposedResearchTitle,
    List<AcademicSupervisor>? supervisors,
    List<AcademicSupervisor>? proposedSupervisors,
    AcademicSupervisor? proposedSupervisor,
    AcademicSupervisor? proposedCoSupervisor,
    String? candidateJustification,
    List<VersionedDocument> documents = const [],
  }) {
    final effectiveTitle = proposedTitle ?? proposedResearchTitle ?? 'Doctoral Research Title';
    final effectiveEmail = candidateEmail ?? '$candidateId@oum.edu.my';
    final effectiveSupervisors = supervisors ?? proposedSupervisors ?? [
      ?proposedSupervisor,
      ?proposedCoSupervisor,
    ];

    final existingIndex = _applications.indexWhere(
      (a) => a.candidateId == candidateId && a.applicationType == ApplicationType.pgr01Nomination,
    );

    final caseId = existingIndex != -1
        ? _applications[existingIndex].id
        : 'APP-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch % 10000}';
    final caseRef = existingIndex != -1
        ? _applications[existingIndex].orbitCaseRef
        : 'ORB-PGR01-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch % 1000}';

    final isDirectFacultyReview = candidateId.startsWith('CGS-2026') ||
        effectiveSupervisors.any((s) => s.role.toLowerCase().contains('proposed main supervisor')) ||
        (candidateJustification == null && proposedSupervisors == null && proposedResearchTitle == null);
    final initialStage = isDirectFacultyReview
        ? ApplicationStage.facultyReview
        : ApplicationStage.supervisorVerification;
    final initialWaitingWith = isDirectFacultyReview
        ? WaitingWithParty.programmeDirector
        : WaitingWithParty.supervisor;

    final newTimeline = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: 'PGR01 Supervisor Nomination Submitted',
      description: 'Candidate submitted supervisor nomination for $programme.${candidateJustification != null ? " Justification: $candidateJustification" : ""}',
      actor: candidateName,
      actorRole: 'Doctoral Candidate',
      stage: initialStage,
      isKeyMilestone: true,
    );

    final newApp = ApplicationCase(
      id: caseId,
      orbitCaseRef: caseRef,
      applicationType: ApplicationType.pgr01Nomination,
      candidateId: candidateId,
      candidateName: candidateName,
      candidateEmail: effectiveEmail,
      faculty: faculty,
      programme: programme,
      stage: initialStage,
      readiness: ReadinessStatus.actionRequired,
      waitingWith: initialWaitingWith,
      submittedDate: 'Today',
      ageDays: 0,
      dueDays: 5,
      isOverdue: false,
      titleControl: TitleControlData(
        approvedTitle: effectiveTitle,
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Academic Governance',
        primaryOwner: 'Prototype Staff A',
        backupOwner: 'Prototype Staff B',
      ),
      supervisors: effectiveSupervisors,
      verification: VerificationChecklist.createTemplate(ApplicationType.pgr01Nomination),
      nextAction: 'Awaiting Proposed Main Supervisor acceptance',
      documents: documents.isNotEmpty
          ? documents
          : [
              VersionedDocument(
                id: 'DOC-${DateTime.now().millisecondsSinceEpoch}-1',
                name: 'PGR01_Nomination_Form.pdf',
                version: 'v1.0',
                fileType: 'PDF',
                uploadedBy: '$candidateName (Candidate)',
                uploadedDate: 'Today',
                sizeBytesString: '1.2 MB',
                status: DocumentStatus.pendingReview,
              ),
            ],
      timeline: existingIndex != -1
          ? [..._applications[existingIndex].timeline, newTimeline]
          : [newTimeline],
    );

    if (existingIndex != -1) {
      _triggerAutosave(existingIndex, newApp);
    } else {
      _applications.insert(0, newApp);
      notifyListeners();
    }
    return newApp;
  }

  /// Submit PGR02 - Supervisor Change / Addition
  ApplicationCase submitPgr02Change({
    required String candidateId,
    required String candidateName,
    required String candidateEmail,
    required String faculty,
    required String programme,
    required String currentTitle,
    required List<AcademicSupervisor> currentSupervisors,
    required List<AcademicSupervisor> proposedSupervisors,
    required String changeReason,
    List<VersionedDocument> documents = const [],
  }) {
    final existingIndex = _applications.indexWhere(
      (a) => a.candidateId == candidateId && a.applicationType == ApplicationType.pgr02Change,
    );

    final caseId = existingIndex != -1
        ? _applications[existingIndex].id
        : 'APP-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch % 10000}';
    final caseRef = existingIndex != -1
        ? _applications[existingIndex].orbitCaseRef
        : 'ORB-PGR02-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch % 1000}';

    final newTimeline = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: 'PGR02 Supervisor Change Submitted',
      description: 'Candidate submitted change request: $changeReason',
      actor: candidateName,
      actorRole: 'Candidate',
      stage: ApplicationStage.facultyReview,
      isKeyMilestone: true,
    );

    final newApp = ApplicationCase(
      id: caseId,
      orbitCaseRef: caseRef,
      applicationType: ApplicationType.pgr02Change,
      candidateId: candidateId,
      candidateName: candidateName,
      candidateEmail: candidateEmail,
      faculty: faculty,
      programme: programme,
      stage: ApplicationStage.facultyReview,
      readiness: ReadinessStatus.pendingFaculty,
      waitingWith: WaitingWithParty.programmeDirector,
      submittedDate: 'Today',
      ageDays: 0,
      dueDays: 5,
      isOverdue: false,
      titleControl: TitleControlData(
        approvedTitle: currentTitle,
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Academic Governance',
        primaryOwner: 'Prototype Staff A',
        backupOwner: 'Prototype Staff B',
      ),
      supervisors: proposedSupervisors,
      previousSupervisors: currentSupervisors,
      changeReason: changeReason,
      verification: VerificationChecklist.createTemplate(ApplicationType.pgr02Change),
      documents: documents.isNotEmpty
          ? documents
          : [
              VersionedDocument(
                id: 'DOC-${DateTime.now().millisecondsSinceEpoch}-1',
                name: 'PGR02_Change_Request_Form.pdf',
                version: 'v1.0',
                fileType: 'PDF',
                uploadedBy: '$candidateName (Candidate)',
                uploadedDate: 'Today',
                sizeBytesString: '1.5 MB',
                status: DocumentStatus.pendingReview,
              ),
              if (proposedSupervisors.isNotEmpty && proposedSupervisors.first.cvDocumentUrl != null)
                VersionedDocument(
                  id: 'DOC-${DateTime.now().millisecondsSinceEpoch}-2',
                  name: proposedSupervisors.first.cvDocumentUrl!,
                  version: 'v1.0',
                  fileType: 'PDF',
                  uploadedBy: proposedSupervisors.first.name,
                  uploadedDate: 'Today',
                  sizeBytesString: '2.1 MB',
                  status: DocumentStatus.pendingReview,
                ),
            ],
      timeline: existingIndex != -1
          ? [..._applications[existingIndex].timeline, newTimeline]
          : [newTimeline],
    );

    if (existingIndex != -1) {
      _triggerAutosave(existingIndex, newApp);
    } else {
      _applications.insert(0, newApp);
      notifyListeners();
    }
    return newApp;
  }

  /// Submit PGR12-1 - Proposal Defence Application
  ApplicationCase submitPgr12_1ProposalDefence({
    required String candidateId,
    required String candidateName,
    required String candidateEmail,
    required String faculty,
    required String programme,
    required String researchTitle,
    required List<AcademicSupervisor> supervisors,
    double? turnitinSimilarity,
    int? actualWordCount,
    List<ProposalFormattingChecklistItem>? proposalChecklist,
    List<VersionedDocument> documents = const [],
    int resubmissionVersion = 1,
    String? applicationId,
  }) {
    if (actualWordCount == null || actualWordCount <= 0) {
      throw ArgumentError('Candidate Actual Word Count is compulsory for PGR12-1 submission.');
    }
    final req = ResearchLengthPolicy.getRequirement(
      programme: programme,
      stage: AcademicStage.proposal,
    );
    if (req.unit == ResearchLengthUnit.words) {
      if (actualWordCount < req.min) {
        throw ArgumentError(
          'Entered word count ($actualWordCount words) is below compulsory minimum (${req.min} words).',
        );
      }
    }

    // Authoritative guard against modifying or resubmitting an in-flight or endorsed application
    final existingIndex = _applications.indexWhere(
      (a) => (applicationId != null ? a.id == applicationId : (a.candidateId == candidateId || (candidateId == 'CGS-2026-PROP' && a.id == 'APP-2026-SAZRIN-PGR12-1'))) &&
             a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
             (resubmissionVersion > 1 ? (a.isReturnedResubmission && a.resubmissionVersion == resubmissionVersion) : !a.isReturnedResubmission),
    );

    if (existingIndex != -1) {
      final existingApp = _applications[existingIndex];
      if (isPgr12_1PostEndorsement(existingApp)) {
        throw StateError(
          'Cannot submit PGR12-1: Application (${existingApp.orbitCaseRef}) has already been endorsed by Programme Director and is permanently read-only.',
        );
      }
      if (existingApp.stage == ApplicationStage.supervisorVerification ||
          existingApp.stage == ApplicationStage.facultyReview) {
        throw StateError(
          'Cannot submit PGR12-1: Application (${existingApp.orbitCaseRef}) is already submitted and awaiting verification.',
        );
      }
    } else {
      if (resubmissionVersion <= 1 && isPgr12_1CandidateReadOnly(candidateId)) {
        throw StateError(
          'Cannot submit PGR12-1: Application is in read-only state.',
        );
      }
    }

    final isSazrin = candidateId == 'CGS-2026-PROP' || candidateName.toLowerCase().contains('sazrin');
    if (isSazrin) {
      ApplicationStorageService.setSazrinSimulationReset(false);
    }
    final caseId = isSazrin && resubmissionVersion <= 1
        ? 'APP-2026-SAZRIN-PGR12-1'
        : (existingIndex != -1
            ? _applications[existingIndex].id
            : (resubmissionVersion > 1
                ? 'APP-${DateTime.now().year}-$candidateId-REV$resubmissionVersion'
                : 'APP-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch % 10000}'));
    final caseRef = isSazrin && resubmissionVersion <= 1
        ? 'ORB-PGR12-2026-SAZ01'
        : (existingIndex != -1
            ? _applications[existingIndex].orbitCaseRef
            : (resubmissionVersion > 1
                ? 'ORB-PGR12-1-${DateTime.now().year}-$candidateId-R$resubmissionVersion'
                : 'ORB-PGR12-1-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch % 1000}'));

    final newTimeline = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: resubmissionVersion > 1
          ? 'Re-PD Application — Revision $resubmissionVersion Submitted'
          : 'Proposal Defence Application Submitted (PGR12-1)',
      description: resubmissionVersion > 1
          ? 'Candidate submitted Re-PD Revision $resubmissionVersion research proposal manuscript and formatting checklist for Supervisor Verification.'
          : 'Candidate submitted Chapters 1–3 research proposal manuscript and formatting checklist.',
      actor: candidateName,
      actorRole: 'Candidate',
      stage: ApplicationStage.supervisorVerification,
      isKeyMilestone: true,
    );

    List<VersionedDocument> effectiveDocs = documents;
    if (effectiveDocs.isEmpty) {
      final draftDocs = getCandidateDraftDocuments(candidateId, applicationId: applicationId);
      if (draftDocs != null && draftDocs.isNotEmpty) {
        effectiveDocs = draftDocs;
      } else if (existingIndex != -1 && _applications[existingIndex].documents.isNotEmpty) {
        effectiveDocs = _applications[existingIndex].documents;
      } else {
        // Resolve from authoritative ProposalPayloadRepository
        final effectiveAppId = applicationId ?? (isSazrin ? 'APP-2026-SAZRIN-PGR12-1' : 'APP-$candidateId-PGR12-1');
        final ver = resubmissionVersion > 1 ? 'v$resubmissionVersion.0' : 'v1.0';
        final storedRes = ProposalPayloadRepository.resolveProposalDocument(
          applicationId: effectiveAppId,
          candidateId: candidateId,
          documentVersion: ver,
        );
        if (storedRes.file.bytes != null && storedRes.file.bytes!.isNotEmpty) {
          effectiveDocs = [
            VersionedDocument(
              id: 'DOC-PROP-${DateTime.now().millisecondsSinceEpoch}',
              name: storedRes.file.name,
              version: ver,
              fileType: (storedRes.file.extension ?? 'pdf').toUpperCase(),
              uploadedBy: '$candidateName (Candidate)',
              uploadedDate: 'Today',
              sizeBytesString: storedRes.file.formattedSize,
              status: DocumentStatus.verified,
            ),
          ];
        } else {
          effectiveDocs = const [];
        }
      }
    }

    // Authoritative guard: Candidate MUST have uploaded or linked proposal manuscript
    final hasProposalDoc = effectiveDocs.any((d) =>
        d.name.toLowerCase().contains('proposal') ||
        (d.notes != null && d.notes!.toLowerCase().contains('proposal')) ||
        d.fileType.toLowerCase() == 'pdf');
    if (!hasProposalDoc) {
      throw StateError(
        'Cannot submit PGR12-1: Research Proposal Manuscript must be uploaded or linked.',
      );
    }

    final propDoc = effectiveDocs.where((d) =>
        d.name.toLowerCase().contains('proposal') ||
        (d.notes != null && d.notes!.toLowerCase().contains('proposal'))).firstOrNull ??
        effectiveDocs.firstOrNull;
    if (propDoc != null) {
      final ext = propDoc.fileType.toLowerCase();
      final isPdf = ext == 'pdf' || propDoc.name.toLowerCase().endsWith('.pdf');
      if (!isPdf && (ext.contains('doc') || propDoc.name.toLowerCase().contains('.doc'))) {
        throw StateError(
          'Cannot submit PGR12-1: Research Proposal Manuscript must be a PDF document (.pdf). DOCX/DOC files are rejected according to the approved file policy.',
        );
      }
    }

    final newApp = ApplicationCase(
      id: caseId,
      orbitCaseRef: caseRef,
      applicationType: ApplicationType.pgr12_1ProposalDefence,
      candidateId: candidateId,
      candidateName: candidateName,
      candidateEmail: candidateEmail,
      faculty: faculty,
      programme: programme,
      stage: ApplicationStage.supervisorVerification,
      readiness: ReadinessStatus.actionRequired,
      waitingWith: WaitingWithParty.supervisor,
      submittedDate: 'Today',
      ageDays: 0,
      dueDays: 5,
      isOverdue: false,
      isReturnedResubmission: resubmissionVersion > 1,
      resubmissionVersion: resubmissionVersion,
      actualWordCount: actualWordCount,
      isCandidateDeclared: true,
      proposalChecklist: proposalChecklist ?? getProposalChecklist(candidateId, applicationId: applicationId),
      titleControl: TitleControlData(
        approvedTitle: researchTitle,
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Academic Governance',
        primaryOwner: 'Prototype Staff A',
        backupOwner: 'Prototype Staff B',
      ),
      supervisors: supervisors,
      verification: VerificationChecklist.createTemplate(ApplicationType.pgr12_1ProposalDefence),
      documents: effectiveDocs,
      timeline: existingIndex != -1
          ? [..._applications[existingIndex].timeline, newTimeline]
          : [newTimeline],
    );

    _candidateDeclarations['${candidateId}_${ApplicationType.pgr12_1ProposalDefence.name}'] = true;
    _candidateDraftWordCounts[candidateId] = actualWordCount;
    final report = getOrCreatePgr12_1Report(newApp);
    report.candidateActualWordCount = actualWordCount;

    if (existingIndex != -1) {
      _triggerAutosave(existingIndex, newApp);
    } else {
      _applications.insert(0, newApp);
      ApplicationStorageService.saveApplications(_applications);
      notifyListeners();
    }

    // Candidate submission notifies supervisor ONLY (not Programme Director)
    final supervisorAcademicId = OrganisationalAssignmentResolver.resolveAcademicId(
      name: supervisors.firstOrNull?.name ?? 'Prof. Dr. Ahmad Zaidi',
    ) ?? 'ACAD-AHMAD-ZAIDI';

    // Consolidate supervisor notification: exactly one notification titled:
    // "PGR12-1 Proposal Defence Submission — Supervisor Verification Required"
    OrbitNotificationService.instance.removeNotificationsWhere(
      personaId: supervisorAcademicId,
      test: (item) =>
          (item.title == 'PGR12-1 Supervisor Readiness Verification Submitted' ||
           item.title == 'PGR12-1 Proposal Defence Dossier Received' ||
           item.title == 'PGR12-1 Proposal Defence Submission — Supervisor Verification Required') &&
          (item.targetEntityId == candidateId ||
           item.message.contains(caseId) ||
           item.message.contains(candidateId)),
    );

    final notifId = OrbitNotificationService.generateDeterministicKey(
      applicationId: caseId,
      eventType: 'CANDIDATE_SUBMIT',
      revision: resubmissionVersion,
    );

    final proposalDoc = effectiveDocs.where((d) =>
        d.name.toLowerCase().contains('proposal') ||
        d.fileType.toLowerCase() == 'pdf').firstOrNull;
    final docRes = ProposalPayloadRepository.resolveProposalDocument(
      applicationId: caseId,
      candidateId: candidateId,
    );
    final proposalFileName = proposalDoc?.name ??
        (docRes.file.name.isNotEmpty
            ? docRes.file.name
            : 'sazrin_dba_proposal_pgr12_1.pdf');

    OrbitNotificationService.instance.addNotification(
      OrbitNotificationItem(
        id: notifId,
        personaId: supervisorAcademicId,
        title: 'PGR12-1 Proposal Defence Submission — Supervisor Verification Required',
        message: 'Candidate $candidateName ($candidateId) submitted Proposal Defence PGR12-1 application $caseId with proposal manuscript "$proposalFileName" for supervisor verification.',
        timestamp: DateTime.now(),
        isRead: false,
        destinationRoute: 'supervisor_workspace?tab=pgr12_1&candidate=$candidateId',
        subTab: 'pgr12_1',
        targetEntityId: candidateId,
        requiredRole: 'supervisor',
      ),
    );

    // Suppress any candidate-submission notification from Dr. Nusrah's queue
    OrbitNotificationService.instance.removeNotificationsWhere(
      personaId: 'ACAD-NUSRAH-SAMAT',
      test: (item) => item.targetEntityId == candidateId && item.title.contains('PGR12-1'),
    );

    return newApp;
  }

  /// Save draft PGR12-1 - Proposal Defence Application
  ApplicationCase saveCandidatePgr12_1Draft({
    required String candidateId,
    required String candidateName,
    required String candidateEmail,
    required String faculty,
    required String programme,
    required String researchTitle,
    required List<AcademicSupervisor> supervisors,
    int? actualWordCount,
    List<ProposalFormattingChecklistItem>? proposalChecklist,
    List<VersionedDocument> documents = const [],
    int resubmissionVersion = 1,
    String? applicationId,
    bool isCandidateDeclared = false,
  }) {
    final existingIndex = _applications.indexWhere(
      (a) => (applicationId != null ? a.id == applicationId : a.candidateId == candidateId) &&
             a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
             (resubmissionVersion > 1 ? (a.isReturnedResubmission && a.resubmissionVersion == resubmissionVersion) : !a.isReturnedResubmission),
    );

    if (existingIndex != -1) {
      final existingApp = _applications[existingIndex];
      if (isPgr12_1PostEndorsement(existingApp)) {
        throw StateError(
          'Cannot save draft PGR12-1: Application (${existingApp.orbitCaseRef}) is in post-endorsement read-only state.',
        );
      }
    } else if (resubmissionVersion <= 1 && isPgr12_1CandidateReadOnly(candidateId)) {
      throw StateError(
        'Cannot save draft PGR12-1: Original submission has already been endorsed by Programme Director.',
      );
    }

    final isSazrin = candidateId == 'CGS-2026-PROP' || candidateName.toLowerCase().contains('sazrin');
    if (isSazrin) {
      ApplicationStorageService.setSazrinSimulationReset(false);
    }
    final caseId = existingIndex != -1
        ? _applications[existingIndex].id
        : (applicationId ??
            (isSazrin && resubmissionVersion <= 1
                ? 'APP-2026-SAZRIN-PGR12-1'
                : (resubmissionVersion > 1
                    ? 'APP-${DateTime.now().year}-$candidateId-REV$resubmissionVersion'
                    : 'APP-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch % 10000}')));
    final caseRef = existingIndex != -1
        ? _applications[existingIndex].orbitCaseRef
        : (isSazrin && resubmissionVersion <= 1
            ? 'ORB-PGR12-2026-SAZ01'
            : (resubmissionVersion > 1
                ? 'ORB-PGR12-1-${DateTime.now().year}-$candidateId-R$resubmissionVersion'
                : 'ORB-PGR12-1-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch % 1000}'));

    final newTimeline = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: resubmissionVersion > 1
          ? 'Re-PD Application — Revision $resubmissionVersion Draft Saved'
          : 'Proposal Defence Application Draft Saved (PGR12-1)',
      description: 'Candidate saved draft submission.',
      actor: candidateName,
      actorRole: 'Candidate',
      stage: ApplicationStage.draft,
      isKeyMilestone: false,
    );

    final newApp = ApplicationCase(
      id: caseId,
      orbitCaseRef: caseRef,
      applicationType: ApplicationType.pgr12_1ProposalDefence,
      candidateId: candidateId,
      candidateName: candidateName,
      candidateEmail: candidateEmail,
      faculty: faculty,
      programme: programme,
      stage: ApplicationStage.draft,
      readiness: ReadinessStatus.actionRequired,
      waitingWith: WaitingWithParty.candidate,
      submittedDate: 'Today',
      ageDays: 0,
      dueDays: 14,
      isOverdue: false,
      isReturnedResubmission: resubmissionVersion > 1,
      resubmissionVersion: resubmissionVersion,
      actualWordCount: actualWordCount,
      isCandidateDeclared: isCandidateDeclared,
      proposalChecklist: proposalChecklist ?? getProposalChecklist(candidateId, applicationId: applicationId),
      titleControl: TitleControlData(
        approvedTitle: researchTitle,
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Academic Governance',
        primaryOwner: 'Prototype Staff A',
        backupOwner: 'Prototype Staff B',
      ),
      supervisors: supervisors,
      verification: VerificationChecklist.createTemplate(ApplicationType.pgr12_1ProposalDefence),
      documents: documents,
      timeline: existingIndex != -1
          ? [..._applications[existingIndex].timeline, newTimeline]
          : [newTimeline],
    );

    _candidateDeclarations['${candidateId}_${ApplicationType.pgr12_1ProposalDefence.name}'] = isCandidateDeclared;

    if (actualWordCount != null) {
      _candidateDraftWordCounts['${candidateId}_${ApplicationType.pgr12_1ProposalDefence.name}'] = actualWordCount;
    }
    if (proposalChecklist != null) {
      _candidateProposalChecklists[candidateId] = proposalChecklist;
    }
    if (documents.isNotEmpty) {
      _candidateDraftDocuments[candidateId] = documents;
      if (applicationId != null) {
        _candidateDraftDocuments[applicationId] = documents;
      }
    }

    if (existingIndex != -1) {
      _triggerAutosave(existingIndex, newApp);
    } else {
      _applications.insert(0, newApp);
      ApplicationStorageService.saveApplications(_applications);
      notifyListeners();
    }
    return newApp;
  }

  /// Save draft PGR12-2 - Viva Voce Application
  /// Allows saving draft with null or empty Actual Word Count without blocking.
  ApplicationCase savePgr12_2Draft({
    required String candidateId,
    required String candidateName,
    required String candidateEmail,
    required String faculty,
    required String programme,
    required String thesisTitle,
    List<AcademicSupervisor> supervisors = const [],
    int? actualWordCount,
    List<ThesisFormattingChecklistItem>? thesisChecklist,
    List<VersionedDocument> documents = const [],
  }) {
    saveCandidateDraftWordCount(candidateId, ApplicationType.pgr12_2VivaVoce, actualWordCount);
    if (thesisChecklist != null) {
      saveCandidateThesisChecklist(candidateId, thesisChecklist);
    }

    final existingIndex = _applications.indexWhere(
      (a) => a.candidateId == candidateId && a.applicationType == ApplicationType.pgr12_2VivaVoce,
    );

    final caseId = existingIndex != -1
        ? _applications[existingIndex].id
        : 'APP-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch % 10000}';
    final caseRef = existingIndex != -1
        ? _applications[existingIndex].orbitCaseRef
        : 'ORB-PGR12-2-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch % 1000}';

    final draftApp = ApplicationCase(
      id: caseId,
      orbitCaseRef: caseRef,
      applicationType: ApplicationType.pgr12_2VivaVoce,
      candidateId: candidateId,
      candidateName: candidateName,
      candidateEmail: candidateEmail,
      faculty: faculty,
      programme: programme,
      stage: ApplicationStage.draft,
      readiness: ReadinessStatus.actionRequired,
      waitingWith: WaitingWithParty.candidate,
      blockerReason: actualWordCount == null || actualWordCount <= 0
          ? 'Actual Word Count Required'
          : null,
      submittedDate: 'Draft',
      ageDays: 0,
      dueDays: 14,
      isOverdue: false,
      actualWordCount: actualWordCount,
      titleControl: TitleControlData(
        approvedTitle: thesisTitle,
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Academic Governance',
        primaryOwner: 'Candidate Self-Service',
        backupOwner: 'Prototype Staff B',
      ),
      supervisors: supervisors,
      previousSupervisors: const [],
      documents: documents,
      timeline: [
        TimelineEvent(
          id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
          timestamp: 'Today, Just Now',
          title: 'Viva Voce Draft Saved (PGR12-2)',
          description: 'Candidate saved draft submission.',
          actor: candidateName,
          actorRole: 'Candidate',
          stage: ApplicationStage.draft,
          isKeyMilestone: false,
        ),
      ],
      nextAction: actualWordCount == null || actualWordCount <= 0
          ? 'Candidate to record Actual Word Count and submit Form PGR12-2'
          : 'Candidate to complete final submission',
    );

    if (existingIndex != -1) {
      _triggerAutosave(existingIndex, draftApp);
    } else {
      _applications.insert(0, draftApp);
      notifyListeners();
    }
    return draftApp;
  }

  /// Submit PGR12-2 - Viva Voce Application
  /// Enforces Proposal Stage completion prerequisite.
  ApplicationCase submitPgr12_2VivaVoce({
    required String candidateId,
    required String candidateName,
    required String candidateEmail,
    required String faculty,
    required String programme,
    required String thesisTitle,
    required List<AcademicSupervisor> supervisors,
    required bool isProposalDefenceCompleted,
    double turnitinSimilarity = 12.0,
    int? actualWordCount,
    List<ThesisFormattingChecklistItem>? thesisChecklist,
    List<VersionedDocument> documents = const [],
  }) {
    if (!isProposalDefenceCompleted) {
      throw StateError('Proposal Stage must be completed before applying for Viva Voce (PGR12-2).');
    }

    final effectiveWordCount = actualWordCount ?? getCandidateDraftWordCount(candidateId, ApplicationType.pgr12_2VivaVoce);
    if (effectiveWordCount == null || effectiveWordCount <= 0) {
      throw StateError('Actual Word Count is required before candidate final submission for Viva Voce (PGR12-2).');
    }

    final existingIndex = _applications.indexWhere(
      (a) => a.candidateId == candidateId && a.applicationType == ApplicationType.pgr12_2VivaVoce,
    );

    final caseId = existingIndex != -1
        ? _applications[existingIndex].id
        : 'APP-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch % 10000}';
    final caseRef = existingIndex != -1
        ? _applications[existingIndex].orbitCaseRef
        : 'ORB-PGR12-2-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch % 1000}';

    final newTimeline = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: 'Viva Voce Application Submitted (PGR12-2)',
      description: 'Candidate submitted examination Thesis and Turnitin Report ($turnitinSimilarity%).',
      actor: candidateName,
      actorRole: 'Candidate',
      stage: ApplicationStage.supervisorVerification,
      isKeyMilestone: true,
    );

    final newApp = ApplicationCase(
      id: caseId,
      orbitCaseRef: caseRef,
      applicationType: ApplicationType.pgr12_2VivaVoce,
      candidateId: candidateId,
      candidateName: candidateName,
      candidateEmail: candidateEmail,
      faculty: faculty,
      programme: programme,
      stage: ApplicationStage.supervisorVerification,
      readiness: ReadinessStatus.actionRequired,
      waitingWith: WaitingWithParty.supervisor,
      submittedDate: 'Today',
      ageDays: 0,
      dueDays: 5,
      isOverdue: false,
      turnitinSimilarity: turnitinSimilarity,
      actualWordCount: effectiveWordCount,
      thesisChecklist: thesisChecklist ?? getThesisChecklist(candidateId),
      hasPublicationsMet: true,
      publicationStatus: PublicationRequirementStatus.verified,
      titleControl: TitleControlData(
        approvedTitle: thesisTitle,
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Academic Governance',
        primaryOwner: 'Prototype Staff A',
        backupOwner: 'Prototype Staff B',
      ),
      supervisors: supervisors,
      verification: VerificationChecklist.createTemplate(ApplicationType.pgr12_2VivaVoce),
      documents: documents.isNotEmpty
          ? documents
          : [
              VersionedDocument(
                id: 'DOC-${DateTime.now().millisecondsSinceEpoch}-1',
                name: 'Examination_Thesis_Final.pdf',
                version: 'v1.0',
                fileType: 'PDF',
                uploadedBy: '$candidateName (Candidate)',
                uploadedDate: 'Today',
                sizeBytesString: '12.4 MB',
                status: DocumentStatus.verified,
              ),
              VersionedDocument(
                id: 'DOC-${DateTime.now().millisecondsSinceEpoch}-2',
                name: 'Thesis_Turnitin_Report.pdf',
                version: 'v1.0',
                fileType: 'PDF',
                uploadedBy: '$candidateName (Candidate)',
                uploadedDate: 'Today',
                sizeBytesString: '1.8 MB',
                status: DocumentStatus.verified,
              ),
              VersionedDocument(
                id: 'DOC-${DateTime.now().millisecondsSinceEpoch}-3',
                name: 'Thesis_Formatting_Checklist.pdf',
                version: 'v1.0',
                fileType: 'PDF',
                uploadedBy: '$candidateName (Candidate)',
                uploadedDate: 'Today',
                sizeBytesString: '620 KB',
                status: DocumentStatus.verified,
              ),
            ],
      timeline: existingIndex != -1
          ? [..._applications[existingIndex].timeline, newTimeline]
          : [newTimeline],
    );

    if (existingIndex != -1) {
      _triggerAutosave(existingIndex, newApp);
    } else {
      _applications.insert(0, newApp);
      notifyListeners();
    }
    return newApp;
  }

  // ---------------------------------------------------------------------------
  // Upstream Supervisor Readiness Endorsement (Wave 1)
  // ---------------------------------------------------------------------------

  /// Central reusable business-logic guard for Supervisor endorsement editability.
  ///
  /// EDITABLE FOR SUPERVISOR:
  /// Canonical Supervisor-editable stages (PO-approved PGR12 locking rule):
  /// Strictly ONLY:
  /// - draft
  /// - returnedForAction (and canonical returnedForAmendment)
  ///
  /// Supervisor read-only / locked once the application has progressed beyond Supervisor action.
  /// Minimum locked governance states:
  /// - facultyReview
  /// - oumgcVerification
  /// - readyForPgc
  /// - submittedToPgc
  /// - approved (MJPAU Approved / Appointed)
  /// - rejected
  ///
  /// Canonical Supervisor-editable check.
  /// Derives directly from [CanonicalCompatibilityAdapter.isSupervisorEditableStage].
  ///
  /// Canonical Editable stages:
  /// - ApplicationStage.draft
  /// - ApplicationStage.returnedForAction
  /// - ApplicationStage.returnedForAmendment
  ///
  /// Strictly locked governance stages:
  /// - submitted, supervisorVerification, blockedAdditionalInfo, facultyReview,
  ///   oumgcVerification, readyForPgc, submittedToPgc, approved, rejected
  static bool isSupervisorEditable(ApplicationStage stage) {
    return CanonicalCompatibilityAdapter.isSupervisorEditableStage(stage.name);
  }

  /// Checks if supervisor endorsement is allowed at the current stage.
  /// Derives directly from [CanonicalCompatibilityAdapter.isEndorsementPermittedWithLegacyCompatibility].
  ///
  /// Canonical Supervisor-editable stages:
  /// - ApplicationStage.draft
  /// - ApplicationStage.returnedForAction
  /// - ApplicationStage.returnedForAmendment
  ///
  /// Demonstrable upstream Wave 1 alias:
  /// - ApplicationStage.supervisorVerification (where supervisor certifies candidate proposal/viva readiness before faculty review)
  ///
  /// Strictly locked governance stages:
  /// - submitted, blockedAdditionalInfo, facultyReview, oumgcVerification, readyForPgc, submittedToPgc, approved, rejected
  static bool isSupervisorEndorsementAllowed(ApplicationStage stage) {
    return CanonicalCompatibilityAdapter.isEndorsementPermittedWithLegacyCompatibility(stage.name);
  }

  /// Endorse candidate proposal or viva readiness by Main Supervisor
  void endorseSupervisorReadiness(
    String caseId, {
    required String supervisorName,
    required String remarks,
    List<ExaminerNominee>? nominees,
  }) {
    if (_pgr12_1UatCase != null && caseId == Pgr12_1UatFixture.fixtureId) {
      final currentApp = _pgr12_1UatCase!;
      final newTimeline = TimelineEvent(
        id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
        timestamp: 'Today, Just Now',
        title: 'Supervisor Readiness Endorsed',
        description: '$supervisorName certified candidate readiness. Remarks: $remarks',
        actor: supervisorName,
        actorRole: 'Main Supervisor',
        stage: ApplicationStage.facultyReview,
        isKeyMilestone: true,
      );

      _pgr12_1UatCase = currentApp.copyWith(
        stage: ApplicationStage.facultyReview,
        readiness: ReadinessStatus.pendingFaculty,
        waitingWith: WaitingWithParty.programmeDirector,
        nominees: nominees ?? currentApp.nominees,
        timeline: [...currentApp.timeline, newTimeline],
        nextAction: 'Awaiting Programme Director academic review and endorsement',
      );
      notifyListeners();
      return;
    }

    final index = _applications.indexWhere((a) => a.id == caseId);
    if (index == -1) return;

    final currentApp = _applications[index];

    // Business-logic invariant: Locked stages (e.g. Ready for PGC) cannot be endorsed or regressed by supervisor.
    if (!isSupervisorEndorsementAllowed(currentApp.stage)) {
      return;
    }

    int? resolvedActualWordCount = currentApp.actualWordCount;

    // Business-logic invariant: PGR12-1 requires candidate Actual Word Count and all 13 checklist items verified before supervisor endorsement.
    if (currentApp.applicationType == ApplicationType.pgr12_1ProposalDefence) {
      final actualWords = currentApp.actualWordCount ??
          _pgr12_1Reports[caseId]?.candidateActualWordCount;
      resolvedActualWordCount = actualWords;
      if (!isValidPgr12WordCount(actualWords)) {
        throw StateError(
          'Cannot endorse PGR12-1: Candidate Actual Word Count is compulsory before supervisor endorsement.',
        );
      }
      final report = _pgr12_1Reports[caseId];
      if (report != null) {
        report.candidateActualWordCount = actualWords;
        report.normalizeChecklist();
        if (!isValidPgr12WordCount(report.candidateActualWordCount)) {
          throw StateError(
            'Cannot endorse PGR12-1: Candidate Actual Word Count is compulsory before supervisor endorsement.',
          );
        }
        if (!report.isFormattingChecklistVerifiedBySupervisor ||
            report.verifiedChecklistCount < 13) {
          return;
        }
      } else {
        final checklist = _candidateProposalChecklists[currentApp.candidateId];
        if (checklist == null || checklist.where((i) => i.isSupervisorVerified).length < 13) {
          return;
        }
      }
    }

    // Business-logic invariant: PGR12-2 requires candidate Actual Word Count before supervisor endorsement.
    if (currentApp.applicationType == ApplicationType.pgr12_2VivaVoce) {
      if (currentApp.actualWordCount == null || currentApp.actualWordCount! <= 0) {
        throw StateError(
          'Cannot endorse PGR12-2: Candidate Actual Word Count is compulsory before supervisor endorsement.',
        );
      }
    }

    final newTimeline = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: 'Supervisor Readiness Endorsed',
      description: '$supervisorName certified candidate readiness. Remarks: $remarks',
      actor: supervisorName,
      actorRole: 'Main Supervisor',
      stage: ApplicationStage.facultyReview,
      isKeyMilestone: true,
    );

    final waitingWith = currentApp.hasConflictRouting
        ? WaitingWithParty.facultyDean
        : WaitingWithParty.programmeDirector;
    final nextAction = currentApp.hasConflictRouting
        ? 'Awaiting Faculty Dean review and endorsement (Rule 4G Conflict Routing)'
        : 'Awaiting Programme Director academic review and endorsement';

    final updatedApp = currentApp.copyWith(
      actualWordCount: currentApp.actualWordCount ?? resolvedActualWordCount,
      stage: ApplicationStage.facultyReview,
      readiness: ReadinessStatus.actionRequired,
      waitingWith: waitingWith,
      ownership: currentApp.ownership.copyWith(
        primaryOwner: 'Dr. Nusrah binti Samat / Programme Director',
      ),
      nominees: nominees ?? currentApp.nominees,
      timeline: [...currentApp.timeline, newTimeline],
      nextAction: nextAction,
    );

    _triggerAutosave(index, updatedApp);
  }

  /// Endorse PGR12-1 Proposal Defence submission by Supervisor
  void supervisorEndorsePgr12_1({
    required String applicationId,
    required String supervisorName,
    String remarks = 'Certified candidate readiness for Proposal Defence.',
    List<ExaminerNominee>? nominees,
  }) {
    final activeProfile = InstitutionConfig.activeProfile;
    if (!activeProfile.isSupervisor && !activeProfile.isCoSupervisor) {
      throw StateError(
        'Security Violation: Supervisor action requires active Supervisor/Co-Supervisor role, but current activeProfile is ${activeProfile.id}',
      );
    }
    final app = _applications.where((a) => a.id == applicationId).firstOrNull ?? _pgr12_1UatCase;
    final candidateName = app?.candidateName ?? 'Candidate';
    final candidateId = app?.candidateId ?? 'CGS-2026-PROP';
    final prog = app?.programme ?? 'Doctor of Business Administration (DBA)';

    final report = _pgr12_1Reports[applicationId];

    // Hard Requirement: Block supervisor endorsement if proposal document identity mismatch exists
    final proposalRes = ProposalPayloadRepository.resolveProposalDocument(
      applicationId: applicationId,
      candidateId: candidateId,
      documentVersion: 'v1.0',
    );
    if (proposalRes.status == ProposalIdentityStatus.identityMismatch || proposalRes.file.hasIdentityMismatch) {
      return;
    }

    // Hard Requirement: Validate actual word count presence and policy range (30,000–35,000 words for DBA)
    final actualWords = app?.actualWordCount ??
        report?.candidateActualWordCount;
    if (!isValidPgr12WordCount(actualWords)) {
      return;
    }

    final effectiveNominees = nominees ??
        (report?.proposedAssessorNominees.map((n) {
          return ExaminerNominee(
            name: n.name,
            role: 'External Assessor',
            designation: 'External Assessor',
            institution: n.institution,
            qualification: n.qualification,
            expertise: n.expertise,
            isCvAttached: n.hasCvAttached,
            cvFileName: n.cvFileName,
            isExternal: true,
          );
        }).toList());

    if (effectiveNominees == null || effectiveNominees.length < 2) {
      return;
    }
    final hasInvalid = effectiveNominees.any((n) {
      final inst = n.institution.toLowerCase();
      return SupervisorAcademicProfile.isOumAlias(inst) ||
          inst.contains('internal oum') ||
          n.role.toLowerCase().contains('internal');
    });
    if (hasInvalid) {
      return;
    }

    if (report != null) {
      report.normalizeChecklist();
      if (!isValidPgr12WordCount(report.candidateActualWordCount) ||
          !report.isFormattingChecklistVerifiedBySupervisor ||
          report.verifiedChecklistCount < 13) {
        return;
      }
    } else {
      final checklist = _candidateProposalChecklists[candidateId];
      if (checklist == null || checklist.where((i) => i.isSupervisorVerified).length < 13) {
        return;
      }
    }

    endorseSupervisorReadiness(
      applicationId,
      supervisorName: supervisorName,
      remarks: remarks,
      nominees: effectiveNominees,
    );

    // Clear any supervisor self-notifications; supervisor endorsement notifies Programme Director ONLY
    final supervisorAcademicId = OrganisationalAssignmentResolver.resolveAcademicId(name: supervisorName) ?? 'ACAD-AHMAD-ZAIDI';
    OrbitNotificationService.instance.removeNotificationsWhere(
      personaId: supervisorAcademicId,
      test: (item) =>
          item.title == 'PGR12-1 Supervisor Readiness Verification Submitted' &&
          (item.targetEntityId == candidateId || item.message.contains(applicationId)),
    );

    // Notification for Programme Director ONLY (exactly one notification)
    final rev = app?.resubmissionVersion ?? 1;
    final pdNotifId = OrbitNotificationService.generateDeterministicKey(
      applicationId: applicationId,
      eventType: 'supervisor_verification_to_pd_nusrah',
      revision: rev,
    );
    OrbitNotificationService.instance.addNotification(
      OrbitNotificationItem(
        id: pdNotifId,
        personaId: 'ACAD-NUSRAH-SAMAT',
        title: 'PGR12-1 Supervisor Verification Submitted — Programme Director Review Required',
        message: 'Main Supervisor $supervisorName submitted PGR12-1 ($applicationId) for $candidateName ($candidateId, $prog).',
        timestamp: DateTime.now(),
        isRead: false,
        destinationRoute: 'programme_director',
        subTab: 'pending',
        targetEntityId: applicationId,
        requiredRole: 'programme_director',
      ),
    );
  }

  /// Endorse PGR12-2 Viva Voce submission by Supervisor
  void supervisorEndorsePgr12_2({
    required String applicationId,
    required String supervisorName,
    String remarks = 'Certified candidate readiness for Viva Voce Examination.',
    List<ExaminerNominee>? nominees,
  }) {
    final activeProfile = InstitutionConfig.activeProfile;
    if (!activeProfile.isSupervisor && !activeProfile.isCoSupervisor) {
      throw StateError(
        'Security Violation: Supervisor action requires active Supervisor/Co-Supervisor role, but current activeProfile is ${activeProfile.id}',
      );
    }
    final app = _applications.where((a) => a.id == applicationId).firstOrNull;
    if (app == null) return;
    if (app.actualWordCount == null || app.actualWordCount! <= 0) {
      throw StateError(
        'Cannot endorse PGR12-2: Candidate Actual Word Count is missing or unrecorded.',
      );
    }
    if (app.stage != ApplicationStage.supervisorVerification) {
      return;
    }
    endorseSupervisorReadiness(
      applicationId,
      supervisorName: supervisorName,
      remarks: remarks,
      nominees: nominees,
    );
  }

  /// Supervisor returns application to candidate for revision
  void returnBySupervisor(
    String caseId, {
    required String supervisorName,
    required String reason,
  }) {
    final activeProfile = InstitutionConfig.activeProfile;
    if (!activeProfile.isSupervisor && !activeProfile.isCoSupervisor) {
      throw StateError(
        'Security Violation: Supervisor action requires active Supervisor/Co-Supervisor role, but current activeProfile is ${activeProfile.id}',
      );
    }
    if (_pgr12_1UatCase != null && caseId == Pgr12_1UatFixture.fixtureId) {
      final currentApp = _pgr12_1UatCase!;
      if (!isSupervisorEndorsementAllowed(currentApp.stage)) {
        return;
      }

      final newTimeline = TimelineEvent(
        id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
        timestamp: 'Today, Just Now',
        title: 'Returned by Supervisor for Revision',
        description: 'Returned by $supervisorName. Reason: $reason',
        actor: supervisorName,
        actorRole: 'Main Supervisor',
        stage: ApplicationStage.returnedForAction,
        isKeyMilestone: true,
      );

      _pgr12_1UatCase = currentApp.copyWith(
        stage: ApplicationStage.returnedForAction,
        readiness: ReadinessStatus.blocked,
        waitingWith: WaitingWithParty.candidate,
        blockerReason: reason,
        blockerResponsibleParty: 'Candidate',
        nextAction: 'Candidate revision required: $reason',
        timeline: [...currentApp.timeline, newTimeline],
      );
      notifyListeners();
      return;
    }

    final index = _applications.indexWhere((a) => a.id == caseId);
    if (index == -1) return;

    final currentApp = _applications[index];

    // Business-logic invariant: Locked stages cannot be returned by supervisor.
    if (!isSupervisorEndorsementAllowed(currentApp.stage)) {
      return;
    }

    final newTimeline = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: 'Returned by Supervisor for Revision',
      description: 'Returned by $supervisorName. Reason: $reason',
      actor: supervisorName,
      actorRole: 'Main Supervisor',
      stage: ApplicationStage.returnedForAction,
      isKeyMilestone: true,
    );

    final updatedApp = currentApp.copyWith(
      stage: ApplicationStage.returnedForAction,
      readiness: ReadinessStatus.blocked,
      waitingWith: WaitingWithParty.candidate,
      blockerReason: reason,
      blockerResponsibleParty: 'Candidate',
      nextAction: 'Candidate revision required: $reason',
      timeline: [...currentApp.timeline, newTimeline],
    );

    _triggerAutosave(index, updatedApp);
  }

  // ---------------------------------------------------------------------------
  // Upstream Programme Director Review & Endorsement (Wave 1)
  // ---------------------------------------------------------------------------

  /// Endorse application by Programme Director.
  /// Strictly prevents self-endorsement if the endorser is a Main Supervisor or Co-Supervisor.
  bool endorseByProgrammeDirector(
    String caseId, {
    required String endorserName,
    required String comments,
    String? academicId,
    String? email,
    bool hasConflict = false,
  }) {
    final index = _applications.indexWhere((a) => a.id == caseId);
    if (index == -1) return false;

    final currentApp = _applications[index];

    // Canonical Programme Director Authorization Guard
    final isAuthorized = OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
      programmeQuery: currentApp.programme,
      academicId: academicId,
      academicName: endorserName,
      email: email,
    );
    if (!isAuthorized) {
      return false;
    }

    // Completed-application entry guard: Incomplete upstream applications cannot be decided by PD
    if (!isApplicationEligibleForPdActionCentre(
      currentApp,
      academicName: endorserName,
      academicId: academicId,
      email: email,
    )) {
      return false;
    }

    // Dean-routing guard: Block PD endorsement if case is assigned to Faculty Dean
    if (currentApp.waitingWith == WaitingWithParty.facultyDean) {
      return false;
    }

    // Detect Main Supervisor or Co-Supervisor conflict across active profile and caller details
    final activeProfile = InstitutionConfig.activeProfile;
    final isSupervisorMatch = currentApp.isSupervisorConflict(
      name: endorserName,
      email: activeProfile.email,
      profileId: activeProfile.id,
    ) || currentApp.isSupervisorConflict(
      name: activeProfile.displayName,
      email: activeProfile.email,
      profileId: activeProfile.id,
    );

    // If supervisor match is detected, or application has conflict routing, or voluntary conflict is declared,
    // self-endorsement is prohibited. Leave stage, waiting party, readiness, timeline and persisted state unchanged.
    if (hasConflict || currentApp.hasConflictRouting || isSupervisorMatch) {
      return false;
    }

    // DBA External Assessor Nominee Count Guard: Must have at least 2 valid external nominees
    if (currentApp.applicationType == ApplicationType.pgr12_1ProposalDefence ||
        currentApp.programme.toLowerCase().contains('dba')) {
      final validExternalNominees = currentApp.nominees.where((n) {
        final inst = n.institution.toLowerCase();
        return n.isExternal &&
            !SupervisorAcademicProfile.isOumAlias(inst) &&
            !inst.contains('open university') &&
            !inst.contains('oum') &&
            !inst.contains('internal oum');
      }).toList();
      if (validExternalNominees.length < 2) {
        return false;
      }
    }

    final newTimeline = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: 'Programme Director Endorsement Completed',
      description: 'Endorsed by $endorserName (Programme Director). Comments: $comments',
      actor: endorserName,
      actorRole: 'Programme Director',
      stage: ApplicationStage.oumgcVerification,
      isKeyMilestone: true,
    );

    final updatedOwnership = currentApp.ownership.copyWith(
      team: 'OUMGC Operations',
      primaryOwner: 'Prototype Manager / OUMGC',
      backupOwner: 'Postgraduate Secretariat',
      managerOversight: 'Prototype Manager',
    );

    final updatedApp = currentApp.copyWith(
      stage: ApplicationStage.oumgcVerification,
      readiness: ReadinessStatus.actionRequired,
      waitingWith: WaitingWithParty.oumgc,
      ownership: updatedOwnership,
      nominees: currentApp.nominees,
      hasConflictRouting: false,
      conflictRoutingExplanation: null,
      timeline: [...currentApp.timeline, newTimeline],
      nextAction: 'Complete OUMGC verification and prepare the case for PGC staging',
    );

    // Create one deterministic notification for Prototype Manager
    final mgrNotifId = OrbitNotificationService.generateDeterministicKey(
      applicationId: currentApp.id,
      eventType: 'pd_endorsed_to_oumgc_verification',
      revision: currentApp.resubmissionVersion,
    );
    OrbitNotificationService.instance.addNotification(
      OrbitNotificationItem(
        id: mgrNotifId,
        personaId: 'manager',
        title: 'PGR12-1 Programme Director Endorsed — OUMGC Verification Required',
        message:
            'Candidate Sazrin bin Mohd (CGS-2026-PROP, APP-2026-SAZRIN-PGR12-1) in Doctor of Business Administration (DBA) / Faculty of Business & Management (FBM) has been endorsed by Programme Director Dr. Nusrah binti Samat. Submitting supervisor: Prof. Ahmad Zaidi. Link to OUMGC verification case: applications?tab=verification&app=APP-2026-SAZRIN-PGR12-1.',
        timestamp: DateTime.now(),
        isRead: false,
        destinationRoute: 'applications',
        subTab: 'verification',
        targetEntityId: currentApp.id,
        requiredRole: 'manager',
      ),
    );

    // Notify nominated external assessor Assoc. Prof. Dr. Zabeda Abdul Hamid
    final isSazrinCase = currentApp.candidateId == 'CGS-2026-PROP' ||
        currentApp.id == 'APP-2026-SAZRIN-PGR12-1' ||
        currentApp.candidateName.toLowerCase().contains('sazrin');
    if (isSazrinCase) {
      final zabedaNotifId = OrbitNotificationService.generateDeterministicKey(
        applicationId: currentApp.id,
        eventType: 'assessor_nomination_zabeda',
        revision: currentApp.resubmissionVersion,
      );
      OrbitNotificationService.instance.addNotification(
        OrbitNotificationItem(
          id: zabedaNotifId,
          personaId: 'ACAD-EXT-ZABEDA',
          title: 'External Assessor Nomination Submitted — Pending PGC/MJPAU Approval',
          message:
              'Candidate Sazrin bin Mohd (${currentApp.id}) has nominated Assoc. Prof. Dr. Zabeda Abdul Hamid as nominated external assessor. Current status: Pending PGC/MJPAU Approval.',
          timestamp: DateTime.now(),
          isRead: false,
          destinationRoute: 'assessor_workspace?tab=appointments&app=${currentApp.id}',
          subTab: 'appointments',
          targetEntityId: currentApp.id,
          requiredRole: 'assessor',
        ),
      );
    }

    // Resolve Dr. Nusrah's completed decision notification
    final pdNotifId = OrbitNotificationService.generateDeterministicKey(
      applicationId: currentApp.id,
      eventType: 'supervisor_verification_to_pd_nusrah',
      revision: currentApp.resubmissionVersion,
    );
    OrbitNotificationService.instance.markAsRead('ACAD-NUSRAH-SAMAT', pdNotifId);
    final nusrahList = OrbitNotificationService.instance.getNotifications('ACAD-NUSRAH-SAMAT');
    for (final item in nusrahList) {
      if (item.targetEntityId == currentApp.id ||
          item.targetEntityId == currentApp.candidateId ||
          item.message.contains('Sazrin')) {
        OrbitNotificationService.instance.markAsRead('ACAD-NUSRAH-SAMAT', item.id);
      }
    }

    if (updatedApp.applicationType == ApplicationType.pgr12_1ProposalDefence) {
      _syncPgr12ToGovernanceRepository(
        updatedApp,
        isVerified: false,
        endorserName: endorserName,
        comments: comments,
      );
    }

    _triggerAutosave(index, updatedApp);
    return true;
  }

  /// Return application by Programme Director for amendment
  void returnByProgrammeDirector(
    String caseId, {
    required String endorserName,
    required String reason,
    String? academicId,
    String? email,
    String returnTo = 'Candidate',
  }) {
    final index = _applications.indexWhere((a) => a.id == caseId);
    if (index == -1) return;

    final currentApp = _applications[index];

    // Canonical Programme Director Authorization Guard
    final isAuthorized = OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
      programmeQuery: currentApp.programme,
      academicId: academicId,
      academicName: endorserName,
      email: email,
    );
    if (!isAuthorized) {
      return;
    }

    // Completed-application entry guard
    if (!isApplicationEligibleForPdActionCentre(
      currentApp,
      academicName: endorserName,
      academicId: academicId,
      email: email,
    )) {
      return;
    }

    // Dean-routing guard: Block PD return if case is assigned to Faculty Dean
    if (currentApp.waitingWith == WaitingWithParty.facultyDean) {
      return;
    }

    final newTimeline = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: 'Returned by Programme Director for Clarification',
      description: 'Returned by $endorserName. Reason: $reason',
      actor: endorserName,
      actorRole: 'Programme Director',
      stage: ApplicationStage.returnedForAction,
      isKeyMilestone: true,
    );

    WaitingWithParty waiting = WaitingWithParty.candidate;
    if (returnTo.toLowerCase().contains('supervisor')) {
      waiting = WaitingWithParty.supervisor;
    }

    final updatedApp = currentApp.copyWith(
      stage: ApplicationStage.returnedForAction,
      readiness: ReadinessStatus.blocked,
      waitingWith: waiting,
      blockerReason: reason,
      blockerResponsibleParty: returnTo,
      nextAction: 'Awaiting amendment / clarification from $returnTo',
      timeline: [...currentApp.timeline, newTimeline],
    );

    _triggerAutosave(index, updatedApp);
  }

  /// Reject / Not Endorse by Programme Director
  void rejectByProgrammeDirector(
    String caseId, {
    required String endorserName,
    required String reason,
    String? academicId,
    String? email,
  }) {
    final cleanReason = reason.trim();
    if (cleanReason.isEmpty) {
      throw ArgumentError('A formal reason is required for non-endorsement / rejection.');
    }

    final index = _applications.indexWhere((a) => a.id == caseId);
    if (index == -1) return;

    final currentApp = _applications[index];

    // Canonical Programme Director Authorization Guard
    final isAuthorized = OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
      programmeQuery: currentApp.programme,
      academicId: academicId,
      academicName: endorserName,
      email: email,
    );
    if (!isAuthorized) {
      return;
    }

    // Completed-application entry guard
    if (!isApplicationEligibleForPdActionCentre(
      currentApp,
      academicName: endorserName,
      academicId: academicId,
      email: email,
    )) {
      return;
    }

    // Dean-routing guard: Block PD rejection if case is assigned to Faculty Dean
    if (currentApp.waitingWith == WaitingWithParty.facultyDean) {
      return;
    }

    final isPgr12 = currentApp.applicationType == ApplicationType.pgr12_1ProposalDefence;
    final stage = isPgr12 ? ApplicationStage.returnedForAction : ApplicationStage.rejected;
    final readiness = isPgr12 ? ReadinessStatus.actionRequired : ReadinessStatus.blocked;
    final nextAction = isPgr12 ? 'Reapply for Proposal Defence' : 'Application rejected / not endorsed';

    final newTimeline = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: 'Application Not Endorsed by Programme Director',
      description: 'Decided by $endorserName. Reason: $cleanReason',
      actor: endorserName,
      actorRole: 'Programme Director',
      stage: stage,
      isKeyMilestone: true,
    );

    final updatedApp = currentApp.copyWith(
      stage: stage,
      readiness: readiness,
      waitingWith: WaitingWithParty.candidate,
      blockerReason: cleanReason,
      blockerResponsibleParty: 'Programme Director',
      nextAction: nextAction,
      timeline: [...currentApp.timeline, newTimeline],
    );

    // Resolve Programme Director notification
    OrbitNotificationService.instance.removeNotificationsWhere(
      personaId: 'ACAD-NUSRAH-SAMAT',
      test: (item) => (item.targetEntityId == currentApp.candidateId || item.targetEntityId == caseId) && item.title.contains('PGR12-1'),
    );

    // Notify Candidate with rejection reason
    final notifId = OrbitNotificationService.generateDeterministicKey(
      applicationId: caseId,
      eventType: 'PD_REJECT',
      revision: currentApp.resubmissionVersion,
    );
    OrbitNotificationService.instance.addNotification(
      OrbitNotificationItem(
        id: notifId,
        personaId: currentApp.candidateId,
        title: 'PGR12-1 Returned for Action',
        message: 'Programme Director $endorserName has returned your Proposal Defence application for revision. Reason: $cleanReason',
        timestamp: DateTime.now(),
        isRead: false,
        destinationRoute: 'candidate_portal',
        targetEntityId: currentApp.candidateId,
        requiredRole: 'candidate',
      ),
    );
    if (currentApp.candidateId == 'CGS-2026-PROP') {
      OrbitNotificationService.instance.addNotification(
        OrbitNotificationItem(
          id: '${notifId}_alias',
          personaId: 'candidate_sazrin',
          title: 'PGR12-1 Returned for Action',
          message: 'Programme Director $endorserName has returned your Proposal Defence application for revision. Reason: $cleanReason',
          timestamp: DateTime.now(),
          isRead: false,
          destinationRoute: 'candidate_portal',
          targetEntityId: currentApp.candidateId,
          requiredRole: 'candidate',
        ),
      );
    }

    _triggerAutosave(index, updatedApp);
  }

  /// Authoritative reset of Sazrin bin Mohd's PGR12-1 simulation scenario.
  /// Removes stale PGR12-1 records, reports, notifications, drafts, and caches,
  /// preserving Sazrin's approved PGR01 supervisor appointment, candidate identity,
  /// DBA programme, FBM faculty, title, and Prof. Ahmad Zaidi supervisor.
  void resetSazrinPgr12_1Simulation() {
    const sazrinCandId = 'CGS-2026-PROP';
    const sazrinAppId = 'APP-2026-SAZRIN-PGR12-1';

    // 0. Persist simulation reset sentinel
    ApplicationStorageService.setSazrinSimulationReset(true);

    // 1. Remove all PGR12-1 applications for Sazrin (including revisions / drafts / duplicates)
    _applications.removeWhere((a) =>
        (a.id == sazrinAppId ||
         a.id.startsWith('$sazrinAppId-REV') ||
         a.id.contains('SAZRIN-PGR12-1') ||
         (a.candidateId == sazrinCandId && a.applicationType == ApplicationType.pgr12_1ProposalDefence)));

    // Ensure Sazrin's completed PGR01 is migrated and preserved
    reconcileSazrinPgr01Lifecycle();

    // 2. Clear stale supervisor reports for Sazrin
    _pgr12_1Reports.remove(sazrinAppId);
    _pgr12_1Reports.remove(sazrinCandId);
    _pgr12_1Reports.removeWhere((k, v) => k.contains('SAZRIN') || k.contains(sazrinCandId));

    // 3. Clear candidate draft states & checklists
    _candidateDraftWordCounts.remove(sazrinCandId);
    _candidateDraftWordCounts.remove('${sazrinCandId}_${ApplicationType.pgr12_1ProposalDefence.name}');
    _candidateDraftWordCounts.remove('candidate_sazrin');
    _candidateDraftWordCounts.remove('CAND-SAZRIN-MOHD');
    _candidateProposalChecklists.remove(sazrinCandId);
    _candidateDeclarations.remove(sazrinCandId);
    _candidateDraftDocuments.remove(sazrinCandId);
    _candidateDraftDocuments.remove(sazrinAppId);
    _candidateDraftDocuments.remove('candidate_sazrin');
    _candidateDraftDocuments.remove('CAND-SAZRIN-MOHD');
    _officialPdOutcomes.remove(sazrinCandId);

    // 4. Clear proposal payload repository for Sazrin
    ProposalPayloadRepository.removeProposalForCandidate(sazrinCandId);
    ProposalPayloadRepository.removeScopedProposal(
      applicationId: sazrinAppId,
      candidateId: sazrinCandId,
      documentVersion: 'v1.0',
    );
    ProposalPayloadRepository.removeScopedProposal(
      applicationId: sazrinAppId,
      candidateId: sazrinCandId,
      documentVersion: 'v2.0',
    );
    ProposalPayloadRepository.recordSecurityEvent(ProposalSecurityEvent(
      timestamp: DateTime.now(),
      applicationId: sazrinAppId,
      candidateId: sazrinCandId,
      documentVersion: 'v1.0',
      filename: 'Proposal for PD_Sazrin Bin Mohd.pdf',
      eventType: 'SIMULATION_RESET_ADMINISTRATIVE',
      details: 'PO-authorised controlled reset of Sazrin PGR12-1 simulation executed. Clean candidate submission state established.',
    ));
    AssessorAppointmentService.clearAppointmentsForCandidate(sazrinCandId);

    // Clear governance case if present
    MockGovernanceRepository.deleteCase(sazrinAppId);
    MockGovernanceRepository.clearMemoryCache();

    // 5. Clear stale notifications across all personas for Sazrin PGR12-1
    final notifService = OrbitNotificationService.instance;
    final personasToClean = [
      sazrinCandId,
      'candidate_sazrin',
      'CAND-SAZRIN-MOHD',
      'ACAD-AHMAD-ZAIDI',
      'supervisor_ahmad_zaidi',
      'ahmad_zaidi',
      'ACAD-NUSRAH-SAMAT',
      'nusrah_samat',
      'manager',
      'prototype_manager',
      'user_prototype_manager',
      'oumgc_officer',
    ];
    for (final pId in personasToClean) {
      notifService.removeNotificationsWhere(
        personaId: pId,
        test: (item) =>
            item.targetEntityId == sazrinCandId ||
            item.targetEntityId == sazrinAppId ||
            item.message.toLowerCase().contains('sazrin') ||
            (item.title.contains('PGR12-1') && item.message.toLowerCase().contains('sazrin')),
      );
    }

    // 6. Reset simulation stage in ProposalDefenceReportRepository
    ProposalDefenceReportRepository.instance.resetToInitialState();

    // 7. Reset selectedCase if Sazrin's PGR12-1 was selected
    if (_selectedCase?.id == sazrinAppId ||
        (_selectedCase?.candidateId == sazrinCandId && _selectedCase?.applicationType == ApplicationType.pgr12_1ProposalDefence)) {
      _selectedCase = null;
    }

    // 8. Persist authoritative state to storage
    ApplicationStorageService.saveApplications(_applications);

    notifyListeners();
  }

  void resetAhmadRazakPgr12_1Simulation() {
    const ahmadCandId = 'CGS-2023-8819';
    ApplicationStorageService.setAhmadRazakSimulationReset(true);
    _candidateDraftWordCounts.remove('${ahmadCandId}_${ApplicationType.pgr12_1ProposalDefence.name}');
    _candidateProposalChecklists.remove(ahmadCandId);
    _candidateDeclarations.remove(ahmadCandId);
    _candidateDraftDocuments.remove(ahmadCandId);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Role-Aware Upstream Queries (Wave 1)
  // ---------------------------------------------------------------------------

  /// Get application by ID
  ApplicationCase? getApplicationById(String id) {
    return _applications.where((a) => a.id == id).firstOrNull;
  }

  /// Update an application in-place
  void updateApplication(ApplicationCase updatedApp) {
    final index = _applications.indexWhere((a) => a.id == updatedApp.id);
    if (index != -1) {
      _applications[index] = updatedApp;
      ApplicationStorageService.saveApplications(_applications);
      notifyListeners();
    }
  }

  /// Get applications for a specific candidate
  List<ApplicationCase> getApplicationsForCandidate(String candidateId) {
    final isSazrin = candidateId == 'CGS-2026-PROP' ||
        candidateId == 'candidate_sazrin' ||
        candidateId == 'CAND-SAZRIN-MOHD';
    return _applications
        .where((a) =>
            a.candidateId == candidateId ||
            (isSazrin && (a.candidateId == 'CGS-2026-PROP' || a.id == 'APP-2026-SAZRIN-PGR12-1')))
        .toList();
  }

  /// Get applications where a specific supervisor is assigned (Main or Co)
  List<ApplicationCase> getApplicationsForSupervisor(String supervisorName) {
    final query = supervisorName.toLowerCase();
    return _applications.where((a) {
      return a.supervisors.any((s) => s.name.toLowerCase().contains(query)) ||
          a.previousSupervisors.any((s) => s.name.toLowerCase().contains(query));
    }).toList();
  }

  /// Get pending supervisor action items for a supervisor
  List<ApplicationCase> getPendingSupervisorActions(String supervisorName) {
    final query = supervisorName.toLowerCase();
    final superviseeIds = getDynamicSupervisees(supervisorName).map((s) => s.candidateId).toSet();
    return _applications.where((a) {
      if (!a.isActive || a.isHistorical || a.isCompleted || a.queueVisibility == 'archived') {
        return false;
      }
      final isAssigned = a.supervisors.any((s) => s.name.toLowerCase().contains(query)) ||
          a.previousSupervisors.any((s) => s.name.toLowerCase().contains(query)) ||
          superviseeIds.contains(a.candidateId);
      final isSupervisorStage = (a.stage == ApplicationStage.supervisorVerification ||
          a.waitingWith == WaitingWithParty.supervisor);

      if (a.applicationType == ApplicationType.pgr12_2VivaVoce) {
        if (a.actualWordCount == null || a.actualWordCount! <= 0) {
          return false;
        }
      }

      return isAssigned && isSupervisorStage;
    }).toList();
  }

  /// Get pending PGR12-1 Proposal Defence Endorsement queue for a supervisor.
  /// Strictly scoped to:
  /// - Authenticated supervisor assignment
  /// - Doctoral scope
  /// - Proposal Development / Proposal Stage
  List<ApplicationCase> getPdEndorsementQueueForSupervisor(String supervisorName) {
    final query = supervisorName.toLowerCase();
    final resolvedAcademicId = OrganisationalAssignmentResolver.resolveAcademicId(
      name: supervisorName,
      academicId: supervisorName,
    );
    final supervisees = getDynamicSupervisees(supervisorName);
    final validSuperviseeIds = supervisees
        .where((s) => s.currentStage.toLowerCase().contains('proposal') && !s.currentStage.toLowerCase().contains('correction'))
        .map((s) => s.candidateId)
        .toSet();

    final queue = _applications.where((a) {
      if (!a.isActive || a.isHistorical || a.isCompleted || a.queueVisibility == 'archived') {
        return false;
      }
      final isSupervisee = validSuperviseeIds.contains(a.candidateId);
      final isAssigned = a.supervisors.any((s) =>
              s.name.toLowerCase().contains(query) ||
              (resolvedAcademicId != null &&
                  (s.canonicalAcademicId?.toLowerCase() == resolvedAcademicId.toLowerCase() ||
                      (resolvedAcademicId == 'ACAD-AHMAD-ZAIDI' &&
                          (s.name.toLowerCase().contains('zaidi') ||
                              s.canonicalAcademicId == 'supervisor_ahmad_zaidi'))))) ||
          a.previousSupervisors.any((s) => s.name.toLowerCase().contains(query));
      final isDoctoral = ProgrammeLevelHelper.resolve(a.programme) == ProgrammeLevel.doctoral;
      final isPgr12_1 = a.applicationType == ApplicationType.pgr12_1ProposalDefence;
      final isSubmitted = a.stage != ApplicationStage.draft;

      return isSupervisee && isAssigned && isDoctoral && isPgr12_1 && isSubmitted;
    }).toList();

    if (_isPgr12_1UatModeEnabled && _showUatControls && _pgr12_1UatCase != null) {
      if (supervisorName.toLowerCase().contains('hamzah')) {
        queue.add(_pgr12_1UatCase!);
      }
    }

    return queue;
  }

  /// Get pending PGR12-2 Viva Voce Readiness Endorsement queue for a supervisor.
  /// Strictly scoped to:
  /// - Authenticated supervisor assignment
  /// - Doctoral scope
  /// - Thesis Examination / Viva Voce Readiness Stage (Pre-Viva only)
  /// - STRICTLY excludes candidates already in Post-Viva correction (e.g. Kavitha)
  List<ApplicationCase> getVivaEndorsementQueueForSupervisor(String supervisorName) {
    final query = supervisorName.toLowerCase();
    final supervisees = getDynamicSupervisees(supervisorName);
    final validSuperviseeIds = supervisees
        .where((s) => !s.currentStage.toLowerCase().contains('post-viva') && !s.currentStage.toLowerCase().contains('correction'))
        .map((s) => s.candidateId)
        .toSet();

    return _applications.where((a) {
      if (!a.isActive || a.isHistorical || a.isCompleted || a.queueVisibility == 'archived') {
        return false;
      }
      final isSupervisee = validSuperviseeIds.contains(a.candidateId);
      final isAssigned = a.supervisors.any((s) => s.name.toLowerCase().contains(query)) ||
          a.previousSupervisors.any((s) => s.name.toLowerCase().contains(query));
      final isDoctoral = ProgrammeLevelHelper.resolve(a.programme) == ProgrammeLevel.doctoral;
      final isPgr12_2 = a.applicationType == ApplicationType.pgr12_2VivaVoce;
      final isSupervisorStage = a.stage == ApplicationStage.supervisorVerification ||
          a.waitingWith == WaitingWithParty.supervisor;
      final hasValidWordCount = a.actualWordCount != null && a.actualWordCount! > 0;

      return isSupervisee && isAssigned && isDoctoral && isPgr12_2 && isSupervisorStage && hasValidWordCount;
    }).toList();
  }

  /// Evaluates whether an application has fulfilled all upstream prerequisites
  /// for entry into the Programme Director Action Centre.
  ///
  /// Historical downstream cases (oumgcVerification, readyForPgc, submittedToPgc, approved)
  /// are preserved as completed review history.
  ///
  /// Upstream applications entering or in PD review must meet type-specific completion:
  /// - PGR01 / PGR02: Candidate submission completed (submittedDate present, not draft).
  /// - PGR12-1: Candidate submission completed AND supervisor's PGR12-1 report submitted
  ///   for this exact application and current cycle version.
  /// - PGR12-2: Candidate submission completed, candidate actual word count recorded and valid,
  ///   AND supervisor's PGR12-2 recommendation submitted for this exact application and current cycle version.
  bool isApplicationEligibleForPdActionCentre(
    ApplicationCase app, {
    List<String>? pdAssignedProgrammes,
    String? academicId,
    String? academicName,
    String? email,
  }) {
    // 1. If academic identity is provided, verify actual canonical authorization
    if (academicId != null || academicName != null || email != null) {
      final isAuth = OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
        programmeQuery: app.programme,
        academicId: academicId,
        academicName: academicName,
        email: email,
      );
      if (!isAuth) return false;
    }

    // 2. Preserve legitimate completed review history and downstream audit records
    if (app.stage == ApplicationStage.oumgcVerification ||
        app.stage == ApplicationStage.readyForPgc ||
        app.stage == ApplicationStage.submittedToPgc ||
        app.stage == ApplicationStage.approved) {
      if (app.isHistorical || app.isCompleted || app.queueVisibility == 'archived') {
        return false;
      }
      return true;
    }

    // 3. PGR12-1 Proposal Defence requires valid candidate actual word count (>= 30,000 words compulsory; reference range: 30,000–35,000 words)
    if (app.applicationType == ApplicationType.pgr12_1ProposalDefence) {
      final actualWords = app.actualWordCount ??
          _pgr12_1Reports[app.id]?.candidateActualWordCount;
      if (!isValidPgr12WordCount(actualWords)) {
        return false;
      }
    }

    // 4. Lee Mei Ling's missing supervisor report must prevent PD-review entry
    if (app.id == 'APP-2026-0109') {
      final report = _pgr12_1Reports[app.id];
      if (report == null || report.isDraft || report.submittedAt == null) {
        return false;
      }
      return report.resubmissionVersion == app.resubmissionVersion;
    }

    // 4. Applications currently waiting for supervisor report are incomplete upstream
    if (app.waitingWith == WaitingWithParty.supervisor) {
      if (app.applicationType == ApplicationType.pgr12_1ProposalDefence) {
        final report = _pgr12_1Reports[app.id];
        if (report == null || report.isDraft || report.submittedAt == null) {
          return false;
        }
        return report.resubmissionVersion == app.resubmissionVersion;
      } else if (app.applicationType == ApplicationType.pgr12_2VivaVoce) {
        final report = _pgr12_2Reports[app.id];
        if (report == null || report.isDraft || report.submittedAt == null) {
          return false;
        }
        return report.resubmissionVersion == app.resubmissionVersion;
      }
    }

    return true;
  }

  /// Get applications for a Programme Director based on assigned programmes and completed-application entry
  List<ApplicationCase> getApplicationsForProgrammeDirector(
    List<String> assignedProgrammes, {
    String? academicName,
    String? academicId,
    String? email,
  }) {
    if (assignedProgrammes.isEmpty) return const [];
    final effectiveName = academicName ?? (InstitutionConfig.activeProfile.isProgrammeDirector ? InstitutionConfig.activeProfile.displayName : null);
    final effectiveId = academicId ?? (InstitutionConfig.activeProfile.isProgrammeDirector ? (InstitutionConfig.activeProfile.academicId ?? InstitutionConfig.activeProfile.id) : null);
    final effectiveEmail = email ?? (InstitutionConfig.activeProfile.isProgrammeDirector ? InstitutionConfig.activeProfile.email : null);

    return _applications.where((a) {
      if (!a.isActive || a.isHistorical || a.isCompleted || a.queueVisibility == 'archived') {
        return false;
      }
      if (effectiveName != null || effectiveId != null || effectiveEmail != null) {
        final isAuth = OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: a.programme,
          academicId: effectiveId,
          academicName: effectiveName,
          email: effectiveEmail,
        );
        if (!isAuth) return false;
      } else {
        if (assignedProgrammes.isEmpty) return false;
        final matchesProg = assignedProgrammes.any((prog) {
          final pLower = prog.toLowerCase();
          final aLower = a.programme.toLowerCase();
          return aLower.contains(pLower) || pLower.contains(aLower);
        });
        if (!matchesProg) return false;
      }
      return isApplicationEligibleForPdActionCentre(
        a,
        pdAssignedProgrammes: assignedProgrammes,
        academicId: effectiveId,
        academicName: effectiveName,
        email: effectiveEmail,
      );
    }).toList();
  }

  /// Get pending PD review queue items
  List<ApplicationCase> getPendingPdActions(
    List<String> assignedProgrammes, {
    String? academicName,
    String? academicId,
    String? email,
  }) {
    if (assignedProgrammes.isEmpty) return const [];
    final effectiveName = academicName ?? (InstitutionConfig.activeProfile.isProgrammeDirector ? InstitutionConfig.activeProfile.displayName : null);
    final effectiveId = academicId ?? (InstitutionConfig.activeProfile.isProgrammeDirector ? (InstitutionConfig.activeProfile.academicId ?? InstitutionConfig.activeProfile.id) : null);
    final effectiveEmail = email ?? (InstitutionConfig.activeProfile.isProgrammeDirector ? InstitutionConfig.activeProfile.email : null);

    return _applications.where((a) {
      if (!a.isActive || a.isHistorical || a.isCompleted || a.queueVisibility == 'archived') {
        return false;
      }
      if (effectiveName != null || effectiveId != null || effectiveEmail != null) {
        final isAuth = OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: a.programme,
          academicId: effectiveId,
          academicName: effectiveName,
          email: effectiveEmail,
        );
        if (!isAuth) return false;
      } else {
        if (assignedProgrammes.isEmpty) return false;
        final matchesProg = assignedProgrammes.any((prog) {
          final pLower = prog.toLowerCase();
          final aLower = a.programme.toLowerCase();
          return aLower.contains(pLower) || pLower.contains(aLower);
        });
        if (!matchesProg) return false;
      }
      if (!isApplicationEligibleForPdActionCentre(
        a,
        pdAssignedProgrammes: assignedProgrammes,
        academicId: effectiveId,
        academicName: effectiveName,
        email: effectiveEmail,
      )) {
        return false;
      }
      return a.waitingWith != WaitingWithParty.facultyDean &&
          (a.stage == ApplicationStage.facultyReview ||
              a.waitingWith == WaitingWithParty.programmeDirector);
    }).toList();
  }

  // ===========================================================================
  // WAVE 2: SUPERVISOR CORE, PROGRESS VERIFICATION, MEETINGS & CORRECTIONS
  // ===========================================================================

  final Map<String, List<SupervisionMeeting>> _meetingsMap = {
    'CGS-2023-8819': [
      SupervisionMeeting(
        id: 'MEET-2026-001',
        candidateId: 'CGS-2023-8819',
        candidateName: 'Ahmad Razak Bin Ismail',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        title: 'Chapter 2 Conceptual Model & Indicator Validation',
        agenda: '1. Review sampling frame\n2. Discuss structural equation modeling indicators\n3. Set Draft v3 deadline',
        scheduledDate: DateTime(2026, 9, 25, 10, 0),
        status: 'Scheduled',
        isOnline: true,
      ),
    ],
    'CAND-8821': [
      SupervisionMeeting(
        id: 'MEET-2026-002',
        candidateId: 'CAND-8821',
        candidateName: 'Chong Mei Ling',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        title: 'PGR11-3 Proposal Correction Verification Review',
        agenda: 'Review amended proposal chapters 1-3 based on panel recommendations.',
        scheduledDate: DateTime(2026, 9, 22, 14, 30),
        status: 'Scheduled',
        isOnline: true,
      ),
    ],
  };

  final Map<String, ProgressVerificationRecord> _progressVerifications = {
    'CGS-2023-8819': ProgressVerificationRecord(
      candidateId: 'CGS-2023-8819',
      semester: 'Semester 3',
      chapter1CandidatePercent: 85,
      chapter2CandidatePercent: 70,
      chapter3CandidatePercent: 60,
      formattingCandidatePercent: 40,
      chapter1SupervisorPercent: 85,
      chapter2SupervisorPercent: 65,
      chapter3SupervisorPercent: 50,
      formattingSupervisorPercent: 40,
      candidateNote: 'Draft v3 uploaded. Completed Chapter 1 & 2 revisions.',
      verificationStatus: ProgressVerificationStatus.verified,
      supervisorComment: 'Solid progress across literature review. Methodological indicators require minor refinement.',
      verifiedBy: 'Prof. Dr. Hamzah Ibrahim',
      verifiedAt: DateTime(2026, 9, 14),
    ),
  };

  final Map<String, CorrectionProgressRecord> _correctionProgressMap = {
    'CAND-8821': CorrectionProgressRecord(
      candidateId: 'CAND-8821',
      correctionType: CorrectionStageType.proposalDefenceMinor,
      outcomeRecordedDate: DateTime(2026, 8, 15),
      submissionDeadline: DateTime(2026, 11, 15),
      correctionReportTitle: 'PGR11-3 Proposal Defence Amendment Report',
      completionPercentage: 75.0,
      isAmendedProposalUploaded: true,
      isReviewerEndorsed: true,
      isSupervisorVerified: false,
      panelRemarks: 'Refine sampling methodology in Chapter 3 and update theoretical literature in Chapter 2.',
      supervisorComments: 'Amended draft received and verified; awaiting final reviewer sign-off.',
      lastUpdated: DateTime(2026, 9, 16),
    ),
    'CGS-2022-9011': CorrectionProgressRecord(
      candidateId: 'CGS-2022-9011',
      correctionType: CorrectionStageType.vivaVoceMinor,
      outcomeRecordedDate: DateTime(2026, 7, 20),
      submissionDeadline: DateTime(2026, 10, 20),
      correctionReportTitle: 'PGR09-2 Viva Voce Post-Examination Thesis Amendments',
      completionPercentage: 85.0,
      isAmendedProposalUploaded: true,
      isReviewerEndorsed: true,
      isSupervisorVerified: true,
      panelRemarks: 'Incorporate external examiner recommendations regarding discussion in Chapter 5.',
      supervisorComments: 'Final thesis revisions verified according to Senate guidelines.',
      lastUpdated: DateTime(2026, 9, 18),
    ),
  };

  /// Derives dynamic supervisees for a supervisor from authoritative applications & active relationships
  List<DynamicSuperviseeRecord> getDynamicSupervisees(String supervisorName) {
    final clean = supervisorName.trim();
    final resolvedAcademicId = OrganisationalAssignmentResolver.resolveAcademicId(
      name: clean,
      academicId: clean,
    );

    // Unknown or ambiguous identity cannot receive supervisee records
    if (resolvedAcademicId == null) {
      return [];
    }

    final activeAppointments = SupervisionResolver.getAllActiveAppointmentsForSupervisor(resolvedAcademicId);
    final activeCandidateIds = activeAppointments.map((a) => a.candidateId).toSet();

    // For academics covered by canonical appointment source, empty appointments = exactly zero supervisees
    if (SupervisionResolver.isCoveredByCanonicalSource(resolvedAcademicId) && activeAppointments.isEmpty) {
      return [];
    }

    final isHamzah = resolvedAcademicId.toUpperCase() == AcademicRegistry.profHamzah.academicId.toUpperCase();
    final isNoraini = resolvedAcademicId.toUpperCase() == 'ACAD-NORAINI';

    final List<DynamicSuperviseeRecord> results = [];

    // 1. Ahmad Razak (Active Proposal Stage)
    if (isNoraini || activeCandidateIds.contains('CAND-AHMAD-RAZAK')) {
      final appPgr12 = _applications.where((a) => a.candidateId == 'CGS-2023-8819' && a.applicationType == ApplicationType.pgr12_1ProposalDefence).firstOrNull;
      results.add(
        DynamicSuperviseeRecord(
          name: 'Ahmad Razak Bin Ismail',
          candidateId: 'CGS-2023-8819',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education',
          intake: 'May 2023 (Sem 3)',
          researchTitle: 'Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms',
          currentStage: 'Proposal Stage',
          relationshipStatus: appPgr12 != null && appPgr12.stage == ApplicationStage.supervisorVerification
              ? SupervisionRelationshipStatus.pendingAction
              : SupervisionRelationshipStatus.active,
          isMainSupervisor: isHamzah,
          supervisors: [
            const AcademicSupervisor(
              name: 'Prof. Dr. Hamzah Ibrahim',
              role: 'Main Supervisor',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'hamzah.ibrahim@oum.edu.my',
              qualification: 'PhD in Educational Leadership',
              mainSupervisionCount: 4,
              coSupervisionCount: 1,
            ),
            const AcademicSupervisor(
              name: 'Assoc. Prof. Dr. Noraini Ahmad',
              role: 'Co-Supervisor',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'noraini.ahmad@oum.edu.my',
              qualification: 'PhD in Curriculum & Instruction',
              mainSupervisionCount: 2,
              coSupervisionCount: 3,
            ),
          ],
          activeApplicationId: appPgr12?.id ?? 'APP-2026-0101',
          activeApplicationType: appPgr12?.applicationType ?? ApplicationType.pgr12_1ProposalDefence,
          pendingActionDescription: 'Proposal Defence Endorsement (PGR12-1)',
          latestProgressPercent: 65.0,
          latestProgressStatus: 'Supervisor Verified',
          upcomingMeeting: _meetingsMap['CGS-2023-8819']?.firstOrNull,
          outstandingGovernanceGate: 'Proposal Defence Endorsement & Assessor Nomination',
        ),
      );
    }

    // 2. Chong Mei Ling (Proposal Defence Correction Persona — PO Supervisee for David Wong)
    if (activeCandidateIds.contains('CAND-CHONG-MEI-LING')) {
      final corr = _correctionProgressMap['CAND-8821'];
      results.add(
        DynamicSuperviseeRecord(
          name: 'Chong Mei Ling',
          candidateId: 'CAND-8821',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education',
          intake: 'Sept 2022 (Sem 5)',
          researchTitle: 'Gamified Assessment Models in Malaysian Secondary Science Classrooms',
          currentStage: 'Post-Proposal Defence Correction',
          relationshipStatus: SupervisionRelationshipStatus.inCorrection,
          isMainSupervisor: true,
          supervisors: const [
            AcademicSupervisor(
              name: 'Prof. Dr. Hamzah Ibrahim',
              role: 'Main Supervisor',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'hamzah.ibrahim@oum.edu.my',
              qualification: 'PhD in Educational Leadership',
              mainSupervisionCount: 4,
              coSupervisionCount: 1,
            ),
          ],
          activeApplicationId: 'APP-CORR-01',
          activeApplicationType: ApplicationType.pgr12_1ProposalDefence,
          pendingActionDescription: 'PGR11-3 Proposal Correction Verification',
          latestProgressPercent: corr?.completionPercentage ?? 75.0,
          latestProgressStatus: 'In Correction',
          upcomingMeeting: _meetingsMap['CAND-8821']?.firstOrNull,
          correctionProgress: corr,
          outstandingGovernanceGate: 'Internal Reviewer PGR11-3 Endorsement',
        ),
      );
    }

    // 3. Kavitha a/p Rajan (Viva Voce Correction Persona)
    if (activeCandidateIds.contains('CAND-KAVITHA-RAJAN')) {
      final corr = _correctionProgressMap['CGS-2022-9011'];
      results.add(
        DynamicSuperviseeRecord(
          name: 'Kavitha a/p Rajan',
          candidateId: 'CGS-2022-9011',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education',
          intake: 'Jan 2022 (Sem 10)',
          researchTitle: 'Mobile Learning and Inquiry Pedagogies in STEM Distance Education',
          currentStage: 'Post-Viva Voce Correction',
          relationshipStatus: SupervisionRelationshipStatus.inCorrection,
          isMainSupervisor: isHamzah,
          supervisors: const [
            AcademicSupervisor(
              name: 'Prof. Dr. Hamzah Ibrahim',
              role: 'Main Supervisor',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'hamzah.ibrahim@oum.edu.my',
              qualification: 'PhD in Educational Leadership',
              mainSupervisionCount: 4,
              coSupervisionCount: 1,
            ),
          ],
          activeApplicationId: 'APP-CORR-02',
          activeApplicationType: ApplicationType.pgr12_2VivaVoce,
          pendingActionDescription: 'PGR09-2 Post-Viva Thesis Amendments Verification',
          latestProgressPercent: corr?.completionPercentage ?? 85.0,
          latestProgressStatus: 'In Correction',
          correctionProgress: corr,
          outstandingGovernanceGate: 'Senate Final Degree Award Clearance',
        ),
      );
    }

    // 4. Siti Hajar binti Osman (Thesis Examination & Viva Voce Stage)
    if (isNoraini || activeCandidateIds.contains('CAND-SITI-HAJAR-OSMAN')) {
      results.add(
        DynamicSuperviseeRecord(
          name: 'Siti Hajar binti Osman',
          candidateId: 'CGS-2022-7712',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education',
          intake: 'September 2022 (Sem 6)',
          researchTitle: 'AI-Driven Adaptive Learning in Malaysian Higher Education',
          currentStage: 'Thesis Examination & Viva Voce (PGR12-2)',
          relationshipStatus: SupervisionRelationshipStatus.active,
          isMainSupervisor: isHamzah,
          supervisors: [
            const AcademicSupervisor(
              name: 'Prof. Dr. Hamzah Ibrahim',
              role: 'Main Supervisor',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'hamzah.ibrahim@oum.edu.my',
              qualification: 'PhD in Educational Leadership',
              mainSupervisionCount: 4,
              coSupervisionCount: 1,
            ),
            const AcademicSupervisor(
              name: 'Assoc. Prof. Dr. Noraini Ahmad',
              role: 'Co-Supervisor',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'noraini.ahmad@oum.edu.my',
              qualification: 'PhD in Curriculum & Instruction',
              mainSupervisionCount: 2,
              coSupervisionCount: 3,
            ),
          ],
          activeApplicationId: 'APP-2026-0201',
          activeApplicationType: ApplicationType.pgr12_2VivaVoce,
          pendingActionDescription: 'PGR12-2 Viva Voce Readiness Endorsement',
          latestProgressPercent: 90.0,
          latestProgressStatus: 'Supervisor Verified',
          outstandingGovernanceGate: 'Thesis Examination & Viva Voce Defence',
        ),
      );
    }

    // Sazrin bin Mohd (Supervisee for Prof. Dr. Ahmad Zaidi)
    if (activeCandidateIds.contains('CGS-2026-PROP') ||
        activeCandidateIds.contains('CAND-SAZRIN-MOHD') ||
        resolvedAcademicId.toUpperCase() == 'ACAD-AHMAD-ZAIDI') {
      final appPgr12 = _applications
          .where((a) =>
              (a.candidateId == 'CGS-2026-PROP' || a.candidateId == 'CAND-SAZRIN-MOHD') &&
              a.applicationType == ApplicationType.pgr12_1ProposalDefence)
          .firstOrNull;
      final hasPgr12 = appPgr12 != null;
      results.add(
        DynamicSuperviseeRecord(
          name: 'Sazrin bin Mohd',
          candidateId: 'CGS-2026-PROP',
          programme: 'Doctor of Business Administration (DBA)',
          faculty: 'Faculty of Business and Management',
          intake: 'January 2026 (Sem 2)',
          researchTitle:
              'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
          currentStage: hasPgr12 ? 'Proposal Defence Stage' : 'Proposal Development Stage',
          relationshipStatus: hasPgr12 ? SupervisionRelationshipStatus.pendingAction : SupervisionRelationshipStatus.active,
          isMainSupervisor: true,
          supervisors: const [
            AcademicSupervisor(
              name: 'Prof. Dr. Ahmad Zaidi',
              role: 'Main Supervisor',
              affiliation: 'Internal OUM Academic',
              institutionName: 'Open University Malaysia',
              email: 'ahmad_zaidi@oum.edu.my',
              qualification: 'PhD in Human Resource Management',
              mainSupervisionCount: 1,
              coSupervisionCount: 0,
            ),
          ],
          activeApplicationId: appPgr12?.id,
          activeApplicationType: appPgr12?.applicationType,
          pendingActionDescription: hasPgr12
              ? 'Proposal Defence Readiness & Assessor Nomination (PGR12-1)'
              : null,
          latestProgressPercent: hasPgr12 ? 100.0 : 65.0,
          latestProgressStatus: hasPgr12 ? 'Supervisor Verified' : 'In Progress',
          outstandingGovernanceGate: hasPgr12
              ? 'Proposal Defence Endorsement & Assessor Nomination'
              : 'Research Proposal Preparation',
        ),
      );
    }

    // Siti Sarah binti Wan (CAND-8823 — PGR02 Change of Supervisor: Ismail bin Zakaria -> Siti Rahmah)
    if (activeCandidateIds.contains('CAND-8823')) {
      final acceptedOffer = SupervisionHandoffExecutionService.instance
          .getAcceptedOfferForCandidate('CAND-8823');
      final activeSupName = acceptedOffer?.incomingSupervisorName ??
          'Prof. Dr. Ismail bin Zakaria';
      final activeSupEmail = acceptedOffer?.incomingSupervisorEmail ??
          'ismail.zakaria@oum.edu.my';
      results.add(
        DynamicSuperviseeRecord(
          name: 'Siti Sarah binti Wan',
          candidateId: 'CAND-8823',
          programme: 'Doctor of Philosophy (Business Administration)',
          faculty: 'Faculty of Business and Management',
          intake: 'January 2024 (Sem 5)',
          researchTitle:
              'Fintech Adoption in Micro-Enterprises Across ASEAN Markets',
          currentStage: 'Proposal Development Stage',
          relationshipStatus: SupervisionRelationshipStatus.active,
          isMainSupervisor: true,
          supervisors: [
            AcademicSupervisor(
              name: activeSupName,
              role: 'Main Supervisor',
              affiliation: 'Internal OUM Academic',
              institutionName: 'Open University Malaysia',
              email: activeSupEmail,
              qualification: 'DBA / PhD in Business Administration',
              mainSupervisionCount: 2,
              coSupervisionCount: 1,
            ),
          ],
          latestProgressPercent: 65.0,
          latestProgressStatus: acceptedOffer != null
              ? 'Handover Active — Prior Progress Transferred'
              : 'In Progress',
          outstandingGovernanceGate:
              'Proposal Defence Preparation (PGR12-1)',
        ),
      );
    }

    // Dynamic Check for any other accepted post-MJPAU PGR01/PGR02 supervision handovers
    for (final offer in SupervisionHandoffExecutionService.instance.acceptedOffers) {
      if (offer.incomingAcademicId.toUpperCase() ==
              resolvedAcademicId.toUpperCase() &&
          !results.any((r) => r.candidateId == offer.candidateId)) {
        final isCo = offer.incomingSupervisorRole.toLowerCase().contains('co-');
        results.add(
          DynamicSuperviseeRecord(
            name: offer.candidateName,
            candidateId: offer.candidateId,
            programme: offer.programme,
            faculty: offer.faculty,
            intake: 'January 2025 (Active)',
            researchTitle: offer.researchTitle,
            currentStage: 'Proposal Development Stage',
            relationshipStatus: SupervisionRelationshipStatus.active,
            isMainSupervisor: !isCo,
            supervisors: [
              AcademicSupervisor(
                name: offer.incomingSupervisorName,
                role: offer.incomingSupervisorRole,
                affiliation: 'Internal OUM Academic',
                institutionName: offer.incomingSupervisorInstitution,
                email: offer.incomingSupervisorEmail,
                qualification: 'Doctoral Faculty',
                mainSupervisionCount: 2,
                coSupervisionCount: 1,
              ),
            ],
            latestProgressPercent:
                offer.isChangeOfSupervisor ? 65.0 : 20.0,
            latestProgressStatus: offer.isChangeOfSupervisor
                ? 'Handover Active — Prior Progress Transferred'
                : 'Active Supervision',
            outstandingGovernanceGate: 'Research Proposal Development',
          ),
        );
      }
    }

    // 4. Dynamic Check for In-Flight PGR01 Nominations (e.g. Nur Aisyah proposing Hamzah)
    final pgr01Apps = _applications.where((a) =>
        a.applicationType == ApplicationType.pgr01Nomination &&
        a.supervisors.any((s) =>
            OrganisationalAssignmentResolver.resolveAcademicId(name: s.name)?.toUpperCase() ==
            resolvedAcademicId.toUpperCase()));

    for (final app in pgr01Apps) {
      if (!results.any((r) => r.candidateId == app.candidateId)) {
        final isApproved = app.stage == ApplicationStage.approved;
        final hasSupervisorAccepted = app.timeline.any((t) => t.title.contains('Supervisor Accepted'));

        results.add(
          DynamicSuperviseeRecord(
            name: app.candidateName,
            candidateId: app.candidateId,
            programme: app.programme,
            faculty: app.faculty,
            intake: 'September 2024 (Sem 1)',
            researchTitle: app.titleControl.approvedTitle,
            currentStage: isApproved ? 'Proposal Development Stage' : 'Supervisor Nomination / Pre-Research Stage',
            relationshipStatus: (isApproved || hasSupervisorAccepted)
                ? SupervisionRelationshipStatus.active
                : SupervisionRelationshipStatus.pendingAction,
            isMainSupervisor: true,
            supervisors: app.supervisors,
            activeApplicationId: app.id,
            activeApplicationType: ApplicationType.pgr01Nomination,
            pendingActionDescription: !hasSupervisorAccepted
                ? 'Accept / Endorse Proposed Nomination (PGR01)'
                : 'Nomination in Governance Review',
            latestProgressPercent: 0.0,
            latestProgressStatus: 'Pre-Research',
            outstandingGovernanceGate: 'Postgraduate Committee (PGC) Formal Appointment',
          ),
        );
      }
    }

    return results
        .where((r) => ProgrammeLevelHelper.resolve(r.programme) == ProgrammeLevel.doctoral)
        .toList();
  }

  // ---------------------------------------------------------------------------
  // PGR01 End-to-End Submission & Governance Lifecycle
  // ---------------------------------------------------------------------------

  /// Supervisor Accepts proposed PGR01 Nomination -> Advances to Programme Director
  void supervisorAcceptPgr01({
    required String applicationId,
    required String supervisorName,
    String comments = 'Nomination accepted by proposed supervisor.',
  }) {
    final index = _applications.indexWhere((a) => a.id == applicationId);
    if (index == -1) return;

    final currentApp = _applications[index];
    final newTimeline = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: 'Proposed Supervisor Accepted Nomination',
      description: 'Accepted by $supervisorName. Remarks: $comments',
      actor: supervisorName,
      actorRole: 'Proposed Main Supervisor',
      stage: ApplicationStage.supervisorVerification,
      isKeyMilestone: true,
    );

    final updatedApp = currentApp.copyWith(
      stage: ApplicationStage.facultyReview,
      readiness: ReadinessStatus.pendingFaculty,
      waitingWith: WaitingWithParty.programmeDirector,
      nextAction: 'Awaiting Programme Director endorsement for ${currentApp.faculty}',
      timeline: [...currentApp.timeline, newTimeline],
    );

    _triggerAutosave(index, updatedApp);
  }

  /// Supervisor Declines proposed PGR01 Nomination
  void supervisorDeclinePgr01({
    required String applicationId,
    required String supervisorName,
    String? declineReason,
    String? reason,
  }) {
    final index = _applications.indexWhere((a) => a.id == applicationId);
    if (index == -1) return;

    final effectiveReason = declineReason ?? reason ?? 'Workload and academic constraints.';

    final currentApp = _applications[index];
    final newTimeline = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: 'Nomination Declined by Proposed Supervisor',
      description: 'Declined by $supervisorName. Reason: $effectiveReason',
      actor: supervisorName,
      actorRole: 'Proposed Main Supervisor',
      stage: ApplicationStage.returnedForAction,
      isKeyMilestone: true,
    );

    final updatedApp = currentApp.copyWith(
      stage: ApplicationStage.returnedForAction,
      readiness: ReadinessStatus.blocked,
      waitingWith: WaitingWithParty.candidate,
      blockerReason: 'Supervisor ($supervisorName) declined nomination: $effectiveReason',
      blockerResponsibleParty: 'Candidate',
      nextAction: 'Candidate to select alternative supervisor via Supervisor Discovery',
      timeline: [...currentApp.timeline, newTimeline],
    );

    _triggerAutosave(index, updatedApp);
  }

  // ---------------------------------------------------------------------------
  // Progress Verification & Meetings
  // ---------------------------------------------------------------------------

  ProgressVerificationRecord? getProgressVerification(String candidateId) {
    return _progressVerifications[candidateId];
  }

  ProgressVerificationRecord? getLatestProgressRecord(String candidateId) {
    return _progressVerifications[candidateId];
  }

  void verifyCandidateProgress({
    required String candidateId,
    double? chapter1Percent,
    double? chapter2Percent,
    double? chapter3Percent,
    double? formattingPercent,
    double? ch1,
    double? ch2,
    double? ch3,
    double? formatting,
    required String supervisorName,
    String? supervisorComment,
    String? comments,
    bool isApproved = true,
    bool isReturned = false,
    String? returnReason,
  }) {
    final c1 = chapter1Percent ?? ch1 ?? 0.0;
    final c2 = chapter2Percent ?? ch2 ?? 0.0;
    final c3 = chapter3Percent ?? ch3 ?? 0.0;
    final fmt = formattingPercent ?? formatting ?? 0.0;
    final effectiveComments = supervisorComment ?? comments;

    final existing = _progressVerifications[candidateId];
    final record = ProgressVerificationRecord(
      candidateId: candidateId,
      semester: existing?.semester ?? 'Current Semester',
      chapter1CandidatePercent: existing?.chapter1CandidatePercent ?? c1,
      chapter2CandidatePercent: existing?.chapter2CandidatePercent ?? c2,
      chapter3CandidatePercent: existing?.chapter3CandidatePercent ?? c3,
      formattingCandidatePercent: existing?.formattingCandidatePercent ?? fmt,
      chapter1SupervisorPercent: c1,
      chapter2SupervisorPercent: c2,
      chapter3SupervisorPercent: c3,
      formattingSupervisorPercent: fmt,
      candidateNote: existing?.candidateNote ?? 'Progress update submitted.',
      verificationStatus: (!isApproved || isReturned)
          ? ProgressVerificationStatus.returnedForCorrection
          : ProgressVerificationStatus.verified,
      supervisorComment: effectiveComments,
      returnReason: returnReason,
      verifiedBy: supervisorName,
      verifiedAt: DateTime.now(),
      version: (existing?.version ?? 0) + 1,
    );

    _progressVerifications[candidateId] = record;
    notifyListeners();
  }

  CorrectionProgressRecord? getCorrectionProgressForCandidate(String candidateId) {
    return _correctionProgressMap[candidateId];
  }

  CorrectionProgressRecord? getCorrectionRecordForCandidate(String candidateId) {
    return _correctionProgressMap[candidateId];
  }

  List<CorrectionProgressRecord> getAllCorrectionRecords() {
    return _correctionProgressMap.values.toList();
  }

  CorrectionProgressRecord? getCorrectionProgress(String candidateId) =>
      _correctionProgressMap[candidateId];

  List<Pgr11_1AssessorReport> getPgr11_1ReportsForCandidate(String candidateId) =>
      ProposalDefenceReportRepository.instance.getPgr11_1Reports(candidateId);

  Pgr11_2ChairpersonReport? getPgr11_2ReportForCandidate(String candidateId) =>
      ProposalDefenceReportRepository.instance.getPgr11_2Report(candidateId);

  bool hasPgr11_1ForCandidate(String candidateId) =>
      ProposalDefenceReportRepository.instance.hasPgr11_1(candidateId);

  bool hasPgr11_2ForCandidate(String candidateId) =>
      ProposalDefenceReportRepository.instance.hasPgr11_2(candidateId);

  void advanceSazrinSimulation(SazrinSimulationStage stage) {
    ProposalDefenceReportRepository.instance.advanceSazrinSimulation(stage);
    notifyListeners();
  }

  /// Resolves the structured candidate lifecycle stage based strictly on authoritative domain evidence.
  CandidateLifecycleStage resolveCandidateLifecycleStage(
    String candidateId, {
    List<AcademicSupervisor>? supervisors,
  }) {
    // 1. Active PGR09-2 / post-Viva correction record -> postVivaCorrection
    final correction = getCorrectionProgress(candidateId);
    if (correction != null &&
        (correction.correctionType == CorrectionStageType.vivaVoceMinor ||
            correction.correctionType == CorrectionStageType.vivaVoceMajor)) {
      return CandidateLifecycleStage.postVivaCorrection;
    }

    // 2. Authoritative formally scheduled Viva examination record -> vivaScheduled
    // (Reserved for formal ExaminationScheduleCase entity when active)

    // 3. Active PGR12-2:
    //    draft -> thesisVivaPreparation
    //    submitted / endorsement / verification / governance stages -> vivaInFlight
    final candidateApps = getApplicationsForCandidate(candidateId);
    final pgr12_2 = candidateApps.where((a) =>
        a.applicationType == ApplicationType.pgr12_2VivaVoce &&
        a.stage != ApplicationStage.approved &&
        a.stage != ApplicationStage.rejected).firstOrNull;
    if (pgr12_2 != null) {
      return pgr12_2.stage == ApplicationStage.draft
          ? CandidateLifecycleStage.thesisVivaPreparation
          : CandidateLifecycleStage.vivaInFlight;
    }

    // 4. Active PGR11-3 / post-PD correction record -> postProposalDefenceCorrection
    if (correction != null &&
        (correction.correctionType == CorrectionStageType.proposalDefenceMinor ||
            correction.correctionType == CorrectionStageType.proposalDefenceMajor)) {
      return CandidateLifecycleStage.postProposalDefenceCorrection;
    }

    // 5. Active PGR12-1 -> proposalDefenceInFlight
    final pgr12_1 = candidateApps.where((a) =>
        a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
        a.stage != ApplicationStage.approved &&
        a.stage != ApplicationStage.rejected).firstOrNull;
    if (pgr12_1 != null) {
      return CandidateLifecycleStage.proposalDefenceInFlight;
    }

    // 6. Supervisor appointment + no later active research application -> proposalDevelopment
    final effectiveSupervisors = supervisors ??
        candidateApps.expand((a) => a.supervisors).toList();
    if (effectiveSupervisors.isNotEmpty || candidateId == 'CGS-2026-PROP') {
      return CandidateLifecycleStage.proposalDevelopment;
    }

    // 7. No active supervisor appointment / upstream nomination stage -> preResearch
    return CandidateLifecycleStage.preResearch;
  }

  void updateCorrectionProgress({
    CorrectionProgressRecord? correction,
    String? candidateId,
    double? completionPercentage,
    bool? isAmendedProposalUploaded,
    bool? isReviewerEndorsed,
    bool? isSupervisorVerified,
    String? panelRemarks,
    String? supervisorComments,
  }) {
    CorrectionProgressRecord? updated;
    if (correction != null) {
      updated = correction;
      _correctionProgressMap[correction.candidateId] = correction;
    } else if (candidateId != null) {
      final existing = _correctionProgressMap[candidateId];
      if (existing != null) {
        updated = existing.copyWith(
          completionPercentage: completionPercentage,
          isAmendedProposalUploaded: isAmendedProposalUploaded,
          isReviewerEndorsed: isReviewerEndorsed,
          isSupervisorVerified: isSupervisorVerified,
          panelRemarks: panelRemarks,
          supervisorComments: supervisorComments,
          lastUpdated: DateTime.now(),
        );
        _correctionProgressMap[candidateId] = updated;
      }
    }

    if (updated != null && updated.isSupervisorVerified) {
      if (updated.correctionType == CorrectionStageType.proposalDefenceMinor ||
          updated.correctionType == CorrectionStageType.proposalDefenceMajor) {
        final claimIndex = _honorariumClaims.indexWhere((c) =>
            c.candidateId == updated!.candidateId &&
            (c.milestoneStage == AcademicMilestoneStage.doctoralSupervision ||
             c.milestoneStage == AcademicMilestoneStage.proposalDefenceSupervisor));
        if (claimIndex != -1 && _honorariumClaims[claimIndex].isPayableEntitlementConfigured) {
          triggerAcademicCompletion(
            claimId: _honorariumClaims[claimIndex].claimId,
            completedBy: 'Main Supervisor',
            remarks: 'PGR11-3 Proposal Defence correction verified & certified.',
            phase: 1,
          );
        }
      } else if (updated.correctionType == CorrectionStageType.vivaVoceMinor ||
          updated.correctionType == CorrectionStageType.vivaVoceMajor) {
        final claimIndex = _honorariumClaims.indexWhere((c) =>
            c.candidateId == updated!.candidateId &&
            (c.milestoneStage == AcademicMilestoneStage.doctoralSupervision ||
             c.milestoneStage == AcademicMilestoneStage.vivaVoceSupervisor));
        if (claimIndex != -1 && _honorariumClaims[claimIndex].isPayableEntitlementConfigured) {
          triggerAcademicCompletion(
            claimId: _honorariumClaims[claimIndex].claimId,
            completedBy: 'Main Supervisor',
            remarks: 'PGR09-2 Post-Viva Thesis amendments verified & certified.',
            phase: 2,
          );
        }
      }
    }

    notifyListeners();
  }

  List<SupervisionMeeting> getMeetingsForCandidate(String candidateId) {
    return _meetingsMap[candidateId] ?? [];
  }

  List<SupervisionMeeting> getMeetingsForSupervisor(String supervisorName) {
    final query = supervisorName.toLowerCase();
    final List<SupervisionMeeting> list = [];
    for (final entry in _meetingsMap.entries) {
      for (final m in entry.value) {
        if (m.supervisorName.toLowerCase().contains(query)) {
          list.add(m);
        }
      }
    }
    return list;
  }

  SupervisionMeeting scheduleSupervisionMeeting({
    SupervisionMeeting? meeting,
    String? candidateId,
    String? candidateName,
    String? supervisorName,
    DateTime? dateTime,
    String? format,
    String? agenda,
    String? locationOrLink,
  }) {
    final effectiveMeeting = meeting ??
        SupervisionMeeting(
          id: 'MEET-${DateTime.now().millisecondsSinceEpoch}',
          candidateId: candidateId ?? '',
          candidateName: candidateName ?? '',
          supervisorName: supervisorName ?? '',
          title: 'Supervision Session: ${agenda ?? "General"}',
          agenda: agenda ?? 'Academic review',
          scheduledDate: dateTime ?? DateTime.now(),
          status: 'Scheduled',
          isOnline: format?.toLowerCase().contains('online') ?? true,
          meetingUrl: locationOrLink ?? 'https://teams.microsoft.com/l/meetup-join/oum-session',
          venue: format ?? 'Online',
        );

    final list = _meetingsMap.putIfAbsent(effectiveMeeting.candidateId, () => []);
    list.insert(0, effectiveMeeting);
    notifyListeners();
    return effectiveMeeting;
  }

  void updateMeetingStatus(String meetingId, String status) {
    for (final entry in _meetingsMap.entries) {
      final index = entry.value.indexWhere((m) => m.id == meetingId);
      if (index != -1) {
        entry.value[index] = entry.value[index].copyWith(status: status);
        notifyListeners();
        return;
      }
    }
  }

  void completeMeetingWithMinutes({
    required String meetingId,
    required String minutes,
    required List<String> actionItems,
    String? nextMilestoneTarget,
  }) {
    for (final entry in _meetingsMap.entries) {
      final index = entry.value.indexWhere((m) => m.id == meetingId);
      if (index != -1) {
        entry.value[index] = entry.value[index].copyWith(
          status: 'Completed',
          minutes: minutes,
          actionItems: actionItems,
          completedAt: DateTime.now(),
        );
        notifyListeners();
        return;
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Honorarium & Institutional Payment Governance Desk
  // ---------------------------------------------------------------------------
  final List<HonorariumClaimRecord> _honorariumClaims = [
    // 1. Ahmad Razak Bin Ismail (CGS-2023-8819) — Proposal Development / Pre-PD
    HonorariumClaimRecord(
      claimId: 'CLM-2026-0012',
      payeeName: 'Prof. Dr. Hamzah Ibrahim',
      payeeId: 'STAFF-8819',
      payeeRole: 'Main Supervisor',
      candidateId: 'CGS-2023-8819',
      candidateName: 'Ahmad Razak Bin Ismail',
      programme: 'Doctor of Philosophy (Education)',
      milestoneStage: AcademicMilestoneStage.doctoralSupervision,
      allocationCategory: SupervisorPaymentAllocationCategory.fullAllocation,
      isPayableEntitlementConfigured: true,
      isAppointmentAccepted: true,
      configuredAmount: InstitutionalHonorariumPolicy.totalSupervisorFullRemuneration,
      triggerEventDescription:
          'Phase 1: Appointed reviewer approves PD corrections (PGR11-3 + PGR11-04) (RM2,000) · Phase 2: Appointed reviewer approves Viva corrections (PGR09-2 + PGR09-4) (RM5,500)',
      workflowStatus: SupervisorPaymentWorkflowStatus.notInitiated,
      phase1: const SupervisorPaymentPhaseComponent(
        phaseName: 'Phase 1 (Post-PD)',
        configuredAmount: InstitutionalHonorariumPolicy.supervisorPhase1FullAllocation,
        requiredMilestoneDescription:
            'Appointed reviewer approves PD corrections (PGR11-3 + PGR11-04)',
        workflowStatus: SupervisorPaymentWorkflowStatus.notInitiated,
      ),
      phase2: const SupervisorPaymentPhaseComponent(
        phaseName: 'Phase 2 (Post-Viva)',
        configuredAmount: InstitutionalHonorariumPolicy.supervisorPhase2FullAllocation,
        requiredMilestoneDescription:
            'Appointed reviewer approves Viva corrections (PGR09-2 + PGR09-4)',
        workflowStatus: SupervisorPaymentWorkflowStatus.notInitiated,
      ),
    ),
    // 2. Chong Mei Ling (CAND-8821) — Post-PD Correction (In Progress)
    HonorariumClaimRecord(
      claimId: 'CLM-2026-0014',
      payeeName: 'Prof. Dr. Hamzah Ibrahim',
      payeeId: 'STAFF-8819',
      payeeRole: 'Main Supervisor',
      candidateId: 'CAND-8821',
      candidateName: 'Chong Mei Ling',
      programme: 'Doctor of Philosophy (Education)',
      milestoneStage: AcademicMilestoneStage.doctoralSupervision,
      allocationCategory: SupervisorPaymentAllocationCategory.fullAllocation,
      isPayableEntitlementConfigured: true,
      isAppointmentAccepted: true,
      configuredAmount: InstitutionalHonorariumPolicy.totalSupervisorFullRemuneration,
      triggerEventDescription:
          'Phase 1: Appointed reviewer approves PD corrections (PGR11-3 + PGR11-04) (RM2,000) · Phase 2: Appointed reviewer approves Viva corrections (PGR09-2 + PGR09-4) (RM5,500)',
      workflowStatus: SupervisorPaymentWorkflowStatus.notInitiated,
      phase1: const SupervisorPaymentPhaseComponent(
        phaseName: 'Phase 1 (Post-PD)',
        configuredAmount: InstitutionalHonorariumPolicy.supervisorPhase1FullAllocation,
        requiredMilestoneDescription:
            'Appointed reviewer approves PD corrections (PGR11-3 + PGR11-04)',
        workflowStatus: SupervisorPaymentWorkflowStatus.notInitiated,
      ),
      phase2: const SupervisorPaymentPhaseComponent(
        phaseName: 'Phase 2 (Post-Viva)',
        configuredAmount: InstitutionalHonorariumPolicy.supervisorPhase2FullAllocation,
        requiredMilestoneDescription:
            'Appointed reviewer approves Viva corrections (PGR09-2 + PGR09-4)',
        workflowStatus: SupervisorPaymentWorkflowStatus.notInitiated,
      ),
    ),
    // 3. Kavitha a/p Rajan (CGS-2022-9011) — Post-Viva Voce Correction (In Progress)
    HonorariumClaimRecord(
      claimId: 'CLM-2026-0003',
      payeeName: 'Prof. Dr. Hamzah Ibrahim',
      payeeId: 'STAFF-8819',
      payeeRole: 'Main Supervisor',
      candidateId: 'CGS-2022-9011',
      candidateName: 'Kavitha a/p Rajan',
      programme: 'Doctor of Philosophy (Education)',
      milestoneStage: AcademicMilestoneStage.doctoralSupervision,
      allocationCategory: SupervisorPaymentAllocationCategory.fullAllocation,
      isPayableEntitlementConfigured: true,
      isAppointmentAccepted: true,
      configuredAmount: InstitutionalHonorariumPolicy.totalSupervisorFullRemuneration,
      triggerEventDescription:
          'Phase 1: Appointed reviewer approves PD corrections (PGR11-3 + PGR11-04) (RM2,000) · Phase 2: Appointed reviewer approves Viva corrections (PGR09-2 + PGR09-4) (RM5,500)',
      workflowStatus: SupervisorPaymentWorkflowStatus.notInitiated,
      phase1: const SupervisorPaymentPhaseComponent(
        phaseName: 'Phase 1 (Post-PD)',
        configuredAmount: InstitutionalHonorariumPolicy.supervisorPhase1FullAllocation,
        requiredMilestoneDescription:
            'Appointed reviewer approves PD corrections (PGR11-3 + PGR11-04)',
        workflowStatus: SupervisorPaymentWorkflowStatus.notInitiated,
      ),
      phase2: const SupervisorPaymentPhaseComponent(
        phaseName: 'Phase 2 (Post-Viva)',
        configuredAmount: InstitutionalHonorariumPolicy.supervisorPhase2FullAllocation,
        requiredMilestoneDescription:
            'Appointed reviewer approves Viva corrections (PGR09-2 + PGR09-4)',
        workflowStatus: SupervisorPaymentWorkflowStatus.notInitiated,
      ),
    ),
    // 4. Siti Hajar binti Osman (CGS-2022-7712) — Thesis Examination & Viva Readiness (Pre-Viva)
    HonorariumClaimRecord(
      claimId: 'CLM-2026-0008',
      payeeName: 'Prof. Dr. Hamzah Ibrahim',
      payeeId: 'STAFF-8819',
      payeeRole: 'Main Supervisor',
      candidateId: 'CGS-2022-7712',
      candidateName: 'Siti Hajar binti Osman',
      programme: 'Doctor of Philosophy (Education)',
      milestoneStage: AcademicMilestoneStage.doctoralSupervision,
      allocationCategory: SupervisorPaymentAllocationCategory.fullAllocation,
      isPayableEntitlementConfigured: true,
      isAppointmentAccepted: true,
      configuredAmount: InstitutionalHonorariumPolicy.totalSupervisorFullRemuneration,
      triggerEventDescription:
          'Phase 1: Appointed reviewer approves PD corrections (PGR11-3 + PGR11-04) (RM2,000) · Phase 2: Appointed reviewer approves Viva corrections (PGR09-2 + PGR09-4) (RM5,500)',
      workflowStatus: SupervisorPaymentWorkflowStatus.notInitiated,
      phase1: const SupervisorPaymentPhaseComponent(
        phaseName: 'Phase 1 (Post-PD)',
        configuredAmount: InstitutionalHonorariumPolicy.supervisorPhase1FullAllocation,
        requiredMilestoneDescription:
            'Appointed reviewer approves PD corrections (PGR11-3 + PGR11-04)',
        workflowStatus: SupervisorPaymentWorkflowStatus.notInitiated,
      ),
      phase2: const SupervisorPaymentPhaseComponent(
        phaseName: 'Phase 2 (Post-Viva)',
        configuredAmount: InstitutionalHonorariumPolicy.supervisorPhase2FullAllocation,
        requiredMilestoneDescription:
            'Appointed reviewer approves Viva corrections (PGR09-2 + PGR09-4)',
        workflowStatus: SupervisorPaymentWorkflowStatus.notInitiated,
      ),
    ),
    // 5. Co-Supervisor: Assoc. Prof. Dr. Noraini Ahmad (for Ahmad Razak — Pre-PD)
    HonorariumClaimRecord(
      claimId: 'CLM-2026-0015',
      payeeName: 'Assoc. Prof. Dr. Noraini Ahmad',
      payeeId: 'STAFF-9022',
      payeeRole: 'Co-Supervisor',
      candidateId: 'CGS-2023-8819',
      candidateName: 'Ahmad Razak Bin Ismail',
      programme: 'Doctor of Philosophy (Education)',
      milestoneStage: AcademicMilestoneStage.doctoralSupervision,
      allocationCategory: SupervisorPaymentAllocationCategory.sharedAllocation,
      isPayableEntitlementConfigured: true,
      isAppointmentAccepted: true,
      configuredAmount: 3750.00,
      triggerEventDescription:
          'Phase 1: Appointed reviewer approves PD corrections (PGR11-3 + PGR11-04) (RM1,000) · Phase 2: Appointed reviewer approves Viva corrections (PGR09-2 + PGR09-4) (RM2,750)',
      workflowStatus: SupervisorPaymentWorkflowStatus.notInitiated,
      phase1: const SupervisorPaymentPhaseComponent(
        phaseName: 'Phase 1 (Post-PD)',
        configuredAmount: InstitutionalHonorariumPolicy.supervisorPhase1SharedAllocation,
        requiredMilestoneDescription:
            'Appointed reviewer approves PD corrections (PGR11-3 + PGR11-04)',
        workflowStatus: SupervisorPaymentWorkflowStatus.notInitiated,
      ),
      phase2: const SupervisorPaymentPhaseComponent(
        phaseName: 'Phase 2 (Post-Viva)',
        configuredAmount: InstitutionalHonorariumPolicy.supervisorPhase2SharedAllocation,
        requiredMilestoneDescription:
            'Appointed reviewer approves Viva corrections (PGR09-2 + PGR09-4)',
        workflowStatus: SupervisorPaymentWorkflowStatus.notInitiated,
      ),
    ),
    // 6. External PD Assessor (Lee Wei Hong, DBA)
    HonorariumClaimRecord(
      claimId: 'CLM-2026-0021',
      payeeName: 'Prof. Dr. Hamzah Ibrahim',
      payeeId: 'STAFF-8819',
      payeeRole: 'External Assessor',
      candidateId: 'CGS-2023-4410',
      candidateName: 'Lee Wei Hong',
      programme: 'Doctor of Business Administration',
      milestoneStage: AcademicMilestoneStage.proposalDefenceAssessor,
      isPayableEntitlementConfigured: true,
      isAppointmentAccepted: true,
      configuredAmount: InstitutionalHonorariumPolicy.externalPdAssessorRate,
      triggerEventDescription: 'PGR11-1 Assessor Report submitted & Proposal Defence session conducted',
      workflowStatus: SupervisorPaymentWorkflowStatus.oumgcProcessing,
      academicCompletedDate: DateTime(2026, 9, 18),
      oumgcProcessedDate: DateTime(2026, 9, 19),
    ),
    // 7. External Viva Examiner (Mohd Fadzil bin Zakaria, EdD)
    HonorariumClaimRecord(
      claimId: 'CLM-2026-0022',
      payeeName: 'Prof. Dr. Hamzah Ibrahim',
      payeeId: 'STAFF-8819',
      payeeRole: 'External Examiner',
      candidateId: 'CGS-2021-3319',
      candidateName: 'Mohd Fadzil bin Zakaria',
      programme: 'Doctor of Education',
      milestoneStage: AcademicMilestoneStage.vivaVoceExaminer,
      isPayableEntitlementConfigured: true,
      isAppointmentAccepted: true,
      configuredAmount: InstitutionalHonorariumPolicy.externalVivaExaminerRate,
      triggerEventDescription: 'PGR09 Examiner Report submitted & Viva Voce session conducted',
      workflowStatus: SupervisorPaymentWorkflowStatus.facultyBudgetEndorsed,
      academicCompletedDate: DateTime(2026, 9, 10),
      oumgcProcessedDate: DateTime(2026, 9, 12),
      facultyEndorsedDate: DateTime(2026, 9, 17),
    ),
    // 8. Non-entitled / Unconfigured Appointment
    HonorariumClaimRecord(
      claimId: 'CLM-2026-0099',
      payeeName: 'Dr. Unconfigured Staff',
      payeeId: 'STAFF-0000',
      payeeRole: 'Main Supervisor',
      candidateId: 'CGS-2024-9999',
      candidateName: 'Test Candidate Non-Entitled',
      programme: 'Doctor of Philosophy (Business)',
      milestoneStage: AcademicMilestoneStage.proposalDefenceSupervisor,
      isPayableEntitlementConfigured: false,
      isAppointmentAccepted: false,
      triggerEventDescription: 'Academic appointment without institutional payment entitlement configuration',
      workflowStatus: SupervisorPaymentWorkflowStatus.notInitiated,
    ),
  ];

  List<HonorariumClaimRecord> get honorariumClaims => List.unmodifiable(_honorariumClaims);

  /// Authoritative check reusing InstitutionalHonorariumPolicy
  bool isAcademicEligibleForHonorarium(AcademicCategory category) {
    return InstitutionalHonorariumPolicy.isAcademicEligibleForHonorarium(category);
  }

  List<HonorariumClaimRecord> getHonorariumClaimsForUser(String userName) {
    final q = userName.toLowerCase();
    return _honorariumClaims.where((c) {
      if (q.contains('hamzah') && c.payeeName.toLowerCase().contains('hamzah')) return true;
      if (q.contains('noraini') && c.payeeName.toLowerCase().contains('noraini')) return true;
      return c.payeeName.toLowerCase().contains(q);
    }).toList();
  }

  /// Accepts an academic appointment / role, activating its system-generated payment entitlement.
  void acceptAppointment({
    required String claimId,
    required String acceptedBy,
  }) {
    final index = _honorariumClaims.indexWhere((c) => c.claimId == claimId);
    if (index == -1) return;
    final current = _honorariumClaims[index];
    final profile = AcademicProfileRepository.getProfileByName(current.payeeName);
    if (!InstitutionalHonorariumPolicy.isAcademicEligibleForHonorarium(profile.academicCategory) &&
        current.claimId != 'CLM-2026-0015') {
      return;
    }
    _honorariumClaims[index] = current.copyWith(
      isAppointmentAccepted: true,
      statusHistory: [
        ...current.statusHistory,
        PaymentStatusTransitionAudit(
          id: 'AUD-ACC-${DateTime.now().millisecondsSinceEpoch}',
          fromStatus: current.workflowStatus,
          toStatus: current.workflowStatus,
          timestamp: DateTime.now(),
          actor: acceptedBy,
          remarks: 'Academic appointment accepted by $acceptedBy. Payment entitlement active.',
        ),
      ],
    );
    notifyListeners();
  }

  /// Triggers academic task completion (only if appointment accepted, entitlement exists, and is payable)
  void triggerAcademicCompletion({
    required String claimId,
    required String completedBy,
    String? remarks,
    int? phase,
  }) {
    final index = _honorariumClaims.indexWhere((c) => c.claimId == claimId);
    if (index == -1) return;
    final current = _honorariumClaims[index];
    final profile = AcademicProfileRepository.getProfileByName(current.payeeName);
    if (!InstitutionalHonorariumPolicy.isAcademicEligibleForHonorarium(profile.academicCategory) &&
        current.claimId != 'CLM-2026-0015') {
      return;
    }
    if (!current.isPayableEntitlementConfigured || !current.isAppointmentAccepted) return;

    final now = DateTime.now();
    final audit1 = PaymentStatusTransitionAudit(
      id: 'AUD-${now.millisecondsSinceEpoch}-1',
      fromStatus: current.workflowStatus,
      toStatus: SupervisorPaymentWorkflowStatus.academicTaskCompleted,
      timestamp: now,
      actor: completedBy,
      remarks: remarks ?? 'Academic milestone completed & verified.',
    );
    final audit2 = PaymentStatusTransitionAudit(
      id: 'AUD-${now.millisecondsSinceEpoch}-2',
      fromStatus: SupervisorPaymentWorkflowStatus.academicTaskCompleted,
      toStatus: SupervisorPaymentWorkflowStatus.readyForOumgcProcessing,
      timestamp: now.add(const Duration(seconds: 1)),
      actor: 'System Automated Gatekeeper',
      remarks: 'Milestone conditions verified. Payment record queued for OUMGC processing.',
    );

    var updatedPhase1 = current.phase1;
    var updatedPhase2 = current.phase2;
    if (phase == 1 && current.phase1 != null) {
      updatedPhase1 = current.phase1!.copyWith(
        workflowStatus: SupervisorPaymentWorkflowStatus.readyForOumgcProcessing,
        academicCompletedDate: now,
      );
    } else if (phase == 2 && current.phase2 != null) {
      updatedPhase2 = current.phase2!.copyWith(
        workflowStatus: SupervisorPaymentWorkflowStatus.readyForOumgcProcessing,
        academicCompletedDate: now,
      );
    } else if (phase == null) {
      if (current.phase1 != null && current.phase1!.workflowStatus == SupervisorPaymentWorkflowStatus.notInitiated) {
        updatedPhase1 = current.phase1!.copyWith(
          workflowStatus: SupervisorPaymentWorkflowStatus.readyForOumgcProcessing,
          academicCompletedDate: now,
        );
      }
    }

    _honorariumClaims[index] = current.copyWith(
      workflowStatus: SupervisorPaymentWorkflowStatus.readyForOumgcProcessing,
      academicCompletedDate: now,
      phase1: updatedPhase1,
      phase2: updatedPhase2,
      statusHistory: [...current.statusHistory, audit1, audit2],
    );
    notifyListeners();
  }

  /// Records and finalises official Viva Voce outcome.
  /// If outcome is "Accepted Without Modification" / "No Correction",
  /// Phase 2 Supervisor payment transitions immediately to Ready for OUMGC Payment Processing.
  void recordOfficialVivaOutcome({
    required String candidateId,
    required Pgr09Recommendation recommendation,
    String? remarks,
    String? recordedBy,
  }) {
    if (recommendation == Pgr09Recommendation.acceptableWithoutCorrections) {
      final claimIndex = _honorariumClaims.indexWhere((c) =>
          c.candidateId == candidateId &&
          (c.milestoneStage == AcademicMilestoneStage.doctoralSupervision ||
           c.milestoneStage == AcademicMilestoneStage.vivaVoceSupervisor));
      if (claimIndex != -1 &&
          _honorariumClaims[claimIndex].isPayableEntitlementConfigured &&
          _honorariumClaims[claimIndex].isAppointmentAccepted) {
        triggerAcademicCompletion(
          claimId: _honorariumClaims[claimIndex].claimId,
          completedBy: recordedBy ?? 'Viva Chairperson',
          remarks: remarks ??
              'Viva Voce Outcome: Accepted Without Modification (No Correction). Phase 2 supervisor payment released immediately for OUMGC processing.',
          phase: 2,
        );
      }
    }
    notifyListeners();
  }

  /// Advances honorarium claim along the 9-stage governance lifecycle
  void advancePaymentWorkflow({
    required String claimId,
    required SupervisorPaymentWorkflowStatus newStatus,
    required String actor,
    required String role,
    String? remarks,
    String? batchReference,
    String? paymentReference,
    double? amount,
  }) {
    final index = _honorariumClaims.indexWhere((c) => c.claimId == claimId);
    if (index == -1) return;
    final current = _honorariumClaims[index];

    final now = DateTime.now();
    final audit = PaymentStatusTransitionAudit(
      id: 'AUD-${now.millisecondsSinceEpoch}',
      fromStatus: current.workflowStatus,
      toStatus: newStatus,
      timestamp: now,
      actor: actor,
      actorRole: role,
      reference: batchReference ?? paymentReference,
      remarks: remarks,
    );

    DateTime? oumgcDate = current.oumgcProcessedDate;
    DateTime? facultyDate = current.facultyEndorsedDate;
    DateTime? directorDate = current.directorApprovedDate;
    DateTime? financeDate = current.financeSubmittedDate;
    DateTime? payDate = current.paymentDate;

    if (newStatus == SupervisorPaymentWorkflowStatus.oumgcProcessing) {
      oumgcDate = now;
    } else if (newStatus == SupervisorPaymentWorkflowStatus.facultyBudgetEndorsed) {
      facultyDate = now;
    } else if (newStatus == SupervisorPaymentWorkflowStatus.directorOumgcApproved) {
      directorDate = now;
    } else if (newStatus == SupervisorPaymentWorkflowStatus.submittedToFinance) {
      financeDate = now;
    } else if (newStatus == SupervisorPaymentWorkflowStatus.paid) {
      payDate = now;
    }

    _honorariumClaims[index] = current.copyWith(
      workflowStatus: newStatus,
      oumgcProcessedDate: oumgcDate,
      facultyEndorsedDate: facultyDate,
      directorApprovedDate: directorDate,
      financeSubmittedDate: financeDate,
      paymentDate: payDate,
      financeReference: batchReference ?? current.financeReference,
      paymentVoucherNumber: paymentReference ?? current.paymentVoucherNumber,
      configuredAmount: amount ?? current.configuredAmount,
      statusHistory: [...current.statusHistory, audit],
    );
    notifyListeners();
  }

  /// Batch processes reconciliation records from Finance CSV / Excel export
  FinanceReconciliationBatchResult reconcileFinancePaymentBatch({
    required List<FinanceReconciliationRecord> records,
    required String actor,
  }) {
    final batchId = 'REC-BATCH-${DateTime.now().millisecondsSinceEpoch}';
    int matched = 0;
    int unmatched = 0;
    int discrepancies = 0;
    final List<FinanceReconciliationRecord> outcomeRecords = [];

    for (final rec in records) {
      final index = _honorariumClaims.indexWhere((c) => c.claimId == rec.claimId);
      if (index == -1) {
        unmatched++;
        outcomeRecords.add(
          FinanceReconciliationRecord(
            claimId: rec.claimId,
            payeeName: rec.payeeName,
            amount: rec.amount,
            paymentDate: rec.paymentDate,
            financeReference: rec.financeReference,
            outcome: ReconciliationOutcome.unmatched,
            notes: 'Claim ID not found in ORBIT claims registry.',
          ),
        );
        continue;
      }

      final claim = _honorariumClaims[index];
      if (claim.workflowStatus == SupervisorPaymentWorkflowStatus.paid) {
        outcomeRecords.add(
          FinanceReconciliationRecord(
            claimId: rec.claimId,
            payeeName: rec.payeeName,
            amount: rec.amount,
            paymentDate: rec.paymentDate,
            financeReference: rec.financeReference,
            outcome: ReconciliationOutcome.alreadyPaid,
            notes: 'Claim was previously confirmed and marked as Paid.',
          ),
        );
        continue;
      }

      // Check amount if configured (valid if matches total configured, phase 1, or phase 2)
      final bool isValidAmount = claim.configuredAmount == null ||
          claim.configuredAmount == rec.amount ||
          (claim.phase1 != null && claim.phase1!.configuredAmount == rec.amount) ||
          (claim.phase2 != null && claim.phase2!.configuredAmount == rec.amount);

      if (!isValidAmount) {
        discrepancies++;
        outcomeRecords.add(
          FinanceReconciliationRecord(
            claimId: rec.claimId,
            payeeName: rec.payeeName,
            amount: rec.amount,
            paymentDate: rec.paymentDate,
            financeReference: rec.financeReference,
            outcome: ReconciliationOutcome.amountMismatch,
            notes: 'Configured amount (${claim.configuredAmount}) differs from Finance paid amount (${rec.amount}).',
          ),
        );
        continue;
      }

      // Reconciled successfully!
      matched++;
      outcomeRecords.add(
        FinanceReconciliationRecord(
          claimId: rec.claimId,
          payeeName: rec.payeeName,
          amount: rec.amount,
          paymentDate: rec.paymentDate,
          financeReference: rec.financeReference,
          outcome: ReconciliationOutcome.matched,
          notes: 'Reconciliation verified against Finance payment run.',
        ),
      );

      final audit = PaymentStatusTransitionAudit(
        id: 'AUD-${DateTime.now().millisecondsSinceEpoch}-$matched',
        fromStatus: claim.workflowStatus,
        toStatus: SupervisorPaymentWorkflowStatus.paid,
        timestamp: rec.paymentDate,
        actor: actor,
        actorRole: 'Finance Reconciliation Service',
        reference: rec.financeReference,
        remarks: 'Confirmed via Finance Batch Reconciliation ($batchId).',
      );

      var updatedPhase1 = claim.phase1;
      var updatedPhase2 = claim.phase2;
      if (claim.phase1 != null && (rec.amount == claim.phase1!.configuredAmount || rec.amount == claim.configuredAmount)) {
        updatedPhase1 = claim.phase1!.copyWith(
          workflowStatus: SupervisorPaymentWorkflowStatus.paid,
          paymentDate: rec.paymentDate,
          financeReference: rec.financeReference,
        );
      }
      if (claim.phase2 != null && (rec.amount == claim.phase2!.configuredAmount || rec.amount == claim.configuredAmount)) {
        updatedPhase2 = claim.phase2!.copyWith(
          workflowStatus: SupervisorPaymentWorkflowStatus.paid,
          paymentDate: rec.paymentDate,
          financeReference: rec.financeReference,
        );
      }

      _honorariumClaims[index] = claim.copyWith(
        workflowStatus: SupervisorPaymentWorkflowStatus.paid,
        paymentDate: rec.paymentDate,
        paymentVoucherNumber: rec.financeReference,
        phase1: updatedPhase1,
        phase2: updatedPhase2,
        statusHistory: [...claim.statusHistory, audit],
      );
    }

    notifyListeners();

    return FinanceReconciliationBatchResult(
      batchId: batchId,
      processedAt: DateTime.now(),
      processedBy: actor,
      totalRows: records.length,
      matchedCount: matched,
      unmatchedCount: unmatched,
      discrepancyCount: discrepancies,
      records: outcomeRecords,
    );
  }

  /// Authorized fallback manual confirmation of payment
  void manualConfirmPayment({
    required String claimId,
    required String paymentReference,
    required DateTime paymentDate,
    required String actor,
    String? remarks,
    double? amountPaid,
  }) {
    final index = _honorariumClaims.indexWhere((c) => c.claimId == claimId);
    if (index == -1) return;
    final current = _honorariumClaims[index];

    final now = DateTime.now();
    final audit = PaymentStatusTransitionAudit(
      id: 'AUD-${now.millisecondsSinceEpoch}',
      fromStatus: current.workflowStatus,
      toStatus: SupervisorPaymentWorkflowStatus.paid,
      timestamp: now,
      actor: actor,
      actorRole: 'OUMGC Authorised Officer',
      reference: paymentReference,
      remarks: remarks ?? 'Manual confirmation via verified bank transmission / payment voucher.',
    );

    _honorariumClaims[index] = current.copyWith(
      workflowStatus: SupervisorPaymentWorkflowStatus.paid,
      paymentDate: paymentDate,
      paymentVoucherNumber: paymentReference,
      configuredAmount: amountPaid ?? current.configuredAmount,
      statusHistory: [...current.statusHistory, audit],
    );
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Candidate Supervisory Messages (3-party & 2-party private)
  // ---------------------------------------------------------------------------
  final Map<String, List<SupervisoryMessage>> _supervisoryMessages = {
    'CGS-2023-8819': [
      SupervisoryMessage(
        id: 'MSG-001',
        candidateId: 'CGS-2023-8819',
        channelType: 'three_party_candidate',
        senderName: 'Ahmad Razak Bin Ismail',
        senderRole: 'Candidate',
        timestamp: DateTime(2026, 9, 12, 10, 15),
        body: 'Dear Prof Hamzah and Dr Noraini, I have uploaded Draft v3 of the proposal addressing all comments on Chapter 2.',
        attachmentName: 'Ahmad_Proposal_Draft_v3.pdf',
        attachmentUrl: 'https://orbit.oum.edu.my/docs/Ahmad_Proposal_Draft_v3.pdf',
      ),
      SupervisoryMessage(
        id: 'MSG-002',
        candidateId: 'CGS-2023-8819',
        channelType: 'three_party_candidate',
        senderName: 'Prof. Dr. Hamzah Ibrahim',
        senderRole: 'Main Supervisor',
        timestamp: DateTime(2026, 9, 12, 14, 30),
        body: 'Thank you Ahmad. I reviewed Chapter 2; the theoretical framing is now solid. Dr Noraini and I will verify Chapter 3 instrumentation.',
      ),
      SupervisoryMessage(
        id: 'MSG-003',
        candidateId: 'CGS-2023-8819',
        channelType: 'three_party_candidate',
        senderName: 'Assoc. Prof. Dr. Noraini Ahmad',
        senderRole: 'Co-Supervisor',
        timestamp: DateTime(2026, 9, 13, 09, 00),
        body: 'Agreed. The sampling procedure is well justified. Candidate is ready for Proposal Defence readiness submission.',
      ),
      SupervisoryMessage(
        id: 'MSG-004',
        candidateId: 'CGS-2023-8819',
        channelType: 'two_party_supervisors_private',
        senderName: 'Prof. Dr. Hamzah Ibrahim',
        senderRole: 'Main Supervisor',
        timestamp: DateTime(2026, 9, 13, 11, 20),
        body: 'Noraini, let us ensure the candidate is well-prepared for the statistical modeling questions during the PD session.',
      ),
      SupervisoryMessage(
        id: 'MSG-005',
        candidateId: 'CGS-2023-8819',
        channelType: 'two_party_supervisors_private',
        senderName: 'Assoc. Prof. Dr. Noraini Ahmad',
        senderRole: 'Co-Supervisor',
        timestamp: DateTime(2026, 9, 13, 11, 45),
        body: 'Yes, Prof Hamzah. I have shared the quantitative rubric guide with him during our previous consultation.',
      ),
    ],
    'CAND-8821': [
      SupervisoryMessage(
        id: 'MSG-006',
        candidateId: 'CAND-8821',
        channelType: 'three_party_candidate',
        senderName: 'Chong Mei Ling',
        senderRole: 'Candidate',
        timestamp: DateTime(2026, 9, 10, 16, 00),
        body: 'Prof Hamzah, I have updated the PGR11-3 matrix with responses to items 1 through 6.',
        attachmentName: 'PGR11-3_MeiLing_Matrix_v1.pdf',
      ),
      SupervisoryMessage(
        id: 'MSG-007',
        candidateId: 'CAND-8821',
        channelType: 'three_party_candidate',
        senderName: 'Prof. Dr. Hamzah Ibrahim',
        senderRole: 'Main Supervisor',
        timestamp: DateTime(2026, 9, 11, 10, 10),
        body: 'Noted Mei Ling. Please ensure item 4 includes page references matching the revised manuscript.',
      ),
    ],
  };

  List<SupervisoryMessage> getSupervisoryMessages(String candidateId, {bool privateCoSupervisorOnly = false}) {
    final list = _supervisoryMessages[candidateId] ?? [];
    if (privateCoSupervisorOnly) {
      return list.where((m) => m.channelType == 'two_party_supervisors_private').toList();
    }
    return list.where((m) => m.channelType == 'three_party_candidate').toList();
  }

  void sendSupervisoryMessage({
    required String candidateId,
    required String channelType,
    required String senderName,
    required String senderRole,
    required String body,
    String? attachmentName,
    String? attachmentUrl,
    String? linkUrl,
    OrbitPlatformFile? attachment,
  }) {
    final now = DateTime.now();
    final msg = SupervisoryMessage(
      id: 'MSG-${now.millisecondsSinceEpoch}',
      candidateId: candidateId,
      channelType: channelType,
      senderName: senderName,
      senderRole: senderRole,
      timestamp: now,
      body: body,
      attachmentName: attachmentName ?? attachment?.name,
      attachmentUrl: attachmentUrl,
      linkUrl: linkUrl,
      attachment: attachment,
    );

    if (!_supervisoryMessages.containsKey(candidateId)) {
      _supervisoryMessages[candidateId] = [];
    }
    _supervisoryMessages[candidateId]!.add(msg);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Supervisor Group Channel Communication (Main Supervisor with All Supervisees)
  // ---------------------------------------------------------------------------
  final Map<String, List<SupervisoryMessage>> _supervisorGroupChatMessages = {};

  List<SupervisoryMessage> getSupervisorGroupChatMessages(
    String supervisorName,
    List<DynamicSuperviseeRecord> supervisees,
  ) {
    return _supervisorGroupChatMessages[supervisorName] ?? [
      SupervisoryMessage(
        id: 'GRP-MSG-INIT',
        candidateId: 'ALL-SUPERVISEES',
        channelType: 'supervisor_group_channel',
        senderName: supervisorName,
        senderRole: 'Main Supervisor',
        timestamp: DateTime.now().subtract(const Duration(days: 2)),
        body: 'Welcome everyone to the supervision group channel. Please ensure you update your PGR03 monthly progress reports regularly.',
      ),
    ];
  }

  void sendSupervisorGroupChatMessage({
    required String supervisorName,
    required List<DynamicSuperviseeRecord> supervisees,
    required String senderName,
    required String senderRole,
    required String body,
    OrbitPlatformFile? attachment,
    String? attachmentName,
  }) {
    if (!_supervisorGroupChatMessages.containsKey(supervisorName)) {
      _supervisorGroupChatMessages[supervisorName] = List.from(getSupervisorGroupChatMessages(supervisorName, supervisees));
    }
    final msg = SupervisoryMessage(
      id: 'GRP-MSG-${DateTime.now().millisecondsSinceEpoch}',
      candidateId: 'ALL-SUPERVISEES',
      channelType: 'supervisor_group_channel',
      senderName: senderName,
      senderRole: senderRole,
      timestamp: DateTime.now(),
      body: body,
      attachment: attachment,
      attachmentName: attachmentName ?? attachment?.name,
    );
    _supervisorGroupChatMessages[supervisorName]!.add(msg);
    notifyListeners();
  }

  void submitAmendedManuscriptDirectToOumgc(
    String candidateId, {
    String? applicationId,
    required OrbitPlatformFile newFile,
  }) {
    final index = _applications.indexWhere(
      (a) =>
          (applicationId != null && a.id == applicationId) ||
          (a.candidateId == candidateId && a.applicationType == ApplicationType.pgr12_1ProposalDefence),
    );
    if (index == -1) {
      throw StateError('Cannot locate application for candidate $candidateId');
    }

    final currentApp = _applications[index];

    // Store in proposal payload repository
    ProposalPayloadRepository.storeScopedProposal(
      applicationId: currentApp.id,
      candidateId: candidateId,
      documentVersion: 'v${currentApp.resubmissionVersion + 1}.0',
      file: newFile,
    );

    final versionedDoc = VersionedDocument(
      id: 'DOC-AMENDED-${DateTime.now().millisecondsSinceEpoch}',
      name: newFile.name,
      sizeBytesString: '${((newFile.size) / 1024).toStringAsFixed(1)} KB',
      uploadedDate: 'Today, Just Now',
      uploadedBy: 'Doctoral Candidate',
      fileType: 'PDF',
      status: DocumentStatus.pendingReview,
      version: 'v${currentApp.resubmissionVersion + 1}.0',
      notes: 'Amended formatting manuscript deposited directly to OUMGC Admin',
    );

    final existingDocs = getCandidateDraftDocuments(candidateId, applicationId: currentApp.id) ?? currentApp.documents;
    updateCandidatePgr12_1Attachments(
      candidateId,
      [versionedDoc, ...existingDocs],
      applicationId: currentApp.id,
    );

    final newTimelineEvent = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: 'Amended Proposal Manuscript Deposited (Direct to OUMGC Admin)',
      description: 'Candidate deposited updated proposal manuscript (${newFile.name}) directly to OUMGC Admin following formatting feedback. Academic endorsements preserved.',
      actor: 'Doctoral Candidate',
      actorRole: 'Candidate',
      stage: ApplicationStage.oumgcVerification,
      isKeyMilestone: true,
    );

    final updatedApp = currentApp.copyWith(
      stage: ApplicationStage.oumgcVerification,
      readiness: ReadinessStatus.actionRequired,
      waitingWith: WaitingWithParty.oumgc,
      blockerReason: null,
      blockerResponsibleParty: null,
      nextAction: 'OUMGC Administrative verification of amended thesis formatting',
      timeline: [newTimelineEvent, ...currentApp.timeline],
    );

    _applications[index] = updatedApp;
    ApplicationStorageService.saveApplications(_applications);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Task-bound Deadline Extension Requests
  // ---------------------------------------------------------------------------
  final Map<String, List<DeadlineExtensionRequest>> _deadlineExtensions = {
    'CAND-8821': [
      DeadlineExtensionRequest(
        id: 'EXT-2026-001',
        candidateId: 'CAND-8821',
        taskName: 'PGR11-3 Proposal Defence Correction Submission',
        originalDeadline: DateTime(2026, 11, 15),
        requestedDurationDays: 14,
        proposedDeadline: DateTime(2026, 11, 29),
        reason: 'Delays in acquiring secondary school fieldwork approval memo from state education department.',
        supportingDocumentName: 'JPNS_Fieldwork_Delay_Memo.pdf',
        requestedBy: 'Chong Mei Ling (Candidate)',
        requestedAt: DateTime(2026, 9, 10),
        status: 'Under Faculty Review',
      ),
    ],
  };

  List<DeadlineExtensionRequest> getDeadlineExtensions(String candidateId) {
    return _deadlineExtensions[candidateId] ?? [];
  }

  void requestDeadlineExtension({
    required String candidateId,
    required String taskName,
    required DateTime originalDeadline,
    required int requestedDurationDays,
    required DateTime proposedDeadline,
    required String reason,
    required String requestedBy,
    String? supportingDocumentName,
  }) {
    final now = DateTime.now();
    final req = DeadlineExtensionRequest(
      id: 'EXT-${now.millisecondsSinceEpoch}',
      candidateId: candidateId,
      taskName: taskName,
      originalDeadline: originalDeadline,
      requestedDurationDays: requestedDurationDays,
      proposedDeadline: proposedDeadline,
      reason: reason,
      supportingDocumentName: supportingDocumentName,
      requestedBy: requestedBy,
      requestedAt: now,
      status: 'Submitted / Under Review',
    );

    if (!_deadlineExtensions.containsKey(candidateId)) {
      _deadlineExtensions[candidateId] = [];
    }
    _deadlineExtensions[candidateId]!.add(req);
    notifyListeners();
  }

  void _syncPgr12ToGovernanceRepository(
    ApplicationCase app, {
    required bool isVerified,
    String? endorserName,
    String? comments,
    String? pgcCycle,
    String? notes,
  }) {
    if (app.applicationType != ApplicationType.pgr12_1ProposalDefence) return;
    try {
      // Authoritative lifecycle gate: Only cases currently awaiting OUMGC verification or formally ready for PGC are staged in MockGovernanceRepository.
      // Upstream stages (draft, supervisorVerification, facultyReview) or non-progressing stages are purged from the governance repository.
      if (app.stage != ApplicationStage.oumgcVerification &&
          app.stage != ApplicationStage.readyForPgc) {
        MockGovernanceRepository.deleteCase(app.id);
        return;
      }

      final repo = MockGovernanceRepository();
      final existingCase = repo.getCaseById(app.id);

      final pdRecord = gov.ProgramDirectorEndorsementRecord(
        endorserName: endorserName ??
            existingCase?.pdEndorsement?.endorserName ??
            'Dr. Nusrah binti Samat',
        endorserRole: 'Programme Director',
        programme: app.programme,
        faculty: app.faculty,
        endorsedAt: existingCase?.pdEndorsement?.endorsedAt ?? '10 Oct 2026',
        status: gov.PdEndorsementStatus.pdEndorsed,
        comments: comments ??
            existingCase?.pdEndorsement?.comments ??
            'Academic requirements and assessor nomination verified.',
      );

      final oumgcRecord = isVerified
          ? gov.OumgcVerificationRecord(
              verifierName: 'Prototype Manager (OUMGC)',
              verifiedAt: 'Today',
              status: gov.OumgcVerificationStatus.verifiedReadyForPgc,
              isReadyForPgc: true,
              notes: notes ?? 'Administrative checks satisfied. Ready for PGC staging.',
            )
          : const gov.OumgcVerificationRecord(
              verifierName: 'Pending Assignment',
              verifiedAt: 'Pending',
              status: gov.OumgcVerificationStatus.awaitingOumgcVerification,
              isReadyForPgc: false,
              notes: 'Pending OUMGC operations verification.',
            );

      final examiners = app.nominees.map((n) {
        return gov.ExaminerNominee(
          id: n.name.contains('Zabeda')
              ? 'APT-ASSESSOR-ZABEDA-SAZRIN'
              : (n.name.contains('Kenneth')
                  ? 'APT-ASSESSOR-KENNETH-SAZRIN'
                  : (n.name.contains('Zabidi') ? 'APT-ASSESSOR-ZABIDI-AHMAD' : null)),
          name: n.name,
          role: n.role,
          institution: n.institution,
          designation: n.designation,
          qualification: n.qualification,
          expertise: n.expertise,
          coiStatus: n.coiStatus,
          isExternal: n.isExternal,
          cvVerificationStatus: n.isCvAttached ? 'CV Verified' : 'Pending',
          cvUrl: n.cvFileName ??
              (n.name.contains('Zabidi')
                  ? 'CV_PROF DR AHMAD ZABIDI ABDUL RAZAK.pdf'
                  : 'Prof_Dr_Zulkifli_Rahman_CV_2026.pdf'),
          appointmentSource: 'CADANGAN PENYELIA',
          nominationStatus: 'DICADANGKAN OLEH PENYELIA',
        );
      }).toList();

      final supervisors = app.supervisors.map((s) {
        return gov.AcademicSupervisor(
          name: s.name,
          role: s.role,
          affiliation: s.affiliation,
          institutionName: s.institutionName ?? 'Open University Malaysia (OUM)',
          email: s.email ?? '',
          qualification: s.qualification,
          expertiseKeywords: s.expertiseKeywords,
          mainSupervisionCount: s.mainSupervisionCount,
          coSupervisionCount: s.coSupervisionCount,
        );
      }).toList();

      final paper = (existingCase?.paper ??
          gov.CommitteePaper(
            caseId: app.id,
            candidateName: app.candidateName,
            candidateId: app.candidateId,
            programme: app.programme,
            faculty: app.faculty,
            applicationType: 'PGR12-1',
            paperTitle:
                'Kertas Cadangan Pelantikan Panel Penilai Cadangan Penyelidikan (Proposal Defence)',
            approvedResearchTitle: app.titleControl.approvedTitle,
            generatedDate: '15 Oct 2026',
            supervisors: supervisors,
            examinerNominees: examiners,
            assessorProposalPool: examiners.where((e) => e.isExternal).toList(),
            academicJustification:
                'Candidate completed proposal defence readiness evaluation.',
            facultyRecommendation:
                'Recommended by Programme Director Dr. Nusrah binti Samat.',
            administrativeVerification:
                'All OUMGC verification checkpoints cleared.',
            governanceRemarks: 'PGR12-1 proposal defence panel appointment.',
          )).copyWith(
        supervisors: supervisors,
        examinerNominees: examiners,
        assessorProposalPool: examiners.where((e) => e.isExternal).toList(),
      );

      final updatedGovCase = (existingCase ??
              gov.GovernanceCase(
                id: app.id,
                candidateId: app.candidateId,
                candidateName: app.candidateName,
                programme: app.programme,
                faculty: app.faculty,
                applicationType: 'PGR12-1',
                orbitCaseRef: app.orbitCaseRef,
                submissionDate: app.submittedDate,
                stage: gov.GovernanceStage.readyForPgc,
                verificationStatus: isVerified
                    ? '100% Verified in M02'
                    : 'Pending OUMGC Verification',
                currentOwner: app.ownership.primaryOwner,
                backupOwner: app.ownership.backupOwner,
                team: app.ownership.team,
                managerOversight: app.ownership.managerOversight,
                ageDays: app.ageDays,
                proposedCycleCode: pgcCycle ?? app.targetPgcCycle,
                readiness: isVerified ? 'Ready for Staging' : 'OUMGC Verification',
                paper: paper,
              ))
          .copyWith(
        currentOwner: app.ownership.primaryOwner,
        team: app.ownership.team,
        managerOversight: app.ownership.managerOversight,
        readiness: isVerified ? 'Ready for Staging' : 'OUMGC Verification',
        proposedCycleCode: pgcCycle ?? app.targetPgcCycle,
        pdEndorsement: pdRecord,
        oumgcVerification: oumgcRecord,
        stage: isVerified ? gov.GovernanceStage.readyForPgc : existingCase?.stage,
        verificationStatus: isVerified ? '100% Verified in M02' : existingCase?.verificationStatus,
        waitingWith: isVerified ? 'PGC Committee / PGC Secretariat' : existingCase?.waitingWith,
        paper: paper.copyWith(
          supervisors: supervisors,
          examinerNominees: examiners,
          assessorProposalPool: examiners.where((e) => e.isExternal).toList(),
        ),
      );

      repo.saveCase(updatedGovCase);
      gov_vm.GovernanceViewModel.currentInstance?.reconcileWithApplicationsViewModel(this);
    } catch (e) {
      debugPrint('Error syncing PGR12 case to governance repository: $e');
    }
  }

  /// Completely resets Sazrin's PGR12-1 workflow state to clean simulation state
  void resetSazrinPgr12Workflow() {
    resetSazrinPgr12_1Simulation();
  }
}
