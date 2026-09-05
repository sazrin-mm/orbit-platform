import 'package:flutter/material.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../workload/data/mock_workload_repository.dart';
import '../../workload/models/workload_data.dart';
import '../data/mock_governance_repository.dart';
import '../models/governance_models.dart';
import '../models/master_committee_paper.dart';

/// ViewModel managing state, lifecycle transitions, and automatic paper compilation for ORB-UI-M03.
class GovernanceViewModel extends ChangeNotifier {
  GovernanceViewModel({MockGovernanceRepository? repository})
      : _repository = repository ?? MockGovernanceRepository() {
    _loadInitialData();
    MockGovernanceRepository.addStateListener(_onRepositoryStateChanged);
  }

  final MockGovernanceRepository _repository;

  void _onRepositoryStateChanged() {
    _cases = _repository.getCases();
    _cycles = _repository.getCycles();
    _masterPapers.removeWhere((key, value) => !value.isLocked);
    notifyListeners();
  }

  @override
  void dispose() {
    MockGovernanceRepository.removeStateListener(_onRepositoryStateChanged);
    super.dispose();
  }

  int _selectedTabIndex = 0;
  String _selectedCycleId = 'pgc_09_2026';
  GovernanceStage? _selectedStageFilter;
  String _searchQuery = '';
  String _facultyFilter = 'All';
  String _applicationTypeFilter = 'All';
  String? _selectedCaseId;
  String? _selectedFaculty;
  bool _isDraftSaved = true;
  String _lastSavedStatus = 'All changes saved';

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
  bool get isDraftSaved => _isDraftSaved;
  String get lastSavedStatus => _lastSavedStatus;

