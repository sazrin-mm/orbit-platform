import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/supervision/models/academic_profile_models.dart';
import 'package:orbit_platform/features/supervision/models/supervisee_models.dart';
import 'package:orbit_platform/features/supervision/views/supervisor_workspace_view.dart';
import 'package:orbit_platform/shared/shell/orbit_sidebar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Product Owner Corrections: Honorarium Policy & Menu Label Standardization', () {
    late ApplicationsViewModel viewModel;

    setUp(() {
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);
      viewModel = ApplicationsViewModel();
    });

    tearDown(() {
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);
      viewModel.dispose();
    });

    // -------------------------------------------------------------------------
    // 1. Authoritative Academic Classification & Policy Evaluation
    // -------------------------------------------------------------------------
    test('1. Authoritative classification: Prof. Dr. David Wong is internal and ineligible for personal honorarium', () {
      final davidProfile = AcademicProfileRepository.getProfileByName('Prof. Dr. David Wong');
      expect(davidProfile.academicCategory, equals(AcademicCategory.regularInternalOum));
      expect(davidProfile.academicCategory.isInternal, isTrue);
      expect(davidProfile.academicCategory.isExternal, isFalse);
      expect(davidProfile.academicCategory.paymentTreatment, equals(PaymentTreatment.salariedInternalDuty));
      expect(davidProfile.academicCategory.requiresOrbitBankRegistration, isFalse);

      final isEligible = InstitutionalHonorariumPolicy.isAcademicEligibleForHonorarium(davidProfile.academicCategory);
      expect(isEligible, isFalse);
    });

    test('2. Authoritative classification: Prof. Dr. Hamzah Ibrahim is external and eligible for configured honorarium', () {
      final hamzahProfile = AcademicProfileRepository.getProfileByName('Prof. Dr. Hamzah Ibrahim');
      expect(hamzahProfile.academicCategory, equals(AcademicCategory.externalMalaysian));
      expect(hamzahProfile.academicCategory.isExternal, isTrue);
      expect(hamzahProfile.academicCategory.isInternal, isFalse);
      expect(hamzahProfile.academicCategory.paymentTreatment, equals(PaymentTreatment.directHonorarium));
      expect(hamzahProfile.academicCategory.requiresOrbitBankRegistration, isTrue);

      final isEligible = InstitutionalHonorariumPolicy.isAcademicEligibleForHonorarium(hamzahProfile.academicCategory);
      expect(isEligible, isTrue);
    });

    // -------------------------------------------------------------------------
    // 2. Underlying Entitlement Action Ineligibility Guard
    // -------------------------------------------------------------------------
    test('3. External status does not automatically create entitlement when unconfigured', () {
      final unconfigured = viewModel.honorariumClaims.firstWhere((c) => c.claimId == 'CLM-2026-0099');
      expect(unconfigured.isPayableEntitlementConfigured, isFalse);
      expect(unconfigured.isAppointmentAccepted, isFalse);

      viewModel.triggerAcademicCompletion(
        claimId: 'CLM-2026-0099',
        completedBy: 'Prof. Dr. Hamzah Ibrahim',
      );

      final postTrigger = viewModel.honorariumClaims.firstWhere((c) => c.claimId == 'CLM-2026-0099');
      expect(postTrigger.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
    });

    test('4. Hamzah payment records and claim amounts/statuses remain preserved', () {
      final hamzahClaims = viewModel.honorariumClaims.where((c) => c.payeeName.contains('Hamzah')).toList();
      expect(hamzahClaims.length, greaterThanOrEqualTo(4));

      final clm12 = hamzahClaims.firstWhere((c) => c.claimId == 'CLM-2026-0012');
      expect(clm12.configuredAmount, equals(7500.00));
      expect(clm12.candidateName, equals('Ahmad Razak Bin Ismail'));

      final clm14 = hamzahClaims.firstWhere((c) => c.claimId == 'CLM-2026-0014');
      expect(clm14.configuredAmount, equals(7500.00));
      expect(clm14.candidateName, equals('Chong Mei Ling'));
    });

    // -------------------------------------------------------------------------
    // 3. UI Tab Gating: Personal Honorarium Tab Hidden for Internal Academics
    // -------------------------------------------------------------------------
    testWidgets('5. SupervisorWorkspaceView hides My Honorarium & Payments tab for Prof. Dr. David Wong', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: viewModel,
              supervisorName: 'Prof. Dr. David Wong',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('My Honorarium & Payments'), findsNothing);
      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('Calendar & Meet'), findsOneWidget);
    });

    testWidgets('6. SupervisorWorkspaceView displays My Honorarium & Payments tab for Prof. Dr. Hamzah Ibrahim', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: viewModel,
              supervisorName: 'Prof. Dr. Hamzah Ibrahim',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('My Honorarium & Payments'), findsOneWidget);
    });

    testWidgets('7. Initial tab 9 safely defaults to Overview (tab 0) for internal academic', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: viewModel,
              supervisorName: 'Prof. Dr. David Wong',
              initialTab: 9,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('My Honorarium & Payments'), findsNothing);
      // Renders Overview tab content
      expect(find.text('MY SUPERVISEES DOCKET'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 4. Sidebar Menu Label Standardization
    // -------------------------------------------------------------------------
    testWidgets('8. OrbitSidebar renders Supervisor Workspace label in Programme Director navigation', (tester) async {
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdProfile);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrbitSidebar(
              selectedRoute: 'programme_director',
              onRouteSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Supervisor Workspace'), findsOneWidget);
      expect(find.text('Supervision'), findsNothing);
    });

    testWidgets('9. OrbitSidebar renders Supervisor Workspace label in Academic Portal navigation', (tester) async {
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrbitSidebar(
              selectedRoute: 'supervisor_workspace',
              onRouteSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Supervisor Workspace'), findsOneWidget);
      expect(find.text('Supervision'), findsNothing);
    });
  });
}
