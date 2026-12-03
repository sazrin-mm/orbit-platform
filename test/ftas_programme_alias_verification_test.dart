import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/registries/organisational_assignment_resolver.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FTAS Programme Alias & APP-2026-0109 Scope Verification', () {
    late ApplicationsViewModel viewModel;

    setUp(() {
      viewModel = ApplicationsViewModel();
    });

    tearDown(() {
      viewModel.dispose();
    });

    test('1. David Wong pdFtasProfile has assignedProgrammes = const [] and no active PD authority', () {
      final ftasProgrammes = InstitutionConfig.pdFtasProfile.assignedProgrammes;
      expect(ftasProgrammes, isEmpty);

      // David Wong holds no active Programme Director authority in canonical resolver
      expect(
        OrganisationalAssignmentResolver.getAuthorizedProgrammesForAcademic(
          name: 'Prof. Dr. David Wong',
          academicId: 'PD_DAVID_WONG',
        ),
        isEmpty,
      );
      expect(
        OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: 'PhD in Information Technology',
          academicName: 'Prof. Dr. David Wong',
          academicId: 'PD_DAVID_WONG',
        ),
        isFalse,
      );
    });

    test('2. APP-2026-0109 is excluded from PD Action Centre lists due to missing supervisor report', () {
      final ftasProgrammes = InstitutionConfig.pdFtasProfile.assignedProgrammes;
      final pdApplications = viewModel.getApplicationsForProgrammeDirector(ftasProgrammes);
      final pendingPdActions = viewModel.getPendingPdActions(ftasProgrammes);

      // PO Correction 2: Incomplete upstream cases excluded from all lists including All Programme Cases
      expect(pdApplications.any((a) => a.id == 'APP-2026-0109'), isFalse);
      expect(pendingPdActions.any((a) => a.id == 'APP-2026-0109'), isFalse);
    });

    test('3. Authentic Candidate Identification & Stage for APP-2026-0109', () {
      final app = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0109');

      // Candidate identity
      expect(app.candidateName, equals('Lee Mei Ling'));
      expect(app.candidateId, equals('STAFF-2020-044'));
      expect(app.candidateEmail, equals('meiling.lee@oum.edu.my'));
      expect(app.isStaffCandidate, isTrue);

      // Stage & routing: PO Correction 3 removes staff-only Dean referral
      expect(app.programme, equals('PhD in Information Technology'));
      expect(app.faculty, equals('Faculty of Technology & Applied Sciences'));
      expect(app.stage, equals(ApplicationStage.supervisorVerification));
      expect(app.readiness, equals(ReadinessStatus.actionRequired));
      expect(app.waitingWith, equals(WaitingWithParty.supervisor));
      expect(app.nextAction, equals('Awaiting Main Supervisor (Prof. Dr. Tan Chong Hin) PGR12-1 report and readiness certification'));

      // Confirm candidate name is not Siti Aminah
      expect(app.candidateName, isNot(contains('Siti Aminah')));
    });
  });
}
