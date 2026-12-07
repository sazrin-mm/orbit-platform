import '../../applications/models/application_models.dart' show ApplicationType;
import 'package:flutter/material.dart';
import '../../../../canonical/services/assessor_appointment_service.dart';
import '../../../../canonical/services/supervision_handoff_execution_service.dart';
import '../../../../shared/services/notifications/orbit_notification_service.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../applications/models/application_models.dart' show ApplicationStage;
import '../../applications/services/application_storage_service.dart';
import '../../applications/view_models/applications_view_model.dart';
import '../../candidate/data/academic_directory_repository.dart';
import '../../workload/data/mock_workload_repository.dart';
import '../../workload/models/workload_data.dart';
import '../data/mock_governance_repository.dart';
import '../models/governance_models.dart';
import '../models/master_committee_paper.dart';
import '../services/archived_committee_paper_service.dart';

/// ViewModel managing state, lifecycle transitions, and automatic paper compilation for ORB-UI-M03.
class GovernanceViewModel extends ChangeNotifier {
  static GovernanceViewModel? _currentInstance;
  static GovernanceViewModel? get currentInstance => _currentInstance;

  GovernanceViewModel({
    MockGovernanceRepository? repository,
    ApplicationsViewModel? applicationsViewModel,
  })  : _repository = repository ?? MockGovernanceRepository() {
    _currentInstance = this;
    _applicationsViewModel = applicationsViewModel;
    _loadInitialData();
    _reconcileSupervisionExecutionOffers();
    MockGovernanceRepository.addStateListener(_onRepositoryStateChanged);
    SupervisionHandoffExecutionService.instance
        .addListener(_onSupervisionExecutionChanged);
  }

  final MockGovernanceRepository _repository;
  ApplicationsViewModel? _applicationsViewModel;

  void setApplicationsViewModel(ApplicationsViewModel vm) {
    _applicationsViewModel = vm;
    reconcileWithApplicationsViewModel(vm);
    notifyListeners();
  }

  ApplicationsViewModel? get applicationsViewModel => _applicationsViewModel;

  void _onRepositoryStateChanged() {
    _cases = _repository.getCases();
    _cycles = _repository.getCycles();
    _masterPapers.removeWhere((key, value) => !value.isLocked);
    notifyListeners();
  }

  @override
  void dispose() {
    if (_currentInstance == this) {
      _currentInstance = null;
    }
    MockGovernanceRepository.removeStateListener(_onRepositoryStateChanged);
    SupervisionHandoffExecutionService.instance
        .removeListener(_onSupervisionExecutionChanged);
    super.dispose();
  }

  bool _isReconcilingSupervisionOffers = false;

  void _onSupervisionExecutionChanged() {
    _reconcileSupervisionExecutionOffers(notify: true);
  }

  void _reconcileSupervisionExecutionOffers({bool notify = false}) {
    if (_isReconcilingSupervisionOffers) return;
    _isReconcilingSupervisionOffers = true;
    try {
      bool updatedAny = false;
      for (final c in List<GovernanceCase>.from(_cases)) {
        if (!SupervisionHandoffExecutionService.isSupervisionGovernanceCase(c)) {
          continue;
        }
        final handoff = c.operationalHandoff;
        if (handoff == null || handoff.tasks.isEmpty) continue;

        // If Step 1 was already completed earlier, ensure the offer is materialized as dispatched
        if (handoff.tasks.first.isCompleted) {
          SupervisionHandoffExecutionService.instance.previewOrSyncFromCase(c);
        }

        // If the incoming supervisor accepted digitally, auto-complete Step 2 & update academic registry
        final acceptedOffer = SupervisionHandoffExecutionService.instance
            .getAcceptedOfferForCandidate(c.candidateId);
        if (acceptedOffer != null &&
            acceptedOffer.governanceCaseId == c.id &&
            handoff.tasks.length >= 2 &&
            !handoff.tasks[1].isCompleted) {
          updateHandoffTaskStatus(
            caseId: c.id,
            taskId: handoff.tasks[1].id,
            isCompleted: true,
            notes: acceptedOffer.signedAuditText ??
                'Digitally accepted by ${acceptedOffer.incomingSupervisorName}. Signed Acceptance Slip (${acceptedOffer.acceptanceSlipRef}) filed in Admin Candidate Folder.',
            actor: acceptedOffer.incomingSupervisorName,
            evidenceReference:
                acceptedOffer.acceptanceSlipRef ?? 'SLIP-SVN-${c.candidateId}',
          );
          _addTimelineEvent(
            caseId: c.id,
            title:
                'Supervision Appointment Accepted & Slip Filed: ${acceptedOffer.incomingSupervisorName}',
            description:
                '${acceptedOffer.incomingSupervisorName} accepted appointment for ${c.candidateName} (${c.candidateId}). Signed Acceptance Slip (${acceptedOffer.acceptanceSlipRef}) filed in Admin Candidate Folder; candidate assigned and outgoing record archived.',
            actor: acceptedOffer.incomingSupervisorName,
            eventType: 'supervision_acceptance_recorded',
            badgeVariant: OrbitBadgeVariant.success,
          );
          updatedAny = true;
        }
      }
      if (updatedAny) {
        MockGovernanceRepository.persistCases(_cases);
        if (notify) notifyListeners();
      }
    } finally {
      _isReconcilingSupervisionOffers = false;
    }
  }

  int _selectedTabIndex = 0;
  String _selectedCycleId = 'pgc_09_2026';
  GovernanceStage? _selectedStageFilter;
  String _searchQuery = '';
  String _facultyFilter = 'All';
  String _applicationTypeFilter = 'All';
  String? _selectedCaseId;
  String? _selectedFaculty;
  String? _selectedMjpauFaculty;
  bool _isDraftSaved = true;
  String _lastSavedStatus = 'All changes saved';

  final Map<String, bool> _facultyMjpauSubmissions = {};
  final Map<String, String> _facultyMjpauPaperVersions = {};

  List<CommitteeCycle> _cycles = [];
  List<GovernanceCase> _cases = [];
  List<MeetingRecord> _meetingRecords = [];
  List<GovernanceTimelineEvent> _timelineEvents = [];
  List<DecisionRecord> _decisionRecords = [];
  List<DecisionCatalogueOption> _decisionCatalogue = [];

  // Getters
  int get selectedTabIndex => _selectedTabIndex;
  String get selectedCycleId => _selectedCycleId;
  GovernanceStage? get selectedStageFilter => _selectedStageFilter;
  String get searchQuery => _searchQuery;
  String get facultyFilter => _facultyFilter;
  String get applicationTypeFilter => _applicationTypeFilter;
  String? get selectedCaseId => _selectedCaseId;
  String? get selectedFaculty => _selectedFaculty;
  String? get selectedMjpauFaculty => _selectedMjpauFaculty;
  bool get isDraftSaved => _isDraftSaved;
  String get lastSavedStatus => _lastSavedStatus;

  void selectFaculty(String? faculty) {
    _selectedFaculty = faculty;
    reconcileWithApplicationsViewModel();
    notifyListeners();
  }

  void selectMjpauFaculty(String? faculty) {
    _selectedMjpauFaculty = faculty;
    notifyListeners();
  }

  List<CommitteeCycle> get cycles => List.unmodifiable(_cycles);
  List<GovernanceCase> get cases => List.unmodifiable(_cases);
  List<MeetingRecord> get meetingRecords => List.unmodifiable(_meetingRecords);
  List<GovernanceTimelineEvent> get timelineEvents => List.unmodifiable(_timelineEvents);
  List<DecisionRecord> get decisionRecords => List.unmodifiable(_decisionRecords);
  List<DecisionCatalogueOption> get decisionCatalogue => List.unmodifiable(_decisionCatalogue);

  CommitteeCycle? get activeCycle {
    final match = _cycles.where((c) => c.id == _selectedCycleId);
    if (match.isNotEmpty) return match.first;
    return _cycles.isNotEmpty ? _cycles.first : null;
  }

  GovernanceCase? get selectedCase {
    if (_selectedCaseId == null) return null;
    final match = _cases.where((c) => c.id == _selectedCaseId);
    return match.isNotEmpty ? match.first : null;
  }

  /// Inserts or updates a case dynamically in the governance repository and triggers UI update.
  void upsertCase(GovernanceCase updatedCase) {
    final idx = _cases.indexWhere((x) => x.id == updatedCase.id);
    if (idx != -1) {
      _cases[idx] = updatedCase;
    } else {
      _cases.insert(0, updatedCase);
    }
    notifyListeners();
  }

  /// Authoritative rule:
  /// eligibleForPgc = application.stage == ApplicationStage.readyForPgc
  ///                  && application.isOumgcVerified == true
  ///                  && validatePgr12StagingPrerequisites(application).isValid;
  ///
  /// Requirement 4: Do not use the existence of a governance record alone as proof of eligibility.
  bool isEligibleForPgc(GovernanceCase? c) {
    if (c == null) return false;
    if (c.isGrandfatheredLegacyCase) return true;

    final appVm = _applicationsViewModel ?? ApplicationsViewModel.currentInstance;
    if (appVm != null) {
      final exactMatch = appVm.applications.where((a) => a.id == c.id).firstOrNull;
      final activeFallback = appVm.applications
          .where((a) =>
              a.candidateId == c.candidateId &&
              a.isActive &&
              a.stage == ApplicationStage.readyForPgc)
          .firstOrNull;
      final app = exactMatch ?? activeFallback;
      if (app != null) {
        if (!appVm.isApplicationEligibleForPgc(app)) {
          return false;
        }
      }
    }

    return (c.stage == GovernanceStage.readyForPgc ||
            c.stage == GovernanceStage.pgcScheduled ||
            c.stage == GovernanceStage.pgcDecisionPending ||
            c.stage == GovernanceStage.readyForMjpau) &&
        c.isOumgcVerified == true &&
        c.isReadyForPgcStaging == true;
  }

  /// Checks eligibility by caseId (even if modern application has not yet been staged into governance)
  bool isCaseIdEligibleForPgc(String? caseId) {
    if (caseId == null) return false;
    final c = _cases.where((item) => item.id == caseId || item.candidateId == caseId).firstOrNull;
    if (c != null) {
      return isEligibleForPgc(c);
    }
    final appVm = _applicationsViewModel ?? ApplicationsViewModel.currentInstance;
    if (appVm != null) {
      final exactMatch = appVm.applications.where((a) => a.id == caseId).firstOrNull;
      final activeFallback = appVm.applications
          .where((a) =>
              a.candidateId == caseId &&
              a.isActive &&
              a.stage == ApplicationStage.readyForPgc)
          .firstOrNull;
      final app = exactMatch ?? activeFallback;
      if (app != null) {
        return appVm.isApplicationEligibleForPgc(app);
      }
    }
    return false;
  }

  /// Evaluates whether the currently selected case is eligible for PGC publication.
  bool get isSelectedCaseEligibleForPgc {
    if (_selectedCaseId == null) return false;
    return isCaseIdEligibleForPgc(_selectedCaseId);
  }

  /// Returns user-facing guidance reason if current selection is ineligible for PGC publication.
  String? get pgcPublicationIneligibilityReason {
    if (_selectedCaseId == null) {
      return 'No application is currently eligible for PGC publication.';
    }
    if (!isSelectedCaseEligibleForPgc) {
      return 'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.';
    }
    return null;
  }

  // Exact 7 Stage Counts for 16 Prototype Cases
  int get countReadyForPgc => _cases.where((c) => c.stage == GovernanceStage.readyForPgc).length;
  int get countPgcScheduled => _cases.where((c) => c.stage == GovernanceStage.pgcScheduled).length;
  int get countPgcDecisionPending => _cases.where((c) => c.stage == GovernanceStage.pgcDecisionPending).length;
  int get countReadyForMjpau => _cases.where((c) => c.isEligibleForMjpauGateway).length;
  int get countMjpauScheduled => _cases.where((c) => c.stage == GovernanceStage.mjpauScheduled).length;
  int get countMjpauDecisionPending => _cases.where((c) => c.stage == GovernanceStage.mjpauDecisionPending).length;
  int get countMjpauApproved => _cases.where((c) => c.stage == GovernanceStage.mjpauApprovedAwaitingExecution).length;
  int get totalCasesCount => _cases.length;

  int _countUniquePgcWorkspaceCasesForFaculty(String faculty) {
    final ids = <String>{
      ...getFacultyCases(faculty).map((c) => c.id),
      ...getFacultyMjpauEligibleCases(faculty).map((c) => c.id),
    };
    return ids.length;
  }

  /// Active case badge count for the top-level PGC Meeting tab:
  /// - When drilled into a specific faculty workspace, reflects the exact unique cases in that faculty's working tabs.
  /// - When on All Faculties Overview, reflects the exact sum across the 5 faculty workspaces.
  int get activePgcTabBadgeCount {
    final fac = _selectedFaculty?.trim();
    if (fac != null && fac.isNotEmpty && fac != 'All') {
      return _countUniquePgcWorkspaceCasesForFaculty(fac);
    }
    return OrbitFaculty.allFaculties.fold<int>(
      0,
      (sum, f) => sum + _countUniquePgcWorkspaceCasesForFaculty(f),
    );
  }

  /// Active case badge count for the top-level MJPAU Meeting tab:
  /// - When drilled into a specific faculty MJPAU workspace, reflects the exact cases listed across its 8 stage tabs.
  /// - When on All Faculties Overview, reflects the exact sum of eligible + in-meeting cases across the 5 faculties.
  int get activeMjpauTabBadgeCount {
    final fac = _selectedMjpauFaculty?.trim();
    if (fac != null && fac.isNotEmpty && fac != 'All') {
      final s = getFacultyMjpauSummary(fac);
      return s.eligibleCasesCount + s.selectedCasesCount;
    }
    return allFacultyMjpauSummaries.fold<int>(
      0,
      (sum, s) => sum + s.eligibleCasesCount + s.selectedCasesCount,
    );
  }

  CommitteeCycle? get activeMjpauCycle {
    if (activeCycle?.committee == CommitteeType.mjpau) {
      return activeCycle;
    }
    final mjpauCycles = _cycles.where((c) => c.committee == CommitteeType.mjpau);
    if (mjpauCycles.isNotEmpty) {
      return mjpauCycles.first;
    }
    return null;
  }

  String get activePgcCycleCode => (activeCycle?.committee == CommitteeType.pgc ? activeCycle?.cycleCode : _cycles.where((c) => c.committee == CommitteeType.pgc).firstOrNull?.cycleCode) ?? 'PGC Cycle 09/2026';
  String get activeMjpauCycleCode => activeMjpauCycle?.cycleCode ?? 'MJPAU Cycle 09/2026';

  // Live PGC Deliberation Progress & Gate Getters (ORB-UI-M03 Revision 04B-R2)
  int get pgcTotalScheduledCases => currentPgcCycleCases.length;
  int get pgcDisposedCasesCount => currentPgcCycleCases.where((c) => c.pgcOutcome != PgcDeliberationOutcome.pending).length;
  int get pgcPendingCasesCount => currentPgcCycleCases.where((c) => c.pgcOutcome == PgcDeliberationOutcome.pending).length;
  double get pgcDeliberationProgressRatio => pgcTotalScheduledCases == 0 ? 0.0 : pgcDisposedCasesCount / pgcTotalScheduledCases;
  bool get isPgcDeliberationClosed {
    final activeCode = activePgcCycleCode;
    final paper = _masterPapers['pgc_$activeCode'] ??
        _masterPapers['pgc_FoE_$activeCode'] ??
        _masterPapers['pgc_PGC Cycle 09/2026'];
    if (paper != null && paper.isLocked) return true;
    final cycle = _cycles.where((c) => c.cycleCode == activeCode || c.cycleCode == 'PGC Cycle 09/2026').firstOrNull;
    if (cycle != null && cycle.status == CycleLifecycleStatus.completed) return true;
    return false;
  }
  bool get isPgcClosurePermitted => pgcPendingCasesCount == 0 && pgcTotalScheduledCases > 0;
  bool get hasGeneratedMjpauDraft =>
      _masterPapers.containsKey('mjpau_$activeMjpauCycleCode') ||
      _masterPapers.keys.any((k) => k.startsWith('mjpau_')) ||
      isPgcDeliberationClosed;

  bool isMjpauDecided({String? cycleCode, String? faculty}) {
    final code = cycleCode ?? activeMjpauCycleCode;
    final paperKey = 'mjpau_$code';
    if (_masterPapers.containsKey(paperKey)) {
      final st = _masterPapers[paperKey]!.status;
      if (st == 'Keputusan MJPAU Direkodkan' || st.startsWith('Approved by MJPAU')) {
        return true;
      }
    }
    if (faculty != null && faculty.trim().isNotEmpty && faculty != 'All') {
      final short = OrbitFaculty.shortName(faculty);
      final facPaper = _masterPapers['mjpau_${short}_$code'];
      if (facPaper != null &&
          (facPaper.status == 'Keputusan MJPAU Direkodkan' ||
              facPaper.status.startsWith('Approved by MJPAU'))) {
        return true;
      }
      final inMeeting = getFacultyMjpauInMeetingCases(faculty, code);
      if (inMeeting.isNotEmpty &&
          inMeeting.every((c) =>
              c.mjpauDecisionSnapshot != null ||
              c.mjpauMinutesRecord != null ||
              c.stage == GovernanceStage.mjpauApprovedAwaitingExecution ||
              c.stage == GovernanceStage.mjpauDeferredRemediation)) {
        return true;
      }
    }
    return false;
  }

  bool isMjpauSubmitted({String? cycleCode}) {
    final code = cycleCode ?? activeMjpauCycleCode;
    final paperKey = 'mjpau_$code';
    if (_masterPapers.containsKey(paperKey)) {
      final status = _masterPapers[paperKey]!.status;
      if (status == 'Submitted to Secretariat' || status == 'Keputusan MJPAU Direkodkan') {
        return true;
      }
    }
    final meetingNum = GovernanceMeetingHelper.formatMeetingNumber(code);
    final hasFacultySubmission = _facultyMjpauSubmissions.entries.any((entry) =>
      (entry.key.contains(code) || entry.key.contains(meetingNum)) && entry.value == true
    );
    if (hasFacultySubmission) return true;

    final hasSubmittedCases = _cases.any((c) {
      final isAssigned = c.assignedCycleCode == code || 
          (c.assignedCycleCode?.contains('MJPAU') == true && GovernanceMeetingHelper.formatMeetingNumber(c.assignedCycleCode!) == meetingNum);
      return isAssigned && (
        c.mjpauSubmissionStatus == 'Submitted to Secretariat' ||
        c.stage == GovernanceStage.mjpauDecisionPending ||
        c.stage == GovernanceStage.mjpauApprovedAwaitingExecution
      );
    });
    if (hasSubmittedCases) return true;

    return false;
  }

  bool get canSubmitToMjpauSecretariat {
    if (!isPgcDeliberationClosed) return false;
    if (!hasGeneratedMjpauDraft) return false;
    if (isMjpauSubmitted() || isMjpauDecided()) return false;
    final mjpauPaper = getMasterPaper(CommitteeType.mjpau);
    if (mjpauPaper.totalCases == 0) return false;
    return supportingEvidenceItems.every((e) => e.isMjpauReady);
  }

  bool get canRecordMjpauOutcome => isMjpauSubmitted();

  int get mjpauApprovedCount => currentMjpauCycleCases.where((c) => c.mjpauSubmissionStatus == 'Diluluskan').length;
  int get mjpauConditionalCount => currentMjpauCycleCases.where((c) => c.mjpauSubmissionStatus.contains('Syarat')).length;
  int get mjpauDeferredCount => currentMjpauCycleCases.where((c) => c.mjpauSubmissionStatus.contains('Ditangguhkan')).length;
  int get mjpauRejectedCount => currentMjpauCycleCases.where((c) => c.mjpauSubmissionStatus.contains('Tidak') || c.mjpauSubmissionStatus.contains('Ditolak')).length;
  int get mjpauHandoffsGeneratedCount => currentMjpauCycleCases.where((c) => c.operationalHandoff != null).length;

  Map<GovernanceStage, int> get stageCounts => {
    GovernanceStage.readyForPgc: countReadyForPgc,
    GovernanceStage.pgcScheduled: countPgcScheduled,
    GovernanceStage.pgcDecisionPending: countPgcDecisionPending,
    GovernanceStage.readyForMjpau: countReadyForMjpau,
    GovernanceStage.mjpauScheduled: countMjpauScheduled,
    GovernanceStage.mjpauDecisionPending: countMjpauDecisionPending,
    GovernanceStage.mjpauApprovedAwaitingExecution: countMjpauApproved,
  };

  // Filtered Queues
  List<GovernanceCase> get readyForPgcCases => _filterList(
    _cases.where((c) =>
      c.stage == GovernanceStage.readyForPgc &&
      (c.isGrandfatheredLegacyCase || (c.isReadyForPgcStaging && c.isOumgcVerified))
    ).toList(),
  );

  List<GovernanceCase> get currentPgcCycleCases {
    final list = _filterList(
      _cases.where((c) =>
        (c.assignedCycleCode == 'PGC Cycle 09/2026' || c.id.startsWith('GOV-PGC-')) &&
        !c.isCircularResolution &&
        (c.isGrandfatheredLegacyCase || (c.isReadyForPgcStaging && c.isOumgcVerified))
      ).toList(),
    );
    list.sort((a, b) => (a.agendaSequence ?? 0).compareTo(b.agendaSequence ?? 0));
    return list;
  }

  List<GovernanceCase> get currentCircularCases {
    final list = _filterList(
      _cases.where((c) =>
        c.isCircularResolution &&
        (c.isGrandfatheredLegacyCase || (c.isReadyForPgcStaging && c.isOumgcVerified))
      ).toList(),
    );
    list.sort((a, b) => (a.agendaSequence ?? 0).compareTo(b.agendaSequence ?? 0));
    return list;
  }

  List<GovernanceCase> get allPgcAgendaCases {
    final list = _filterList(
      _cases.where((c) =>
        (c.assignedCycleCode == 'PGC Cycle 09/2026' || c.id.startsWith('GOV-PGC-') || c.isCircularResolution) &&
        (c.isGrandfatheredLegacyCase || (c.isReadyForPgcStaging && c.isOumgcVerified))
      ).toList(),
    );
    list.sort((a, b) => (a.agendaSequence ?? 0).compareTo(b.agendaSequence ?? 0));
    return list;
  }

  List<GovernanceCase> get readyForMjpauCases => _filterList(
    _cases.where((c) => c.isEligibleForMjpauGateway).toList(),
  );

  List<GovernanceCase> get currentMjpauCycleCases {
    final activeCode = activeMjpauCycleCode;
    final activeMeetingNum = GovernanceMeetingHelper.formatMeetingNumber(activeCode);

    final list = _filterList(
      _cases.where((c) {
        final isMjpauAssigned = c.assignedCycleCode?.toUpperCase().contains('MJPAU') ?? false;
        if (c.assignedCycleCode == activeCode ||
            (isMjpauAssigned &&
                GovernanceMeetingHelper.formatMeetingNumber(c.assignedCycleCode!) == activeMeetingNum)) {
          return true;
        }
        if (c.proposedCycleCode == activeCode &&
            (c.stage == GovernanceStage.mjpauScheduled ||
                c.stage == GovernanceStage.mjpauDecisionPending ||
                c.stage == GovernanceStage.mjpauApprovedAwaitingExecution)) {
          return true;
        }
        if (c.assignedCycleCode == 'PGC Cycle 09/2026' || c.id.startsWith('GOV-PGC-')) {
          if (isPgcDeliberationClosed && c.isReadyForMjpau) {
            return true;
          }
        }
        return false;
      }).toList(),
    );
    list.sort((a, b) => (a.agendaSequence ?? 0).compareTo(b.agendaSequence ?? 0));
    return list;
  }

  /// Returns all cases eligible for decision recording in [RecordMjpauOutcomeModal]
  /// without interference from global faculty/search filters, optionally scoped by [facultyFilter].
  List<GovernanceCase> getMjpauCasesForOutcomeModal({
    String? cycleCode,
    String? facultyFilter,
  }) {
    final activeCode = (cycleCode != null && cycleCode.trim().isNotEmpty)
        ? cycleCode.trim()
        : activeMjpauCycleCode;
    final activeMeetingNum = GovernanceMeetingHelper.formatMeetingNumber(activeCode);

    final isFacultyScoped = facultyFilter != null &&
        facultyFilter.trim().isNotEmpty &&
        facultyFilter != 'All';

    // Once a faculty MJPAU paper has concluded and all in-meeting decisions are recorded & locked,
    // the Outcome Modal docket for that faculty must be empty (do not pull unscheduled Ready-for-MJPAU cases).
    if (isFacultyScoped && isMjpauDecided(cycleCode: activeCode, faculty: facultyFilter)) {
      return const [];
    }

    final list = _cases.where((c) {
      if (isFacultyScoped &&
          !OrbitFaculty.matches(c.faculty, facultyFilter) &&
          !OrbitFaculty.matches(c.facultyShort, facultyFilter)) {
        return false;
      }

      // Exclude cases whose official MJPAU minutes decision has ALREADY been recorded & locked
      if (c.mjpauMinutesRecord != null ||
          c.stage == GovernanceStage.mjpauApprovedAwaitingExecution ||
          c.stage == GovernanceStage.mjpauDeferredRemediation) {
        return false;
      }

      final isMjpauAssigned = c.assignedCycleCode?.toUpperCase().contains('MJPAU') ?? false;
      final assignedMatches = c.assignedCycleCode == activeCode ||
          (isMjpauAssigned &&
              GovernanceMeetingHelper.formatMeetingNumber(c.assignedCycleCode!) == activeMeetingNum);
      final proposedMatches = c.proposedCycleCode == activeCode &&
          (c.stage == GovernanceStage.mjpauScheduled ||
              c.stage == GovernanceStage.mjpauDecisionPending);
      final pgcClosedReady = !isFacultyScoped &&
          (c.assignedCycleCode == 'PGC Cycle 09/2026' || c.id.startsWith('GOV-PGC-')) &&
          isPgcDeliberationClosed &&
          c.isReadyForMjpau;

      return assignedMatches || proposedMatches || pgcClosedReady;
    }).toList();

    list.sort((a, b) => (a.agendaSequence ?? 0).compareTo(b.agendaSequence ?? 0));
    return list;
  }

  List<GovernanceCase> get decisionsAndHandoffsCases => _filterList(
    _cases.where((c) => c.operationalHandoff != null || c.stage == GovernanceStage.mjpauApprovedAwaitingExecution).toList(),
  );

  List<GovernanceCase> get activeFilteredCases {
    List<GovernanceCase> baseList = _cases;
    if (_selectedStageFilter != null) {
      if (_selectedStageFilter == GovernanceStage.readyForMjpau) {
        baseList = baseList.where((c) => c.isEligibleForMjpauGateway).toList();
      } else {
        baseList = baseList.where((c) => c.stage == _selectedStageFilter).toList();
      }
    }
    return _filterList(baseList);
  }

  // PGC Member Pre-Meeting Feedback & Endorsement Registry
  final Map<String, List<String>> _pgcMemberFeedback = {};
  final Map<String, List<String>> _pgcPaperFeedback = {};
  final Set<String> _pgcEndorsedCaseIds = {};

  List<String> getPgcMemberFeedbackForCase(String caseId) => _pgcMemberFeedback[caseId] ?? [];
  List<String> getPgcPaperFeedback(String faculty, String cycleCode) {
    final key = '${OrbitFaculty.shortName(faculty)}_$cycleCode';
    return _pgcPaperFeedback[key] ?? [];
  }
  bool isCaseEndorsedByPgcMember(String caseId) => _pgcEndorsedCaseIds.contains(caseId);

  void recordPgcMemberSupport(String caseId, String memberName) {
    _pgcEndorsedCaseIds.add(caseId);
    final list = _pgcMemberFeedback.putIfAbsent(caseId, () => []);
    list.add('Disokong oleh $memberName pada ${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}');
    notifyListeners();
  }

