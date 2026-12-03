import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/applications/data/mock_applications_data.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedStorageService.clear();
    OrbitNotificationService.instance.resetForTesting();
    MockGovernanceRepository.clearMemoryCache();
  });

  group('PGR12-1 Programme Director Handoff & OUMGC Staging Tests', () {
    test('1. PD endorsement changes ownership to OUMGC Operations and Prototype Manager', () {
      final appVm = ApplicationsViewModel();
      final caseId = 'APP-2026-SAZRIN-PGR12-1';

      // Verify initial state
      final initialCase = appVm.applications.firstWhere((a) => a.id == caseId);
      expect(initialCase.candidateName, equals('Sazrin bin Mohd'));
      expect(initialCase.candidateId, equals('CGS-2026-PROP'));
      expect(initialCase.programme, equals('Doctor of Business Administration (DBA)'));
      expect(initialCase.faculty, equals('Faculty of Business and Management'));
      expect(initialCase.supervisors.first.name, equals('Prof. Dr. Ahmad Zaidi'));

      // Simulate supervisor readiness endorsement first if at supervisorVerification
      if (initialCase.stage == ApplicationStage.supervisorVerification) {
        appVm.supervisorEndorsePgr12_1(
          applicationId: caseId,
          supervisorName: 'Prof. Dr. Ahmad Zaidi',
          remarks: 'Proposal verified and ready for PD endorsement.',
        );
      }

      // Endorse by Programme Director Dr. Nusrah binti Samat
      final success = appVm.endorseByProgrammeDirector(
        caseId,
        endorserName: 'Dr. Nusrah binti Samat',
        comments: 'Verified academic rigor and assessor appointment eligibility.',
      );
      expect(success, isTrue);

      final endorsedCase = appVm.applications.firstWhere((a) => a.id == caseId);

      // Ownership and Stage Invariants
      expect(endorsedCase.currentOwner, contains('Prototype Manager'));
      expect(endorsedCase.currentOwner, contains('OUMGC'));
      expect(endorsedCase.ownership.team, equals('OUMGC Operations'));
      expect(endorsedCase.ownership.primaryOwner, contains('Prototype Manager'));
      expect(endorsedCase.waitingWith, equals(WaitingWithParty.oumgc));
      expect(endorsedCase.stage, equals(ApplicationStage.oumgcVerification));
      expect(
        endorsedCase.nextAction,
        equals('Complete OUMGC verification and prepare the case for PGC staging'),
      );
    });

    test('2. Prototype Manager receives exactly one deterministic notification', () {
      final appVm = ApplicationsViewModel();
      const caseId = 'APP-2026-SAZRIN-PGR12-1';

      if (appVm.applications.firstWhere((a) => a.id == caseId).stage ==
          ApplicationStage.supervisorVerification) {
        appVm.supervisorEndorsePgr12_1(
          applicationId: caseId,
          supervisorName: 'Prof. Dr. Ahmad Zaidi',
          remarks: 'Ready for PD endorsement.',
        );
      }

      // First endorsement
      appVm.endorseByProgrammeDirector(
        caseId,
        endorserName: 'Dr. Nusrah binti Samat',
        comments: 'Endorsed for OUMGC verification.',
      );

      final managerNotifs = OrbitNotificationService.instance.getNotifications('manager');
      final matching = managerNotifs.where(
        (n) => n.title == 'PGR12-1 Programme Director Endorsed — OUMGC Verification Required',
      ).toList();

      expect(matching.length, equals(1));
      final notif = matching.first;
      expect(notif.message, contains('Sazrin bin Mohd'));
      expect(notif.message, contains('CGS-2026-PROP'));
      expect(notif.message, contains('APP-2026-SAZRIN-PGR12-1'));
      expect(notif.message, contains('DBA'));
      expect(notif.message, contains('FBM'));
      expect(notif.message, contains('Prof. Ahmad Zaidi'));
      expect(notif.message, contains('Dr. Nusrah'));
      expect(notif.message, contains('applications?tab=verification&app=APP-2026-SAZRIN-PGR12-1'));
      expect(notif.destinationRoute, equals('applications'));
      expect(notif.subTab, equals('verification'));
      expect(notif.targetEntityId, equals('APP-2026-SAZRIN-PGR12-1'));

      // Idempotency: Re-adding or re-invoking notification service does not produce duplicate
      OrbitNotificationService.instance.addNotification(notif);
      final managerNotifsAfter = OrbitNotificationService.instance.getNotifications('manager');
      final matchingAfter = managerNotifsAfter.where(
        (n) => n.title == 'PGR12-1 Programme Director Endorsed — OUMGC Verification Required',
      ).toList();
      expect(matchingAfter.length, equals(1));
    });

    test('3. Dr Nusrah pending decision becomes zero and completed notification is resolved', () {
      final baseApp = MockApplicationsData.initialApplications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      final supervisorApp = baseApp.copyWith(
        stage: ApplicationStage.supervisorVerification,
        waitingWith: WaitingWithParty.supervisor,
      );
      final testApps = MockApplicationsData.initialApplications.map((a) => a.id == supervisorApp.id ? supervisorApp : a).toList();
      final appVm = ApplicationsViewModel(initialData: testApps);
      const caseId = 'APP-2026-SAZRIN-PGR12-1';

      final rep = appVm.getOrCreatePgr12_1Report(supervisorApp, supervisorName: 'Prof. Dr. Ahmad Zaidi');
      rep.isFormattingChecklistVerifiedBySupervisor = true;
      rep.formattingChecklistVerifiedBy = 'Prof. Dr. Ahmad Zaidi';
      rep.formattingChecklistVerifiedAt = DateTime.now();
      for (final it in rep.formattingChecklistItems) {
        it.supervisorStatus = SupervisorItemVerificationStatus.verified;
      }
      rep.normalizeChecklist();
      appVm.saveSupervisorPgr12_1Draft(rep);

      // Main supervisor submits verification, creating PD notification
      appVm.supervisorEndorsePgr12_1(
        applicationId: caseId,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        remarks: 'Submitted for PD review.',
      );

      final authorizedProgrammes = ['Doctor of Business Administration (DBA)'];
      var pendingActions = appVm.getPendingPdActions(
        authorizedProgrammes,
        academicName: 'Dr. Nusrah binti Samat',
      );
      expect(pendingActions.any((a) => a.id == caseId), isTrue);

      // Endorse by PD
      appVm.endorseByProgrammeDirector(
        caseId,
        endorserName: 'Dr. Nusrah binti Samat',
        comments: 'Endorsement completed.',
      );

      // Pending decisions count drops to zero for this case
      pendingActions = appVm.getPendingPdActions(
        authorizedProgrammes,
        academicName: 'Dr. Nusrah binti Samat',
      );
      expect(pendingActions.any((a) => a.id == caseId), isFalse);

      // Completed notifications resolved/read
      final nusrahNotifs = OrbitNotificationService.instance.getNotifications('ACAD-NUSRAH-SAMAT');
      final sazrinNotifs = nusrahNotifs.where(
        (n) => n.targetEntityId == caseId ||
            n.targetEntityId == 'CGS-2026-PROP' ||
            n.message.contains('Sazrin'),
      ).toList();

      for (final n in sazrinNotifs) {
        expect(n.isRead, isTrue, reason: 'Notification ${n.id} should be marked as read');
      }
    });

    test('4. Sazrin appears in OUMGC Verification queue', () {
      final appVm = ApplicationsViewModel();
      const caseId = 'APP-2026-SAZRIN-PGR12-1';

      if (appVm.applications.firstWhere((a) => a.id == caseId).stage ==
          ApplicationStage.supervisorVerification) {
        appVm.supervisorEndorsePgr12_1(
          applicationId: caseId,
          supervisorName: 'Prof. Dr. Ahmad Zaidi',
          remarks: 'Submitted.',
        );
      }

      appVm.endorseByProgrammeDirector(
        caseId,
        endorserName: 'Dr. Nusrah binti Samat',
        comments: 'Endorsed.',
      );

      // In ApplicationsViewModel verification tab
      appVm.setActiveTab('verification');
      final verificationCases = appVm.filteredApplications;
      expect(verificationCases.any((a) => a.id == caseId), isTrue);

      // In GovernanceViewModel OUMGC Verification subtab
      final govVm = GovernanceViewModel();
      final oumgcCases = govVm.getFacultyCases(
        'Faculty of Business and Management',
        subTab: 'OUMGC Verification',
      );
      expect(oumgcCases.any((c) => c.id == caseId || c.candidateId == 'CGS-2026-PROP'), isTrue);
    });

    test('5. After OUMGC verification, Sazrin appears in Ready for Staging', () {
      final appVm = ApplicationsViewModel();
      const caseId = 'APP-2026-SAZRIN-PGR12-1';

      if (appVm.applications.firstWhere((a) => a.id == caseId).stage ==
          ApplicationStage.supervisorVerification) {
        appVm.supervisorEndorsePgr12_1(
          applicationId: caseId,
          supervisorName: 'Prof. Dr. Ahmad Zaidi',
          remarks: 'Submitted.',
        );
      }

      appVm.endorseByProgrammeDirector(
        caseId,
        endorserName: 'Dr. Nusrah binti Samat',
        comments: 'Endorsed.',
      );

      // Prototype Manager completes verification checklist
      appVm.verifyAndMarkReadyForPgc(
        caseId,
        pgcCycle: 'PGC Cycle 11/2026',
        notes: 'Administrative checks satisfied & cleared for PGC staging.',
      );

      // ApplicationsViewModel check
      final verifiedApp = appVm.applications.firstWhere((a) => a.id == caseId);
      expect(verifiedApp.stage, equals(ApplicationStage.readyForPgc));
      expect(verifiedApp.readiness, equals(ReadinessStatus.readyForPgc));
      expect(verifiedApp.waitingWith, equals(WaitingWithParty.pgcCommittee));

      appVm.setActiveTab('ready_for_pgc');
      expect(appVm.filteredApplications.any((a) => a.id == caseId), isTrue);

      // GovernanceViewModel PGC/MJPAU Centre check
      final govVm = GovernanceViewModel();
      final stagingCases = govVm.getFacultyCases(
        'Faculty of Business and Management',
        subTab: 'Ready for Staging',
      );
      final stagedSazrin = stagingCases.firstWhere(
        (c) => c.id == caseId || c.candidateId == 'CGS-2026-PROP',
      );
      expect(stagedSazrin, isNotNull);
      expect(stagedSazrin.isReadyForPgcStaging, isTrue);
      expect(stagedSazrin.isPdEndorsed, isTrue);
      expect(stagedSazrin.isOumgcVerified, isTrue);
    });

    test('6. Exactly one active PGR12-1 record exists for Sazrin', () {
      final appVm = ApplicationsViewModel();
      final sazrinPgr12Cases = appVm.applications.where(
        (a) =>
            (a.candidateId == 'CGS-2026-PROP' || a.id == 'APP-2026-SAZRIN-PGR12-1') &&
            a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
            !a.isReturnedResubmission,
      ).toList();

      expect(sazrinPgr12Cases.length, equals(1));
      expect(sazrinPgr12Cases.first.id, equals('APP-2026-SAZRIN-PGR12-1'));
    });

    test('7. PGR01 remains unaffected', () {
      final appVm = ApplicationsViewModel();
      const pgr01Id = 'APP-2026-SAZRIN-PGR01';
      final pgr01Case = appVm.applications.where((a) => a.id == pgr01Id).firstOrNull;

      expect(pgr01Case, isNotNull);
      expect(pgr01Case!.applicationType, equals(ApplicationType.pgr01Nomination));
      expect(pgr01Case.candidateName, equals('Sazrin bin Mohd'));
      expect(pgr01Case.candidateId, equals('CGS-2026-PROP'));
      expect(pgr01Case.stage, equals(ApplicationStage.approved));
      expect(pgr01Case.supervisors.first.name, equals('Prof. Dr. Ahmad Zaidi'));
    });

    test('8. Zabeda manual external assessor record remains attached with all metadata', () {
      final appVm = ApplicationsViewModel();
      const caseId = 'APP-2026-SAZRIN-PGR12-1';

      var app = appVm.applications.firstWhere((a) => a.id == caseId);
      final zabedaNominee = app.nominees.where((n) => n.name.contains('Zabeda')).firstOrNull;

      expect(zabedaNominee, isNotNull);
      expect(zabedaNominee!.name, equals('Assoc. Prof. Dr. Zabeda Abdul Hamid'));
      expect(zabedaNominee.institution, equals('International Islamic University Malaysia'));
      expect(zabedaNominee.role, equals('External Assessor'));
      expect(zabedaNominee.isExternal, isTrue);
      expect(zabedaNominee.email, equals('zabeda@iium.edu.my'));
      expect(zabedaNominee.qualification, contains('PhD'));
      expect(zabedaNominee.phone, equals('+60 3-6421 6421'));
      expect(zabedaNominee.isCvAttached, isTrue);
      expect(zabedaNominee.remarks, contains('APT-ASSESSOR-ZABEDA-SAZRIN'));
      expect(zabedaNominee.governanceStatus, equals('Verified & Appointed'));

      // Perform PD endorsement and verify Zabeda remains attached
      if (app.stage == ApplicationStage.supervisorVerification) {
        appVm.supervisorEndorsePgr12_1(
          applicationId: caseId,
          supervisorName: 'Prof. Dr. Ahmad Zaidi',
          remarks: 'Submitted with Zabeda.',
        );
      }

      appVm.endorseByProgrammeDirector(
        caseId,
        endorserName: 'Dr. Nusrah binti Samat',
        comments: 'Endorsed.',
      );

      app = appVm.applications.firstWhere((a) => a.id == caseId);
      final zabedaAfterEndorsement = app.nominees.where((n) => n.name.contains('Zabeda')).firstOrNull;
      expect(zabedaAfterEndorsement, isNotNull);
      expect(zabedaAfterEndorsement!.remarks, contains('APT-ASSESSOR-ZABEDA-SAZRIN'));
      expect(zabedaAfterEndorsement.email, equals('zabeda@iium.edu.my'));
    });
  });
}
