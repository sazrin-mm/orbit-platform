import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/services/application_storage_service.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/models/candidate_models.dart';
import 'package:orbit_platform/features/candidate/views/candidate_portal_view.dart';
import 'package:orbit_platform/features/candidate/views/widgets/pgr12_1_submission_modal.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_platform_file.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    ProposalPayloadRepository.clearSession(clearPersistent: true);
    ApplicationStorageService.clearStorage();
  });

  group('ORB-DOC-PERSISTENCE-001 — R3B: Residual Declaration & Calendar Defect Closure', () {
    test('1. Fresh authoritative checklist has zero inherited declarations (0 / 13)', () {
      final checklist = authoritativeProposalFormattingChecklist;
      expect(checklist.length, 13);
      final compliantCount = checklist.where((i) => i.isCandidateCompliant).length;
      expect(compliantCount, 0, reason: 'A genuinely fresh checklist must start with 0 declared items');

      // Optional items must not be counted as declared
      final optionalItems = checklist.where((i) => i.isOptional).toList();
      expect(optionalItems.length, 2, reason: 'Abstract and Appendices are optional');
      for (final opt in optionalItems) {
        expect(opt.isCandidateCompliant, isFalse, reason: 'Optional items must not be pre-ticked');
      }

      // Item 13 research length must not be pre-ticked
      final item13 = checklist.firstWhere((i) => i.number == 13);
      expect(item13.isCandidateCompliant, isFalse);
    });

    test('2. ApplicationsViewModel getProposalChecklist for new candidate returns 0 declared items', () {
      final vm = ApplicationsViewModel();
      final items = vm.getProposalChecklist('CGS-2026-PROP');
      expect(items.length, 13);
      expect(items.where((i) => i.isCandidateCompliant).length, 0);
    });

    test('3. Saved draft declarations restore exactly on reopening', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();
      const candId = 'CGS-2026-PROP';

      // Candidate ticks items 1, 2, and 4
      final userTicked = vm.getProposalChecklist(candId).map((i) {
        if (i.number == 1 || i.number == 2 || i.number == 4) {
          return i.copyWith(isCandidateCompliant: true);
        }
        return i;
      }).toList();

      vm.saveCandidateProposalChecklist(candId, userTicked);

      // Reopening resolves exactly those saved items
      final restored = vm.getProposalChecklist(candId);
      expect(restored.where((i) => i.isCandidateCompliant).length, 3);
      expect(restored.firstWhere((i) => i.number == 1).isCandidateCompliant, isTrue);
      expect(restored.firstWhere((i) => i.number == 2).isCandidateCompliant, isTrue);
      expect(restored.firstWhere((i) => i.number == 4).isCandidateCompliant, isTrue);
      expect(restored.firstWhere((i) => i.number == 3).isCandidateCompliant, isFalse);
    });

    testWidgets('4. Fresh PGR12-1 modal renders "0 / 13 Declared" and unticked declaration box', (tester) async {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => Pgr121SubmissionModal.show(
                  ctx,
                  viewModel: vm,
                  candidateId: 'CGS-2026-PROP',
                  candidateName: 'Sazrin bin Mohd',
                  candidateEmail: 'sazrin@oum.edu.my',
                  programme: 'Doctor of Business Administration (DBA)',
                  faculty: 'Faculty of Business and Management (FBM)',
                  researchTitle: 'Strategic Agility in Malaysian SMEs',
                  supervisors: [
                    AcademicSupervisor(
                      name: 'Prof. Dr. Ahmad Zaidi',
                      role: 'Main Supervisor',
                      affiliation: 'Open University Malaysia (OUM)',
                    ),
                  ],
                ),
                child: const Text('Open Modal'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Modal'));
      await tester.pumpAndSettle();

      // Check badge displays 0 / 13 Declared
      expect(find.text('0 / 13 Declared'), findsOneWidget);
      expect(find.text('12 / 13 Declared'), findsNothing);

      // Candidate declaration checkbox at bottom is unticked
      final declarationCheckbox = find.byWidgetPredicate(
        (w) => w is Checkbox && w.value == false,
      );
      expect(declarationCheckbox, findsWidgets);
    });

    testWidgets('5. Calendar deadline badge shows "Pending Action" without submitted application', (tester) async {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidatePortalView(
              viewModel: vm,
              candidateId: 'CGS-2026-PROP',
              candidateName: 'Sazrin bin Mohd',
              candidateEmail: 'sazrin@oum.edu.my',
              programme: 'Doctor of Business Administration (DBA)',
              faculty: 'Faculty of Business and Management (FBM)',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Under MY CALENDAR, cal-2 must NOT have Submitted badge
      expect(find.text('PGR12-1 Proposal Defence Application Deadline (Nov Session)'), findsOneWidget);
      expect(find.text('Pending Action'), findsOneWidget);
      expect(find.text('Submitted'), findsNothing);

      // Meeting with Prof. Dr. Ahmad Zaidi preserved
      expect(find.text('Supervision Meeting (PGR12-1 Readiness Review)'), findsOneWidget);
      expect(find.text('Confirmed'), findsOneWidget);
    });

    testWidgets('6. Genuine submission updates calendar badge to "Submitted"', (tester) async {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      // Perform genuine submission
      vm.submitPgr12_1ProposalDefence(
        candidateId: 'CGS-2026-PROP',
        candidateName: 'Sazrin bin Mohd',
        candidateEmail: 'sazrin@oum.edu.my',
        programme: 'Doctor of Business Administration (DBA)',
        faculty: 'Faculty of Business and Management (FBM)',
        researchTitle: 'Strategic Agility in Malaysian SMEs',
        supervisors: [
          AcademicSupervisor(
            name: 'Prof. Dr. Ahmad Zaidi',
            role: 'Main Supervisor',
            affiliation: 'Open University Malaysia (OUM)',
          ),
        ],
        actualWordCount: 32000,
        proposalChecklist: authoritativeProposalFormattingChecklist.map((i) => i.copyWith(isCandidateCompliant: true)).toList(),
        documents: const [
          VersionedDocument(
            id: 'DOC-1',
            name: 'Sazrin_DBA_Proposal_v1.0.pdf',
            version: 'v1.0',
            fileType: 'PDF',
            uploadedBy: 'Candidate',
            uploadedDate: 'Today',
            sizeBytesString: '1.0 MB',
            status: DocumentStatus.pendingReview,
          ),
        ],
      );

      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidatePortalView(
              viewModel: vm,
              candidateId: 'CGS-2026-PROP',
              candidateName: 'Sazrin bin Mohd',
              candidateEmail: 'sazrin@oum.edu.my',
              programme: 'Doctor of Business Administration (DBA)',
              faculty: 'Faculty of Business and Management (FBM)',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Under MY CALENDAR, cal-2 now has Submitted badge
      expect(find.text('PGR12-1 Proposal Defence Application Deadline (Nov Session)'), findsOneWidget);
      expect(find.text('Submitted'), findsOneWidget);
    });

    test('7. Fresh draft and proposal survive rehydration without another reset', () {
      final vm1 = ApplicationsViewModel();
      vm1.resetSazrinPgr12_1Simulation();
      expect(ApplicationStorageService.isAuthorisedResetExecuted(), isTrue);

      final dummyBytes = Uint8List.fromList([1, 2, 3, 4]);

      // Save draft with proposal
      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
        file: OrbitPlatformFile(
          name: 'Sazrin_DBA_Proposal_v1.0.pdf',
          size: 4,
          bytes: dummyBytes,
        ),
      );

      vm1.saveCandidatePgr12_1Draft(
        candidateId: 'CGS-2026-PROP',
        candidateName: 'Sazrin bin Mohd',
        candidateEmail: 'sazrin@oum.edu.my',
        programme: 'Doctor of Business Administration (DBA)',
        faculty: 'Faculty of Business and Management (FBM)',
        researchTitle: 'Strategic Agility in Malaysian SMEs',
        supervisors: [
          AcademicSupervisor(
            name: 'Prof. Dr. Ahmad Zaidi',
            role: 'Main Supervisor',
            affiliation: 'Open University Malaysia (OUM)',
          ),
        ],
        actualWordCount: 32000,
        proposalChecklist: [
          authoritativeProposalFormattingChecklist[0].copyWith(isCandidateCompliant: true),
        ],
        documents: const [
          VersionedDocument(
            id: 'DOC-1',
            name: 'Sazrin_DBA_Proposal_v1.0.pdf',
            version: 'v1.0',
            fileType: 'PDF',
            uploadedBy: 'Candidate',
            uploadedDate: 'Today',
            sizeBytesString: '1.0 MB',
            status: DocumentStatus.pendingReview,
          ),
        ],
      );

      // Verify reset sentinel was cleared upon saving draft
      expect(ApplicationStorageService.isSazrinSimulationReset(), isFalse);
      expect(ApplicationStorageService.isAuthorisedResetExecuted(), isTrue);

      // Simulate rehydration / page refresh by creating new ApplicationsViewModel without clearing storage
      final vm2 = ApplicationsViewModel();
      expect(vm2.applications.any((a) => a.id == 'APP-2026-SAZRIN-PGR12-1'), isTrue,
          reason: 'Saved draft must survive refresh and NOT be wiped by another reset');

      final storedProposal = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
      );
      expect(storedProposal.file.bytes, isNotNull);
      expect(storedProposal.file.bytes, equals([1, 2, 3, 4]));
    });

    test('8. PGR03 writing progress remains intact at 100% and does not certify PGR12-1', () {
      final progress = ResearchWritingProgress.progressForCandidate('CGS-2026-PROP');
      expect(progress.progressPercent, 100);

      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      // Fresh checklist must still be 0 declared even with 100% writing progress
      final checklist = vm.getProposalChecklist('CGS-2026-PROP');
      expect(checklist.where((i) => i.isCandidateCompliant).length, 0);
    });
  });
}
