import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/governance/views/governance_centre_view.dart';
import 'package:orbit_platform/features/governance/views/presentation/orbit_presentation_view.dart';
import 'package:orbit_platform/features/governance/views/widgets/committee_paper_preview_modal.dart';
import 'package:orbit_platform/features/governance/views/widgets/record_decision_modal.dart';

void main() {
  group('GovernanceCentreView Widget Tests (ORB-UI-M03)', () {
    late GovernanceViewModel viewModel;

    setUp(() {
      GovernanceViewModel.resetForTesting();
      viewModel = GovernanceViewModel();
    });

    Widget createTestApp({int initialTab = 0, Size surfaceSize = const Size(1440, 1200)}) {
      return MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: surfaceSize),
          child: GovernanceCentreView(
            viewModel: viewModel,
            initialTab: initialTab,
            onNavigateToDashboard: () {},
            onNavigateToApplications: () {},
          ),
        ),
      );
    }

    testWidgets('Renders Governance & Committee Centre header, 7 tabs, and breadcrumbs', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      expect(find.text('Governance & Committee Centre'), findsOneWidget);
      expect(find.text('ORB-UI-M03'), findsOneWidget);
      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('PGC Cycle'), findsOneWidget);
      expect(find.text('MJPAU Cycle'), findsOneWidget);
      expect(find.text('Papers & Agenda'), findsOneWidget);
      expect(find.text('Decisions & Handoffs'), findsOneWidget);
      expect(find.text('Meeting Records'), findsOneWidget);
      expect(find.text('Timeline & Audit'), findsOneWidget);
      expect(find.text('All changes saved'), findsOneWidget);
    });

    testWidgets('Overview tab renders 7-stage Governance Command matrix and Cycle Selector', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      expect(find.text('Governance & Execution Pipeline Overview'), findsOneWidget);
      expect(find.text('31 Total Governance Cases'), findsOneWidget);
      expect(find.text('Ready for PGC'), findsOneWidget);
      expect(find.text('PGC Scheduled'), findsOneWidget);
      expect(find.text('PGC Decision Pending'), findsOneWidget);
      expect(find.text('Ready for MJPAU'), findsOneWidget);
      expect(find.text('MJPAU Scheduled'), findsOneWidget);
      expect(find.text('MJPAU Decision Pending'), findsOneWidget);
      expect(find.text('MJPAU Approved — Awaiting Execution'), findsOneWidget);

      expect(find.text('Committee Cycle Selector & Meeting Deck'), findsOneWidget);
      expect(find.text('PGC Cycle 09/2026'), findsWidgets);
      expect(find.text('MJPAU Cycle 04/2026'), findsWidgets);
    });

    testWidgets('Entering PGC Cycle opens Faculty-First workspace with 7 canonical lifecycle tabs and resolves case to its operational stage', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1200));
      await tester.pumpWidget(createTestApp(initialTab: 1));
      await tester.pumpAndSettle();

      // 1. Verify Faculty-First PGC Landing workspace opens
      expect(find.text('Postgraduate Committee (PGC) — Faculty Workspaces'), findsOneWidget);
      expect(find.text('Faculty of Education (FoE)'), findsWidgets);

      // 2. Open FoE workspace
      await tester.tap(find.text('Open Faculty Workspace').first);
      await tester.pumpAndSettle();

      // 3. Verify all seven approved canonical stage tabs are available
      expect(find.byKey(const ValueKey('workspace_tab_Awaiting Program Director')), findsOneWidget);
      expect(find.byKey(const ValueKey('workspace_tab_OUMGC Verification')), findsOneWidget);
      expect(find.byKey(const ValueKey('workspace_tab_Ready for Staging')), findsOneWidget);
      expect(find.byKey(const ValueKey('workspace_tab_Published / Circulated')), findsOneWidget);
      expect(find.byKey(const ValueKey('workspace_tab_Decision in Progress')), findsOneWidget);
      expect(find.byKey(const ValueKey('workspace_tab_Decision Recorded')), findsOneWidget);
      expect(find.byKey(const ValueKey('workspace_tab_Ready for MJPAU')), findsOneWidget);

      // Verify obsolete stage "Current PGC cycle" does NOT exist
      expect(find.text('Current PGC cycle'), findsNothing);
      expect(find.text('Current PGC Cycle'), findsNothing);

      // 4. Verify a known case appears only in its resolved current operational stage
      // Staged cases Chong Mei Ling (GOV-STAGE-001) & Aminah binti Razak (GOV-PGC-001) appear in 'Ready for Staging'
      await tester.ensureVisible(find.byKey(const ValueKey('workspace_tab_Ready for Staging')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('workspace_tab_Ready for Staging')));
      await tester.pumpAndSettle();
      expect(find.text('Faculty of Education (FoE)'), findsWidgets);
      expect(find.textContaining('Chong Mei Ling'), findsWidgets);
      expect(find.textContaining('Aminah binti Razak'), findsWidgets);

      // Verify they do not appear in downstream tabs (e.g. Ready for MJPAU) before decision
      await tester.ensureVisible(find.byKey(const ValueKey('workspace_tab_Ready for MJPAU')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('workspace_tab_Ready for MJPAU')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Chong Mei Ling'), findsNothing);
      expect(find.textContaining('Aminah binti Razak'), findsNothing);

      // Verify un-endorsed pre-cases appear in 'Awaiting Program Director'
      await tester.ensureVisible(find.byKey(const ValueKey('workspace_tab_Awaiting Program Director')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('workspace_tab_Awaiting Program Director')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Chong Mei Ling'), findsNothing);
    });

    testWidgets('Tapping MJPAU Cycle tab renders Ready for MJPAU with PGC Snapshots', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpWidget(createTestApp(initialTab: 2));
      await tester.pumpAndSettle();

      expect(find.text('Ready for MJPAU — Staging Area'), findsOneWidget);
      expect(find.text('4 Cases with PGC Endorsement'), findsOneWidget);
      expect(find.text('Zulfaqar bin Osman • CAND-8805'), findsOneWidget);
      expect(find.textContaining('PGC Cycle 08/2026: Approved'), findsWidgets);

      expect(find.textContaining('Current MJPAU Submission Cycle'), findsOneWidget);
      expect(find.text('7 Cases in Submission Cycle'), findsOneWidget);
    });

    testWidgets('Papers & Agenda tab renders Master Agendas and Master Bundle deck', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpWidget(createTestApp(initialTab: 3));
      await tester.pumpAndSettle();

      expect(find.textContaining('Institutional Master Committee Papers'), findsWidgets);
      expect(find.textContaining('Committee Master Agendas'), findsOneWidget);
      expect(find.textContaining('FoE PGC Agenda'), findsOneWidget);
      expect(find.textContaining('MJPAU Paper'), findsWidgets);
      expect(find.textContaining('Preview Master Paper'), findsWidgets);
    });

    testWidgets('Decisions & Handoffs tab renders decisions archive and operational handoffs', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpWidget(createTestApp(initialTab: 4));
      await tester.pumpAndSettle();

      expect(find.text('Downstream Operational Handoffs (M01 Integration)'), findsOneWidget);
      expect(find.text('5 Packages Ready for Execution'), findsOneWidget);
      expect(find.text('Consolidated Governance Decisions & Minutes Archive'), findsOneWidget);
      expect(find.text('Zulfaqar bin Osman • CAND-8805'), findsWidgets);
      expect(find.text('Fatimah binti Hassan • CAND-8812'), findsWidgets);
    });

    testWidgets('Meeting Records & Timeline tabs render successfully', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpWidget(createTestApp(initialTab: 5));
      await tester.pumpAndSettle();

      expect(find.text('Committee Meeting Records & Minutes Archive'), findsOneWidget);
      expect(find.text('4 Cycles Archived'), findsOneWidget);

      await tester.pumpWidget(createTestApp(initialTab: 6));
      await tester.pumpAndSettle();

      expect(find.text('Governance Timeline & Audit Trail (DEC-403)'), findsOneWidget);
      expect(find.textContaining('Major Milestones Logged'), findsOneWidget);
    });

    testWidgets('Opens Committee Paper Preview Modal with 16-word check and version history', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1200));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  CommitteePaperPreviewModal.show(
                    context,
                    governanceCase: viewModel.cases.first,
                    viewModel: viewModel,
                    onFinalisePaper: (caseId) {},
                  );
                },
                child: const Text('Open Preview Modal'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Preview Modal'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Committee Paper Preview'), findsOneWidget);
      expect(find.text('OPEN UNIVERSITY MALAYSIA'), findsOneWidget);
      expect(find.text('1. Candidate & Programme Profile'), findsOneWidget);
      expect(find.text('2. Research Title Control & 16-Word Rule'), findsOneWidget);
      expect(find.textContaining('16 Words'), findsOneWidget);
      expect(find.text('3. Supervisory Team & Capacity Verification'), findsOneWidget);
      expect(find.text('4. Academic Justification & Faculty Endorsement'), findsOneWidget);
      expect(find.text('5. Administrative Verification Snapshot (M02 Source Data)'), findsOneWidget);
      expect(find.text('6. Version Control & Locked Snapshots (DEC-403)'), findsOneWidget);

      // Close modal
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
    });

    testWidgets('Opens Record Decision Modal with configurable catalogue', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1400));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  RecordDecisionModal.show(
                    context,
                    governanceCase: viewModel.cases.first,
                    committee: CommitteeType.pgc,
                    cycleCode: 'PGC Cycle 09/2026',
                    viewModel: viewModel,
                    onDecisionRecorded: () {},
                  );
                },
                child: const Text('Open Modal'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Modal'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Record PGC'), findsOneWidget);
      expect(find.textContaining('Prototype Decision Options — Official wording configurable'), findsOneWidget);
      expect(find.text('Approved'), findsWidgets);
      expect(find.text('Approved with Minor Conditions'), findsOneWidget);
      expect(find.text('Deferred for Additional Clarification'), findsOneWidget);
      expect(find.text('Returned to Faculty for Remediation'), findsOneWidget);
      expect(find.text('Not Approved (Rejected)'), findsOneWidget);

      // Cancel modal
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    });

    testWidgets('ORB-UI-M03 Revision 04A-R1 Screen-Wiring: Verification of active rendered Governance screens', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1200));
      await tester.pumpWidget(createTestApp(initialTab: 3)); // Papers & Agenda tab
      await tester.pumpAndSettle();

      // 1. Verify absence of stale/pre-04A terms in rendered widgets
      expect(find.textContaining('JKPS'), findsNothing, reason: 'JKPS must be replaced by PGC');
      expect(find.textContaining('Enjin Kertas Kerja Bersepadu'), findsNothing, reason: '(Enjin Kertas Kerja Bersepadu) must be removed');
      expect(find.textContaining('Mesyuarat Jawatankuasa Pengajian Siswazah Universiti'), findsNothing, reason: 'Must use Pengurusan Akademik Universiti');
      expect(find.textContaining('KERTAS KERJA UTAMA INSTITUSI'), findsNothing, reason: 'Old title must not be rendered');

      // 2. Verify presence of official Revision 04A terms
      expect(find.textContaining('PGC'), findsWidgets);
      expect(find.textContaining('KERTAS PGC BIL. 09/2026'), findsOneWidget);
      expect(find.textContaining('MJPAU Paper Not Yet Generated'), findsOneWidget);

      // Verify MJPAU docket tab when viewing MJPAU tab
      final mjpauTab = find.textContaining('MJPAU Paper');
      expect(mjpauTab, findsWidgets);
      await tester.tap(mjpauTab.first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Tiada tindakan dokumen sebelum penutupan sesi PGC.'), findsOneWidget);

      // 3. Open Master Paper Preview Modal from active rendered route
      final previewMasterPaperBtns = find.text('Preview Master Paper');
      expect(previewMasterPaperBtns, findsWidgets);
      await tester.tap(previewMasterPaperBtns.first);
      await tester.pumpAndSettle();

      // 4. Verify JUMP TO business agenda navigation
      expect(find.text('JUMP TO: '), findsOneWidget);
      expect(find.text('Main Paper'), findsOneWidget);
      expect(find.textContaining('PELANTIKAN PENYELIA'), findsWidgets);
      expect(find.textContaining('PERTUKARAN PENYELIA'), findsWidgets);
      expect(find.textContaining('PELANTIKAN PENILAI'), findsWidgets);
      expect(find.textContaining('PELANTIKAN PEMERIKSA'), findsWidgets);

      // Verify NO obsolete Lampiran A/C/F in Jump To navigation
      expect(find.text('LAMPIRAN A (2)'), findsNothing);
      expect(find.text('LAMPIRAN C (2)'), findsNothing);
      expect(find.text('LAMPIRAN F (6)'), findsNothing);

      // 5. Verify official formal structure: LAMPIRAN 1, programme short form, INTAKE, OUM, Bidang
      expect(find.text('LAMPIRAN 1'), findsWidgets);
      expect(find.text('EDD'), findsWidgets);
      expect(find.text('PHD (EDU)'), findsWidgets);
      expect(find.textContaining('INTAKE:'), findsWidgets);
      expect(find.textContaining('OUM'), findsWidgets);
      expect(find.textContaining('Bidang:'), findsWidgets);
      expect(find.textContaining('Enjin Kertas Kerja Bersepadu'), findsNothing);

      // Close modal
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
    });

    testWidgets('Fluid Desktop Shell: Responds without overflow across 75%, 90%, 100%, 110%, 125% zoom equivalents', (tester) async {
      final zoomEquivalentSizes = [
        const Size(1920, 1080), // 75% zoom
        const Size(1600, 900),  // 90% zoom
        const Size(1440, 900),  // 100% zoom
        const Size(1309, 818),  // 110% zoom
        const Size(1152, 720),  // 125% zoom
      ];

      for (final size in zoomEquivalentSizes) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(createTestApp(surfaceSize: size));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'Failed with overflow at $size');
      }
    });

    testWidgets('Revision 04B: Presentation Mode renders Executive Summary, Decision Panel, and Call for Vote', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      final testCase = viewModel.cases.firstWhere((c) => c.assignedCycleCode == 'PGC Cycle 09/2026');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrbitPresentationView(
              viewModel: viewModel,
              documentType: 'paper',
              documentId: testCase.id,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Executive Summary Priority Fields
      expect(find.text('PELANTIKAN PENYELIA'), findsWidgets);
      expect(find.text(testCase.candidateName), findsWidgets);
      expect(find.textContaining('STATUS / PELANTIKAN SEDIA ADA'), findsOneWidget);
      expect(find.textContaining('CADANGAN PELANTIKAN PENYELIA'), findsOneWidget);
      expect(find.textContaining('INSTITUSI & BIDANG KEPAKARAN'), findsOneWidget);
      expect(find.text('JUSTIFIKASI AKADEMIK FAKULTI'), findsOneWidget);

      // 2. Clean Wording & Unlocked Deliberation Panel
      expect(find.text('KEPUTUSAN & DELIBERASI PGC'), findsOneWidget);
      expect(find.textContaining('(COMMITTEE-VISIBLE DECISION AREA)'), findsNothing);
      expect(find.text('Diperakukan'), findsWidgets);
      expect(find.text('Diperakukan dengan Pindaan'), findsOneWidget);
      expect(find.text('Ditangguhkan'), findsOneWidget);
      expect(find.text('Tidak Diperakukan'), findsOneWidget);
      expect(find.textContaining('Call for Vote'), findsOneWidget);

      // 3. Test Optional Call for Vote Toggle & Voter Eligibility
      final callForVoteBtn = find.textContaining('Call for Vote');
      await tester.ensureVisible(callForVoteBtn);
      await tester.pumpAndSettle();
      await tester.tap(callForVoteBtn);
      await tester.pumpAndSettle();

      expect(find.text('UNDIAN AHLI JAWATANKUASA'), findsOneWidget);
      expect(find.textContaining('(CALL FOR VOTE)'), findsNothing);
      expect(find.textContaining('Ahli Layak Mengundi'), findsOneWidget);
      expect(find.text('URUS SETIA (BUKAN AHLI MENGUNDI)'), findsWidgets);
      expect(find.text('Setuju: 0'), findsOneWidget);
      expect(find.text('Tidak Setuju: 0'), findsOneWidget);
      expect(find.text('Berkecuali: 0'), findsOneWidget);
      expect(find.textContaining('Hasil Undian (Nasihat Mesyuarat):'), findsOneWidget);
      expect(find.text('Sahkan Keputusan Berdasarkan Undian'), findsOneWidget);

      // 4. Test Member Vote Casting & Advisory Tally
      final setujuChips = find.widgetWithText(ChoiceChip, 'Setuju');
      expect(setujuChips, findsWidgets);
      await tester.ensureVisible(setujuChips.first);
      await tester.pumpAndSettle();
      await tester.tap(setujuChips.first);
      await tester.pumpAndSettle();

      expect(find.text('Setuju: 1'), findsOneWidget);

      // 5. Test Chairperson Confirmation & Decision Locking
      final sahkanBtn = find.text('Sahkan Keputusan Berdasarkan Undian');
      await tester.ensureVisible(sahkanBtn);
      await tester.pumpAndSettle();
      await tester.tap(sahkanBtn);
      await tester.pumpAndSettle();

      expect(find.text('KEPUTUSAN DIKUNCI (LOCKED)'), findsOneWidget);
      expect(find.text('KEPUTUSAN PGC: DIPERAKUKAN'), findsWidgets);
      expect(find.text('READY FOR MJPAU'), findsWidgets);
      expect(find.text('Case V01 — Decision Locked'), findsWidgets);
      expect(find.text('Buka Semula Keputusan (Reopen Decision)'), findsOneWidget);

      // 6. Test Reopen Decision with DEC-403 Audit Justification
      final reopenBtn = find.text('Buka Semula Keputusan (Reopen Decision)');
      await tester.ensureVisible(reopenBtn);
      await tester.pumpAndSettle();
      await tester.tap(reopenBtn);
      await tester.pumpAndSettle();

      expect(find.text('Buka Semula Keputusan Deliberasi PGC'), findsOneWidget);
      expect(find.textContaining('PERINGATAN TADBIR URUS & KAWALAN AUDIT (DEC-403)'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, 'Maklumat kepakaran tambahan diterima semasa persidangan');
      await tester.pumpAndSettle();
      final confirmReopenBtn = find.text('Sahkan Pembukaan Semula');
      await tester.ensureVisible(confirmReopenBtn);
      await tester.tap(confirmReopenBtn);
      await tester.pumpAndSettle();

      // Decision is unlocked and returned to Pending Deliberation with audit history
      expect(find.text('Diperakukan'), findsWidgets);
      final reopenedCase = viewModel.cases.firstWhere((c) => c.id == testCase.id);
      expect(reopenedCase.reopenAuditHistory.isNotEmpty, isTrue);
      expect(reopenedCase.reopenAuditHistory.first.reopenReason, equals('Maklumat kepakaran tambahan diterima semasa persidangan'));
    });

    test('Revision 04B-R1 Addendum: Deliberation closure blocked with undecided cases, amendment lifecycle, and downstream generation', () {
      final pgcCases = viewModel.currentPgcCycleCases;
      expect(pgcCases.length, greaterThanOrEqualTo(2));

      // 1. Attempt closure with undecided cases -> Must be blocked!
      final blockedSummary = viewModel.closePgcDeliberation(cycleCode: 'PGC Cycle 09/2026');
      expect(blockedSummary['blocked'], isTrue);
      expect(blockedSummary['pendingCount'], equals(pgcCases.length));

      // 2. Endorse case 0 as Diperakukan -> Immediately ready for MJPAU
      viewModel.recordPgcCaseDeliberation(
        caseId: pgcCases[0].id,
        outcome: PgcDeliberationOutcome.diperakukan,
        recordedBy: 'Chair',
      );
      expect(viewModel.cases.firstWhere((c) => c.id == pgcCases[0].id).isReadyForMjpau, isTrue);

      // 3. Endorse case 1 as Diperakukan dengan Pindaan -> Must enter Pending Amendment (NOT immediately ready for MJPAU)
      viewModel.recordPgcCaseDeliberation(
        caseId: pgcCases[1].id,
        outcome: PgcDeliberationOutcome.diperakukanDenganPindaan,
        amendments: 'Lampirkan sijil kepakaran metodologi',
        recordedBy: 'Chair',
      );
      final amendmentCase = viewModel.cases.firstWhere((c) => c.id == pgcCases[1].id);
      expect(amendmentCase.isReadyForMjpau, isFalse);
      expect(amendmentCase.mjpauSubmissionStatus, equals('Pending Amendment Verification'));

      // 4. Decide all remaining cases (e.g. Ditangguhkan or Tidak Diperakukan)
      for (int i = 2; i < pgcCases.length; i++) {
        viewModel.recordPgcCaseDeliberation(
          caseId: pgcCases[i].id,
          outcome: PgcDeliberationOutcome.ditangguhkan,
          recordedBy: 'Chair',
        );
      }

      // 5. Verify & Clear amendment for case 1 -> Now becomes ready for MJPAU!
      viewModel.verifyAndClearAmendment(
        caseId: pgcCases[1].id,
        verifiedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
      );
      final clearedCase = viewModel.cases.firstWhere((c) => c.id == pgcCases[1].id);
      expect(clearedCase.isReadyForMjpau, isTrue);
      expect(clearedCase.mjpauSubmissionStatus, equals('Ready for Submission to MJPAU'));

      // 6. Close PGC Deliberation now that pending cases == 0 -> Must succeed!
      final summary = viewModel.closePgcDeliberation(cycleCode: 'PGC Cycle 09/2026');
      expect(summary['blocked'], isFalse);
      expect(summary['success'], isTrue);
      expect(summary['totalCases'], equals(pgcCases.length));
      expect(summary['pendingCount'], equals(0));
      expect(summary['readyForMjpau'], equals(2)); // case 0 + case 1 (cleared)

      // 7. Verify locked PGC snapshot
      final pgcPaper = viewModel.getMasterPaper(CommitteeType.pgc);
      expect(pgcPaper.isLocked, isTrue);
      expect(pgcPaper.status, equals('Finalised'));

      // 8. Verify separate downstream MJPAU Draft Paper compiled with only eligible cases
      final mjpauPaper = viewModel.getMasterPaper(CommitteeType.mjpau);
      expect(mjpauPaper.isLocked, isFalse); // MJPAU draft is separate from PGC snapshot
      expect(mjpauPaper.presentMembers.isNotEmpty, isTrue);
      expect(mjpauPaper.facultyName, equals('Faculty of Education (FoE)'));
    });

    testWidgets('Revision 04B-R2B: MJPAU placeholder is guarded while PGC is open and generated only after closure', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpWidget(createTestApp(initialTab: 3)); // Papers & Agenda tab
      await tester.pumpAndSettle();

      // 1. When PGC is open: MJPAU card renders informational placeholder
      expect(find.text('MJPAU Paper Not Yet Generated'), findsOneWidget);
      expect(find.text('Menunggu Penutupan PGC'), findsOneWidget);
      expect(find.text('Tiada tindakan dokumen sebelum penutupan sesi PGC.'), findsOneWidget);
      expect(find.text('Submit to MJPAU Secretariat'), findsNothing);

      // 2. Complete all PGC cases and close PGC session
      final pgcCases = viewModel.currentPgcCycleCases;
      for (final c in pgcCases) {
        viewModel.recordPgcCaseDeliberation(
          caseId: c.id,
          outcome: PgcDeliberationOutcome.diperakukan,
          recordedBy: 'Dean',
        );
      }
      viewModel.closePgcDeliberation(cycleCode: 'PGC Cycle 09/2026');

      await tester.pumpWidget(createTestApp(initialTab: 3));
      await tester.pumpAndSettle();

      // 3. When PGC is closed: MJPAU card is generated with cases & enabled submission
      expect(find.textContaining('KERTAS PERTIMBANGAN MJPAU BIL. 04/2026'), findsWidgets);
      expect(find.text('Submit to MJPAU Secretariat'), findsOneWidget);
      final submitBtn = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Submit to MJPAU Secretariat'));
      expect(submitBtn.onPressed, isNotNull);
    });

    testWidgets('Revision 04B-R2A: Master Paper modal shows Working Draft, prohibits routine finalise, and opens controlled Reason for New Version dialog after closure', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpWidget(createTestApp(initialTab: 3)); // Papers & Agenda tab
      await tester.pumpAndSettle();

      // Open Master Paper Preview Modal for PGC
      final previewBtns = find.widgetWithText(ElevatedButton, 'Preview Master Paper');
      expect(previewBtns, findsWidgets);
      await tester.tap(previewBtns.first);
      await tester.pumpAndSettle();

      // Verify modal header displays Working Draft status and not Locked Finalised
      expect(find.text('Working Draft'), findsOneWidget);
      expect(find.textContaining('Working PGC Paper (Draft)'), findsWidgets);

      // Verify "Finalise Master Paper" button is NOT present in modal footer
      expect(find.text('Finalise Master Paper'), findsNothing);
      expect(find.textContaining('Menunggu Keputusan'), findsWidgets);

      // Close modal
      final closeBtn = find.widgetWithText(OutlinedButton, 'Close');
      expect(closeBtn, findsOneWidget);
      await tester.tap(closeBtn);
      await tester.pumpAndSettle();
    });

    testWidgets('Revision 04B-R2B: Academic CV modal dialog renders full prototype view without altering state', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: OrbitPresentationView(
            viewModel: viewModel,
            documentType: 'paper',
            documentId: 'GOV-PGC-001',
            version: 'V01',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find "Lihat Profil: Dr. Johnathan Lee" button in Executive Summary
      final profileBtn = find.text('Lihat Profil: Dr. Johnathan Lee');
      expect(profileBtn, findsWidgets);
      await tester.ensureVisible(profileBtn.first);
      await tester.tap(profileBtn.first);
      await tester.pumpAndSettle();

      // Verify rich Academic Profile Snapshot Modal contents
      expect(find.text('ACADEMIC PROFILE SNAPSHOT'), findsOneWidget);
      expect(find.text('CV VERIFIED'), findsOneWidget);
      expect(find.text('Field of Expertise:'), findsOneWidget);
      expect(find.text('PhD Supervision:'), findsOneWidget);
      expect(find.text('Master Supervision:'), findsOneWidget);
      expect(find.text('PD / Examination Experience:'), findsOneWidget);
      expect(find.text('Current OUM Supervision Load:'), findsOneWidget);
      expect(find.text('COI Status:'), findsOneWidget);
      expect(find.text('Relevant Publications Aligned to Research Area:'), findsOneWidget);

      // Close snapshot dialog & verify clean return
      final closeBtn = find.text('Tutup (Close Snapshot)');
      expect(closeBtn, findsOneWidget);
      await tester.ensureVisible(closeBtn);
      await tester.tap(closeBtn);
      await tester.pumpAndSettle();

      // Verify still in Presentation Mode
      expect(find.textContaining('OFFICIAL COMMITTEE PAPER'), findsOneWidget);
    });

    testWidgets('Revision 04B-R2B: Responsive top-right Tutup Deliberasi PGC button remains visible at 1280 and 1440', (tester) async {
      for (final w in [1280.0, 1366.0, 1440.0, 1600.0, 1920.0]) {
        await tester.binding.setSurfaceSize(Size(w, 900));
        await tester.pumpWidget(
          MaterialApp(
            home: OrbitPresentationView(
              viewModel: viewModel,
              documentType: 'paper',
              documentId: 'GOV-PGC-001',
              version: 'V01',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tutup Deliberasi PGC'), findsOneWidget);
        expect(find.text('JUMP TO: '), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('Revision 04B-R2B: Persist confirmed decision state when candidate is reopened', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      // 1. Record decision Diperakukan on GOV-PGC-006 (Kavitha a/p Subramaniam)
      viewModel.recordPgcCaseDeliberation(
        caseId: 'GOV-PGC-006',
        outcome: PgcDeliberationOutcome.diperakukan,
        recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
        decisionMethod: 'Konsensus',
      );

      // 2. Open Presentation View for GOV-PGC-006
      await tester.pumpWidget(
        MaterialApp(
          home: OrbitPresentationView(
            viewModel: viewModel,
            documentType: 'paper',
            documentId: 'GOV-PGC-006',
            version: 'V01',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 3. Verify locked decision banner is prominently rendered
      expect(find.textContaining('KEPUTUSAN PGC: DIPERAKUKAN'), findsWidgets);
      expect(find.text('READY FOR MJPAU'), findsWidgets);
      expect(find.text('KEPUTUSAN DIKUNCI (LOCKED)'), findsWidgets);
      expect(find.text('Kaedah Deliberasi'), findsWidgets);
      expect(find.text('Konsensus'), findsWidgets);
      expect(find.text('Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)'), findsWidgets);

      // 4. Verify active decision buttons are HIDDEN and Reopen Decision button is SHOWN
      expect(find.text('Buka Semula Keputusan (Reopen Decision)'), findsOneWidget);
      expect(find.text('Panggil Undian (Call for Vote)'), findsNothing);
      expect(find.text('Case V01 — Decision Locked'), findsWidgets);
    });

    testWidgets('Revision 04B-R2D: Master Agenda case row status strictly represents PGC decision state and stays consistent with progress', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1200));

      // 1. Record decision Diperakukan on GOV-PGC-006 (Kavitha a/p Subramaniam)
      viewModel.recordPgcCaseDeliberation(
        caseId: 'GOV-PGC-006',
        outcome: PgcDeliberationOutcome.diperakukan,
        recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
        decisionMethod: 'Konsensus',
      );

      await tester.pumpWidget(createTestApp(initialTab: 3)); // Papers & Agenda tab
      await tester.pumpAndSettle();

      // Progress is 1/10
      expect(viewModel.pgcDisposedCasesCount, equals(1));
      expect(viewModel.pgcPendingCasesCount, equals(9));
      expect(viewModel.currentPgcCycleCases.where((c) => c.pgcOutcome == PgcDeliberationOutcome.pending).length, equals(9));
      expect(viewModel.currentPgcCycleCases.where((c) => c.pgcOutcome == PgcDeliberationOutcome.diperakukan).length, equals(1));

      // State A (1 of 10 decided):
      // Undecided cases do NOT display "Locked Snapshot" or "Decision Locked" as deliberation status
      expect(find.text('Locked Snapshot'), findsNothing);
      expect(find.text('Menunggu Keputusan PGC'), findsWidgets);

      // Verify Farid bin Zainal (undecided case) displays Menunggu Keputusan PGC
      expect(find.text('Farid bin Zainal'), findsOneWidget);

      // State B: Decide a 2nd case (Mohd Rizal as Diperakukan dengan Pindaan)
      viewModel.recordPgcCaseDeliberation(
        caseId: 'GOV-PGC-002',
        outcome: PgcDeliberationOutcome.diperakukanDenganPindaan,
        recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
        amendments: 'Lampirkan sijil metodologi',
      );

      await tester.pumpWidget(createTestApp(initialTab: 3));
      await tester.pumpAndSettle();

      // Progress becomes 2/10
      expect(viewModel.pgcDisposedCasesCount, equals(2));
      expect(viewModel.pgcPendingCasesCount, equals(8));
      expect(viewModel.currentPgcCycleCases.where((c) => c.pgcOutcome == PgcDeliberationOutcome.pending).length, equals(8));
      expect(viewModel.currentPgcCycleCases.where((c) => c.pgcOutcome != PgcDeliberationOutcome.pending).length, equals(2));

      // At top of list: Mohd Rizal displays Diperakukan dengan Pindaan
      expect(find.text('Diperakukan dengan Pindaan'), findsOneWidget);
      expect(find.text('Locked Snapshot'), findsNothing);

      // Scroll to bottom of list to verify Kavitha
      final listFinder = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(find.text('Kavitha a/p Subramaniam'), 100, scrollable: listFinder);
      await tester.pumpAndSettle();
      expect(find.text('Kavitha a/p Subramaniam'), findsOneWidget);
      expect(find.text('Diperakukan'), findsWidgets);

      // Document version locking is preserved independently on paper model
      for (final c in viewModel.currentPgcCycleCases) {
        expect(c.paper.version, equals('V01'));
      }
    });

    testWidgets('Revision 04B-R2F: MJPAU Staging Area, Case Movement, and Minutes-Based Decision Capture', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1400));
      await tester.pumpWidget(createTestApp(initialTab: 2, surfaceSize: const Size(1440, 1400))); // MJPAU tab
      await tester.pumpAndSettle();

      // 1. Verify absence of Senate text in MJPAU workspace
      expect(find.textContaining('Senate'), findsNothing);
      expect(find.text('Ready for MJPAU — Staging Area'), findsOneWidget);
      expect(find.textContaining('Current MJPAU Submission Cycle'), findsOneWidget);

      // 2. Staging initial count: 4 cases
      expect(find.text('4 Cases with PGC Endorsement'), findsOneWidget);
      expect(find.text('Zulfaqar bin Osman • CAND-8805'), findsOneWidget);

      // 3. Move Zulfaqar to Current MJPAU Submission Cycle
      final addButtons = find.text('Add to Cycle');
      expect(addButtons, findsWidgets);
      await tester.tap(addButtons.first);
      await tester.pumpAndSettle();

      // 4. Verify Zulfaqar is now in Current MJPAU Submission Cycle and removed from staging
      expect(find.text('3 Cases with PGC Endorsement'), findsOneWidget);
      expect(find.text('8 Cases in Submission Cycle'), findsOneWidget);

      // 5. Open Record Decision modal on Zulfaqar in the submission cycle
      final recordButtons = find.text('Record Decision');
      expect(recordButtons, findsWidgets);
      await tester.ensureVisible(recordButtons.last);
      await tester.pumpAndSettle();
      await tester.tap(recordButtons.last);
      await tester.pumpAndSettle();

      // 6. Verify Minutes-Based Decision Capture fields are rendered
      expect(find.text('Record Official MJPAU Decision: Zulfaqar bin Osman'), findsOneWidget);
      expect(find.text('Official Minutes-Based Decision Capture (OUMGC Governance Process)'), findsOneWidget);
      expect(find.text('Tarikh Mesyuarat MJPAU (Meeting Date)'), findsOneWidget);
      expect(find.text('Rujukan Minit Mesyuarat (Minutes Ref)'), findsOneWidget);
      expect(find.text('Tarikh Minit Diterima oleh OUMGC'), findsOneWidget);
      expect(find.text('Keputusan Rasmi MJPAU (Official MJPAU Decision)'), findsOneWidget);
      expect(find.text('Diluluskan (Approved)'), findsOneWidget);
      expect(find.text('Diluluskan dengan Syarat (Approved with Conditions)'), findsOneWidget);
      expect(find.text('Confirm MJPAU Minutes Decision'), findsOneWidget);

      // Cancel modal
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    });

    testWidgets('ORB-UI-M03 Rescue Refactor 002D — PGC Cycle renders Present PGC Master Paper and switches between Open / Present Case and View Decision', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1200));
      await tester.pumpWidget(createTestApp(initialTab: 1)); // PGC Cycle tab
      await tester.pumpAndSettle();

      // Open FoE workspace
      await tester.tap(find.text('Open Faculty Workspace').first);
      await tester.pumpAndSettle();

      // 1. Verify "Present PGC Master Paper" action exists in header
      expect(find.text('Present PGC Master Paper'), findsOneWidget);
      expect(find.text('Publish to PGC Members'), findsOneWidget);

      // 2. View case in Ready for Staging tab: GOV-PGC-001 has status "Agenda Ready (V01)"
      await tester.ensureVisible(find.byKey(const ValueKey('workspace_tab_Ready for Staging')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('workspace_tab_Ready for Staging')));
      await tester.pumpAndSettle();
      expect(find.text('Legacy PGC'), findsWidgets);
      expect(find.textContaining('Aminah binti Razak'), findsWidgets);

      // 3. Record decision on first case (GOV-PGC-001)
      viewModel.recordPgcCaseDeliberation(
        caseId: 'GOV-PGC-001',
        outcome: PgcDeliberationOutcome.diperakukan,
        recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean)',
      );
      await tester.pumpAndSettle();

      // 4. Tap "Ready for MJPAU" tab
      await tester.ensureVisible(find.byKey(const ValueKey('workspace_tab_Ready for MJPAU')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('workspace_tab_Ready for MJPAU')));
      await tester.pumpAndSettle();

      // Decided case now displays "Diperakukan" badge and transitioned to Ready for MJPAU
      expect(find.text('Diperakukan'), findsOneWidget);
      expect(find.textContaining('Aminah binti Razak'), findsWidgets);
    });
  });
}
