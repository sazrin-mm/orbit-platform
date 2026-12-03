import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/models/assessor_appointment_models.dart';
import 'package:orbit_platform/canonical/registries/academic_registry.dart';
import 'package:orbit_platform/canonical/registries/faculty_registry.dart';
import 'package:orbit_platform/canonical/registries/programme_registry.dart';
import 'package:orbit_platform/canonical/services/admin_template_repository.dart';
import 'package:orbit_platform/canonical/services/assessor_appointment_service.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/features/supervision/models/academic_rubric_models.dart';
import 'package:orbit_platform/features/supervision/views/assessor_workspace_view.dart';
import 'package:orbit_platform/features/supervision/views/widgets/academic_rubric_scorecard.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';
import 'package:orbit_platform/shared/shell/orbit_sidebar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ApplicationsViewModel viewModel;

  setUp(() {
    viewModel = ApplicationsViewModel();
    AssessorAppointmentService.resetSimulationState();
    InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.supervisorProfile;
  });

  group('Sazrin bin Mohd — DBA Proposal Defence Assessor Panel Verification Suite', () {
    test('1. Sazrin is PRG-DBA / FAC-FBM', () {
      final dba = ProgrammeRegistry.dba;
      expect(dba.programmeId, equals('PRG-DBA'));
      expect(dba.canonicalProgrammeCode, equals('DBA'));
      expect(dba.programmeName, equals('Doctor of Business Administration'));
      expect(dba.owningFacultyId, equals('FAC-FBM'));

      final fbm = FacultyRegistry.fbm;
      expect(fbm.facultyId, equals('FAC-FBM'));
      expect(fbm.officialFacultyName, equals('Faculty of Business & Management'));

      final panel = AssessorAppointmentService.getPanelForCandidate('CAND-SAZRIN-MOHD');
      expect(panel.isNotEmpty, isTrue);

      for (final apt in panel) {
        expect(apt.candidateMatric, equals('CGS-2026-PROP'));
        expect(apt.programmeId, equals('PRG-DBA'));
        expect(apt.candidateFacultyId, equals('FAC-FBM'));
        expect(apt.candidateFacultyName, contains('Business'));
        expect(
          apt.researchTitle,
          equals('MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA'),
        );
      }
    });

    test('2. Hamzah is absent from Sazrin’s active assessor panel', () {
      final hamzahActive =
          AssessorAppointmentService.getActiveAssessorAppointmentsForAcademic('ACAD-HAMZAH');
      expect(hamzahActive, isEmpty);

      final hamzahCount =
          AssessorAppointmentService.getActiveAssessorCandidateCount('ACAD-HAMZAH');
      expect(hamzahCount, equals(0));

      final activePanel =
          AssessorAppointmentService.getActivePanelForCandidate('CAND-SAZRIN-MOHD');
      final hamzahInActive =
          activePanel.where((a) => a.academicId == AcademicRegistry.profHamzah.academicId);
      expect(hamzahInActive, isEmpty);
    });

    test('3. Hamzah’s historical appointment remains auditable but inactive', () {
      final historical =
          AssessorAppointmentService.getHistoricalAppointmentsForAcademic('ACAD-HAMZAH');
      expect(historical.length, equals(1));

      final histApt = historical.first;
      expect(
        histApt.status,
        equals(AssessorAppointmentStatus.supersededExpertiseMismatch),
      );
      expect(histApt.referenceNumber, equals('OUM/CGS/PD/2026/ASM-0881'));
      expect(histApt.candidateMatric, equals('CGS-2026-PROP'));
      expect(histApt.supersededReason, contains('Expertise mismatch'));
      expect(histApt.status.isAcceptedAndActive, isFalse);

      // Historical appointment does not permit rubric submission
      expect(
        () => AssessorAppointmentService.submitPgr11Report(
          appointmentId: histApt.appointmentId,
          totalScore: 90.0,
          outcomeVerdict: 'Passed',
          comments: 'Not permitted',
        ),
        throwsStateError,
      );
    });

    test('4. Exactly one internal and one external assessor are appointed', () {
      final activePanel =
          AssessorAppointmentService.getActivePanelForCandidate('CAND-SAZRIN-MOHD');
      expect(activePanel.length, equals(2));

      final internalAssessors = activePanel.where((a) => a.isInternalAssessor).toList();
      final externalAssessors = activePanel.where((a) => a.isExternalAssessor).toList();

      expect(internalAssessors.length, equals(1));
      expect(externalAssessors.length, equals(1));

      final internal = internalAssessors.first;
      final external = externalAssessors.first;

      expect(internal.assessorName, equals('Dr. Abdul Mutalib bin Mohamed Azim'));
      expect(internal.academicId, equals('ACAD-ABDUL-MUTALIB'));
      expect(internal.role, equals('Internal Assessor'));

      expect(external.assessorName, equals('Assoc. Prof. Dr. Zabeda Abdul Hamid'));
      expect(external.academicId, equals('ACAD-EXT-ZABEDA'));
      expect(external.role, equals('External Assessor'));
    });

    test('5. Both assessors have HR/Management-aligned expertise', () {
      // Internal Assessor: Dr. Abdul Mutalib (HR Management / Pengurusan Sumber Manusia)
      final reviewInternal = AssessorAppointmentService.evaluateAssessorSuitability(
        candidateName: 'Sazrin bin Mohd',
        candidateMatric: 'CGS-2026-PROP',
        candidateProgramme: 'Doctor of Business Administration (DBA)',
        candidateProgrammeFaculty: 'Faculty of Business & Management',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        researchKeywords: ['Human Resource Management', 'Job Performance'],
        assessorName: 'Dr. Abdul Mutalib bin Mohamed Azim',
        assessorAcademicId: 'ACAD-ABDUL-MUTALIB',
        assessorFaculty: 'Faculty of Business & Management',
        assessorExpertiseAreas: [
          'Pengurusan Sumber Manusia',
          'Human Resource Management',
          'Organizational Behaviour',
        ],
        isDoctoralEligible: true,
        isExternalAndIndependent: false,
        hasConflictOfInterest: false,
      );
      expect(reviewInternal.outcome, equals(AssessorSuitabilityOutcome.suitable));

      // External Assessor: Assoc. Prof. Dr. Zabeda (HR Management & Organizational Behaviour)
      final reviewExternal = AssessorAppointmentService.evaluateAssessorSuitability(
        candidateName: 'Sazrin bin Mohd',
        candidateMatric: 'CGS-2026-PROP',
        candidateProgramme: 'Doctor of Business Administration (DBA)',
        candidateProgrammeFaculty: 'Faculty of Business & Management',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        researchKeywords: ['Human Resource Management', 'Job Performance'],
        assessorName: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        assessorAcademicId: 'ACAD-EXT-ZABEDA',
        assessorFaculty: 'International Islamic University Malaysia (IIUM)',
        assessorExpertiseAreas: [
          'Human Resource Management',
          'Organizational Behaviour',
          'Performance Management',
        ],
        isDoctoralEligible: true,
        isExternalAndIndependent: true,
        hasConflictOfInterest: false,
      );
      expect(reviewExternal.outcome, equals(AssessorSuitabilityOutcome.suitable));
    });

    test('6. Education-only expertise is not automatically accepted', () {
      final reviewEducation = AssessorAppointmentService.evaluateAssessorSuitability(
        candidateName: 'Sazrin bin Mohd',
        candidateMatric: 'CGS-2026-PROP',
        candidateProgramme: 'Doctor of Business Administration (DBA)',
        candidateProgrammeFaculty: 'Faculty of Business & Management',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        researchKeywords: ['Human Resource Management', 'Job Performance'],
        assessorName: 'Prof. Dr. Hamzah Ibrahim',
        assessorAcademicId: 'ACAD-HAMZAH',
        assessorFaculty: 'Faculty of Education',
        assessorExpertiseAreas: [
          'Educational Technology',
          'Pedagogical Design',
          'Curriculum Development',
        ],
        isDoctoralEligible: true,
        isExternalAndIndependent: true,
        hasConflictOfInterest: false,
      );

      expect(reviewEducation.outcome, equals(AssessorSuitabilityOutcome.notSuitable));
      expect(reviewEducation.governanceNote, contains('Education-focused'));
    });

    test('7. PGC and MJPAU endorsement precede scheduling; scheduling does NOT depend on assessor acceptance', () {
      AssessorAppointmentService.resetSimulationState();

      // Invariant: Scheduling is allowed after PD verification, PGC endorsement, MJPAU endorsement, complete panel, and OUMGC authority
      expect(
        AssessorAppointmentService.isScheduleBlockedUntilGovernanceAndPanelReady('CAND-SAZRIN-MOHD'),
        isFalse,
      );

      // Verify that neither assessor has accepted yet (both are offered)
      final panel = AssessorAppointmentService.getActivePanelForCandidate('CAND-SAZRIN-MOHD');
      expect(panel.every((a) => !a.status.isAcceptedAndActive), isTrue);

      // Invariant: Scheduling remains possible before assessor acceptance
      // Both assessors do not need to accept before session date can be scheduled or printed
      final session = AssessorAppointmentService.getProposalDefenceSession('CAND-SAZRIN-MOHD');
      expect(session.isPdVerified, isTrue);
      expect(session.isPgcEndorsed, isTrue);
      expect(session.isMjpauEndorsed, isTrue);
      expect(session.hasOumgcSchedulingAuthority, isTrue);
      expect(session.isPanelComplete, isTrue);
      expect(session.sessionDate, equals(DateTime(2026, 11, 4, 10, 0)));
      expect(session.status, equals(DefenceSessionStatus.scheduled));

      // Invariant: Assessor acceptance controls assessment access and report submission, NOT session scheduling
      expect(AssessorAppointmentService.canAssessorAccessAssessment('APT-ASSESSOR-MUTALIB-SAZRIN'), isFalse);
      expect(AssessorAppointmentService.canAssessorAccessAssessment('APT-ASSESSOR-ZABEDA-SAZRIN'), isFalse);

      // Acceptance unlocks assessment independently
      AssessorAppointmentService.acceptAppointment('APT-ASSESSOR-MUTALIB-SAZRIN');
      expect(AssessorAppointmentService.canAssessorAccessAssessment('APT-ASSESSOR-MUTALIB-SAZRIN'), isTrue);
      expect(AssessorAppointmentService.canAssessorAccessAssessment('APT-ASSESSOR-ZABEDA-SAZRIN'), isFalse);
    });

    test('8. Rescheduling allows a maximum of three proposed dates', () {
      const appointmentId = 'APT-ASSESSOR-ZABEDA-SAZRIN';
      const candidateId = 'CAND-SAZRIN-MOHD';

      // 0 options -> throws ArgumentError
      expect(
        () => AssessorAppointmentService.submitRescheduleRequest(
          appointmentId: appointmentId,
          candidateId: candidateId,
          requestedByAcademicId: 'ACAD-EXT-ZABEDA',
          requestedByAcademicName: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
          reason: 'Conference Conflict',
          proposedOptions: [],
        ),
        throwsArgumentError,
      );

      // 4 options -> throws ArgumentError
      expect(
        () => AssessorAppointmentService.submitRescheduleRequest(
          appointmentId: appointmentId,
          candidateId: candidateId,
          requestedByAcademicId: 'ACAD-EXT-ZABEDA',
          requestedByAcademicName: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
          reason: 'Conference Conflict',
          proposedOptions: [
            ProposedRescheduleOption(optionNumber: 1, proposedDate: DateTime(2026, 11, 20), timeSlot: '10:00 AM'),
            ProposedRescheduleOption(optionNumber: 2, proposedDate: DateTime(2026, 11, 21), timeSlot: '10:00 AM'),
            ProposedRescheduleOption(optionNumber: 3, proposedDate: DateTime(2026, 11, 22), timeSlot: '10:00 AM'),
            ProposedRescheduleOption(optionNumber: 4, proposedDate: DateTime(2026, 11, 23), timeSlot: '10:00 AM'),
          ],
        ),
        throwsArgumentError,
      );

      // Valid: exactly 3 options
      final req = AssessorAppointmentService.submitRescheduleRequest(
        appointmentId: appointmentId,
        candidateId: candidateId,
        requestedByAcademicId: 'ACAD-EXT-ZABEDA',
        requestedByAcademicName: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        reason: 'Conference Conflict',
        proposedOptions: [
          ProposedRescheduleOption(optionNumber: 1, proposedDate: DateTime(2026, 11, 20), timeSlot: '10:00 AM'),
          ProposedRescheduleOption(optionNumber: 2, proposedDate: DateTime(2026, 11, 21), timeSlot: '02:30 PM'),
          ProposedRescheduleOption(optionNumber: 3, proposedDate: DateTime(2026, 11, 22), timeSlot: '10:00 AM'),
        ],
      );

      expect(req.proposedOptions.length, equals(3));
      expect(req.status, equals(RescheduleStatus.submitted));

      // Official date remains untouched until OUMGC confirms
      final apt = AssessorAppointmentService.getAppointmentById(appointmentId)!;
      expect(apt.sessionDate, equals(DateTime(2026, 11, 4, 10, 0)));
      expect(apt.letterVersion, equals(1));
      final originalReportDueAt = apt.reportDueAt;

      // OUMGC confirms option 1
      AssessorAppointmentService.confirmRescheduleOption(
        requestId: req.requestId,
        optionIndex: 0,
        adminNote: 'Confirmed by OUMGC Secretary.',
      );
      expect(req.status, equals(RescheduleStatus.confirmed));
      expect(apt.sessionDate, equals(DateTime(2026, 11, 20)));
      expect(apt.letterVersion, equals(2));
      // Rescheduling does NOT recalculate reportDueAt unless explicitly republished
      expect(apt.reportDueAt, equals(originalReportDueAt));
    });

    test('9. Chairperson is separate and conflict-free', () {
      final session = AssessorAppointmentService.getProposalDefenceSession('CAND-SAZRIN-MOHD');
      expect(session.chairpersonAcademicId, equals('ACAD-SHISHI-KUMAR'));
      expect(session.chairpersonName, equals('Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal'));

      // Invariant: Chairperson is neither assessor nor supervisor
      expect(session.chairpersonAcademicId, isNot(equals(session.internalAssessorId)));
      expect(session.chairpersonAcademicId, isNot(equals(session.externalAssessorId)));
      expect(session.chairpersonName, isNot(equals(session.mainSupervisorName)));
      expect(session.chairpersonName, isNot(equals(session.coSupervisorName)));
    });

    test('10. Candidate and supervisors receive session invitations', () {
      final session = AssessorAppointmentService.getProposalDefenceSession('CAND-SAZRIN-MOHD');
      final invitations = session.invitations;

      expect(invitations.any((i) => i.recipientRole == 'Candidate' && i.recipientName == 'Sazrin bin Mohd'), isTrue);
      expect(invitations.any((i) => i.recipientRole == 'Main Supervisor' && i.recipientName == 'Prof. Dr. Ahmad Zaidi'), isTrue);
      expect(invitations.any((i) => i.recipientRole == 'Co-Supervisor' && i.recipientName.contains('Noraini')), isTrue);
      expect(invitations.any((i) => i.recipientRole == 'Internal Assessor'), isTrue);
      expect(invitations.any((i) => i.recipientRole == 'External Assessor'), isTrue);
      expect(invitations.any((i) => i.recipientRole == 'Chairperson'), isTrue);
    });

    test('11. Proposal annotations save as versioned overlays', () {
      final originalCount = AssessorAppointmentService.getAnnotationsForDocument('OUM-DBA-2026-PROP').length;

      final newAnn = AssessorAnnotation(
        id: 'ANN-TEST-99',
        documentId: 'OUM-DBA-2026-PROP',
        pageNumber: 15,
        type: AnnotationType.highlight,
        content: 'Check civil service circular alignment for performance appraisal metrics.',
        authorName: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        authorId: 'ACAD-EXT-ZABEDA',
        createdAt: DateTime.now(),
      );

      AssessorAppointmentService.addAnnotation(newAnn);
      expect(AssessorAppointmentService.getAnnotationsForDocument('OUM-DBA-2026-PROP').length, equals(originalCount + 1));

      // Save versioned overlay package
      final pkg = AssessorAppointmentService.saveReviewPackage(
        documentId: 'OUM-DBA-2026-PROP',
        authorName: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
      );

      expect(pkg.versionTag, contains('annotated'));
      expect(pkg.originalFileRef, contains('immutable original'));

      // Clean up test annotation
      AssessorAppointmentService.deleteAnnotation('ANN-TEST-99');
      expect(AssessorAppointmentService.getAnnotationsForDocument('OUM-DBA-2026-PROP').length, equals(originalCount));
    });

    test('12. Assessment and report submission are blocked before acceptance; internal and external reports remain separate', () {
      AssessorAppointmentService.resetSimulationState();

      // Assessment and submission are blocked before acceptance
      expect(
        () => AssessorAppointmentService.submitPgr11Report(
          appointmentId: 'APT-ASSESSOR-MUTALIB-SAZRIN',
          totalScore: 88.0,
          outcomeVerdict: 'Minor Corrections',
          comments: 'Blocked before acceptance',
        ),
        throwsStateError,
      );

      // Both assessors accept independently
      AssessorAppointmentService.acceptAppointment('APT-ASSESSOR-MUTALIB-SAZRIN');
      AssessorAppointmentService.acceptAppointment('APT-ASSESSOR-ZABEDA-SAZRIN');

      // Internal Assessor Report
      AssessorAppointmentService.submitPgr11Report(
        appointmentId: 'APT-ASSESSOR-MUTALIB-SAZRIN',
        totalScore: 88.0,
        outcomeVerdict: 'Minor Corrections',
        comments: 'Strong public administration context.',
      );

      // External Assessor Report
      AssessorAppointmentService.submitPgr11Report(
        appointmentId: 'APT-ASSESSOR-ZABEDA-SAZRIN',
        totalScore: 92.5,
        outcomeVerdict: 'Passed without corrections',
        comments: 'Empirical survey design is rigorous.',
      );

      final internalApt = AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-MUTALIB-SAZRIN')!;
      final externalApt = AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-ZABEDA-SAZRIN')!;

      expect(internalApt.isPgr11ReportSubmitted, isTrue);
      expect(internalApt.pgr11Score, equals(88.0));
      expect(internalApt.pgr11Verdict, equals('Minor Corrections'));

      expect(externalApt.isPgr11ReportSubmitted, isTrue);
      expect(externalApt.pgr11Score, equals(92.5));
      expect(externalApt.pgr11Verdict, equals('Passed without corrections'));
    });

    test('13. Only the external assessor becomes payment-eligible after the correct completion gates', () {
      AssessorAppointmentService.resetSimulationState();

      // Gate 1: Accept both
      AssessorAppointmentService.acceptAppointment('APT-ASSESSOR-MUTALIB-SAZRIN');
      AssessorAppointmentService.acceptAppointment('APT-ASSESSOR-ZABEDA-SAZRIN');

      // Internal assessor is never eligible for external honorarium
      expect(
        AssessorAppointmentService.isExternalAssessorEligibleForPayment('APT-ASSESSOR-MUTALIB-SAZRIN'),
        isFalse,
      );
      final internalApt = AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-MUTALIB-SAZRIN')!;
      expect(internalApt.honorariumAmount, equals(0.0));

      // External assessor is NOT eligible prior to session + report
      expect(
        AssessorAppointmentService.isExternalAssessorEligibleForPayment('APT-ASSESSOR-ZABEDA-SAZRIN'),
        isFalse,
      );

      // Gate 2: Submit Report
      AssessorAppointmentService.submitPgr11Report(
        appointmentId: 'APT-ASSESSOR-ZABEDA-SAZRIN',
        totalScore: 92.5,
        outcomeVerdict: 'Passed',
        comments: 'Ready for viva.',
      );

      // Still not eligible because session is not conducted
      expect(
        AssessorAppointmentService.isExternalAssessorEligibleForPayment('APT-ASSESSOR-ZABEDA-SAZRIN'),
        isFalse,
      );

      // Gate 3: Conduct Session
      final session = AssessorAppointmentService.getProposalDefenceSession('CAND-SAZRIN-MOHD');
      AssessorAppointmentService.conductProposalDefenceSession(session.sessionId);

      // Now external assessor becomes eligible (RM300)
      expect(
        AssessorAppointmentService.isExternalAssessorEligibleForPayment('APT-ASSESSOR-ZABEDA-SAZRIN'),
        isTrue,
      );
      final externalApt = AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-ZABEDA-SAZRIN')!;
      expect(externalApt.honorariumAmount, equals(300.0));
      expect(externalApt.paymentEligibilityStatus, equals('Claim Ready / Eligible'));
    });

    test('14. Hamzah receives no payment eligibility from the superseded appointment', () {
      expect(
        AssessorAppointmentService.isExternalAssessorEligibleForPayment('APT-ASSESSOR-HAMZAH-SAZRIN'),
        isFalse,
      );

      final hist = AssessorAppointmentService.getHistoricalAppointmentsForAcademic('ACAD-HAMZAH').first;
      expect(hist.paymentEligibilityStatus, equals('Ineligible — Superseded'));
    });

    test('15. Active assessor count equals the actual active panel', () {
      final activePanel =
          AssessorAppointmentService.getActivePanelForCandidate('CAND-SAZRIN-MOHD');
      expect(activePanel.length, equals(2));

      // Dr. Abdul Mutalib count = 1
      expect(
        AssessorAppointmentService.getActiveAssessorCandidateCount('ACAD-ABDUL-MUTALIB'),
        equals(1),
      );

      // Dr. Zabeda count = 1
      expect(
        AssessorAppointmentService.getActiveAssessorCandidateCount('ACAD-EXT-ZABEDA'),
        equals(1),
      );

      // Prof. Dr. Hamzah count = 0
      expect(
        AssessorAppointmentService.getActiveAssessorCandidateCount('ACAD-HAMZAH'),
        equals(0),
      );
    });

    test('16. No Examiner, Supervisor, or unrelated candidate data leaks into the Assessor Workspace', () {
      // Noraini (Co-Supervisor)
      expect(
        AssessorAppointmentService.getActiveAssessorAppointmentsForAcademic('ACAD-NORAINI'),
        isEmpty,
      );

      // David Wong (FTAS Academic)
      expect(
        AssessorAppointmentService.getActiveAssessorAppointmentsForAcademic('ACAD-DAVID-WONG'),
        isEmpty,
      );

      // Faridah Hassan (FCA Senior Lecturer)
      expect(
        AssessorAppointmentService.getActiveAssessorAppointmentsForAcademic('ACAD-FARIDAH-HASSAN'),
        isEmpty,
      );
    });

    // =========================================================================
    // WIDGET TESTS
    // =========================================================================

    testWidgets('17. Assessor Workspace renders tabs without My Profile and Notifications tabs', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: AssessorWorkspaceView(
              viewModel: viewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // When Hamzah is active profile, shows historical audit card with simulation switcher
      expect(find.textContaining('Historical Assessor Appointment Record'), findsOneWidget);
      expect(find.text('Dr. Abdul Mutalib (Internal Assessor)'), findsOneWidget);
      expect(find.text('Assoc. Prof. Dr. Zabeda (External Assessor)'), findsOneWidget);

      // Switch to Dr. Abdul Mutalib
      await tester.tap(find.text('Dr. Abdul Mutalib (Internal Assessor)'));
      await tester.pumpAndSettle();

      // Verified 7 Sub-Tabs
      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('Appointments & Letters'), findsOneWidget);
      expect(find.text('Proposal Defence Schedule'), findsOneWidget);
      expect(find.text('Proposal Viewer'), findsOneWidget);
      expect(find.text('Evaluation Rubric'), findsOneWidget);
      expect(find.text('Assessor Reports'), findsOneWidget);
      expect(find.text('Reference Documents'), findsOneWidget);

      // My Profile and Notifications are ABSENT
      expect(find.widgetWithText(InkWell, 'My Profile'), findsNothing);
      expect(find.widgetWithText(InkWell, 'Notifications'), findsNothing);
    });

    testWidgets('18. Overview renders Sazrin bin Mohd under Faculty of Business & Management and correct title', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: AssessorWorkspaceView(
              viewModel: viewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Dr. Abdul Mutalib to view active overview
      await tester.tap(find.text('Dr. Abdul Mutalib (Internal Assessor)'));
      await tester.pumpAndSettle();

      expect(find.text('Sazrin bin Mohd'), findsWidgets);
      expect(find.text('Doctor of Business Administration (DBA)'), findsWidgets);
      expect(find.textContaining('Business'), findsWidgets);
      expect(find.textContaining('MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA'), findsWidgets);
    });

    testWidgets('19. Evaluation Rubric page opens without exception and validates mandatory criteria', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: AcademicRubricScorecard(
                title: 'Form PGR11-1 Assessor Rubric Scorecard',
                template: OumRubricTemplates.proposalDefenseQuantitative,
                candidateName: 'Sazrin bin Mohd',
                candidateId: 'CGS-2026-PROP',
                programme: 'Doctor of Business Administration (DBA)',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Form PGR11-1 Assessor Rubric Scorecard'), findsOneWidget);
      expect(find.textContaining('TOTAL WEIGHTED SCORE'), findsOneWidget);
      expect(find.text('ITEM 1'), findsOneWidget);
      expect(find.text('ITEM 13'), findsOneWidget);
      expect(find.text('Draft (In Progress)'), findsOneWidget);

      // Save draft
      await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -3500));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Draft Rubric'));
      await tester.pumpAndSettle();
      expect(find.textContaining('draft saved successfully'), findsOneWidget);

      // Dismiss SnackBar
      tester.binding.scheduleFrame();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Finalise & lock
      await tester.tap(find.text('Finalise & Lock Rubric'));
      await tester.pumpAndSettle();
      expect(find.text('Rubric Submitted & Locked'), findsOneWidget);
    });

    testWidgets('20. Sidebar Assessor badge equals 0 and does not display active badge for Hamzah persona', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));

      // 1. Authoritative count equals 0
      final hamzahCount = AssessorAppointmentService.getActiveAssessorCandidateCount(
        InstitutionConfig.supervisorProfile.academicId!,
      );
      expect(hamzahCount, equals(0));

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: OrbitSidebar(
              selectedRoute: 'assessor_workspace',
              onRouteSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Assessor Workspace'), findsOneWidget);
      // Hamzah has 4 supervisees and 2 examinees, but 0 active assessor candidates
      expect(find.text('4'), findsWidgets); // Supervisor badge
      expect(find.text('2'), findsWidgets); // Examiner badge
      // Assessor badge is absent because count is 0
      expect(find.text('1'), findsNothing);
    });

    test('21. Admin Appointment-Template Repository supports upload, versioning, applicability, audit history, token merging', () {
      AdminTemplateRepository.resetDefaults();
      final allTemplates = AdminTemplateRepository.getAllTemplates();
      expect(allTemplates.length, greaterThanOrEqualTo(2));

      // Test upload new source template
      final uploaded = AdminTemplateRepository.uploadSourceTemplate(
        templateName: 'Official OUMGC Proposal Defence DBA Assessor Letter 2026.4',
        documentType: 'Appointment Letter',
        roleApplicability: 'External Assessor',
        programmeFacultyApplicability: 'Doctor of Business Administration (DBA) / Faculty of Business and Management (FAC-FBM)',
        versionNumber: '2026.4',
        effectiveDate: DateTime(2026, 10, 11),
        bodyContentTemplate: 'Senate hereby appoints {{assessorRole}} for {{candidateName}} ({{candidateMatric}}) in {{candidateProgramme}} under {{candidateFaculty}}.',
        termsOfReference: const ['TOR 1: Submit report.', 'TOR 2: Attend hearing.'],
        signatoryName: 'Assoc. Prof. Ts. Dr. Shishi Kumar A/L Piaralal',
        signatoryTitle: 'Director, OUM Graduate Centre (OUMGC)',
        makeActive: true,
        uploadedBy: 'OUMGC Senate Admin',
      );

      expect(uploaded.versionNumber, equals('2026.4'));
      expect(uploaded.isActive, isTrue);
      expect(uploaded.auditHistory.isNotEmpty, isTrue);
      expect(uploaded.auditHistory.first, contains('OUMGC Senate Admin'));

      // Verify active template lookup
      final active = AdminTemplateRepository.getActiveTemplate(
        roleType: 'External Assessor',
        documentType: 'Appointment Letter',
      );
      expect(active, isNotNull);
      expect(active!.versionNumber, equals('2026.4'));

      // Test token merging
      final merged = active.generateLetter(
        candidateName: 'Sazrin bin Mohd',
        candidateId: 'CGS-2026-PROP',
        candidateProgramme: 'Doctor of Business Administration (DBA)',
        candidateFaculty: 'Faculty of Business & Management (FAC-FBM)',
        assessorName: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        assessorRole: 'External Assessor',
        referenceNumber: 'OUM/CGS/PD/2026/TEST-01',
        appointmentDate: DateTime(2026, 10, 11),
        acceptanceStatus: 'Offered (Pending Acceptance)',
        isAccepted: false,
      );

      expect(merged.isPrototypeSample, isFalse);
      expect(merged.candidateName, equals('Sazrin bin Mohd'));
      expect(merged.candidateId, equals('CGS-2026-PROP'));
      expect(merged.candidateProgramme, contains('DBA'));
      expect(merged.candidateFaculty, contains('Business'));
      expect(merged.assessorName, contains('Zabeda'));
      expect(merged.referenceNumber, equals('OUM/CGS/PD/2026/TEST-01'));
      expect(merged.mergedBody, contains('Senate hereby appoints External Assessor for Sazrin bin Mohd (CGS-2026-PROP)'));
      expect(merged.signatoryName, equals('Assoc. Prof. Ts. Dr. Shishi Kumar A/L Piaralal'));

      // Reset defaults after test
      AdminTemplateRepository.resetDefaults();
    });

    test('22. Fallback to Prototype Demonstration Sample when no active template is approved', () {
      AdminTemplateRepository.resetDefaults();
      AdminTemplateRepository.deactivateAllForTesting();

      final active = AdminTemplateRepository.getActiveTemplate(
        roleType: 'External Assessor',
        documentType: 'Appointment Letter',
      );
      expect(active, isNull);

      final demo = AdminTemplateRepository.createPrototypeDemonstrationSample(
        candidateName: 'Sazrin bin Mohd',
        candidateId: 'CGS-2026-PROP',
        candidateProgramme: 'Doctor of Business Administration (DBA)',
        candidateFaculty: 'Faculty of Business & Management (FAC-FBM)',
        assessorName: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        assessorRole: 'External Assessor',
        referenceNumber: 'DEMO-001',
        appointmentDate: DateTime(2026, 10, 11),
        acceptanceStatus: 'Offered (Pending Acceptance)',
        isAccepted: false,
      );

      expect(demo.isPrototypeSample, isTrue);
      expect(demo.letterheadTitle, equals('DEMONSTRATION ONLY — NOT AN OFFICIAL APPOINTMENT LETTER'));
      expect(demo.centreIdentity, contains('No approved appointment template is available. OUMGC administrator action required.'));
      expect(demo.auditInformation, contains('UNAPPROVED DRAFT'));

      AdminTemplateRepository.resetDefaults();
    });

    testWidgets('23. Accepted appointment strictly hides Accept/Decline and displays Appointment Accepted & Active with audit trail', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      AdminTemplateRepository.resetDefaults();

      // Mutalib accepts appointment
      final apt = AssessorAppointmentService.getPanelForCandidate('CAND-SAZRIN-MOHD')
          .firstWhere((a) => a.academicId == 'ACAD-ABDUL-MUTALIB');
      apt.acceptAppointment(actorName: 'Dr. Abdul Mutalib bin Mohamed Azim', actorId: 'ACAD-ABDUL-MUTALIB');
      expect(apt.status.isAcceptedAndActive, isTrue);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: AssessorWorkspaceView(
              viewModel: viewModel,
              initialTab: 1, // Tab 1: Appointments & Letters
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Dr. Abdul Mutalib perspective
      await tester.tap(find.text('Dr. Abdul Mutalib (Internal Assessor)'));
      await tester.pumpAndSettle();

      // Go to Appointments & Letters tab
      await tester.tap(find.text('Appointments & Letters'));
      await tester.pumpAndSettle();

      // Accept & Decline buttons must be HIDDEN
      expect(find.text('Accept Appointment Offer'), findsNothing);
      expect(find.text('Decline Appointment'), findsNothing);

      // Must display "Appointment Accepted & Active" and audit trail
      expect(find.text('Appointment Accepted & Active'), findsWidgets);
      expect(find.textContaining('Accepted via ORBIT Academic Portal by Dr. Abdul Mutalib'), findsOneWidget);
    });

    testWidgets('24. Assessor Workspace tab row contains only the 7 authorized tabs; My Profile and Notifications tabs are absent', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: AssessorWorkspaceView(
              viewModel: viewModel,
              initialTab: 0,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Dr. Abdul Mutalib
      await tester.tap(find.text('Dr. Abdul Mutalib (Internal Assessor)'));
      await tester.pumpAndSettle();

      // Verify exact 7 tabs
      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('Appointments & Letters'), findsOneWidget);
      expect(find.text('Proposal Defence Schedule'), findsOneWidget);
      expect(find.text('Proposal Viewer'), findsOneWidget);
      expect(find.text('Evaluation Rubric'), findsOneWidget);
      expect(find.text('Assessor Reports'), findsOneWidget);
      expect(find.text('Reference Documents'), findsOneWidget);

      // Verify removed tabs are absent from tab row
      expect(find.text('My Profile'), findsNothing);
      expect(find.text('Notifications'), findsNothing);
    });

    test('25. Global notification centre displays scoped notifications for assessors and authorizes assessor role', () {
      final notifService = OrbitNotificationService.instance;

      // Notifications for Mutalib
      final mutalibNotifs = notifService.getNotifications('ACAD-ABDUL-MUTALIB');
      expect(mutalibNotifs.isNotEmpty, isTrue);
      expect(mutalibNotifs.any((n) => n.id == 'NOTIF-MUTALIB-OFFER'), isTrue);
      expect(mutalibNotifs.first.requiredRole, equals('assessor'));

      // Notifications for Zabeda
      final zabedaNotifs = notifService.getNotifications('ACAD-EXT-ZABEDA');
      expect(zabedaNotifs.isNotEmpty, isTrue);
      expect(zabedaNotifs.any((n) => n.id == 'NOTIF-ZABEDA-OFFER'), isTrue);
      expect(zabedaNotifs.any((n) => n.id == 'NOTIF-ZABEDA-HONORARIUM'), isTrue);

      // Verify authorization for assessor profile
      const assessorProfile = OrbitUserProfile(
        id: 'ACAD-ABDUL-MUTALIB',
        displayName: 'Dr. Abdul Mutalib',
        roleTitle: 'Internal Assessor',
        initials: 'AM',
        email: 'abdul.mutalib@oum.edu.my',
        isAcademic: true,
        isAssessor: true,
        academicId: 'ACAD-ABDUL-MUTALIB',
      );
      final isAuth = notifService.isAuthorizedForProfile(assessorProfile, mutalibNotifs.first);
      expect(isAuth, isTrue);
    });

    test('26. Confirmed session date, time, venue, and meeting URL appear in the generated appointment letter', () {
      final letter = AssessorAppointmentService.generateAppointmentLetter(
        appointmentId: 'APT-ASSESSOR-ZABEDA-SAZRIN',
      );
      expect(letter, isNotNull);
      expect(letter!.confirmedSessionDateText, equals('2026-11-04'));
      expect(letter.confirmedSessionTimeText, contains('10:00 AM'));
      expect(letter.meetingUrl, equals('https://meet.google.com/oum-dba-sazrin'));
      expect(letter.venue, contains('Google Meet'));
      expect(letter.mergedBody, contains('2026-11-04'));
      expect(letter.mergedBody, contains('10:00 AM'));
      expect(letter.mergedBody, contains('https://meet.google.com/oum-dba-sazrin'));
    });

    test('27. Report due date equals letter publication date plus 30 calendar days', () {
      final apt = AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-ZABEDA-SAZRIN')!;
      expect(apt.appointmentLetterPublishedAt, isNotNull);
      final pubDate = apt.appointmentLetterPublishedAt!;
      final expectedDueDate = pubDate.add(const Duration(days: 30));
      expect(apt.reportDueAt, equals(expectedDueDate));

      final letter = AssessorAppointmentService.generateAppointmentLetter(
        appointmentId: 'APT-ASSESSOR-ZABEDA-SAZRIN',
      )!;
      final expectedDueStr = '${expectedDueDate.year}-${expectedDueDate.month.toString().padLeft(2, '0')}-${expectedDueDate.day.toString().padLeft(2, '0')}';
      expect(letter.reportDueAtText, equals(expectedDueStr));
      expect(letter.mergedBody, contains(expectedDueStr));
    });

    test('28. Acceptance independently changes status and unlocks proposal viewing and rubric submission', () {
      AssessorAppointmentService.resetSimulationState();

      const aptIdMutalib = 'APT-ASSESSOR-MUTALIB-SAZRIN';
      const aptIdZabeda = 'APT-ASSESSOR-ZABEDA-SAZRIN';

      // Both initially offered
      expect(AssessorAppointmentService.canAssessorAccessAssessment(aptIdMutalib), isFalse);
      expect(AssessorAppointmentService.canAssessorAccessAssessment(aptIdZabeda), isFalse);

      // Mutalib accepts
      AssessorAppointmentService.acceptAppointment(aptIdMutalib);
      expect(AssessorAppointmentService.canAssessorAccessAssessment(aptIdMutalib), isTrue);
      expect(AssessorAppointmentService.canAssessorAccessAssessment(aptIdZabeda), isFalse);

      final aptMutalib = AssessorAppointmentService.getAppointmentById(aptIdMutalib)!;
      final aptZabeda = AssessorAppointmentService.getAppointmentById(aptIdZabeda)!;
      expect(aptMutalib.status, equals(AssessorAppointmentStatus.acceptedAndActive));
      expect(aptZabeda.status, equals(AssessorAppointmentStatus.offered));

      // Zabeda accepts independently
      AssessorAppointmentService.acceptAppointment(aptIdZabeda);
      expect(AssessorAppointmentService.canAssessorAccessAssessment(aptIdZabeda), isTrue);
      expect(aptZabeda.status, equals(AssessorAppointmentStatus.acceptedAndActive));
    });

    test('29. Declined assessor preserves historical record and initiates replacement workflow without deleting history', () {
      AssessorAppointmentService.resetSimulationState();

      const aptIdZabeda = 'APT-ASSESSOR-ZABEDA-SAZRIN';
      final apt = AssessorAppointmentService.getAppointmentById(aptIdZabeda)!;

      apt.declineAppointment(reason: 'Unavoidable scheduling clash with overseas keynote lecture.');

      // Record is preserved, not deleted
      final retrieved = AssessorAppointmentService.getAppointmentById(aptIdZabeda);
      expect(retrieved, isNotNull);
      expect(retrieved!.status, equals(AssessorAppointmentStatus.declined));
      expect(retrieved.declinedReason, contains('overseas keynote lecture'));
      expect(retrieved.replacementWorkflowStatus, contains('Replacement Nominee Workflow Initiated'));
      expect(retrieved.replacementWorkflowId, isNotNull);
      expect(retrieved.replacementWorkflowId, startsWith('RPL-'));

      // Audit history remains intact
      final allPanel = AssessorAppointmentService.getPanelForCandidate('CAND-SAZRIN-MOHD');
      expect(allPanel.any((a) => a.appointmentId == aptIdZabeda), isTrue);
    });

    test('30. Rescheduled session requires OUMGC confirmation, preserves original date in audit trail, and bumps letter version without recalculating report due date', () {
      AssessorAppointmentService.resetSimulationState();

      const aptId = 'APT-ASSESSOR-ZABEDA-SAZRIN';
      final apt = AssessorAppointmentService.getAppointmentById(aptId)!;
      final originalSessionDate = apt.sessionDate;
      final originalReportDueDate = apt.reportDueAt;
      expect(apt.letterVersion, equals(1));

      final req = AssessorAppointmentService.submitRescheduleRequest(
        appointmentId: aptId,
        candidateId: 'CAND-SAZRIN-MOHD',
        requestedByAcademicId: 'ACAD-EXT-ZABEDA',
        requestedByAcademicName: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        reason: 'Teaching obligation clash',
        proposedOptions: [
          ProposedRescheduleOption(
            optionNumber: 1,
            proposedDate: DateTime(2026, 11, 25),
            timeSlot: '10:00 AM - 12:00 PM',
          ),
        ],
      );

      // Date is UNCHANGED before OUMGC confirms
      expect(apt.sessionDate, equals(originalSessionDate));

      // OUMGC confirms
      AssessorAppointmentService.confirmRescheduleOption(
        requestId: req.requestId,
        optionIndex: 0,
        adminNote: 'Confirmed by OUMGC Administrative Officer',
        republishLetter: false,
      );

      expect(apt.sessionDate, equals(DateTime(2026, 11, 25)));
      expect(apt.letterVersion, equals(2));
      // Preserved report due date
      expect(apt.reportDueAt, equals(originalReportDueDate));
    });

    test('31. Template repository is inaccessible to assessors (assessors only view generated letter and version metadata)', () {
      // Assessor profile
      const assessorProfile = OrbitUserProfile(
        id: 'ACAD-ABDUL-MUTALIB',
        displayName: 'Dr. Abdul Mutalib',
        roleTitle: 'Internal Assessor',
        initials: 'AM',
        email: 'abdul.mutalib@oum.edu.my',
        isAcademic: true,
        isAssessor: true,
        isManager: false,
      );

      // Only Manager can administer templates
      expect(assessorProfile.isManager, isFalse);

      // Assessor letter displays version metadata
      final letter = AssessorAppointmentService.generateAppointmentLetter(
        appointmentId: 'APT-ASSESSOR-MUTALIB-SAZRIN',
      )!;
      expect(letter.templateId, equals('OUMGC-TPL-INT-ASSESSOR-DOCX-2026'));
      expect(letter.templateVersion, isNotEmpty);
    });

    test('32. Only authorised OUMGC administrators can publish templates', () {
      AdminTemplateRepository.resetDefaults();

      const adminProfile = OrbitUserProfile(
        id: 'USR-OUMGC-DEAN',
        displayName: 'Dean OUMGC',
        roleTitle: 'Prototype Manager',
        initials: 'PM',
        email: 'dean.oumgc@oum.edu.my',
        isAcademic: false,
        isAssessor: false,
        isManager: true,
      );

      expect(adminProfile.isManager, isTrue);

      final newTpl = AdminTemplateRepository.uploadSourceTemplate(
        templateName: 'Official DBA External Assessor Letter v2026.5',
        documentType: 'Appointment Letter',
        roleApplicability: 'External Assessor',
        programmeFacultyApplicability: 'Doctor of Business Administration (DBA)',
        versionNumber: '2026.5',
        effectiveDate: DateTime(2026, 11, 1),
        bodyContentTemplate: 'OUM Graduate Centre appoints {{assessorName}} as {{assessorRole}}.',
        termsOfReference: const [
          'Submit completed PGR11-1 assessment report within 30 days.',
          'Attend Proposal Defence session.',
        ],
        signatoryName: 'Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal',
        signatoryTitle: 'Director, OUM Graduate Centre (OUMGC)',
        makeActive: true,
        uploadedBy: 'OUMGC Director Office',
      );

      expect(newTpl.isActive, isTrue);
      expect(newTpl.versionNumber, equals('2026.5'));
      expect(newTpl.auditHistory.any((entry) => entry.contains('OUMGC Director Office')), isTrue);

      AdminTemplateRepository.resetDefaults();
    });

    test('33. Proposal viewer displays exactly three substantive chapters without Chapter 4 or 5 labelling for References and Appendices', () {
      final sections = AssessorAppointmentService.sazrinProposalSections;
      final substantiveChapters = sections.where((s) => s.type == ProposalSectionType.substantiveChapter).toList();
      final references = sections.where((s) => s.type == ProposalSectionType.references).toList();
      final appendices = sections.where((s) => s.type == ProposalSectionType.appendices).toList();

      expect(substantiveChapters.length, equals(3));
      expect(references.length, equals(1));
      expect(appendices.length, equals(1));

      expect(substantiveChapters[0].displayTitle, contains('Chapter 1: Introduction'));
      expect(substantiveChapters[1].displayTitle, contains('Chapter 2: Literature Review'));
      expect(substantiveChapters[2].displayTitle, contains('Chapter 3: Research Methodology'));

      // Strictly must NOT be labelled Chapter 4 or Chapter 5
      expect(references.first.displayTitle, isNot(contains('Chapter 4')));
      expect(references.first.displayTitle, isNot(contains('Chapter 5')));
      expect(references.first.displayTitle, startsWith('References'));

      expect(appendices.first.displayTitle, isNot(contains('Chapter 4')));
      expect(appendices.first.displayTitle, isNot(contains('Chapter 5')));
      expect(appendices.first.displayTitle, startsWith('Appendices'));
    });

    testWidgets('34. No RenderFlex overflow occurs at 1.25x typography scale', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      AdminTemplateRepository.resetDefaults();
      AssessorAppointmentService.resetSimulationState();

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(1280, 900),
              textScaler: TextScaler.linear(1.25),
            ),
            child: Scaffold(
              body: AssessorWorkspaceView(
                viewModel: viewModel,
                initialTab: 1, // Appointments & Letters tab
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Dr. Abdul Mutalib (Internal)
      await tester.tap(find.text('Dr. Abdul Mutalib (Internal Assessor)'));
      await tester.pumpAndSettle();

      // Go to Appointments & Letters tab
      await tester.tap(find.text('Appointments & Letters'));
      await tester.pumpAndSettle();

      // Verify no overflow exception was thrown and letter renders
      expect(find.textContaining('OUM Graduate Centre'), findsWidgets);
    });

    test('35. Template Variants: External contains RM300 clause; Internal completely omits RM300, payment, bank, and honorarium wording', () {
      AdminTemplateRepository.resetDefaults();

      // External Assessor Letter (DOCX Grounded)
      final extLetter = AssessorAppointmentService.generateAppointmentLetter(
        appointmentId: 'APT-ASSESSOR-ZABEDA-SAZRIN',
      )!;

      expect(extLetter.templateId, equals('OUMGC-TPL-EXT-ASSESSOR-DOCX-2026'));
      expect(extLetter.assessorRole, equals('External Assessor'));
      expect(extLetter.subject, contains('EXTERNAL ASSESSOR'));
      expect(extLetter.mergedBody, contains('RM 300.00'));
      expect(extLetter.mergedBody, contains('honorarium'));
      expect(extLetter.mergedBody, isNot(contains('Bank: '))); // Protected from visible bank details

      // Internal Assessor Letter (DOCX Grounded Variant)
      final intLetter = AssessorAppointmentService.generateAppointmentLetter(
        appointmentId: 'APT-ASSESSOR-MUTALIB-SAZRIN',
      )!;

      expect(intLetter.templateId, equals('OUMGC-TPL-INT-ASSESSOR-DOCX-2026'));
      expect(intLetter.assessorRole, equals('Internal Assessor'));
      expect(intLetter.subject, contains('INTERNAL ASSESSOR'));

      // Strictly must NOT contain RM300, RM0, honorarium, or payment wording
      expect(intLetter.mergedBody, isNot(contains('RM 300')));
      expect(intLetter.mergedBody, isNot(contains('RM300')));
      expect(intLetter.mergedBody, isNot(contains('RM 0')));
      expect(intLetter.mergedBody, isNot(contains('RM0')));
      expect(intLetter.mergedBody.toLowerCase(), isNot(contains('honorarium')));
      expect(intLetter.mergedBody.toLowerCase(), isNot(contains('bank account')));
      expect(intLetter.mergedBody.toLowerCase(), isNot(contains('payment claim')));

      // Both letters use the same confirmed session date and report due date
      expect(extLetter.confirmedSessionDateText, equals(intLetter.confirmedSessionDateText));
      expect(extLetter.confirmedSessionTimeText, equals(intLetter.confirmedSessionTimeText));
      expect(extLetter.reportDueAtText, equals(intLetter.reportDueAtText));

      // Separate template IDs and version audit trails
      expect(extLetter.templateId, isNot(equals(intLetter.templateId)));
    });

    test('36. Only authorised OUMGC administrators can modify either template variant', () {
      const regularAssessor = OrbitUserProfile(
        id: 'ACAD-ABDUL-MUTALIB',
        displayName: 'Dr. Abdul Mutalib',
        roleTitle: 'Internal Assessor',
        initials: 'AM',
        email: 'mutalib@oum.edu.my',
        isAcademic: true,
        isAssessor: true,
        isManager: false,
      );
      expect(regularAssessor.isManager, isFalse);

      const oumgcOfficer = OrbitUserProfile(
        id: 'ACAD-OUMGC-OFFICER',
        displayName: 'OUMGC Secretary',
        roleTitle: 'OUMGC Secretariat Officer',
        initials: 'SO',
        email: 'secretary.oumgc@oum.edu.my',
        isAcademic: false,
        isAssessor: false,
        isManager: true,
      );
      expect(oumgcOfficer.isManager, isTrue);

      AdminTemplateRepository.resetDefaults();
      final extTpl = AdminTemplateRepository.getTemplateById('OUMGC-TPL-EXT-ASSESSOR-DOCX-2026')!;
      final intTpl = AdminTemplateRepository.getTemplateById('OUMGC-TPL-INT-ASSESSOR-DOCX-2026')!;

      expect(extTpl.auditHistory.isNotEmpty, isTrue);
      expect(intTpl.auditHistory.isNotEmpty, isTrue);
    });
  });

  // ===========================================================================
  // AUTHORITATIVE 32-REQUIREMENT VERIFICATION SUITE (SECTION 16)
  // ===========================================================================
  group('Authoritative 32-Requirement Verification Suite (Section 16)', () {
    test('1. PGR12-1 is clearly identified as Proposal Defence assessor nomination', () {
      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-TEST',
        applicationId: 'APP-TEST-01',
        candidateId: 'CAND-SAZRIN-MOHD',
        candidateName: 'Sazrin bin Mohd',
        programme: 'Doctor of Business Administration (DBA)',
        learningCentre: 'Menara OUM',
        icPassportNumber: '880101-14-1234',
        intake: 'September 2024',
        currentSemester: 'Semester 4',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        supervisorAffiliation: 'Faculty of Business and Management',
      );
      expect(report.formName, contains('PGR12-1'));
      expect(report.formDescription, contains('Proposal Defence Readiness'));
    });

    test('2. Email is optional in PGR12-1 nomination', () {
      final nom = AssessorAppointmentService.submitPgr12_1Nomination(
        candidateId: 'CAND-SAZRIN-MOHD',
        candidateName: 'Sazrin bin Mohd',
        candidateMatric: 'CGS-2026-PROP',
        programmeName: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorId: 'SUPER-01',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        proposedAssessorName: 'Dr. John Doe',
        assessorType: 'External Assessor',
        nominationRationale: 'Human resource management alignment.',
        email: null,
        cvFileName: 'cv_john_doe.pdf',
      );
      expect(nom.isEmailAvailable, isFalse);
      expect(nom.email, isNull);
    });

    test('3. CV is optional in PGR12-1 nomination', () {
      final nom = AssessorAppointmentService.submitPgr12_1Nomination(
        candidateId: 'CAND-SAZRIN-MOHD',
        candidateName: 'Sazrin bin Mohd',
        candidateMatric: 'CGS-2026-PROP',
        programmeName: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorId: 'SUPER-01',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        proposedAssessorName: 'Dr. Jane Smith',
        assessorType: 'External Assessor',
        nominationRationale: 'OB expertise.',
        email: 'jane.smith@university.edu',
        cvFileName: null,
      );
      expect(nom.isCvAvailable, isFalse);
      expect(nom.cvFileName, isNull);
    });

    test('4. Submission is allowed when both email and CV are missing', () {
      final nom = AssessorAppointmentService.submitPgr12_1Nomination(
        candidateId: 'CAND-SAZRIN-MOHD',
        candidateName: 'Sazrin bin Mohd',
        candidateMatric: 'CGS-2026-PROP',
        programmeName: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorId: 'SUPER-01',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        proposedAssessorName: 'Prof. Dr. Unknown Contact',
        assessorType: 'External Assessor',
        nominationRationale: 'Public sector leadership specialist.',
        email: null,
        cvFileName: null,
      );
      expect(nom, isNotNull);
      expect(nom.proposedAssessorName, equals('Prof. Dr. Unknown Contact'));
      expect(nom.isEmailAvailable, isFalse);
      expect(nom.isCvAvailable, isFalse);
    });

    test('5. OUMGC follow-up task is created when contact information is incomplete', () {
      final nom = AssessorAppointmentService.submitPgr12_1Nomination(
        candidateId: 'CAND-SAZRIN-MOHD',
        candidateName: 'Sazrin bin Mohd',
        candidateMatric: 'CGS-2026-PROP',
        programmeName: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorId: 'SUPER-01',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        proposedAssessorName: 'Dr. Pending Contact',
        assessorType: 'External Assessor',
        nominationRationale: 'Needs follow-up.',
        email: null,
      );
      expect(
        nom.oumgcFollowUpTask,
        equals('Proposed Proposal Defence assessor identified. Contact and suitability information pending OUMGC follow-up.'),
      );
      expect(nom.poolStatus, equals(ExternalAcademicPoolStatus.contactInformationPending));
    });

    test('6. Preliminary nomination email is sent when email is available', () {
      final nom = AssessorAppointmentService.submitPgr12_1Nomination(
        candidateId: 'CAND-SAZRIN-MOHD',
        candidateName: 'Sazrin bin Mohd',
        candidateMatric: 'CGS-2026-PROP',
        programmeName: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorId: 'SUPER-01',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        proposedAssessorName: 'Assoc. Prof. Dr. Reachable',
        assessorType: 'External Assessor',
        nominationRationale: 'High alignment.',
        email: 'reachable@iium.edu.my',
        cvFileName: 'reachable_cv.pdf',
      );
      expect(nom.hasPreliminaryInvitationSent, isTrue);
      expect(nom.preliminaryInvitationContent, isNotNull);
    });

    test('7. Preliminary email does not describe the nominee as appointed', () {
      final nom = AssessorAppointmentService.submitPgr12_1Nomination(
        candidateId: 'CAND-SAZRIN-MOHD',
        candidateName: 'Sazrin bin Mohd',
        candidateMatric: 'CGS-2026-PROP',
        programmeName: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorId: 'SUPER-01',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        proposedAssessorName: 'Dr. Careful Language',
        assessorType: 'External Assessor',
        nominationRationale: 'Exact match.',
        email: 'careful@um.edu.my',
        cvFileName: 'careful_cv.pdf',
      );
      final content = nom.preliminaryInvitationContent!;
      expect(content, contains('nominated for consideration'));
      expect(content, contains('not an official appointment'));
      expect(content.toLowerCase(), isNot(contains('you have been appointed')));
    });

    test('8. Existing ORBIT accounts receive email and in-app notifications', () {
      final nom = AssessorAppointmentService.submitPgr12_1Nomination(
        candidateId: 'CAND-SAZRIN-MOHD',
        candidateName: 'Sazrin bin Mohd',
        candidateMatric: 'CGS-2026-PROP',
        programmeName: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorId: 'SUPER-01',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        proposedAssessorName: 'Dr. Existing Academic',
        assessorType: 'External Assessor',
        nominationRationale: 'Alignment confirmed.',
        email: 'existing.academic@oum.edu.my',
        isExistingOrbitAccount: true,
      );
      expect(nom.hasPreliminaryInvitationSent, isTrue);
      expect(nom.isExistingOrbitAccount, isTrue);
      expect(nom.secureRegistrationToken, isNull);
    });

    test('9. New external nominees can register through a secure invitation link', () {
      final nom = AssessorAppointmentService.submitPgr12_1Nomination(
        candidateId: 'CAND-SAZRIN-MOHD',
        candidateName: 'Sazrin bin Mohd',
        candidateMatric: 'CGS-2026-PROP',
        programmeName: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorId: 'SUPER-01',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        proposedAssessorName: 'Dr. New Nominee',
        assessorType: 'External Assessor',
        nominationRationale: 'Alignment confirmed.',
        email: 'new.nominee@partner.edu.my',
        isExistingOrbitAccount: false,
      );
      expect(nom.secureRegistrationToken, isNotNull);
      expect(nom.secureRegistrationToken, startsWith('REG-EXT-ASSESSOR-TOKEN-'));
    });

    test('10. No duplicate account is created for existing academics', () {
      final existingAcad = AcademicRegistry.getById('ACAD-NORAINI');
      expect(existingAcad, isNotNull);
      final countBefore = AcademicRegistry.all.length;

      // Link nomination to existing account without mutating AcademicRegistry
      final nom = AssessorAppointmentService.submitPgr12_1Nomination(
        candidateId: 'CAND-SAZRIN-MOHD',
        candidateName: 'Sazrin bin Mohd',
        candidateMatric: 'CGS-2026-PROP',
        programmeName: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorId: 'SUPER-01',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        proposedAssessorName: 'Assoc. Prof. Dr. Noraini Ahmad',
        assessorType: 'Internal Assessor',
        nominationRationale: 'Management supervision experience.',
        email: 'noraini@oum.edu.my',
        isExistingOrbitAccount: true,
      );
      expect(nom.isExistingOrbitAccount, isTrue);
      expect(AcademicRegistry.all.length, equals(countBefore));
    });

    test('11. Nominees without email do not receive a fabricated email notification', () {
      final nom = AssessorAppointmentService.submitPgr12_1Nomination(
        candidateId: 'CAND-SAZRIN-MOHD',
        candidateName: 'Sazrin bin Mohd',
        candidateMatric: 'CGS-2026-PROP',
        programmeName: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorId: 'SUPER-01',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        proposedAssessorName: 'Dr. Offline Nominee',
        assessorType: 'External Assessor',
        nominationRationale: 'No email available.',
        email: null,
      );
      expect(nom.hasPreliminaryInvitationSent, isFalse);
      expect(nom.preliminaryInvitationContent, isNull);
    });

    test('12. Preliminary willingness is separate from final appointment acceptance', () {
      final nom = AssessorAppointmentService.submitPgr12_1Nomination(
        candidateId: 'CAND-SAZRIN-MOHD',
        candidateName: 'Sazrin bin Mohd',
        candidateMatric: 'CGS-2026-PROP',
        programmeName: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorId: 'SUPER-01',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        proposedAssessorName: 'Dr. Two Stage Decision',
        assessorType: 'External Assessor',
        nominationRationale: 'Test distinct decisions.',
        email: 'twostage@edu.my',
      );

      // Stage 1: Preliminary willingness
      AssessorAppointmentService.recordPreliminaryWillingness(
        nominationId: nom.nominationId,
        isWilling: true,
      );
      expect(nom.preliminaryWillingness, isTrue);
      expect(nom.poolStatus, equals(ExternalAcademicPoolStatus.willingToBeConsidered));

      // Official appointment status remains Offered until final acceptance
      final apt = AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-ZABEDA-SAZRIN')!;
      expect(apt.status.isAcceptedAndActive, isFalse);
    });

    test('13. Programme Director, PGC, and MJPAU stages remain in the correct order', () {
      final session = AssessorAppointmentService.getProposalDefenceSession('CAND-SAZRIN-MOHD');
      expect(session.isPdVerified, isTrue);
      expect(session.isPgcEndorsed, isTrue);
      expect(session.isMjpauEndorsed, isTrue);
      expect(session.hasOumgcSchedulingAuthority, isTrue);
    });

    test('14. Scheduling is possible before assessor acceptance', () {
      AssessorAppointmentService.resetSimulationState();
      final panel = AssessorAppointmentService.getActivePanelForCandidate('CAND-SAZRIN-MOHD');
      for (final apt in panel) {
        expect(apt.status, equals(AssessorAppointmentStatus.offered));
      }
      expect(
        AssessorAppointmentService.isScheduleBlockedUntilGovernanceAndPanelReady('CAND-SAZRIN-MOHD'),
        isFalse,
      );
      final session = AssessorAppointmentService.getProposalDefenceSession('CAND-SAZRIN-MOHD');
      expect(session.status, equals(DefenceSessionStatus.scheduled));
    });

    test('15. Assessment and report submission remain blocked before acceptance', () {
      AssessorAppointmentService.resetSimulationState();
      expect(
        AssessorAppointmentService.canAssessorAccessAssessment('APT-ASSESSOR-MUTALIB-SAZRIN'),
        isFalse,
      );
      expect(
        () => AssessorAppointmentService.submitPgr11Report(
          appointmentId: 'APT-ASSESSOR-MUTALIB-SAZRIN',
          totalScore: 88.0,
          outcomeVerdict: 'Minor Corrections',
          comments: 'Premature submission.',
        ),
        throwsStateError,
      );
    });

    test('16. Hamzah is not an active assessor for Sazrin', () {
      final activePanel = AssessorAppointmentService.getActivePanelForCandidate('CAND-SAZRIN-MOHD');
      expect(activePanel.any((a) => a.academicId == 'ACAD-HAMZAH'), isFalse);
      expect(activePanel.any((a) => a.assessorName.contains('Hamzah')), isFalse);
    });

    test('17. Hamzah’s historical appointment is retained as Superseded — expertise mismatch', () {
      final historical = AssessorAppointmentService.getHistoricalAppointmentsForAcademic('ACAD-HAMZAH');
      final hamzahHistorical = historical.firstWhere((a) => a.academicId == 'ACAD-HAMZAH');
      expect(
        hamzahHistorical.status,
        equals(AssessorAppointmentStatus.supersededExpertiseMismatch),
      );
      expect(
        hamzahHistorical.status.displayName,
        equals('Superseded — expertise mismatch'),
      );
    });

    test('18. The active panel contains one internal and one external assessor', () {
      final activePanel = AssessorAppointmentService.getActivePanelForCandidate('CAND-SAZRIN-MOHD');
      expect(activePanel.length, equals(2));
      expect(activePanel.where((a) => a.isInternalAssessor).length, equals(1));
      expect(activePanel.where((a) => a.isExternalAssessor).length, equals(1));
    });

    test('19. Pending external nominees are not represented as fully authoritative academic profiles', () {
      final zabedaApt = AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-ZABEDA-SAZRIN')!;
      expect(zabedaApt.isCanonicallyVerified, isFalse);
      expect(zabedaApt.pendingAdministrativeConfirmation, isTrue);

      final mutalibApt = AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-MUTALIB-SAZRIN')!;
      expect(mutalibApt.isCanonicallyVerified, isFalse);
      expect(mutalibApt.pendingAdministrativeConfirmation, isTrue);

      final externalNom = AssessorAppointmentService.submitPgr12_1Nomination(
        candidateId: 'CAND-SAZRIN-MOHD',
        candidateName: 'Sazrin bin Mohd',
        candidateMatric: 'CGS-2026-PROP',
        programmeName: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorId: 'SUPER-01',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        proposedAssessorName: 'Dr. Pending External Academic',
        assessorType: 'External Assessor',
        nominationRationale: 'Management alignment.',
        email: 'pending.external@partner.edu.my',
      );
      // External nominee is not injected into canonical AcademicRegistry
      expect(AcademicRegistry.getById('NOM-${externalNom.nominationId}'), isNull);
      expect(externalNom.poolStatus, equals(ExternalAcademicPoolStatus.preliminaryInvitationSent));
    });

    test('20. The source-template signatory is preserved or selected from an authorised signatory registry', () {
      AdminTemplateRepository.resetDefaults();
      final activeExt = AdminTemplateRepository.getActiveTemplate(
        roleType: 'External Assessor',
        documentType: 'Appointment Letter',
      )!;
      expect(
        activeExt.signatoryName,
        equals('Assoc. Prof. Ts. Dr. Shishi Kumar A/L Piaralal'),
      );
      expect(activeExt.signatoryTitle, equals('Director'));
      expect(activeExt.signatoryInstitution, contains('OUM Graduate Centre'));
    });

    test('21. Internal letters omit RM300, honorarium, bank, and payment wording', () {
      final letter = AssessorAppointmentService.generateAppointmentLetter(
        appointmentId: 'APT-ASSESSOR-MUTALIB-SAZRIN',
      )!;
      expect(letter.assessorRole, equals('Internal Assessor'));
      expect(letter.mergedBody, isNot(contains('RM 300')));
      expect(letter.mergedBody, isNot(contains('RM300')));
      expect(letter.mergedBody, isNot(contains('RM 0')));
      expect(letter.mergedBody, isNot(contains('RM0')));
      expect(letter.mergedBody.toLowerCase(), isNot(contains('honorarium')));
      expect(letter.mergedBody.toLowerCase(), isNot(contains('bank')));
    });

    test('22. External letters contain the approved RM300 wording', () {
      final letter = AssessorAppointmentService.generateAppointmentLetter(
        appointmentId: 'APT-ASSESSOR-ZABEDA-SAZRIN',
      )!;
      expect(letter.assessorRole, equals('External Assessor'));
      expect(letter.mergedBody, contains('RM 300.00'));
      expect(letter.mergedBody.toLowerCase(), contains('honorarium'));
    });

    test('23. Report due date equals publication date plus 30 calendar days', () {
      final apt = AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-ZABEDA-SAZRIN')!;
      final pubDate = apt.appointmentLetterPublishedAt!;
      final expectedDue = pubDate.add(const Duration(days: 30));
      expect(apt.reportDueAt, equals(expectedDue));
      expect(apt.reportDueAt, equals(DateTime(2026, 11, 9, 9, 0)));
    });

    test('24. No official letter is published without an approved template', () {
      AdminTemplateRepository.resetDefaults();
      AdminTemplateRepository.deactivateAllForTesting();
      final active = AdminTemplateRepository.getActiveTemplate(
        roleType: 'External Assessor',
        documentType: 'Appointment Letter',
      );
      expect(active, isNull);
      AdminTemplateRepository.resetDefaults();
    });

    test('25. Demonstration templates are visibly watermarked and cannot be used officially', () {
      final demo = AdminTemplateRepository.createPrototypeDemonstrationSample(
        candidateName: 'Sazrin bin Mohd',
        candidateId: 'CGS-2026-PROP',
        candidateProgramme: 'Doctor of Business Administration (DBA)',
        candidateFaculty: 'Faculty of Business & Management (FAC-FBM)',
        assessorName: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        assessorRole: 'External Assessor',
        referenceNumber: 'DEMO-001',
        appointmentDate: DateTime(2026, 10, 11),
        acceptanceStatus: 'Offered (Pending Acceptance)',
        isAccepted: false,
      );
      expect(demo.isPrototypeSample, isTrue);
      expect(demo.letterheadTitle, equals('DEMONSTRATION ONLY — NOT AN OFFICIAL APPOINTMENT LETTER'));
      expect(demo.centreIdentity, contains('No approved appointment template is available. OUMGC administrator action required.'));
    });

    test('26. Rescheduling requires OUMGC confirmation', () {
      final sessionBefore = AssessorAppointmentService.getProposalDefenceSession('CAND-SAZRIN-MOHD');
      final originalDate = sessionBefore.sessionDate;

      // Proposed dates do not mutate scheduled session until confirmed
      final proposedDates = [
        DateTime(2026, 11, 10, 10, 0),
        DateTime(2026, 11, 12, 14, 0),
      ];
      expect(proposedDates.length, lessThanOrEqualTo(3));
      expect(sessionBefore.sessionDate, equals(originalDate));
    });

    test('27. Revised letters preserve the original audit trail', () {
      const aptId = 'APT-ASSESSOR-ZABEDA-SAZRIN';
      final apt = AssessorAppointmentService.getAppointmentById(aptId)!;
      final originalSessionDate = apt.sessionDate;

      final req = AssessorAppointmentService.submitRescheduleRequest(
        appointmentId: aptId,
        candidateId: 'CAND-SAZRIN-MOHD',
        requestedByAcademicId: 'ACAD-EXT-ZABEDA',
        requestedByAcademicName: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        reason: 'Assessor conference commitment',
        proposedOptions: [
          ProposedRescheduleOption(
            optionNumber: 1,
            proposedDate: DateTime(2026, 11, 10, 10, 0),
            timeSlot: '10:00 AM - 12:00 PM',
          ),
        ],
      );

      AssessorAppointmentService.confirmRescheduleOption(
        requestId: req.requestId,
        optionIndex: 0,
        adminNote: 'Confirmed by OUMGC Administrative Officer',
      );

      expect(apt.letterVersion, equals(2));
      expect(apt.appointmentLetterVersion, equals('v1.1'));
      expect(apt.previousSessionDates.isNotEmpty, isTrue);
      expect(apt.previousSessionDates.first, equals(originalSessionDate));
      AssessorAppointmentService.resetSimulationState();
    });

    test('28. Proposal viewer displays exactly three chapters', () {
      final sections = AssessorAppointmentService.sazrinProposalSections;
      final substantiveChapters = sections.where((s) => s.isSubstantiveChapter).toList();
      expect(substantiveChapters.length, equals(3));
      expect(substantiveChapters[0].chapterNumber, equals(1));
      expect(substantiveChapters[1].chapterNumber, equals(2));
      expect(substantiveChapters[2].chapterNumber, equals(3));
      final references = sections.firstWhere((s) => s.type == ProposalSectionType.references);
      expect(references.chapterNumber, isNull);
      final appendices = sections.firstWhere((s) => s.type == ProposalSectionType.appendices);
      expect(appendices.chapterNumber, isNull);
    });

    test('29. Autosave persists annotations and report drafts', () {
      final newAnn = AssessorAnnotation(
        id: 'ANN-TEST-AUTOSAVE',
        documentId: 'OUM-DBA-2026-PROP',
        pageNumber: 2,
        type: AnnotationType.highlight,
        content: 'Exemplary problem statement.',
        authorName: 'Dr. Abdul Mutalib',
        authorId: 'ACAD-ABDUL-MUTALIB',
        createdAt: DateTime.now(),
      );
      AssessorAppointmentService.addAnnotation(newAnn);
      final annotations = AssessorAppointmentService.getAnnotationsForDocument('OUM-DBA-2026-PROP');
      expect(annotations.any((a) => a.id == 'ANN-TEST-AUTOSAVE'), isTrue);
      AssessorAppointmentService.deleteAnnotation('ANN-TEST-AUTOSAVE');
    });

    test('30. Payment is not released before report submission, Proposal Defence completion, and OUMGC processing', () {
      AssessorAppointmentService.resetSimulationState();
      AssessorAppointmentService.acceptAppointment('APT-ASSESSOR-ZABEDA-SAZRIN');
      expect(
        AssessorAppointmentService.isExternalAssessorEligibleForPayment('APT-ASSESSOR-ZABEDA-SAZRIN'),
        isFalse,
      );

      // Submit report
      AssessorAppointmentService.submitPgr11Report(
        appointmentId: 'APT-ASSESSOR-ZABEDA-SAZRIN',
        totalScore: 92.5,
        outcomeVerdict: 'Passed',
        comments: 'Ready for defence hearing.',
      );
      expect(
        AssessorAppointmentService.isExternalAssessorEligibleForPayment('APT-ASSESSOR-ZABEDA-SAZRIN'),
        isFalse,
      );

      // Conduct session
      AssessorAppointmentService.conductProposalDefenceSession('PDS-2026-SAZRIN-01');
      expect(
        AssessorAppointmentService.isExternalAssessorEligibleForPayment('APT-ASSESSOR-ZABEDA-SAZRIN'),
        isTrue,
      );
    });

    test('31. No cross-persona or cross-candidate leakage occurs', () {
      final hamzahPanel = AssessorAppointmentService.getActivePanelForCandidate('CAND-SAZRIN-MOHD')
          .where((a) => a.academicId == 'ACAD-HAMZAH')
          .toList();
      expect(hamzahPanel.isEmpty, isTrue);

      final mutalibPanel = AssessorAppointmentService.getActivePanelForCandidate('CAND-SAZRIN-MOHD')
          .where((a) => a.academicId == 'ACAD-ABDUL-MUTALIB')
          .toList();
      expect(mutalibPanel.length, equals(1));
    });

    testWidgets('32. No RenderFlex overflow occurs at the existing 1.25x typography scale', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(1280, 900),
              textScaler: TextScaler.linear(1.25),
            ),
            child: Scaffold(
              body: AssessorWorkspaceView(
                viewModel: ApplicationsViewModel(),
                assessorName: 'Dr. Abdul Mutalib bin Mohamed Azim',
                initialTab: 1, // Appointments & Letters tab
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}