  void recordPgcPaperFullSupport(String faculty, String cycleCode, String memberName, List<String> caseIds) {
    for (final id in caseIds) {
      _pgcEndorsedCaseIds.add(id);
      final list = _pgcMemberFeedback.putIfAbsent(id, () => []);
      list.add('Disokong (Seluruh Kertas Kerja) oleh $memberName pada ${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')} (Resolusi Edaran)');
    }
    final key = '${OrbitFaculty.shortName(faculty)}_$cycleCode';
    final pList = _pgcPaperFeedback.putIfAbsent(key, () => []);
    pList.add('PENGESAHAN KERTAS KERJA: Kertas Kerja dan kesemua perakuan di Lampiran 1 DISOKONG PENUH oleh $memberName.');
    notifyListeners();
  }

  void submitPgcMemberCaseFeedback(String caseId, String memberName, String comment) {
    if (comment.trim().isEmpty) return;
    final list = _pgcMemberFeedback.putIfAbsent(caseId, () => []);
    list.add('$memberName: "$comment"');
    notifyListeners();
  }

  void submitPgcPaperFeedback(String faculty, String cycleCode, String memberName, String comment) {
    if (comment.trim().isEmpty) return;
    final key = '${OrbitFaculty.shortName(faculty)}_$cycleCode';
    final list = _pgcPaperFeedback.putIfAbsent(key, () => []);
    list.add('$memberName: "$comment"');
    notifyListeners();
  }

  void _loadInitialData() {
    _cycles = List<CommitteeCycle>.from(_repository.getCycles());
    _cases = List<GovernanceCase>.from(_repository.getCases()).map((c) {
      if (c.operationalHandoff != null) {
        final handoff = c.operationalHandoff!;
        final isPgr12 = c.applicationType.toUpperCase().contains('PGR12') ||
            c.applicationType.toUpperCase().contains('PROPOSAL') ||
            c.applicationType.toUpperCase().contains('VIVA') ||
            c.applicationType.toUpperCase().contains('ASSESSOR') ||
            c.applicationType.toUpperCase().contains('EXAMINER');

        if (isPgr12 &&
            (handoff.panelTracking == null || handoff.panelTracking!.members.isEmpty) &&
            c.paper.examinerNominees.isNotEmpty) {
          final members = c.paper.examinerNominees
              .where((nom) => !nom.isNotApplicable)
              .map((nom) {
            return MemberExecutionRecord(
              nomineeId: nom.id ?? nom.name,
              displayName: nom.name,
              role: nom.role,
              isExternal: nom.isExternal,
              appointmentStatus: NomineeAppointmentStatus.notReady,
              coiStatus: NomineeCoiStatus.pendingDeclaration,
            );
          }).toList();

          final tracking = PanelExecutionTracking(members: members);
          final updatedHandoff = handoff.copyWith(panelTracking: tracking);
          return c.copyWith(
            operationalHandoff: updatedHandoff,
            panelTracking: tracking,
          );
        }
      }
      return c;
    }).toList();
    _meetingRecords = List<MeetingRecord>.from(_repository.getMeetingRecords());
    _timelineEvents = List<GovernanceTimelineEvent>.from(_repository.getTimelineEvents());
    _decisionCatalogue = List<DecisionCatalogueOption>.from(_repository.getDecisionCatalogue());

    // Initialize default decision records
    _decisionRecords = [
      const DecisionRecord(
        id: 'DEC-001',
        committee: CommitteeType.mjpau,
        cycleCode: 'MJPAU Cycle 03/2026',
        caseId: 'GOV-APP-001',
        candidateName: 'Zulfaqar bin Osman',
        candidateId: 'CAND-8805',
        applicationType: 'PGR01 Supervisor Nomination',
        decisionOutcome: 'Approved',
        decisionNotes: 'Supervisory appointment approved without conditions.',
        decisionDate: '12 Sep 2026',
        recordedBy: 'Puan Roslina (Senior Governance Officer)',
        verifiedBy: 'Prof. Dato’ Dr. Mansor Fadzil (Chair)',
        effectiveStatus: 'Approved — Routed to Operational Handoff',
        nextStage: GovernanceStage.mjpauApprovedAwaitingExecution,
      ),
      const DecisionRecord(
        id: 'DEC-002',
        committee: CommitteeType.mjpau,
        cycleCode: 'MJPAU Cycle 03/2026',
        caseId: 'GOV-APP-002',
        candidateName: 'Fatimah binti Hassan',
        candidateId: 'CAND-8812',
        applicationType: 'PGR12-1 Proposal Defence Application',
        decisionOutcome: 'Approved',
        decisionNotes: 'External and Internal Assessor appointments approved.',
        decisionDate: '12 Sep 2026',
        recordedBy: 'Puan Roslina',
        verifiedBy: 'Prof. Dato’ Dr. Mansor Fadzil',
        effectiveStatus: 'Approved — Routed to Operational Handoff',
        nextStage: GovernanceStage.mjpauApprovedAwaitingExecution,
      ),
    ];
    reconcileWithApplicationsViewModel();
  }

  List<ExaminerNominee> _buildReconciledNominees(
    dynamic app, {
    List<ExaminerNominee>? existingNominees,
    required String canonicalFaculty,
  }) {
    final mapped = app.nominees.map<ExaminerNominee>((n) => ExaminerNominee(
          name: n.name,
          role: n.role,
          institution: n.institution,
          designation: n.designation,
          qualification: n.qualification,
          expertise: n.expertise,
          isExternal: n.isExternal,
          appointmentSource: 'CADANGAN PENYELIA',
          nominationStatus: 'DICADANGKAN OLEH PENYELIA',
          cvVersion: 'CV V01',
          cvUrl: n.cvFileName ??
              (n.name.contains('Zabidi')
                  ? 'CV_PROF DR AHMAD ZABIDI ABDUL RAZAK.pdf'
                  : 'Prof_Dr_Zulkifli_Rahman_CV_2026.pdf'),
          cvVerificationStatus: n.isCvAttached ? 'CV Verified' : 'Pending',
        )).toList();

    final result = mapped.isNotEmpty
        ? List<ExaminerNominee>.from(mapped)
        : (existingNominees ?? const <ExaminerNominee>[])
            .map((n) => n.nominationStatus == 'DIPERAKUKAN PGC'
                ? n.copyWith(nominationStatus: 'DICADANGKAN OLEH PENYELIA')
                : n)
            .toList();

    final isPgr12 = app.applicationType == ApplicationType.pgr12_1ProposalDefence;
    final hasInternal = result.any((n) => !n.isExternal);
    if (isPgr12 && !hasInternal) {
      final preservedInternal = (existingNominees ?? const <ExaminerNominee>[])
          .where((n) => !n.isExternal)
          .toList();
      if (preservedInternal.isNotEmpty) {
        result.insertAll(0, preservedInternal);
      } else if (OrbitFaculty.matches(canonicalFaculty, 'FBM') ||
          app.id == 'APP-2026-SAZRIN-PGR12-1') {
        result.insert(
          0,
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
            cvVersion: 'CV V01',
            cvVerificationStatus: 'CV Verified',
          ),
        );
      }
    }
    return result;
  }

  /// Reconciles applications that are readyForPgc into the governance repository and cases table.
  /// Ensures exactly one governance record exists for each ready application (e.g. APP-2026-SAZRIN-PGR12-1)
  /// with stage: readyForPgc, isOumgcVerified: true, isReadyForPgcStaging: true, readiness: Ready for Staging,
  /// waitingWith: PGC Committee / PGC Secretariat.
  void reconcileWithApplicationsViewModel([ApplicationsViewModel? externalVm]) {
    final appVm = externalVm ?? _applicationsViewModel ?? ApplicationsViewModel.currentInstance;
    if (appVm == null) return;

    if (ApplicationStorageService.isSazrinSimulationReset()) {
      _cases.removeWhere((c) =>
          c.id == 'APP-2026-SAZRIN-PGR12-1' ||
          (c.candidateId == 'CGS-2026-PROP' &&
              (c.applicationType.contains('PGR12') || c.applicationType.contains('Proposal'))));
    }

    final readyApps = appVm.applications
        .where((a) => a.stage == ApplicationStage.readyForPgc && a.isActive)
        .toList();

    bool anyChanged = false;

    for (final app in readyApps) {
      if (app.applicationType == ApplicationType.pgr12_1ProposalDefence) {
        final progUpper = app.programme.toUpperCase();
        final isPhd = progUpper.contains('PHD') || progUpper.contains('DOCTOR OF PHILOSOPHY');
        final requiredExternal = isPhd ? 3 : 2;
        final externalCount = app.nominees.where((n) => n.isExternal).length;
        if (externalCount < requiredExternal) {
          continue; // Gate: PhD requires at least 3 external assessor nominees. Doctoral (EDD, DN, DBA) requires at least 2.
        }
      }

      final existingIdx = _cases.indexWhere((c) =>
          c.id == app.id ||
          (c.candidateId == app.candidateId &&
              (c.applicationType.contains('PGR12') || c.applicationType.contains('Proposal'))));

      if (existingIdx != -1) {
        final existing = _cases[existingIdx];
        final hasProgressedInGovernance =
            existing.stage != GovernanceStage.readyForPgc ||
            existing.circularResolution != null ||
            existing.pgcDecisionSnapshot != null ||
            existing.mjpauDecisionSnapshot != null ||
            existing.operationalHandoff != null;
        if (hasProgressedInGovernance) {
          continue;
        }
        final rawFaculty = app.faculty.trim().toLowerCase();
        final rawProg = app.programme.trim().toLowerCase();
        final String canonicalFac;
        final String canonicalPd;
        if (rawFaculty.contains('education') || rawProg.contains('education') || rawFaculty.contains('foe')) {
          canonicalFac = 'Faculty of Education (FoE)';
          canonicalPd = 'Assoc. Prof. Dr. Harvinder Kaur (Program Director)';
        } else if (rawFaculty.contains('computing') || rawProg.contains('information technology') || rawProg.contains('data analytics') || rawFaculty.contains('fca')) {
          canonicalFac = 'Faculty of Computing and Analytics (FCA)';
          canonicalPd = 'Assoc. Prof. Dr. Wong (Program Director)';
        } else if (rawFaculty.contains('technology') || rawProg.contains('science') || rawProg.contains('nursing') || rawFaculty.contains('ftas')) {
          canonicalFac = 'Faculty of Technology & Applied Sciences (FTAS)';
          canonicalPd = 'Dr. Zulkifli bin Rahman (Program Director)';
        } else if (rawFaculty.contains('social') || rawProg.contains('arts') || rawFaculty.contains('fssh')) {
          canonicalFac = 'Faculty of Social Sciences & Humanities (FSSH)';
          canonicalPd = 'Dr. Faridah binti Ahmad (Program Director)';
        } else {
          canonicalFac = 'Faculty of Business and Management (FBM)';
          canonicalPd = 'Dr. Nusrah binti Samat (Program Director)';
        }

        final facultyMismatched = existing.faculty != canonicalFac;
        final hasPrematureEndorsement = existing.pgcOutcome == PgcDeliberationOutcome.pending &&
            (existing.paper.assessorProposalPool.any((n) => n.nominationStatus == 'DIPERAKUKAN PGC') ||
             existing.paper.examinerNominees.any((n) => n.isExternal && n.nominationStatus == 'DIPERAKUKAN PGC'));

        final shouldUpdate = existing.stage != GovernanceStage.readyForPgc ||
            existing.readiness != 'Ready for Staging' ||
            existing.isOumgcVerified != true ||
            existing.isReadyForPgcStaging != true ||
            existing.waitingWith != 'PGC Committee / PGC Secretariat' ||
            facultyMismatched ||
            hasPrematureEndorsement;

        if (shouldUpdate) {
          final updated = existing.copyWith(
            faculty: canonicalFac,
            stage: GovernanceStage.readyForPgc,
            verificationStatus: '100% Verified in M02',
            readiness: 'Ready for Staging',
            waitingWith: 'PGC Committee / PGC Secretariat',
            oumgcVerification: existing.oumgcVerification?.copyWith(
                  status: OumgcVerificationStatus.verifiedReadyForPgc,
                  isReadyForPgc: true,
                ) ??
                const OumgcVerificationRecord(
                  verifierName: 'Prototype Manager / OUMGC',
                  verifiedAt: '14 Oct 2026',
                  status: OumgcVerificationStatus.verifiedReadyForPgc,
                  isReadyForPgc: true,
                  notes: 'Administrative checks verified. Ready for PGC staging.',
                ),
            pdEndorsement: (existing.pdEndorsement != null && !facultyMismatched)
                ? existing.pdEndorsement
                : ProgramDirectorEndorsementRecord(
                    endorserName: canonicalPd,
                    endorserRole: 'Program Director',
                    programme: app.programme,
                    faculty: canonicalFac,
                    endorsedAt: '14 Oct 2026',
                    status: PdEndorsementStatus.pdEndorsed,
                    comments: 'Candidate meets all readiness criteria and research proposal is endorsed.',
                  ),
            paper: existing.paper.copyWith(
              faculty: canonicalFac,
              facultyRecommendation: '$canonicalFac endorsed for PGC staging.',
              supervisors: app.supervisors.isNotEmpty
                  ? app.supervisors.map<AcademicSupervisor>((s) => AcademicSupervisor(
                      name: s.name,
                      role: s.role,
                      affiliation: s.affiliation,
                      institutionName: s.institutionName ?? 'Open University Malaysia',
                      email: s.email ?? '',
                      qualification: s.qualification,
                      expertiseKeywords: s.expertiseKeywords,
                      mainSupervisionCount: s.mainSupervisionCount,
                      coSupervisionCount: s.coSupervisionCount,
                    )).toList()
                  : existing.paper.supervisors,
              examinerNominees: _buildReconciledNominees(
                app,
                existingNominees: existing.paper.examinerNominees,
                canonicalFaculty: canonicalFac,
              ),
              assessorProposalPool: app.nominees.where((n) => n.isExternal).isNotEmpty
                  ? app.nominees.where((n) => n.isExternal).map<ExaminerNominee>((n) => ExaminerNominee(
                      name: n.name,
                      role: n.role,
                      institution: n.institution,
                      designation: n.designation,
                      qualification: n.qualification,
                      expertise: n.expertise,
                      isExternal: n.isExternal,
                      appointmentSource: 'CADANGAN PENYELIA',
                      nominationStatus: 'DICADANGKAN OLEH PENYELIA',
                      cvVersion: 'CV V01',
                      cvUrl: n.cvFileName ??
                          (n.name.contains('Zabidi')
                              ? 'CV_PROF DR AHMAD ZABIDI ABDUL RAZAK.pdf'
                              : 'Prof_Dr_Zulkifli_Rahman_CV_2026.pdf'),
                      cvVerificationStatus: n.isCvAttached ? 'CV Verified' : 'Pending',
                    )).toList()
                  : existing.paper.assessorProposalPool
                      .map((n) => n.nominationStatus == 'DIPERAKUKAN PGC'
                          ? n.copyWith(nominationStatus: 'DICADANGKAN OLEH PENYELIA')
                          : n)
                      .toList(),
              researchAbstract: (existing.paper.researchAbstract != null && existing.paper.researchAbstract!.isNotEmpty)
                  ? existing.paper.researchAbstract
                  : (app.candidateName.toLowerCase().contains('kavitha')
                      ? 'This study investigates the strategic determinants and performance implications of corporate governance mechanisms and ESG (Environmental, Social, and Governance) compliance among listed maritime logistics companies across ASEAN economies. Utilizing a mixed-methods empirical framework combining panel data econometrics and governance structural modeling, the research evaluates board oversight, risk mitigation, and sustainable corporate performance in compliance with emerging ASEAN maritime regulatory standards.'
                      : (app.candidateName.toLowerCase().contains('siti sarah')
                          ? 'This research investigates the development and empirical evaluation of a hybrid microlearning pedagogical framework tailored for technical and vocational education (TVET) institutions in Malaysia. The study employs design-based research methodology across modular blended cohorts to evaluate cognitive retention and workplace competency development.'
                          : (app.candidateName.toLowerCase().contains('ahmad razak') || app.candidateId.contains('8819')
                              ? 'This doctoral study examines the relationship between transformational school leadership, teacher digital pedagogical competencies, and student achievement within smart classroom ecosystems in Malaysian public secondary schools. An explanatory sequential mixed-methods design evaluates leadership practices that foster digital instructional adoption.'
                              : null))),
            ),
          );
          _cases[existingIdx] = updated;
          _repository.saveCase(updated);
          anyChanged = true;
        }
      } else {
        // Create new governance case with authentic faculty and programme director resolution
        final rawFaculty = app.faculty.trim().toLowerCase();
        final rawProg = app.programme.trim().toLowerCase();

        final String facultyName;
        final String pdName;
        if (rawFaculty.contains('education') || rawProg.contains('education') || rawFaculty.contains('foe')) {
          facultyName = 'Faculty of Education (FoE)';
          pdName = 'Assoc. Prof. Dr. Harvinder Kaur (Program Director)';
        } else if (rawFaculty.contains('computing') || rawProg.contains('information technology') || rawProg.contains('data analytics') || rawFaculty.contains('fca')) {
          facultyName = 'Faculty of Computing and Analytics (FCA)';
          pdName = 'Assoc. Prof. Dr. Wong (Program Director)';
        } else if (rawFaculty.contains('technology') || rawProg.contains('science') || rawProg.contains('nursing') || rawFaculty.contains('ftas')) {
          facultyName = 'Faculty of Technology & Applied Sciences (FTAS)';
          pdName = 'Dr. Zulkifli bin Rahman (Program Director)';
        } else if (rawFaculty.contains('social') || rawProg.contains('arts') || rawFaculty.contains('fssh')) {
          facultyName = 'Faculty of Social Sciences & Humanities (FSSH)';
          pdName = 'Dr. Faridah binti Ahmad (Program Director)';
        } else {
          facultyName = 'Faculty of Business and Management (FBM)';
          pdName = 'Dr. Nusrah binti Samat (Program Director)';
        }

        final isViva = app.applicationType.name.toLowerCase().contains('viva') || app.applicationType.formCode == 'PGR12-2';
        final appCode = isViva ? 'PGR12-2' : 'PGR12-1';
        final appTitle = isViva
            ? 'PGR12-2 Viva Voce Application'
            : 'PGR12-1 Proposal Defence Application';
        final paperDocTitle = isViva
            ? 'Kertas Cadangan Pelantikan Panel Pemeriksa Viva Voce'
            : 'Kertas Cadangan Pelantikan Panel Penilai Proposal Defence';

        final String abstractText;
        if (app.candidateName.toLowerCase().contains('kavitha') || app.candidateId.contains('3321')) {
          abstractText =
              'This study investigates the strategic determinants and performance implications of corporate governance mechanisms and ESG (Environmental, Social, and Governance) compliance among listed maritime logistics companies across ASEAN economies. Utilizing a mixed-methods empirical framework combining panel data econometrics and governance structural modeling, the research evaluates board oversight, risk mitigation, and sustainable corporate performance in compliance with emerging ASEAN maritime regulatory standards.';
        } else if (app.candidateName.toLowerCase().contains('siti sarah') || app.candidateId.contains('4412')) {
          abstractText =
              'This research investigates the development and empirical evaluation of a hybrid microlearning pedagogical framework tailored for technical and vocational education (TVET) institutions in Malaysia. The study employs design-based research methodology across modular blended cohorts to evaluate cognitive retention and workplace competency development.';
        } else if (app.candidateName.toLowerCase().contains('ahmad razak') || app.candidateId.contains('8819')) {
          abstractText =
              'This doctoral study examines the relationship between transformational school leadership, teacher digital pedagogical competencies, and student achievement within smart classroom ecosystems in Malaysian public secondary schools. An explanatory sequential mixed-methods design evaluates leadership practices that foster digital instructional adoption.';
        } else {
          abstractText =
              'This postgraduate research study investigates the core conceptual framework, methodology, and empirical evaluation of ${app.titleControl.approvedTitle}. The investigation incorporates rigorous theoretical foundations and multi-phase empirical data collection aligned with OUM postgraduate guidelines.';
        }

        final newCase = GovernanceCase(
          id: app.id,
          candidateId: app.candidateId,
          candidateName: app.candidateName,
          programme: app.programme,
          faculty: facultyName,
          applicationType: appCode,
          orbitCaseRef: app.orbitCaseRef,
          submissionDate: app.submittedDate,
          stage: GovernanceStage.readyForPgc,
          verificationStatus: '100% Verified in M02',
          currentOwner: app.ownership.primaryOwner.isNotEmpty ? app.ownership.primaryOwner : 'Prototype Manager / OUMGC',
          backupOwner: app.ownership.backupOwner.isNotEmpty ? app.ownership.backupOwner : 'Prototype Staff B',
          team: app.ownership.team.isNotEmpty ? app.ownership.team : 'OUMGC Academic Governance',
          managerOversight: app.ownership.managerOversight.isNotEmpty ? app.ownership.managerOversight : 'Prototype Manager (OUMGC)',
          ageDays: app.ageDays,
          proposedCycleCode: app.targetPgcCycle.isNotEmpty ? app.targetPgcCycle : 'PGC Cycle 09/2026',
          readiness: 'Ready for Staging',
          waitingWith: 'PGC Committee / PGC Secretariat',
          pdEndorsement: ProgramDirectorEndorsementRecord(
            endorserName: pdName,
            endorserRole: 'Program Director',
            programme: app.programme,
            faculty: facultyName,
            endorsedAt: '14 Oct 2026',
            status: PdEndorsementStatus.pdEndorsed,
            comments: 'Candidate meets all readiness criteria and dossier is endorsed for committee presentation.',
          ),
          oumgcVerification: const OumgcVerificationRecord(
            verifierName: 'Prototype Manager / OUMGC',
            verifiedAt: '14 Oct 2026',
            status: OumgcVerificationStatus.verifiedReadyForPgc,
            isReadyForPgc: true,
            notes: 'Administrative checks verified. Ready for PGC staging.',
          ),
          paper: CommitteePaper(
            caseId: app.id,
            candidateName: app.candidateName,
            candidateId: app.candidateId,
            programme: app.programme,
            faculty: facultyName,
            applicationType: appTitle,
            paperTitle: paperDocTitle,
            approvedResearchTitle: app.titleControl.approvedTitle,
            researchAbstract: abstractText,
            supervisors: app.supervisors.map<AcademicSupervisor>((s) => AcademicSupervisor(
              name: s.name,
              role: s.role,
              affiliation: s.affiliation,
              institutionName: s.institutionName ?? 'Open University Malaysia',
              email: s.email ?? '',
              qualification: s.qualification,
              expertiseKeywords: s.expertiseKeywords,
              mainSupervisionCount: s.mainSupervisionCount,
              coSupervisionCount: s.coSupervisionCount,
            )).toList(),
            examinerNominees: _buildReconciledNominees(
              app,
              canonicalFaculty: facultyName,
            ),
            assessorProposalPool: app.nominees.where((n) => n.isExternal).map<ExaminerNominee>((n) => ExaminerNominee(
              name: n.name,
              role: n.role,
              institution: n.institution,
              designation: n.designation,
              qualification: n.qualification,
              expertise: n.expertise,
              isExternal: n.isExternal,
              appointmentSource: 'CADANGAN PENYELIA',
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              cvVersion: 'CV V01',
              cvUrl: n.cvFileName ??
                  (n.name.contains('Zabidi')
                      ? 'CV_PROF DR AHMAD ZABIDI ABDUL RAZAK.pdf'
                      : 'Prof_Dr_Zulkifli_Rahman_CV_2026.pdf'),
              cvVerificationStatus: n.isCvAttached ? 'CV Verified' : 'Pending',
            )).toList(),
            academicJustification: 'Proposal completed with thorough literature synthesis and rigorous methodology.',
            facultyRecommendation: '$facultyName endorsed for PGC staging.',
            administrativeVerification: 'Assessor COI cleared. Turnitin similarity ${app.turnitinSimilarity}% compliant.',
            governanceRemarks: 'All M02 checkpoints cleared.',
            version: 'V01',
            status: 'Draft',
            generatedDate: '${app.submittedDate}, 11:00 AM',
          ),
        );
        _cases.add(newCase);
        _repository.saveCase(newCase);
        anyChanged = true;
      }
    }

    if (anyChanged) {
      notifyListeners();
    }
  }

  List<GovernanceCase> _filterList(List<GovernanceCase> list) {
    return list.where((c) {
      if (_facultyFilter != 'All' && !c.faculty.contains(_facultyFilter)) return false;
      if (_applicationTypeFilter != 'All' && !c.applicationType.contains(_applicationTypeFilter)) return false;
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final match = c.candidateName.toLowerCase().contains(query) ||
            c.candidateId.toLowerCase().contains(query) ||
            c.programme.toLowerCase().contains(query) ||
            c.orbitCaseRef.toLowerCase().contains(query) ||
            c.paper.approvedResearchTitle.toLowerCase().contains(query);
        if (!match) return false;
      }
      return true;
    }).toList();
  }

  void reloadData() {
    _loadInitialData();
    notifyListeners();
  }

  // State Mutators
  void selectTab(int index) {
    _selectedTabIndex = index;
    notifyListeners();
  }

  void selectCycle(String cycleId) {
    _selectedCycleId = cycleId;
    notifyListeners();
  }

  void filterByStage(GovernanceStage? stage) {
    _selectedStageFilter = stage;
    if (stage != null) {
      switch (stage) {
        case GovernanceStage.readyForPgc:
        case GovernanceStage.pgcScheduled:
        case GovernanceStage.pgcDecisionPending:
          _selectedTabIndex = 1; // PGC Cycle
          break;
        case GovernanceStage.readyForMjpau:
        case GovernanceStage.mjpauScheduled:
        case GovernanceStage.mjpauDecisionPending:
        case GovernanceStage.mjpauDeferredRemediation:
          _selectedTabIndex = 2; // MJPAU Cycle
          break;
        case GovernanceStage.mjpauApprovedAwaitingExecution:
          _selectedTabIndex = 4; // Decisions & Handoffs
          break;
      }
    }
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setFacultyFilter(String faculty) {
    _facultyFilter = faculty;
    notifyListeners();
  }

  void setApplicationTypeFilter(String type) {
    _applicationTypeFilter = type;
    notifyListeners();
  }

  void selectCase(String? caseId) {
    _selectedCaseId = caseId;
    notifyListeners();
  }

  /// Schedules an individual case into a PGC meeting cycle.
  void schedulePgcMeeting({
    required String caseId,
    required String cycleCode,
  }) {
    final c = _cases.firstWhere(
      (item) => item.id == caseId,
      orElse: () => throw StateError(
        'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.',
      ),
    );
    if (!isEligibleForPgc(c)) {
      throw StateError(
        'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.',
      );
    }
    addCasesToPgcCycle([caseId], cycleCode);
  }

  // Action: Add cases from Ready for PGC into Current PGC Cycle
  void addCasesToPgcCycle(List<String> caseIds, String cycleCode) {
    for (final id in caseIds) {
      final c = _cases.firstWhere(
        (caseItem) => caseItem.id == id,
        orElse: () => throw StateError(
          'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.',
        ),
      );
      if (!isEligibleForPgc(c)) {
        throw StateError(
          'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.',
        );
      }
      final guard = GovernanceGatekeeper.canTransition(c, GovernanceStage.pgcScheduled);
      if (!guard.isAllowed) {
        throw StateError(
          'PGC Staging Hard Gate Violation: Cannot stage case ${c.id} (${c.candidateName}) into $cycleCode: ${guard.reason}',
        );
      }
    }

    final updatedList = <GovernanceCase>[];
    int nextSeq = currentPgcCycleCases.length + 1;

    for (final c in _cases) {
      if (caseIds.contains(c.id)) {
        final updatedCase = c.copyWith(
          stage: GovernanceStage.pgcScheduled,
          assignedCycleCode: cycleCode,
          agendaSequence: nextSeq++,
          readiness: 'Agenda Ready (V01)',
          paper: c.paper.copyWith(
            status: 'Ready for Finalisation',
            paperTitle: 'Kertas Bil. ${nextSeq - 1}/09/2026: ${c.paper.paperTitle}',
          ),
        );
        updatedList.add(updatedCase);
        _addTimelineEvent(
          caseId: c.id,
          title: 'Added to PGC Cycle',
          description: 'Case added to $cycleCode as Agenda #${nextSeq - 1}. Paper draft staged.',
          actor: 'Encik Hafiz bin Yusof (Secretariat)',
          eventType: 'cycle_stage',
          badgeVariant: OrbitBadgeVariant.primary,
        );
      } else {
        updatedList.add(c);
      }
    }

    _cases = updatedList;
    _syncCycleCaseCount(cycleCode);
    MockGovernanceRepository.persistCases(_cases);
    notifyListeners();
  }

  // Action: Reorder PGC Agenda Sequence
  void reorderPgcAgenda(int oldIndex, int newIndex) {
    final pgcList = currentPgcCycleCases;
    if (oldIndex < 0 || oldIndex >= pgcList.length || newIndex < 0 || newIndex >= pgcList.length) return;

    final item = pgcList.removeAt(oldIndex);
    pgcList.insert(newIndex, item);

    // Update sequence numbers
    final updatedList = <GovernanceCase>[];
    for (final c in _cases) {
      final pgcIndex = pgcList.indexWhere((p) => p.id == c.id);
      if (pgcIndex != -1) {
        updatedList.add(c.copyWith(agendaSequence: pgcIndex + 1));
      } else {
        updatedList.add(c);
      }
    }
    _cases = updatedList;
    notifyListeners();
  }

  // Action: Add cases from Ready for MJPAU into Current MJPAU Cycle with Hard Gate Validation
  bool addCasesToMjpauCycle(List<String> caseIds, String cycleCode) {
    for (final id in caseIds) {
      final c = _cases.firstWhere(
        (caseItem) => caseItem.id == id,
        orElse: () => throw StateError('Case $id not found in governance repository'),
      );
      final guard = GovernanceGatekeeper.canTransition(c, GovernanceStage.mjpauScheduled);
      if (!guard.isAllowed) {
        throw StateError(
          'MJPAU Staging Hard Gate Violation: Case ${c.id} (${c.candidateName}) '
          'cannot enter MJPAU: ${guard.reason}',
        );
      }
    }

    final updatedList = <GovernanceCase>[];
    int nextSeq = currentMjpauCycleCases.length + 1;
    bool anyAdded = false;

    for (final c in _cases) {
      if (caseIds.contains(c.id)) {
        final updatedCase = c.copyWith(
          stage: GovernanceStage.mjpauScheduled,
          assignedCycleCode: cycleCode,
          proposedCycleCode: cycleCode,
          agendaSequence: nextSeq++,
          readiness: 'Ready for MJPAU Paper Preparation',
          paper: c.paper.copyWith(
            status: 'Draft',
            publicationState: 'Draft',
          ),
        );
        updatedList.add(updatedCase);
        anyAdded = true;
        _addTimelineEvent(
          caseId: c.id,
          title: 'Added to MJPAU Cycle',
          description: 'Case added to $cycleCode as Agenda #${nextSeq - 1}. PGC decision snapshot attached.',
          actor: 'Puan Roslina (Senior Governance Officer)',
          eventType: 'cycle_stage',
          badgeVariant: OrbitBadgeVariant.info,
        );
      } else {
        updatedList.add(c);
      }
    }

    if (anyAdded) {
      _cases = updatedList;
      _syncCycleCaseCount(cycleCode);
      MockGovernanceRepository.persistCases(_cases);
      _lastSavedStatus = 'Added cases to $cycleCode';
      notifyListeners();
      return true;
    }

    notifyListeners();
    return false;
  }

  // Action: Autosave Draft Edits (DEC-403)
  void updateDraftPaper(
    String caseId, {
    String? proposedResearchTitle,
    bool? hasTitleAmendment,
    String? titleJustification,
    String? academicJustification,
    String? facultyRecommendation,
    String? governanceRemarks,
  }) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final updatedPaper = c.paper.copyWith(
          proposedResearchTitle: proposedResearchTitle ?? c.paper.proposedResearchTitle,
          hasTitleAmendment: hasTitleAmendment ?? c.paper.hasTitleAmendment,
          titleAmendmentJustification: titleJustification ?? c.paper.titleAmendmentJustification,
          academicJustification: academicJustification ?? c.paper.academicJustification,
          facultyRecommendation: facultyRecommendation ?? c.paper.facultyRecommendation,
          governanceRemarks: governanceRemarks ?? c.paper.governanceRemarks,
        );
        return c.copyWith(paper: updatedPaper);
      }
      return c;
    }).toList();

    _isDraftSaved = true;
    _lastSavedStatus = 'Saved just now';
    notifyListeners();
  }

  // Action: Formal Finalisation of Case Paper (locks snapshot as immutable audit record; does NOT move case stage)
  void finalisePaper(String caseId, String actor) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final currentVer = c.paper.version;
        final snapshot = PaperVersionSnapshot(
          version: currentVer,
          generatedDate: c.paper.generatedDate,
          finalisedDate: '25 Sep 2026, 04:00 PM',
          finalisedBy: actor,
          summaryChanges: 'Formal case paper snapshot locked.',
          contentSummary: '${c.paper.paperTitle} — ${c.paper.activeTitle}',
        );

        final updatedHistory = List<PaperVersionSnapshot>.from(c.paper.versionHistory)..add(snapshot);

        final updatedPaper = c.paper.copyWith(
          status: 'Finalised',
          isLocked: true,
          finalisedDate: '25 Sep 2026, 04:00 PM',
          finalisedBy: actor,
          versionHistory: updatedHistory,
        );

        _addTimelineEvent(
          caseId: caseId,
          title: 'Case Paper Finalised ($currentVer)',
          description: 'Formal locked snapshot created ($currentVer). Prior version retained for audit. Does not move workflow stage.',
          actor: actor,
          eventType: 'paper_lock',
          badgeVariant: OrbitBadgeVariant.info,
        );

        return c.copyWith(
          paper: updatedPaper,
          readiness: '$currentVer Finalised — Ready for MJPAU Staging',
        );
      }
      return c;
    }).toList();

    MockGovernanceRepository.persistCases(_cases);
    notifyListeners();
  }

  /// Create next unfinalised version draft (e.g. V01 -> V02 Draft) with mandatory revision reason (DEC-403)
  void createRevisedPaperVersion({
    required String caseId,
    required String reasonType,
    required String revisionRemarks,
    required String authorisedOfficer,
  }) {
    final targetCase = _cases.firstWhere(
      (item) => item.id == caseId,
      orElse: () => throw StateError(
        'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.',
      ),
    );
    if (!isEligibleForPgc(targetCase)) {
      throw StateError(
        'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.',
      );
    }

    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final currentVer = c.paper.version;
        final currentNum = int.tryParse(currentVer.replaceAll(RegExp(r'[^0-9]'), '')) ?? 1;
        final nextVer = 'V0${currentNum + 1}';

        final snapshot = PaperVersionSnapshot(
          version: currentVer,
          generatedDate: c.paper.generatedDate,
          finalisedDate: c.paper.finalisedDate ?? '25 Sep 2026, 04:00 PM',
          finalisedBy: c.paper.finalisedBy ?? authorisedOfficer,
          summaryChanges: '$reasonType: $revisionRemarks',
          contentSummary: '${c.paper.paperTitle} — ${c.paper.activeTitle}',
        );

        final updatedHistory = List<PaperVersionSnapshot>.from(c.paper.versionHistory)..add(snapshot);

        final updatedPaper = c.paper.copyWith(
          version: nextVer,
          status: 'Draft',
          isLocked: false,
          finalisedDate: null,
          finalisedBy: null,
          versionHistory: updatedHistory,
        );

        _addTimelineEvent(
          caseId: caseId,
          title: 'Revised Case Paper Draft Created ($nextVer)',
          description: 'Revision Reason: $reasonType • Remarks: $revisionRemarks • Authorised by: $authorisedOfficer',
          actor: authorisedOfficer,
          eventType: 'paper_revised',
          badgeVariant: OrbitBadgeVariant.warning,
        );

        return c.copyWith(
          paper: updatedPaper,
          readiness: '$nextVer Draft (Revised)',
        );
      }
      return c;
    }).toList();

    MockGovernanceRepository.persistCases(_cases);
    _lastSavedStatus = 'Created revised draft for case $caseId';
    notifyListeners();
  }

  /// Get eligible voting committee members for a specific case (excludes Secretariat, Observers, absent, and COI-recused)
  List<CommitteeMember> getEligibleVotersForCase(GovernanceCase c) {
    return facultyPgcMembers
        .where((m) => m.isVotingEligibleRole && !c.recusedMemberNames.contains(m.name))
        .toList();
  }

  /// Record live PGC decision endorsement during committee meeting (Consensus or Voted)
  void recordPgcCaseDeliberation({
    required String caseId,
    required PgcDeliberationOutcome outcome,
    String? amendments,
    String? notes,
    required String recordedBy,
    String decisionMethod = 'Consensus',
  }) {
    final targetCase = _cases.firstWhere(
      (c) => c.id == caseId,
      orElse: () => throw StateError('Case $caseId not found in governance repository'),
    );

    // Authoritative Hard Gate: Case cannot record a PGC decision unless upstream gates are cleared and case is in PGC pathway
    if (!targetCase.canEnterPgcDeliberation) {
      throw StateError(
        'PGC Deliberation Hard Gate Violation: Case ${targetCase.id} (${targetCase.candidateName}) '
        'cannot record a PGC decision because it has not completed Program Director Endorsement, '
        'OUMGC Verification, and formal staging/publication into the PGC deliberation pathway.',
      );
    }

    final deliberationNotes = notes ??
        (amendments != null && amendments.isNotEmpty
            ? 'Pindaan: $amendments'
            : 'Keputusan $decisionMethod mesyuarat PGC.');

    recordDecision(
      caseId: caseId,
      committee: CommitteeType.pgc,
      cycleCode: 'PGC Cycle 09/2026',
      decisionOutcome: outcome.label,
      decisionNotes: deliberationNotes,
      conditions: amendments,
      recordedBy: recordedBy,
      routeToMjpau: outcome == PgcDeliberationOutcome.diperakukan,
    );

    // Attach deliberation-specific attributes
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        return c.copyWith(
          pgcDeliberationAmendments: amendments,
          pgcDecisionMethod: decisionMethod,
        );
      }
      return c;
    }).toList();

    MockGovernanceRepository.persistCasesAndCycles(_cases, _cycles);
    notifyListeners();
  }

  /// Verify and clear pending amendment for a case decided Diperakukan dengan Pindaan
  void verifyAndClearAmendment({
    required String caseId,
    required String verifiedBy,
  }) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        _addTimelineEvent(
          caseId: caseId,
          title: 'PGC Amendment Verified & Cleared',
          description: 'Syarat pindaan disahkan lengkap oleh $verifiedBy. Kes kini layak ke MJPAU.',
          actor: verifiedBy,
          eventType: 'amendment_verified',
          badgeVariant: OrbitBadgeVariant.success,
        );
        return c.copyWith(
          stage: GovernanceStage.readyForMjpau,
          isAmendmentVerified: true,
          amendmentVerifiedBy: verifiedBy,
          amendmentVerifiedTimestamp: '28 Sep 2026, 05:40 PM',
          mjpauSubmissionStatus: 'Ready for Submission to MJPAU',
          mjpauMeetingRef: c.mjpauMeetingRef ?? 'Bil. 09/2026',
          proposedCycleCode: c.proposedCycleCode ?? 'MJPAU Cycle 09/2026',
          readiness: 'Amendment Verified (Ready for MJPAU)',
        );
      }
      return c;
    }).toList();
    _masterPapers.removeWhere((key, value) => !value.isLocked);
    MockGovernanceRepository.persistCasesAndCycles(_cases, _cycles);
    _lastSavedStatus = 'Amendment verified for case $caseId • Ready for MJPAU';
    notifyListeners();
  }

  /// PGC Deliberation Action: Recommend an additional Co-Supervisor during meeting
  /// Preserves candidate's original submission, identifies role as Co-Supervisor,
  /// records justification, and creates an auditable timeline entry.
  void addPgcCoSupervisor({
    required String caseId,
    required AcademicSupervisor supervisor,
    required String justification,
    required String recordedBy,
  }) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final originalList = c.paper.originalSupervisors ?? List<AcademicSupervisor>.from(c.paper.supervisors);
        final coSupervisor = supervisor.copyWith(
          role: 'PENYELIA BERSAMA',
          appointmentSource: 'PENAMBAHAN PGC',
        );
        final updatedSupervisors = [...c.paper.supervisors, coSupervisor];

        _addTimelineEvent(
          caseId: caseId,
          title: 'PGC Menambah Penyelia Bersama',
          description: 'Syor PGC: Penambahan ${coSupervisor.name} (${coSupervisor.institutionName}) sebagai Penyelia Bersama. Justifikasi: "$justification". Permohonan asal calon dipelihara.',
          actor: recordedBy,
          eventType: 'pgc_add_co_supervisor',
          badgeVariant: OrbitBadgeVariant.primary,
        );

        final updatedPaper = c.paper.copyWith(
          originalSupervisors: originalList,
          supervisors: updatedSupervisors,
          pgcAdditionJustification: justification,
        );

        return c.copyWith(
          candidateProposedSupervisors: originalList,
          paper: updatedPaper,
        );
      }
      return c;
    }).toList();

    _masterPapers.removeWhere((key, value) => !value.isLocked);
    MockGovernanceRepository.persistCasesAndCycles(_cases, _cycles);
    _lastSavedStatus = 'PGC Co-Supervisor recommendation recorded for $caseId';
    notifyListeners();
  }

  /// PGC Deliberation Action: Drop / Remove a supervisor from a candidate's committee
  void removePgcSupervisor({
    required String caseId,
    required String supervisorName,
    required String justification,
    required String recordedBy,
  }) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final originalList = c.paper.originalSupervisors ?? List<AcademicSupervisor>.from(c.paper.supervisors);
        final updatedSupervisors = c.paper.supervisors.where((s) => s.name != supervisorName).toList();

        _addTimelineEvent(
          caseId: caseId,
          title: 'PGC Menggugurkan Penyelia',
          description: 'Syor PGC: Pengguguran penyelia $supervisorName. Justifikasi: "$justification".',
          actor: recordedBy,
          eventType: 'pgc_remove_supervisor',
          badgeVariant: OrbitBadgeVariant.critical,
        );

        final updatedPaper = c.paper.copyWith(
          originalSupervisors: originalList,
          supervisors: updatedSupervisors,
          pgcAdditionJustification: justification,
        );

        return c.copyWith(
          candidateProposedSupervisors: originalList,
          paper: updatedPaper,
        );
      }
      return c;
    }).toList();

    _masterPapers.removeWhere((key, value) => !value.isLocked);
    MockGovernanceRepository.persistCasesAndCycles(_cases, _cycles);
    _lastSavedStatus = 'PGC Supervisor removal recorded for $caseId';
    notifyListeners();
  }

  /// PGC Deliberation Action: Appoint / Replace Main Supervisor
  void addPgcMainSupervisor({
    required String caseId,
    required AcademicSupervisor supervisor,
    required String justification,
    required String recordedBy,
  }) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final originalList = c.paper.originalSupervisors ?? List<AcademicSupervisor>.from(c.paper.supervisors);
        final mainSupervisor = supervisor.copyWith(
          role: 'PENYELIA UTAMA',
          appointmentSource: 'PENAMBAHAN PGC',
        );
        // Demote existing main supervisor to co-supervisor if needed
        final existingDemoted = c.paper.supervisors.map((s) {
          if (s.role == 'PENYELIA UTAMA') {
            return s.copyWith(role: 'PENYELIA BERSAMA');
          }
          return s;
        }).toList();

        final updatedSupervisors = [mainSupervisor, ...existingDemoted];

        _addTimelineEvent(
          caseId: caseId,
          title: 'PGC Menetapkan Penyelia Utama Baharu',
          description: 'Syor PGC: Pelantikan ${mainSupervisor.name} (${mainSupervisor.institutionName}) sebagai Penyelia Utama. Justifikasi: "$justification".',
          actor: recordedBy,
          eventType: 'pgc_add_main_supervisor',
          badgeVariant: OrbitBadgeVariant.primary,
        );

        final updatedPaper = c.paper.copyWith(
          originalSupervisors: originalList,
          supervisors: updatedSupervisors,
          pgcAdditionJustification: justification,
        );

        return c.copyWith(
          candidateProposedSupervisors: originalList,
          paper: updatedPaper,
        );
      }
      return c;
    }).toList();

    _masterPapers.removeWhere((key, value) => !value.isLocked);
    MockGovernanceRepository.persistCasesAndCycles(_cases, _cycles);
    _lastSavedStatus = 'PGC Main Supervisor recommendation recorded for $caseId';
    notifyListeners();
  }

  /// PGC Deliberation Action: Select / endorse an external assessor nominee from the proposal pool
  void selectPgcAssessorRecommendation({
    required String caseId,
    required String assessorName,
    required String recordedBy,
    int? targetAssessorSlot, // 2 for Penilai 2 (Penilai Luar 1), 3 for Penilai 3 (Penilai Luar 2)
  }) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final currentPool = c.paper.assessorProposalPool.isNotEmpty
            ? c.paper.assessorProposalPool
            : c.paper.examinerNominees.where((e) => e.isExternal).toList();

        final progUpper = c.programme.toUpperCase();
        final progShortUpper = c.programmeShortForm.toUpperCase();
        final isPhd = progUpper.contains('PHD') ||
            progUpper.contains('DOCTOR OF PHILOSOPHY') ||
            progShortUpper.contains('PHD');

        final updatedPool = currentPool.map((nominee) {
          if (isPhd) {
            if (targetAssessorSlot == 2) {
              if (nominee.name == assessorName) {
                return nominee.copyWith(
                  nominationStatus: 'DIPERAKUKAN PGC',
                  role: 'Penilai Luar 1 (Penilai 2)',
                );
              }
              // If another nominee already held Penilai 2, demote to Penilai 3
              if (nominee.role.contains('Penilai 2') || nominee.role.contains('Penilai Luar 1')) {
                return nominee.copyWith(
                  role: 'Penilai Luar 2 (Penilai 3)',
                );
              }
              return nominee;
            } else if (targetAssessorSlot == 3) {
              if (nominee.name == assessorName) {
                return nominee.copyWith(
                  nominationStatus: 'DIPERAKUKAN PGC',
                  role: 'Penilai Luar 2 (Penilai 3)',
                );
              }
              // If another nominee already held Penilai 3, promote to Penilai 2
              if (nominee.role.contains('Penilai 3') || nominee.role.contains('Penilai Luar 2')) {
                return nominee.copyWith(
                  role: 'Penilai Luar 1 (Penilai 2)',
                );
              }
              return nominee;
            } else {
              // Toggle without explicit slot
              if (nominee.name == assessorName) {
                final isCurrentlyEndorsed = nominee.nominationStatus == 'DIPERAKUKAN PGC';
                return nominee.copyWith(
                  nominationStatus: isCurrentlyEndorsed
                      ? 'DICADANGKAN OLEH PENYELIA'
                      : 'DIPERAKUKAN PGC',
                  role: isCurrentlyEndorsed ? 'Penilai Luar' : 'Penilai Luar 1 (Penilai 2)',
                );
              }
              return nominee;
            }
          } else {
            // For non-PhD: Deliberation selects exactly 1 external assessor
            final isSelected = nominee.name == assessorName;
            return nominee.copyWith(
              nominationStatus: isSelected ? 'DIPERAKUKAN PGC' : 'DICADANGKAN OLEH PENYELIA',
              role: isSelected ? 'Penilai Luar 1 (Penilai 2)' : 'Penilai Luar',
            );
          }
        }).toList();

        final selectedNominees = updatedPool.where(
          (n) => n.nominationStatus == 'DIPERAKUKAN PGC',
        ).toList();

        // Keep internal assessors and replace external nominees with selected nominees
        final internalNominees = c.paper.examinerNominees.where((e) => !e.isExternal).toList();
        final updatedNominees = [...selectedNominees, ...internalNominees];

        final slotLabel = targetAssessorSlot != null ? ' sebagai Penilai $targetAssessorSlot' : '';
        _addTimelineEvent(
          caseId: caseId,
          title: 'Perakuan Penilai Luar PGC',
          description: isPhd
              ? 'PGC menetapkan $assessorName$slotLabel dari senarai calon penilai luar cadangan penyelia.'
              : 'PGC memperakukan $assessorName dari senarai calon penilai luar cadangan penyelia.',
          actor: recordedBy,
          eventType: 'pgc_select_assessor',
          badgeVariant: OrbitBadgeVariant.success,
        );

        final updatedPaper = c.paper.copyWith(
          assessorProposalPool: updatedPool,
          examinerNominees: updatedNominees,
        );

        return c.copyWith(paper: updatedPaper);
      }
      return c;
    }).toList();

    _masterPapers.removeWhere((key, value) => !value.isLocked);
    MockGovernanceRepository.persistCasesAndCycles(_cases, _cycles);
    _lastSavedStatus = 'PGC Assessor recommendation updated for $caseId';
    notifyListeners();
  }

  /// PGC Deliberation Action: Swap Penilai 2 & Penilai 3 assignments for a PhD Proposal Defence case
  void swapPgcPhdAssessors({
    required String caseId,
    required String recordedBy,
  }) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final pool = List<ExaminerNominee>.from(c.paper.assessorProposalPool);
        final endorsed = pool.where((n) => n.nominationStatus == 'DIPERAKUKAN PGC').toList();
        if (endorsed.length >= 2) {
          final nomA = endorsed[0];
          final nomB = endorsed[1];
          final isANom2 = nomA.role.contains('Penilai 2') || nomA.role.contains('Penilai Luar 1');

          final updatedPool = pool.map((n) {
            if (n.name == nomA.name) {
              return n.copyWith(
                role: isANom2 ? 'Penilai Luar 2 (Penilai 3)' : 'Penilai Luar 1 (Penilai 2)',
              );
            }
            if (n.name == nomB.name) {
              return n.copyWith(
                role: isANom2 ? 'Penilai Luar 1 (Penilai 2)' : 'Penilai Luar 2 (Penilai 3)',
              );
            }
            return n;
          }).toList();

          final updatedNominees = [
            ...updatedPool.where((n) => n.nominationStatus == 'DIPERAKUKAN PGC'),
            ...c.paper.examinerNominees.where((e) => !e.isExternal),
          ];

          _addTimelineEvent(
            caseId: caseId,
            title: 'Pertukaran Kedudukan Penilai 2 & Penilai 3 PGC',
            description: 'PGC menukar kedudukan panel penilai luar: ${nomA.name} ⇄ ${nomB.name}.',
            actor: recordedBy,
            eventType: 'pgc_swap_assessors',
            badgeVariant: OrbitBadgeVariant.info,
          );

          return c.copyWith(
            paper: c.paper.copyWith(
              assessorProposalPool: updatedPool,
              examinerNominees: updatedNominees,
            ),
          );
        }
      }
      return c;
    }).toList();

    _masterPapers.removeWhere((key, value) => !value.isLocked);
    MockGovernanceRepository.persistCasesAndCycles(_cases, _cycles);
    _lastSavedStatus = 'PGC Assessor 2 & 3 swapped for $caseId';
    notifyListeners();
  }

  /// PGC Deliberation Action: Cancel/unendorse an assessor recommendation
  void unendorsePgcAssessor({
    required String caseId,
    required String assessorName,
    required String recordedBy,
  }) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final updatedPool = c.paper.assessorProposalPool.map((nominee) {
          if (nominee.name == assessorName) {
            return nominee.copyWith(
              nominationStatus: 'DICADANGKAN OLEH PENYELIA',
              role: 'Penilai Luar',
            );
          }
          return nominee;
        }).toList();

        final updatedNominees = [
          ...updatedPool.where((n) => n.nominationStatus == 'DIPERAKUKAN PGC'),
          ...c.paper.examinerNominees.where((e) => !e.isExternal),
        ];

        return c.copyWith(
          paper: c.paper.copyWith(
            assessorProposalPool: updatedPool,
            examinerNominees: updatedNominees,
          ),
        );
      }
      return c;
    }).toList();

    _masterPapers.removeWhere((key, value) => !value.isLocked);
    MockGovernanceRepository.persistCasesAndCycles(_cases, _cycles);
    notifyListeners();
  }

  /// PGC Deliberation Action: Nominate / appoint an Internal Assessor (Penilai Dalam) for a Proposal Defence case
  void nominatePgcInternalAssessor({
    required String caseId,
    required AcademicStaffProfile staffProfile,
    required String recordedBy,
  }) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final internalNominee = ExaminerNominee(
          name: staffProfile.name,
          role: 'Penilai Dalam',
          institution: staffProfile.institutionName.isNotEmpty ? staffProfile.institutionName : 'Open University Malaysia',
          designation: staffProfile.academicRank,
          qualification: staffProfile.qualification,
          expertise: staffProfile.expertise.join(', '),
          isExternal: false,
          appointmentSource: 'LANTIKAN BAHARU',
          nominationStatus: 'DIPERAKUKAN PGC',
        );

        // Keep external nominees and replace/add internal nominee
        final externalNominees = c.paper.examinerNominees.where((e) => e.isExternal).toList();
        final updatedNominees = [...externalNominees, internalNominee];

        _addTimelineEvent(
          caseId: caseId,
          title: 'Pelantikan Penilai Dalam PGC',
          description: 'PGC mencalonkan dan memperakukan ${internalNominee.name} sebagai Penilai Dalam semasa deliberasi mesyuarat.',
          actor: recordedBy,
          eventType: 'pgc_appoint_internal_assessor',
          badgeVariant: OrbitBadgeVariant.success,
        );

        final updatedPaper = c.paper.copyWith(
          examinerNominees: updatedNominees,
        );

        return c.copyWith(paper: updatedPaper);
      }
      return c;
    }).toList();

    _masterPapers.removeWhere((key, value) => !value.isLocked);
    MockGovernanceRepository.persistCasesAndCycles(_cases, _cycles);
    _lastSavedStatus = 'Penilai Dalam dilantik untuk $caseId';
    notifyListeners();
  }

  /// PGC Deliberation Action: Replace a proposed Viva Examiner or PD Assessor
  /// Preserves the original continuity proposal, preserves slot type,
  /// records replacement reason and justification, and creates an auditable timeline entry.
  void replacePgcExaminer({
    required String caseId,
    required String originalExaminerName,
    required ExaminerNominee replacement,
    required String reason,
    String? justification,
    required String recordedBy,
  }) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final currentNominees = c.paper.examinerNominees;
        final updatedNominees = currentNominees.map((orig) {
          if (orig.name == originalExaminerName) {
            final replacementWithMetadata = replacement.copyWith(
              role: orig.role,
              isExternal: orig.isExternal,
              appointmentSource: 'PENGGANTIAN PGC',
              nominationStatus: 'DIPERAKUKAN PGC',
            );
            return orig.copyWith(
              isReplacedByPgc: true,
              replacementReason: reason,
              replacementJustification: justification,
              replacementExaminer: replacementWithMetadata,
              replacedByMember: recordedBy,
              replacedTimestamp: '31 Aug 2026',
            );
          }
          return orig;
        }).toList();

        _addTimelineEvent(
          caseId: caseId,
          title: 'PGC Menggantikan Pemeriksa Viva',
          description: 'Syor PGC: Penggantian $originalExaminerName dengan ${replacement.name} (${replacement.institution}). Sebab: "$reason"${justification != null && justification.isNotEmpty ? " • Justifikasi: \"$justification\"" : ""}. Rekod kesinambungan asal calon dipelihara.',
          actor: recordedBy,
          eventType: 'pgc_replace_examiner',
          badgeVariant: OrbitBadgeVariant.warning,
        );

        final updatedPaper = c.paper.copyWith(
          examinerNominees: updatedNominees,
        );

        return c.copyWith(paper: updatedPaper);
      }
      return c;
    }).toList();

    _masterPapers.removeWhere((key, value) => !value.isLocked);
    MockGovernanceRepository.persistCasesAndCycles(_cases, _cycles);
    _lastSavedStatus = 'PGC Examiner replacement recorded for $caseId';
    notifyListeners();
  }

  /// PGC Deliberation Action: Restore original continuity examiner proposal
  void restoreOriginalExaminer({
    required String caseId,
    required String originalExaminerName,
    required String recordedBy,
  }) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final updatedNominees = c.paper.examinerNominees.map((orig) {
          if (orig.name == originalExaminerName) {
            return ExaminerNominee(
              name: orig.name,
              role: orig.role,
              institution: orig.institution,
              designation: orig.designation,
              qualification: orig.qualification,
              expertise: orig.expertise,
              coiStatus: orig.coiStatus,
              isExternal: orig.isExternal,
              cvVersion: orig.cvVersion,
              cvUrl: orig.cvUrl,
              cvVerificationStatus: orig.cvVerificationStatus,
              appointmentSource: orig.appointmentSource,
              isNotApplicable: orig.isNotApplicable,
              isPdContinuity: orig.isPdContinuity,
              nominationStatus: orig.nominationStatus,
              activeEvaluationCount: orig.activeEvaluationCount,
              activePdAssessmentCount: orig.activePdAssessmentCount,
              activeVivaExaminationCount: orig.activeVivaExaminationCount,
              nearestDueDate: orig.nearestDueDate,
              isReplacedByPgc: false,
              replacementReason: null,
              replacementJustification: null,
              replacementExaminer: null,
              replacedExaminer: null,
              replacedByMember: null,
              replacedTimestamp: null,
            );
          }
          return orig;
        }).toList();

        _addTimelineEvent(
          caseId: caseId,
          title: 'PGC Mengekalkan Pemeriksa Asal',
          description: 'Syor PGC: Cadangan kesinambungan $originalExaminerName dikekalkan semula.',
          actor: recordedBy,
          eventType: 'pgc_restore_examiner',
          badgeVariant: OrbitBadgeVariant.primary,
        );

        final updatedPaper = c.paper.copyWith(
          examinerNominees: updatedNominees,
        );

        return c.copyWith(paper: updatedPaper);
      }
      return c;
    }).toList();

    _masterPapers.removeWhere((key, value) => !value.isLocked);
    MockGovernanceRepository.persistCasesAndCycles(_cases, _cycles);
    _lastSavedStatus = 'PGC Examiner restored for $caseId';
    notifyListeners();
  }

  /// Reopen a locked PGC decision with required reason and immutable audit trail
  void reopenPgcCaseDecision({
    required String caseId,
    required String reason,
    required String reopenedBy,
  }) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final auditRecord = PgcReopenAuditRecord(
          reopenedBy: reopenedBy,
          reopenedTimestamp: '28 Sep 2026, 05:45 PM',
          reopenReason: reason,
          previousDecision: c.pgcDecisionStatus,
          previousDecisionNotes: c.paper.governanceRemarks,
          previousAmendments: c.pgcDeliberationAmendments,
          previousDecisionMethod: c.pgcDecisionMethod,
        );

        final updatedAudit = [...c.reopenAuditHistory, auditRecord];

        _addTimelineEvent(
          caseId: caseId,
          title: 'PGC Decision Reopened for Deliberation',
          description: 'Previous Decision: ${c.pgcDecisionStatus} | Reason: $reason',
          actor: reopenedBy,
          eventType: 'decision_reopened',
          badgeVariant: OrbitBadgeVariant.warning,
        );

        return c.copyWith(
          pgcDecisionStatus: 'Pending Deliberation',
          pgcDeliberationAmendments: null,
          isAmendmentVerified: false,
          mjpauSubmissionStatus: 'Draft',
          stage: GovernanceStage.pgcDecisionPending,
          readiness: 'Deliberation Reopened',
          reopenAuditHistory: updatedAudit,
          clearPgcDecisionSnapshot: true,
          pgcVoteTally: const PgcVoteTally(isVotingActive: false),
          paper: c.paper.copyWith(
            status: 'Draft',
            isLocked: false,
          ),
        );
      }
      return c;
    }).toList();

    _cycles = _cycles.map((cycle) {
      if (cycle.cycleCode == 'PGC Cycle 09/2026') {
        return cycle.copyWith(
          decisionCompletionStatus: '$pgcDisposedCasesCount / $pgcTotalScheduledCases Decisions Recorded',
        );
      }
      return cycle;
    }).toList();

    _masterPapers.removeWhere((key, value) => !value.isLocked);
    MockGovernanceRepository.persistCasesAndCycles(_cases, _cycles);
    _lastSavedStatus = 'Decision reopened for case $caseId • Reason recorded in audit';
    notifyListeners();
  }

  /// Toggle conflict of interest recusal for a committee member on a case
  void toggleMemberRecusal({required String caseId, required String memberName}) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final currentRecused = List<String>.from(c.recusedMemberNames);
        if (currentRecused.contains(memberName)) {
          currentRecused.remove(memberName);
        } else {
          currentRecused.add(memberName);
        }
        PgcVoteTally? updatedTally = c.pgcVoteTally;
        if (updatedTally != null) {
          final updatedVotes = Map<String, String>.from(updatedTally.memberVotes);
          updatedVotes.remove(memberName);
          updatedTally = updatedTally.copyWith(memberVotes: updatedVotes);
        }
        return c.copyWith(
          recusedMemberNames: currentRecused,
          pgcVoteTally: updatedTally,
        );
      }
      return c;
    }).toList();
    notifyListeners();
  }

  /// Toggle Call for Vote mechanism on a case
  void toggleCallForVote({required String caseId, bool? activate}) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final currentActive = c.pgcVoteTally?.isVotingActive ?? false;
        final newActive = activate ?? !currentActive;
        return c.copyWith(
          pgcVoteTally: PgcVoteTally(
            isVotingActive: newActive,
            memberVotes: newActive ? (c.pgcVoteTally?.memberVotes ?? {}) : const {},
          ),
        );
      }
      return c;
    }).toList();
    notifyListeners();
  }

  /// Cast an individual committee member vote during Call for Vote
  void castMemberVote({required String caseId, required String memberName, required String voteOption}) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final currentTally = c.pgcVoteTally ?? const PgcVoteTally(isVotingActive: true);
        final updatedVotes = Map<String, String>.from(currentTally.memberVotes);
        updatedVotes[memberName] = voteOption;
        return c.copyWith(
          pgcVoteTally: currentTally.copyWith(
            isVotingActive: true,
            memberVotes: updatedVotes,
          ),
        );
      }
      return c;
    }).toList();
    notifyListeners();
  }

  /// Submit or revise a Circular Resolution vote cast by an eligible PGC member
  void submitCircularVote({
    required String caseId,
    required String memberId,
    required String memberName,
    required String memberRole,
    required CircularVoteOption voteOption,
    String? comment,
  }) {
    String? votedCandidate;
    String? votedOrbitRef;

    bool matchesMember(CircularVoteRecord v) {
      if (v.memberId == memberId) return true;
      final n1 = v.memberName.trim().toLowerCase();
      final n2 = memberName.trim().toLowerCase();
      return n1 == n2 ||
          (n1.contains('hazalina') && n2.contains('hazalina'));
    }

    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final cr = c.circularResolution;
        if (cr == null) return c;

        votedCandidate = c.candidateName;
        votedOrbitRef = c.orbitCaseRef;

        // Check if member is recused
        final existingVote = cr.votes.where(matchesMember).firstOrNull;
        if (existingVote != null && existingVote.isRecused) {
          return c; // Recused member cannot vote
        }

        final now = DateTime.now();
        final hourStr = (now.hour > 12 ? now.hour - 12 : (now.hour == 0 ? 12 : now.hour)).toString().padLeft(2, '0');
        final minStr = now.minute.toString().padLeft(2, '0');
        final period = now.hour >= 12 ? 'PM' : 'AM';
        final nowStr = '06 Sep 2026, $hourStr:$minStr $period';
        final List<CircularVoteRevisionRecord> updatedRevisions = List.from(cr.revisionHistory);

        if (existingVote != null && existingVote.hasVoted && existingVote.voteOption != null) {
          // Record revision audit
          updatedRevisions.add(
            CircularVoteRevisionRecord(
              memberId: existingVote.memberId,
              memberName: memberName,
              previousVoteOption: existingVote.voteOption!,
              previousComment: existingVote.comment,
              newVoteOption: voteOption,
              newComment: comment,
              timestamp: nowStr,
            ),
          );
        }

        final updatedVotes = cr.votes.map((v) {
          if (matchesMember(v)) {
            return v.copyWith(
              voteOption: voteOption,
              comment: comment,
              timestamp: nowStr,
            );
          }
          return v;
        }).toList();

        // If member was not in vote list yet, append
        if (!updatedVotes.any(matchesMember)) {
          updatedVotes.add(
            CircularVoteRecord(
              memberId: memberId,
              memberName: memberName,
              memberRole: memberRole,
              voteOption: voteOption,
              comment: comment,
              timestamp: nowStr,
            ),
          );
        }

        final updatedCr = cr.copyWith(
          votes: updatedVotes,
          revisionHistory: updatedRevisions,
        );

        _addTimelineEvent(
          caseId: caseId,
          title: 'PGC Circular Vote: ${voteOption.label}',
          description: '$memberName ($memberRole) cast vote: ${voteOption.label}${comment != null && comment.isNotEmpty ? " • Comment: \"$comment\"" : ""}',
          actor: memberName,
          eventType: 'circular_vote',
          badgeVariant: voteOption.isSupport ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
        );

        return c.copyWith(circularResolution: updatedCr);
      }
      return c;
    }).toList();

    _masterPapers.removeWhere((k, _) => k.startsWith('pgc_'));

    if (votedCandidate != null) {
      final cleanComment = (comment ?? '').trim();
      final msg = '$memberName voted "${voteOption.label}" on $votedCandidate ($votedOrbitRef)'
          '${cleanComment.isNotEmpty ? " — Comment: $cleanComment" : "."}';
      for (final targetPersona in const ['manager', 'officer_munira']) {
        OrbitNotificationService.instance.addNotification(
          OrbitNotificationItem(
            id: 'NOTIF-CIRC-VOTE-${DateTime.now().millisecondsSinceEpoch}-$caseId-$targetPersona',
            personaId: targetPersona,
            title: 'PGC Circular Resolution Vote Received',
            message: msg,
            timestamp: DateTime.now(),
            destinationRoute: 'pgc',
            targetEntityId: caseId,
          ),
        );
      }
    }

    MockGovernanceRepository.persistCasesAndCycles(_cases, _cycles);
    _lastSavedStatus = 'Circular vote recorded for $caseId';
    notifyListeners();
  }

  /// Dean / Chair classifies amendment raised in circular resolution
  void setCircularAmendmentClassification({
    required String caseId,
    required AmendmentClassification classification,
    String? chairNotes,
    required String chairName,
  }) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final cr = c.circularResolution;
        if (cr == null) return c;

        final isMaterial = classification == AmendmentClassification.material;
        final updatedCr = cr.copyWith(
          amendmentClassification: classification,
          chairNotes: chairNotes,
          resolutionStatus: isMaterial ? CircularResolutionStatus.reCirculationRequired : null,
        );

        _addTimelineEvent(
          caseId: caseId,
          title: 'PGC Circular Amendment Classified: ${classification.label}',
          description: 'Dean/Chair ($chairName) classified amendment as ${classification.label}.${isMaterial ? " Re-circulation required." : ""}',
          actor: chairName,
          eventType: 'amendment_classification',
          badgeVariant: isMaterial ? OrbitBadgeVariant.critical : OrbitBadgeVariant.warning,
        );

        return c.copyWith(circularResolution: updatedCr);
      }
      return c;
    }).toList();

    MockGovernanceRepository.persistCasesAndCycles(_cases, _cycles);
    notifyListeners();
  }

  /// Confirm PGC Circular Resolution by Dean / Chair once participation & support thresholds are met
  void confirmCircularResolution({
    required String caseId,
    required String chairName,
    String? chairNotes,
    AmendmentClassification? amendmentClassification,
  }) {
    final targetCase = _cases.firstWhere(
      (c) => c.id == caseId,
      orElse: () => throw StateError('Case $caseId not found in governance repository'),
    );
    if (!targetCase.canEnterPgcDeliberation) {
      throw StateError(
        'PGC Circular Resolution Hard Gate Violation: Case ${targetCase.id} (${targetCase.candidateName}) '
        'cannot confirm circular resolution without passing Program Director Endorsement, OUMGC Verification, and PGC circular circulation.',
      );
    }

    final nowStr = '06 Sep 2026, 05:00 PM';
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final cr = c.circularResolution;
        if (cr == null) return c;

        final classification = amendmentClassification ?? cr.amendmentClassification;
        if (classification == AmendmentClassification.material) {
          // Material amendment forces re-circulation
          final updatedCr = cr.copyWith(
            resolutionStatus: CircularResolutionStatus.reCirculationRequired,
            chairNotes: chairNotes,
          );
          return c.copyWith(circularResolution: updatedCr);
        }

        final bool hasAmendments = cr.agreeWithAmendmentCount > 0;
        final String outcomeLabel = hasAmendments ? 'Diperakukan dengan Pindaan' : 'Diperakukan';
        final String conditionsStr = cr.votes
            .where((v) => v.voteOption == CircularVoteOption.agreeWithAmendment && v.comment != null && v.comment!.isNotEmpty)
            .map((v) => '${v.memberName}: ${v.comment}')
            .join('; ');

        final snapshot = PgcDecisionSnapshot(
          cycleCode: cr.cycleCode,
          decision: outcomeLabel,
          decisionNotes: chairNotes ?? 'Keputusan Resolusi Pekeliling PGC (Circular Resolution) disahkan oleh Dekan/Pengerusi.',
          conditions: conditionsStr.isNotEmpty ? conditionsStr : null,
          decisionDate: '28 Sep 2026',
          recordedBy: 'Encik Hafiz bin Yusof (PGC Secretariat)',
          verifiedBy: chairName,
          snapshotTimestamp: DateTime.now().toIso8601String(),
          isLocked: true,
          decisionMethod: 'Circular Resolution',
          confirmedBy: chairName,
          confirmedAt: nowStr,
          eligibleVoterCount: cr.eligibleVoterCount,
          participationCount: cr.responseCount,
          recusedCount: cr.recusedCount,
          agreeCount: cr.agreeCount,
          agreeWithAmendmentCount: cr.agreeWithAmendmentCount,
          disagreeCount: cr.disagreeCount,
          abstainCount: cr.abstainCount,
          participationPercentage: cr.participationPercentage,
          supportPercentage: cr.supportPercentage,
          votingOpenedAt: cr.votingOpenedAt,
          votingDeadline: cr.votingDeadline,
          votingClosedAt: nowStr,
          amendmentClassification: classification?.name,
        );

        final updatedCr = cr.copyWith(
          isClosed: true,
          votingClosedAt: nowStr,
          chairConfirmedAt: nowStr,
          chairConfirmedBy: chairName,
          chairNotes: chairNotes,
          amendmentClassification: classification,
          resolutionStatus: CircularResolutionStatus.confirmed,
        );

        final decRecord = DecisionRecord(
          id: 'DEC-CIRC-${DateTime.now().millisecondsSinceEpoch}',
          committee: CommitteeType.pgc,
          cycleCode: cr.cycleCode,
          caseId: c.id,
          candidateName: c.candidateName,
          candidateId: c.candidateId,
          applicationType: c.applicationType,
          decisionOutcome: outcomeLabel,
          decisionNotes: chairNotes ?? 'Disahkan melalui Resolusi Pekeliling PGC.',
          conditions: conditionsStr.isNotEmpty ? conditionsStr : null,
          decisionDate: '28 Sep 2026',
          recordedBy: 'Encik Hafiz bin Yusof',
          verifiedBy: chairName,
          effectiveStatus: hasAmendments
              ? 'Approved with Amendment — Pending Verification'
              : 'Approved — Next Stage: Ready for MJPAU',
          nextStage: hasAmendments ? GovernanceStage.pgcDecisionPending : GovernanceStage.readyForMjpau,
        );

        _decisionRecords.insert(0, decRecord);

        _addTimelineEvent(
          caseId: caseId,
          title: 'PGC Circular Resolution Confirmed',
          description: 'Dean/Chair ($chairName) confirmed PGC Circular Resolution ($outcomeLabel). Participation: ${cr.participationPercentage.toStringAsFixed(0)}% • Support: ${cr.supportPercentage.toStringAsFixed(0)}%. Canonical snapshot locked.',
          actor: chairName,
          eventType: 'circular_confirmed',
          badgeVariant: OrbitBadgeVariant.success,
        );

        return c.copyWith(
          stage: hasAmendments ? GovernanceStage.pgcDecisionPending : GovernanceStage.readyForMjpau,
          pgcDecisionStatus: outcomeLabel,
          pgcDeliberationAmendments: conditionsStr.isNotEmpty ? conditionsStr : null,
          pgcDecisionMethod: 'Circular Resolution',
          isAmendmentVerified: !hasAmendments,
          mjpauSubmissionStatus: hasAmendments ? 'Pending Amendment Verification' : 'Ready for Submission to MJPAU',
          readiness: hasAmendments
              ? 'PGC Endorsed via Circular (Pending Amendment)'
              : 'PGC Endorsed via Circular (Ready for MJPAU)',
          proposedCycleCode: !hasAmendments ? activeMjpauCycleCode : c.proposedCycleCode,
          pgcMeetingRef: c.pgcMeetingRef ?? GovernanceMeetingHelper.formatMeetingNumber(cr.cycleCode),
          mjpauMeetingRef: !hasAmendments
              ? (c.mjpauMeetingRef ?? GovernanceMeetingHelper.formatMeetingNumber(activeMjpauCycleCode))
              : c.mjpauMeetingRef,
          pgcDecisionSnapshot: snapshot,
          circularResolution: updatedCr,
          paper: c.paper.copyWith(
            status: outcomeLabel,
            isLocked: true,
            finalisedDate: nowStr,
            finalisedBy: chairName,
          ),
        );
      }
      return c;
    }).toList();

    _cycles = _cycles.map((cycle) {
      if (cycle.cycleCode == 'PGC Cycle 09/2026') {
        return cycle.copyWith(
          decisionCompletionStatus: '$pgcDisposedCasesCount / $pgcTotalScheduledCases Decisions Recorded',
        );
      }
      return cycle;
    }).toList();

    _masterPapers.removeWhere((key, value) => !value.isLocked);
    MockGovernanceRepository.persistCasesAndCycles(_cases, _cycles);
    _lastSavedStatus = 'Circular Resolution confirmed for $caseId';
    notifyListeners();
  }

  /// Require re-circulation of Circular Resolution
  void requireCircularReCirculation({
    required String caseId,
    required String reason,
    required String chairName,
  }) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final cr = c.circularResolution;
        if (cr == null) return c;

        final updatedCr = cr.copyWith(
          resolutionStatus: CircularResolutionStatus.reCirculationRequired,
          chairNotes: reason,
        );

        _addTimelineEvent(
          caseId: caseId,
          title: 'PGC Circular Re-Circulation Required',
          description: 'Dean/Chair ($chairName) required re-circulation. Reason: "$reason".',
          actor: chairName,
          eventType: 'circular_recirculation',
          badgeVariant: OrbitBadgeVariant.critical,
        );

        return c.copyWith(circularResolution: updatedCr);
      }
      return c;
    }).toList();

    MockGovernanceRepository.persistCasesAndCycles(_cases, _cycles);
    notifyListeners();
  }

  /// Refer Circular Resolution case to physical / synchronous PGC meeting
  void referCircularToPgcMeeting({
    required String caseId,
    required String reason,
    required String chairName,
  }) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final cr = c.circularResolution;
        final updatedCr = cr?.copyWith(
          resolutionStatus: CircularResolutionStatus.referredToMeeting,
          chairNotes: reason,
        );

        _addTimelineEvent(
          caseId: caseId,
          title: 'Referred to Formal PGC Meeting',
          description: 'Dean/Chair ($chairName) referred case from Circular Resolution to Formal PGC Meeting. Reason: "$reason".',
          actor: chairName,
          eventType: 'referred_to_meeting',
          badgeVariant: OrbitBadgeVariant.warning,
        );

        return c.copyWith(
          explicitDecisionMethod: PgcDecisionMethod.meeting,
          circularResolution: updatedCr,
          paper: c.paper.copyWith(
            publicationState: 'Published for PGC Pre-Read',
          ),
        );
      }
      return c;
    }).toList();

    MockGovernanceRepository.persistCasesAndCycles(_cases, _cycles);
    notifyListeners();
  }

  /// Publish case for PGC Pre-Read (Meeting Mode)
  void publishPgcPreRead({
    required String caseId,
    required String publishedBy,
  }) {
    final target = _cases.firstWhere(
      (c) => c.id == caseId,
      orElse: () => throw StateError(
        'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.',
      ),
    );
    if (!isEligibleForPgc(target)) {
      throw StateError(
        'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.',
      );
    }

    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final updatedPaper = c.paper.copyWith(
          publicationState: 'Published for PGC Pre-Read',
          status: 'Published',
          isLocked: true,
          finalisedDate: '${DateTime.now().day.toString().padLeft(2, '0')} Sep 2026',
          finalisedBy: publishedBy,
        );

        _addTimelineEvent(
          caseId: caseId,
          title: 'Published for PGC Pre-Read',
          description: 'Paper published to committee members for pre-read in view-only mode by $publishedBy.',
          actor: publishedBy,
          eventType: 'pre_read_published',
          badgeVariant: OrbitBadgeVariant.info,
        );

        return c.copyWith(
          paper: updatedPaper,
          stage: GovernanceStage.pgcScheduled,
        );
      }
      return c;
    }).toList();

    MockGovernanceRepository.persistCasesAndCycles(_cases, _cycles);
    notifyListeners();
  }

  /// Generate downstream MJPAU paper draft containing strictly eligible cases from closed PGC session
  Map<String, dynamic> generateMjpauPaper({
    String pgcCycleCode = 'PGC Cycle 09/2026',
    String? mjpauCycleCode,
  }) {
    final effectiveMjpauCycle = mjpauCycleCode ?? activeMjpauCycleCode;
    final pgcPaper = getMasterPaper(CommitteeType.pgc, cycleCode: pgcCycleCode);
    if (!pgcPaper.isLocked) {
      return {
        'success': false,
        'blocked': true,
        'error': 'pgc_deliberation_not_closed',
      };
    }

    final readyCases = currentPgcCycleCases.where((c) => c.isReadyForMjpau).toList();
    final mjpauKey = 'mjpau_$effectiveMjpauCycle';
    _masterPapers[mjpauKey] = MasterCommitteePaper.compile(
      committee: CommitteeType.mjpau,
      cycleCode: effectiveMjpauCycle,
      sourceCases: readyCases,
      version: 'V01',
      facultyName: 'Faculty of Education (FoE)',
      presentMembers: facultyPgcMembers.where((m) => m.isPresent && !m.isSecretariat).toList(),
      absentMembers: facultyPgcMembers.where((m) => !m.isPresent && !m.isSecretariat).toList(),
      secretariatMembers: facultyPgcMembers.where((m) => m.isSecretariat).toList(),
    );

    _cycles = _cycles.map((c) {
      if (c.cycleCode == effectiveMjpauCycle) {
        return c.copyWith(
          caseCount: readyCases.length,
          status: CycleLifecycleStatus.agendaReady,
          paperBundleStatus: 'Draft Ready (V01)',
          decisionCompletionStatus: '0 / ${readyCases.length} Decisions Recorded',
        );
      }
      return c;
    }).toList();

    _addTimelineEvent(
      caseId: 'MJPAU-GENERATE-$effectiveMjpauCycle',
      title: 'MJPAU Paper Draft V01 Generated',
      description: 'Compiled ${readyCases.length} eligible cases from $pgcCycleCode into downstream Kertas MJPAU.',
      actor: 'Encik Hafiz bin Yusof (PGC Secretariat)',
      eventType: 'mjpau_generated',
      badgeVariant: OrbitBadgeVariant.primary,
    );

    _lastSavedStatus = 'Kertas MJPAU dijana dengan ${readyCases.length} kes layak.';
    notifyListeners();
    return {
      'success': true,
      'caseCount': readyCases.length,
      'mjpauCycleCode': effectiveMjpauCycle,
    };
  }

  /// Close PGC Deliberation session, lock the PGC paper snapshot, and generate downstream MJPAU Draft V01
  Map<String, dynamic> closePgcDeliberation({required String cycleCode}) {
    final pgcCases = currentPgcCycleCases;
    final totalCases = pgcCases.length;
    final pendingCases = pgcCases.where((c) => c.pgcOutcome == PgcDeliberationOutcome.pending).toList();
    final pendingCount = pendingCases.length;

    final diperakukan = pgcCases.where((c) => c.pgcOutcome == PgcDeliberationOutcome.diperakukan).length;
    final diperakukanDenganPindaan = pgcCases.where((c) => c.pgcOutcome == PgcDeliberationOutcome.diperakukanDenganPindaan).length;
    final ditangguhkan = pgcCases.where((c) => c.pgcOutcome == PgcDeliberationOutcome.ditangguhkan).length;
    final tidakDiperakukan = pgcCases.where((c) => c.pgcOutcome == PgcDeliberationOutcome.tidakDiperakukan).length;
    final readyForMjpauCases = pgcCases.where((c) => c.isReadyForMjpau).toList();
    final readyForMjpau = readyForMjpauCases.length;

    if (pendingCount > 0) {
      return {
        'success': false,
        'blocked': true,
        'error': 'blocked_pending_cases',
        'totalCases': totalCases,
        'pendingCount': pendingCount,
        'pendingCases': pendingCases,
        'diperakukan': diperakukan,
        'diperakukanDenganPindaan': diperakukanDenganPindaan,
        'ditangguhkan': ditangguhkan,
        'tidakDiperakukan': tidakDiperakukan,
        'readyForMjpau': readyForMjpau,
      };
    }

    final pgcKey = 'pgc_$cycleCode';
    final existingPgc = getMasterPaper(CommitteeType.pgc, cycleCode: cycleCode);
    final lockedPaper = existingPgc.copyWith(
      isLocked: true,
      status: 'Finalised',
      finalisedDate: '28 Sep 2026, 05:30 PM',
      finalisedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
    );
    _masterPapers[pgcKey] = lockedPaper;
    _masterPapers['pgc_FoE_$cycleCode'] = lockedPaper;
    _masterPapers['pgc_PGC Cycle 09/2026'] = lockedPaper;
    _masterPapers['pgc_FoE_PGC Cycle 09/2026'] = lockedPaper;

    // Update PGC Cycle Status
    _cycles = _cycles.map((c) {
      if (c.cycleCode == cycleCode) {
        return c.copyWith(
          status: CycleLifecycleStatus.completed,
          decisionCompletionStatus: '$totalCases / $totalCases Decisions Recorded',
          paperBundleStatus: 'Snapshot Locked (V01)',
        );
      }
      return c;
    }).toList();

    // Update case stages for eligible cases in the closed PGC cycle to readyForMjpau
    _cases = _cases.map((c) {
      if (c.assignedCycleCode == cycleCode && (c.isReadyForMjpau || c.pgcOutcome == PgcDeliberationOutcome.diperakukan)) {
        return c.copyWith(
          stage: GovernanceStage.readyForMjpau,
          readiness: 'Ready for MJPAU — PGC Endorsed',
          mjpauSubmissionStatus: 'Ready for Submission to MJPAU',
        );
      }
      return c;
    }).toList();

    // Generate separate downstream MJPAU Draft V01 containing strictly eligible cases (Ready for MJPAU)
    generateMjpauPaper(pgcCycleCode: cycleCode, mjpauCycleCode: activeMjpauCycleCode);

    _addTimelineEvent(
      caseId: 'PGC-CLOSE-$cycleCode',
      title: 'PGC Deliberation Session Closed & Locked',
      description: 'Total Cases: $totalCases | Diperakukan: $diperakukan | Pindaan: $diperakukanDenganPindaan | Ditangguhkan: $ditangguhkan | Tidak Diperakukan: $tidakDiperakukan | Pending: 0 | Ready for MJPAU: $readyForMjpau',
      actor: 'Prof. Dr. Ahmad Zakaria (Dean) & Encik Hafiz bin Yusof (Secretariat)',
      eventType: 'deliberation_closed',
      badgeVariant: OrbitBadgeVariant.success,
    );

    MockGovernanceRepository.persistCases(_cases);
    MockGovernanceRepository.persistCycles(_cycles);
    _lastSavedStatus = 'PGC Deliberation Closed • $readyForMjpau cases routed to MJPAU Draft';
    notifyListeners();

    return {
      'success': true,
      'blocked': false,
      'totalCases': totalCases,
      'pendingCount': 0,
      'diperakukan': diperakukan,
      'diperakukanDenganPindaan': diperakukanDenganPindaan,
      'ditangguhkan': ditangguhkan,
      'tidakDiperakukan': tidakDiperakukan,
      'readyForMjpau': readyForMjpau,
    };
  }

  /// Reset in-memory mock repository state for unit/widget testing
  static void resetForTesting() {
    MockGovernanceRepository.resetPersistedData();
  }

  /// Reopen a closed PGC Deliberation session with audit trail
  void reopenPgcDeliberationSession({
    required String cycleCode,
    required String reason,
    required String reopenedBy,
  }) {
    final pgcKey = 'pgc_$cycleCode';
    final existingPgc = getMasterPaper(CommitteeType.pgc, cycleCode: cycleCode);
    final reopenedPaper = existingPgc.copyWith(
      isLocked: false,
      status: 'Active Deliberation',
    );
    _masterPapers[pgcKey] = reopenedPaper;
    _masterPapers['pgc_FoE_$cycleCode'] = reopenedPaper;
    _masterPapers['pgc_PGC Cycle 09/2026'] = reopenedPaper;
    _masterPapers['pgc_FoE_PGC Cycle 09/2026'] = reopenedPaper;

    // Remove generated MJPAU draft so unclosed session does not leak downstream
    _masterPapers.remove('mjpau_$activeMjpauCycleCode');
    _masterPapers.removeWhere((k, _) => k.startsWith('mjpau_'));

    _cycles = _cycles.map((c) {
      if (c.cycleCode == cycleCode) {
        return c.copyWith(
          status: CycleLifecycleStatus.meetingScheduled,
          decisionCompletionStatus: '$pgcDisposedCasesCount / $pgcTotalScheduledCases Decisions Recorded',
        );
      }
      return c;
    }).toList();

    MockGovernanceRepository.persistCases(_cases);
    MockGovernanceRepository.persistCycles(_cycles);

    _addTimelineEvent(
      caseId: 'PGC-REOPEN-$cycleCode',
      title: 'PGC Deliberation Session Reopened',
      description: 'Session unlocked by $reopenedBy. Reason: $reason',
      actor: reopenedBy,
      eventType: 'deliberation_reopened',
      badgeVariant: OrbitBadgeVariant.warning,
    );

    _lastSavedStatus = 'PGC Deliberation Reopened';
    notifyListeners();
  }

  /// Record live PGC decision endorsement during committee meeting
  void recordPgcDecision({
    required String caseId,
    required String outcome,
    required String deliberationNotes,
    String? conditions,
    required String recordedBy,
  }) {
    recordDecision(
      caseId: caseId,
      committee: CommitteeType.pgc,
      cycleCode: 'PGC Cycle 09/2026',
      decisionOutcome: outcome,
      decisionNotes: deliberationNotes,
      conditions: conditions,
      recordedBy: recordedBy,
      routeToMjpau: outcome.toLowerCase().contains('diperakukan') && !outcome.toLowerCase().contains('tidak'),
    );
  }

  // Action: Record Committee Decision (PGC or MJPAU)
  void recordDecision({
    required String caseId,
    required CommitteeType committee,
    required String cycleCode,
    required String decisionOutcome,
    required String decisionNotes,
    String? conditions,
    required String recordedBy,
    String? verifiedBy,
    bool routeToMjpau = true,
  }) {
    if (committee == CommitteeType.pgc) {
      final targetCase = _cases.firstWhere(
        (c) => c.id == caseId,
        orElse: () => throw StateError('Case $caseId not found in governance repository'),
      );
      if (!targetCase.canEnterPgcDeliberation) {
        throw StateError(
          'PGC Deliberation Hard Gate Violation: Case ${targetCase.id} (${targetCase.candidateName}) '
          'cannot record a PGC decision because it has not completed Program Director Endorsement, '
          'OUMGC Verification, and formal staging/publication into the PGC deliberation pathway.',
        );
      }
    }

    final verifier = verifiedBy ?? (committee == CommitteeType.pgc ? 'Prof. Dr. Ahmad Zakaria (Dean)' : 'Prof. Dato’ Dr. Mansor Fadzil (Chair)');
    final outcomeLower = decisionOutcome.toLowerCase();
    final isConditional = outcomeLower.contains('pindaan') ||
        outcomeLower.contains('conditional') ||
        outcomeLower.contains('amendment');
    final isDeferredOrRejected = outcomeLower.contains('ditangguhkan') ||
        outcomeLower.contains('tidak diperakukan') ||
        outcomeLower.contains('rejected') ||
        outcomeLower.contains('deferred') ||
        outcomeLower.contains('tolak');
    final isApproved = !isDeferredOrRejected && (outcomeLower.contains('approved') ||
        outcomeLower.contains('lulus') ||
        outcomeLower.contains('diperakukan') ||
        outcomeLower.contains('peraku') ||
        outcomeLower.contains('endorsed'));

    _cases = _cases.map((c) {
      if (c.id == caseId) {
        GovernanceStage nextStage;
        OperationalHandoff? handoff;
        PgcDecisionSnapshot? pgcSnap = c.pgcDecisionSnapshot;
        MjpauDecisionSnapshot? mjpauSnap = c.mjpauDecisionSnapshot;
        final meetingNum = GovernanceMeetingHelper.formatMeetingNumber(cycleCode);

        if (committee == CommitteeType.pgc) {
          pgcSnap = PgcDecisionSnapshot(
            cycleCode: cycleCode,
            decision: decisionOutcome,
            decisionNotes: decisionNotes,
            conditions: conditions,
            decisionDate: '28 Sep 2026',
            recordedBy: recordedBy,
            verifiedBy: verifier,
            snapshotTimestamp: DateTime.now().toIso8601String(),
          );

          if (isApproved && !isConditional && routeToMjpau) {
            nextStage = GovernanceStage.readyForMjpau;
          } else if (isApproved && isConditional) {
            nextStage = GovernanceStage.readyForPgc; // Pending amendment verification
          } else if (isApproved && !routeToMjpau) {
            nextStage = GovernanceStage.mjpauApprovedAwaitingExecution;
            handoff = _createHandoffPackage(c, cycleCode, null, decisionOutcome);
          } else if (outcomeLower.contains('ditangguhkan')) {
            nextStage = GovernanceStage.pgcScheduled; // Deferred for next PGC deliberation
          } else {
            nextStage = GovernanceStage.readyForPgc; // Not endorsed / returned
          }
        } else {
          // MJPAU decision
          mjpauSnap = MjpauDecisionSnapshot(
            caseId: c.id,
            mjpauCycle: cycleCode,
            decision: decisionOutcome,
            decisionDate: '15 Oct 2026',
            recordedBy: recordedBy,
            verifiedBy: verifier,
            remarks: decisionNotes,
            conditions: conditions,
            sourcePaperVersion: c.paper.version,
            snapshotTimestamp: DateTime.now().toIso8601String(),
            sourcePgcCycle: c.assignedCycleCode ?? c.pgcDecisionSnapshot?.cycleCode,
            sourcePgcDecision: c.pgcDecisionStatus,
            decisionNotes: decisionNotes,
          );

          if (isApproved) {
            nextStage = GovernanceStage.mjpauApprovedAwaitingExecution;
            handoff = _createHandoffPackage(c, c.assignedCycleCode ?? 'PGC Cycle 08/2026', cycleCode, decisionOutcome);
          } else {
            nextStage = GovernanceStage.readyForMjpau; // Returned/Deferred
          }
        }

        final decRecord = DecisionRecord(
          id: 'DEC-${DateTime.now().millisecondsSinceEpoch}',
          committee: committee,
          cycleCode: cycleCode,
          caseId: c.id,
          candidateName: c.candidateName,
          candidateId: c.candidateId,
          applicationType: c.applicationType,
          decisionOutcome: decisionOutcome,
          decisionNotes: decisionNotes,
          conditions: conditions,
          decisionDate: committee == CommitteeType.pgc ? '28 Sep 2026' : '15 Oct 2026',
          recordedBy: recordedBy,
          verifiedBy: verifier,
          effectiveStatus: isApproved ? 'Approved — Next Stage: ${nextStage.label}' : 'Not Approved / Deferred',
          nextStage: nextStage,
        );

        _decisionRecords.insert(0, decRecord);

        _addTimelineEvent(
          caseId: caseId,
          title: '${committee.shortLabel} Decision Recorded: $decisionOutcome',
          description: '$decisionNotes ${conditions != null ? "Conditions: $conditions" : ""}',
          actor: '$recordedBy / Verified by $verifier',
          eventType: 'decision',
          badgeVariant: isApproved ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
        );

        if (committee == CommitteeType.mjpau || (!routeToMjpau && isApproved)) {
          _syncWorkloadTaskForHandoff(
            governanceCase: c,
            handoff: handoff,
            outcome: decisionOutcome,
            conditions: conditions,
            committeeCycle: cycleCode,
            decisionRecordId: decRecord.id,
          );
        }

        final String mjpauStatus = committee == CommitteeType.pgc
            ? (isApproved && !isConditional
                ? 'Ready for Submission to MJPAU'
                : (isConditional ? 'Pending Amendment Verification' : 'Not Routed to MJPAU'))
            : c.mjpauSubmissionStatus;
        final bool shouldClearMjpauMeetingRef = committee == CommitteeType.pgc && isDeferredOrRejected;

        return c.copyWith(
          stage: nextStage,
          pgcDecisionStatus: committee == CommitteeType.pgc ? decisionOutcome : c.pgcDecisionStatus,
          mjpauSubmissionStatus: mjpauStatus,
          pgcMeetingRef: committee == CommitteeType.pgc ? (c.pgcMeetingRef ?? meetingNum) : c.pgcMeetingRef,
          mjpauMeetingRef: committee == CommitteeType.pgc && isApproved && !isConditional
              ? (c.mjpauMeetingRef ?? meetingNum)
              : null,
          clearMjpauMeetingRef: shouldClearMjpauMeetingRef,
          proposedCycleCode: committee == CommitteeType.pgc && isApproved
              ? 'MJPAU Cycle 09/2026'
              : c.proposedCycleCode,
          isAmendmentVerified: committee == CommitteeType.pgc ? (!isConditional && isApproved) : c.isAmendmentVerified,
          pgcDecisionSnapshot: pgcSnap,
          mjpauDecisionSnapshot: mjpauSnap,
          operationalHandoff: handoff,
          panelTracking: handoff?.panelTracking,
          readiness: committee == CommitteeType.pgc
              ? (isApproved
                  ? (isConditional ? 'PGC Endorsed (Pending Amendment)' : 'PGC Endorsed (Ready for MJPAU)')
                  : 'PGC Decision: $decisionOutcome')
              : (isApproved ? 'Approved by MJPAU' : 'Decision Recorded ($decisionOutcome)'),
          paper: committee == CommitteeType.pgc
              ? c.paper.copyWith(
                  version: 'V02',
                  status: decisionOutcome,
                  isLocked: true,
                  finalisedDate: '${DateTime.now().day.toString().padLeft(2, "0")} Sep 2026',
                  finalisedBy: recordedBy,
                  versionHistory: [
                    ...c.paper.versionHistory,
                    if (!c.paper.versionHistory.any((v) => v.version == 'V01'))
                      PaperVersionSnapshot(
                        version: 'V01',
                        generatedDate: c.paper.generatedDate.isNotEmpty ? c.paper.generatedDate : '05 Sep 2026, 10:00 AM',
                        finalisedDate: '28 Sep 2026, 10:00 AM',
                        finalisedBy: 'PGC Secretariat / Pre-Deliberation Draft',
                        summaryChanges: 'Draft Kertas Cadangan asal sebelum deliberasi PGC disimpan dalam repositori fakulti untuk rekod.',
                        contentSummary: '${c.paper.paperTitle} (Draf Pra-Mesyuarat)',
                      ),
                  ],
                )
              : c.paper,
        );
      }
      return c;
    }).toList();

    _cycles = _cycles.map((cycle) {
      if (cycle.cycleCode == cycleCode || (committee == CommitteeType.pgc && cycle.cycleCode == 'PGC Cycle 09/2026')) {
        return cycle.copyWith(
          decisionCompletionStatus: '$pgcDisposedCasesCount / $pgcTotalScheduledCases Decisions Recorded',
        );
      }
      return cycle;
    }).toList();

    _masterPapers.removeWhere((key, value) => !value.isLocked);

    MockGovernanceRepository.persistCasesAndCycles(_cases, _cycles);
    _lastSavedStatus = '${committee.shortLabel} decision recorded for case $caseId • $decisionOutcome';
    notifyListeners();
  }

  /// Update single case directly in repository and view model
  void updateCase(GovernanceCase updatedCase) {
    final idx = _cases.indexWhere((c) => c.id == updatedCase.id);
    if (idx != -1) {
      _cases[idx] = updatedCase;
    } else {
      _cases.add(updatedCase);
    }
    MockGovernanceRepository.persistCases(_cases);
    notifyListeners();
  }

  /// Submit single case paper to Secretariat
  void submitMjpauPaperToSecretariat(String caseId, {String submittedBy = 'Secretariat Officer'}) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        return c.copyWith(
          stage: GovernanceStage.mjpauScheduled,
          paper: c.paper.copyWith(
            status: 'Submitted',
            isLocked: true,
            finalisedBy: submittedBy,
            finalisedDate: DateTime.now().toIso8601String().substring(0, 10),
          ),
          mjpauSubmissionStatus: 'Submitted to Secretariat',
          readiness: 'Submitted to Secretariat — Awaiting Decision',
        );
      }
      return c;
    }).toList();

    MockGovernanceRepository.persistCases(_cases);
    notifyListeners();
  }

  /// Submit finalised Official MJPAU paper and verified external CV evidence to MJPAU Secretariat
  bool submitToMjpauSecretariat(String cycleCode) {
    // 1. Strict Gate: PGC session must be formally closed
    final pgcPaper = getMasterPaper(CommitteeType.pgc);
    if (!pgcPaper.isLocked) {
      _lastSavedStatus = 'Submission blocked: PGC deliberation session is not closed.';
      notifyListeners();
      return false;
    }

    // 2. Strict Gate: Generated MJPAU draft must exist
    final mjpauKey = 'mjpau_$cycleCode';
    final mjpauPaper = getMasterPaper(CommitteeType.mjpau, cycleCode: cycleCode);
    if (mjpauPaper.totalCases == 0) {
      _lastSavedStatus = 'Submission blocked: No eligible cases in MJPAU draft.';
      notifyListeners();
      return false;
    }

    // 3. Evidence Check: All required external CV evidence items must be verified
    final evidence = supportingEvidenceItems;
    final hasUnverified = evidence.any((e) => !e.isMjpauReady);
    if (hasUnverified) {
      _lastSavedStatus = 'Submission blocked: External academic CV unverified.';
      notifyListeners();
      return false;
    }

    // 4. Update MJPAU Paper status to Submitted and locked
    _masterPapers[mjpauKey] = mjpauPaper.copyWith(
      status: 'Submitted to Secretariat',
      finalisedDate: '28 Sep 2026, 05:45 PM',
      finalisedBy: 'Encik Hafiz bin Yusof (PGC Secretariat)',
      isLocked: true,
    );

    // 5. Update cases
    _cases = _cases.map((c) {
      if ((c.assignedCycleCode == cycleCode || (c.assignedCycleCode == 'PGC Cycle 09/2026' && c.isReadyForMjpau) || c.proposedCycleCode == cycleCode) &&
          (c.stage == GovernanceStage.readyForMjpau || c.stage == GovernanceStage.mjpauScheduled)) {
        return c.copyWith(
          mjpauSubmissionStatus: 'Submitted — Awaiting MJPAU Decision',
          stage: GovernanceStage.mjpauDecisionPending,
          readiness: 'Submitted — Awaiting MJPAU Decision',
        );
      }
      return c;
    }).toList();

    _addTimelineEvent(
      caseId: 'MJPAU-SUBMISSION-$cycleCode',
      title: 'Official MJPAU Paper Submitted to Secretariat',
      description: 'Official FoE MJPAU Paper (${mjpauPaper.totalCases} cases) and Supporting Evidence Register formally submitted to MJPAU Secretariat. Status updated to Submitted — Awaiting MJPAU Decision.',
      actor: 'Encik Hafiz bin Yusof (PGC Secretariat)',
      eventType: 'submission',
      badgeVariant: OrbitBadgeVariant.info,
    );

    MockGovernanceRepository.persistCases(_cases);
    _lastSavedStatus = 'Submitted to MJPAU Secretariat • Awaiting Decision';
    notifyListeners();
    return true;
  }

  /// Stage 1: Record formal MJPAU committee decision in session (creating canonical MjpauDecisionSnapshot)
  void recordMjpauCaseDecision({
    required String caseId,
    String? mjpauCycle,
    String? meetingCode,
    String? decision,
    String? outcome,
    String? decisionNotes,
    String? notes,
    String? conditions,
    bool? isConditional,
    required String recordedBy,
    String? verifiedBy,
    String? meetingDate,
  }) {
    final effectiveCycle = mjpauCycle ?? meetingCode ?? 'MJPAU-2026-01';
    final effectiveDecision = decision ?? outcome ?? 'Approved';
    final effectiveNotes = decisionNotes ?? notes ?? 'Formal MJPAU outcome recorded as $effectiveDecision.';
    final effectiveDate = meetingDate ?? '15 Oct 2026';
    final cond = (isConditional == true) ? (conditions ?? 'Subject to conditions') : conditions;

    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final snap = MjpauDecisionSnapshot(
          caseId: c.id,
          mjpauCycle: effectiveCycle,
          decision: effectiveDecision,
          decisionDate: effectiveDate,
          recordedBy: recordedBy,
          verifiedBy: verifiedBy ?? 'Prof. Dato’ Dr. Mansor Fadzil (Chair)',
          remarks: effectiveNotes,
          conditions: cond,
          sourcePaperVersion: c.paper.version,
          snapshotTimestamp: DateTime.now().toIso8601String(),
          sourcePgcCycle: c.assignedCycleCode ?? c.pgcDecisionSnapshot?.cycleCode,
          sourcePgcDecision: c.pgcDecisionStatus,
          decisionNotes: effectiveNotes,
          isConditional: isConditional ?? (effectiveDecision.toLowerCase().contains('syarat') || effectiveDecision.toLowerCase().contains('conditional')),
          isLocked: true,
        );

        final decRecord = DecisionRecord(
          id: 'DEC-MJPAU-${c.id}-${DateTime.now().millisecondsSinceEpoch}',
          committee: CommitteeType.mjpau,
          cycleCode: effectiveCycle,
          caseId: c.id,
          candidateName: c.candidateName,
          candidateId: c.candidateId,
          applicationType: c.applicationType,
          decisionOutcome: effectiveDecision,
          decisionNotes: effectiveNotes,
          conditions: cond,
          decisionDate: effectiveDate,
          recordedBy: recordedBy,
          verifiedBy: verifiedBy ?? 'Prof. Dato’ Dr. Mansor Fadzil (Chair)',
          effectiveStatus: snap.isApproved ? 'Approved by MJPAU — Awaiting Minutes' : 'Not Approved / Deferred by MJPAU',
          nextStage: snap.isApproved ? GovernanceStage.mjpauDecisionPending : GovernanceStage.readyForMjpau,
        );
        _decisionRecords.insert(0, decRecord);

        _addTimelineEvent(
          caseId: c.id,
          title: 'MJPAU Committee Decision Recorded: $effectiveDecision',
          description: 'Official Decision: $effectiveDecision • Recorded by $recordedBy • Remarks: $effectiveNotes',
          actor: '$recordedBy / Verified by ${verifiedBy ?? "Chair"}',
          eventType: 'mjpau_decision_recorded',
          badgeVariant: snap.badgeVariant,
        );

        return c.copyWith(
          stage: snap.isApproved ? GovernanceStage.mjpauDecisionPending : GovernanceStage.readyForMjpau,
          mjpauDecisionSnapshot: snap,
          mjpauSubmissionStatus: 'Decision Recorded: $effectiveDecision',
          readiness: 'Decision Recorded ($effectiveDecision) — Awaiting Minutes',
        );
      }
      return c;
    }).toList();

    MockGovernanceRepository.persistCases(_cases);
    _lastSavedStatus = 'MJPAU decision ($effectiveDecision) recorded for case $caseId • Awaiting Minutes';
    notifyListeners();
  }

  /// Stage 2: Confirm official MJPAU meeting minutes received by OUMGC (DEC-403)
  void confirmMjpauMinutes({
    required String caseId,
    String cycleCode = 'MJPAU-2026-01',
    String meetingDate = '15 Oct 2026',
    required String minutesReference,
    required String dateReceived,
    String officialDecision = 'Diluluskan',
    String? remarksConditions,
    String? sourceMinutesLink,
    required String confirmedBy,
    String? verifiedBy,
  }) {
    final targetCase = _cases.firstWhere(
      (c) => c.id == caseId,
      orElse: () => throw StateError('Case $caseId not found in governance repository'),
    );

    final outcomeLower = officialDecision.toLowerCase();
    final isRejected = outcomeLower.contains('tidak') ||
        outcomeLower.contains('tolak') ||
        outcomeLower.contains('reject');
    final isDeferred = !isRejected && (outcomeLower.contains('tangguh') || outcomeLower.contains('defer'));
    final isConditional = !isRejected && !isDeferred && (outcomeLower.contains('syarat') || outcomeLower.contains('conditional'));
    final isApproved = !isRejected && !isDeferred && !isConditional &&
        (outcomeLower.contains('lulus') || outcomeLower.contains('approved') || outcomeLower.contains('peraku'));

    final GovernanceStage proposedNextStage = (isApproved || isConditional)
        ? GovernanceStage.mjpauApprovedAwaitingExecution
        : (isDeferred ? GovernanceStage.mjpauDeferredRemediation : GovernanceStage.readyForMjpau);

    final guard = GovernanceGatekeeper.canTransition(
      targetCase,
      proposedNextStage,
      context: {
        'mjpauOutcome': officialDecision,
        'hasMinutes': true,
      },
    );
    if (!guard.isAllowed) {
      throw StateError('Cannot confirm MJPAU minutes for case $caseId: ${guard.reason}');
    }

    final minutesRecord = MjpauMinutesRecord(
      mjpauCycle: cycleCode,
      mjpauMeetingDate: meetingDate,
      minutesReference: minutesReference,
      dateReceived: dateReceived,
      decisionOutcome: officialDecision,
      minutesExcerpt: remarksConditions ?? 'Minit Mesyuarat $cycleCode mencatatkan keputusan $officialDecision bagi calon ini.',
      remarksConditions: remarksConditions,
      sourceMinutesLink: sourceMinutesLink ?? 'https://orbit.oum.edu.my/minutes/mjpau_09_2026.pdf',
      recordedBy: confirmedBy,
      recordedTimestamp: DateTime.now().toIso8601String(),
      verifiedBy: verifiedBy,
    );

    _cases = _cases.map((c) {
      if (c.id == caseId) {
        GovernanceStage nextStage;
        OperationalHandoff? handoff;

        if (isApproved || isConditional) {
          nextStage = GovernanceStage.mjpauApprovedAwaitingExecution;
          handoff = isConditional
              ? _createConditionalHandoffPackage(
                  c,
                  c.assignedCycleCode ?? 'PGC Cycle 09/2026',
                  cycleCode,
                  officialDecision,
                  remarksConditions ?? '',
                  minutesRef: minutesReference,
                )
              : _createHandoffPackage(
                  c,
                  c.assignedCycleCode ?? 'PGC Cycle 09/2026',
                  cycleCode,
                  officialDecision,
                  minutesRef: minutesReference,
                );
        } else if (isDeferred) {
          nextStage = GovernanceStage.mjpauDeferredRemediation;
          handoff = null;
        } else {
          nextStage = GovernanceStage.readyForMjpau;
          handoff = null;
        }

        final mjpauSnap = c.mjpauDecisionSnapshot ??
            MjpauDecisionSnapshot(
              caseId: c.id,
              mjpauCycle: cycleCode,
              decision: officialDecision,
              decisionDate: meetingDate,
              recordedBy: confirmedBy,
              verifiedBy: verifiedBy ?? 'Prof. Dato’ Dr. Mansor Fadzil (Chair)',
              remarks: remarksConditions,
              conditions: remarksConditions,
              sourcePaperVersion: c.paper.version,
              snapshotTimestamp: DateTime.now().toIso8601String(),
              sourcePgcCycle: c.assignedCycleCode ?? c.pgcDecisionSnapshot?.cycleCode,
              sourcePgcDecision: c.pgcDecisionStatus,
              decisionNotes: remarksConditions,
            );

        final decRecord = DecisionRecord(
          id: 'DEC-${DateTime.now().millisecondsSinceEpoch}',
          committee: CommitteeType.mjpau,
          cycleCode: cycleCode,
          caseId: c.id,
          candidateName: c.candidateName,
          candidateId: c.candidateId,
          applicationType: c.applicationType,
          decisionOutcome: officialDecision,
          decisionNotes: 'Rujukan Minit: $minutesReference • Tarikh Minit Diterima: $dateReceived • ${remarksConditions ?? ""}',
          conditions: remarksConditions,
          decisionDate: meetingDate,
          recordedBy: confirmedBy,
          verifiedBy: verifiedBy ?? 'Prof. Dato’ Dr. Mansor Fadzil (Chair)',
          effectiveStatus: (isApproved || isConditional)
              ? 'Approved by MJPAU — Routed to Operational Handoff'
              : 'Not Approved / Deferred by MJPAU',
          nextStage: nextStage,
        );
        _decisionRecords.insert(0, decRecord);

        _addTimelineEvent(
          caseId: caseId,
          title: 'MJPAU Minutes Confirmed: $officialDecision',
          description: 'Official Decision: $officialDecision • Minit Ref: $minutesReference • Received: $dateReceived • Confirmed by $confirmedBy',
          actor: '$confirmedBy / Verified by ${verifiedBy ?? "Chair"}',
          eventType: 'mjpau_minutes_confirmed',
          badgeVariant: (isApproved || isConditional) ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
        );

        _syncWorkloadTaskForHandoff(
          governanceCase: c,
          handoff: handoff,
          outcome: officialDecision,
          conditions: remarksConditions,
          committeeCycle: cycleCode,
          decisionRecordId: decRecord.id,
        );

        return c.copyWith(
          stage: nextStage,
          assignedCycleCode: c.assignedCycleCode ?? cycleCode,
          mjpauDecisionSnapshot: mjpauSnap,
          mjpauMinutesRecord: minutesRecord,
          mjpauSubmissionStatus: 'Minutes Confirmed: $officialDecision',
          operationalHandoff: handoff,
          clearOperationalHandoff: handoff == null,
          panelTracking: handoff?.panelTracking,
          readiness: (isApproved || isConditional)
              ? 'MJPAU Approved — Handoff Ready'
              : isDeferred
                  ? 'Remediation Required'
                  : 'MJPAU Minutes Confirmed ($officialDecision)',
        );
      }
      return c;
    }).toList();

    MockGovernanceRepository.persistCases(_cases);
    _lastSavedStatus = 'MJPAU minutes ($officialDecision) confirmed for case $caseId';
    notifyListeners();
  }

  /// Backward-compatible alias for single-case minutes capture
  void recordMjpauMinutesDecision({
    required String caseId,
    required String cycleCode,
    required String meetingDate,
    required String minutesReference,
    required String dateReceived,
    required String officialDecision,
    String? remarksConditions,
    String? sourceMinutesLink,
    required String recordedBy,
    String? verifiedBy,
  }) {
    confirmMjpauMinutes(
      caseId: caseId,
      cycleCode: cycleCode,
      meetingDate: meetingDate,
      minutesReference: minutesReference,
      dateReceived: dateReceived,
      officialDecision: officialDecision,
      remarksConditions: remarksConditions,
      sourceMinutesLink: sourceMinutesLink,
      confirmedBy: recordedBy,
      verifiedBy: verifiedBy,
    );
  }

  /// Record official MJPAU decisions on a per-candidate basis from official meeting minutes
  bool recordMjpauPerCaseDecisions({
    required MjpauMinutesHeader header,
    required Map<String, MjpauCaseDecisionInput> caseDecisions,
  }) {
    if (!isMjpauSubmitted(cycleCode: header.mjpauCycle)) {
      _lastSavedStatus = 'Record blocked: MJPAU paper must be submitted to Secretariat before recording outcome.';
      notifyListeners();
      return false;
    }

    // Validate all cases before mutating
    for (final entry in caseDecisions.entries) {
      final c = _cases.firstWhere(
        (item) => item.id == entry.key,
        orElse: () => throw StateError('Case ${entry.key} not found in governance repository'),
      );
      final outcome = entry.value.decisionOutcome;
      final isApproved = outcome == 'Diluluskan' || outcome.toLowerCase().contains('approved (diluluskan tanpa pindaan)');
      final isConditional = outcome == 'Diluluskan dengan Syarat' || outcome.toLowerCase().contains('bersyarat');
      final isDeferred = outcome == 'Ditangguhkan' || outcome.toLowerCase().contains('deferred');

      final GovernanceStage nextStage = (isApproved || isConditional)
          ? GovernanceStage.mjpauApprovedAwaitingExecution
          : (isDeferred ? GovernanceStage.mjpauDeferredRemediation : GovernanceStage.readyForMjpau);

      final guard = GovernanceGatekeeper.canTransition(
        c,
        nextStage,
        context: {
          'mjpauOutcome': outcome,
          'hasMinutes': true,
        },
      );
      if (!guard.isAllowed) {
        throw StateError('Cannot record MJPAU decision for case ${c.id}: ${guard.reason}');
      }
    }

    int approvedCount = 0;
    int conditionalCount = 0;
    int deferredCount = 0;
    int rejectedCount = 0;

    _cases = _cases.map((c) {
      final decisionInput = caseDecisions[c.id];
      if (decisionInput != null) {
        final outcome = decisionInput.decisionOutcome;
        final remarks = decisionInput.remarksConditions ?? '';
        final isApproved = outcome == 'Diluluskan' || outcome.toLowerCase().contains('approved (diluluskan tanpa pindaan)');
        final isConditional = outcome == 'Diluluskan dengan Syarat' || outcome.toLowerCase().contains('bersyarat');
        final isDeferred = outcome == 'Ditangguhkan' || outcome.toLowerCase().contains('deferred');
        final isRejected = outcome.contains('Tidak') || outcome.contains('Ditolak') || outcome.toLowerCase().contains('rejected');

        if (isApproved) approvedCount++;
        if (isConditional) conditionalCount++;
        if (isDeferred) deferredCount++;
        if (isRejected) rejectedCount++;

        final minutesRecord = MjpauMinutesRecord(
          mjpauCycle: header.mjpauCycle,
          mjpauMeetingDate: header.meetingDate,
          minutesReference: header.minutesReference,
          dateReceived: header.dateReceived,
          decisionOutcome: outcome,
          minutesExcerpt: remarks.isNotEmpty ? remarks : 'Official MJPAU decision recorded as $outcome.',
          remarksConditions: remarks.isNotEmpty ? remarks : null,
          sourceMinutesLink: header.sourceMinutesLink,
          recordedBy: header.recordedBy,
          recordedTimestamp: '28 Sep 2026, 05:00 PM',
          verifiedBy: header.verifiedBy,
        );

        OperationalHandoff? handoff;
        GovernanceStage nextStage;
        String readinessText;

        final pgcCycleCode = c.assignedCycleCode ?? c.pgcDecisionSnapshot?.cycleCode ?? 'PGC Cycle';
        if (isApproved) {
          nextStage = GovernanceStage.mjpauApprovedAwaitingExecution;
          readinessText = 'MJPAU Approved — Handoff Ready';
          handoff = _createHandoffPackage(c, pgcCycleCode, header.mjpauCycle, outcome, minutesRef: header.minutesReference);
        } else if (isConditional) {
          nextStage = GovernanceStage.mjpauApprovedAwaitingExecution;
          readinessText = 'MJPAU Approved with Conditions: $remarks';
          handoff = _createConditionalHandoffPackage(c, pgcCycleCode, header.mjpauCycle, outcome, remarks, minutesRef: header.minutesReference);
        } else if (isDeferred) {
          nextStage = GovernanceStage.mjpauDeferredRemediation;
          final retPt = decisionInput.returnPoint;
          readinessText = retPt != null && retPt.isNotEmpty
              ? 'Remediation Required (Return to $retPt)'
              : 'Remediation Required';
          handoff = null; // No execution handoff for deferred
        } else {
          nextStage = GovernanceStage.readyForMjpau;
          readinessText = 'MJPAU Tidak Diluluskan (Ditolak) — Keputusan Dimuktamadkan';
          handoff = null; // No execution handoff for rejected
        }

        final mjpauSnap = MjpauDecisionSnapshot(
          caseId: c.id,
          mjpauCycle: header.mjpauCycle,
          decision: outcome,
          decisionNotes: remarks.isNotEmpty ? remarks : 'Official MJPAU decision recorded as $outcome.',
          conditions: remarks.isNotEmpty ? remarks : null,
          remarks: remarks.isNotEmpty ? remarks : null,
          decisionDate: header.meetingDate,
          recordedBy: header.recordedBy,
          verifiedBy: header.verifiedBy,
          sourcePaperVersion: c.paper.version,
          snapshotTimestamp: DateTime.now().toIso8601String(),
          sourcePgcCycle: c.assignedCycleCode ?? c.pgcDecisionSnapshot?.cycleCode,
          sourcePgcDecision: c.pgcDecisionStatus,
          returnPoint: decisionInput.returnPoint,
        );

        final decisionRecord = DecisionRecord(
          id: 'DEC-MJPAU-${c.id}-${DateTime.now().millisecondsSinceEpoch}',
          caseId: c.id,
          candidateName: c.candidateName,
          candidateId: c.candidateId,
          applicationType: c.applicationType,
          committee: CommitteeType.mjpau,
          cycleCode: header.mjpauCycle,
          decisionOutcome: outcome,
          decisionNotes: '$remarks (Minutes Ref: ${header.minutesReference})',
          decisionDate: header.meetingDate,
          recordedBy: header.recordedBy,
          verifiedBy: header.verifiedBy,
          effectiveStatus: (isApproved || isConditional) ? 'Approved & Locked' : outcome,
          nextStage: nextStage,
        );
        _decisionRecords = [decisionRecord, ..._decisionRecords];

        _addTimelineEvent(
          caseId: c.id,
          title: 'Official MJPAU Minutes Decision: $outcome',
          description: 'Outcome: $outcome • Minit Ref: ${header.minutesReference} • Received: ${header.dateReceived} • Remarks: $remarks',
          actor: '${header.recordedBy} / Verified by ${header.verifiedBy}',
          eventType: 'mjpau_case_decision',
          badgeVariant: (isApproved || isConditional) ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
        );

        _syncWorkloadTaskForHandoff(
          governanceCase: c,
          handoff: handoff,
          outcome: outcome,
          conditions: remarks,
          committeeCycle: header.mjpauCycle,
          decisionRecordId: decisionRecord.id,
        );

        final meetingNum = GovernanceMeetingHelper.formatMeetingNumber(header.mjpauCycle);
        final lockedCasePaper = c.paper.copyWith(
          isLocked: true,
          status: 'Approved by MJPAU $meetingNum (Locked)',
          publicationState: 'Approved by MJPAU $meetingNum (Locked)',
          finalisedDate: header.meetingDate,
          finalisedBy: header.verifiedBy,
        );

        return c.copyWith(
          stage: nextStage,
          mjpauDecisionSnapshot: mjpauSnap,
          mjpauMinutesRecord: minutesRecord,
          mjpauSubmissionStatus: outcome,
          operationalHandoff: handoff,
          panelTracking: handoff?.panelTracking,
          readiness: readinessText,
          paper: lockedCasePaper,
        );
      }
      return c;
    }).toList();

    final meetingNum = GovernanceMeetingHelper.formatMeetingNumber(header.mjpauCycle);

    // Update MJPAU & upstream PGC cycle statuses to completed & locked
    _cycles = _cycles.map((cyc) {
      if (cyc.cycleCode == header.mjpauCycle) {
        return cyc.copyWith(
          status: CycleLifecycleStatus.completed,
          decisionCompletionStatus: '${caseDecisions.length} / ${caseDecisions.length} Decisions Recorded',
          paperBundleStatus: 'Approved by MJPAU $meetingNum · Locked & Archived',
        );
      }
      if (cyc.committee == CommitteeType.pgc && cyc.cycleCode == activePgcCycleCode) {
        return cyc.copyWith(
          status: CycleLifecycleStatus.completed,
          paperBundleStatus: 'Concluded & Locked (MJPAU $meetingNum)',
        );
      }
      return cyc;
    }).toList();

    // Permanently lock BOTH MJPAU Master Paper & upstream PGC Master Paper (global + affected faculties)
    final paperKey = 'mjpau_${header.mjpauCycle}';
    final existingPaper = _masterPapers[paperKey] ?? getMasterPaper(CommitteeType.mjpau, cycleCode: header.mjpauCycle);
    _masterPapers[paperKey] = existingPaper.copyWith(
      status: 'Keputusan MJPAU Direkodkan',
      isLocked: true,
      finalisedDate: header.meetingDate,
      finalisedBy: header.verifiedBy,
    );

    final pgcCode = activePgcCycleCode;
    final existingPgcPaper = _masterPapers['pgc_$pgcCode'] ?? getMasterPaper(CommitteeType.pgc, cycleCode: pgcCode);
    final lockedPgcMaster = existingPgcPaper.copyWith(
      status: 'Concluded & Locked (MJPAU $meetingNum)',
      isLocked: true,
      finalisedDate: header.meetingDate,
      finalisedBy: header.verifiedBy,
    );
    _masterPapers['pgc_$pgcCode'] = lockedPgcMaster;
    _masterPapers['pgc_PGC Cycle 09/2026'] = lockedPgcMaster;

    // Persist updated cases & cycles BEFORE writing to secondary storage services
    // so SharedStorageService listeners never reload stale pre-decision snapshots.
    MockGovernanceRepository.persistCases(_cases);
    MockGovernanceRepository.persistCycles(_cycles);

    // Group decided cases by faculty and transfer both PGC & MJPAU papers to Past Papers Archive
    final decidedCases = _cases.where((c) => caseDecisions.containsKey(c.id)).toList();
    final affectedFaculties = <String>{for (final c in decidedCases) c.facultyShort};
    for (final short in affectedFaculties) {
      final facFull = OrbitFaculty.fullName(short);
      final facCount = decidedCases.where((c) => c.facultyShort == short).length;
      final facMjpau = getMasterPaper(CommitteeType.mjpau, cycleCode: header.mjpauCycle, faculty: facFull);
      _masterPapers['mjpau_${short}_${header.mjpauCycle}'] = facMjpau.copyWith(
        status: 'Approved by MJPAU $meetingNum (Locked)',
        isLocked: true,
        finalisedDate: header.meetingDate,
        finalisedBy: header.verifiedBy,
      );
      final facPgc = getMasterPaper(CommitteeType.pgc, cycleCode: pgcCode, faculty: facFull);
      _masterPapers['pgc_${short}_$pgcCode'] = facPgc.copyWith(
        status: 'Concluded & Locked (MJPAU $meetingNum)',
        isLocked: true,
        finalisedDate: header.meetingDate,
        finalisedBy: header.verifiedBy,
      );

      ArchivedCommitteePaperService.instance.archiveConcludedCyclePapers(
        mjpauCycleCode: header.mjpauCycle,
        pgcCycleCode: pgcCode,
        facultyCode: short,
        facultyName: facFull,
        minutesReference: header.minutesReference,
        meetingDate: header.meetingDate,
        totalCases: facCount,
        recordedBy: header.recordedBy,
      );
    }

    _lastSavedStatus = 'MJPAU per-case outcomes recorded ($approvedCount Diluluskan, $conditionalCount Bersyarat, $deferredCount Ditangguhkan, $rejectedCount Ditolak)';
    notifyListeners();
    return true;
  }

  /// Manually record official MJPAU decision outcome from university minutes (delegates to per-case capture)
  bool recordMjpauOutcome({
    required String cycleCode,
    required String minutesRef,
    required String meetingDate,
    required String outcome,
    required String remarks,
    String dateReceived = '18 Okt 2026',
    String minutesLink = 'https://orbit.oum.edu.my/minutes/mjpau_09_2026.pdf',
    required String recordedBy,
    String verifiedBy = 'Prof. Dato’ Dr. Mansor Fadzil (Chair)',
  }) {
    final header = MjpauMinutesHeader(
      mjpauCycle: cycleCode,
      meetingDate: meetingDate,
      minutesReference: minutesRef,
      dateReceived: dateReceived,
      sourceMinutesLink: minutesLink,
      recordedBy: recordedBy,
      verifiedBy: verifiedBy,
    );

    final mjpauCases = currentMjpauCycleCases;
    final caseDecisions = <String, MjpauCaseDecisionInput>{};
    for (final c in mjpauCases) {
      caseDecisions[c.id] = MjpauCaseDecisionInput(
        caseId: c.id,
        decisionOutcome: outcome,
        remarksConditions: remarks,
      );
    }

    return recordMjpauPerCaseDecisions(
      header: header,
      caseDecisions: caseDecisions,
    );
  }

  /// Version control: Create an authorised new paper version (e.g. V01 -> V02)
  /// while preserving the locked submitted version immutably in versionHistory.
  bool createAuthorisedPaperRevision({
    String cycleCode = 'MJPAU-2026-01',
    String? authorisedBy,
    String? revisedBy,
    String? reason,
    String? justification,
    String? caseId,
  }) {
    final effectiveAuthorisedBy = authorisedBy ?? revisedBy ?? 'Governance Secretariat';
    final effectiveReason = reason ?? justification ?? 'Authorised administrative amendment';
    bool anyUpdated = false;

    // 1. Update Case Paper if caseId provided
    if (caseId != null) {
      _cases = _cases.map((c) {
        if (c.id == caseId) {
          final currentVersion = c.paper.version;
          final nextVerNum = (int.tryParse(currentVersion.replaceAll(RegExp(r'[^0-9]'), '')) ?? 1) + 1;
          final nextVer = 'V${nextVerNum.toString().padLeft(2, '0')}';

          final snapshot = PaperVersionSnapshot(
            version: currentVersion,
            generatedDate: c.paper.generatedDate,
            finalisedDate: c.paper.finalisedDate ?? DateTime.now().toIso8601String(),
            finalisedBy: c.paper.finalisedBy ?? effectiveAuthorisedBy,
            summaryChanges: 'Locked submitted version before amendment: $effectiveReason',
            contentSummary: 'Authorised revision created by $effectiveAuthorisedBy.',
            supersededBy: nextVer,
          );

          final updatedHistory = [...c.paper.versionHistory, snapshot];
          anyUpdated = true;

          _addTimelineEvent(
            caseId: c.id,
            title: 'Authorised Paper Revision: $nextVer Created',
            description: 'Version $currentVersion locked and archived. New version $nextVer generated. Reason: $effectiveReason (Authorised by: $effectiveAuthorisedBy)',
            actor: effectiveAuthorisedBy,
            eventType: 'paper_revision',
            badgeVariant: OrbitBadgeVariant.warning,
          );

          return c.copyWith(
            paper: c.paper.copyWith(
              version: nextVer,
              isLocked: false,
              status: 'Draft Revision ($nextVer)',
              versionHistory: updatedHistory,
            ),
          );
        }
        return c;
      }).toList();
    }

    // 2. Update Master Paper for the cycle
    final mjpauKey = 'mjpau_$cycleCode';
    final existingPaper = _masterPapers[mjpauKey] ?? getMasterPaper(CommitteeType.mjpau, cycleCode: cycleCode);
    if (existingPaper.isLocked) {
      final curVer = existingPaper.version;
      final nextVerNum = (int.tryParse(curVer.replaceAll(RegExp(r'[^0-9]'), '')) ?? 1) + 1;
      final nextVer = 'V${nextVerNum.toString().padLeft(2, '0')}';

      final snap = PaperVersionSnapshot(
        version: curVer,
        generatedDate: existingPaper.generatedDate,
        finalisedDate: existingPaper.finalisedDate ?? DateTime.now().toIso8601String(),
        finalisedBy: existingPaper.finalisedBy ?? effectiveAuthorisedBy,
        summaryChanges: 'Archived submitted master paper version before revision: $effectiveReason',
        contentSummary: 'Authorised revision $nextVer created by $effectiveAuthorisedBy.',
        supersededBy: nextVer,
      );

      _masterPapers[mjpauKey] = existingPaper.copyWith(
        version: nextVer,
        isLocked: false,
        status: 'Draft Revision ($nextVer)',
        versionHistory: [...existingPaper.versionHistory, snap],
      );
      anyUpdated = true;
    }

    if (anyUpdated) {
      MockGovernanceRepository.persistCases(_cases);
      _lastSavedStatus = 'Authorised revision generated for $cycleCode';
      notifyListeners();
      return true;
    }
    return false;
  }

  /// Update status of a specific task within an operational handoff package
  void updateHandoffTaskStatus({
    required String caseId,
    required String taskId,
    required bool isCompleted,
    String? notes,
    required String actor,
    String? evidenceReference,
    String? evidenceUrl,
  }) {
    final nowIso = DateTime.now().toIso8601String();
    final isConditionTask = taskId.contains('COND');

    _cases = _cases.map((c) {
      if (c.id == caseId && c.operationalHandoff != null) {
        final handoff = c.operationalHandoff!;
        final updatedTasks = handoff.tasks.map((t) {
          if (t.id == taskId) {
            return t.copyWith(
              isCompleted: isCompleted,
              completedAt: isCompleted ? (t.completedAt ?? nowIso.substring(0, 10)) : null,
              notes: notes ?? t.notes,
              evidenceReference: evidenceReference ?? t.evidenceReference,
              evidenceUrl: evidenceUrl ?? t.evidenceUrl,
              evidenceCapturedAt: (evidenceReference != null || evidenceUrl != null) ? nowIso : t.evidenceCapturedAt,
              evidenceCapturedBy: (evidenceReference != null || evidenceUrl != null) ? actor : t.evidenceCapturedBy,
            );
          }
          return t;
        }).toList();

        final allDone = updatedTasks.isNotEmpty && updatedTasks.every((t) => t.isCompleted);
        final anyNonCondDone = updatedTasks.where((t) => !t.id.contains('COND')).any((t) => t.isCompleted);

        String executionStatus = handoff.executionStatus;
        String? condDate = handoff.conditionFulfilledDate;
        String? condBy = handoff.conditionFulfilledBy;

        if (isConditionTask && isCompleted) {
          condDate = nowIso.substring(0, 10);
          condBy = actor;
          executionStatus = allDone ? 'Completed' : (anyNonCondDone ? 'In Progress' : 'Awaiting Execution');
        } else if (allDone) {
          executionStatus = 'Completed';
        } else if (anyNonCondDone) {
          executionStatus = 'In Progress';
        } else if (handoff.executionStatus != 'Blocked Pending Condition') {
          executionStatus = 'Awaiting Execution';
        }

        final updatedHandoff = handoff.copyWith(
          tasks: updatedTasks,
          executionStatus: executionStatus,
          conditionFulfilledDate: condDate,
          conditionFulfilledBy: condBy,
        );

        _addTimelineEvent(
          caseId: caseId,
          title: isConditionTask && isCompleted
              ? 'MJPAU Condition Cleared'
              : 'Operational Task ${isCompleted ? "Completed" : "Reopened"}: $taskId',
          description: isConditionTask && isCompleted
              ? 'Condition cleared by $actor.${evidenceReference != null ? " Evidence: $evidenceReference." : ""} Downstream tasks released.'
              : 'Task updated by $actor. Progress: ${updatedHandoff.completedTasksCount}/${updatedHandoff.totalTasksCount}${evidenceReference != null ? " • Evidence: $evidenceReference" : ""}',
          actor: actor,
          eventType: isConditionTask && isCompleted ? 'condition_cleared' : 'handoff_task_update',
          badgeVariant: isCompleted ? OrbitBadgeVariant.success : OrbitBadgeVariant.info,
        );

        // Bi-directional sync with Workload repository
        final taskStatus = isCompleted ? TaskStatus.completed : TaskStatus.assigned;
        MockWorkloadRepository.updateTaskStatusAndEvidence(
          taskId: taskId,
          newStatus: taskStatus,
          actor: actor,
          evidenceReference: evidenceReference,
          evidenceUrl: evidenceUrl,
        );

        // Update any newly actionable tasks in Workload repo
        for (final t in updatedTasks) {
          if (!t.isCompleted && t.isActionable(updatedTasks)) {
            final existingTeamTask = MockWorkloadRepository.findTaskById(t.id);
            if (existingTeamTask != null && existingTeamTask.status == TaskStatus.awaitingExternal) {
              MockWorkloadRepository.updateTaskStatusAndEvidence(
                taskId: t.id,
                newStatus: TaskStatus.assigned,
                actor: actor,
              );
            }
          }
        }

        return c.copyWith(operationalHandoff: updatedHandoff);
      }
      return c;
    }).toList();

    MockGovernanceRepository.persistCases(_cases);
    _lastSavedStatus = 'Handoff task updated for case $caseId';
    notifyListeners();
  }

  /// Explicit authorized condition clearance
  void clearHandoffCondition({
    required String caseId,
    required String actor,
    String? evidenceReference,
    String? evidenceUrl,
    String? notes,
  }) {
    final targetCase = _cases.firstWhere(
      (c) => c.id == caseId,
      orElse: () => throw StateError('Case $caseId not found in governance repository'),
    );
    final condTask = targetCase.operationalHandoff?.tasks.firstWhere(
      (t) => t.id.contains('COND'),
      orElse: () => throw StateError('No condition clearance task found for case $caseId'),
    );
    if (condTask != null) {
      updateHandoffTaskStatus(
        caseId: caseId,
        taskId: condTask.id,
        isCompleted: true,
        notes: notes,
        actor: actor,
        evidenceReference: evidenceReference,
        evidenceUrl: evidenceUrl,
      );
    }
  }

  /// Update overall execution status of an operational handoff package
  void updateHandoffExecutionStatus({
    required String caseId,
    required String executionStatus,
    required String actor,
  }) {
    _cases = _cases.map((c) {
      if (c.id == caseId && c.operationalHandoff != null) {
        final handoff = c.operationalHandoff!.copyWith(executionStatus: executionStatus);
        _addTimelineEvent(
          caseId: caseId,
          title: 'Handoff Execution Status: $executionStatus',
          description: 'Handoff status changed to $executionStatus by $actor',
          actor: actor,
          eventType: 'handoff_status_update',
          badgeVariant: OrbitBadgeVariant.info,
        );
        return c.copyWith(operationalHandoff: handoff);
      }
      return c;
    }).toList();

    MockGovernanceRepository.persistCases(_cases);
    _lastSavedStatus = 'Handoff execution status set to $executionStatus for case $caseId';
    notifyListeners();
  }

  /// Executes the next actionable (or specified) post-MJPAU operational handoff step,
  /// dispatching official letters/notifications, updating Task Board progress, and syncing
  /// downstream Assessor appointments only after post-MJPAU execution.
  bool executeNextOperationalHandoffStep({
    required String caseId,
    String? taskId,
    required String actor,
    String? notes,
  }) {
    final targetCase = _cases
        .where((c) => c.id == caseId || c.orbitCaseRef == caseId || c.candidateId == caseId)
        .firstOrNull;
    if (targetCase == null || targetCase.operationalHandoff == null) {
      return false;
    }

    final handoff = targetCase.operationalHandoff!;
    HandoffTask? targetTask;
    if (taskId != null && taskId.isNotEmpty) {
      targetTask = handoff.tasks.where((t) => t.id == taskId).firstOrNull;
    } else {
      targetTask = handoff.tasks
          .where((t) => !t.isCompleted && t.isActionable(handoff.tasks))
          .firstOrNull;
    }

    if (targetTask == null || targetTask.isCompleted || !targetTask.isActionable(handoff.tasks)) {
      return false;
    }

    final shortRef = targetCase.orbitCaseRef.isNotEmpty ? targetCase.orbitCaseRef : targetCase.id;
    final evidenceRef = 'EXEC-$shortRef-${targetTask.id.split('-').last}';
    final effectiveNotes = (notes != null && notes.trim().isNotEmpty)
        ? notes.trim()
        : 'Executed "${targetTask.title}" and issued official OUMGC notifications by $actor.';

    updateHandoffTaskStatus(
      caseId: targetCase.id,
      taskId: targetTask.id,
      isCompleted: true,
      notes: effectiveNotes,
      actor: actor,
      evidenceReference: evidenceRef,
    );

    final updatedCase = _cases.where((c) => c.id == targetCase.id).firstOrNull;
    final isProposalCase = targetCase.applicationType.contains('PGR12-1') ||
        targetCase.applicationType.toLowerCase().contains('proposal defence');
    final isReleaseStep = targetTask.title.toLowerCase().contains('appointment') ||
        targetTask.title.toLowerCase().contains('letter') ||
        targetTask.id.contains('T01') ||
        targetTask.id.contains('APPT') ||
        (updatedCase?.operationalHandoff?.tasks.every((t) => t.isCompleted) ?? false);

    if (isProposalCase && isReleaseStep) {
      AssessorAppointmentService.releaseAppointmentsForCandidate(
        targetCase.candidateId,
        actor: actor,
      );
      if (updatedCase != null) {
        var tracking = updatedCase.effectivePanelTracking;
        for (final m in tracking.members) {
          if (m.appointmentStatus == NomineeAppointmentStatus.notReady ||
              m.appointmentStatus == NomineeAppointmentStatus.readyToRelease) {
            tracking = tracking.updateMember(
              m.copyWith(
                appointmentStatus: NomineeAppointmentStatus.released,
                appointmentReleasedAt: DateTime.now().toIso8601String(),
              ),
            );
          }
        }
        _cases = _cases.map((existing) {
          if (existing.id == targetCase.id) {
            return existing.copyWith(
              panelTracking: tracking,
              operationalHandoff: existing.operationalHandoff?.copyWith(panelTracking: tracking),
            );
          }
          return existing;
        }).toList();
      }
    }

    if (SupervisionHandoffExecutionService.isSupervisionGovernanceCase(
            targetCase) &&
        updatedCase != null) {
      if (targetTask.id.endsWith('-01')) {
        SupervisionHandoffExecutionService.instance.dispatchSupervisionPackage(
          updatedCase,
          actor: actor,
          remarks: notes,
        );
      } else if (targetTask.id.endsWith('-02')) {
        final offer = SupervisionHandoffExecutionService.instance
            .previewOrSyncFromCase(updatedCase);
        if (!offer.isAccepted) {
          SupervisionHandoffExecutionService.instance.acceptSupervisionOffer(
            offer.offerId,
            supervisorName:
                '${offer.incomingSupervisorName} (Verified by $actor)',
          );
        }
      }
    }

    _addTimelineEvent(
      caseId: targetCase.id,
      title: 'Official Execution Dispatched: ${targetTask.title}',
      description: 'Formal execution & notification sent for ${targetCase.candidateName} (${targetCase.orbitCaseRef}). Evidence: $evidenceRef.',
      actor: actor,
      eventType: 'handoff_execution_dispatched',
      badgeVariant: OrbitBadgeVariant.success,
    );

    MockGovernanceRepository.persistCases(_cases);
    _lastSavedStatus = 'Executed step "${targetTask.title}" for ${targetCase.candidateName} ($evidenceRef)';
    notifyListeners();
    return true;
  }

  /// Canonical Stage Filtering for MJPAU Workspace
  List<GovernanceCase> getMjpauCases(String cycleCode, {String? stageTab}) {
    final inCycle = _cases.where((c) => c.assignedCycleCode == cycleCode || c.proposedCycleCode == cycleCode).toList();

    if (stageTab == null || stageTab == 'All' || stageTab.isEmpty) {
      return inCycle;
    }

    if (stageTab == 'Ready for MJPAU') {
      return readyForMjpauCases;
    }

    final targetStage = MjpauWorkspaceStageHelper.fromTabName(stageTab);
    return inCycle.where((c) => MjpauWorkspaceStageHelper.resolveStage(c) == targetStage).toList();
  }

  /// Calculate mathematically reconciled 7-stage summary for MJPAU Cycle Workspace
  MjpauCycleSummary getMjpauSummary(String cycleCode) {
    final ready = readyForMjpauCases.length;
    final inCycle = _cases.where((c) => c.assignedCycleCode == cycleCode || c.proposedCycleCode == cycleCode).toList();
    int prep = 0;
    int submitted = 0;
    int pending = 0;
    int decRecorded = 0;
    int awaitingMin = 0;
    int minConfirmed = 0;
    int handoff = 0;

    for (final c in inCycle) {
      final stage = MjpauWorkspaceStageHelper.resolveStage(c);
      switch (stage) {
        case MjpauWorkspaceStage.readyForMjpau:
          break;
        case MjpauWorkspaceStage.paperPreparation:
          prep++;
          break;
        case MjpauWorkspaceStage.submitted:
          submitted++;
          break;
        case MjpauWorkspaceStage.decisionPending:
          pending++;
          break;
        case MjpauWorkspaceStage.decisionRecorded:
          decRecorded++;
          break;
        case MjpauWorkspaceStage.awaitingMinutes:
          awaitingMin++;
          break;
        case MjpauWorkspaceStage.minutesConfirmed:
          minConfirmed++;
          break;
        case MjpauWorkspaceStage.operationalHandoff:
          handoff++;
          break;
      }
    }

    final totalInCycle = prep + submitted + pending + decRecorded + awaitingMin + minConfirmed + handoff;

    return MjpauCycleSummary(
      cycleCode: cycleCode,
      readyForMjpauCount: ready,
      paperPreparationCount: prep,
      submittedCount: submitted,
      decisionPendingCount: pending,
      decisionRecordedCount: decRecorded,
      awaitingMinutesCount: awaitingMin,
      minutesConfirmedCount: minConfirmed,
      handoffCount: handoff,
      totalCasesCount: totalInCycle,
    );
  }

  List<HandoffTask> _generateHandoffTasks(GovernanceCase c, {String? condition}) {
    final tasks = <HandoffTask>[];
    final isConditional = condition != null && condition.isNotEmpty;
    final primary = c.currentOwner.isNotEmpty ? c.currentOwner : 'Operational Lead';
    final backup = c.backupOwner.isNotEmpty ? c.backupOwner : 'Assistant Registrar';
    final condTaskId = 'TASK-${c.id}-COND';

    if (isConditional) {
      tasks.add(
        HandoffTask(
          id: condTaskId,
          title: 'Verify and clear MJPAU condition: $condition',
          assignee: primary,
          targetSla: '',
          notes: condition,
          dependsOnTaskIds: const [],
        ),
      );
    }

    final entryPrerequisites = isConditional ? [condTaskId] : const <String>[];
    final appUpper = c.applicationType.toUpperCase();

    if (appUpper.contains('PGR12-1') || appUpper.contains('PROPOSAL DEFENCE') || appUpper.contains('ASSESSOR')) {
      final t01Id = 'TASK-${c.id}-01';
      final t02Id = 'TASK-${c.id}-02';
      final t03Id = 'TASK-${c.id}-03';
      final t04Id = 'TASK-${c.id}-04';
      final t05Id = 'TASK-${c.id}-05';
      final t06Id = 'TASK-${c.id}-06';

      tasks.addAll([
        HandoffTask(
          id: t01Id,
          title: 'Verify Approved Assessor Nominees & Issue Appointments',
          assignee: primary,
          targetSla: '',
          dependsOnTaskIds: entryPrerequisites,
        ),
        HandoffTask(
          id: t02Id,
          title: 'Assessor Acceptance & COI Clearance',
          assignee: primary,
          targetSla: '',
          dependsOnTaskIds: [t01Id],
        ),
        HandoffTask(
          id: t03Id,
          title: 'Dispatch Proposal & Start 1-Month Reading Period',
          assignee: backup,
          targetSla: '',
          dependsOnTaskIds: [t02Id],
        ),
        HandoffTask(
          id: t04Id,
          title: 'Receive Assessor Evaluation Reports (1-Month Reading Clock)',
          assignee: primary,
          targetSla: '1 Month',
          dependsOnTaskIds: [t03Id],
        ),
        HandoffTask(
          id: t05Id,
          title: 'Establish Tentative Date & Appoint Independent Chairperson',
          assignee: primary,
          targetSla: '',
          dependsOnTaskIds: [t02Id],
        ),
        HandoffTask(
          id: t06Id,
          title: 'Candidate/Panel Availability Confirmation & Session Logistics',
          assignee: backup,
          targetSla: '',
          dependsOnTaskIds: [t04Id, t05Id],
        ),
      ]);
    } else if (appUpper.contains('PGR12-2') || appUpper.contains('VIVA') || appUpper.contains('EXAMINER')) {
      final t01Id = 'TASK-${c.id}-01';
      final t02Id = 'TASK-${c.id}-02';
      final t03Id = 'TASK-${c.id}-03';
      final t04Id = 'TASK-${c.id}-04';
      final t05Id = 'TASK-${c.id}-05';
      final t06Id = 'TASK-${c.id}-06';

      tasks.addAll([
        HandoffTask(
          id: t01Id,
          title: 'Verify Approved Examiner Nominees & Issue Appointments',
          assignee: primary,
          targetSla: '',
          dependsOnTaskIds: entryPrerequisites,
        ),
        HandoffTask(
          id: t02Id,
          title: 'Examiner Acceptance & COI Clearance',
          assignee: primary,
          targetSla: '',
          dependsOnTaskIds: [t01Id],
        ),
        HandoffTask(
          id: t03Id,
          title: 'Dispatch Thesis & Start 1-Month Reading Period',
          assignee: backup,
          targetSla: '',
          dependsOnTaskIds: [t02Id],
        ),
        HandoffTask(
          id: t04Id,
          title: 'Receive Examiner Evaluation Reports (1-Month Reading Clock)',
          assignee: primary,
          targetSla: '1 Month',
          dependsOnTaskIds: [t03Id],
        ),
        HandoffTask(
          id: t05Id,
          title: 'Establish Tentative Date & Appoint Independent Chairperson',
          assignee: primary,
          targetSla: '',
          dependsOnTaskIds: [t02Id],
        ),
        HandoffTask(
          id: t06Id,
          title: 'Candidate/Panel Availability Confirmation & Session Logistics',
          assignee: backup,
          targetSla: '',
          dependsOnTaskIds: [t04Id, t05Id],
        ),
      ]);
    } else if (appUpper.contains('PGR01') || appUpper.contains('PGR02') || appUpper.contains('SUPERVISOR')) {
      final t01Id = 'TASK-${c.id}-01';
      final t02Id = 'TASK-${c.id}-02';

      tasks.addAll([
        HandoffTask(
          id: t01Id,
          title: appUpper.contains('PGR02')
              ? 'Execute supervision change/addition handover and issue letters'
              : 'Issue formal supervisor appointment letter',
          assignee: primary,
          targetSla: '',
          dependsOnTaskIds: entryPrerequisites,
        ),
        HandoffTask(
          id: t02Id,
          title: appUpper.contains('PGR02')
              ? 'Supervision panel acceptance & update academic registry'
              : 'Supervisor acceptance & update academic registry',
          assignee: backup,
          targetSla: '',
          dependsOnTaskIds: [t01Id],
        ),
      ]);
    } else {
      final t01Id = 'TASK-${c.id}-01';
      final t02Id = 'TASK-${c.id}-02';

      tasks.addAll([
        HandoffTask(
          id: t01Id,
          title: 'Execute approved governance decision in academic registry',
          assignee: primary,
          targetSla: '',
          dependsOnTaskIds: entryPrerequisites,
        ),
        HandoffTask(
          id: t02Id,
          title: 'Issue notifications to candidate and faculty',
          assignee: backup,
          targetSla: '',
          dependsOnTaskIds: [t01Id],
        ),
      ]);
    }

    return tasks;
  }

  /// Supporting evidence register for External Academic CVs
  List<SupportingEvidenceItem> get supportingEvidenceItems => _repository.getSupportingEvidenceItems();
  List<SupportingEvidenceItem> get supportingEvidence => supportingEvidenceItems;

  /// Official Faculty PGC Meeting Members for automated attendance
  List<CommitteeMember> get facultyPgcMembers => _repository.getFacultyPgcMembers();
  List<CommitteeMember> getFacultyPgcMembers([String? faculty]) => _repository.getFacultyPgcMembers(faculty);

  OperationalHandoff _createHandoffPackage(
    GovernanceCase c,
    String pgcCycle,
    String? mjpauCycle,
    String finalStatus, {
    String? minutesRef,
  }) {
    String nextAction;
    switch (c.applicationType) {
      case 'PGR01':
        nextAction = 'Issue formal supervisor appointment letter & update candidature record';
        break;
      case 'PGR02':
        nextAction = 'Execute supervision handover & update academic registry';
        break;
      case 'PGR12-1':
        nextAction = 'Coordinate & confirm Proposal Defence session date and manage panel appointment';
        break;
      case 'PGR12-2':
        nextAction = 'Coordinate & confirm Viva Voce session date and manage examiner panel appointment';
        break;
      default:
        nextAction = 'Execute approved governance decision in operational workflow';
        break;
    }

    final decisionMethodStr = c.pgcDecisionSnapshot?.decisionMethod ??
        (c.isCircularResolution ? 'Circular Resolution' : (c.isMeetingMode ? 'Meeting Mode' : c.decisionMethod.label));

    PanelExecutionTracking? panelTracking;
    final isPgr12 = c.applicationType.toUpperCase().contains('PGR12') ||
        c.applicationType.toUpperCase().contains('PROPOSAL DEFENCE') ||
        c.applicationType.toUpperCase().contains('VIVA') ||
        c.applicationType.toUpperCase().contains('ASSESSOR') ||
        c.applicationType.toUpperCase().contains('EXAMINER');
    if (isPgr12) {
      final members = <MemberExecutionRecord>[];
      for (final nom in c.paper.examinerNominees) {
        if (!nom.isNotApplicable) {
          members.add(
            MemberExecutionRecord(
              nomineeId: nom.id ?? nom.name,
              displayName: nom.name,
              role: nom.role,
              isExternal: nom.isExternal,
              appointmentStatus: NomineeAppointmentStatus.notReady,
              coiStatus: NomineeCoiStatus.pendingDeclaration,
            ),
          );
        }
      }
      panelTracking = PanelExecutionTracking(
        members: members,
        chairperson: null,
      );
    }

    return OperationalHandoff(
      id: 'HANDOFF-${DateTime.now().millisecondsSinceEpoch}-${c.id}',
      caseId: c.id,
      candidateName: c.candidateName,
      candidateId: c.candidateId,
      applicationType: c.applicationType,
      approvalDate: '28 Sep 2026',
      pgcCycle: pgcCycle,
      mjpauCycle: mjpauCycle,
      finalGovernanceStatus: finalStatus,
      primaryOwner: c.currentOwner,
      backupOwner: c.backupOwner,
      operationalTeam: c.team,
      nextRequiredAction: nextAction,
      handoffDate: '29 Sep 2026',
      executionStatus: 'Awaiting Execution',
      tasks: _generateHandoffTasks(c),
      minutesReference: minutesRef,
      decisionMethod: decisionMethodStr,
      sessionScheduling: c.sessionScheduling,
      isStaffCandidate: c.isStaffCandidate,
      panelTracking: panelTracking,
    );
  }

  OperationalHandoff _createConditionalHandoffPackage(
    GovernanceCase c,
    String pgcCycle,
    String? mjpauCycle,
    String finalStatus,
    String condition, {
    String? minutesRef,
  }) {
    final decisionMethodStr = c.pgcDecisionSnapshot?.decisionMethod ??
        (c.isCircularResolution ? 'Circular Resolution' : (c.isMeetingMode ? 'Meeting Mode' : c.decisionMethod.label));

    PanelExecutionTracking? panelTracking;
    final isPgr12 = c.applicationType.toUpperCase().contains('PGR12') ||
        c.applicationType.toUpperCase().contains('PROPOSAL DEFENCE') ||
        c.applicationType.toUpperCase().contains('VIVA') ||
        c.applicationType.toUpperCase().contains('ASSESSOR') ||
        c.applicationType.toUpperCase().contains('EXAMINER');
    if (isPgr12) {
      final members = <MemberExecutionRecord>[];
      for (final nom in c.paper.examinerNominees) {
        if (!nom.isNotApplicable) {
          members.add(
            MemberExecutionRecord(
              nomineeId: nom.id ?? nom.name,
              displayName: nom.name,
              role: nom.role,
              isExternal: nom.isExternal,
              appointmentStatus: NomineeAppointmentStatus.notReady,
              coiStatus: NomineeCoiStatus.pendingDeclaration,
            ),
          );
        }
      }
      panelTracking = PanelExecutionTracking(
        members: members,
        chairperson: null,
      );
    }

    return OperationalHandoff(
      id: 'HANDOFF-${DateTime.now().millisecondsSinceEpoch}-${c.id}',
      caseId: c.id,
      candidateName: c.candidateName,
      candidateId: c.candidateId,
      applicationType: c.applicationType,
      approvalDate: '28 Sep 2026',
      pgcCycle: pgcCycle,
      mjpauCycle: mjpauCycle,
      finalGovernanceStatus: '$finalStatus (Condition: $condition)',
      primaryOwner: c.currentOwner,
      backupOwner: c.backupOwner,
      operationalTeam: c.team,
      nextRequiredAction: 'Hold execution until condition fulfilled: $condition',
      handoffDate: '29 Sep 2026',
      executionStatus: 'Blocked Pending Condition',
      tasks: _generateHandoffTasks(c, condition: condition),
      minutesReference: minutesRef,
      decisionMethod: decisionMethodStr,
      sessionScheduling: c.sessionScheduling,
      isStaffCandidate: c.isStaffCandidate,
      panelTracking: panelTracking,
    );
  }

  void _syncWorkloadTaskForHandoff({
    required GovernanceCase governanceCase,
    required OperationalHandoff? handoff,
    required String outcome,
    required String? conditions,
    required String committeeCycle,
    required String decisionRecordId,
  }) {
    final outcomeLower = outcome.toLowerCase();
    final isDeferred = outcomeLower.contains('tangguh') || outcomeLower.contains('defer');

    if (handoff == null && !isDeferred) {
      MockWorkloadRepository.removeExecutionTask(governanceCase.id);
      return;
    }

    if (isDeferred) {
      final isAssigned = governanceCase.currentOwner.isNotEmpty && governanceCase.currentOwner != 'Unassigned';
      final primary = isAssigned ? governanceCase.currentOwner : 'Unassigned';
      final remedTask = TeamTask(
        id: 'TASK-REMED-${governanceCase.id}',
        title: 'Remediate Deferred Case — ${governanceCase.candidateName} (${governanceCase.applicationType})',
        category: 'Governance Remediation',
        caseReference: '${governanceCase.orbitCaseRef} · ${governanceCase.candidateName} (${governanceCase.candidateId})',
        primaryOwner: primary,
        backupOwner: (governanceCase.backupOwner.isNotEmpty) ? governanceCase.backupOwner : 'Prototype Staff B',
        managerOversight: 'Prototype Manager (OUMGC)',
        priority: TaskPriority.high,
        dueDate: '12 Oct 2026',
        estimatedEffortHours: 3.0,
        actualEffortHours: 0.0,
        status: TaskStatus.inProgress,
        executionStatusLabel: 'Remediation Required',
        instructions: conditions != null && conditions.isNotEmpty
            ? 'Tindakan Pembetulan / Remediation: $conditions. Sediakan dokumen pembetulan untuk pertimbangan semula.'
            : 'Sediakan dokumen pembetulan untuk pertimbangan semula dalam kitaran MJPAU akan datang.',
        conditionsText: conditions,
        candidateId: governanceCase.candidateId,
        governanceCaseId: governanceCase.id,
        mjpauDecisionId: decisionRecordId,
        committeeCycle: committeeCycle,
        applicationType: governanceCase.applicationType,
        isExecutionTask: false,
      );
      MockWorkloadRepository.addExecutionTask(remedTask);
      return;
    }

    if (handoff == null) return;

    final isConditional = outcomeLower.contains('syarat') || outcomeLower.contains('conditional');
    final isAssigned = governanceCase.currentOwner.isNotEmpty && governanceCase.currentOwner != 'Unassigned';
    final primary = isAssigned ? governanceCase.currentOwner : 'Unassigned';
    final backup = governanceCase.backupOwner.isNotEmpty ? governanceCase.backupOwner : 'Assistant Registrar';

    final teamTasks = <TeamTask>[];
    for (final ht in handoff.tasks) {
      final isTaskBlocked = ht.isBlockedByDependencies(handoff.tasks);
      final isTaskDone = ht.isCompleted;
      final TaskStatus taskStatus = isTaskDone
          ? TaskStatus.completed
          : (isTaskBlocked
              ? TaskStatus.awaitingExternal
              : (ht.assignee.isNotEmpty && ht.assignee != 'Unassigned'
                  ? TaskStatus.assigned
                  : TaskStatus.unassigned));
      final String taskStatusLabel = isTaskDone
          ? 'Completed'
          : (isTaskBlocked
              ? (isConditional && !ht.id.contains('COND') && handoff.executionStatus == 'Blocked Pending Condition' && ht.dependsOnTaskIds.any((id) => id.contains('COND'))
                  ? 'Blocked — Pending Condition Clearance'
                  : 'Blocked by Prerequisite')
              : (isConditional && !ht.id.contains('COND') && handoff.executionStatus == 'Blocked Pending Condition'
                  ? 'Blocked — Pending Condition Clearance'
                  : 'Actionable / In Progress'));

      teamTasks.add(
        TeamTask(
          id: ht.id,
          title: ht.title,
          category: 'Governance Execution',
          caseReference: '${governanceCase.orbitCaseRef} · ${governanceCase.candidateName} (${governanceCase.candidateId})',
          primaryOwner: ht.assignee.isNotEmpty ? ht.assignee : primary,
          backupOwner: backup,
          managerOversight: 'Prototype Manager (OUMGC)',
          priority: TaskPriority.high,
          dueDate: ht.targetSla.isNotEmpty ? ht.targetSla : 'Ongoing',
          estimatedEffortHours: 2.0,
          actualEffortHours: 0.0,
          status: taskStatus,
          executionStatusLabel: taskStatusLabel,
          instructions: ht.notes ?? handoff.nextRequiredAction,
          conditionsText: isConditional ? conditions : null,
          dependsOnTaskIds: ht.dependsOnTaskIds,
          candidateId: governanceCase.candidateId,
          governanceCaseId: governanceCase.id,
          mjpauDecisionId: decisionRecordId,
          operationalHandoffId: handoff.id,
          committeeCycle: committeeCycle,
          applicationType: governanceCase.applicationType,
          isExecutionTask: true,
          completedAt: ht.completedAt,
          evidenceReference: ht.evidenceReference,
          evidenceUrl: ht.evidenceUrl,
          evidenceCapturedAt: ht.evidenceCapturedAt,
          evidenceCapturedBy: ht.evidenceCapturedBy,
        ),
      );
    }

    MockWorkloadRepository.addExecutionTasks(teamTasks);
  }

  // Action: Assign 4-Tier Case Ownership
  void assignCaseOwner(String caseId, String primaryOwner, String backupOwner) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        _addTimelineEvent(
          caseId: caseId,
          title: 'Case Ownership Reassigned',
          description: 'Primary: $primaryOwner, Backup: $backupOwner',
          actor: 'Prototype Manager (OUMGC Oversight)',
          eventType: 'reassign',
          badgeVariant: OrbitBadgeVariant.secondary,
        );
        return c.copyWith(currentOwner: primaryOwner, backupOwner: backupOwner);
      }
      return c;
    }).toList();
    notifyListeners();
  }

  // Action: Attach Assessor Nominees when missing from prior stage
  void attachAssessorNominees({
    required String caseId,
    required List<ExaminerNominee> nominees,
    required String actor,
  }) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final updatedPaper = c.paper.copyWith(examinerNominees: nominees);
        final members = nominees.where((n) => !n.isNotApplicable).map((n) {
          return MemberExecutionRecord(
            nomineeId: n.id ?? n.name,
            displayName: n.name,
            role: n.role,
            isExternal: n.isExternal,
            appointmentStatus: NomineeAppointmentStatus.readyToRelease,
            coiStatus: NomineeCoiStatus.pendingDeclaration,
            reportStatus: ReportReceiptStatus.pending,
          );
        }).toList();

        final tracking = PanelExecutionTracking(
          members: members,
          chairperson: c.panelTracking?.chairperson ?? c.operationalHandoff?.panelTracking?.chairperson,
        );

        final updatedHandoff = c.operationalHandoff?.copyWith(panelTracking: tracking);

        _addTimelineEvent(
          caseId: caseId,
          title: 'Assessor Nominees Attached (${nominees.length} Assessors)',
          description: 'Nominee records attached by $actor. Appointment release unlocked.',
          actor: actor,
          eventType: 'nominees_attached',
          badgeVariant: OrbitBadgeVariant.info,
        );

        return c.copyWith(
          paper: updatedPaper,
          panelTracking: tracking,
          operationalHandoff: updatedHandoff,
        );
      }
      return c;
    }).toList();

    _syncOperationalTasks(caseId);
    MockGovernanceRepository.persistCases(_cases);
    _lastSavedStatus = 'Assessor nominees attached for case $caseId';
    notifyListeners();
  }

  // Action: Return to M02 Applications Management Centre if defect found
  void returnToM02(String caseId, String reason) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        _addTimelineEvent(
          caseId: caseId,
          title: 'Returned to M02 Applications Management',
          description: 'Case returned for administrative correction: $reason',
          actor: 'Prototype Senior Officer E (Delegated Operational Authority)',
          eventType: 'returned',
          badgeVariant: OrbitBadgeVariant.critical,
        );
        return c.copyWith(
          readiness: 'Returned to M02',
          governanceIssues: reason,
        );
      }
      return c;
    }).toList();
    notifyListeners();
  }

  void _addTimelineEvent({
    required String caseId,
    required String title,
    required String description,
    required String actor,
    required String eventType,
    required OrbitBadgeVariant badgeVariant,
  }) {
    final event = GovernanceTimelineEvent(
      id: 'EVT-${DateTime.now().millisecondsSinceEpoch}',
      caseId: caseId,
      timestamp: '25 Sep 2026, 04:15 PM',
      title: title,
      description: description,
      actor: actor,
      eventType: eventType,
      badgeVariant: badgeVariant,
    );
    _timelineEvents.insert(0, event);
  }

  void _syncCycleCaseCount(String cycleCode) {
    _cycles = _cycles.map((cycle) {
      if (cycle.cycleCode == cycleCode) {
        final count = _cases.where((c) => c.assignedCycleCode == cycleCode).length;
        return cycle.copyWith(caseCount: count);
      }
      return cycle;
    }).toList();
  }

  // --- MASTER COMMITTEE PAPER ENGINE (ORB-UI-M03 Revision 03) ---
  final Map<String, MasterCommitteePaper> _masterPapers = {};

  /// Get or dynamically compile the formal Master Committee Paper for a cycle and faculty
  MasterCommitteePaper getMasterPaper(CommitteeType committee, {String? cycleCode, String? faculty}) {
    final defaultCycle = (committee == CommitteeType.pgc ? activePgcCycleCode : activeMjpauCycleCode);
    final code = cycleCode ?? defaultCycle;
    final facultyScope = (faculty != null && faculty != 'All' && faculty.isNotEmpty)
        ? OrbitFaculty.fullName(faculty)
        : (_selectedFaculty != null && _selectedFaculty != 'All' && _selectedFaculty!.isNotEmpty)
            ? OrbitFaculty.fullName(_selectedFaculty!)
            : 'Faculty of Education (FoE)';
    final shortFac = OrbitFaculty.shortName(facultyScope);
    final facultyPaperKey = '${committee.name}_${shortFac}_$code';

    if (committee == CommitteeType.pgc) {
      final existing = _masterPapers[facultyPaperKey];
      if (existing != null && existing.isLocked) {
        return existing;
      }
      final allPgc = _cases.where((c) {
        final inCycle = c.assignedCycleCode == code ||
            c.assignedCycleCode == 'PGC Cycle 09/2026' ||
            c.id.startsWith('GOV-PGC-') ||
            c.circularResolution != null;
        if (!inCycle) return false;
        if (!c.isGrandfatheredLegacyCase &&
            (!c.isReadyForPgcStaging || !c.isOumgcVerified)) {
          return false;
        }
        if (c.stage == GovernanceStage.readyForPgc) {
          return false;
        }
        if (c.isCircularResolution) {
          return c.isGrandfatheredLegacyCase ||
              c.paper.publicationState == 'Circular Resolution Open' ||
              c.paper.publicationState == 'Circulated' ||
              c.circularResolution != null ||
              FacultyWorkspaceStageHelper.hasPgcDecisionRecorded(c);
        }
        return c.isGrandfatheredLegacyCase ||
            c.paper.isPreReadPublished ||
            c.stage == GovernanceStage.pgcScheduled ||
            c.stage == GovernanceStage.pgcDecisionPending ||
            FacultyWorkspaceStageHelper.hasPgcDecisionRecorded(c);
      }).toList();
      final sourceCases = allPgc.where((c) => OrbitFaculty.matches(c.faculty, facultyScope) || OrbitFaculty.matches(c.facultyShort, facultyScope)).toList();
      final members = getFacultyPgcMembers(facultyScope);
      final compiled = MasterCommitteePaper.compile(
        committee: committee,
        cycleCode: code,
        sourceCases: sourceCases,
        facultyName: facultyScope,
        isLocked: existing?.isLocked ?? false,
        version: existing?.version ?? 'V01',
        history: existing?.versionHistory ?? const [],
        presentMembers: members.where((m) => m.isPresent && !m.isSecretariat).toList(),
        absentMembers: members.where((m) => !m.isPresent && !m.isSecretariat).toList(),
        secretariatMembers: members.where((m) => m.isSecretariat).toList(),
      ).copyWith(
        status: existing?.status ?? 'Working PGC Paper',
      );
      _masterPapers[facultyPaperKey] = compiled;
      return compiled;
    } else {
      final existing = _masterPapers[facultyPaperKey];
      if (existing != null) {
        return existing;
      }
      final pgcLocked = isPgcDeliberationClosed;
      final allMjpau = _cases.where((c) =>
        (c.proposedCycleCode == code || c.assignedCycleCode == code || c.id.startsWith('GOV-MJPAU-') || c.isReadyForMjpau) &&
        (c.isGrandfatheredLegacyCase || c.pgcOutcome == PgcDeliberationOutcome.diperakukan || c.isReadyForMjpau)
      ).toList();
      final sourceCases = allMjpau.where((c) => OrbitFaculty.matches(c.faculty, facultyScope) || OrbitFaculty.matches(c.facultyShort, facultyScope)).toList();
      final members = getFacultyPgcMembers(facultyScope);
      final compiled = MasterCommitteePaper.compile(
        committee: committee,
        cycleCode: code,
        sourceCases: sourceCases,
        facultyName: facultyScope,
        isLocked: false,
        presentMembers: members.where((m) => m.isPresent && !m.isSecretariat).toList(),
        absentMembers: members.where((m) => !m.isPresent && !m.isSecretariat).toList(),
        secretariatMembers: members.where((m) => m.isSecretariat).toList(),
      ).copyWith(
        status: pgcLocked ? 'Draft Ready' : 'Pending PGC Deliberation Closure',
      );
      if (pgcLocked || sourceCases.isNotEmpty) {
        _masterPapers[facultyPaperKey] = compiled;
      }
      return compiled;
    }
  }

  /// Generate a new version of the Master Committee Paper (V01 -> V02) with controlled reason and audit (DEC-403)
  Map<String, dynamic> generateNewMasterPaperVersion({
    required MasterCommitteePaper paper,
    required String reasonType,
    String? customReason,
    required String authorisedOfficer,
  }) {
    if (!paper.isLocked) {
      return {
        'success': false,
        'error': 'paper_not_locked',
      };
    }

    final effectiveReason = reasonType == 'Other — reason mandatory'
        ? (customReason ?? '').trim()
        : reasonType;

    if (effectiveReason.isEmpty) {
      return {
        'success': false,
        'error': 'mandatory_reason_missing',
      };
    }

    final currentVer = paper.version;
    final nextVerNum = int.parse(currentVer.replaceAll('V', '')) + 1;
    final nextVer = 'V0$nextVerNum';

    final snapshot = PaperVersionSnapshot(
      version: currentVer,
      generatedDate: paper.generatedDate,
      finalisedDate: paper.finalisedDate ?? '28 Sep 2026, 05:30 PM',
      finalisedBy: paper.finalisedBy ?? authorisedOfficer,
      summaryChanges: effectiveReason,
      contentSummary: '${paper.totalCases} cases compiled across ${paper.totalSections} sections. Reason for $nextVer: $effectiveReason',
    );

    final newPaper = paper.copyWith(
      version: nextVer,
      status: 'Working Draft',
      isLocked: false,
      finalisedDate: null,
      finalisedBy: null,
      versionHistory: [
        ...paper.versionHistory,
        snapshot,
      ],
    );

    final paperKey = '${paper.committee.name}_${paper.cycleCode}';
    _masterPapers[paperKey] = newPaper;

    _addTimelineEvent(
      caseId: 'VERSION-$nextVer-${paper.cycleCode}',
      title: 'Master Committee Paper Version $nextVer Generated',
      description: 'Reason: $effectiveReason ($reasonType). Previous version $currentVer archived.',
      actor: authorisedOfficer,
      eventType: 'version_incremented',
      badgeVariant: OrbitBadgeVariant.primary,
    );

    _lastSavedStatus = 'Version $nextVer generated ($effectiveReason)';
    notifyListeners();

    return {
      'success': true,
      'newPaper': newPaper,
      'version': nextVer,
    };
  }

  /// Save / update master committee paper and version snapshot
  void saveMasterPaper(MasterCommitteePaper paper) {
    final paperKey = '${paper.committee.name}_${paper.cycleCode}';
    _masterPapers[paperKey] = paper;

    if (paper.isLocked) {
      _cycles = _cycles.map((c) {
        if (c.cycleCode == paper.cycleCode) {
          return c.copyWith(
            paperBundleStatus: 'Bundle Finalised (${paper.version})',
            paperBundleVersion: paper.version,
            status: CycleLifecycleStatus.agendaReady,
          );
        }
        return c;
      }).toList();

      _addTimelineEvent(
        caseId: paper.id,
        title: 'Master Committee Paper Finalised (${paper.version})',
        description: 'Consolidated paper locked with ${paper.totalCases} cases across ${paper.totalSections} sections.',
        actor: paper.finalisedBy ?? 'Secretariat Officer',
        eventType: 'master_paper_finalised',
        badgeVariant: OrbitBadgeVariant.success,
      );
    }

    _isDraftSaved = true;
    _lastSavedStatus = 'Saved just now (${paper.version})';
    notifyListeners();
  }

  /// Reorder agenda sequence and synchronize table row numbers & master paper order
  void reorderAgendaSequence(CommitteeType committee, int oldIndex, int newIndex) {
    var list = committee == CommitteeType.pgc ? currentPgcCycleCases : currentMjpauCycleCases;
    if (oldIndex < 0 || oldIndex >= list.length || newIndex < 0) return;

    if (newIndex > oldIndex) {
      newIndex -= 1;
    }
    if (newIndex >= list.length) {
      newIndex = list.length - 1;
    }

    final movedItem = list.removeAt(oldIndex);
    list.insert(newIndex, movedItem);

    // Re-index agenda sequences
    final updatedMap = <String, int>{};
    for (int i = 0; i < list.length; i++) {
      updatedMap[list[i].id] = i + 1;
    }

    _cases = _cases.map((c) {
      if (updatedMap.containsKey(c.id)) {
        return c.copyWith(agendaSequence: updatedMap[c.id]);
      }
      return c;
    }).toList();

    // Recompile active master paper with new sequence
    final code = committee == CommitteeType.pgc ? 'PGC Cycle 09/2026' : activeMjpauCycleCode;
    final paperKey = '${committee.name}_$code';
    final existingPaper = _masterPapers[paperKey];

    final sourceCases = committee == CommitteeType.pgc ? currentPgcCycleCases : currentMjpauCycleCases;
    _masterPapers[paperKey] = MasterCommitteePaper.compile(
      committee: committee,
      cycleCode: code,
      sourceCases: sourceCases,
      version: existingPaper?.version ?? 'V01',
      isLocked: existingPaper?.isLocked ?? false,
      finalisedDate: existingPaper?.finalisedDate,
      finalisedBy: existingPaper?.finalisedBy,
      history: existingPaper?.versionHistory ?? const [],
    );

    _addTimelineEvent(
      caseId: movedItem.id,
      title: 'Agenda Sequence Reordered',
      description: 'Candidate ${movedItem.candidateName} moved to sequence #${newIndex + 1}',
      actor: 'Prototype Secretariat Officer (Authorised Reorder)',
      eventType: 'agenda_reorder',
      badgeVariant: OrbitBadgeVariant.secondary,
    );

    notifyListeners();
  }

  // =========================================================================
  // GOVERNANCE 005A: FACULTY FIRST PGC & UPSTREAM GATE PIPELINE
  // =========================================================================

  List<FacultyPgcSummary> get allFacultySummaries {
    final activeCode = activeCycle?.cycleCode ?? 'PGC Cycle 09/2026';
    return OrbitFaculty.allFaculties.map((f) => getFacultySummary(f, cycleCode: activeCode)).toList();
  }

  FacultyPgcSummary getFacultySummary(String faculty, {String? cycleCode}) {
    final short = OrbitFaculty.shortName(faculty);
    final decisionMethod = PgcDecisionMethodHelper.resolveForFaculty(faculty);
    final activePgcCycle = activeCycle;
    final activeCode = cycleCode ?? activePgcCycle?.cycleCode ?? 'PGC Cycle 09/2026';
    final facultyCases = getFacultyCases(faculty, cycleCode: activeCode);
    final readyForMjpauList = getFacultyMjpauEligibleCases(faculty, cycleCode: activeCode);

    int awaitingPd = 0;
    int awaitingOumgc = 0;
    int readyForPgc = 0;
    int publishedOrCirculated = 0;
    int decisionPending = 0;
    int decisionRecorded = 0;
    int readyForMjpau = readyForMjpauList.length;

    for (final c in facultyCases) {
      // 1. Audit / History Dimension: All cases with a recorded PGC decision in this cycle
      if (FacultyWorkspaceStageHelper.hasPgcDecisionRecorded(c)) {
        decisionRecorded++;
      }

      // 2. Operational Stages for upstream/in-progress tabs
      final stage = FacultyWorkspaceStageHelper.resolveStage(c);
      switch (stage) {
        case FacultyWorkspaceStage.awaitingProgramDirector:
          awaitingPd++;
          break;
        case FacultyWorkspaceStage.oumgcVerification:
          awaitingOumgc++;
          break;
        case FacultyWorkspaceStage.readyForStaging:
          readyForPgc++;
          break;
        case FacultyWorkspaceStage.publishedOrCirculated:
          publishedOrCirculated++;
          break;
        case FacultyWorkspaceStage.decisionInProgress:
          decisionPending++;
          break;
        case FacultyWorkspaceStage.decisionRecorded:
        case FacultyWorkspaceStage.readyForMjpau:
          // Accounted for above by dual-dimension metrics
          break;
      }
    }

    return FacultyPgcSummary(
      faculty: faculty,
      facultyShort: short,
      decisionMethod: decisionMethod,
      cycleCode: activeCode,
      awaitingPdEndorsementCount: awaitingPd,
      awaitingOumgcVerificationCount: awaitingOumgc,
      readyForPgcCount: readyForPgc,
      publishedOrCirculatedCount: publishedOrCirculated,
      decisionPendingCount: decisionPending,
      decisionRecordedCount: decisionRecorded,
      readyForMjpauCount: readyForMjpau,
    );
  }

  List<GovernanceCase> getFacultyCases(String faculty, {String? subTab, String? cycleCode}) {
    if (subTab == 'Ready for MJPAU') {
      return getFacultyMjpauEligibleCases(faculty, cycleCode: cycleCode);
    }

    final activeCode = cycleCode ?? activeCycle?.cycleCode ?? 'PGC Cycle 09/2026';
    final targetNorm = GovernanceMeetingHelper.normalizeCycle(activeCode);

    final list = _cases.where((c) {
      if (!OrbitFaculty.matches(c.faculty, faculty) &&
          !OrbitFaculty.matches(c.facultyShort, faculty)) {
        return false;
      }



      // Upstream cases awaiting endorsement/verification/staging belong to the active PGC workspace
      if (c.stage == GovernanceStage.readyForPgc) {
        return true;
      }
      // Cases scheduled or deliberating in this PGC cycle
      final assignedNorm = c.assignedCycleCode != null
          ? GovernanceMeetingHelper.normalizeCycle(c.assignedCycleCode!)
          : '';
      final pgcRefNorm = c.pgcMeetingRef != null
          ? GovernanceMeetingHelper.normalizeCycle(c.pgcMeetingRef!)
          : '';
      final pgcSnapNorm = c.pgcDecisionSnapshot != null
          ? GovernanceMeetingHelper.normalizeCycle(c.pgcDecisionSnapshot!.cycleCode)
          : '';
      final pgcSourceNorm = GovernanceMeetingHelper.normalizeCycle(c.pgcSourceMeetingReference);
      final proposedNorm = c.proposedCycleCode != null
          ? GovernanceMeetingHelper.normalizeCycle(c.proposedCycleCode!)
          : '';
      final mjpauRefNorm = c.mjpauDestinationMeetingReference != null
          ? GovernanceMeetingHelper.normalizeCycle(c.mjpauDestinationMeetingReference!)
          : (c.mjpauMeetingRef != null ? GovernanceMeetingHelper.normalizeCycle(c.mjpauMeetingRef!) : '');

      if (assignedNorm == targetNorm || pgcRefNorm == targetNorm) {
        return true;
      }
      // Cases whose PGC decision was recorded in this PGC cycle
      if (pgcSnapNorm == targetNorm) {
        return true;
      }
      // Cases whose PGC source meeting provenance belongs to this cycle
      if (FacultyWorkspaceStageHelper.hasPgcDecisionRecorded(c) &&
          (pgcSourceNorm == targetNorm || pgcRefNorm == targetNorm)) {
        return true;
      }
      // Cases matching proposed or destination MJPAU cycle
      if (proposedNorm == targetNorm || mjpauRefNorm == targetNorm) {
        return true;
      }
      // Historical cases from prior PGC/MJPAU cycles do not belong to this PGC meeting scope
      return false;
    }).toList();

    if (subTab == null || subTab == 'All') return list;

    if (subTab == 'Decision Recorded') {
      return list.where((c) => FacultyWorkspaceStageHelper.hasPgcDecisionRecorded(c)).toList();
    }

    final targetStage = FacultyWorkspaceStageHelper.fromTabName(subTab);
    return list.where((c) => FacultyWorkspaceStageHelper.resolveStage(c) == targetStage).toList();
  }

  int? configuredSupervisorCapacityLimit;

  void setConfiguredSupervisorCapacityLimit(int? limit) {
    configuredSupervisorCapacityLimit = limit;
    notifyListeners();
  }

  void endorseByProgramDirector({
    required String caseId,
    required String endorserName,
    String? comments,
    bool isAlternate = false,
    String? originalProgramDirector,
    String? conflictReason,
    String? alternateAuthority,
    PdEndorsementStatus? status,
  }) {
    final idx = _cases.indexWhere((c) => c.id == caseId);
    if (idx == -1) return;
    final c = _cases[idx];

    if (!c.isGrandfatheredLegacyCase &&
        (c.paper.supervisors.isEmpty ||
            !c.hasSufficientAssessorNominees ||
            c.hasMissingPanelNominees)) {
      throw StateError(
        'Cannot endorse application: Supervisor recommendation and required nominated external assessors (minimum 3 for PhD, 2 for Professional Doctorates) must be recorded first.',
      );
    }

    final resolvedStatus = status ??
        ((comments != null && comments.trim().isNotEmpty)
            ? PdEndorsementStatus.pdEndorsedWithComments
            : PdEndorsementStatus.pdEndorsed);

    final nowStr = '${DateTime.now().day.toString().padLeft(2, '0')} Sep 2026';
    final origPd = originalProgramDirector ?? c.assignedProgramDirector;
    final altAuth = alternateAuthority ?? (isAlternate ? endorserName : null);

    final record = ProgramDirectorEndorsementRecord(
      endorserName: endorserName,
      endorserRole: isAlternate ? 'Dean / Authorised Faculty Delegate' : 'Program Director',
      programme: c.programme,
      faculty: c.faculty,
      endorsedAt: nowStr,
      status: resolvedStatus,
      comments: comments,
      isAlternateEndorsement: isAlternate,
      originalProgramDirector: origPd,
      conflictReason: conflictReason ?? (isAlternate ? c.pdConflictReason : null),
      alternateAuthority: altAuth,
      auditEntry: 'Program Director Endorsement (${resolvedStatus.label}) recorded by $endorserName on $nowStr${isAlternate ? " (Alternate Authority: $altAuth)" : ""}',
    );

    final updatedOumgc = c.oumgcVerification ?? const OumgcVerificationRecord(
      verifierName: 'Senior Governance Officer (Puan Roslina)',
      verifiedAt: '',
      status: OumgcVerificationStatus.awaitingOumgcVerification,
      isReadyForPgc: false,
    );

    _cases[idx] = c.copyWith(
      pdEndorsement: record,
      oumgcVerification: updatedOumgc,
      verificationStatus: 'Program Director Endorsed — Awaiting OUMGC Verification',
    );

    MockGovernanceRepository.persistCases(_cases);
    _addTimelineEvent(
      caseId: c.id,
      title: resolvedStatus == PdEndorsementStatus.pdEndorsedWithComments
          ? 'Program Director Endorsed with Comments'
          : 'Program Director Endorsed',
      description: 'Endorsed for PGC submission by $endorserName${comments != null ? " ($comments)" : ""}.',
      actor: endorserName,
      eventType: 'pd_endorsement',
      badgeVariant: resolvedStatus == PdEndorsementStatus.pdEndorsedWithComments
          ? OrbitBadgeVariant.info
          : OrbitBadgeVariant.success,
    );
    notifyListeners();
  }

  void returnPdForAmendment({
    required String caseId,
    required String endorserName,
    required String reason,
  }) {
    final idx = _cases.indexWhere((c) => c.id == caseId);
    if (idx == -1) return;
    final c = _cases[idx];
    final nowStr = '${DateTime.now().day.toString().padLeft(2, '0')} Sep 2026';

    final record = ProgramDirectorEndorsementRecord(
      endorserName: endorserName,
      endorserRole: 'Program Director',
      programme: c.programme,
      faculty: c.faculty,
      endorsedAt: nowStr,
      status: PdEndorsementStatus.returnedForAmendment,
      comments: reason,
      auditEntry: 'Application returned for amendment by Program Director $endorserName: $reason',
    );

    _cases[idx] = c.copyWith(
      pdEndorsement: record,
      verificationStatus: 'Returned for Amendment by Program Director',
      readiness: 'Returned for Amendment',
    );

    MockGovernanceRepository.persistCases(_cases);
    _addTimelineEvent(
      caseId: c.id,
      title: 'Returned for Amendment by Program Director',
      description: 'Reason: $reason',
      actor: endorserName,
      eventType: 'pd_returned',
      badgeVariant: OrbitBadgeVariant.critical,
    );
    notifyListeners();
  }

  void rejectPdEndorsement({
    required String caseId,
    required String endorserName,
    required String reason,
  }) {
    final idx = _cases.indexWhere((c) => c.id == caseId);
    if (idx == -1) return;
    final c = _cases[idx];
    final nowStr = '${DateTime.now().day.toString().padLeft(2, '0')} Sep 2026';

    final record = ProgramDirectorEndorsementRecord(
      endorserName: endorserName,
      endorserRole: 'Program Director',
      programme: c.programme,
      faculty: c.faculty,
      endorsedAt: nowStr,
      status: PdEndorsementStatus.notEndorsed,
      comments: reason,
      auditEntry: 'Program Director endorsement rejected by $endorserName: $reason',
    );

    _cases[idx] = c.copyWith(
      pdEndorsement: record,
      verificationStatus: 'Not Endorsed by Program Director',
      readiness: 'Not Endorsed',
    );

    MockGovernanceRepository.persistCases(_cases);
    _addTimelineEvent(
      caseId: c.id,
      title: 'Program Director Endorsement Not Granted',
      description: 'Reason: $reason',
      actor: endorserName,
      eventType: 'pd_rejected',
      badgeVariant: OrbitBadgeVariant.critical,
    );
    notifyListeners();
  }

  void startOumgcVerification({
    required String caseId,
    required String verifierName,
  }) {
    final idx = _cases.indexWhere((c) => c.id == caseId);
    if (idx == -1) return;
    final c = _cases[idx];

    final updated = (c.oumgcVerification ?? const OumgcVerificationRecord(
      verifierName: '',
      verifiedAt: '',
      status: OumgcVerificationStatus.verificationInProgress,
    )).copyWith(
      verifierName: verifierName,
      status: OumgcVerificationStatus.verificationInProgress,
    );

    _cases[idx] = c.copyWith(
      oumgcVerification: updated,
      verificationStatus: 'OUMGC Verification in Progress',
    );

    MockGovernanceRepository.persistCases(_cases);
    notifyListeners();
  }

  void markReadyForPgc({
    required String caseId,
    required String verifierName,
    String? notes,
    Map<String, bool>? checksCompleted,
  }) {
    final idx = _cases.indexWhere((c) => c.id == caseId);
    if (idx == -1) return;
    final c = _cases[idx];

    final verifyGuard = GovernanceGatekeeper.canVerifyApplication(c);
    if (!verifyGuard.isAllowed) {
      throw StateError('Cannot mark Ready for PGC: ${verifyGuard.reason}');
    }

    final nowStr = '${DateTime.now().day.toString().padLeft(2, '0')} Sep 2026';
    final record = OumgcVerificationRecord(
      verifierName: verifierName,
      verifiedAt: nowStr,
      status: OumgcVerificationStatus.verifiedReadyForPgc,
      isReadyForPgc: true,
      notes: notes,
      checksCompleted: checksCompleted ?? const {
        'formType': true,
        'supportingDocuments': true,
        'supervisoryLoad': true,
        'conflictChecks': true,
        'continuityCheck': true,
        'dataCompleteness': true,
      },
    );

    final transitionCandidate = c.copyWith(oumgcVerification: record);
    if (!transitionCandidate.hasSufficientAssessorNominees) {
      throw StateError(
        'Cannot complete OUMGC verification: PhD Proposal Defence policy requires at least 3 proposed external assessors (Doctoral requires at least 2) before staging for PGC.',
      );
    }
    final transitionGuard = GovernanceGatekeeper.canTransition(transitionCandidate, GovernanceStage.readyForPgc);
    if (!transitionGuard.isAllowed) {
      throw StateError('Cannot transition case to Ready for PGC: ${transitionGuard.reason}');
    }

    _cases[idx] = c.copyWith(
      oumgcVerification: record,
      stage: GovernanceStage.readyForPgc,
      clearAssignedCycleCode: true,
      proposedCycleCode: c.proposedCycleCode ?? 'PGC Cycle 09/2026',
      verificationStatus: 'OUMGC Verified — Ready for PGC',
      readiness: 'Ready for Staging',
    );

    MockGovernanceRepository.persistCases(_cases);
    _addTimelineEvent(
      caseId: c.id,
      title: 'OUMGC Verified — Ready for PGC',
      description: 'Administrative and governance verification completed by $verifierName. Case eligible for PGC staging.',
      actor: verifierName,
      eventType: 'oumgc_verified',
      badgeVariant: OrbitBadgeVariant.success,
    );

    // Synchronize authoritative state with ApplicationsViewModel
    _applicationsViewModel?.verifyAndMarkReadyForPgc(
      caseId,
      pgcCycle: c.proposedCycleCode ?? 'PGC Cycle 09/2026',
      notes: notes ?? '',
    );

    notifyListeners();
  }

  void returnOumgcForClarification({
    required String caseId,
    required String verifierName,
    required String reason,
  }) {
    final idx = _cases.indexWhere((c) => c.id == caseId);
    if (idx == -1) return;
    final c = _cases[idx];
    final nowStr = '${DateTime.now().day.toString().padLeft(2, '0')} Sep 2026';

    final record = OumgcVerificationRecord(
      verifierName: verifierName,
      verifiedAt: nowStr,
      status: OumgcVerificationStatus.returnedForClarification,
      notes: reason,
      isReadyForPgc: false,
    );

    _cases[idx] = c.copyWith(
      oumgcVerification: record,
      verificationStatus: 'Returned for Clarification by OUMGC',
      readiness: 'Returned for Clarification',
    );

    MockGovernanceRepository.persistCases(_cases);
    _addTimelineEvent(
      caseId: c.id,
      title: 'Returned for Clarification by OUMGC',
      description: 'Reason: $reason',
      actor: verifierName,
      eventType: 'oumgc_returned',
      badgeVariant: OrbitBadgeVariant.warning,
    );
    notifyListeners();
  }

  void publishToPgcMembers({
    required String faculty,
    required String cycleCode,
    required String publishedBy,
    String? meetingDate,
  }) {
    // If a specific case is selected and ineligible, reject immediately
    if (selectedCase != null && !isEligibleForPgc(selectedCase)) {
      throw StateError(
        'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.',
      );
    }

    final short = OrbitFaculty.shortName(faculty).toUpperCase();
    final matchingCases = _cases.where((c) =>
      c.faculty.toUpperCase().contains(short) || c.facultyShort.toUpperCase() == short
    ).toList();

    final eligibleCases = matchingCases.where((c) => isEligibleForPgc(c)).toList();

    if (eligibleCases.isEmpty) {
      throw StateError(
        'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.',
      );
    }

    final nowStr = '${DateTime.now().day.toString().padLeft(2, '0')} Sep 2026';

    for (int i = 0; i < _cases.length; i++) {
      final c = _cases[i];
      if ((c.faculty.toUpperCase().contains(short) || c.facultyShort.toUpperCase() == short) &&
          isEligibleForPgc(c)) {
        final guard = GovernanceGatekeeper.canTransition(c, GovernanceStage.pgcScheduled);
        if (!guard.isAllowed) {
          continue;
        }
        if (c.assignedCycleCode == cycleCode || c.assignedCycleCode == null) {
          final updatedPaper = c.paper.copyWith(
            publicationState: 'Published for PGC Pre-Read',
            status: 'Published',
            isLocked: true,
            finalisedDate: nowStr,
            finalisedBy: publishedBy,
          );
          _cases[i] = c.copyWith(
            assignedCycleCode: cycleCode,
            stage: GovernanceStage.pgcScheduled,
            paper: updatedPaper,
          );
        }
      }
    }

    MockGovernanceRepository.persistCases(_cases);
    _addTimelineEvent(
      caseId: 'PUB-$cycleCode-$short',
      title: 'Published for PGC Pre-Read',
      description: 'PGC Master Paper for $faculty ($cycleCode) frozen and published for committee member pre-reading.',
      actor: publishedBy,
      eventType: 'paper_published',
      badgeVariant: OrbitBadgeVariant.primary,
    );
    notifyListeners();
  }

  /// Returns currently staged, eligible, uncirculated cases for the specified faculty
  List<GovernanceCase> getUncirculatedStagedCases(String faculty, {String? cycleCode}) {
    final short = OrbitFaculty.shortName(faculty).toUpperCase();
    return _cases.where((c) {
      final matchesFaculty = c.faculty.toUpperCase().contains(short) || c.facultyShort.toUpperCase() == short;
      if (!matchesFaculty) return false;
      return GovernanceGatekeeper.canCirculateCase(c);
    }).toList();
  }

  void sendForCircularResolution({
    required List<String> caseIds,
    required String faculty,
    required String cycleCode,
    required String openedBy,
    String? deadline,
  }) {
    if (caseIds.isEmpty) {
      return;
    }
    final short = OrbitFaculty.shortName(faculty).toUpperCase();
    final nowStr = '${DateTime.now().day.toString().padLeft(2, '0')} Sep 2026';
    final deadStr = deadline ?? '28 Sep 2026, 05:00 PM';

    final targetCases = _cases.where((c) {
      if (!caseIds.contains(c.id)) return false;
      final matchesFaculty = c.faculty.toUpperCase().contains(short) || c.facultyShort.toUpperCase() == short;
      if (!matchesFaculty) return false;
      return GovernanceGatekeeper.canCirculateCase(c);
    }).toList();

    if (targetCases.isEmpty) {
      return;
    }

    final rosterMembers = getFacultyPgcMembers(faculty)
        .where((m) => !m.isSecretariat && m.isPresent)
        .toList();

    for (int i = 0; i < _cases.length; i++) {
      final c = _cases[i];
      if (targetCases.any((el) => el.id == c.id)) {
        final updatedPaper = c.paper.copyWith(
          publicationState: 'Circular Resolution Open',
          status: 'Circulated',
          isLocked: true,
          finalisedDate: nowStr,
          finalisedBy: openedBy,
        );
        final defaultVotes = <CircularVoteRecord>[];
        if (c.circularResolution == null || c.circularResolution!.votes.isEmpty) {
          final panelNames = <String>{
            ...c.paper.supervisors.map((s) => s.name.trim().toLowerCase()),
            ...c.paper.examinerNominees.map((n) => n.name.trim().toLowerCase()),
          };
          int idx = 1;
          for (final m in rosterMembers) {
            final lowerName = m.name.trim().toLowerCase();
            final memberId = lowerName.contains('hazalina')
                ? 'ACAD-HAZALINA-HASHIM'
                : 'MEM-${short.toUpperCase()}-${idx.toString().padLeft(2, '0')}';
            final hasCoi = panelNames.any((pn) =>
                pn.isNotEmpty &&
                (pn == lowerName ||
                    (lowerName.contains('nantha') && pn.contains('nantha')) ||
                    (lowerName.contains('wong') && pn.contains('wong')) ||
                    (lowerName.contains('karen lee') && pn.contains('karen lee')) ||
                    (lowerName.contains('harun') && pn.contains('harun')) ||
                    (lowerName.contains('hazalina') && pn.contains('hazalina'))));
            defaultVotes.add(
              CircularVoteRecord(
                memberId: memberId,
                memberName: m.name,
                memberRole: m.role,
                isRecused: hasCoi,
                recusalReason: hasCoi
                    ? 'Conflict of Interest (Nominated on Candidate Panel)'
                    : null,
              ),
            );
            idx++;
          }
        }
        final crState = (c.circularResolution != null && c.circularResolution!.votes.isNotEmpty)
            ? c.circularResolution!
            : CircularResolutionState(
                caseId: c.id,
                cycleCode: cycleCode,
                votingOpenedAt: nowStr,
                votingDeadline: deadStr,
                votes: defaultVotes,
              );
        _cases[i] = c.copyWith(
          assignedCycleCode: cycleCode,
          stage: GovernanceStage.pgcScheduled,
          readiness: 'Circular Resolution Open',
          paper: updatedPaper,
          circularResolution: crState,
        );
      }
    }

    _masterPapers.removeWhere((k, _) => k.startsWith('pgc_${short}_'));
    MockGovernanceRepository.persistCases(_cases);

    if (short == 'FCA') {
      OrbitNotificationService.instance.addNotification(
        OrbitNotificationItem(
          id: 'NOTIF-CIRC-OPEN-${DateTime.now().millisecondsSinceEpoch}-$short',
          personaId: 'ACAD-HAZALINA-HASHIM',
          title: 'FCA PGC Circular Resolution Ready for Vote',
          message:
              'Kertas PGC FCA ($cycleCode) has been circulated with ${targetCases.length} application(s) awaiting your review and vote.',
          timestamp: DateTime.now(),
          destinationRoute: 'pgc_papers',
          targetEntityId: targetCases.first.id,
        ),
      );
    }

    _addTimelineEvent(
      caseId: 'CIRC-$cycleCode-$short',
      title: 'Sent for Circular Resolution',
      description: 'PGC Paper for $faculty ($cycleCode) opened for circular resolution voting until $deadStr with ${targetCases.length} selected staged case(s).',
      actor: openedBy,
      eventType: 'circular_opened',
      badgeVariant: OrbitBadgeVariant.violet,
    );
    notifyListeners();
  }

  // =========================================================================
  // GOVERNANCE 005C: FACULTY-FIRST MJPAU WORKSPACE & INDEPENDENT PAPERS
  // =========================================================================

  List<FacultyMjpauSummary> get allFacultyMjpauSummaries {
    final activeMjpauCycle = cycles.firstWhere(
      (c) => c.committee == CommitteeType.mjpau,
      orElse: () => cycles.last,
    );
    return OrbitFaculty.allFaculties
        .map((f) => getFacultyMjpauSummary(f, cycleCode: activeMjpauCycle.cycleCode))
        .toList();
  }

  FacultyMjpauSummary getFacultyMjpauSummary(String faculty, {String? cycleCode}) {
    final short = OrbitFaculty.shortName(faculty);
    final activeMjpauCycle = cycles.firstWhere(
      (c) => c.committee == CommitteeType.mjpau,
      orElse: () => cycles.last,
    );
    final activeCode = cycleCode ?? activeMjpauCycle.cycleCode;
    final meetingRef = GovernanceMeetingHelper.formatMeetingNumber(activeCode);
    final paperRef = GovernanceMeetingHelper.formatFacultyPaperReference(activeCode, facultyCode: short);

    final eligibleCases = getFacultyMjpauEligibleCases(faculty, cycleCode: activeCode);
    final inMeetingCases = getFacultyMjpauInMeetingCases(faculty, activeCode);

    final explicitSub = _facultyMjpauSubmissions['$short-$activeCode'] ??
        _facultyMjpauSubmissions['$short-$meetingRef'];
    final isSub = explicitSub ??
        (inMeetingCases.isNotEmpty &&
            inMeetingCases.every((c) =>
                c.mjpauSubmissionStatus == 'Submitted to Secretariat' ||
                c.paper.status == 'Submitted'));

    final ver = _facultyMjpauPaperVersions['$short-$activeCode'] ??
        _facultyMjpauPaperVersions['$short-$meetingRef'] ??
        (inMeetingCases.isNotEmpty ? inMeetingCases.first.paper.version : 'V01');

    int prep = 0;
    int submitted = 0;
    int decPending = 0;
    int decRecorded = 0;
    int awaitingMin = 0;
    int minConfirmed = 0;
    int handoff = 0;

    for (final c in inMeetingCases) {
      final stage = MjpauWorkspaceStageHelper.resolveStage(c);
      switch (stage) {
        case MjpauWorkspaceStage.readyForMjpau:
          break;
        case MjpauWorkspaceStage.paperPreparation:
          prep++;
          break;
        case MjpauWorkspaceStage.submitted:
          submitted++;
          break;
        case MjpauWorkspaceStage.decisionPending:
          decPending++;
          break;
        case MjpauWorkspaceStage.decisionRecorded:
          decRecorded++;
          break;
        case MjpauWorkspaceStage.awaitingMinutes:
          awaitingMin++;
          break;
        case MjpauWorkspaceStage.minutesConfirmed:
          minConfirmed++;
          break;
        case MjpauWorkspaceStage.operationalHandoff:
          handoff++;
          break;
      }
    }

    final allConcluded = inMeetingCases.isNotEmpty &&
        decPending == 0 &&
        submitted == 0 &&
        prep == 0 &&
        (decRecorded + awaitingMin + minConfirmed + handoff) == inMeetingCases.length;

    String paperStatus;
    if (inMeetingCases.isEmpty && eligibleCases.isEmpty) {
      paperStatus = 'No Cases';
    } else if (allConcluded) {
      paperStatus = 'Approved & Locked';
    } else if (isSub || submitted > 0) {
      paperStatus = 'Submitted';
    } else if (inMeetingCases.isNotEmpty) {
      paperStatus = 'Draft';
    } else {
      paperStatus = 'No Cases Selected';
    }

    final submissionStatus = allConcluded
        ? 'Approved by MJPAU ($meetingRef) · Locked'
        : ((isSub || submitted > 0) ? 'Submitted to Secretariat' : 'Not Submitted');

    return FacultyMjpauSummary(
      faculty: OrbitFaculty.fullName(faculty),
      facultyShort: short,
      mjpauMeetingRef: meetingRef,
      paperReference: paperRef,
      eligibleCasesCount: eligibleCases.length,
      selectedCasesCount: inMeetingCases.length,
      paperVersion: ver,
      paperStatus: paperStatus,
      lastUpdated: 'Today',
      submissionStatus: submissionStatus,
      decisionStatus: decPending > 0
          ? 'Decision Pending'
          : (decRecorded > 0 || awaitingMin > 0 || minConfirmed > 0 || handoff > 0
              ? 'Decisions Recorded'
              : 'Pending Deliberation'),
      stageCounts: {
        'Ready for MJPAU': eligibleCases.length,
        'Paper Preparation': prep,
        'Submitted': submitted,
        'Decision Pending': decPending,
        'Decision Recorded': decRecorded,
        'Awaiting Minutes': awaitingMin,
        'Minutes Confirmed': minConfirmed,
        'Operational Handoff': handoff,
      },
    );
  }

  List<GovernanceCase> getFacultyMjpauEligibleCases(String faculty, {String? cycleCode}) {
    final activeCode = cycleCode ?? activeMjpauCycleCode;
    final targetNorm = GovernanceMeetingHelper.normalizeCycle(activeCode);

    return _cases.where((c) {
      if (!OrbitFaculty.matches(c.faculty, faculty) &&
          !OrbitFaculty.matches(c.facultyShort, faculty)) {
        return false;
      }
      if (!c.isEligibleForMjpauGateway) {
        return false;
      }
      if (targetNorm.isNotEmpty) {
        final assignedNorm = c.assignedCycleCode != null
            ? GovernanceMeetingHelper.normalizeCycle(c.assignedCycleCode!)
            : '';
        final pgcRefNorm = c.pgcMeetingRef != null
            ? GovernanceMeetingHelper.normalizeCycle(c.pgcMeetingRef!)
            : '';
        final pgcSnapNorm = c.pgcDecisionSnapshot != null
            ? GovernanceMeetingHelper.normalizeCycle(c.pgcDecisionSnapshot!.cycleCode)
            : '';
        final pgcSourceNorm = GovernanceMeetingHelper.normalizeCycle(c.pgcSourceMeetingReference);
        final proposedNorm = c.proposedCycleCode != null
            ? GovernanceMeetingHelper.normalizeCycle(c.proposedCycleCode!)
            : '';
        final mjpauRefNorm = c.mjpauDestinationMeetingReference != null
            ? GovernanceMeetingHelper.normalizeCycle(c.mjpauDestinationMeetingReference!)
            : (c.mjpauMeetingRef != null ? GovernanceMeetingHelper.normalizeCycle(c.mjpauMeetingRef!) : '');

        final matchesCycle = assignedNorm == targetNorm ||
            pgcRefNorm == targetNorm ||
            pgcSnapNorm == targetNorm ||
            pgcSourceNorm == targetNorm ||
            proposedNorm == targetNorm ||
            mjpauRefNorm == targetNorm;
        if (!matchesCycle) return false;
      }
      return true;
    }).toList();
  }

  List<GovernanceCase> getFacultyMjpauInMeetingCases(String faculty, String cycleCode, {String? stageTab}) {
    final targetCycleNorm = GovernanceMeetingHelper.normalizeCycle(cycleCode);
    final facultyCases = _cases.where((c) {
      return OrbitFaculty.matches(c.faculty, faculty) ||
          OrbitFaculty.matches(c.facultyShort, faculty);
    }).toList();

    if (stageTab == 'Ready for MJPAU') {
      return getFacultyMjpauEligibleCases(faculty, cycleCode: cycleCode);
    }

    final inMeeting = facultyCases.where((c) {
      if (c.isEligibleForMjpauGateway || c.stage == GovernanceStage.readyForMjpau) {
        return false;
      }
      final isMjpauStage = c.stage == GovernanceStage.mjpauScheduled ||
          c.stage == GovernanceStage.mjpauDecisionPending ||
          c.stage == GovernanceStage.mjpauApprovedAwaitingExecution ||
          c.stage == GovernanceStage.mjpauDeferredRemediation;
      if (!isMjpauStage) return false;

      final assignedNorm = c.assignedCycleCode != null
          ? GovernanceMeetingHelper.normalizeCycle(c.assignedCycleCode!)
          : (c.mjpauMinutesRecord?.mjpauCycle != null
              ? GovernanceMeetingHelper.normalizeCycle(c.mjpauMinutesRecord!.mjpauCycle)
              : (c.proposedCycleCode != null
                  ? GovernanceMeetingHelper.normalizeCycle(c.proposedCycleCode!)
                  : ''));
      return assignedNorm == targetCycleNorm;
    }).toList();

    if (stageTab == null || stageTab == 'All' || stageTab.isEmpty) {
      return inMeeting;
    }

    final targetStage = MjpauWorkspaceStageHelper.fromTabName(stageTab);
    return inMeeting.where((c) => MjpauWorkspaceStageHelper.resolveStage(c) == targetStage).toList();
  }

  void addCasesToFacultyMjpauMeeting(List<String> caseIds, String faculty, String cycleCode) {
    final meetingNum = GovernanceMeetingHelper.formatMeetingNumber(cycleCode);

    for (final id in caseIds) {
      final c = _cases.firstWhere(
        (caseItem) => caseItem.id == id,
        orElse: () => throw StateError('Case $id not found in governance repository'),
      );
      final guard = GovernanceGatekeeper.canTransition(c, GovernanceStage.mjpauScheduled);
      if (!guard.isAllowed) {
        throw StateError('Cannot add case ${c.id} to MJPAU: ${guard.reason}');
      }
    }

    for (int i = 0; i < _cases.length; i++) {
      final c = _cases[i];
      if (caseIds.contains(c.id)) {
        final pgcRef = c.pgcMeetingRef ??
            (c.pgcDecisionSnapshot != null
                ? GovernanceMeetingHelper.formatMeetingNumber(c.pgcDecisionSnapshot!.cycleCode)
                : c.pgcSourceMeetingReference);

        _cases[i] = c.copyWith(
          assignedCycleCode: cycleCode,
          stage: GovernanceStage.mjpauScheduled,
          mjpauSubmissionStatus: 'Draft',
          readiness: 'Ready for MJPAU Paper Preparation',
          pgcMeetingRef: pgcRef,
          mjpauMeetingRef: meetingNum,
        );

        _addTimelineEvent(
          caseId: c.id,
          title: 'Added to MJPAU Meeting $meetingNum',
          description: 'Case selected and assigned to $faculty MJPAU Agenda Paper for Meeting $meetingNum.',
          actor: 'Postgraduate Secretariat Officer',
          eventType: 'mjpau_scheduled',
          badgeVariant: OrbitBadgeVariant.info,
        );
      }
    }

    MockGovernanceRepository.persistCases(_cases);
    _lastSavedStatus = 'Selected cases added to $faculty MJPAU Meeting $meetingNum';
    notifyListeners();
  }

  bool submitFacultyMjpauPaperToSecretariat(String faculty, String cycleCode, {String? submittedBy}) {
    final short = OrbitFaculty.shortName(faculty);
    final meetingNum = GovernanceMeetingHelper.formatMeetingNumber(cycleCode);
    final officer = submittedBy ?? 'Encik Hafiz bin Yusof (PGC Secretariat)';
    final nowStr = '${DateTime.now().day.toString().padLeft(2, '0')} Sep 2026';

    final facultyCases = getFacultyMjpauInMeetingCases(faculty, cycleCode);

    if (facultyCases.isEmpty) {
      _lastSavedStatus = 'Cannot submit $faculty MJPAU paper: No selected cases in meeting.';
      notifyListeners();
      return false;
    }

    for (int i = 0; i < _cases.length; i++) {
      final c = _cases[i];
      final caseFac = c.faculty.toUpperCase();
      final matchesFac = caseFac.contains(short.toUpperCase()) ||
          c.facultyShort.toUpperCase() == short.toUpperCase() ||
          c.faculty == faculty;
      final isMjpauAssigned = c.assignedCycleCode?.toUpperCase().contains('MJPAU') ?? false;
      final assignedNum = c.assignedCycleCode != null
          ? GovernanceMeetingHelper.formatMeetingNumber(c.assignedCycleCode!)
          : null;
      final matchesCycle = c.assignedCycleCode == cycleCode || (isMjpauAssigned && assignedNum == meetingNum);

      if (matchesFac && matchesCycle) {
        final updatedPaper = c.paper.copyWith(
          isLocked: true,
          status: 'Submitted',
          publicationState: 'Submitted to Secretariat',
          finalisedDate: nowStr,
          finalisedBy: officer,
        );
        _cases[i] = c.copyWith(
          stage: GovernanceStage.mjpauDecisionPending,
          mjpauSubmissionStatus: 'Submitted to Secretariat',
          readiness: 'Submitted to Secretariat — Awaiting MJPAU Decision',
          paper: updatedPaper,
        );
      }
    }

    _facultyMjpauSubmissions['$short-$cycleCode'] = true;
    _facultyMjpauSubmissions['$short-$meetingNum'] = true;
    MockGovernanceRepository.persistCases(_cases);

    _addTimelineEvent(
      caseId: 'SUB-$cycleCode-$short',
      title: 'Faculty MJPAU Paper Submitted: $faculty',
      description: 'Independent MJPAU paper for $faculty ($meetingNum) submitted to University Secretariat by $officer with ${facultyCases.length} candidate cases.',
      actor: officer,
      eventType: 'mjpau_paper_submitted',
      badgeVariant: OrbitBadgeVariant.success,
    );

    _lastSavedStatus = '$faculty MJPAU Paper submitted to Secretariat';
    notifyListeners();
    return true;
  }

  void createFacultyMjpauPaperRevision({
    required String faculty,
    required String cycleCode,
    required String reason,
    required String authorisedOfficer,
  }) {
    final short = OrbitFaculty.shortName(faculty);
    final meetingNum = GovernanceMeetingHelper.formatMeetingNumber(cycleCode);
    final nowStr = '${DateTime.now().day.toString().padLeft(2, '0')} Sep 2026';

    final currentVer = _facultyMjpauPaperVersions['$short-$cycleCode'] ??
        _facultyMjpauPaperVersions['$short-$meetingNum'] ??
        'V01';
    final nextVer = currentVer == 'V01' ? 'V02' : (currentVer == 'V02' ? 'V03' : 'V04');
    _facultyMjpauPaperVersions['$short-$cycleCode'] = nextVer;
    _facultyMjpauPaperVersions['$short-$meetingNum'] = nextVer;
    _facultyMjpauSubmissions['$short-$cycleCode'] = false;
    _facultyMjpauSubmissions['$short-$meetingNum'] = false;

    for (int i = 0; i < _cases.length; i++) {
      final c = _cases[i];
      final caseFac = c.faculty.toUpperCase();
      final matchesFac = caseFac.contains(short.toUpperCase()) ||
          c.facultyShort.toUpperCase() == short.toUpperCase() ||
          c.faculty == faculty;
      final isMjpauAssigned = c.assignedCycleCode?.toUpperCase().contains('MJPAU') ?? false;
      final assignedNum = c.assignedCycleCode != null
          ? GovernanceMeetingHelper.formatMeetingNumber(c.assignedCycleCode!)
          : null;
      final matchesCycle = c.assignedCycleCode == cycleCode || (isMjpauAssigned && assignedNum == meetingNum);

      if (matchesFac && matchesCycle) {
        final existingHistory = List<PaperVersionSnapshot>.from(c.paper.versionHistory);
        existingHistory.add(
          PaperVersionSnapshot(
            version: c.paper.version,
            generatedDate: c.paper.generatedDate,
            finalisedDate: nowStr,
            finalisedBy: authorisedOfficer,
            summaryChanges: reason,
            contentSummary: 'Paper Version ${c.paper.version} submitted and superseded by $nextVer.',
            supersededBy: nextVer,
          ),
        );

        final updatedPaper = c.paper.copyWith(
          version: nextVer,
          isLocked: false,
          status: 'Draft',
          publicationState: 'Draft',
          versionHistory: existingHistory,
        );

        _cases[i] = c.copyWith(
          stage: GovernanceStage.mjpauScheduled,
          mjpauSubmissionStatus: 'Draft',
          readiness: 'Ready for MJPAU Paper Preparation',
          paper: updatedPaper,
        );
      }
    }

    MockGovernanceRepository.persistCases(_cases);

    _addTimelineEvent(
      caseId: 'REV-$cycleCode-$short',
      title: 'Authorised Paper Revision Created: $faculty ($nextVer)',
      description: 'Revision $nextVer authorised for $faculty by $authorisedOfficer. Reason: $reason. Previous version preserved.',
      actor: authorisedOfficer,
      eventType: 'mjpau_paper_revision',
      badgeVariant: OrbitBadgeVariant.warning,
    );

    _lastSavedStatus = '$faculty MJPAU Paper revision $nextVer created';
    notifyListeners();
  }

  MasterCommitteePaper getFacultyMjpauMasterPaper(String faculty, {String? cycleCode}) {
    final short = OrbitFaculty.shortName(faculty);
    final activeMjpauCycle = cycles.firstWhere(
      (c) => c.committee == CommitteeType.mjpau,
      orElse: () => cycles.last,
    );
    final activeCode = cycleCode ?? activeMjpauCycle.cycleCode;
    final sourceCases = getFacultyMjpauInMeetingCases(faculty, activeCode);
    final ver = _facultyMjpauPaperVersions['$short-$activeCode'] ??
        (sourceCases.isNotEmpty ? sourceCases.first.paper.version : 'V01');
    final isLocked = _facultyMjpauSubmissions['$short-$activeCode'] ?? false;

    return MasterCommitteePaper.compile(
      committee: CommitteeType.mjpau,
      cycleCode: activeCode,
      sourceCases: sourceCases,
      facultyName: OrbitFaculty.fullName(faculty),
      version: ver,
      isLocked: isLocked,
    );
  }

  // ============================================================================
  // PHASE 2A-R SESSION SCHEDULING & READINESS FOUNDATION METHODS
  // ============================================================================

  /// Retrieves canonical SessionSchedulingState for a given case.
  SessionSchedulingState? getSessionSchedulingState(String caseId) {
    final c = _cases.where((x) => x.id == caseId).firstOrNull;
    if (c == null) return null;
    return c.sessionScheduling ?? c.operationalHandoff?.sessionScheduling;
  }

  /// Updates or establishes SessionSchedulingState for a given case.
  void updateSessionSchedulingState(String caseId, SessionSchedulingState schedulingState) {
    final idx = _cases.indexWhere((x) => x.id == caseId);
    if (idx == -1) return;

    final existing = _cases[idx];
    final updatedHandoff = existing.operationalHandoff?.copyWith(
      sessionScheduling: schedulingState,
      isStaffCandidate: schedulingState.isStaffCandidate,
    );

    _cases[idx] = existing.copyWith(
      sessionScheduling: schedulingState,
      isStaffCandidate: schedulingState.isStaffCandidate,
      operationalHandoff: updatedHandoff,
    );

    MockGovernanceRepository.persistCases(_cases);
    notifyListeners();
  }

  /// Resolves the required panel composition for a specific governance case.
  RequiredPanelComposition resolvePanelCompositionForCase(String caseId) {
    final c = _cases.firstWhere(
      (x) => x.id == caseId,
      orElse: () => throw ArgumentError('Case $caseId not found in governance repository'),
    );
    return DoctoralPanelCompositionResolver.resolveForProgramme(
      programme: c.programme,
      programmeShortForm: c.programmeShortForm,
      isStaffCandidate: c.isStaffCandidate,
    );
  }

  /// Evaluates Appointment Release Readiness for a case.
  /// Chairperson does NOT block this gate.
  AppointmentReleaseReadiness checkAppointmentReleaseReadiness(String caseId) {
    final c = _cases.firstWhere(
      (x) => x.id == caseId,
      orElse: () => throw ArgumentError('Case $caseId not found in governance repository'),
    );

    final schedState = c.sessionScheduling ?? c.operationalHandoff?.sessionScheduling;
    if (schedState == null) {
      return const AppointmentReleaseReadiness(
        isReady: false,
        sessionDateEstablished: false,
        assessorsAvailable: false,
        noHardConflicts: true,
        missingGates: ['No SessionSchedulingState record initialized for case'],
        summary: 'APPOINTMENT RELEASE BLOCKED: Scheduling state not initialized.',
      );
    }

    RequiredPanelComposition? comp;
    try {
      comp = DoctoralPanelCompositionResolver.resolveForProgramme(
        programme: c.programme,
        programmeShortForm: c.programmeShortForm,
        isStaffCandidate: c.isStaffCandidate || schedState.isStaffCandidate,
      );
    } catch (_) {
      // In case of unsupported programme or Master's, evaluate against available members safely
    }

    return AppointmentReleaseReadiness.evaluate(schedState, composition: comp);
  }

  /// Evaluates Final Session Readiness for a case.
  /// Chairperson confirmation IS required here.
  FinalSessionReadiness checkFinalSessionReadiness(String caseId, {DateTime? actualDispatchDate}) {
    final c = _cases.firstWhere(
      (x) => x.id == caseId,
      orElse: () => throw ArgumentError('Case $caseId not found in governance repository'),
    );

    final schedState = c.sessionScheduling ?? c.operationalHandoff?.sessionScheduling;
    if (schedState == null) {
      return const FinalSessionReadiness(
        isReady: false,
        appointmentReleaseReady: false,
        chairpersonConfirmed: false,
        timelineValid: false,
        panelCompositionSatisfied: false,
        missingGates: ['No SessionSchedulingState record initialized for case'],
        summary: 'FINAL SESSION NOT READY: Scheduling state not initialized.',
      );
    }

    RequiredPanelComposition? comp;
    try {
      comp = DoctoralPanelCompositionResolver.resolveForProgramme(
        programme: c.programme,
        programmeShortForm: c.programmeShortForm,
        isStaffCandidate: c.isStaffCandidate || schedState.isStaffCandidate,
      );
    } catch (_) {
      // Non-doctoral or unmapped
    }

    return FinalSessionReadiness.evaluate(schedState, composition: comp, actualDispatchDate: actualDispatchDate);
  }

  /// Validates reading period timeline with 1 calendar month rule (PGR12-1) or 2 calendar month rule (PGR12-2) and month-end clamping.
  TimelineGuardResult validateReadingTimeline({
    required DateTime actualDispatchDate,
    required DateTime scheduledSessionDate,
    int? readingPeriodMonths,
    String? applicationType,
  }) {
    return TimelineGuard.validate(
      actualDispatchDate: actualDispatchDate,
      scheduledSessionDate: scheduledSessionDate,
      readingPeriodMonths: readingPeriodMonths,
      applicationType: applicationType,
    );
  }

  // ==========================================================================
  // PHASE 2B-2 OPERATIONAL TRANSITIONS & SYNCHRONIZATION (Correction 08N-K)
  // ==========================================================================

  /// Release appointment for a specific nominee on a PGR12 case.
  /// Precondition: Nominee record exists in panel tracking.
  void releaseNomineeAppointment({
    required String caseId,
    required String nomineeId,
    required String actor,
  }) {
    final c = _cases.firstWhere(
      (x) => x.id == caseId,
      orElse: () => throw ArgumentError('Case $caseId not found'),
    );

    final handoff = c.operationalHandoff;
    if (handoff == null) {
      throw const InvalidStateTransitionException(
        'Cannot release appointment: Operational handoff has not been created.',
      );
    }

    // Resolve panel tracking via authoritative effectivePanelTracking fallback
    var tracking = c.effectivePanelTracking;
    final member = tracking.getMember(nomineeId);
    if (member == null) {
      throw InvalidStateTransitionException(
        'Cannot release appointment: Nominee $nomineeId not found in panel tracking.',
      );
    }

    // Idempotency: If already released or accepted, do not duplicate audit
    if (member.appointmentStatus == NomineeAppointmentStatus.released ||
        member.appointmentStatus == NomineeAppointmentStatus.accepted) {
      return;
    }

    final updatedMember = member.copyWith(
      appointmentStatus: NomineeAppointmentStatus.released,
      appointmentReleasedAt: DateTime.now().toIso8601String(),
    );
    final updatedTracking = tracking.updateMember(updatedMember);

    final updatedHandoff = handoff.copyWith(
      panelTracking: updatedTracking,
    );

    _cases = _cases.map((existing) {
      if (existing.id == caseId) {
        return existing.copyWith(
          operationalHandoff: updatedHandoff,
          panelTracking: updatedTracking,
        );
      }
      return existing;
    }).toList();

    _addTimelineEvent(
      caseId: caseId,
      title: 'Appointment Released: ${member.displayName}',
      description: 'Official appointment released for ${member.role} following confirmed session date availability.',
      actor: actor,
      eventType: 'appointment_release',
      badgeVariant: OrbitBadgeVariant.info,
    );

    AssessorAppointmentService.releaseAppointmentsForCandidate(
      c.candidateId,
      actor: actor,
    );

    _syncOperationalTasks(caseId);
    MockGovernanceRepository.persistCases(_cases);
    notifyListeners();
  }

  /// Record appointment acceptance or decline response for an individual nominee.
  /// Precondition: Appointment must have been released.
  void recordNomineeAppointmentResponse({
    required String caseId,
    required String nomineeId,
    required bool isAccepted,
    String? remarks,
    required String actor,
  }) {
    final c = _cases.firstWhere(
      (x) => x.id == caseId,
      orElse: () => throw ArgumentError('Case $caseId not found'),
    );

    final tracking = c.effectivePanelTracking;
    if (tracking.members.isEmpty) {
      throw const InvalidStateTransitionException(
        'Cannot record appointment response: Panel tracking not initialized.',
      );
    }

    final member = tracking.getMember(nomineeId);
    if (member == null) {
      throw InvalidStateTransitionException(
        'Cannot record appointment response: Nominee $nomineeId not found.',
      );
    }

    if (member.appointmentStatus == NomineeAppointmentStatus.notReady) {
      throw const InvalidStateTransitionException(
        'Cannot record appointment response: Appointment has not been released yet.',
      );
    }

    // Idempotency
    if (isAccepted && member.appointmentStatus == NomineeAppointmentStatus.accepted) {
      return;
    }
    if (!isAccepted && member.appointmentStatus == NomineeAppointmentStatus.declined) {
      return;
    }

    final updatedMember = member.copyWith(
      appointmentStatus: isAccepted ? NomineeAppointmentStatus.accepted : NomineeAppointmentStatus.declined,
      appointmentAcceptedAt: isAccepted ? DateTime.now().toIso8601String() : null,
      appointmentDeclinedAt: isAccepted ? null : DateTime.now().toIso8601String(),
      appointmentDeclineReason: isAccepted ? null : remarks,
    );
    final updatedTracking = tracking.updateMember(updatedMember);

    final handoff = c.operationalHandoff;
    final updatedHandoff = handoff?.copyWith(
      panelTracking: updatedTracking,
    );

    _cases = _cases.map((existing) {
      if (existing.id == caseId) {
        return existing.copyWith(
          operationalHandoff: updatedHandoff,
          panelTracking: updatedTracking,
        );
      }
      return existing;
    }).toList();

    _addTimelineEvent(
      caseId: caseId,
      title: isAccepted ? 'Appointment Accepted: ${member.displayName}' : 'Appointment Declined: ${member.displayName}',
      description: isAccepted
          ? 'Nominee accepted appointment as ${member.role}.'
          : 'Nominee declined appointment as ${member.role}. Reason: ${remarks ?? "None provided"}',
      actor: actor,
      eventType: isAccepted ? 'appointment_accept' : 'appointment_decline',
      badgeVariant: isAccepted ? OrbitBadgeVariant.success : OrbitBadgeVariant.critical,
    );

    _syncOperationalTasks(caseId);
    MockGovernanceRepository.persistCases(_cases);
    notifyListeners();
  }

  /// Record Conflict of Interest (COI) declaration for an individual nominee.
  void recordNomineeCoiDeclaration({
    required String caseId,
    required String nomineeId,
    required bool isClear,
    String? conflictDetails,
    required String actor,
  }) {
    final c = _cases.firstWhere(
      (x) => x.id == caseId,
      orElse: () => throw ArgumentError('Case $caseId not found'),
    );

    final tracking = c.effectivePanelTracking;
    if (tracking.members.isEmpty) {
      throw const InvalidStateTransitionException(
        'Cannot record COI declaration: Panel tracking not initialized.',
      );
    }

    final member = tracking.getMember(nomineeId);
    if (member == null) {
      throw InvalidStateTransitionException(
        'Cannot record COI declaration: Nominee $nomineeId not found.',
      );
    }

    // Idempotency
    if (isClear && member.coiStatus == NomineeCoiStatus.declaredClear) {
      return;
    }
    if (!isClear && member.coiStatus == NomineeCoiStatus.conflictIdentified) {
      return;
    }

    final updatedMember = member.copyWith(
      coiStatus: isClear ? NomineeCoiStatus.declaredClear : NomineeCoiStatus.conflictIdentified,
      coiDeclaredAt: DateTime.now().toIso8601String(),
    );
    final updatedTracking = tracking.updateMember(updatedMember);

    final handoff = c.operationalHandoff;
    final updatedHandoff = handoff?.copyWith(
      panelTracking: updatedTracking,
    );

    _cases = _cases.map((existing) {
      if (existing.id == caseId) {
        return existing.copyWith(
          operationalHandoff: updatedHandoff,
          panelTracking: updatedTracking,
        );
      }
      return existing;
    }).toList();

    _addTimelineEvent(
      caseId: caseId,
      title: isClear ? 'COI Clear: ${member.displayName}' : 'COI Conflict Identified: ${member.displayName}',
      description: isClear
          ? 'Conflict of Interest declaration clear for ${member.displayName} (${member.role}).'
          : 'Conflict of Interest identified for ${member.displayName} (${member.role}): ${conflictDetails ?? "Details recorded"}.',
      actor: actor,
      eventType: isClear ? 'coi_clear' : 'coi_conflict',
      badgeVariant: isClear ? OrbitBadgeVariant.success : OrbitBadgeVariant.critical,
    );

    _syncOperationalTasks(caseId);
    MockGovernanceRepository.persistCases(_cases);
    notifyListeners();
  }

  /// Record individual document dispatch for an eligible panel member.
  /// Precondition: THAT individual member must have Appointment Accepted AND COI Clear.
  void recordDocumentDispatch({
    required String caseId,
    required String nomineeId,
    DateTime? dispatchDate,
    String? dispatchReference,
    required String actor,
  }) {
    final c = _cases.firstWhere(
      (x) => x.id == caseId,
      orElse: () => throw ArgumentError('Case $caseId not found'),
    );

    final tracking = c.effectivePanelTracking;
    if (tracking.members.isEmpty) {
      throw const InvalidStateTransitionException(
        'Cannot dispatch documents: Panel tracking not initialized.',
      );
    }

    final member = tracking.getMember(nomineeId);
    if (member == null) {
      throw InvalidStateTransitionException(
        'Cannot dispatch documents: Nominee $nomineeId not found.',
      );
    }

    // Individual Dispatch Rule: Member must be Accepted + COI Clear
    if (!member.isClearedForDispatch) {
      throw const InvalidStateTransitionException(
        'Cannot dispatch documents: Member must have Accepted appointment and Clear COI.',
      );
    }

    final effectiveDispatch = dispatchDate ?? DateTime.now();
    final dispatchStr = effectiveDispatch.toIso8601String().split('T').first;

    // Idempotency: If already dispatched with identical date and has due date, do not reset reading clock or duplicate audit
    if (member.actualDispatchDate != null && member.readingDueDate != null) {
      if (dispatchDate == null || member.actualDispatchDate == dispatchStr) {
        return;
      }
    }

    final readingDueStr = Pgr12ReadingPeriodRule.computeReadingDueDateString(effectiveDispatch, c.applicationType);

    final updatedMember = member.copyWith(
      actualDispatchDate: dispatchStr,
      readingDueDate: readingDueStr,
      reportStatus: ReportReceiptStatus.pending,
    );
    final updatedTracking = tracking.updateMember(updatedMember);

    final handoff = c.operationalHandoff;
    final updatedHandoff = handoff?.copyWith(
      panelTracking: updatedTracking,
    );

    _cases = _cases.map((existing) {
      if (existing.id == caseId) {
        return existing.copyWith(
          operationalHandoff: updatedHandoff,
          panelTracking: updatedTracking,
        );
      }
      return existing;
    }).toList();

    _addTimelineEvent(
      caseId: caseId,
      title: 'Document Dispatched: ${member.displayName}',
      description: 'Examination documents dispatched to ${member.displayName} (${member.role}). Reading due date: $readingDueStr. Ref: ${dispatchReference ?? "N/A"}',
      actor: actor,
      eventType: 'document_dispatch',
      badgeVariant: OrbitBadgeVariant.info,
    );

    _syncOperationalTasks(caseId);
    MockGovernanceRepository.persistCases(_cases);
    notifyListeners();
  }

  /// Record receipt of assessment/examination report for an individual member.
  /// Preconditions:
  /// 1. Member must have been dispatched documents.
  /// 2. Non-empty document reference required.
  void recordReportReceipt({
    required String caseId,
    required String nomineeId,
    required String documentReference,
    DateTime? receivedDate,
    required String actor,
  }) {
    if (documentReference.trim().isEmpty) {
      throw const InvalidStateTransitionException(
        'Cannot record report: Valid document reference is required.',
      );
    }

    final c = _cases.firstWhere(
      (x) => x.id == caseId,
      orElse: () => throw ArgumentError('Case $caseId not found'),
    );

    final tracking = c.effectivePanelTracking;
    if (tracking.members.isEmpty) {
      throw const InvalidStateTransitionException(
        'Cannot record report: Panel tracking not initialized.',
      );
    }

    final member = tracking.getMember(nomineeId);
    if (member == null) {
      throw InvalidStateTransitionException(
        'Cannot record report: Nominee $nomineeId not found.',
      );
    }

    if (member.actualDispatchDate == null || member.readingDueDate == null) {
      throw const InvalidStateTransitionException(
        'Cannot record report: Member has not been dispatched documents.',
      );
    }

    final effectiveReceived = receivedDate ?? DateTime.now();
    final receivedStr = effectiveReceived.toIso8601String().split('T').first;

    // Idempotency: If already received with same document reference and status, do not duplicate audit
    if (member.reportDocumentRef == documentReference &&
        (member.reportStatus == ReportReceiptStatus.submittedOnTime || member.reportStatus == ReportReceiptStatus.submittedLate)) {
      return;
    }

    final dueDate = DateTime.parse(member.readingDueDate!);
    final dueEndOfDay = DateTime(dueDate.year, dueDate.month, dueDate.day, 23, 59, 59);
    final isLate = effectiveReceived.isAfter(dueEndOfDay);
    final reportStatus = isLate ? ReportReceiptStatus.submittedLate : ReportReceiptStatus.submittedOnTime;

    final updatedMember = member.copyWith(
      reportStatus: reportStatus,
      reportReceivedAt: receivedStr,
      reportDocumentRef: documentReference,
    );
    final updatedTracking = tracking.updateMember(updatedMember);

    final handoff = c.operationalHandoff;
    final updatedHandoff = handoff?.copyWith(
      panelTracking: updatedTracking,
    );

    _cases = _cases.map((existing) {
      if (existing.id == caseId) {
        return existing.copyWith(
          operationalHandoff: updatedHandoff,
          panelTracking: updatedTracking,
        );
      }
      return existing;
    }).toList();

    _addTimelineEvent(
      caseId: caseId,
      title: 'Assessment Report Received: ${member.displayName}',
      description: 'Report received (${isLate ? "Submitted Late" : "Submitted On Time"}) from ${member.displayName} (${member.role}). Ref: $documentReference',
      actor: actor,
      eventType: 'report_received',
      badgeVariant: isLate ? OrbitBadgeVariant.warning : OrbitBadgeVariant.success,
    );

    _syncOperationalTasks(caseId);
    MockGovernanceRepository.persistCases(_cases);
    notifyListeners();
  }

  /// Confirm Chairperson for the session.
  /// Preconditions:
  /// 1. Session date and time established.
  /// 2. Chairperson confirmed available for established session date/time.
  /// 3. No role clash with Main/Co-Supervisor or Assessor/Examiner on same case.
  void confirmChairperson({
    required String caseId,
    required String chairpersonPersonId,
    required String chairpersonName,
    required bool isAvailableForSession,
    required String actor,
  }) {
    final c = _cases.firstWhere(
      (x) => x.id == caseId,
      orElse: () => throw ArgumentError('Case $caseId not found'),
    );

    final schedState = c.sessionScheduling ?? c.operationalHandoff?.sessionScheduling;
    if (schedState == null || !schedState.isSessionDateEstablished) {
      throw const InvalidStateTransitionException(
        'Cannot confirm Chairperson: Session date and time must be established first.',
      );
    }

    if (!isAvailableForSession) {
      throw const InvalidStateTransitionException(
        'Cannot confirm Chairperson: Chairperson must be confirmed available for the established session date/time.',
      );
    }

    // Role Clash Check: Cannot clash with Supervisors or Examiner Nominees
    final hasClash = ChairpersonRoleClashDetector.hasRoleClash(
      chairpersonPersonIdOrName: chairpersonName,
      chairpersonPersonId: chairpersonPersonId,
      supervisors: c.paper.supervisors,
      examinerNominees: c.paper.examinerNominees,
    );

    if (hasClash) {
      throw const InvalidStateTransitionException(
        'Cannot confirm Chairperson: Role clash detected (Chairperson cannot be Supervisor or Assessor/Examiner on same case).',
      );
    }

    final handoff = c.operationalHandoff;
    if (handoff == null) {
      throw const InvalidStateTransitionException(
        'Cannot confirm Chairperson: Operational handoff has not been created.',
      );
    }

    final tracking = handoff.panelTracking ??
        PanelExecutionTracking(
          members: const [],
          chairperson: null,
        );

    // Idempotency: If already confirmed with same chairperson, return cleanly
    if (tracking.chairperson?.nomineeId == chairpersonPersonId &&
        tracking.chairperson?.isConfirmed == true &&
        schedState.chairpersonConfirmed == true) {
      return;
    }

    final chairRecord = ChairpersonExecutionRecord(
      nomineeId: chairpersonPersonId,
      displayName: chairpersonName,
      isConfirmed: true,
      confirmedAt: DateTime.now().toIso8601String(),
    );

    final updatedTracking = tracking.copyWith(chairperson: chairRecord);
    final updatedSched = schedState.copyWith(chairpersonConfirmed: true);

    final updatedHandoff = handoff.copyWith(
      panelTracking: updatedTracking,
      sessionScheduling: updatedSched,
    );

    _cases = _cases.map((existing) {
      if (existing.id == caseId) {
        return existing.copyWith(
          sessionScheduling: updatedSched,
          operationalHandoff: updatedHandoff,
          panelTracking: updatedTracking,
        );
      }
      return existing;
    }).toList();

    _addTimelineEvent(
      caseId: caseId,
      title: 'Chairperson Confirmed: $chairpersonName',
      description: 'Chairperson confirmed for session on ${schedState.scheduledDate} ${schedState.scheduledTime}. Role clash validation passed.',
      actor: actor,
      eventType: 'chairperson_confirmed',
      badgeVariant: OrbitBadgeVariant.success,
    );

    _syncOperationalTasks(caseId);
    MockGovernanceRepository.persistCases(_cases);
    notifyListeners();
  }

  /// Update Session Logistics Record (Google Meet link, notice, calendar state).
  void updateSessionLogistics({
    required String caseId,
    required SessionLogisticsRecord logistics,
    required String actor,
  }) {
    final c = _cases.firstWhere(
      (x) => x.id == caseId,
      orElse: () => throw ArgumentError('Case $caseId not found'),
    );

    final handoff = c.operationalHandoff;
    final schedState = c.sessionScheduling ?? handoff?.sessionScheduling;

    final updatedSched = schedState?.copyWith(sessionLogistics: logistics);
    final updatedHandoff = handoff?.copyWith(
      sessionLogistics: logistics,
      sessionScheduling: updatedSched,
    );

    _cases = _cases.map((existing) {
      if (existing.id == caseId) {
        return existing.copyWith(
          sessionScheduling: updatedSched,
          operationalHandoff: updatedHandoff,
        );
      }
      return existing;
    }).toList();

    if (logistics.isReady) {
      _addTimelineEvent(
        caseId: caseId,
        title: 'Session Logistics Ready',
        description: 'Session logistics prepared with Google Meet link (${logistics.meetingUrl.isNotEmpty ? logistics.meetingUrl : "Configured"}) and notice readiness.',
        actor: actor,
        eventType: 'logistics_ready',
        badgeVariant: OrbitBadgeVariant.success,
      );
    }

    _syncOperationalTasks(caseId);
    MockGovernanceRepository.persistCases(_cases);
    notifyListeners();
  }

  /// Reschedule session date and time while strictly PRESERVING:
  /// - Appointment acceptances
  /// - COI declarations
  /// - Document dispatch records & actual dispatch dates
  /// - Reading due dates (no clock reset)
  /// - Received reports
  ///
  /// And REQUIRING RECONFIRMATION of:
  /// - Assessor/examiner date availability
  /// - Chairperson date availability
  /// - Session notice / calendar state
  void rescheduleSessionDate({
    required String caseId,
    required String newDate,
    required String newTime,
    required String actor,
    String? reason,
  }) {
    final c = _cases.firstWhere(
      (x) => x.id == caseId,
      orElse: () => throw ArgumentError('Case $caseId not found'),
    );

    final schedState = c.sessionScheduling ?? c.operationalHandoff?.sessionScheduling;
    if (schedState == null) {
      throw const InvalidStateTransitionException(
        'Cannot reschedule: Session scheduling state not initialized.',
      );
    }

    // Reset member availabilities to Pending for new date
    final resetAvailabilities = schedState.memberAvailabilities.map((m) {
      return m.copyWith(
        availabilityStatus: 'Pending',
        isConfirmed: false,
      );
    }).toList();

    // Reset session logistics notice status
    final resetLogistics = schedState.sessionLogistics?.copyWith(
      isNoticeIssued: false,
      isCalendarInviteSent: false,
    );

    final updatedSched = schedState.copyWith(
      scheduledDate: newDate,
      scheduledTime: newTime,
      chairpersonConfirmed: false,
      memberAvailabilities: resetAvailabilities,
      sessionLogistics: resetLogistics,
    );

    // Update panelTracking chairperson confirmed status to false while preserving selection and appointment
    PanelExecutionTracking? updatedTracking = c.operationalHandoff?.panelTracking;
    if (updatedTracking != null && updatedTracking.chairperson != null) {
      final chair = updatedTracking.chairperson!.copyWith(isConfirmed: false);
      updatedTracking = updatedTracking.copyWith(chairperson: chair);
    }

    final updatedHandoff = c.operationalHandoff?.copyWith(
      sessionScheduling: updatedSched,
      sessionLogistics: resetLogistics,
      panelTracking: updatedTracking,
    );

    _cases = _cases.map((existing) {
      if (existing.id == caseId) {
        return existing.copyWith(
          sessionScheduling: updatedSched,
          operationalHandoff: updatedHandoff,
          panelTracking: updatedTracking,
        );
      }
      return existing;
    }).toList();

    _addTimelineEvent(
      caseId: caseId,
      title: 'Session Rescheduled: $newDate at $newTime',
      description: 'Session date/time updated. Appointments, COIs, dispatches, and reports preserved. Availabilities require reconfirmation. Reason: ${reason ?? "Session rescheduled"}',
      actor: actor,
      eventType: 'session_rescheduled',
      badgeVariant: OrbitBadgeVariant.warning,
    );

    _syncOperationalTasks(caseId);
    MockGovernanceRepository.persistCases(_cases);
    notifyListeners();
  }

  /// Reconfirm member availability for an established or revised session date/time.
  void reconfirmMemberAvailability({
    required String caseId,
    required String nomineeId,
    required bool isAvailable,
    required String actor,
  }) {
    final c = _cases.firstWhere(
      (x) => x.id == caseId,
      orElse: () => throw ArgumentError('Case $caseId not found'),
    );

    final schedState = c.sessionScheduling ?? c.operationalHandoff?.sessionScheduling;
    if (schedState == null) return;

    final updatedAvailabilities = schedState.memberAvailabilities.map((m) {
      if (m.nomineeId == nomineeId || m.displayName.toLowerCase() == nomineeId.toLowerCase()) {
        return m.copyWith(
          isConfirmed: isAvailable,
          availabilityStatus: isAvailable ? 'Confirmed' : 'Unavailable',
        );
      }
      return m;
    }).toList();

    final updatedSched = schedState.copyWith(
      memberAvailabilities: updatedAvailabilities,
    );

    final updatedHandoff = c.operationalHandoff?.copyWith(
      sessionScheduling: updatedSched,
    );

    _cases = _cases.map((existing) {
      if (existing.id == caseId) {
        return existing.copyWith(
          sessionScheduling: updatedSched,
          operationalHandoff: updatedHandoff,
        );
      }
      return existing;
    }).toList();

    _addTimelineEvent(
      caseId: caseId,
      title: 'Member Availability ${isAvailable ? "Confirmed" : "Unavailable"}: $nomineeId',
      description: 'Availability for session on ${schedState.scheduledDate} updated to ${isAvailable ? "Available" : "Unavailable"}.',
      actor: actor,
      eventType: 'availability_reconfirmed',
      badgeVariant: isAvailable ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
    );

    _syncOperationalTasks(caseId);
    MockGovernanceRepository.persistCases(_cases);
    notifyListeners();
  }

  /// Establish or update session date and time for a case (TASK-01).
  void establishSessionDate({
    required String caseId,
    required String scheduledDate,
    required String scheduledTime,
    SessionDeliveryMode deliveryMode = SessionDeliveryMode.online,
    String? venueOrLink,
    required String actor,
  }) {
    final c = _cases.firstWhere(
      (x) => x.id == caseId,
      orElse: () => throw ArgumentError('Case $caseId not found'),
    );

    final handoff = c.operationalHandoff;
    if (handoff == null) {
      throw const InvalidStateTransitionException(
        'Cannot establish session date: Operational handoff has not been created.',
      );
    }

    final existingSched = c.sessionScheduling ?? handoff.sessionScheduling;
    final members = <PanelMemberAvailability>[];
    for (final nom in c.paper.examinerNominees) {
      if (!nom.isNotApplicable) {
        final existing = existingSched?.memberAvailabilities.where(
          (m) => m.nomineeId == (nom.id ?? nom.name) || m.displayName == nom.name,
        ).firstOrNull;

        members.add(
          PanelMemberAvailability(
            nomineeId: nom.id ?? nom.name,
            displayName: nom.name,
            role: nom.role,
            isExternal: nom.isExternal,
            availabilityStatus: existing?.availabilityStatus ?? 'Confirmed',
            isConfirmed: existing?.isConfirmed ?? true,
          ),
        );
      }
    }

    final newLogistics = existingSched?.sessionLogistics ??
        SessionLogisticsRecord(
          deliveryMode: deliveryMode,
          meetingPlatform: 'Google Meet',
          meetingUrl: venueOrLink ?? 'https://meet.google.com/oum-session-${c.candidateId.toLowerCase()}',
        );

    final updatedSched = SessionSchedulingState(
      id: existingSched?.id ?? 'SCHED-${c.id}',
      caseId: c.id,
      orbitCaseRef: c.orbitCaseRef,
      applicationType: c.applicationType,
      candidateId: c.candidateId,
      candidateName: c.candidateName,
      awardTier: DoctoralProgrammeRegistry.resolveAwardTier(programme: c.programme) ?? DoctoralAwardTier.phd,
      scheduledDate: scheduledDate,
      scheduledTime: scheduledTime,
      deliveryMode: deliveryMode,
      venueOrLink: venueOrLink ?? newLogistics.meetingUrl,
      status: SchedulingStatus.dateEstablished,
      candidateAvailable: true,
      memberAvailabilities: members,
      chairpersonConfirmed: existingSched?.chairpersonConfirmed ?? false,
      sessionLogistics: newLogistics,
    );

    // Transition panel nominee appointments from notReady -> readyToRelease
    PanelExecutionTracking? updatedPanelTracking = c.panelTracking ?? handoff.panelTracking;
    if (updatedPanelTracking == null) {
      final memberRecords = c.paper.examinerNominees.map((nom) {
        return MemberExecutionRecord(
          nomineeId: nom.id ?? nom.name,
          displayName: nom.name,
          role: nom.role,
          isExternal: nom.isExternal,
          appointmentStatus: NomineeAppointmentStatus.readyToRelease,
        );
      }).toList();
      updatedPanelTracking = PanelExecutionTracking(
        members: memberRecords,
      );
    } else {
      final updatedMembers = updatedPanelTracking.members.map((m) {
        if (m.appointmentStatus == NomineeAppointmentStatus.notReady) {
          return m.copyWith(appointmentStatus: NomineeAppointmentStatus.readyToRelease);
        }
        return m;
      }).toList();
      updatedPanelTracking = updatedPanelTracking.copyWith(members: updatedMembers);
    }

    final updatedHandoff = handoff.copyWith(
      sessionScheduling: updatedSched,
      sessionLogistics: newLogistics,
      panelTracking: updatedPanelTracking,
    );

    _cases = _cases.map((existing) {
      if (existing.id == caseId) {
        return existing.copyWith(
          sessionScheduling: updatedSched,
          operationalHandoff: updatedHandoff,
          panelTracking: updatedPanelTracking,
        );
      }
      return existing;
    }).toList();

    _addTimelineEvent(
      caseId: caseId,
      title: 'Session Date Established: $scheduledDate at $scheduledTime',
      description: 'Session date & time coordinated. Delivery format: ${deliveryMode == SessionDeliveryMode.online ? "Online (Google Meet)" : "In-Person"}. Panel availability confirmed.',
      actor: actor,
      eventType: 'session_date_established',
      badgeVariant: OrbitBadgeVariant.success,
    );

    _syncOperationalTasks(caseId);
    MockGovernanceRepository.persistCases(_cases);
    notifyListeners();
  }

  /// Dynamically derives the accurate operational next action for a governance case,
  /// supporting mixed per-member states for PGR12 cases.
  static String deriveDynamicNextAction(GovernanceCase c) {
    final handoff = c.operationalHandoff;
    if (handoff == null) return 'Awaiting operational handoff generation';

    final isPgr12 = c.applicationType.toUpperCase().contains('PGR12') ||
        c.applicationType.toUpperCase().contains('PROPOSAL') ||
        c.applicationType.toUpperCase().contains('VIVA') ||
        c.applicationType.toUpperCase().contains('ASSESSOR') ||
        c.applicationType.toUpperCase().contains('EXAMINER');

    if (!isPgr12) {
      return handoff.nextRequiredAction;
    }

    final isPgr1 = c.applicationType.contains('PGR12-1') || c.applicationType.toLowerCase().contains('proposal');
    final roleLabel = isPgr1 ? 'Assessor' : 'Examiner';

    if (c.hasMissingPanelNominees) {
      return 'Action Required: Missing $roleLabel Nomination Records';
    }

    final panelTracking = handoff.panelTracking;
    final members = panelTracking?.members ?? [];

    if (members.isEmpty) {
      return 'Action Required: Missing $roleLabel Nomination Records';
    }

    int replacementCount = 0;
    int readingCount = 0;
    int reportsReceivedCount = 0;
    int readyForDispatchCount = 0;
    int awaitingCoiCount = 0;
    int awaitingAcceptanceCount = 0;
    int notReleasedCount = 0;

    for (final m in members) {
      if (m.appointmentStatus == NomineeAppointmentStatus.declined ||
          m.coiStatus == NomineeCoiStatus.conflictIdentified) {
        replacementCount++;
      } else if (m.isReportReceived) {
        reportsReceivedCount++;
      } else if (m.isDispatched) {
        readingCount++;
      } else if (m.isClearedForDispatch) {
        readyForDispatchCount++;
      } else if (m.isAppointmentAccepted && !m.isCoiClear) {
        awaitingCoiCount++;
      } else if (m.appointmentStatus == NomineeAppointmentStatus.released) {
        awaitingAcceptanceCount++;
      } else {
        notReleasedCount++;
      }
    }

    if (replacementCount > 0) {
      return '$roleLabel REPLACEMENT REQUIRED ($replacementCount member${replacementCount > 1 ? "s" : ""})';
    }

    final sched = c.sessionScheduling ?? handoff.sessionScheduling;
    final isChairReady = panelTracking?.isChairpersonReady == true && (sched?.chairpersonConfirmed == true);
    final isLogisticsReady = (handoff.sessionLogistics?.isReady == true) || (sched?.isLogisticsReady == true);

    // If all reports received
    if (reportsReceivedCount == members.length) {
      if (sched == null || !sched.isSessionDateEstablished) {
        return 'Establish $roleLabel Session Date & Time';
      }
      if (!isChairReady) {
        return 'Confirm Independent Chairperson (TASK-05)';
      }
      if (!isLogisticsReady) {
        return 'Complete Session Logistics & Notice (TASK-06)';
      }
      return 'All Operational Tasks Complete — Ready for Session';
    }

    // Lane 1: Assessor Appointments & Dispatches
    if (notReleasedCount > 0) {
      return 'Release $roleLabel Appointment Packages ($notReleasedCount pending)';
    }
    if (awaitingAcceptanceCount > 0) {
      return 'Awaiting $roleLabel Acceptance ($awaitingAcceptanceCount pending)';
    }
    if (awaitingCoiCount > 0) {
      return 'Awaiting $roleLabel COI Declaration ($awaitingCoiCount pending)';
    }
    if (readyForDispatchCount > 0) {
      return 'Dispatch Documents & Start 1-Month Reading Clock ($readyForDispatchCount ready)';
    }

    // Mixed panel operations summary
    final List<String> parts = [];
    if (reportsReceivedCount > 0) {
      parts.add('$reportsReceivedCount Report${reportsReceivedCount > 1 ? "s" : ""} Received');
    }
    if (readingCount > 0) {
      parts.add('$readingCount $roleLabel${readingCount > 1 ? "s" : ""} Reading');
    }
    if (readyForDispatchCount > 0) {
      parts.add('$readyForDispatchCount Ready for Dispatch');
    }

    if (parts.isNotEmpty) {
      return 'Panel Operations — ${parts.join("; ")}';
    }

    return 'Progress Panel Operations';
  }

  /// Synchronize operational parent tasks (TASK-01 through TASK-06) based on underlying operational state.
  void syncOperationalTasks(String caseId) {
    _syncOperationalTasks(caseId);
    notifyListeners();
  }

  void _syncOperationalTasks(String caseId) {
    final idx = _cases.indexWhere((x) => x.id == caseId);
    if (idx == -1) return;

    final c = _cases[idx];
    final handoff = c.operationalHandoff;
    if (handoff == null) return;

    final schedState = c.sessionScheduling ?? handoff.sessionScheduling;
    final panelTracking = c.effectivePanelTracking;

    final isPgr12 = c.applicationType.toUpperCase().contains('PGR12') ||
        c.applicationType.toUpperCase().contains('PROPOSAL') ||
        c.applicationType.toUpperCase().contains('VIVA') ||
        c.applicationType.toUpperCase().contains('ASSESSOR') ||
        c.applicationType.toUpperCase().contains('EXAMINER');

    final bool t01Complete;
    final bool t02Complete;
    final bool t03Complete;
    final bool t04Complete;
    final bool t05Complete;
    final bool t06Complete;

    if (isPgr12) {
      // Revised PGR12-1 / PGR12-2 Parallel Dependency Workflow:
      // T01: Verify Nominees & Issue Appointments
      t01Complete = panelTracking.members.isNotEmpty &&
          panelTracking.members.every((m) =>
              m.appointmentStatus != NomineeAppointmentStatus.notReady &&
              m.appointmentStatus != NomineeAppointmentStatus.readyToRelease);
      // T02: Acceptance & COI Clearance
      t02Complete = panelTracking.members.isNotEmpty &&
          panelTracking.areAllAcceptancesComplete &&
          panelTracking.areAllCoiClear;
      // T03: Dispatch & Start Reading Period
      t03Complete = panelTracking.members.isNotEmpty && panelTracking.areAllDispatchesComplete;
      // T04: Receive Reports (Reading Period)
      t04Complete = panelTracking.members.isNotEmpty && panelTracking.areAllReportsReceived;
      // T05: Tentative Date & Independent Chairperson
      t05Complete = schedState != null &&
          schedState.isSessionDateEstablished &&
          panelTracking.isChairpersonReady &&
          (schedState.chairpersonConfirmed == true);
      // T06: Availability Confirmation & Session Logistics
      t06Complete = (handoff.sessionLogistics?.isReady == true || schedState?.isLogisticsReady == true) &&
          (schedState?.memberAvailabilities.isNotEmpty == true &&
              schedState!.memberAvailabilities.every((m) => m.isConfirmed));
    } else {
      t01Complete = schedState != null && schedState.isSessionDateEstablished && !schedState.hasHardConflicts;
      t02Complete = panelTracking.areAllAcceptancesComplete && panelTracking.areAllCoiClear;
      t03Complete = panelTracking.areAllDispatchesComplete;
      t04Complete = panelTracking.areAllReportsReceived;
      t05Complete = panelTracking.isChairpersonReady && (schedState?.chairpersonConfirmed == true);
      t06Complete = (handoff.sessionLogistics?.isReady == true) || (schedState?.isLogisticsReady == true);
    }

    final updatedTasks = handoff.tasks.map((t) {
      if (t.id.endsWith('-01')) {
        return t.copyWith(
          isCompleted: t01Complete,
          completedAt: t01Complete ? (t.completedAt ?? '25 Sep 2026') : null,
        );
      } else if (t.id.endsWith('-02')) {
        return t.copyWith(
          isCompleted: t02Complete,
          completedAt: t02Complete ? (t.completedAt ?? '25 Sep 2026') : null,
        );
      } else if (t.id.endsWith('-03')) {
        return t.copyWith(
          isCompleted: t03Complete,
          completedAt: t03Complete ? (t.completedAt ?? '25 Sep 2026') : null,
        );
      } else if (t.id.endsWith('-04')) {
        return t.copyWith(
          isCompleted: t04Complete,
          completedAt: t04Complete ? (t.completedAt ?? '25 Sep 2026') : null,
        );
      } else if (t.id.endsWith('-05')) {
        return t.copyWith(
          isCompleted: t05Complete,
          completedAt: t05Complete ? (t.completedAt ?? '25 Sep 2026') : null,
        );
      } else if (t.id.endsWith('-06')) {
        return t.copyWith(
          isCompleted: t06Complete,
          completedAt: t06Complete ? (t.completedAt ?? '25 Sep 2026') : null,
        );
      }
      return t;
    }).toList();

    final dynamicNextAction = deriveDynamicNextAction(c);

    final updatedHandoff = handoff.copyWith(
      panelTracking: panelTracking,
      tasks: updatedTasks,
      nextRequiredAction: dynamicNextAction,
      executionStatus: (t01Complete && t02Complete && t03Complete && t04Complete && t05Complete && t06Complete)
          ? 'Final Session Ready'
          : 'In Execution',
    );

    _cases[idx] = c.copyWith(
      operationalHandoff: updatedHandoff,
      panelTracking: panelTracking,
    );

    // Sync granular, dependency-aware execution tasks into MockWorkloadRepository
    if (isPgr12) {
      final isPgr1 = c.applicationType.contains('PGR12-1') || c.applicationType.toLowerCase().contains('proposal');
      final roleLabel = isPgr1 ? 'Assessor' : 'Examiner';
      final docTerminology = isPgr1 ? 'Proposal Documents' : 'Thesis Documents';
      final primary = c.currentOwner.isNotEmpty ? c.currentOwner : 'Operational Lead';
      final backup = c.backupOwner.isNotEmpty ? c.backupOwner : 'Assistant Registrar';

      final syncedTasks = <TeamTask>[];

      // TASK-01 Session Date
      syncedTasks.add(
        TeamTask(
          id: 'TASK-${c.id}-T01',
          title: 'Establish & Confirm Session Date — ${c.candidateName}',
          category: 'Scheduling',
          caseReference: '${c.orbitCaseRef} · ${c.candidateName} (${c.candidateId})',
          primaryOwner: primary,
          backupOwner: backup,
          priority: TaskPriority.high,
          dueDate: schedState?.scheduledDate ?? 'Tentative',
          estimatedEffortHours: 1.5,
          status: t01Complete ? TaskStatus.completed : TaskStatus.assigned,
          isExecutionTask: true,
          candidateId: c.candidateId,
          governanceCaseId: c.id,
          operationalHandoffId: handoff.id,
          applicationType: c.applicationType,
          completedAt: t01Complete ? (schedState?.scheduledDate ?? '2026-09-12') : null,
        ),
      );

      // Per-member granular tasks
      for (final m in panelTracking.members) {
          final isDeclined = m.appointmentStatus == NomineeAppointmentStatus.declined;
          final isConflict = m.coiStatus == NomineeCoiStatus.conflictIdentified;
          final isApptDone = m.isAppointmentAccepted;
          final isCoiDone = m.isCoiClear;
          final isDispatchDone = m.isDispatched;
          final isReportDone = m.isReportReceived;

          if (isDeclined || isConflict) {
            syncedTasks.add(
              TeamTask(
                id: 'TASK-${c.id}-REPLACE-${m.nomineeId}',
                title: 'Arrange Replacement for ${m.displayName} (${m.role})',
                category: 'Governance Exceptions',
                caseReference: '${c.orbitCaseRef} · ${c.candidateName}',
                primaryOwner: primary,
                backupOwner: backup,
                priority: TaskPriority.critical,
                dueDate: 'Immediate',
                estimatedEffortHours: 2.0,
                status: TaskStatus.assigned,
                isExecutionTask: true,
                candidateId: c.candidateId,
                governanceCaseId: c.id,
                operationalHandoffId: handoff.id,
                applicationType: c.applicationType,
              ),
            );
          } else {
            // Member Appt & COI task
            syncedTasks.add(
              TeamTask(
                id: 'TASK-${c.id}-APPT-${m.nomineeId}',
                title: 'Process $roleLabel Appointment & COI — ${m.displayName}',
                category: 'Panel Operations',
                caseReference: '${c.orbitCaseRef} · ${c.candidateName}',
                primaryOwner: primary,
                backupOwner: backup,
                priority: TaskPriority.high,
                dueDate: schedState?.scheduledDate ?? 'Pending',
                estimatedEffortHours: 1.0,
                status: (isApptDone && isCoiDone)
                    ? TaskStatus.completed
                    : (t01Complete ? TaskStatus.assigned : TaskStatus.awaitingExternal),
                dependsOnTaskIds: ['TASK-${c.id}-T01'],
                isExecutionTask: true,
                candidateId: c.candidateId,
                governanceCaseId: c.id,
                operationalHandoffId: handoff.id,
                applicationType: c.applicationType,
                completedAt: (isApptDone && isCoiDone) ? (m.coiDeclaredAt ?? '2026-09-12') : null,
              ),
            );

            // Member Dispatch task
            syncedTasks.add(
              TeamTask(
                id: 'TASK-${c.id}-DISPATCH-${m.nomineeId}',
                title: 'Dispatch $docTerminology — ${m.displayName}',
                category: 'Document Dispatch',
                caseReference: '${c.orbitCaseRef} · ${c.candidateName}',
                primaryOwner: backup,
                backupOwner: primary,
                priority: TaskPriority.high,
                dueDate: m.actualDispatchDate ?? 'Pending COI',
                estimatedEffortHours: 1.0,
                status: isDispatchDone
                    ? TaskStatus.completed
                    : ((isApptDone && isCoiDone) ? TaskStatus.assigned : TaskStatus.awaitingExternal),
                dependsOnTaskIds: ['TASK-${c.id}-APPT-${m.nomineeId}'],
                isExecutionTask: true,
                candidateId: c.candidateId,
                governanceCaseId: c.id,
                operationalHandoffId: handoff.id,
                applicationType: c.applicationType,
                completedAt: isDispatchDone ? (m.actualDispatchDate ?? '2026-09-12') : null,
              ),
            );

            final int readingMonths = Pgr12ReadingPeriodRule.getReadingPeriodMonths(c.applicationType);
            final String defaultDue = '$readingMonths Month${readingMonths > 1 ? "s" : ""} from Dispatch';
            final String reportPrefix = c.applicationType.contains('PGR12-2') ? 'Track Thesis Examination Report' : 'Track Assessment Report';
            final String reportTitle = '$reportPrefix — ${m.displayName}';

            // Member Report Tracking task
            syncedTasks.add(
              TeamTask(
                id: 'TASK-${c.id}-REPORT-${m.nomineeId}',
                title: reportTitle,
                category: 'Report Tracking',
                caseReference: '${c.orbitCaseRef} · ${c.candidateName}',
                primaryOwner: primary,
                backupOwner: backup,
                priority: TaskPriority.high,
                dueDate: m.readingDueDate ?? defaultDue,
                estimatedEffortHours: 1.5,
                status: isReportDone
                    ? TaskStatus.completed
                    : (isDispatchDone ? TaskStatus.inProgress : TaskStatus.awaitingExternal),
                dependsOnTaskIds: ['TASK-${c.id}-DISPATCH-${m.nomineeId}'],
                isExecutionTask: true,
                candidateId: c.candidateId,
                governanceCaseId: c.id,
                operationalHandoffId: handoff.id,
                applicationType: c.applicationType,
                completedAt: isReportDone ? (m.reportReceivedAt ?? '2026-09-12') : null,
              ),
            );
          }
        }

      // Chairperson Confirmation task
      syncedTasks.add(
        TeamTask(
          id: 'TASK-${c.id}-T05',
          title: 'Confirm Independent Chairperson — ${c.candidateName}',
          category: 'Governance',
          caseReference: '${c.orbitCaseRef} · ${c.candidateName}',
          primaryOwner: primary,
          backupOwner: backup,
          priority: TaskPriority.medium,
          dueDate: schedState?.scheduledDate ?? 'Pending',
          estimatedEffortHours: 1.0,
          status: t05Complete
              ? TaskStatus.completed
              : (t01Complete ? TaskStatus.assigned : TaskStatus.awaitingExternal),
          dependsOnTaskIds: ['TASK-${c.id}-T01'],
          isExecutionTask: true,
          candidateId: c.candidateId,
          governanceCaseId: c.id,
          operationalHandoffId: handoff.id,
          applicationType: c.applicationType,
          completedAt: t05Complete ? '2026-09-12' : null,
        ),
      );

      // Session Logistics task
      syncedTasks.add(
        TeamTask(
          id: 'TASK-${c.id}-T06',
          title: 'Configure Session Logistics & Notice — ${c.candidateName}',
          category: 'Logistics',
          caseReference: '${c.orbitCaseRef} · ${c.candidateName}',
          primaryOwner: backup,
          backupOwner: primary,
          priority: TaskPriority.medium,
          dueDate: schedState?.scheduledDate ?? 'Pending',
          estimatedEffortHours: 1.0,
          status: t06Complete
              ? TaskStatus.completed
              : (t05Complete ? TaskStatus.assigned : TaskStatus.awaitingExternal),
          dependsOnTaskIds: ['TASK-${c.id}-T05'],
          isExecutionTask: true,
          candidateId: c.candidateId,
          governanceCaseId: c.id,
          operationalHandoffId: handoff.id,
          applicationType: c.applicationType,
          completedAt: t06Complete ? '2026-09-12' : null,
        ),
      );

      MockWorkloadRepository.addExecutionTasks(syncedTasks);
    }
  }
}


