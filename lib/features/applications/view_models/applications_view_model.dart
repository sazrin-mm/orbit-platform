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

  // ---------------------------------------------------------------------------
  // Upstream Candidate Submissions (Wave 1)
  // ---------------------------------------------------------------------------

  /// Submit PGR01 - Supervisor Nomination
  ApplicationCase submitPgr01Nomination({
    required String candidateId,
    required String candidateName,
    required String candidateEmail,
    required String faculty,
    required String programme,
    required String proposedTitle,
    required List<AcademicSupervisor> supervisors,
    List<VersionedDocument> documents = const [],
  }) {
    final existingIndex = _applications.indexWhere(
      (a) => a.candidateId == candidateId && a.applicationType == ApplicationType.pgr01Nomination,
    );

    final caseId = existingIndex != -1
        ? _applications[existingIndex].id
        : 'APP-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch % 10000}';
    final caseRef = existingIndex != -1
        ? _applications[existingIndex].orbitCaseRef
        : 'ORB-PGR01-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch % 1000}';

    final newTimeline = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: 'PGR01 Supervisor Nomination Submitted',
      description: 'Candidate submitted supervisor nomination for $programme.',
      actor: candidateName,
      actorRole: 'Candidate',
      stage: ApplicationStage.facultyReview,
      isKeyMilestone: true,
    );

    final newApp = ApplicationCase(
      id: caseId,
      orbitCaseRef: caseRef,
      applicationType: ApplicationType.pgr01Nomination,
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
        approvedTitle: proposedTitle,
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Academic Governance',
        primaryOwner: 'Prototype Staff A',
        backupOwner: 'Prototype Staff B',
      ),
      supervisors: supervisors,
      verification: VerificationChecklist.createTemplate(ApplicationType.pgr01Nomination),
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
              if (supervisors.isNotEmpty && supervisors.first.cvDocumentUrl != null)
                VersionedDocument(
                  id: 'DOC-${DateTime.now().millisecondsSinceEpoch}-2',
                  name: supervisors.first.cvDocumentUrl!,
                  version: 'v1.0',
                  fileType: 'PDF',
                  uploadedBy: supervisors.first.name,
                  uploadedDate: 'Today',
                  sizeBytesString: '2.0 MB',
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
    double turnitinSimilarity = 14.5,
    List<VersionedDocument> documents = const [],
  }) {
    final existingIndex = _applications.indexWhere(
      (a) => a.candidateId == candidateId && a.applicationType == ApplicationType.pgr12_1ProposalDefence,
    );

    final caseId = existingIndex != -1
        ? _applications[existingIndex].id
        : 'APP-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch % 10000}';
    final caseRef = existingIndex != -1
        ? _applications[existingIndex].orbitCaseRef
        : 'ORB-PGR12-1-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch % 1000}';

    final newTimeline = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: 'Proposal Defence Application Submitted (PGR12-1)',
      description: 'Candidate submitted Proposal manuscript and Turnitin Report ($turnitinSimilarity%).',
      actor: candidateName,
      actorRole: 'Candidate',
      stage: ApplicationStage.supervisorVerification,
      isKeyMilestone: true,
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
      stage: ApplicationStage.supervisorVerification,
      readiness: ReadinessStatus.actionRequired,
      waitingWith: WaitingWithParty.supervisor,
      submittedDate: 'Today',
      ageDays: 0,
      dueDays: 5,
      isOverdue: false,
      turnitinSimilarity: turnitinSimilarity,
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
      documents: documents.isNotEmpty
          ? documents
          : [
              VersionedDocument(
                id: 'DOC-${DateTime.now().millisecondsSinceEpoch}-1',
                name: 'Research_Proposal_Manuscript.pdf',
                version: 'v1.0',
                fileType: 'PDF',
                uploadedBy: '$candidateName (Candidate)',
                uploadedDate: 'Today',
                sizeBytesString: '3.4 MB',
                status: DocumentStatus.verified,
              ),
              VersionedDocument(
                id: 'DOC-${DateTime.now().millisecondsSinceEpoch}-2',
                name: 'Turnitin_Similarity_Report.pdf',
                version: 'v1.0',
                fileType: 'PDF',
                uploadedBy: '$candidateName (Candidate)',
                uploadedDate: 'Today',
                sizeBytesString: '1.1 MB',
                status: DocumentStatus.verified,
              ),
              VersionedDocument(
                id: 'DOC-${DateTime.now().millisecondsSinceEpoch}-3',
                name: 'Proposal_Formatting_Checklist.pdf',
                version: 'v1.0',
                fileType: 'PDF',
                uploadedBy: '$candidateName (Candidate)',
                uploadedDate: 'Today',
                sizeBytesString: '540 KB',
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
    List<VersionedDocument> documents = const [],
  }) {
    if (!isProposalDefenceCompleted) {
      throw StateError('Proposal Stage must be completed before applying for Viva Voce (PGR12-2).');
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

  /// Endorse candidate proposal or viva readiness by Main Supervisor
  void endorseSupervisorReadiness(
    String caseId, {
    required String supervisorName,
    required String remarks,
    List<ExaminerNominee>? nominees,
  }) {
    final index = _applications.indexWhere((a) => a.id == caseId);
    if (index == -1) return;

    final currentApp = _applications[index];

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

    final updatedApp = currentApp.copyWith(
      stage: ApplicationStage.facultyReview,
      readiness: ReadinessStatus.pendingFaculty,
      waitingWith: WaitingWithParty.programmeDirector,
      nominees: nominees ?? currentApp.nominees,
      timeline: [...currentApp.timeline, newTimeline],
      nextAction: 'Awaiting Programme Director academic review and endorsement',
    );

    _triggerAutosave(index, updatedApp);
  }

  /// Supervisor returns application to candidate for revision
  void returnBySupervisor(
    String caseId, {
    required String supervisorName,
    required String reason,
  }) {
    final index = _applications.indexWhere((a) => a.id == caseId);
    if (index == -1) return;

    final currentApp = _applications[index];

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

  /// Endorse application by Programme Director (or Dean if conflicted)
  void endorseByProgrammeDirector(
    String caseId, {
    required String endorserName,
    required String comments,
    bool hasConflict = false,
    String? alternateAuthority,
  }) {
    final index = _applications.indexWhere((a) => a.id == caseId);
    if (index == -1) return;

    final currentApp = _applications[index];

    final roleTitle = hasConflict ? (alternateAuthority ?? 'Faculty Dean') : 'Programme Director';
    final newTimeline = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: '$roleTitle Endorsement Completed',
      description: 'Endorsed by $endorserName ($roleTitle). Comments: $comments',
      actor: endorserName,
      actorRole: roleTitle,
      stage: ApplicationStage.oumgcVerification,
      isKeyMilestone: true,
    );

    final updatedApp = currentApp.copyWith(
      stage: ApplicationStage.oumgcVerification,
      readiness: ReadinessStatus.actionRequired,
      waitingWith: WaitingWithParty.oumgc,
      hasConflictRouting: hasConflict,
      conflictRoutingExplanation: hasConflict
          ? 'Programme Director is conflicted. Endorsement provided by $roleTitle.'
          : null,
      timeline: [...currentApp.timeline, newTimeline],
      nextAction: 'Review dossier & complete OUMGC verification checklist',
    );

    _triggerAutosave(index, updatedApp);
  }

  /// Return application by Programme Director for amendment
  void returnByProgrammeDirector(
    String caseId, {
    required String endorserName,
    required String reason,
    String returnTo = 'Candidate',
  }) {
    final index = _applications.indexWhere((a) => a.id == caseId);
    if (index == -1) return;

    final currentApp = _applications[index];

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
  }) {
    final index = _applications.indexWhere((a) => a.id == caseId);
    if (index == -1) return;

    final currentApp = _applications[index];

    final newTimeline = TimelineEvent(
      id: 'TL-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: 'Today, Just Now',
      title: 'Application Not Endorsed by Programme Director',
      description: 'Decided by $endorserName. Reason: $reason',
      actor: endorserName,
      actorRole: 'Programme Director',
      stage: ApplicationStage.rejected,
      isKeyMilestone: true,
    );

    final updatedApp = currentApp.copyWith(
      stage: ApplicationStage.rejected,
      readiness: ReadinessStatus.blocked,
      waitingWith: WaitingWithParty.candidate,
      blockerReason: reason,
      blockerResponsibleParty: 'Programme Director',
      nextAction: 'Application rejected / not endorsed',
      timeline: [...currentApp.timeline, newTimeline],
    );

    _triggerAutosave(index, updatedApp);
  }

  // ---------------------------------------------------------------------------
  // Role-Aware Upstream Queries (Wave 1)
  // ---------------------------------------------------------------------------

  /// Get applications for a specific candidate
  List<ApplicationCase> getApplicationsForCandidate(String candidateId) {
    return _applications.where((a) => a.candidateId == candidateId).toList();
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
    return _applications.where((a) {
      final isAssigned = a.supervisors.any((s) => s.name.toLowerCase().contains(query)) ||
          a.previousSupervisors.any((s) => s.name.toLowerCase().contains(query));
      return isAssigned &&
          (a.stage == ApplicationStage.supervisorVerification ||
              a.waitingWith == WaitingWithParty.supervisor);
    }).toList();
  }

  /// Get applications for a Programme Director based on assigned programmes
  List<ApplicationCase> getApplicationsForProgrammeDirector(List<String> assignedProgrammes) {
    if (assignedProgrammes.isEmpty) return [];
    return _applications.where((a) {
      return assignedProgrammes.any((prog) {
        final pLower = prog.toLowerCase();
        final aLower = a.programme.toLowerCase();
        return aLower.contains(pLower) || pLower.contains(aLower);
      });
    }).toList();
  }

  /// Get pending PD review queue items
  List<ApplicationCase> getPendingPdActions(List<String> assignedProgrammes) {
    if (assignedProgrammes.isEmpty) return [];
    return _applications.where((a) {
      final matchesProg = assignedProgrammes.any((prog) {
        final pLower = prog.toLowerCase();
        final aLower = a.programme.toLowerCase();
        return aLower.contains(pLower) || pLower.contains(aLower);
      });
      return matchesProg &&
          (a.stage == ApplicationStage.facultyReview ||
              a.waitingWith == WaitingWithParty.programmeDirector);
    }).toList();
  }
}
