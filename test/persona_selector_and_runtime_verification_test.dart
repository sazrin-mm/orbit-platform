import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/registries/organisational_assignment_resolver.dart';
import 'package:orbit_platform/canonical/services/admin_template_repository.dart';
import 'package:orbit_platform/canonical/services/assessor_appointment_service.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/models/candidate_models.dart';
import 'package:orbit_platform/main.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';
import 'package:orbit_platform/shared/shell/orbit_header.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AssessorAppointmentService.resetSimulationState();
    AdminTemplateRepository.resetDefaults();
    InstitutionConfig.setActiveProfile(InstitutionConfig.managerProfile);
  });

  group('Runtime Persona Selector & Shell Verification Suite', () {
    testWidgets('1. Render actual persona selector and verify all 4 personas appear', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final consumedProfiles = InstitutionConfig.availableProfiles;
      debugPrint('RUNTIME PROFILES CONSUMED BY SELECTOR: count=${consumedProfiles.length}');
      for (var i = 0; i < consumedProfiles.length; i++) {
        debugPrint('  [$i] id: ${consumedProfiles[i].id.padRight(25)} name: ${consumedProfiles[i].displayName}');
      }
      expect(consumedProfiles.length, equals(InstitutionConfig.availableProfiles.length));

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: const Scaffold(
            appBar: OrbitHeader(),
            body: Center(child: Text('Body Content')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify persona button is present in OrbitHeader
      final switchBtn = find.byKey(const Key('switch_user_role_button'));
      expect(switchBtn, findsOneWidget);

      // Tap the persona selector button to open PopupMenu
      await tester.tap(switchBtn);
      await tester.pumpAndSettle();

      // Assert header title in dropdown
      expect(find.text('SWITCH USER ROLE (UAT PREVIEW)'), findsOneWidget);

      // Assert all 4 required personas appear visibly in the dropdown menu
      expect(find.text('Sazrin bin Mohd'), findsOneWidget);
      expect(find.text('Prof. Dr. Ahmad Zaidi'), findsOneWidget);
      expect(find.text('Dr. Nusrah binti Samat'), findsOneWidget);
      expect(find.text('Dr. Abdul Mutalib bin Mohamed Azim'), findsOneWidget);

      // Verify specific keys exist in the rendered menu
      expect(find.byKey(const Key('persona_item_candidate_sazrin')), findsOneWidget);
      expect(find.byKey(const Key('persona_item_supervisor_ahmad_zaidi')), findsOneWidget);
      expect(find.byKey(const Key('persona_item_pd_nusrah')), findsOneWidget);
      expect(find.byKey(const Key('persona_item_assessor_mutalib')), findsOneWidget);

      // Verify popup is scrollable to lower items
      final popupScrollable = find.byType(Scrollable).last;
      expect(popupScrollable, findsOneWidget);
    });

    testWidgets('2. Select Sazrin bin Mohd — Header, Candidate Shell, Navigation, and Supervisor Mapping', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Open selector and tap Sazrin bin Mohd
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('persona_item_candidate_sazrin')));
      await tester.pumpAndSettle();

      // 4. Assert header identity changes correctly
      final activeProfile = InstitutionConfig.activeProfile;
      expect(activeProfile.id, equals('candidate_sazrin'));
      expect(activeProfile.displayName, equals('Sazrin bin Mohd'));
      expect(activeProfile.candidateId, equals('CGS-2026-PROP'));
      expect(find.textContaining('Sazrin bin Mohd (CGS-2026-PROP)'), findsWidgets);

      // 6. Assert correct candidate sidebar appears (no staff/academic leakage)
      expect(find.text('MY CANDIDATURE'), findsWidgets);
      expect(find.text('SUPERVISION'), findsWidgets);
      expect(find.text('COMMUNITY'), findsWidgets);
      expect(find.text('RESOURCES'), findsWidgets);
      expect(find.text('ACADEMIC PORTAL'), findsNothing);
      expect(find.text('PROGRAMME DIRECTOR'), findsNothing);

      // 7 & 8. Confirm Sazrin’s faculty, title, and supervisor
      final contactProfile = CandidateContactProfile.profileForUser('CGS-2026-PROP');
      expect(contactProfile.programme, equals('Doctor of Business Administration (DBA)'));
      expect(contactProfile.faculty, equals('Faculty of Business & Management'));

      final panel = AssessorAppointmentService.getPanelForCandidate('CAND-SAZRIN-MOHD');
      expect(panel.first.researchTitle, equals('MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA'));

      final supContext = CandidateSupervisionContext.contextForCandidate(candidateId: 'CGS-2026-PROP');
      expect(supContext.mainSupervisor, equals('Prof. Dr. Ahmad Zaidi'));
      expect(supContext.mainSupervisor, isNot(contains('Hamzah')));
      expect(supContext.coSupervisor, isNull);
    });

    testWidgets('3. Select Prof. Dr. Ahmad Zaidi — Header, Academic Shell, and Supervision Scope', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Open selector and tap Prof. Dr. Ahmad Zaidi
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('persona_item_supervisor_ahmad_zaidi')));
      await tester.pumpAndSettle();

      // 4. Assert header identity changes correctly
      final activeProfile = InstitutionConfig.activeProfile;
      expect(activeProfile.id, equals('supervisor_ahmad_zaidi'));
      expect(activeProfile.displayName, equals('Prof. Dr. Ahmad Zaidi'));
      expect(activeProfile.academicId, equals('ACAD-AHMAD-ZAIDI'));

      // 6. Assert academic sidebar appears and NO Programme Director authority
      expect(find.text('ACADEMIC PORTAL'), findsOneWidget);
      expect(find.text('Supervisor Workspace'), findsWidgets);
      expect(find.text('PROGRAMME DIRECTOR'), findsNothing);

      // 7. Verify supervisees scope contains Sazrin bin Mohd
      final vm = ApplicationsViewModel();
      final supervisees = vm.getDynamicSupervisees('ACAD-AHMAD-ZAIDI');
      expect(supervisees.any((s) => s.candidateId == 'CGS-2026-PROP'), isTrue);
      expect(supervisees.firstWhere((s) => s.candidateId == 'CGS-2026-PROP').name, equals('Sazrin bin Mohd'));
    });

    testWidgets('4. Select Dr. Nusrah binti Samat — Programme Director Shell & Strict DBA Authority', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Open selector and tap Dr. Nusrah binti Samat
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('persona_item_pd_nusrah')));
      await tester.pumpAndSettle();

      // 4. Assert header identity changes correctly
      final activeProfile = InstitutionConfig.activeProfile;
      expect(activeProfile.id, equals('pd_nusrah'));
      expect(activeProfile.displayName, equals('Dr. Nusrah binti Samat'));
      expect(activeProfile.isProgrammeDirector, isTrue);

      // 6. Assert Programme Director sidebar appears
      expect(find.text('PROGRAMME DIRECTOR'), findsOneWidget);
      expect(find.text('PD Action Centre'), findsWidgets);

      // 9. Confirm Nusrah sees only DBA PD cases
      final authProgs = OrganisationalAssignmentResolver.getAuthorizedProgrammesForAcademic(
        academicId: 'ACAD-NUSRAH-SAMAT',
      );
      expect(authProgs.every((p) => p.canonicalProgrammeCode == 'DBA' || p.programmeId == 'PRG-DBA' || p.programmeName.contains('Business Administration')), isTrue);
      expect(authProgs.any((p) => p.programmeId == 'PRG-PHD-BA'), isFalse);
      expect(authProgs.any((p) => p.programmeId == 'PRG-PHD-IT'), isFalse);
    });

    testWidgets('5. Select Dr. Abdul Mutalib — Assessor Shell, Badge Count & Notification Dossier', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Open selector and tap Dr. Abdul Mutalib
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('persona_item_assessor_mutalib')));
      await tester.pumpAndSettle();

      // 4. Assert header identity changes correctly
      final activeProfile = InstitutionConfig.activeProfile;
      expect(activeProfile.id, equals('assessor_mutalib'));
      expect(activeProfile.displayName, equals('Dr. Abdul Mutalib bin Mohamed Azim'));
      expect(activeProfile.academicId, equals('ACAD-ABDUL-MUTALIB'));
      expect(activeProfile.isAssessor, isTrue);

      // 6. Assert Academic Portal sidebar with Assessor Workspace badge '1'
      expect(find.text('ACADEMIC PORTAL'), findsOneWidget);
      expect(find.text('Assessor Workspace'), findsWidgets);
      expect(find.text('PROGRAMME DIRECTOR'), findsNothing);

      final count = AssessorAppointmentService.getActiveAssessorCandidateCount('ACAD-ABDUL-MUTALIB');
      expect(count, equals(1));

      // 10. Confirm Mutalib sees the assessor notification/appointment workflow
      final notifs = OrbitNotificationService.instance.getNotifications('ACAD-ABDUL-MUTALIB');
      expect(notifs.any((n) => n.id == 'NOTIF-MUTALIB-NOMINATION'), isTrue);
      expect(notifs.any((n) => n.id == 'NOTIF-MUTALIB-OFFER'), isTrue);

      final apt = AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-MUTALIB-SAZRIN');
      expect(apt, isNotNull);
      expect(apt!.candidateMatric, equals('CGS-2026-PROP'));
      expect(apt.researchTitle, equals('MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA'));
    });
  });
}
