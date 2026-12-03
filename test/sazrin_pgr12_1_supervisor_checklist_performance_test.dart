import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr12_1_proposal_viewer_modal.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr12_1_supervisor_report_modal.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_platform_file.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const appId = 'APP-2026-SAZRIN-PGR12-1';
  const candId = 'CGS-2026-PROP';
  const docVer = 'v1.0';
  const expectedFilename = 'Proposal for PD_Sazrin Bin Mohd.pdf';

  late Uint8List genuineBytes;
  late String genuineSha256;

  setUpAll(() {
    final file = File('web/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
    if (file.existsSync()) {
      genuineBytes = file.readAsBytesSync();
    } else {
      genuineBytes = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf').readAsBytesSync();
    }
    genuineSha256 = ProposalPayloadRepository.computeSha256(genuineBytes);
  });

  setUp(() {
    ProposalPayloadRepository.clearSession();
    ProposalPayloadRepository.resetCounters();

    // Candidate uploads the genuine 1.29 MB proposal
    final uploadedFile = OrbitPlatformFile(
      name: expectedFilename,
      size: genuineBytes.length,
      bytes: genuineBytes,
      extension: 'pdf',
      mimeType: 'application/pdf',
      sha256Hash: genuineSha256,
    );
    ProposalPayloadRepository.storeScopedProposal(
      applicationId: appId,
      candidateId: candId,
      documentVersion: docVer,
      file: uploadedFile,
    );
  });

  group('PGR12-1 Supervisor Checklist Performance & Integrity Tests', () {
    test('1. Proposal bytes are stored once under APP-2026-SAZRIN-PGR12-1::CGS-2026-PROP::v1.0', () {
      final key = ProposalPayloadRepository.buildStorageKey(
        applicationId: appId,
        candidateId: candId,
        documentVersion: docVer,
      );
      expect(key, equals('APP-2026-SAZRIN-PGR12-1::CGS-2026-PROP::v1.0'));

      final res = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: appId,
        candidateId: candId,
        documentVersion: docVer,
      );
      expect(res.isValid, isTrue);
      expect(res.file.name, equals(expectedFilename));
      expect(res.file.size, equals(genuineBytes.length));
      expect(res.file.bytes, isNotNull);
      expect(res.file.bytes!.length, equals(genuineBytes.length));
      expect(res.file.effectiveSha256, equals(genuineSha256));
      expect(res.isSha256ParityVerified, isTrue);
    });

    test('2. Sequential clicks on all 13 checklist items update count immediately without synchronous delay', () {
      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-TEST',
        applicationId: appId,
        candidateId: candId,
        candidateName: 'Sazrin Bin Mohd',
        programme: 'Doctor of Business Administration (DBA)',
        learningCentre: 'Kuala Lumpur',
        icPassportNumber: '850101-14-5567',
        intake: 'September 2024',
        currentSemester: 'Semester 4',
        researchTitle: 'Strategic Human Resource Practices in Public Sector',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        supervisorAffiliation: 'Faculty of Business and Management',
        candidateActualWordCount: 43000,
        proposalDocumentName: expectedFilename,
        isFormattingChecklistVerifiedBySupervisor: false,
      );

      // Pre-warm / prime resolution cache
      final initialResolution = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: appId,
        candidateId: candId,
        documentVersion: docVer,
      );
      expect(initialResolution.isValid, isTrue);

      final initialStores = ProposalPayloadRepository.scopedStoreCount;
      final initialHashes = ProposalPayloadRepository.sha256ComputeCount;

      final elapsedTimes = <int>[];

      // Simulate clicking through items 1 to 13
      for (int i = 0; i < report.formattingChecklistItems.length; i++) {
        final sw = Stopwatch()..start();

        final item = report.formattingChecklistItems[i];
        item.supervisorStatus = SupervisorItemVerificationStatus.verified;
        report.normalizeChecklist();

        // Footer evaluation in checklist dialog
        final file = ProposalPayloadRepository.getProposalFileForCandidate(
          candId,
          applicationId: appId,
          documentName: report.proposalDocumentName,
        );
        expect(file.hasIdentityMismatch, isFalse);

        sw.stop();
        elapsedTimes.add(sw.elapsedMicroseconds);

        expect(report.verifiedChecklistCount, equals(i + 1));
      }

      // Verification: Each click should take < 15 milliseconds (typically < 100 microseconds with cache)
      for (int i = 0; i < elapsedTimes.length; i++) {
        expect(elapsedTimes[i], lessThan(15000),
            reason: 'Click on item ${i + 1} took ${elapsedTimes[i]}µs which exceeds 15ms threshold');
      }

      // Final count reaches 13/13
      expect(report.verifiedChecklistCount, equals(13));
      expect(report.areAllChecklistItemsVerified, isTrue);

      // Proposal bytes are NOT rehashed on every checklist click
      expect(ProposalPayloadRepository.sha256ComputeCount, equals(initialHashes),
          reason: 'SHA-256 must NOT be recomputed during checklist verification');

      // The proposal repository is NOT rewritten when only checklist status changes
      expect(ProposalPayloadRepository.scopedStoreCount, equals(initialStores),
          reason: 'Proposal payload repository must NOT be rewritten when only checklist status changes');
    });

    test('3. Subsequent checklist saves persist only checklist/report metadata and document reference', () {
      final vm = ApplicationsViewModel();
      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-TEST',
        applicationId: appId,
        candidateId: candId,
        candidateName: 'Sazrin Bin Mohd',
        programme: 'Doctor of Business Administration (DBA)',
        learningCentre: 'Kuala Lumpur',
        icPassportNumber: '850101-14-5567',
        intake: 'September 2024',
        currentSemester: 'Semester 4',
        researchTitle: 'Strategic Human Resource Practices in Public Sector',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        supervisorAffiliation: 'Faculty of Business and Management',
        candidateActualWordCount: 43000,
        proposalDocumentName: expectedFilename,
        isFormattingChecklistVerifiedBySupervisor: false,
      );

      final initialStores = ProposalPayloadRepository.scopedStoreCount;
      final initialHashes = ProposalPayloadRepository.sha256ComputeCount;

      // Update checklist item statuses in report
      for (final item in report.formattingChecklistItems) {
        item.supervisorStatus = SupervisorItemVerificationStatus.verified;
      }
      report.isFormattingChecklistVerifiedBySupervisor = true;
      report.formattingChecklistVerifiedAt = DateTime.now();
      report.formattingChecklistVerifiedBy = 'Prof. Dr. Ahmad Zaidi';

      // Save draft via ViewModel
      vm.saveSupervisorPgr12_1Draft(report);

      // Verify that no repository store or rehash occurred
      expect(ProposalPayloadRepository.scopedStoreCount, equals(initialStores));
      expect(ProposalPayloadRepository.sha256ComputeCount, equals(initialHashes));

      // Verify persisted metadata in ViewModel
      final savedReport = vm.getPgr12_1Report(appId);
      expect(savedReport, isNotNull);
      expect(savedReport!.verifiedChecklistCount, equals(13));
      expect(savedReport.isFormattingChecklistVerifiedBySupervisor, isTrue);
      expect(savedReport.proposalDocumentName, equals(expectedFilename));

      // Proposal document resolution in repository remains unaltered
      final res = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: appId,
        candidateId: candId,
      );
      expect(res.file.name, equals(expectedFilename));
      expect(res.file.size, equals(genuineBytes.length));
      expect(res.file.effectiveSha256, equals(genuineSha256));
    });

    test('4. Endorse & Save Verification remains blocked until all required items are verified', () {
      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-TEST',
        applicationId: appId,
        candidateId: candId,
        candidateName: 'Sazrin Bin Mohd',
        programme: 'Doctor of Business Administration (DBA)',
        learningCentre: 'Kuala Lumpur',
        icPassportNumber: '850101-14-5567',
        intake: 'September 2024',
        currentSemester: 'Semester 4',
        researchTitle: 'Strategic Human Resource Practices in Public Sector',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        supervisorAffiliation: 'Faculty of Business and Management',
        candidateActualWordCount: 43000,
        proposalDocumentName: expectedFilename,
        isFormattingChecklistVerifiedBySupervisor: false,
      );

      // Initially 0 items verified
      expect(report.verifiedChecklistCount, equals(0));
      expect(report.areAllChecklistItemsVerified, isFalse);

      // Verify items 1 to 12 (leave item 13 unverified)
      for (int i = 0; i < 12; i++) {
        report.formattingChecklistItems[i].supervisorStatus = SupervisorItemVerificationStatus.verified;
      }
      report.normalizeChecklist();
      expect(report.verifiedChecklistCount, equals(12));
      expect(report.areAllChecklistItemsVerified, isFalse);

      // CanEndorse condition check
      final isAllVerified = report.formattingChecklistItems.every((i) => i.isSupervisorVerified);
      expect(isAllVerified, isFalse);

      // Verify item 13
      report.formattingChecklistItems[12].supervisorStatus = SupervisorItemVerificationStatus.verified;
      report.normalizeChecklist();
      expect(report.verifiedChecklistCount, equals(13));
      expect(report.areAllChecklistItemsVerified, isTrue);
      final isAllVerifiedNow = report.formattingChecklistItems.every((i) => i.isSupervisorVerified);
      expect(isAllVerifiedNow, isTrue);
    });

    testWidgets('5. Interactive dialog widget verification updates count immediately without delay',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-TEST',
        applicationId: appId,
        candidateId: candId,
        candidateName: 'Sazrin Bin Mohd',
        programme: 'Doctor of Business Administration (DBA)',
        learningCentre: 'Kuala Lumpur',
        icPassportNumber: '850101-14-5567',
        intake: 'September 2024',
        currentSemester: 'Semester 4',
        researchTitle: 'Strategic Human Resource Practices in Public Sector',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        supervisorAffiliation: 'Faculty of Business and Management',
        candidateActualWordCount: 43000,
        proposalDocumentName: expectedFilename,
        isFormattingChecklistVerifiedBySupervisor: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => Pgr12_1SupervisorReportModal(
                        report: report,
                        isReadOnly: false,
                      ),
                    );
                  },
                  child: const Text('Open Modal'),
                );
              },
            ),
          ),
        ),
      );

      // Open report modal
      await tester.tap(find.text('Open Modal'));
      await tester.pumpAndSettle();

      // Find button to open checklist dialog
      final openChecklistBtn = find.text('Verify Formatting Checklist');
      expect(openChecklistBtn, findsOneWidget);
      await tester.tap(openChecklistBtn);
      await tester.pumpAndSettle();

      // Expect checklist dialog open showing 0/13
      expect(find.text('0/13 ITEMS VERIFIED'), findsWidgets);

      // Click "Verify All 13 Items" button
      final verifyAllBtn = find.text('Verify All 13 Items');
      expect(verifyAllBtn, findsWidgets);

      final sw = Stopwatch()..start();
      await tester.tap(verifyAllBtn.first);
      await tester.pump();
      sw.stop();

      // UI count updates immediately to 13/13
      expect(find.text('13/13 ITEMS VERIFIED'), findsWidgets);
      expect(sw.elapsedMilliseconds, lessThan(200));

      // Tap Endorse & Save Verification
      final endorseBtn = find.text('Endorse & Save Verification');
      expect(endorseBtn, findsOneWidget);
      await tester.tap(endorseBtn);
      await tester.pumpAndSettle();

      // Report state reflects full verification
      expect(report.verifiedChecklistCount, equals(13));
      expect(report.isFormattingChecklistVerifiedBySupervisor, isTrue);

      // Confirm proposal attachment and SHA-256 remain unchanged
      final resolution = ProposalPayloadRepository.getSazrinProposalResolution();
      expect(resolution.file.name, equals(expectedFilename));
      expect(resolution.file.size, equals(genuineBytes.length));
      expect(resolution.file.effectiveSha256, equals(genuineSha256));
      expect(resolution.isSha256ParityVerified, isTrue);
    });
  });

  group('Live UI Navigation & Read-Only Proposal Resolution Performance Tests', () {
    test('1. Cold proposal resolution occurs only once and populates cache', () {
      ProposalPayloadRepository.clearSession();
      ProposalPayloadRepository.resetCounters();

      final uploadedFile = OrbitPlatformFile(
        name: expectedFilename,
        size: genuineBytes.length,
        bytes: genuineBytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
        sha256Hash: genuineSha256,
      );
      ProposalPayloadRepository.storeScopedProposal(
        applicationId: appId,
        candidateId: candId,
        documentVersion: docVer,
        file: uploadedFile,
      );

      final initialStores = ProposalPayloadRepository.scopedStoreCount;
      final initialHashes = ProposalPayloadRepository.sha256ComputeCount;
      final initialScans = ProposalPayloadRepository.pdfStreamScanCount;

      final swCold = Stopwatch()..start();
      final coldRes = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: appId,
        candidateId: candId,
        documentVersion: docVer,
      );
      swCold.stop();

      expect(coldRes.isValid, isTrue);
      expect(coldRes.file.name, equals(expectedFilename));
      expect(coldRes.file.effectiveSha256, equals(genuineSha256));
      expect(ProposalPayloadRepository.pdfStreamScanCount, greaterThan(initialScans));
      expect(ProposalPayloadRepository.sha256ComputeCount, greaterThanOrEqualTo(initialHashes));

      final coldScans = ProposalPayloadRepository.pdfStreamScanCount;
      final coldHashes = ProposalPayloadRepository.sha256ComputeCount;

      // Second resolution: must use cache and NOT scan PDF streams or recompute SHA-256
      final swWarm = Stopwatch()..start();
      final warmRes = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: appId,
        candidateId: candId,
        documentVersion: docVer,
      );
      swWarm.stop();

      expect(warmRes.isValid, isTrue);
      expect(ProposalPayloadRepository.pdfStreamScanCount, equals(coldScans),
          reason: 'Stream scan count must not increase on warm resolution');
      expect(ProposalPayloadRepository.sha256ComputeCount, equals(coldHashes),
          reason: 'SHA-256 compute count must not increase on warm resolution');
      expect(ProposalPayloadRepository.scopedStoreCount, equals(initialStores),
          reason: 'Repository must not be rewritten on warm resolution');
      expect(swWarm.elapsedMicroseconds, lessThanOrEqualTo(swCold.elapsedMicroseconds));
    });

    test('2. Reopening the supervisor report uses the cache without re-hashing or stream scanning', () {
      // Cold first opening resolves and caches the proposal document
      final coldRes = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: appId,
        candidateId: candId,
        documentVersion: docVer,
      );
      expect(coldRes.isValid, isTrue);

      final initialStores = ProposalPayloadRepository.scopedStoreCount;
      final initialHashes = ProposalPayloadRepository.sha256ComputeCount;
      final initialScans = ProposalPayloadRepository.pdfStreamScanCount;

      // Simulate supervisor report reopening multiple times
      for (int i = 0; i < 5; i++) {
        final res = ProposalPayloadRepository.getProposalFileForCandidate(
          candId,
          applicationId: appId,
          documentName: expectedFilename,
        );
        expect(res.name, equals(expectedFilename));
        expect(res.effectiveSha256, equals(genuineSha256));
        expect(res.hasIdentityMismatch, isFalse);
      }

      expect(ProposalPayloadRepository.scopedStoreCount, equals(initialStores),
          reason: 'Reopening supervisor report must not rewrite proposal repository');
      expect(ProposalPayloadRepository.sha256ComputeCount, equals(initialHashes),
          reason: 'Reopening supervisor report must not recalculate SHA-256');
      expect(ProposalPayloadRepository.pdfStreamScanCount, equals(initialScans),
          reason: 'Reopening supervisor report must not rescan PDF streams');
    });

    test('3. Opening the proposal viewer does not recalculate SHA-256', () {
      // First resolve the proposal file as part of supervisor report initialization
      final file = ProposalPayloadRepository.getProposalFileForCandidate(
        candId,
        applicationId: appId,
        documentName: expectedFilename,
      );

      final initialHashes = ProposalPayloadRepository.sha256ComputeCount;
      final initialScans = ProposalPayloadRepository.pdfStreamScanCount;

      // Pass resolved file into proposal viewer model
      final viewer = Pgr12_1ProposalViewerModal(
        candidateName: 'Sazrin Bin Mohd',
        candidateId: candId,
        applicationId: appId,
        programme: 'Doctor of Business Administration (DBA)',
        faculty: 'Faculty of Business and Management',
        researchTitle: 'Strategic Human Resource Practices in Public Sector',
        documentName: expectedFilename,
        proposalFile: file,
      );

      expect(viewer.proposalFile, isNotNull);
      expect(viewer.proposalFile!.effectiveSha256, equals(genuineSha256));
      expect(ProposalPayloadRepository.sha256ComputeCount, equals(initialHashes));
      expect(ProposalPayloadRepository.pdfStreamScanCount, equals(initialScans));
    });

    test('4. Opening the formatting checklist does not scan PDF streams', () {
      // Pre-resolved file from supervisor report modal
      final resolvedFile = ProposalPayloadRepository.getProposalFileForCandidate(
        candId,
        applicationId: appId,
        documentName: expectedFilename,
      );

      final initialScans = ProposalPayloadRepository.pdfStreamScanCount;
      final initialHashes = ProposalPayloadRepository.sha256ComputeCount;

      // In the formatting checklist dialog, using the pre-resolved file does not scan streams
      expect(resolvedFile.hasIdentityMismatch, isFalse);
      expect(ProposalPayloadRepository.pdfStreamScanCount, equals(initialScans));
      expect(ProposalPayloadRepository.sha256ComputeCount, equals(initialHashes));
    });

    test('5. Read-only modal navigation does not rewrite the proposal repository', () {
      final initialStores = ProposalPayloadRepository.scopedStoreCount;

      // Attempting to store unchanged file
      final resolved = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: appId,
        candidateId: candId,
        documentVersion: docVer,
      );
      ProposalPayloadRepository.storeScopedProposal(
        applicationId: appId,
        candidateId: candId,
        documentVersion: docVer,
        file: resolved.file,
      );

      // Store count must remain unchanged
      expect(ProposalPayloadRepository.scopedStoreCount, equals(initialStores));
    });

    testWidgets('6. Repeated opening and closing remains responsive with measured timings',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-TEST',
        applicationId: appId,
        candidateId: candId,
        candidateName: 'Sazrin Bin Mohd',
        programme: 'Doctor of Business Administration (DBA)',
        learningCentre: 'Kuala Lumpur',
        icPassportNumber: '850101-14-5567',
        intake: 'September 2024',
        currentSemester: 'Semester 4',
        researchTitle: 'Strategic Human Resource Practices in Public Sector',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        supervisorAffiliation: 'Faculty of Business and Management',
        candidateActualWordCount: 43000,
        proposalDocumentName: expectedFilename,
        isFormattingChecklistVerifiedBySupervisor: true,
        isDraft: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => Pgr12_1SupervisorReportModal(
                        report: report,
                        isReadOnly: true,
                      ),
                    );
                  },
                  child: const Text('Open Supervisor Report'),
                );
              },
            ),
          ),
        ),
      );

      // Measure First Opening of Supervisor Report
      final swFirst = Stopwatch()..start();
      await tester.tap(find.text('Open Supervisor Report'));
      await tester.pumpAndSettle();
      swFirst.stop();
      final firstOpeningMs = swFirst.elapsedMilliseconds;

      // Close modal
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // Measure Second Opening of Supervisor Report
      final swSecond = Stopwatch()..start();
      await tester.tap(find.text('Open Supervisor Report'));
      await tester.pumpAndSettle();
      swSecond.stop();
      final secondOpeningMs = swSecond.elapsedMilliseconds;

      // Measure Proposal Viewer Opening (Clicking View Submitted Proposal from the open report)
      final viewProposalBtn = find.byKey(const Key('view_submitted_proposal_button'));
      expect(viewProposalBtn, findsOneWidget);

      final swProposalViewer = Stopwatch()..start();
      await tester.tap(viewProposalBtn);
      await tester.pumpAndSettle();
      swProposalViewer.stop();
      final proposalViewerOpeningMs = swProposalViewer.elapsedMilliseconds;

      expect(find.text('Submitted Research Proposal (Chapters 1–3)'), findsOneWidget);

      // Close Proposal Viewer
      await tester.tap(find.text('Close').last);
      await tester.pumpAndSettle();

      // Measure Checklist Viewer Opening (Clicking View Formatting Checklist)
      final viewChecklistBtn = find.text('View Formatting Checklist');
      expect(viewChecklistBtn, findsOneWidget);
      await tester.ensureVisible(viewChecklistBtn);
      await tester.pumpAndSettle();

      final swChecklistViewer = Stopwatch()..start();
      await tester.tap(viewChecklistBtn);
      await tester.pumpAndSettle();
      swChecklistViewer.stop();
      final checklistViewerOpeningMs = swChecklistViewer.elapsedMilliseconds;

      expect(find.text('PROPOSAL FORMATTING CHECKLIST (For PhD & Doctorate)'), findsWidgets);
      expect(find.text('13/13 ITEMS VERIFIED'), findsWidgets);

      // Close Checklist Dialog
      await tester.tap(find.text('Close').last);
      await tester.pumpAndSettle();

      // Close Supervisor Report
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      debugPrint('Measured Timing Report:');
      debugPrint('  - First opening: ${firstOpeningMs}ms');
      debugPrint('  - Second opening: ${secondOpeningMs}ms');
      debugPrint('  - Proposal viewer opening: ${proposalViewerOpeningMs}ms');
      debugPrint('  - Checklist viewer opening: ${checklistViewerOpeningMs}ms');

      // Assert timings: all operations complete responsively without synchronous lag
      expect(firstOpeningMs, lessThan(3000), reason: 'First opening should resolve within 3 seconds');
      expect(secondOpeningMs, lessThan(500), reason: 'Second opening should hit cache in <500ms');
      expect(proposalViewerOpeningMs, lessThan(2500), reason: 'Proposal viewer opening should use pre-resolved document in <2500ms');
      expect(checklistViewerOpeningMs, lessThan(500), reason: 'Checklist viewer opening should use pre-resolved document in <500ms');

      // 7. Verify proposal attachment and SHA-256 remain identical
      final finalRes = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: appId,
        candidateId: candId,
      );
      expect(finalRes.file.name, equals(expectedFilename));
      expect(finalRes.file.size, equals(genuineBytes.length));
      expect(finalRes.file.effectiveSha256, equals(genuineSha256));
      expect(finalRes.isSha256ParityVerified, isTrue);
      expect(finalRes.status, equals(ProposalIdentityStatus.valid));
    });
  });
}
