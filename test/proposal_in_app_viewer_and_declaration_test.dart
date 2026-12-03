import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/services/application_storage_service.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/views/widgets/pgr12_1_submission_modal.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr12_1_proposal_viewer_modal.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_platform_file.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';
import 'package:orbit_platform/shared/widgets/orbit_in_app_pdf_viewer.dart';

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

  group('R4 Repaired Behaviors Test Suite', () {
    test('Requirement 3: Authentic PDF Payload page count derived accurately from binary stream', () {
      final docFile = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
      expect(docFile.existsSync(), isTrue);
      final bytes = docFile.readAsBytesSync();
      expect(bytes.length, equals(docFile.lengthSync()));

      // Derive page count from actual binary stream (not hardcoded)
      final derivedPages = ProposalPayloadRepository.derivePageCount(bytes);
      expect(derivedPages, equals(120), reason: 'Authentic Sazrin proposal PDF contains exactly 120 pages');
    });

    testWidgets('Requirement 2: Read-only mode displays genuine false declaration, never fabricates true', (tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final vm = ApplicationsViewModel();

      // Case with isCandidateDeclared = false
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr121SubmissionModal(
              viewModel: vm,
              candidateId: candId,
              candidateName: candName,
              candidateEmail: 'sazrin@oum.edu.my',
              programme: 'Doctor of Business Administration (DBA)',
              faculty: 'Faculty of Business and Management',
              researchTitle: 'Strategic Agility in Malaysian SMEs',
              supervisors: const [],
              applicationId: appId,
              isReadOnly: true, // READ-ONLY MODE
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final declCheckbox = find.byKey(const ValueKey('pgr12_1_candidate_declaration_checkbox'));
      await tester.scrollUntilVisible(declCheckbox, 200, scrollable: find.byType(Scrollable).first);
      expect(declCheckbox, findsOneWidget);

      final cbWidget = tester.widget<Checkbox>(declCheckbox);
      expect(cbWidget.value, isFalse, reason: 'Read-only mode MUST NOT force candidate declaration to true');
      expect(cbWidget.onChanged, isNull, reason: 'Read-only mode MUST disable editing of declaration');
    });

    testWidgets('Requirement 1: Second edit/save/load cycle successfully updates and persists values', (tester) async {
      tester.view.physicalSize = const Size(1440, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final vm1 = ApplicationsViewModel();

      // Setup draft 1
      vm1.saveCandidatePgr12_1Draft(
        candidateId: candId,
        candidateName: candName,
        candidateEmail: 'sazrin@oum.edu.my',
        faculty: 'Faculty of Business and Management',
        programme: 'Doctor of Business Administration (DBA)',
        researchTitle: 'Strategic Agility in Malaysian SMEs',
        supervisors: const [],
        actualWordCount: 32045,
        isCandidateDeclared: false,
        applicationId: appId,
        proposalChecklist: authoritativeProposalFormattingChecklist.map((i) {
          if (i.number == 1) return i.copyWith(isCandidateCompliant: true);
          return i.copyWith(isCandidateCompliant: false);
        }).toList(),
      );

      // Verify draft 1 in storage
      final app1 = vm1.applications.firstWhere((a) => a.id == appId);
      expect(app1.proposalChecklist?.firstWhere((i) => i.number == 1).isCandidateCompliant, isTrue);
      expect(app1.proposalChecklist?.firstWhere((i) => i.number == 2).isCandidateCompliant, isFalse);
      expect(app1.isCandidateDeclared, isFalse);

      // Second save cycle: update item 2 to true, declaration to true
      vm1.saveCandidatePgr12_1Draft(
        candidateId: candId,
        candidateName: candName,
        candidateEmail: 'sazrin@oum.edu.my',
        faculty: 'Faculty of Business and Management',
        programme: 'Doctor of Business Administration (DBA)',
        researchTitle: 'Strategic Agility in Malaysian SMEs',
        supervisors: const [],
        actualWordCount: 32100,
        isCandidateDeclared: true,
        applicationId: appId,
        proposalChecklist: authoritativeProposalFormattingChecklist.map((i) {
          if (i.number == 1 || i.number == 2) return i.copyWith(isCandidateCompliant: true);
          return i.copyWith(isCandidateCompliant: false);
        }).toList(),
      );

      // Verify durable persistence reflects second save
      final rawStored = SharedStorageService.getString(ApplicationStorageService.kApplicationsStorageKey);
      final decoded = jsonDecode(rawStored!) as List<dynamic>;
      final appJson = decoded.firstWhere((a) => a['id'] == appId) as Map<String, dynamic>;
      expect(appJson['actualWordCount'], equals(32100));
      expect(appJson['isCandidateDeclared'], isTrue);

      final checklist = (appJson['proposalChecklist'] as List<dynamic>).cast<Map<String, dynamic>>();
      expect(checklist.firstWhere((i) => i['number'] == 1)['isCandidateCompliant'], isTrue);
      expect(checklist.firstWhere((i) => i['number'] == 2)['isCandidateCompliant'], isTrue);
      expect(checklist.firstWhere((i) => i['number'] == 3)['isCandidateCompliant'], isFalse);

      // Fresh VM load restores second save state
      final vm2 = ApplicationsViewModel();
      expect(vm2.getCandidateDraftWordCount(candId, ApplicationType.pgr12_1ProposalDefence), equals(32100));
      expect(vm2.getCandidatePgr12_1Declaration(candId, applicationId: appId), isTrue);
      expect(vm2.getProposalChecklist(candId, applicationId: appId).firstWhere((i) => i.number == 2).isCandidateCompliant, isTrue);
    });

    testWidgets('Requirement 3: Pgr12_1ProposalViewerModal embeds OrbitInAppPdfViewer with original document bytes', (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final docFile = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
      final bytes = docFile.readAsBytesSync();

      // Store authentic scoped proposal
      ProposalPayloadRepository.storeScopedProposal(
        applicationId: appId,
        candidateId: candId,
        documentVersion: 'v1.0',
        file: OrbitPlatformFile(
          name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
          size: bytes.length,
          bytes: bytes,
          extension: 'pdf',
          mimeType: 'application/pdf',
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Pgr12_1ProposalViewerModal(
              candidateName: candName,
              candidateId: candId,
              applicationId: appId,
              programme: 'Doctor of Business Administration (DBA)',
              faculty: 'Faculty of Business and Management',
              researchTitle: 'Strategic Agility in Malaysian SMEs',
              documentName: 'Proposal for PD_Sazrin Bin Mohd.pdf',
              documentSize: '1,003,441 bytes',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify authentic in-app viewer is mounted
      expect(find.byType(OrbitInAppPdfViewer), findsOneWidget);

      final viewerWidget = tester.widget<OrbitInAppPdfViewer>(find.byType(OrbitInAppPdfViewer));
      expect(viewerWidget.bytes, isNotNull);
      expect(viewerWidget.bytes!.length, equals(bytes.length));
      expect(viewerWidget.filename, equals('Proposal for PD_Sazrin Bin Mohd.pdf'));

      // Download button still present
      expect(find.byKey(const ValueKey('pgr12_1_proposal_download_open_button')), findsOneWidget);

      // Verify submitted labels (never fabricated green 'Verified' without verification evidence)
      expect(find.text('Submitted Research Proposal (Chapters 1–3)'), findsOneWidget);
      expect(find.textContaining('Submitted Doctoral Proposal — Awaiting Supervisor Verification'), findsOneWidget);
    });

    testWidgets('Requirement 3b: Pgr12_1ProposalViewerModal displays truthful draft labels when viewing unsubmitted draft', (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final docFile = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
      final bytes = docFile.readAsBytesSync();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr12_1ProposalViewerModal(
              candidateName: candName,
              candidateId: candId,
              applicationId: appId,
              programme: 'Doctor of Business Administration (DBA)',
              faculty: 'Faculty of Business and Management',
              researchTitle: 'Strategic Agility in Malaysian SMEs',
              documentName: 'Proposal for PD_Sazrin Bin Mohd.pdf',
              documentSize: '1,003,441 bytes',
              isDraft: true,
              proposalFile: OrbitPlatformFile(
                name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
                size: bytes.length,
                bytes: bytes,
                extension: 'pdf',
                mimeType: 'application/pdf',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify truthful draft labels
      expect(find.text('Draft Research Proposal (Chapters 1–3)'), findsOneWidget);
      expect(find.textContaining('Draft attachment — not submitted'), findsOneWidget);
      expect(find.text('PROPOSAL DRAFT PARTICULARS'), findsOneWidget);
      expect(find.text('Draft V1'), findsOneWidget);

      // Verify authentic in-app viewer is mounted
      expect(find.byType(OrbitInAppPdfViewer), findsOneWidget);
    });
  });
}
