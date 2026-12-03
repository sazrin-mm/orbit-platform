import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/models/assessor_appointment_models.dart';
import 'package:orbit_platform/canonical/services/assessor_appointment_service.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('GOVERNANCE DEFECTS REGRESSION SUITE (DEFECTS 1, 2, 3, 4)', () {
    late ApplicationsViewModel viewModel;

    ApplicationCase setupSazrinAtOumgcVerification(ApplicationsViewModel vm) {
      final checklist = vm.getProposalChecklist('CGS-2026-PROP').map((item) {
        return item.copyWith(isCandidateCompliant: true);
      }).toList();

      final nominees = [
        const ExaminerNominee(
          name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
          role: 'External Assessor',
          designation: 'Associate Professor',
          institution: 'Universiti Sains Islam Malaysia (USIM)',
          qualification: 'PhD in Management (USIM)',
          expertise: 'Public Sector Governance, Performance Management',
          isCvAttached: true,
          cvFileName: 'CV_AssocProf_Zabeda.pdf',
          isExternal: true,
          coiStatus: 'COI Declaration Complete',
          isCoiCleared: true,
        ),
        const ExaminerNominee(
          name: 'Prof. Dr. Roslan bin Abdul Rahman',
          role: 'External Assessor',
          designation: 'Professor',
          institution: 'Universiti Putra Malaysia (UPM)',
          qualification: 'PhD in Human Resource Development',
          expertise: 'Job Performance, Human Resource Management',
          isCvAttached: true,
          cvFileName: 'CV_Prof_Roslan.pdf',
          isExternal: true,
          coiStatus: 'COI Declaration Complete',
          isCoiCleared: true,
        ),
      ];

      final submitted = vm.submitPgr12_1ProposalDefence(
        candidateId: 'CGS-2026-PROP',
        candidateName: 'Sazrin bin Mohd',
        candidateEmail: 'sazrin.mohd@oum.edu.my',
        faculty: 'Faculty of Business and Management',
        programme: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisors: [
          const AcademicSupervisor(
            name: 'Prof. Dr. Ahmad Zaidi',
            role: 'Main Supervisor',
            affiliation: 'Internal OUM Academic',
            institutionName: 'Open University Malaysia',
            email: 'ahmad_zaidi@oum.edu.my',
            qualification: 'PhD in Human Resource Management',
            expertiseKeywords: ['Human Resource Management', 'Job Performance'],
            mainSupervisionCount: 5,
            coSupervisionCount: 2,
            hasFullCv: true,
            coiStatus: 'COI Declaration Complete',
            coiDeclarationCleared: true,
            isExternalEligible: false,
          ),
        ],
        actualWordCount: 32500,
        proposalChecklist: checklist,
        documents: [
          const VersionedDocument(
            id: 'DOC-PROP-SAZRIN-001',
            name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
            version: 'v1.0',
            fileType: 'PDF',
            uploadedBy: 'Sazrin bin Mohd',
            uploadedDate: 'Today',
            sizeBytesString: '1.2 MB',
            status: DocumentStatus.verified,
          ),
        ],
      );

      // Supervisor verifies formatting checklist
      final rep = vm.getOrCreatePgr12_1Report(submitted, supervisorName: 'Prof. Dr. Ahmad Zaidi');
      rep.isFormattingChecklistVerifiedBySupervisor = true;
      rep.formattingChecklistVerifiedBy = 'Prof. Dr. Ahmad Zaidi';
      rep.formattingChecklistVerifiedAt = DateTime.now();
      for (final it in rep.formattingChecklistItems) {
        it.supervisorStatus = SupervisorItemVerificationStatus.verified;
      }
      rep.normalizeChecklist();

      // Supervisor endorses with required 2 external nominees
      vm.endorseSupervisorReadiness(
        submitted.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        remarks: 'Ready for PD endorsement',
        nominees: nominees,
      );

      // Programme Director endorses, handing off to OUMGC Verification
      vm.endorseByProgrammeDirector(
        submitted.id,
        endorserName: 'Dr. Nusrah binti Samat',
        comments: 'Academic rigor verified',
      );

      return vm.applications.firstWhere((a) => a.id == submitted.id);
    }

    setUp(() {
      AssessorAppointmentService.resetSimulationState();
      OrbitNotificationService.instance.resetForTesting();
      viewModel = ApplicationsViewModel();
    });

    test('1. OUMGC cannot bypass verification: reject staging when checklist incomplete', () {
      final sazrinCase = setupSazrinAtOumgcVerification(viewModel);
      expect(sazrinCase.stage, equals(ApplicationStage.oumgcVerification));

      // Verify that preconditions validation returns errors when checkpoints are incomplete
      final validation = viewModel.validatePgr12StagingPrerequisites(sazrinCase);
      expect(validation.isValid, isFalse);
      expect(validation.errors, isNotEmpty);
      expect(
        validation.errors.any((e) => e.contains('verification')),
        isTrue,
        reason: 'Validation must list incomplete OUMGC verification checkpoints',
      );

      // Direct method call must reject and return false
      final result = viewModel.verifyAndMarkReadyForPgc(
        sazrinCase.id,
        pgcCycle: 'PGC Cycle 02/2026',
      );

      expect(result, isFalse, reason: 'Method call must be rejected when verification is incomplete');
      final errors = viewModel.getStagingValidationErrors(sazrinCase.id);
      expect(errors, isNotEmpty);
      expect(errors.any((e) => e.contains('verification')), isTrue);
    });

    test('2. Incomplete verification keeps case in OUMGC verification stage', () {
      final sazrinCase = setupSazrinAtOumgcVerification(viewModel);
      expect(sazrinCase.stage, equals(ApplicationStage.oumgcVerification));

      // Attempt verification without completing mandatory checkpoints
      final staged = viewModel.verifyAndMarkReadyForPgc(
        sazrinCase.id,
        pgcCycle: 'PGC Cycle 02/2026',
      );
      expect(staged, isFalse);

      final updatedCase = viewModel.applications.firstWhere((a) => a.id == sazrinCase.id);
      expect(updatedCase.stage, equals(ApplicationStage.oumgcVerification));
      expect(updatedCase.readiness, isNot(equals(ReadinessStatus.ready)));
      expect(
        updatedCase.targetPgcCycle,
        isNot(equals('PGC Cycle 02/2026')),
        reason: 'Case must not be assigned to target PGC cycle before verification is complete',
      );
    });

    test('3. Zabeda sees an External Assessor Nomination, not an appointment offer', () {
      final zabedaApt = AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-ZABEDA-SAZRIN');
      expect(zabedaApt, isNotNull);
      expect(zabedaApt!.status, equals(AssessorAppointmentStatus.nominatedPendingApproval));
      expect(zabedaApt.isNomination, isTrue);
      expect(zabedaApt.status.isNomination, isTrue);
      expect(zabedaApt.status.isPendingResponse, isFalse);
      expect(
        zabedaApt.status.displayName,
        equals('External Assessor Nomination (Pending PGC/MJPAU Approval)'),
      );
      expect(zabedaApt.appointmentLetterPublishedAt, isNull);
      expect(zabedaApt.honorariumAmount, equals(0.0));
      expect(zabedaApt.paymentEligibilityStatus, equals('Pending PGC/MJPAU Approval'));
    });

    test('4. No appointment acceptance available before approval', () {
      final zabedaApt = AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-ZABEDA-SAZRIN');
      expect(zabedaApt, isNotNull);

      // Attempting to accept a nomination record must be a no-op
      AssessorAppointmentService.acceptAppointment(
        'APT-ASSESSOR-ZABEDA-SAZRIN',
        actorName: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        actorId: 'ACAD-EXT-ZABEDA',
      );

      final refreshedApt = AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-ZABEDA-SAZRIN');
      expect(refreshedApt!.status, equals(AssessorAppointmentStatus.nominatedPendingApproval));
      expect(refreshedApt.acceptedDate, isNull);
      expect(refreshedApt.acceptedAuditText, isNull);
      expect(AssessorAppointmentService.canAssessorAccessAssessment('APT-ASSESSOR-ZABEDA-SAZRIN'), isFalse);
    });

    test('5. No hearing notification exists before scheduling and stale hearing notifications are purged', () {
      // 5a: Verify dispatch is blocked when defence session is not scheduled/governed
      final dispatched = AssessorAppointmentService.dispatchHearingScheduledNotification(
        candidateId: 'CGS-2026-PROP',
        candidateName: 'Sazrin bin Mohd',
        targetAppId: 'APP-2026-SAZRIN-PGR12-1',
      );
      expect(dispatched, isFalse, reason: 'Hearing notification must be rejected prior to scheduling');

      // 5b: Verify hasScheduledDefenceSession is false
      expect(
        AssessorAppointmentService.hasScheduledDefenceSession(candidateId: 'CGS-2026-PROP'),
        isFalse,
      );

      // 5c: Verify that purging unscheduled hearing notifications removes any hearing alert but preserves nomination
      OrbitNotificationService.instance.addNotification(
        OrbitNotificationItem(
          id: 'STALE-HEARING-SAZRIN',
          personaId: 'ACAD-AHMAD-ZAIDI',
          title: 'Proposal Defence Hearing Scheduled',
          message: 'Hearing scheduled for Sazrin bin Mohd on 28 Sep',
          timestamp: DateTime.now(),
          destinationRoute: 'academic_home',
          targetEntityId: 'CGS-2026-PROP',
        ),
      );

      final beforePurge = OrbitNotificationService.instance.getNotifications('ACAD-AHMAD-ZAIDI');
      expect(beforePurge.any((n) => n.id == 'STALE-HEARING-SAZRIN'), isTrue);

      OrbitNotificationService.instance.purgeUnscheduledHearingNotificationsForCandidate('CGS-2026-PROP');

      final afterPurge = OrbitNotificationService.instance.getNotifications('ACAD-AHMAD-ZAIDI');
      expect(afterPurge.any((n) => n.id == 'STALE-HEARING-SAZRIN'), isFalse);

      // Nomination notification for Zabeda must be preserved
      final zabedaNotifs = OrbitNotificationService.instance.getNotifications('ACAD-EXT-ZABEDA');
      expect(zabedaNotifs.any((n) => n.id == 'NOTIF-NOMINATION-ZABEDA-SAZRIN'), isTrue);
    });

    test('6. Nomination notification deep link opens correct assessor workspace record', () {
      final zabedaNotifs = OrbitNotificationService.instance.getNotifications('ACAD-EXT-ZABEDA');
      final nomNotif = zabedaNotifs.firstWhere((n) => n.id == 'NOTIF-NOMINATION-ZABEDA-SAZRIN');

      expect(
        nomNotif.title,
        equals('External Assessor Nomination Submitted — Pending PGC/MJPAU Approval'),
      );
      expect(
        nomNotif.destinationRoute,
        equals('assessor_workspace?tab=appointments&app=APP-2026-SAZRIN-PGR12-1'),
      );
      expect(nomNotif.effectiveDestination, contains('assessor_workspace'));
      expect(nomNotif.effectiveDestination, contains('tab=appointments'));
      expect(nomNotif.effectiveDestination, contains('app=APP-2026-SAZRIN-PGR12-1'));
    });

    test('7. Existing valid workflow state remains unchanged', () {
      final sazrinCase = setupSazrinAtOumgcVerification(viewModel);

      // Internal assessor appointment for Dr. Abdul Mutalib remains valid and offered
      final mutalibApt = AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-MUTALIB-SAZRIN');
      expect(mutalibApt, isNotNull);
      expect(mutalibApt!.status, equals(AssessorAppointmentStatus.offered));
      expect(mutalibApt.isInternalAssessor, isTrue);

      // Superseded appointment for Hamzah remains superseded
      final hamzahApt = AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-HAMZAH-SAZRIN');
      expect(hamzahApt, isNotNull);
      expect(hamzahApt!.status, equals(AssessorAppointmentStatus.supersededExpertiseMismatch));

      // Sazrin's canonical case exists and has valid metadata
      final sazrin = viewModel.applications.firstWhere((a) => a.id == sazrinCase.id);
      expect(sazrin.candidateName, equals('Sazrin bin Mohd'));
      expect(sazrin.applicationType, equals(ApplicationType.pgr12_1ProposalDefence));
      expect(sazrin.stage, equals(ApplicationStage.oumgcVerification));
    });
  });
}
