import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/candidate/views/candidate_portal_view.dart';
import 'package:orbit_platform/canonical/services/assessor_appointment_service.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Sazrin bin Mohd PGR12-1 Complete Reset Verification', () {
    late ApplicationsViewModel vm;

    setUp(() {
      ProposalPayloadRepository.clearSession(clearPersistent: true);
      vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();
    });

    test('1. No PGR12-1 application exists in mock applications', () {
      final pgr12Apps = vm.applications.where((a) =>
          a.id == 'APP-2026-SAZRIN-PGR12-1' ||
          (a.candidateId == 'CGS-2026-PROP' &&
              a.applicationType == ApplicationType.pgr12_1ProposalDefence));
      expect(pgr12Apps.isEmpty, isTrue, reason: 'No PGR12-1 application should exist for Sazrin');
    });

    test('2. Sazrin completed PGR01 record and supervisor appointment are preserved', () {
      final pgr01Apps = vm.applications.where((a) =>
          a.candidateId == 'CGS-2026-PROP' &&
          a.applicationType == ApplicationType.pgr01Nomination);
      expect(pgr01Apps.isNotEmpty, isTrue, reason: 'Completed PGR01 record must be preserved');

      final pgr01 = pgr01Apps.first;
      expect(pgr01.stage, equals(ApplicationStage.approved));
      expect(pgr01.candidateName, equals('Sazrin bin Mohd'));
      expect(pgr01.candidateId, equals('CGS-2026-PROP'));
      expect(pgr01.programme, equals('Doctor of Business Administration (DBA)'));
      expect(pgr01.supervisors.any((s) => s.name.contains('Zaidi')), isTrue,
          reason: 'Prof. Dr. Ahmad Zaidi must be the appointed supervisor');
    });

    test('3. No proposal attachment exists in ProposalPayloadRepository or AssessorAppointmentService', () {
      final resolution = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
      );
      expect(resolution.file.bytes, isNull, reason: 'No proposal payload bytes should exist');
      expect(resolution.status, equals(ProposalIdentityStatus.unavailable));
      expect(AssessorAppointmentService.hasCandidateUploadedProposal('CGS-2026-PROP'), isFalse);
      expect(AssessorAppointmentService.getUploadedProposalFileName('CGS-2026-PROP'), isNull);
    });

    test('4. No supervisor queue entry exists for Prof. Dr. Ahmad Zaidi regarding Sazrin PGR12-1', () {
      final actions = vm.getPendingSupervisorActions('Prof. Dr. Ahmad Zaidi');
      final sazrinActions = actions.where((a) => a.candidateId == 'CGS-2026-PROP');
      expect(sazrinActions.isEmpty, isTrue,
          reason: 'Supervisor queue must contain no pending action for Sazrin');

      final supervisees = vm.getDynamicSupervisees('Prof. Dr. Ahmad Zaidi');
      final sazrinSupervisee = supervisees.where((s) => s.candidateId == 'CGS-2026-PROP').firstOrNull;
      expect(sazrinSupervisee, isNotNull);
      expect(sazrinSupervisee!.currentStage, equals('Proposal Development Stage'));
      expect(sazrinSupervisee.activeApplicationId, isNull);
      expect(sazrinSupervisee.pendingActionDescription, isNull);
    });

    test('5. No Programme Director notification exists for Dr. Nusrah regarding Sazrin PGR12-1', () {
      final notifs = OrbitNotificationService.instance.getNotifications('ACAD-NUSRAH-SAMAT');
      final sazrinNotifs = notifs.where((n) =>
          n.targetEntityId == 'CGS-2026-PROP' ||
          n.targetEntityId == 'APP-2026-SAZRIN-PGR12-1' ||
          n.message.contains('Sazrin'));
      expect(sazrinNotifs.isEmpty, isTrue,
          reason: 'Programme Director notifications must not contain Sazrin PGR12-1 items');
    });

    test('6. No OUMGC governance case exists for Sazrin PGR12-1', () {
      final govRepo = MockGovernanceRepository();
      final cases = govRepo.getCases();
      final sazrinCases = cases.where((c) =>
          c.id == 'APP-2026-SAZRIN-PGR12-1' ||
          (c.candidateId == 'CGS-2026-PROP' && c.applicationType == 'PGR12-1'));
      expect(sazrinCases.isEmpty, isTrue,
          reason: 'No OUMGC governance case should exist for Sazrin PGR12-1');
    });

    testWidgets('7. Sazrin candidate portal renders Proposal Development and Apply for Proposal Defence', (tester) async {
      InstitutionConfig.setActiveProfile(InstitutionConfig.candidateSazrinProfile);
      await tester.binding.setSurfaceSize(const Size(1440, 1000));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidatePortalView(
              viewModel: vm,
              candidateId: 'CGS-2026-PROP',
              candidateName: 'Sazrin bin Mohd',
              candidateEmail: 'sazrin.mohd@oum.edu.my',
              programme: 'Doctor of Business Administration (DBA)',
              faculty: 'Faculty of Business and Management',
              intake: 'January 2026 (Semester 2)',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Sazrin sees Proposal Development Stage and Apply action
      expect(find.text('Proposal Development Stage'), findsWidgets);
      expect(find.text('Apply for Proposal Defence (PGR12-1)'), findsWidgets);
      expect(find.text('Your supervisory committee is appointed. You may submit your Research Proposal (Chapters 1–3) and formatting checklist when ready.'), findsWidgets);

      // Sazrin does NOT see View Submitted PGR12-1 or in-flight application
      expect(find.text('View Submitted PGR12-1'), findsNothing);
      expect(find.text('Pending OUMGC Verification'), findsNothing);
    });
  });
}
