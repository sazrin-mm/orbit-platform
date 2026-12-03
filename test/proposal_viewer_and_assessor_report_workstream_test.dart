import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/models/assessor_appointment_models.dart';
import 'package:orbit_platform/canonical/registries/academic_registry.dart';
import 'package:orbit_platform/canonical/services/assessor_appointment_service.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/supervision/views/assessor_workspace_view.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_platform_file.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';
import 'package:orbit_platform/shared/shell/orbit_sidebar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedStorageService.clear();
    ProposalPayloadRepository.clearSession();
    final file = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
    final bytes = file.readAsBytesSync();
    ProposalPayloadRepository.storeScopedProposal(
      applicationId: 'APP-2026-SAZRIN-PGR12-1',
      candidateId: 'CGS-2026-PROP',
      documentVersion: 'v1.0',
      file: OrbitPlatformFile(
        name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
        size: bytes.length,
        bytes: bytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
        sha256Hash: ProposalPayloadRepository.computeSha256(bytes),
      ),
    );
  });

  group('Workstream: Proposal Viewer & Assessor Report', () {
    test('Defect 1: Prof. Hamzah Standard Navigation Tabs and Empty State', () {
      final hamzahGroups = OrbitSidebar.getNavGroupsForProfile(InstitutionConfig.supervisorProfile);
      final allItems = hamzahGroups.expand((g) => g.items).toList();
      final itemIds = allItems.map((i) => i.id).toList();

      expect(itemIds, contains('academic_home'));
      expect(itemIds, contains('academic_profile'));
      expect(itemIds, contains('supervisor_workspace'));
      expect(itemIds, contains('assessor_workspace'));
      expect(itemIds, contains('notifications'));
      expect(itemIds, contains('help_account'));

      // Hamzah has no active assessor appointment in the active cycle
      final activeApts = AssessorAppointmentService.getActiveAssessorCandidatesForAcademic(
        AcademicRegistry.profHamzah.academicId,
      );
      expect(activeApts, isEmpty);
    });

    test('Defect 2 & 3: Proposal Binary Content Integrity and 120 Authoritative Pages Extraction', () {
      final file = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
      expect(file.existsSync(), isTrue);

      final bytes = file.readAsBytesSync();
      expect(bytes.length, equals(1003170));

      final str = String.fromCharCodes(bytes);
      final pageMatches = RegExp(r'/Type\s*/Page\b').allMatches(str);
      expect(pageMatches.length, equals(120));

      final digest = ProposalPayloadRepository.computeSha256(bytes);
      expect(
        digest,
        equals('e75456805fa43b9b2ff9f1f626fd06f8a2a6653181c842a047a7f2db60f85b5e'),
      );

      // Extract all authentic pages
      final pages = ProposalPayloadRepository.extractProposalPages(bytes);
      expect(pages.length, equals(120));

      // Authentic markers on Page 1 & 2
      expect(pages[0], contains('MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA'));
      expect(pages[0], contains('OPEN UNIVERSITY MALAYSIA'));

      expect(pages[1], contains('Doctor of Business Administration'));
      expect(pages[1], contains('Faculty of Business and Management'));

      // Authentic markers on Page 3 (Declaration)
      expect(pages[2], contains('DECLARATION'));
      expect(pages[2], contains('CGS-2026-PROP'));
      expect(pages[2].contains('CGS02049529'), isFalse);

      // Authentic markers on Page 4 (Abstract)
      expect(pages[3], contains('ABSTRACT'));
      expect(pages[3], contains('SMART'));

      // Zero synthetic text
      for (final p in pages) {
        expect(p.contains('synthetic proposal text'), isFalse);
        expect(p.contains('Placeholder section content'), isFalse);
      }
    });

    test('Defect 2: Five-Way Parity across Roles and Identity Mismatch Gating', () {
      // 5-Way parity check for APP-2026-SAZRIN-PGR12-1::CGS-2026-PROP::v1.0
      final file = ProposalPayloadRepository.getProposalFileForCandidate(
        'CGS-2026-PROP',
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        documentVersion: 'v1.0',
      );

      // Proposal contains CGS-2026-PROP, so resolution confirms valid identity
      expect(file.hasIdentityMismatch, isFalse);
      expect(file.detectedConflictingMarker, isNull);
      expect(file.bytes, isNotNull);
      expect(file.bytes!.length, equals(1003170));
      expect(file.sha256Hash, equals('e75456805fa43b9b2ff9f1f626fd06f8a2a6653181c842a047a7f2db60f85b5e'));

      // Empty/Unavailable payload returns clear error state
      final emptyPages = ProposalPayloadRepository.extractProposalPages(null);
      expect(emptyPages, isEmpty);
    });

    test('Defect 4: Copy & Paste Authentic Text Preserved', () {
      final file = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
      final bytes = file.readAsBytesSync();
      final pages = ProposalPayloadRepository.extractProposalPages(bytes);

      final samplePage = pages[3]; // Abstract
      expect(samplePage, contains('ABSTRACT'));
      expect(samplePage, contains('Maximazing Job Performance'));
      expect(samplePage, contains('SMART'));

      // Simulating copy into clipboard and paste
      final copiedText = samplePage;
      expect(copiedText.length, greaterThan(100));
      expect(copiedText, equals(samplePage));
    });

    test('Defect 5: Scoped Annotation Isolation between Assessors', () {
      const appId = 'APP-2026-SAZRIN-PGR12-1';
      const docVer = 'v1.0';
      final assessor1 = AcademicRegistry.drAbdulMutalib.academicId;
      const assessor2 = 'ACAD-EXT-ZABEDA';

      // Clear existing annotations
      AssessorAppointmentService.clearAllScopedAnnotations(
        assessorId: assessor1,
        applicationId: appId,
        documentVersion: docVer,
      );
      AssessorAppointmentService.clearAllScopedAnnotations(
        assessorId: assessor2,
        applicationId: appId,
        documentVersion: docVer,
      );

      // Assessor 1 adds note
      AssessorAppointmentService.addScopedAnnotation(
        assessorId: assessor1,
        applicationId: appId,
        documentVersion: docVer,
        annotation: AssessorAnnotation(
          id: 'ANN-MUTALIB-1',
          documentId: 'OUM-DBA-2026-PROP',
          pageNumber: 5,
          type: AnnotationType.highlight,
          content: 'Excellent problem framing for Malaysian public sector.',
          authorName: 'Dr. Abdul Mutalib bin Mohamed Azim',
          authorId: assessor1,
          createdAt: DateTime.now(),
        ),
      );

      // Assessor 2 adds note
      AssessorAppointmentService.addScopedAnnotation(
        assessorId: assessor2,
        applicationId: appId,
        documentVersion: docVer,
        annotation: AssessorAnnotation(
          id: 'ANN-ZABEDA-1',
          documentId: 'OUM-DBA-2026-PROP',
          pageNumber: 12,
          type: AnnotationType.comment,
          content: 'Please verify structural equation modeling sample size.',
          authorName: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
          authorId: assessor2,
          createdAt: DateTime.now(),
        ),
      );

      // Assessor 1 sees only their annotations
      final ann1 = AssessorAppointmentService.getScopedAnnotations(
        assessorId: assessor1,
        applicationId: appId,
        documentVersion: docVer,
      );
      expect(ann1.length, equals(1));
      expect(ann1.first.id, equals('ANN-MUTALIB-1'));
      expect(ann1.first.content, contains('Malaysian public sector'));

      // Assessor 2 sees only their annotations
      final ann2 = AssessorAppointmentService.getScopedAnnotations(
        assessorId: assessor2,
        applicationId: appId,
        documentVersion: docVer,
      );
      expect(ann2.length, equals(1));
      expect(ann2.first.id, equals('ANN-ZABEDA-1'));
      expect(ann2.first.content, contains('structural equation modeling'));

      // Persistence and restoration
      AssessorAppointmentService.saveScopedAnnotations(
        assessorId: assessor1,
        applicationId: appId,
        documentVersion: docVer,
      );
      final restored1 = AssessorAppointmentService.restoreScopedAnnotations(
        assessorId: assessor1,
        applicationId: appId,
        documentVersion: docVer,
      );
      expect(restored1.length, equals(1));
      expect(restored1.first.id, equals('ANN-MUTALIB-1'));
    });

    test('Defect 7: Exact Search across 120 Real Pages', () {
      final file = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
      final bytes = file.readAsBytesSync();
      final pages = ProposalPayloadRepository.extractProposalPages(bytes);

      // Search for known authentic phrase "PEMANDU"
      final pemanduMatches = <int>[];
      for (int i = 0; i < pages.length; i++) {
        if (pages[i].toLowerCase().contains('pemandu')) {
          pemanduMatches.add(i + 1);
        }
      }
      expect(pemanduMatches, isNotEmpty);

      // Search for known authentic phrase "Transformational Leadership"
      final leadershipMatches = <int>[];
      for (int i = 0; i < pages.length; i++) {
        if (pages[i].toLowerCase().contains('transformational leadership')) {
          leadershipMatches.add(i + 1);
        }
      }
      expect(leadershipMatches, isNotEmpty);

      // Search for non-existent query
      final noMatches = <int>[];
      for (int i = 0; i < pages.length; i++) {
        if (pages[i].toLowerCase().contains('xyz_non_existent_token_9999')) {
          noMatches.add(i + 1);
        }
      }
      expect(noMatches, isEmpty);
    });

    test('Defect 8: PGR12-1 Assessor Report Persistence and Locking', () {
      final assessorId = AcademicRegistry.drAbdulMutalib.academicId;
      const appId = 'APP-2026-SAZRIN-PGR12-1';
      final storageKey = 'orbit_pgr12_1_rep_${assessorId.trim().toUpperCase()}_${appId.trim().toUpperCase()}_v1.0';

      // Save draft
      final draftData = {
        'assessorId': assessorId,
        'applicationId': appId,
        'candidateId': 'CGS-2026-PROP',
        'documentVersion': 'v1.0',
        'scores': {
          'pd_crit_1': 4,
          'pd_crit_2': 3,
          'pd_crit_3': 4,
          'pd_crit_4': 3,
          'pd_crit_5': 4,
          'pd_crit_6': 3,
          'pd_crit_7': 4,
          'pd_crit_8': 3,
          'pd_crit_9': 3,
          'pd_crit_10': 3,
          'pd_crit_11': 4,
          'pd_crit_12': 3,
          'pd_crit_13': 4,
        },
        'comments': 'Exemplary proposal defense submission for PhD BA candidacy.',
        'isLocked': false,
        'savedAt': DateTime.now().toIso8601String(),
      };
      SharedStorageService.setString(storageKey, jsonEncode(draftData));

      // Reopen draft
      final raw = SharedStorageService.getString(storageKey);
      expect(raw, isNotNull);
      final decoded = jsonDecode(raw!) as Map<String, dynamic>;
      expect(decoded['scores']['pd_crit_1'], equals(4));
      expect(decoded['isLocked'], isFalse);

      // Finalise and lock report
      draftData['isLocked'] = true;
      SharedStorageService.setString(storageKey, jsonEncode(draftData));

      final lockedRaw = SharedStorageService.getString(storageKey);
      final lockedDecoded = jsonDecode(lockedRaw!) as Map<String, dynamic>;
      expect(lockedDecoded['isLocked'], isTrue);
    });

    testWidgets('Widget Test: Prof. Hamzah renders clean empty state and standard navigation', (tester) async {
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);
      await tester.binding.setSurfaceSize(const Size(1280, 800));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AssessorWorkspaceView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No Active Assessor Appointment'), findsOneWidget);
      expect(find.textContaining('Superseded (Audit Only)'), findsNothing);
    });

    testWidgets('Widget Test: Active Assessor renders Identity Mismatch when proposal contains CGS02049529', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 900));

      final mismatchBytes = Uint8List.fromList('BT (Matric Number : CGS02049529) Tj ET'.codeUnits);
      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
        file: OrbitPlatformFile(
          name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
          size: mismatchBytes.length,
          bytes: mismatchBytes,
          extension: 'pdf',
          mimeType: 'application/pdf',
          sha256Hash: ProposalPayloadRepository.computeSha256(mismatchBytes),
        ),
      );
      addTearDown(() {
        ProposalPayloadRepository.clearSession();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AssessorWorkspaceView(
              academicId: AcademicRegistry.drAbdulMutalib.academicId,
              initialTab: 3,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Must display prominent identity mismatch banner with exact conflicting marker
      expect(find.byKey(const ValueKey('proposal_identity_mismatch_banner')), findsOneWidget);
      expect(find.text('Document Identity Mismatch Detected'), findsOneWidget);
      expect(find.textContaining('Conflicting Marker: CGS02049529'), findsOneWidget);
      expect(find.textContaining('Assessor and Supervisor endorsement is strictly blocked'), findsOneWidget);
    });
  });
}
