import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/assessor_appointment_service.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/canonical/services/session_reschedule_hub_service.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/services/application_storage_service.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/applications/views/pd_viva_operations_view.dart';
import 'package:orbit_platform/features/candidate/views/candidate_portal_view.dart';
import 'package:orbit_platform/features/candidate/views/widgets/pgr12_1_submission_modal.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/supervision/views/assessor_workspace_view.dart';
import 'package:orbit_platform/features/supervision/views/chairperson_workspace_view.dart';
import 'package:orbit_platform/features/supervision/views/examiner_workspace_view.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_platform_file.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';
import 'package:orbit_platform/shared/widgets/orbit_floating_window_scaffold.dart';
import 'package:orbit_platform/shared/widgets/orbit_rich_editor_box.dart';

void main() {
  group('Assessor, Examiner, Rich Table, PDF Speed & AI Reschedule Suite', () {
    late ApplicationsViewModel viewModel;

    setUp(() {
      SharedStorageService.clear();
      ProposalPayloadRepository.clearSession();
      SessionRescheduleHubService.instance.resetForTesting();
      final nusrahProfile = InstitutionConfig.availableProfiles.firstWhere(
        (p) => p.displayName.contains('Nusrah'),
      );
      InstitutionConfig.setActiveProfile(nusrahProfile);
      // Mark the one-time PO-authorised Sazrin reset as already executed (as in any non-first browser boot),
      // so Sazrin's seeded assessor appointments are not purged from the in-memory panel roster.
      ApplicationStorageService.setAuthorisedResetExecuted(true);
      viewModel = ApplicationsViewModel();

      final validProposalBytes = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf').readAsBytesSync();
      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
        file: OrbitPlatformFile(
          name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
          size: validProposalBytes.length,
          bytes: validProposalBytes,
          extension: 'pdf',
          mimeType: 'application/pdf',
          sha256Hash: ProposalPayloadRepository.computeSha256(validProposalBytes),
        ),
      );
    });

    testWidgets(
      '1. Top dual-role switcher & CV banner removed from Assessor & Examiner; Overview cards uniform & zero overflow at 1.25x scale',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(1280, 900),
                textScaler: TextScaler.linear(1.25),
              ),
              child: Scaffold(
                body: AssessorWorkspaceView(viewModel: viewModel),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('BOTH External Assessor and External Examiner'), findsNothing);
        expect(find.textContaining('Action Required: Standardize ORBIT Academic Curriculum Vitae'), findsNothing);
        expect(find.text('PROPOSAL DEFENCE SCHEDULING'), findsOneWidget);
        expect(find.text('DISBURSEMENT & HONORARIUM DESK'), findsOneWidget);
        expect(find.text('SENATE REFERENCE GUIDELINES'), findsOneWidget);

        SharedStorageService.setString('examiner_accepted_CGS-2026-DBA-0104', 'true');
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(1280, 900),
                textScaler: TextScaler.linear(1.25),
              ),
              child: Scaffold(
                body: ExaminerWorkspaceView(viewModel: viewModel),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('BOTH External Assessor and External Examiner'), findsNothing);
        expect(find.textContaining('Notifications (0)'), findsNothing);
        expect(find.text('View OUM Academic Profile / CV'), findsOneWidget);
        expect(find.text('Export Dossier PDF'), findsOneWidget);
        expect(find.text('VIVA VOCE SCHEDULING'), findsOneWidget);
        expect(find.text('DISBURSEMENT & HONORARIUM DESK'), findsOneWidget);
        expect(find.text('SENATE REFERENCE GUIDELINES'), findsOneWidget);
      },
    );

    testWidgets(
      '2. Combined 2-Pane Undocked Full-Screen Maximize (Viewer + Report together), Rubric Classifications & Save Annotations',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        await tester.binding.setSurfaceSize(const Size(1440, 1000));
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.binding.setSurfaceSize(null);
        });

        AssessorAppointmentService.releaseAppointmentsForCandidate(
          'CGS-2026-PROP',
          actor: 'MJPAU Secretariat Test Setup',
        );
        AssessorAppointmentService.acceptAppointment(
          'APT-ASSESSOR-NUSRAH-SAZRIN',
          actorName: 'Dr. Nusrah binti Samat',
          actorId: 'ACAD-NUSRAH-SAMAT',
        );
        AssessorAppointmentService.acceptAppointment(
          'APT-ASSESSOR-NUSRAH-NURUL',
          actorName: 'Dr. Nusrah binti Samat',
          actorId: 'ACAD-NUSRAH-SAMAT',
        );

        final sazrinBytes = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf').readAsBytesSync();
        for (final entry in const [
          ('APP-2026-SAZRIN-PGR12-1', 'CGS-2026-PROP'),
          ('APP-CGS-2026-PROP-02-PGR12-1', 'CGS-2026-PROP-02'),
        ]) {
          ProposalPayloadRepository.storeScopedProposal(
            applicationId: entry.$1,
            candidateId: entry.$2,
            documentVersion: 'v1.0',
            file: OrbitPlatformFile(
              name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
              size: sazrinBytes.length,
              bytes: sazrinBytes,
              extension: 'pdf',
              mimeType: 'application/pdf',
              sha256Hash: ProposalPayloadRepository.computeSha256(sazrinBytes),
            ),
          );
        }

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: AssessorWorkspaceView(
                academicId: 'ACAD-NUSRAH-SAMAT',
                initialTab: 3,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byKey(const ValueKey('assessor_save_annotations_btn')), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('assessor_save_annotations_btn')));
        await tester.pump();
        expect(find.textContaining('Annotations Auto-saved'), findsOneWidget);

        // Maximize / Undock BOTH Proposal Viewer & Assessor Report together!
        await tester.tap(find.byKey(const ValueKey('assessor_report_maximize_btn')));
        await tester.pumpAndSettle();
        expect(
          find.text('Undocked Full-Screen Assessment Desk — Proposal Viewer & Report (PGR11-1)'),
          findsOneWidget,
        );
        // BOTH Authentic PDF Manuscript (left pane) AND Assessor Report (right pane) remain simultaneously visible!
        expect(find.text('Authentic PDF Manuscript'), findsOneWidget);
        expect(find.text('ASSESSOR REPORT (PGR11-1) · UNDOCKED 2-PANE DESK'), findsOneWidget);

        // Dock back to workspace tab
        await tester.tap(find.byKey(const ValueKey('assessor_report_maximize_btn')));
        await tester.pumpAndSettle();

        // Minimize & restore combined 2-pane section
        await tester.tap(find.byKey(const ValueKey('assessor_report_minimize_btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('assessor_combined_desk_minimized_bar')), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('assessor_restore_combined_desk_btn')));
        await tester.pumpAndSettle();

        // Switch docked pane to Scoring Rubric (13 Ctr) — verify L0..L4 replaced by EXCELLENT..UNSATISFACTORY
        await tester.tap(find.text('Scoring Rubric (13 Ctr)'));
        await tester.pumpAndSettle();

        expect(find.text('L0'), findsNothing);
        expect(find.text('L4'), findsNothing);
        expect(find.text('EXCELLENT'), findsWidgets);
        expect(find.text('UNSATISFACTORY'), findsWidgets);

        final fairFinder = find.text('FAIR').first;
        await tester.ensureVisible(fairFinder);
        await tester.tap(fairFinder);
        await tester.pumpAndSettle();
        expect(find.text('98.0 / 100'), findsOneWidget);

        // Verify Examiner Workspace Combined 2-Pane Undocked Full-Screen Desk parity
        SharedStorageService.setString('examiner_accepted_CGS-2026-DBA-0104', 'true');
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ExaminerWorkspaceView(viewModel: viewModel, initialTab: 3),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 800));

        await tester.tap(find.byKey(const ValueKey('examiner_report_maximize_btn')));
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          find.text('Undocked Full-Screen Examination Desk — Thesis Viewer & Report (PGR09)'),
          findsOneWidget,
        );
        expect(find.text('Authentic PDF Manuscript'), findsOneWidget);
        expect(find.text('EXAMINER REPORT (PGR09) · UNDOCKED 2-PANE DESK'), findsOneWidget);
      },
    );

    testWidgets(
      '3. OrbitRichEditorBox inserts real visual bordered Table widget and converts pipe tables cleanly',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1200, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final editorCtrl = TextEditingController(
          text: 'Research problem is well-articulated.\n| Column 1 | Column 2 |\n|---|---|\n| Cell A | Cell B |',
        );
        addTearDown(editorCtrl.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 1000,
                child: OrbitRichEditorBox(
                  controller: editorCtrl,
                  label: '1. Title of Study & Problem Statement',
                  compact: true,
                  autosaveStatus: 'Auto-saved 10:00:00',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(Table), findsOneWidget);
        expect(find.text('Structured Table (2 × 2)'), findsOneWidget);

        await tester.tap(find.text('Table'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Insert 3 × 3 Visual Table'));
        await tester.pumpAndSettle();

        expect(find.byType(Table), findsNWidgets(2));
        expect(find.text('Structured Table (4 × 3)'), findsOneWidget);
      },
    );

    testWidgets(
      '4. Reschedule Progress Badges, Follow Up, Panel Quorum Chat, Disappear on Approval & Admin Direct Custom Date Override',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        await tester.binding.setSurfaceSize(const Size(1440, 1000));
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.binding.setSurfaceSize(null);
        });

        // 4A. Candidate submits 3 dates via floating modal
        InstitutionConfig.setActiveProfile(InstitutionConfig.candidateSazrinProfile);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CandidatePortalView(
                viewModel: viewModel,
                candidateId: 'CGS-2026-PROP',
                candidateName: 'Sazrin bin Mohd',
                candidateEmail: 'sazrin.mohd@oum.edu.my',
                programme: 'Doctor of Business Administration (DBA)',
                faculty: 'Faculty of Business and Management',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final candReschedBtn = find.byKey(const ValueKey('candidate_apply_reschedule_btn'));
        await tester.ensureVisible(candReschedBtn);
        await tester.tap(candReschedBtn);
        await tester.pumpAndSettle();

        expect(find.byType(OrbitFloatingWindowScaffold), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('submit_three_dates_reschedule_btn')));
        await tester.pumpAndSettle();

        final sazrinTicket = SessionRescheduleHubService.instance.getActivePendingTicketForCandidate(
          candidateId: 'CGS-2026-PROP',
          candidateName: 'Sazrin bin Mohd',
        );
        expect(sazrinTicket, isNotNull);

        // Verify Progress Badges ("1. Applied ✓", "2. Awaiting Confirmation") + Follow Up button are visible while pending
        expect(find.text('1. Applied ✓'), findsOneWidget);
        expect(find.text('2. Awaiting Confirmation'), findsOneWidget);
        final followUpBtn = find.byKey(ValueKey('reschedule_follow_up_btn_${sazrinTicket!.ticketId}'));
        await tester.ensureVisible(followUpBtn);
        await tester.tap(followUpBtn);
        await tester.pumpAndSettle();
        expect(sazrinTicket.followUpCount, equals(1));
        expect(find.text('Follow Up Sent (1)'), findsOneWidget);

        // 4B. Chairperson Workspace also displays progress tracker & Apply button
        InstitutionConfig.setActiveProfile(InstitutionConfig.pdNusrahProfile);
        await tester.pumpWidget(
          MaterialApp(
            home: ChairpersonWorkspaceView(
              viewModel: viewModel,
              chairpersonName: 'Dr. Nusrah binti Samat',
              chairpersonId: 'pd_nusrah',
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Apply for Reschedule (Propose 3 Dates)'), findsWidgets);

        // 4C. Admin opens "PD & Viva Operational Command Centre" -> Panel Chat -> Confirm Schedule
        InstitutionConfig.setActiveProfile(InstitutionConfig.managerProfile);
        await tester.pumpWidget(
          MaterialApp(
            home: PdVivaOperationsView(viewModel: viewModel),
          ),
        );
        await tester.pumpAndSettle();

        final adminBtn = find.byKey(const ValueKey('admin_open_reschedule_workspace_CGS-2026-PROP'));
        await tester.ensureVisible(adminBtn);
        await tester.tap(adminBtn);
        await tester.pumpAndSettle();

        // Standard Floating Modal + AI Analysis + Panel Quorum Chat
        expect(find.byType(OrbitFloatingWindowScaffold), findsOneWidget);
        expect(find.text('MUNIRA AI BACKGROUND QUORUM & CLASH ANALYSIS'), findsOneWidget);
        expect(find.text('PANEL DATE-MATCHING & QUORUM CHAT'), findsOneWidget);

        // Broadcast 3 dates & post chat message in Panel Quorum Chat
        await tester.tap(find.byKey(const ValueKey('admin_broadcast_dates_to_chat_btn')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('panel_quorum_chat_input')),
          'All panel members confirmed availability for Option 3.',
        );
        await tester.tap(find.byKey(const ValueKey('panel_quorum_chat_send_btn')));
        await tester.pumpAndSettle();
        expect(find.textContaining('All panel members confirmed availability'), findsOneWidget);

        // Confirm Schedule & Notify All Parties
        await tester.tap(find.byKey(const ValueKey('confirm_reschedule_and_notify_all_btn')));
        await tester.pumpAndSettle();

        // 4D. Verify Reschedule Request Card DISAPPEARS from UI once approved, while backend history is preserved!
        expect(
          SessionRescheduleHubService.instance.getActivePendingTicketForCandidate(
            candidateId: 'CGS-2026-PROP',
            candidateName: 'Sazrin bin Mohd',
          ),
          isNull,
        );
        expect(
          SessionRescheduleHubService.instance
              .getTicketsForCandidate(candidateId: 'CGS-2026-PROP', candidateName: 'Sazrin bin Mohd')
              .first
              .isConfirmed,
          isTrue,
        );

        // Check Assessor Schedule Tab: updated date shown, yellow reschedule request box is completely gone!
        InstitutionConfig.setActiveProfile(InstitutionConfig.pdNusrahProfile);
        AssessorAppointmentService.releaseAppointmentsForCandidate(
          'CGS-2026-PROP',
          actor: 'MJPAU Secretariat Test Setup',
        );
        AssessorAppointmentService.acceptAppointment(
          'APT-ASSESSOR-NUSRAH-SAZRIN',
          actorName: 'Dr. Nusrah binti Samat',
          actorId: 'ACAD-NUSRAH-SAMAT',
        );
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: Scaffold(
              body: AssessorWorkspaceView(
                key: UniqueKey(),
                academicId: 'ACAD-NUSRAH-SAMAT',
                initialTab: 2,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Rescheduled & Confirmed by OUMGC'), findsOneWidget);
        expect(find.byKey(ValueKey('pending_reschedule_tracker_${sazrinTicket.ticketId}')), findsNothing);
        expect(find.text('Simulate OUMGC Confirming Option 1'), findsNothing);

        // 4E. Admin Direct Custom Date Override for a candidate WITHOUT any panel reschedule request (Ramesh CGS02193629)
        InstitutionConfig.setActiveProfile(InstitutionConfig.managerProfile);
        await tester.pumpWidget(
          MaterialApp(
            home: PdVivaOperationsView(viewModel: viewModel),
          ),
        );
        await tester.pumpAndSettle();

        final rameshBtn = find.byKey(const ValueKey('admin_open_reschedule_workspace_CGS02193629'));
        await tester.ensureVisible(rameshBtn);
        await tester.tap(rameshBtn);
        await tester.pumpAndSettle();

        expect(find.text('ADMIN DIRECT CUSTOM DATE & TIME ASSIGNMENT'), findsOneWidget);
        expect(find.text('NO PANEL REQUEST REQUIRED'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('confirm_reschedule_and_notify_all_btn')));
        await tester.pumpAndSettle();

        final rameshOverride = SessionRescheduleHubService.instance.getConfirmedOverride(
          candidateId: 'CGS02193629',
          candidateName: 'Ramesh A/L Surianarayanan',
        );
        expect(rameshOverride, isNotNull);
        expect(rameshOverride!.confirmedDateText, equals('17 Dec 2026'));
      },
    );

    testWidgets(
      '5. PGR12-1 Submission Modal fast 1MB PDF View + unobstructed Minimize, Maximize & Close window controls',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1440, 1000));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final sw = Stopwatch()..start();

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (ctx) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    key: const ValueKey('open_pgr12_1_test_btn'),
                    onPressed: () {
                      Pgr121SubmissionModal.show(
                        ctx,
                        viewModel: viewModel,
                        candidateId: 'CGS-2026-PROP',
                        candidateName: 'Sazrin bin Mohd',
                        candidateEmail: 'sazrin.mohd@oum.edu.my',
                        programme: 'Doctor of Business Administration (DBA)',
                        faculty: 'Faculty of Business & Management',
                        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
                        supervisors: const [],
                        isReadOnly: false,
                      );
                    },
                    child: const Text('Open PGR12-1'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const ValueKey('open_pgr12_1_test_btn')));
        await tester.pumpAndSettle();

        // Test OrbitWindowModal Minimize -> Restore -> Maximize -> Restore -> View -> Close
        await tester.tap(find.byKey(const Key('orbit_window_minimize_button')));
        await tester.pumpAndSettle();
        expect(find.text('Minimised • Click to Restore Window'), findsOneWidget);

        await tester.tap(find.byKey(const Key('orbit_window_restore_button')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('orbit_window_maximize_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('orbit_window_restore_button')));
        await tester.pumpAndSettle();

        // Click "View" on the 1MB 120-page PDF — must open Pgr12_1ProposalViewerModal fast without freezing!
        final viewBtn = find.widgetWithText(TextButton, 'View').first;
        await tester.ensureVisible(viewBtn);
        await tester.pumpAndSettle();
        await tester.tap(viewBtn);
        await tester.pumpAndSettle();
        expect(find.textContaining('Research Proposal (Chapters 1–3)'), findsWidgets);
        expect(sw.elapsedMilliseconds, lessThan(6000));

        // Close viewer modal then close PGR12-1 modal via top-right close button
        await tester.tap(find.byKey(const Key('orbit_window_close_button')).last);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('orbit_window_close_button')));
        await tester.pumpAndSettle();
        expect(find.text('PGR12-1 — Proposal Defence Application'), findsNothing);
      },
    );

    testWidgets(
      '6. Pre-MJPAU Sazrin appointment gating, Nurul Aini authentic quorum isolation, FBM 3-case PGC -> MJPAU retention & post-MJPAU Task Board execution',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        await tester.binding.setSurfaceSize(const Size(1440, 1000));
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.binding.setSurfaceSize(null);
        });

        // 1. Before MJPAU decision & release, Dr. Nusrah must NOT see Sazrin's appointment — only Nurul Aini
        AssessorAppointmentService.resetSimulationState();
        final preReleaseNusrah = AssessorAppointmentService.getActiveAssessorAppointmentsForAcademic(
          'ACAD-NUSRAH-SAMAT',
        );
        expect(preReleaseNusrah.length, 1);
        expect(preReleaseNusrah.single.candidateMatric, 'CGS-2026-PROP-02');
        expect(preReleaseNusrah.any((a) => a.candidateName.contains('Sazrin')), isFalse);

        // 2. Render Nurul Aini's Schedule Tab and verify ZERO leakage from Sazrin's quorum
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: AssessorWorkspaceView(
                academicId: 'ACAD-NUSRAH-SAMAT',
                initialTab: 2,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('Nurul Aini binti Kassim'), findsWidgets);
        expect(find.textContaining('Assoc. Prof. Dr. Roslan bin Samsudin'), findsWidgets);
        expect(find.textContaining('Prof. Dr. Wardah Mohamad'), findsWidgets);
        expect(find.textContaining('Mohd Hassan Mohd Osman'), findsWidgets);
        expect(find.text('Sazrin bin Mohd'), findsNothing);
        expect(find.textContaining('Ahmad Zaidi'), findsNothing);
        expect(find.textContaining('Shishi Kumar'), findsNothing);

        // 3. FBM 3-case PGC -> MJPAU -> Task Board Execution -> Post-MJPAU Assessor Release
        GovernanceViewModel.resetForTesting();
        final govVm = GovernanceViewModel(applicationsViewModel: viewModel);
        final cycleCode = govVm.activeMjpauCycleCode;

        // Endorse Sazrin (APP-2026-SAZRIN-PGR12-1) and Siti Sarah binti Wan (GOV-STAGE-003) via PGC
        govVm.schedulePgcMeeting(
          caseId: 'APP-2026-SAZRIN-PGR12-1',
          cycleCode: 'PGC Cycle 09/2026',
        );
        govVm.schedulePgcMeeting(
          caseId: 'GOV-STAGE-003',
          cycleCode: 'PGC Cycle 09/2026',
        );
        govVm.publishPgcPreRead(
          caseId: 'APP-2026-SAZRIN-PGR12-1',
          publishedBy: 'PGC Secretariat',
        );
        govVm.publishPgcPreRead(
          caseId: 'GOV-STAGE-003',
          publishedBy: 'PGC Secretariat',
        );
        govVm.recordPgcDecision(
          caseId: 'APP-2026-SAZRIN-PGR12-1',
          outcome: 'Diperakukan (Diluluskan untuk MJPAU)',
          deliberationNotes: 'Endorsed by FBM PGC with full panel.',
          recordedBy: 'FBM PGC Chair',
        );
        govVm.recordPgcDecision(
          caseId: 'GOV-STAGE-003',
          outcome: 'Diperakukan (Diluluskan untuk MJPAU)',
          deliberationNotes: 'Endorsed by FBM PGC.',
          recordedBy: 'FBM PGC Chair',
        );

        // Add eligible FBM cases to FBM MJPAU Meeting alongside existing FBM MJPAU case GOV-MJPAU-002 (Siti Sarah binti Idris)
        final fbmEligible = govVm.getFacultyMjpauEligibleCases('FBM', cycleCode: cycleCode);
        if (fbmEligible.isNotEmpty) {
          govVm.addCasesToFacultyMjpauMeeting(
            fbmEligible.map((c) => c.id).toList(),
            'Faculty of Business and Management (FBM)',
            cycleCode,
          );
        }

        final fbmInMeeting = govVm.getFacultyMjpauInMeetingCases('FBM', cycleCode);
        final fbmIds = fbmInMeeting.map((c) => c.id).toSet();
        expect(fbmIds.contains('APP-2026-SAZRIN-PGR12-1'), isTrue);
        expect(fbmIds.contains('GOV-STAGE-003'), isTrue);
        expect(fbmIds.contains('GOV-MJPAU-002'), isTrue);

        expect(
          govVm.submitFacultyMjpauPaperToSecretariat(
            'Faculty of Business and Management (FBM)',
            cycleCode,
          ),
          isTrue,
        );

        // Reconcile must NEVER drop Sazrin back to readyForPgc after progression
        govVm.reconcileWithApplicationsViewModel(viewModel);

        final modalCases = govVm.getMjpauCasesForOutcomeModal(
          cycleCode: cycleCode,
          facultyFilter: 'FBM',
        );
        expect(modalCases.any((c) => c.id == 'APP-2026-SAZRIN-PGR12-1'), isTrue);
        expect(modalCases.any((c) => c.id == 'GOV-STAGE-003'), isTrue);
        expect(modalCases.any((c) => c.id == 'GOV-MJPAU-002'), isTrue);

        // Record official MJPAU decisions for all 3 FBM cases
        final mjpauOk = govVm.recordMjpauPerCaseDecisions(
          header: MjpauMinutesHeader(
            mjpauCycle: cycleCode,
            meetingDate: '15 Oktober 2026',
            minutesReference: 'MIN-MJPAU-2026/09-FBM',
            dateReceived: '18 Oktober 2026',
            sourceMinutesLink: 'https://orbit.oum.edu.my/minutes/fbm.pdf',
            recordedBy: 'Encik Hafiz bin Yusof',
            verifiedBy: 'Prof. Dato’ Dr. Mansor Fadzil',
          ),
          caseDecisions: {
            for (final id in ['APP-2026-SAZRIN-PGR12-1', 'GOV-STAGE-003', 'GOV-MJPAU-002'])
              id: MjpauCaseDecisionInput(
                caseId: id,
                decisionOutcome: 'Diluluskan',
                remarksConditions: 'Diluluskan oleh MJPAU.',
              ),
          },
        );
        expect(mjpauOk, isTrue);

        // Sazrin must still be present in decisionsAndHandoffsCases and NOT prematurely offered before execution
        final sazrinCase = govVm.cases.firstWhere((c) => c.id == 'APP-2026-SAZRIN-PGR12-1');
        expect(sazrinCase.stage, GovernanceStage.mjpauApprovedAwaitingExecution);
        expect(sazrinCase.operationalHandoff, isNotNull);
        expect(
          AssessorAppointmentService.getActiveAssessorAppointmentsForAcademic('ACAD-NUSRAH-SAMAT')
              .any((a) => a.candidateMatric == 'CGS-2026-PROP'),
          isFalse,
        );

        // Siti Sarah binti Idris starts at 0/2 COMPLETED and advances 1/2 -> 2/2 when steps are executed
        var idrisCase = govVm.cases.firstWhere((c) => c.id == 'GOV-MJPAU-002');
        expect(idrisCase.operationalHandoff!.completedTasksCount, 0);
        expect(idrisCase.operationalHandoff!.totalTasksCount, 2);

        expect(
          govVm.executeNextOperationalHandoffStep(
            caseId: 'GOV-MJPAU-002',
            actor: 'Prototype Manager / OUMGC',
          ),
          isTrue,
        );
        idrisCase = govVm.cases.firstWhere((c) => c.id == 'GOV-MJPAU-002');
        expect(idrisCase.operationalHandoff!.completedTasksCount, 1);

        expect(
          govVm.executeNextOperationalHandoffStep(
            caseId: 'GOV-MJPAU-002',
            actor: 'Prototype Manager / OUMGC',
          ),
          isTrue,
        );
        idrisCase = govVm.cases.firstWhere((c) => c.id == 'GOV-MJPAU-002');
        expect(idrisCase.operationalHandoff!.completedTasksCount, 2);
        expect(idrisCase.operationalHandoff!.isExecutionCompleted, isTrue);

        // Executing Sazrin's handoff release unlocks Dr. Nusrah's Assessor appointment for Sazrin
        expect(
          govVm.executeNextOperationalHandoffStep(
            caseId: 'APP-2026-SAZRIN-PGR12-1',
            actor: 'Prototype Manager / OUMGC',
          ),
          isTrue,
        );
        final postReleaseNusrah = AssessorAppointmentService.getActiveAssessorAppointmentsForAcademic(
          'ACAD-NUSRAH-SAMAT',
        );
        expect(postReleaseNusrah.any((a) => a.candidateMatric == 'CGS-2026-PROP'), isTrue);
      },
    );

    testWidgets(
      '7. Annotation Text Layer stays non-blank (IndexedStack preserves PDF) and supports Highlight/Underline marks on Nurul Aini',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        await tester.binding.setSurfaceSize(const Size(1440, 1000));
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.binding.setSurfaceSize(null);
        });

        AssessorAppointmentService.resetSimulationState();

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: AssessorWorkspaceView(
                academicId: 'ACAD-NUSRAH-SAMAT',
                initialTab: 3,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));

        // Toggle Annotation Text Layer — PDF viewer remains mounted inside IndexedStack & text layer is non-blank
        await tester.tap(find.text('Annotation Text Layer'));
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byType(IndexedStack), findsWidgets);
        expect(find.textContaining('PAGE 1 OF'), findsOneWidget);
        expect(find.textContaining('Nurul Aini binti Kassim'), findsWidgets);

        // Add an Underline page note and verify it renders immediately
        await tester.tap(find.text('Underline'));
        await tester.pump();
        final noteField = find.widgetWithText(
          TextField,
          'Add Underline note to page 1...',
        );
        expect(noteField, findsOneWidget);
        await tester.enterText(noteField, 'Clarify theoretical sampling boundary.');
        final addMarkBtn = find.text('Add Mark');
        await tester.ensureVisible(addMarkBtn);
        await tester.pump();
        await tester.tap(addMarkBtn);
        await tester.pump();

        expect(find.text('Clarify theoretical sampling boundary.'), findsOneWidget);
      },
    );
  });
}
