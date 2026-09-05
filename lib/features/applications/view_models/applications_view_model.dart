import 'package:flutter/foundation.dart';
import '../data/mock_applications_data.dart';
import '../models/application_models.dart';

/// ViewModel managing state, metrics, filtering, continuous autosave, and governance
/// actions for ORBIT Applications Management Centre (ORB-UI-M02).
class ApplicationsViewModel extends ChangeNotifier {
  ApplicationsViewModel({List<ApplicationCase>? initialData}) {
    _applications = initialData ?? List.from(MockApplicationsData.initialApplications);
    _lastAutosaveTime = DateTime.now();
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

  // Summary Metrics
  int get activeApplicationsCount => _applications
      .where((a) =>
          a.stage != ApplicationStage.approved &&
          a.stage != ApplicationStage.rejected &&
          a.stage != ApplicationStage.draft)
      .length;

  int get oumgcActionRequiredCount => _applications
      .where((a) =>
          a.waitingWith == WaitingWithParty.oumgc ||
          a.readiness == ReadinessStatus.actionRequired)
      .length;

  int get waitingExternalFacultyCount => _applications
      .where((a) =>
          a.waitingWith == WaitingWithParty.supervisor ||
          a.waitingWith == WaitingWithParty.facultyDean ||
          a.waitingWith == WaitingWithParty.programmeDirector ||
          a.waitingWith == WaitingWithParty.externalAssessor ||
          a.waitingWith == WaitingWithParty.externalExaminer)
      .length;

  int get blockedIncompleteCount => _applications
      .where((a) =>
          a.stage == ApplicationStage.blockedAdditionalInfo ||
          a.stage == ApplicationStage.returnedForAction ||
          a.readiness == ReadinessStatus.blocked)
      .length;

  int get readyForPgcCount => _applications
      .where((a) => a.stage == ApplicationStage.readyForPgc)
      .length;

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
      // 1. Tab Filter
      if (_activeTab == 'pgr01_pgr02' &&
          app.applicationType != ApplicationType.pgr01Nomination &&
          app.applicationType != ApplicationType.pgr02Change) {
        return false;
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
          app.stage != ApplicationStage.blockedAdditionalInfo &&
          app.stage != ApplicationStage.returnedForAction &&
          app.readiness != ReadinessStatus.blocked) {
        return false;
      }
      if (_activeTab == 'ready_for_pgc' &&
          app.stage != ApplicationStage.readyForPgc) {
        return false;
      }

      // 2. Quick Filter Chips
      if (_activeQuickFilter == 'My Cases' &&
          app.ownership.primaryOwner != 'Prototype Manager (OUMGC)' &&
          app.ownership.primaryOwner != 'Prototype Staff A') {
        return false;
      }
      if (_activeQuickFilter == 'Unassigned' && !app.ownership.isUnassigned) {
        return false;
      }
      if (_activeQuickFilter == 'Action Required' &&
          app.readiness != ReadinessStatus.actionRequired &&
          app.waitingWith != WaitingWithParty.oumgc) {
        return false;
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
        final matchesCaseRef = app.orbitCaseRef.toLowerCase().contains(query);
        final matchesProgramme = app.programme.toLowerCase().contains(query);
        final matchesFaculty = app.faculty.toLowerCase().contains(query);
        if (!matchesCandidate &&
            !matchesId &&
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
    final match = _applications.firstWhere(
      (a) => a.id == caseId,
      orElse: () => _applications.first,
    );
    _selectedCase = match;
    _activeCaseTab = 'overview';
    notifyListeners();
  }

  void closeCaseWorkspace() {
    _selectedCase = null;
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

  // ---------------------------------------------------------------------------
  // Formal Governance Actions (Explicit Operations)
  // ---------------------------------------------------------------------------
  void verifyAndMarkReadyForPgc(
    String caseId, {
    String pgcCycle = 'PGC Cycle 09/2026',
    String notes = '',
  }) {
    final index = _applications.indexWhere((a) => a.id == caseId);
    if (index == -1) return;

    final currentApp = _applications[index];
    final allCompletedItems = currentApp.verification.items
        .map((item) => item.copyWith(isCompleted: true))
        .toList();

    final updatedChecklist = currentApp.verification.copyWith(
      items: allCompletedItems,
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

    _triggerAutosave(index, updatedApp);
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
  }) {
    final index = _applications.indexWhere((a) => a.id == caseId);
    if (index == -1) return;

    final currentApp = _applications[index];
    final updatedOwnership = currentApp.ownership.copyWith(
      primaryOwner: primaryOwner,
      backupOwner: backupOwner,
    );

    final newTimelineEvent = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: 'Case Ownership Reassigned',
      description: 'Primary owner changed to $primaryOwner (Backup: $backupOwner). Reason: $reason',
      actor: 'Prototype Manager (OUMGC)',
      actorRole: 'OUMGC Manager',
      stage: currentApp.stage,
    );

    final updatedApp = currentApp.copyWith(
      ownership: updatedOwnership,
      timeline: [...currentApp.timeline, newTimelineEvent],
    );

    _triggerAutosave(index, updatedApp);
  }
}
