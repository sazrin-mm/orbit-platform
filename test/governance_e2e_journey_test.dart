// ignore_for_file: avoid_print
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  group('Governance E2E Controlled Case Journey Test (Architectural Decision 01)', () {
    late MockGovernanceRepository repository;
    late GovernanceViewModel viewModel;

    setUp(() {
      SharedStorageService.clear();
      MockGovernanceRepository.resetPersistedData();
      repository = MockGovernanceRepository();
      viewModel = GovernanceViewModel(repository: repository);
    });

    test('Full End-to-End Controlled Case Lifecycle: PGC Case -> Deliberation (Diperakukan) -> Ready for MJPAU -> MJPAU Intake -> Selected for MJPAU Paper -> Unassigned Intake Reduction -> Provenance Retained -> MJPAU Deliberation & Decision -> Operational Handoff', () {
      // -----------------------------------------------------------------------
      // STEP 1: INITIAL STATE (PGC BIL. 09/2026 SCHEDULED CASE)
      // -----------------------------------------------------------------------
      const e2eCase = GovernanceCase(
        id: 'GOV-E2E-001',
        candidateId: 'CAND-E2E-9999',
        candidateName: 'Zulkifli bin Ismail',
        programme: 'Doctor of Education (EdD)',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-PGR01-E2E',
        submissionDate: '2026-09-01',
        stage: GovernanceStage.pgcScheduled,
        verificationStatus: '100% Verified in M02',
        currentOwner: 'Dr. Halim bin Othman',
        backupOwner: 'Prof. Dr. Fatimah',
        team: 'Postgraduate Governance Secretariat',
        managerOversight: 'Prof. Dr. Ahmad Zakaria (Dean)',
        ageDays: 3,
        assignedCycleCode: 'PGC Cycle 09/2026',
        pgcMeetingRef: 'Bil. 09/2026',
        readiness: 'Ready for PGC Deliberation',
        paper: CommitteePaper(
          caseId: 'GOV-E2E-001',
          candidateName: 'Zulkifli bin Ismail',
          candidateId: 'CAND-E2E-9999',
          programme: 'Doctor of Education (EdD)',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR01',
          paperTitle: 'Pengesahan Pelantikan Penyelia Utama dan Penyelia Bersama',
          approvedResearchTitle: 'Pedagogical Transformations in Distance Higher Education',
          academicJustification: 'Nominee holds requisite doctoral qualifications and relevant supervisory experience.',
          facultyRecommendation: 'Disokong untuk pertimbangan dan perakuan Jawatankuasa Siswazah Universiti.',
          administrativeVerification: 'Semakan integriti dokumen akademik dan syarat kelayakan telah disahkan.',
          governanceRemarks: 'Dokumen lengkap dan sedia untuk pertimbangan PGC Bil. 09/2026.',
          generatedDate: '2026-09-01',
          version: 'V01',
          publicationState: 'Published for PGC Pre-Read',
          status: 'Scheduled for Deliberation',
        ),
        pdEndorsement: ProgramDirectorEndorsementRecord(
          status: PdEndorsementStatus.pdEndorsed,
          endorserName: 'Dr. Halim bin Othman (Program Director)',
          endorserRole: 'Program Director',
          programme: 'Doctor of Education (EdD)',
          faculty: 'Faculty of Education (FoE)',
          endorsedAt: '2026-09-02 09:00',
          comments: 'Endorsed for PGC deliberation.',
        ),
        oumgcVerification: OumgcVerificationRecord(
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          verifierName: 'Senior Governance Officer (Puan Roslina)',
          verifiedAt: '2026-09-02 11:00',
          isReadyForPgc: true,
        ),
      );

      // Add to repository
      repository.saveCase(e2eCase);
      viewModel = GovernanceViewModel(repository: repository);

      // State Transition 1 Record:
      final t1Case = viewModel.cases.firstWhere((c) => c.id == 'GOV-E2E-001');
      final pgcSummaryT1 = viewModel.getFacultySummary('Faculty of Education (FoE)', cycleCode: 'PGC Cycle 09/2026');
      final mjpauSummaryT1 = viewModel.getFacultyMjpauSummary('Faculty of Education (FoE)', cycleCode: 'MJPAU Cycle 09/2026');

      expect(t1Case.stage, equals(GovernanceStage.pgcScheduled));
      expect(t1Case.pgcMeetingRef, equals('Bil. 09/2026'));
      expect(t1Case.pgcOutcome, equals(PgcDeliberationOutcome.pending));
      expect(t1Case.assignedCycleCode, equals('PGC Cycle 09/2026'));
      expect(t1Case.isEligibleForMjpauGateway, isFalse);
      expect(pgcSummaryT1.decisionRecordedCount, equals(1)); // 1 from GOV-MJPAU-001 (liquid audit dimension)
      expect(pgcSummaryT1.readyForMjpauCount, equals(1)); // 1 from GOV-MJPAU-001
      expect(mjpauSummaryT1.eligibleCasesCount, equals(1)); // 1 from GOV-MJPAU-001

      print('=== [TRANSITION 1: PGC SCHEDULED] ===');
      print('Case ID: ${t1Case.id}');
      print('Stage: ${t1Case.stage.name}');
      print('pgcMeetingRef: ${t1Case.pgcMeetingRef}');
      print('pgcOutcome: ${t1Case.pgcOutcome.label}');
      print('assignedCycleCode: ${t1Case.assignedCycleCode}');
      print('mjpauMeetingRef: ${t1Case.mjpauMeetingRef}');
      print('gateway eligibility: ${t1Case.isEligibleForMjpauGateway}');
      print('PGC meeting counter (Ready for MJPAU): ${pgcSummaryT1.readyForMjpauCount}');
      print('MJPAU intake counter (FoE Eligible): ${mjpauSummaryT1.eligibleCasesCount}');

      // -----------------------------------------------------------------------
      // STEP 2: PGC DELIBERATION -> DIPERAKUKAN -> READY FOR MJPAU POOL
      // -----------------------------------------------------------------------
      viewModel.recordPgcCaseDeliberation(
        caseId: 'GOV-E2E-001',
        outcome: PgcDeliberationOutcome.diperakukan,
        recordedBy: 'PGC Secretariat (Puan Siti Aminah)',
        notes: 'Disyorkan dan diperakukan sebulat suara oleh PGC Bil. 09/2026.',
      );

      final t2Case = viewModel.cases.firstWhere((c) => c.id == 'GOV-E2E-001');
      final pgcSummaryT2 = viewModel.getFacultySummary('Faculty of Education (FoE)', cycleCode: 'PGC Cycle 09/2026');
      final mjpauSummaryT2 = viewModel.getFacultyMjpauSummary('Faculty of Education (FoE)', cycleCode: 'MJPAU Cycle 09/2026');

      expect(t2Case.stage, equals(GovernanceStage.readyForMjpau));
      expect(t2Case.pgcMeetingRef, equals('Bil. 09/2026')); // Provenance retained!
      expect(t2Case.pgcDecisionStatus, equals('Diperakukan'));
      expect(t2Case.isEligibleForMjpauGateway, isTrue); // Now in Ready-for-MJPAU pool!
      expect(pgcSummaryT2.decisionRecordedCount, equals(2)); // GOV-MJPAU-001 + GOV-E2E-001 = 2
      expect(pgcSummaryT2.readyForMjpauCount, equals(2)); // GOV-MJPAU-001 + GOV-E2E-001 = 2
      expect(mjpauSummaryT2.eligibleCasesCount, equals(2)); // GOV-MJPAU-001 + GOV-E2E-001 = 2

      print('=== [TRANSITION 2: PGC DELIBERATION DIPERAKUKAN] ===');
      print('Case ID: ${t2Case.id}');
      print('Stage: ${t2Case.stage.name}');
      print('pgcMeetingRef: ${t2Case.pgcMeetingRef}');
      print('pgcOutcome: ${t2Case.pgcOutcome.label}');
      print('assignedCycleCode: ${t2Case.assignedCycleCode}');
      print('mjpauMeetingRef: ${t2Case.mjpauMeetingRef}');
      print('gateway eligibility: ${t2Case.isEligibleForMjpauGateway}');
      print('PGC meeting counter (Ready for MJPAU): ${pgcSummaryT2.readyForMjpauCount}');
      print('MJPAU intake counter (FoE Eligible): ${mjpauSummaryT2.eligibleCasesCount}');

      // -----------------------------------------------------------------------
      // STEP 3: SELECTION INTO FACULTY MJPAU PAPER (BIL. 09/2026)
      // -----------------------------------------------------------------------
      viewModel.addCasesToFacultyMjpauMeeting(['GOV-E2E-001'], 'Faculty of Education (FoE)', 'MJPAU Cycle 09/2026');

      final t3Case = viewModel.cases.firstWhere((c) => c.id == 'GOV-E2E-001');
      final pgcSummaryT3 = viewModel.getFacultySummary('Faculty of Education (FoE)', cycleCode: 'PGC Cycle 09/2026');
      final mjpauSummaryT3 = viewModel.getFacultyMjpauSummary('Faculty of Education (FoE)', cycleCode: 'MJPAU Cycle 09/2026');

      expect(t3Case.stage, equals(GovernanceStage.mjpauScheduled));
      expect(t3Case.pgcMeetingRef, equals('Bil. 09/2026')); // Provenance retained!
      expect(t3Case.assignedCycleCode, equals('MJPAU Cycle 09/2026'));
      expect(t3Case.isEligibleForMjpauGateway, isFalse); // Consumed from unassigned pool!
      expect(pgcSummaryT3.readyForMjpauCount, equals(1)); // GOV-MJPAU-001 remains ready
      expect(pgcSummaryT3.decisionRecordedCount, equals(2)); // GOV-MJPAU-001 + GOV-E2E-001 (liquid audit provenance retained)
      expect(mjpauSummaryT3.eligibleCasesCount, equals(1)); // Dropped back to 1 unassigned case
      expect(mjpauSummaryT3.selectedCasesCount, equals(1)); // 1 case selected in paper

      print('=== [TRANSITION 3: SELECTED FOR FACULTY MJPAU PAPER] ===');
      print('Case ID: ${t3Case.id}');
      print('Stage: ${t3Case.stage.name}');
      print('pgcMeetingRef: ${t3Case.pgcMeetingRef}');
      print('pgcOutcome: ${t3Case.pgcOutcome.label}');
      print('assignedCycleCode: ${t3Case.assignedCycleCode}');
      print('mjpauMeetingRef: ${t3Case.mjpauMeetingRef}');
      print('gateway eligibility: ${t3Case.isEligibleForMjpauGateway}');
      print('PGC meeting counter (Decisions Recorded): ${pgcSummaryT3.decisionRecordedCount}');
      print('MJPAU intake counter (FoE Eligible): ${mjpauSummaryT3.eligibleCasesCount}');
      print('MJPAU paper counter (FoE Selected): ${mjpauSummaryT3.selectedCasesCount}');

      // -----------------------------------------------------------------------
      // STEP 4: SUBMIT FACULTY PAPER TO SECRETARIAT
      // -----------------------------------------------------------------------
      final submitSuccess = viewModel.submitFacultyMjpauPaperToSecretariat('Faculty of Education (FoE)', 'MJPAU Cycle 09/2026');
      expect(submitSuccess, isTrue);

      final mjpauSummaryT4 = viewModel.getFacultyMjpauSummary('Faculty of Education (FoE)', cycleCode: 'MJPAU Cycle 09/2026');
      expect(mjpauSummaryT4.isSubmitted, isTrue);
      expect(mjpauSummaryT4.submissionStatus, equals('Submitted to Secretariat'));

      // -----------------------------------------------------------------------
      // STEP 5: MJPAU DELIBERATION & DECISION -> OPERATIONAL HANDOFF
      // -----------------------------------------------------------------------
      final outcomeRecorded = viewModel.recordMjpauPerCaseDecisions(
        header: const MjpauMinutesHeader(
          mjpauCycle: 'MJPAU Cycle 09/2026',
          meetingDate: '15 Oct 2026',
          minutesReference: 'MIN-MJPAU-09-2026-FOE',
          dateReceived: '16 Oct 2026',
          recordedBy: 'MJPAU Secretariat (En. Zulkarnain)',
          verifiedBy: 'Prof. Dato’ Dr. Mansor Fadzil (Chair)',
        ),
        caseDecisions: {
          'GOV-E2E-001': const MjpauCaseDecisionInput(
            caseId: 'GOV-E2E-001',
            decisionOutcome: 'Diluluskan',
            remarksConditions: 'Diluluskan sebulat suara oleh MJPAU Bil. 09/2026 tanpa pindaan.',
          ),
        },
      );
      expect(outcomeRecorded, isTrue);

      final t5Case = viewModel.cases.firstWhere((c) => c.id == 'GOV-E2E-001');
      final pgcSummaryT5 = viewModel.getFacultySummary('Faculty of Education (FoE)', cycleCode: 'PGC Cycle 09/2026');
      final mjpauSummaryT5 = viewModel.getFacultyMjpauSummary('Faculty of Education (FoE)', cycleCode: 'MJPAU Cycle 09/2026');

      expect(t5Case.stage, equals(GovernanceStage.mjpauApprovedAwaitingExecution));
      expect(t5Case.pgcMeetingRef, equals('Bil. 09/2026')); // Originating PGC provenance STILL retained!
      expect(t5Case.mjpauMeetingRef, equals('Bil. 09/2026'));
      expect(t5Case.mjpauDecisionSnapshot, isNotNull);
      expect(t5Case.mjpauDecisionSnapshot!.decision, equals('Diluluskan'));
      expect(t5Case.operationalHandoff, isNotNull);
      expect(t5Case.isEligibleForMjpauGateway, isFalse);

      print('=== [TRANSITION 4: MJPAU DELIBERATION & OPERATIONAL HANDOFF] ===');
      print('Case ID: ${t5Case.id}');
      print('Stage: ${t5Case.stage.name}');
      print('pgcMeetingRef: ${t5Case.pgcMeetingRef}');
      print('pgcOutcome: ${t5Case.pgcOutcome.label}');
      print('assignedCycleCode: ${t5Case.assignedCycleCode}');
      print('mjpauMeetingRef: ${t5Case.mjpauMeetingRef}');
      print('gateway eligibility: ${t5Case.isEligibleForMjpauGateway}');
      print('PGC meeting counter (Decisions Recorded): ${pgcSummaryT5.decisionRecordedCount}');
      print('MJPAU intake counter (FoE Eligible): ${mjpauSummaryT5.eligibleCasesCount}');
      print('Operational Handoff Package ID: ${t5Case.operationalHandoff?.id}');
    });
  });
}
