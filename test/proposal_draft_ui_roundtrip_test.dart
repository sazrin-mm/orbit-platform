import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/services/application_storage_service.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/views/widgets/pgr12_1_submission_modal.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_platform_file.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const String candId = 'CGS-2026-PROP';
  const String candName = 'Sazrin bin Mohd';
  const String appId = 'APP-2026-SAZRIN-PGR12-1';

  setUp(() {
    SharedStorageService.clear();
    ProposalPayloadRepository.clearSession(clearPersistent: true);
    ApplicationStorageService.clearStorage();
  });

  testWidgets('Full UI round trip: Tap checkboxes & declaration -> Save Draft -> Reload VM -> Reopen Modal', (tester) async {
    tester.view.physicalSize = const Size(1440, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    // Instance 1: Initial state
    final vm1 = ApplicationsViewModel();

    // Store proposal payload
    final dummyBytes = Uint8List.fromList(List.generate(1003441, (i) => i % 256));
    ProposalPayloadRepository.persistScopedProposalSync(
      applicationId: appId,
      candidateId: candId,
      documentVersion: 'v1.0',
      file: OrbitPlatformFile(
        name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
        size: dummyBytes.length,
        bytes: dummyBytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
      ),
    );

    // Pump modal 1 directly
    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('modal_app_1'),
        home: Scaffold(
          body: Pgr121SubmissionModal(
            viewModel: vm1,
            candidateId: candId,
            candidateName: candName,
            candidateEmail: 'sazrin@oum.edu.my',
            programme: 'Doctor of Business Administration (DBA)',
            faculty: 'Faculty of Business and Management',
            researchTitle: 'Strategic Agility in Malaysian SMEs',
            supervisors: const [
              AcademicSupervisor(
                name: 'Prof. Dr. Ahmad Zaidi',
                role: 'Main Supervisor',
                affiliation: 'Open University Malaysia (OUM)',
              ),
            ],
            applicationId: appId,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Scroll down to checklist items
    final checklistTitleFinder = find.textContaining('Digital Proposal Formatting Checklist');
    await tester.scrollUntilVisible(checklistTitleFinder, 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();

    final cb0 = find.byType(Checkbox).at(0);
    await tester.scrollUntilVisible(cb0, 100, scrollable: find.byType(Scrollable).first);
    await tester.tap(cb0);
    await tester.pumpAndSettle();

    final cb1 = find.byType(Checkbox).at(1);
    await tester.scrollUntilVisible(cb1, 100, scrollable: find.byType(Scrollable).first);
    await tester.tap(cb1);
    await tester.pumpAndSettle();

    final cb3 = find.byType(Checkbox).at(3);
    await tester.scrollUntilVisible(cb3, 100, scrollable: find.byType(Scrollable).first);
    await tester.tap(cb3);
    await tester.pumpAndSettle();

    // Actual word count field in Section 4
    final actualWordCountField = find.widgetWithText(TextField, 'Enter actual proposal manuscript word count (e.g. 35000)');
    await tester.scrollUntilVisible(actualWordCountField, 200, scrollable: find.byType(Scrollable).first);
    expect(actualWordCountField, findsOneWidget);
    await tester.enterText(actualWordCountField, '32045');
    await tester.pumpAndSettle();

    // Final declaration in Section 5
    final declCheckbox = find.byKey(const ValueKey('pgr12_1_candidate_declaration_checkbox'));
    await tester.scrollUntilVisible(declCheckbox, 200, scrollable: find.byType(Scrollable).first);
    expect(declCheckbox, findsOneWidget);
    await tester.tap(declCheckbox);
    await tester.pumpAndSettle();

    // Save Draft button
    final saveDraftButton = find.widgetWithText(OutlinedButton, 'Save Draft');
    await tester.scrollUntilVisible(saveDraftButton, 200, scrollable: find.byType(Scrollable).first);
    expect(saveDraftButton, findsOneWidget);
    await tester.tap(saveDraftButton);
    await tester.pumpAndSettle();

    // Verify durable storage has the draft
    final rawStored = SharedStorageService.getString(ApplicationStorageService.kApplicationsStorageKey);
    expect(rawStored, isNotNull);
    final decoded = jsonDecode(rawStored!) as List<dynamic>;
    final sazrinAppJson = decoded.firstWhere((a) => a['id'] == appId) as Map<String, dynamic>;
    print('Stored Sazrin actualWordCount: ${sazrinAppJson['actualWordCount']}');
    print('Stored Sazrin isCandidateDeclared: ${sazrinAppJson['isCandidateDeclared']}');
    final storedChecklist = (sazrinAppJson['proposalChecklist'] as List<dynamic>?)?.cast<Map<String, dynamic>>();
    print('Stored item 1 compliant: ${storedChecklist?.firstWhere((i) => i['number'] == 1)['isCandidateCompliant']}');
    print('Stored item 2 compliant: ${storedChecklist?.firstWhere((i) => i['number'] == 2)['isCandidateCompliant']}');
    print('Stored item 3 compliant: ${storedChecklist?.firstWhere((i) => i['number'] == 3)['isCandidateCompliant']}');
    print('Stored item 4 compliant: ${storedChecklist?.firstWhere((i) => i['number'] == 4)['isCandidateCompliant']}');

    expect(sazrinAppJson['actualWordCount'], equals(32045));
    expect(sazrinAppJson['isCandidateDeclared'], isTrue);
    expect(storedChecklist?.firstWhere((i) => i['number'] == 1)['isCandidateCompliant'], isTrue);
    expect(storedChecklist?.firstWhere((i) => i['number'] == 2)['isCandidateCompliant'], isTrue);
    expect(storedChecklist?.firstWhere((i) => i['number'] == 3)['isCandidateCompliant'], isFalse);
    expect(storedChecklist?.firstWhere((i) => i['number'] == 4)['isCandidateCompliant'], isTrue);

    // SIMULATE BROWSER REFRESH: create fresh ViewModel instance vm2 from storage
    final vm2 = ApplicationsViewModel();

    // Pump modal 2 using fresh vm2
    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('modal_app_2'),
        home: Scaffold(
          body: Pgr121SubmissionModal(
            viewModel: vm2,
            candidateId: candId,
            candidateName: candName,
            candidateEmail: 'sazrin@oum.edu.my',
            programme: 'Doctor of Business Administration (DBA)',
            faculty: 'Faculty of Business and Management',
            researchTitle: 'Strategic Agility in Malaysian SMEs',
            supervisors: const [
              AcademicSupervisor(
                name: 'Prof. Dr. Ahmad Zaidi',
                role: 'Main Supervisor',
                affiliation: 'Open University Malaysia (OUM)',
              ),
            ],
            applicationId: appId,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify modal 2 has restored checkboxes in Section 3
    final checklistTitleFinder2 = find.textContaining('Digital Proposal Formatting Checklist');
    await tester.scrollUntilVisible(checklistTitleFinder2, 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();

    final restoredCb1 = tester.widget<Checkbox>(find.byType(Checkbox).at(0));
    final restoredCb2 = tester.widget<Checkbox>(find.byType(Checkbox).at(1));
    final restoredCb3 = tester.widget<Checkbox>(find.byType(Checkbox).at(2));
    final restoredCb4 = tester.widget<Checkbox>(find.byType(Checkbox).at(3));

    print('Modal 2 restored Item 1 value: ${restoredCb1.value}');
    print('Modal 2 restored Item 2 value: ${restoredCb2.value}');
    print('Modal 2 restored Item 3 value: ${restoredCb3.value}');
    print('Modal 2 restored Item 4 value: ${restoredCb4.value}');

    expect(restoredCb1.value, isTrue, reason: 'Item 1 was checked before save draft and should be checked on reopen');
    expect(restoredCb2.value, isTrue, reason: 'Item 2 was checked before save draft and should be checked on reopen');
    expect(restoredCb3.value, isFalse, reason: 'Item 3 was NOT checked before save draft and should remain false');
    expect(restoredCb4.value, isTrue, reason: 'Item 4 was checked before save draft and should be checked on reopen');

    // Verify modal 2 has the restored word count in Section 4
    final actualWordCountField2 = find.widgetWithText(TextField, 'Enter actual proposal manuscript word count (e.g. 35000)');
    await tester.scrollUntilVisible(actualWordCountField2, 200, scrollable: find.byType(Scrollable).first);
    expect(actualWordCountField2, findsOneWidget);
    final tf = tester.widget<TextField>(actualWordCountField2);
    print('Modal 2 restored word count text: "${tf.controller?.text}"');
    expect(tf.controller?.text, equals('32045'));

    // Verify declaration in Section 5
    final declCheckbox2 = find.byKey(const ValueKey('pgr12_1_candidate_declaration_checkbox'));
    await tester.scrollUntilVisible(declCheckbox2, 200, scrollable: find.byType(Scrollable).first);
    expect(declCheckbox2, findsOneWidget);
    final cbDecl = tester.widget<Checkbox>(declCheckbox2);
    print('Modal 2 restored Declaration value: ${cbDecl.value}');
    expect(cbDecl.value, isTrue, reason: 'Declaration was checked before save draft and should be checked on reopen');
  });
}