  void selectFaculty(String? faculty) {
    _selectedFaculty = faculty;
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

  // Exact 7 Stage Counts for 16 Prototype Cases
  int get countReadyForPgc => _cases.where((c) => c.stage == GovernanceStage.readyForPgc).length;
  int get countPgcScheduled => _cases.where((c) => c.stage == GovernanceStage.pgcScheduled).length;
  int get countPgcDecisionPending => _cases.where((c) => c.stage == GovernanceStage.pgcDecisionPending).length;
  int get countReadyForMjpau => _cases.where((c) => c.stage == GovernanceStage.readyForMjpau).length;
  int get countMjpauScheduled => _cases.where((c) => c.stage == GovernanceStage.mjpauScheduled).length;
  int get countMjpauDecisionPending => _cases.where((c) => c.stage == GovernanceStage.mjpauDecisionPending).length;
  int get countMjpauApproved => _cases.where((c) => c.stage == GovernanceStage.mjpauApprovedAwaitingExecution).length;
  int get totalCasesCount => _cases.length;

  // Live PGC Deliberation Progress & Gate Getters (ORB-UI-M03 Revision 04B-R2)
  int get pgcTotalScheduledCases => currentPgcCycleCases.length;
  int get pgcDisposedCasesCount => currentPgcCycleCases.where((c) => c.pgcOutcome != PgcDeliberationOutcome.pending).length;
  int get pgcPendingCasesCount => currentPgcCycleCases.where((c) => c.pgcOutcome == PgcDeliberationOutcome.pending).length;
  double get pgcDeliberationProgressRatio => pgcTotalScheduledCases == 0 ? 0.0 : pgcDisposedCasesCount / pgcTotalScheduledCases;
  bool get isPgcDeliberationClosed =>
      _masterPapers.containsKey('pgc_PGC Cycle 09/2026') &&
      _masterPapers['pgc_PGC Cycle 09/2026']!.isLocked;
  bool get isPgcClosurePermitted => pgcPendingCasesCount == 0 && pgcTotalScheduledCases > 0;
  bool get hasGeneratedMjpauDraft => _masterPapers.containsKey('mjpau_MJPAU Cycle 04/2026') || isPgcDeliberationClosed;

  bool isMjpauDecided({String? cycleCode}) {
    final code = cycleCode ?? 'MJPAU Cycle 04/2026';
    final paperKey = 'mjpau_$code';
    if (_masterPapers.containsKey(paperKey)) {
      return _masterPapers[paperKey]!.status == 'Keputusan MJPAU Direkodkan';
    }
    return false;
  }

  bool isMjpauSubmitted({String? cycleCode}) {
    final code = cycleCode ?? 'MJPAU Cycle 04/2026';
    final paperKey = 'mjpau_$code';
    if (_masterPapers.containsKey(paperKey)) {
      final status = _masterPapers[paperKey]!.status;
      return status == 'Submitted to Secretariat' || status == 'Keputusan MJPAU Direkodkan';
    }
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
    _cases.where((c) => c.stage == GovernanceStage.readyForPgc).toList(),
  );

  List<GovernanceCase> get currentPgcCycleCases {
    final list = _filterList(
      _cases.where((c) => (c.assignedCycleCode == 'PGC Cycle 09/2026' || c.id.startsWith('GOV-PGC-')) && !c.isCircularResolution).toList(),
    );
    list.sort((a, b) => (a.agendaSequence ?? 0).compareTo(b.agendaSequence ?? 0));
    return list;
  }

  List<GovernanceCase> get currentCircularCases {
    final list = _filterList(
      _cases.where((c) => c.isCircularResolution).toList(),
    );
    list.sort((a, b) => (a.agendaSequence ?? 0).compareTo(b.agendaSequence ?? 0));
    return list;
  }

  List<GovernanceCase> get allPgcAgendaCases {
    final list = _filterList(
      _cases.where((c) => c.assignedCycleCode == 'PGC Cycle 09/2026' || c.id.startsWith('GOV-PGC-') || c.isCircularResolution).toList(),
    );
    list.sort((a, b) => (a.agendaSequence ?? 0).compareTo(b.agendaSequence ?? 0));
    return list;
  }

  List<GovernanceCase> get readyForMjpauCases => _filterList(
    _cases.where((c) => c.stage == GovernanceStage.readyForMjpau).toList(),
  );

  static const Set<String> _authoritativeMjpau04SnapshotCaseIds = {
    'GOV-PGC-001',
    'GOV-PGC-002',
    'GOV-PGC-003',
    'GOV-PGC-004',
    'GOV-PGC-005',
    'GOV-PGC-006',
    'GOV-PGC-007',
  };

  List<GovernanceCase> get currentMjpauCycleCases {
    final activeCode = activeCycle?.committee == CommitteeType.mjpau
        ? activeCycle!.cycleCode
        : 'MJPAU Cycle 04/2026';

    if (activeCode == 'MJPAU Cycle 04/2026') {
      final list = _filterList(
        _cases.where((c) {
          if (c.assignedCycleCode == 'MJPAU Cycle 04/2026') {
            return true;
          }
          if (c.id.startsWith('GOV-PGC-') || c.assignedCycleCode == 'PGC Cycle 09/2026') {
            if (isPgcDeliberationClosed) {
              return c.isReadyForMjpau;
            }
            return _authoritativeMjpau04SnapshotCaseIds.contains(c.id);
          }
          return false;
        }).toList(),
      );
      list.sort((a, b) => (a.agendaSequence ?? 0).compareTo(b.agendaSequence ?? 0));
      return list;
    }

    final list = _filterList(
      _cases.where((c) =>
          c.assignedCycleCode == activeCode ||
          (c.proposedCycleCode == activeCode && c.stage == GovernanceStage.mjpauScheduled)).toList(),
    );
    list.sort((a, b) => (a.agendaSequence ?? 0).compareTo(b.agendaSequence ?? 0));
    return list;
  }

  List<GovernanceCase> get decisionsAndHandoffsCases => _filterList(
    _cases.where((c) => c.operationalHandoff != null || c.stage == GovernanceStage.mjpauApprovedAwaitingExecution).toList(),
  );

  List<GovernanceCase> get activeFilteredCases {
    List<GovernanceCase> baseList = _cases;
    if (_selectedStageFilter != null) {
      baseList = baseList.where((c) => c.stage == _selectedStageFilter).toList();
    }
    return _filterList(baseList);
  }

  void _loadInitialData() {
    _cycles = List<CommitteeCycle>.from(_repository.getCycles());
    _cases = List<GovernanceCase>.from(_repository.getCases());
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

  // Action: Add cases from Ready for PGC into Current PGC Cycle
  void addCasesToPgcCycle(List<String> caseIds, String cycleCode) {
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

  // Action: Add cases from Ready for MJPAU into Current MJPAU Cycle
  void addCasesToMjpauCycle(List<String> caseIds, String cycleCode) {
    final updatedList = <GovernanceCase>[];
    int nextSeq = currentMjpauCycleCases.length + 1;

    for (final c in _cases) {
      if (caseIds.contains(c.id)) {
        final updatedCase = c.copyWith(
          stage: GovernanceStage.mjpauScheduled,
          assignedCycleCode: cycleCode,
          agendaSequence: nextSeq++,
          readiness: 'Agenda Ready (${c.paper.version})',
          paper: c.paper.copyWith(
            status: 'Ready for Finalisation',
            paperTitle: 'Kertas Bil. ${nextSeq - 1}/04/2026: ${c.paper.paperTitle}',
          ),
        );
        updatedList.add(updatedCase);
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

    _cases = updatedList;
    _syncCycleCaseCount(cycleCode);
    notifyListeners();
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
    final bool isAmendment = outcome == PgcDeliberationOutcome.diperakukanDenganPindaan;
    final String mjpauStatus = outcome == PgcDeliberationOutcome.diperakukan
        ? 'Ready for Submission to MJPAU'
        : (isAmendment ? 'Pending Amendment Verification' : 'Not Routed to MJPAU');

    recordDecision(
      caseId: caseId,
      committee: CommitteeType.pgc,
      cycleCode: 'PGC Cycle 09/2026',
      decisionOutcome: outcome.label,
      decisionNotes: deliberationNotes,
      conditions: amendments,
      recordedBy: recordedBy,
      routeToMjpau: outcome.isApproved,
    );
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        return c.copyWith(
          stage: outcome.isApproved
              ? GovernanceStage.readyForMjpau
              : (outcome == PgcDeliberationOutcome.ditangguhkan
                  ? GovernanceStage.pgcScheduled
                  : GovernanceStage.readyForPgc),
          pgcDecisionStatus: outcome.label,
          pgcDeliberationAmendments: amendments,
          pgcDecisionMethod: decisionMethod,
          isAmendmentVerified: outcome == PgcDeliberationOutcome.diperakukan,
          mjpauSubmissionStatus: mjpauStatus,
          readiness: outcome == PgcDeliberationOutcome.diperakukan
              ? 'PGC Endorsed (Ready for MJPAU)'
              : (isAmendment
                  ? 'PGC Endorsed (Pending Amendment)'
                  : 'PGC Decision: ${outcome.label}'),
          paper: c.paper.copyWith(
            status: outcome.label,
            isLocked: true,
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
          isAmendmentVerified: true,
          amendmentVerifiedBy: verifiedBy,
          amendmentVerifiedTimestamp: '28 Sep 2026, 05:40 PM',
          mjpauSubmissionStatus: 'Ready for Submission to MJPAU',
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

  /// PGC Deliberation Action: Select / endorse an external assessor nominee from the proposal pool
  void selectPgcAssessorRecommendation({
    required String caseId,
    required String assessorName,
    required String recordedBy,
  }) {
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final currentPool = c.paper.assessorProposalPool.isNotEmpty
            ? c.paper.assessorProposalPool
            : c.paper.examinerNominees.where((e) => e.isExternal).toList();

        final updatedPool = currentPool.map((nominee) {
          final isSelected = nominee.name == assessorName;
          return nominee.copyWith(
            nominationStatus: isSelected ? 'DIPERAKUKAN PGC' : 'DICADANGKAN OLEH PENYELIA',
          );
        }).toList();

        final selectedNominee = updatedPool.firstWhere(
          (n) => n.nominationStatus == 'DIPERAKUKAN PGC',
          orElse: () => updatedPool.first,
        );

        // Keep internal assessors and replace external nominee with selected nominee
        final internalNominees = c.paper.examinerNominees.where((e) => !e.isExternal).toList();
        final updatedNominees = [selectedNominee, ...internalNominees];

        _addTimelineEvent(
          caseId: caseId,
          title: 'Perakuan Penilai Luar PGC',
          description: 'PGC memperakukan ${selectedNominee.name} (${selectedNominee.institution}) dari senarai calon penilai luar cadangan penyelia.',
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
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final cr = c.circularResolution;
        if (cr == null) return c;

        // Check if member is recused
        final existingVote = cr.votes.where((v) => v.memberId == memberId).firstOrNull;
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
              memberId: memberId,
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
          if (v.memberId == memberId) {
            return v.copyWith(
              voteOption: voteOption,
              comment: comment,
              timestamp: nowStr,
            );
          }
          return v;
        }).toList();

        // If member was not in vote list yet, append
        if (!updatedVotes.any((v) => v.memberId == memberId)) {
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
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        final updatedPaper = c.paper.copyWith(
          publicationState: 'Published for PGC Pre-Read',
        );

        _addTimelineEvent(
          caseId: caseId,
          title: 'Published for PGC Pre-Read',
          description: 'Paper published to committee members for pre-read in view-only mode by $publishedBy.',
          actor: publishedBy,
          eventType: 'pre_read_published',
          badgeVariant: OrbitBadgeVariant.info,
        );

        return c.copyWith(paper: updatedPaper);
      }
      return c;
    }).toList();

    MockGovernanceRepository.persistCasesAndCycles(_cases, _cycles);
    notifyListeners();
  }

  /// Generate downstream MJPAU paper draft containing strictly eligible cases from closed PGC session
  Map<String, dynamic> generateMjpauPaper({
    String pgcCycleCode = 'PGC Cycle 09/2026',
    String mjpauCycleCode = 'MJPAU Cycle 04/2026',
  }) {
    final pgcPaper = getMasterPaper(CommitteeType.pgc, cycleCode: pgcCycleCode);
    if (!pgcPaper.isLocked) {
      return {
        'success': false,
        'blocked': true,
        'error': 'pgc_deliberation_not_closed',
      };
    }

    final readyCases = currentPgcCycleCases.where((c) => c.isReadyForMjpau).toList();
    final mjpauKey = 'mjpau_$mjpauCycleCode';
    _masterPapers[mjpauKey] = MasterCommitteePaper.compile(
      committee: CommitteeType.mjpau,
      cycleCode: mjpauCycleCode,
      sourceCases: readyCases,
      version: 'V01',
      facultyName: 'Faculty of Education (FoE)',
      presentMembers: facultyPgcMembers.where((m) => m.isPresent && !m.isSecretariat).toList(),
      absentMembers: facultyPgcMembers.where((m) => !m.isPresent && !m.isSecretariat).toList(),
      secretariatMembers: facultyPgcMembers.where((m) => m.isSecretariat).toList(),
    );

    _cycles = _cycles.map((c) {
      if (c.cycleCode == mjpauCycleCode) {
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
      caseId: 'MJPAU-GENERATE-$mjpauCycleCode',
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
      'mjpauCycleCode': mjpauCycleCode,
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
    _masterPapers[pgcKey] = existingPgc.copyWith(
      isLocked: true,
      status: 'Finalised',
      finalisedDate: '28 Sep 2026, 05:30 PM',
      finalisedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
    );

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
    generateMjpauPaper(pgcCycleCode: cycleCode, mjpauCycleCode: 'MJPAU Cycle 04/2026');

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
    _masterPapers[pgcKey] = existingPgc.copyWith(
      isLocked: false,
      status: 'Active Deliberation',
    );

    // Remove generated MJPAU draft so unclosed session does not leak downstream
    _masterPapers.remove('mjpau_MJPAU Cycle 04/2026');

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
      routeToMjpau: true,
    );
    _cases = _cases.map((c) {
      if (c.id == caseId) {
        return c.copyWith(
          pgcDecisionStatus: outcome,
          mjpauSubmissionStatus: 'Ready for Submission to MJPAU',
        );
      }
      return c;
    }).toList();
    notifyListeners();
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
    final isApproved = outcomeLower.contains('approved') ||
        outcomeLower.contains('lulus') ||
        outcomeLower.contains('diperakukan') ||
        outcomeLower.contains('peraku');

    _cases = _cases.map((c) {
      if (c.id == caseId) {
        GovernanceStage nextStage;
        OperationalHandoff? handoff;
        PgcDecisionSnapshot? pgcSnap = c.pgcDecisionSnapshot;
        PgcDecisionSnapshot? mjpauSnap = c.mjpauDecisionSnapshot;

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

          if (isApproved && routeToMjpau) {
            nextStage = GovernanceStage.readyForMjpau;
          } else if (isApproved && !routeToMjpau) {
            nextStage = GovernanceStage.mjpauApprovedAwaitingExecution;
            handoff = _createHandoffPackage(c, cycleCode, null, decisionOutcome);
          } else {
            nextStage = GovernanceStage.readyForPgc; // Returned for revision
          }
        } else {
          // MJPAU decision
          mjpauSnap = PgcDecisionSnapshot(
            cycleCode: cycleCode,
            decision: decisionOutcome,
            decisionNotes: decisionNotes,
            conditions: conditions,
            decisionDate: '15 Oct 2026',
            recordedBy: recordedBy,
            verifiedBy: verifier,
            snapshotTimestamp: DateTime.now().toIso8601String(),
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

        return c.copyWith(
          stage: nextStage,
          pgcDecisionStatus: isApproved ? 'PGC Endorsed' : 'PGC $decisionOutcome',
          mjpauSubmissionStatus: committee == CommitteeType.pgc ? 'Ready for Submission to MJPAU' : c.mjpauSubmissionStatus,
          pgcDecisionSnapshot: pgcSnap,
          mjpauDecisionSnapshot: mjpauSnap,
          operationalHandoff: handoff,
          readiness: isApproved ? 'PGC Endorsed (Ready for MJPAU)' : 'Decision Recorded ($decisionOutcome)',
        );
      }
      return c;
    }).toList();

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

  /// Record official MJPAU decision from official meeting minutes received by OUMGC (DEC-403)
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
    final isApproved = officialDecision.toLowerCase().contains('lulus') ||
        officialDecision.toLowerCase().contains('approved') ||
        officialDecision.toLowerCase().contains('peraku');

    final minutesRecord = MjpauMinutesRecord(
      mjpauCycle: cycleCode,
      mjpauMeetingDate: meetingDate,
      minutesReference: minutesReference,
      dateReceived: dateReceived,
      decisionOutcome: officialDecision,
      minutesExcerpt: remarksConditions ?? 'Minit Mesyuarat $cycleCode mencatatkan keputusan $officialDecision bagi calon ini.',
      remarksConditions: remarksConditions,
      sourceMinutesLink: sourceMinutesLink ?? 'https://orbit.oum.edu.my/minutes/mjpau_04_2026.pdf',
      recordedBy: recordedBy,
      recordedTimestamp: DateTime.now().toIso8601String(),
      verifiedBy: verifiedBy,
    );

    final mjpauSnap = PgcDecisionSnapshot(
      cycleCode: cycleCode,
      decision: officialDecision,
      decisionNotes: remarksConditions ?? 'Minit rasmi MJPAU mencatatkan keputusan $officialDecision (Ruj: $minutesReference).',
      conditions: remarksConditions,
      decisionDate: meetingDate,
      recordedBy: recordedBy,
      verifiedBy: verifiedBy ?? 'Prof. Dato’ Dr. Mansor Fadzil (Chair)',
      snapshotTimestamp: DateTime.now().toIso8601String(),
    );

    _cases = _cases.map((c) {
      if (c.id == caseId) {
        GovernanceStage nextStage;
        OperationalHandoff? handoff;

        if (isApproved) {
          nextStage = GovernanceStage.mjpauApprovedAwaitingExecution;
          final isConditional = officialDecision.toLowerCase().contains('syarat') || officialDecision.toLowerCase().contains('conditional');
          handoff = isConditional
              ? _createConditionalHandoffPackage(c, c.assignedCycleCode ?? 'PGC Cycle 09/2026', cycleCode, officialDecision, remarksConditions ?? '')
              : _createHandoffPackage(c, c.assignedCycleCode ?? 'PGC Cycle 09/2026', cycleCode, officialDecision);
        } else if (officialDecision.toLowerCase().contains('tangguh') || officialDecision.toLowerCase().contains('defer')) {
          nextStage = GovernanceStage.readyForMjpau;
          handoff = null;
        } else {
          nextStage = GovernanceStage.readyForMjpau;
          handoff = null;
        }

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
          recordedBy: recordedBy,
          verifiedBy: verifiedBy ?? 'Prof. Dato’ Dr. Mansor Fadzil (Chair)',
          effectiveStatus: isApproved ? 'Approved by MJPAU — Routed to Operational Handoff' : 'Not Approved / Deferred by MJPAU',
          nextStage: nextStage,
        );
        _decisionRecords.insert(0, decRecord);

        _addTimelineEvent(
          caseId: caseId,
          title: 'MJPAU Minutes Recorded: $officialDecision',
          description: 'Official Decision: $officialDecision • Minit Ref: $minutesReference • Received: $dateReceived • Recorded by $recordedBy',
          actor: '$recordedBy / Verified by ${verifiedBy ?? "Chair"}',
          eventType: 'mjpau_minutes_decision',
          badgeVariant: isApproved ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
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
          mjpauDecisionSnapshot: mjpauSnap,
          mjpauMinutesRecord: minutesRecord,
          mjpauSubmissionStatus: officialDecision,
          operationalHandoff: handoff,
          readiness: isApproved ? 'MJPAU Approved — Handoff Ready' : 'MJPAU Recorded ($officialDecision)',
        );
      }
      return c;
    }).toList();

    MockGovernanceRepository.persistCases(_cases);
    _lastSavedStatus = 'MJPAU minutes decision ($officialDecision) recorded for case $caseId';
    notifyListeners();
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

        if (isApproved) {
          nextStage = GovernanceStage.mjpauApprovedAwaitingExecution;
          readinessText = 'MJPAU Approved — Handoff Ready';
          handoff = _createHandoffPackage(c, 'PGC Cycle 09/2026', header.mjpauCycle, outcome);
        } else if (isConditional) {
          nextStage = GovernanceStage.mjpauApprovedAwaitingExecution;
          readinessText = 'MJPAU Approved with Conditions: $remarks';
          handoff = _createConditionalHandoffPackage(c, 'PGC Cycle 09/2026', header.mjpauCycle, outcome, remarks);
        } else if (isDeferred) {
          nextStage = GovernanceStage.readyForMjpau;
          readinessText = 'MJPAU Ditangguhkan (Deferred) — $remarks';
          handoff = null; // No execution handoff for deferred
        } else {
          nextStage = GovernanceStage.readyForMjpau;
          readinessText = 'MJPAU Tidak Diluluskan (Rejected) — $remarks';
          handoff = null; // No execution handoff for rejected
        }

        final mjpauSnap = PgcDecisionSnapshot(
          cycleCode: header.mjpauCycle,
          decision: outcome,
          decisionNotes: remarks.isNotEmpty ? remarks : 'Official MJPAU decision recorded as $outcome.',
          conditions: remarks.isNotEmpty ? remarks : null,
          decisionDate: header.meetingDate,
          recordedBy: header.recordedBy,
          verifiedBy: header.verifiedBy,
          snapshotTimestamp: DateTime.now().toIso8601String(),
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

        return c.copyWith(
          stage: nextStage,
          mjpauDecisionSnapshot: mjpauSnap,
          mjpauMinutesRecord: minutesRecord,
          mjpauSubmissionStatus: outcome,
          operationalHandoff: handoff,
          readiness: readinessText,
        );
      }
      return c;
    }).toList();

    // Update MJPAU cycle status in cycles list
    _cycles = _cycles.map((cyc) {
      if (cyc.cycleCode == header.mjpauCycle) {
        return cyc.copyWith(
          status: CycleLifecycleStatus.completed,
          decisionCompletionStatus: '${caseDecisions.length} / ${caseDecisions.length} Decisions Recorded',
          paperBundleStatus: 'Minutes Confirmed (${header.minutesReference})',
        );
      }
      return cyc;
    }).toList();

    // Update MJPAU Master Paper status to Keputusan MJPAU Direkodkan
    final paperKey = 'mjpau_${header.mjpauCycle}';
    final existingPaper = _masterPapers[paperKey] ?? getMasterPaper(CommitteeType.mjpau, cycleCode: header.mjpauCycle);
    _masterPapers[paperKey] = existingPaper.copyWith(
      status: 'Keputusan MJPAU Direkodkan',
      isLocked: true,
      finalisedDate: header.meetingDate,
      finalisedBy: header.verifiedBy,
    );

    MockGovernanceRepository.persistCases(_cases);
    MockGovernanceRepository.persistCycles(_cycles);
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
    String minutesLink = 'https://orbit.oum.edu.my/minutes/mjpau_04_2026.pdf',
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

  /// Supporting evidence register for External Academic CVs
  List<SupportingEvidenceItem> get supportingEvidenceItems => _repository.getSupportingEvidenceItems();
  List<SupportingEvidenceItem> get supportingEvidence => supportingEvidenceItems;

  /// Official Faculty PGC Meeting Members for automated attendance
  List<CommitteeMember> get facultyPgcMembers => _repository.getFacultyPgcMembers();

  OperationalHandoff _createHandoffPackage(
    GovernanceCase c,
    String pgcCycle,
    String? mjpauCycle,
    String finalStatus,
  ) {
    String nextAction;
    switch (c.applicationType) {
      case 'PGR01':
        nextAction = 'Issue formal supervisor appointment letter & update candidature record';
        break;
      case 'PGR02':
        nextAction = 'Execute supervision handover & update academic registry';
        break;
      case 'PGR12-1':
        nextAction = 'Release appointment package to Proposal Defence Assessors';
        break;
      case 'PGR12-2':
        nextAction = 'Dispatch examination package to External & Internal Examiners';
        break;
      default:
        nextAction = 'Execute approved governance decision in operational workflow';
        break;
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
    );
  }

  OperationalHandoff _createConditionalHandoffPackage(
    GovernanceCase c,
    String pgcCycle,
    String? mjpauCycle,
    String finalStatus,
    String condition,
  ) {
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
    if (handoff == null) {
      MockWorkloadRepository.removeExecutionTask(governanceCase.id);
      return;
    }

    final outcomeLower = outcome.toLowerCase();
    final isConditional = outcomeLower.contains('syarat') || outcomeLower.contains('conditional');
    final isAssigned = governanceCase.currentOwner.isNotEmpty && governanceCase.currentOwner != 'Unassigned';
    final primary = isAssigned ? governanceCase.currentOwner : 'Unassigned';
    final TaskStatus taskStatus = isConditional
        ? TaskStatus.awaitingExternal
        : (isAssigned ? TaskStatus.assigned : TaskStatus.unassigned);
    final String taskStatusLabel = isConditional
        ? 'Blocked — Pending Conditions Clearance'
        : 'Awaiting Execution';

    final execTask = TeamTask(
      id: 'TASK-EXEC-${governanceCase.id}',
      title: 'Execute ${governanceCase.applicationType} Operational Handoff — ${governanceCase.candidateName}',
      category: 'Governance Execution',
      caseReference: '${governanceCase.orbitCaseRef} · ${governanceCase.candidateName} (${governanceCase.candidateId})',
      primaryOwner: primary,
      backupOwner: (governanceCase.backupOwner.isNotEmpty) ? governanceCase.backupOwner : 'Prototype Staff B',
      managerOversight: 'Prototype Manager (OUMGC)',
      priority: TaskPriority.high,
      dueDate: '05 Oct 2026',
      estimatedEffortHours: 2.0,
      actualEffortHours: 0.0,
      status: taskStatus,
      executionStatusLabel: taskStatusLabel,
      instructions: isConditional
          ? 'Ketetapan Bersyarat: ${conditions ?? ""}. Selesaikan syarat sebelum pelaksanaan rasmi.'
          : handoff.nextRequiredAction,
      conditionsText: isConditional ? conditions : null,
      candidateId: governanceCase.candidateId,
      governanceCaseId: governanceCase.id,
      mjpauDecisionId: decisionRecordId,
      operationalHandoffId: handoff.id,
      committeeCycle: committeeCycle,
      applicationType: governanceCase.applicationType,
      isExecutionTask: true,
    );

    MockWorkloadRepository.addExecutionTask(execTask);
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

  /// Get or dynamically compile the formal Master Committee Paper for a cycle
  MasterCommitteePaper getMasterPaper(CommitteeType committee, {String? cycleCode}) {
    final code = cycleCode ?? (committee == CommitteeType.pgc ? 'PGC Cycle 09/2026' : 'MJPAU Cycle 04/2026');
    final paperKey = '${committee.name}_$code';

    if (committee == CommitteeType.pgc) {
      final existing = _masterPapers[paperKey];
      if (existing != null && existing.isLocked) {
        return existing;
      }
      final sourceCases = currentPgcCycleCases;
      final compiled = MasterCommitteePaper.compile(
        committee: committee,
        cycleCode: code,
        sourceCases: sourceCases,
        isLocked: false,
        version: existing?.version ?? 'V01',
        history: existing?.versionHistory ?? const [],
        presentMembers: facultyPgcMembers.where((m) => m.isPresent && !m.isSecretariat).toList(),
        absentMembers: facultyPgcMembers.where((m) => !m.isPresent && !m.isSecretariat).toList(),
        secretariatMembers: facultyPgcMembers.where((m) => m.isSecretariat).toList(),
      ).copyWith(
        status: existing?.status ?? 'Working PGC Paper',
      );
      _masterPapers[paperKey] = compiled;
      return compiled;
    } else {
      if (_masterPapers.containsKey(paperKey)) {
        return _masterPapers[paperKey]!;
      }
      final pgcLocked = isPgcDeliberationClosed;
      final sourceCases = currentMjpauCycleCases;
      final compiled = MasterCommitteePaper.compile(
        committee: committee,
        cycleCode: code,
        sourceCases: sourceCases,
        isLocked: false,
        presentMembers: facultyPgcMembers.where((m) => m.isPresent && !m.isSecretariat).toList(),
        absentMembers: facultyPgcMembers.where((m) => !m.isPresent && !m.isSecretariat).toList(),
        secretariatMembers: facultyPgcMembers.where((m) => m.isSecretariat).toList(),
      ).copyWith(
        status: pgcLocked ? 'Draft Ready' : 'Pending PGC Deliberation Closure',
      );
      if (pgcLocked || sourceCases.isNotEmpty) {
        _masterPapers[paperKey] = compiled;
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
    final code = committee == CommitteeType.pgc ? 'PGC Cycle 09/2026' : 'MJPAU Cycle 04/2026';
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
    return OrbitFaculty.allFaculties.map((f) => getFacultySummary(f)).toList();
  }

  FacultyPgcSummary getFacultySummary(String faculty) {
    final short = OrbitFaculty.shortName(faculty);
    final decisionMethod = PgcDecisionMethodHelper.resolveForFaculty(faculty);
    final facultyCases = getFacultyCases(faculty);

    int awaitingPd = 0;
    int awaitingOumgc = 0;
    int readyForPgc = 0;
    int publishedOrCirculated = 0;
    int decisionPending = 0;
    int decisionRecorded = 0;
    int readyForMjpau = 0;

    for (final c in facultyCases) {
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
          decisionRecorded++;
          break;
        case FacultyWorkspaceStage.readyForMjpau:
          readyForMjpau++;
          break;
      }
    }

    final activePgcCycle = activeCycle;

    return FacultyPgcSummary(
      faculty: faculty,
      facultyShort: short,
      decisionMethod: decisionMethod,
      cycleCode: activePgcCycle?.cycleCode ?? 'PGC Cycle 09/2026',
      awaitingPdEndorsementCount: awaitingPd,
      awaitingOumgcVerificationCount: awaitingOumgc,
      readyForPgcCount: readyForPgc,
      publishedOrCirculatedCount: publishedOrCirculated,
      decisionPendingCount: decisionPending,
      decisionRecordedCount: decisionRecorded,
      readyForMjpauCount: readyForMjpau,
    );
  }

  List<GovernanceCase> getFacultyCases(String faculty, {String? subTab}) {
    final short = OrbitFaculty.shortName(faculty).toUpperCase();
    final list = _cases.where((c) {
      final caseFac = c.faculty.toUpperCase();
      return caseFac.contains(short) ||
          c.facultyShort.toUpperCase() == short ||
          c.faculty == faculty;
    }).toList();

    if (subTab == null || subTab == 'All') return list;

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

    if (!c.isPdEndorsed) {
      throw StateError('Cannot mark Ready for PGC: Case must have completed Program Director Endorsement first.');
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

    _cases[idx] = c.copyWith(
      oumgcVerification: record,
      stage: GovernanceStage.readyForPgc,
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
    final short = OrbitFaculty.shortName(faculty).toUpperCase();
    final nowStr = '${DateTime.now().day.toString().padLeft(2, '0')} Sep 2026';

    for (int i = 0; i < _cases.length; i++) {
      final c = _cases[i];
      if ((c.faculty.toUpperCase().contains(short) || c.facultyShort.toUpperCase() == short) && c.isReadyForPgcStaging) {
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

  void sendForCircularResolution({
    required String faculty,
    required String cycleCode,
    required String openedBy,
    String? deadline,
  }) {
    final short = OrbitFaculty.shortName(faculty).toUpperCase();
    final nowStr = '${DateTime.now().day.toString().padLeft(2, '0')} Sep 2026';
    final deadStr = deadline ?? '28 Sep 2026, 05:00 PM';

    for (int i = 0; i < _cases.length; i++) {
      final c = _cases[i];
      if ((c.faculty.toUpperCase().contains(short) || c.facultyShort.toUpperCase() == short) && c.isReadyForPgcStaging) {
        if (c.assignedCycleCode == cycleCode || c.assignedCycleCode == null) {
          final updatedPaper = c.paper.copyWith(
            publicationState: 'Circular Resolution Open',
            status: 'Circulated',
            isLocked: true,
            finalisedDate: nowStr,
            finalisedBy: openedBy,
          );
          final crState = c.circularResolution ?? CircularResolutionState(
            caseId: c.id,
            cycleCode: cycleCode,
            votingOpenedAt: nowStr,
            votingDeadline: deadStr,
            votes: [],
          );
          _cases[i] = c.copyWith(
            assignedCycleCode: cycleCode,
            stage: GovernanceStage.pgcScheduled,
            paper: updatedPaper,
            circularResolution: crState,
          );
        }
      }
    }

    MockGovernanceRepository.persistCases(_cases);
    _addTimelineEvent(
      caseId: 'CIRC-$cycleCode-$short',
      title: 'Sent for Circular Resolution',
      description: 'PGC Paper for $faculty ($cycleCode) opened for circular resolution voting until $deadStr.',
      actor: openedBy,
      eventType: 'circular_opened',
      badgeVariant: OrbitBadgeVariant.violet,
    );
    notifyListeners();
  }
}

