import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/applications/data/pgr12_1_uat_fixture.dart';
import 'package:orbit_platform/features/candidate/models/candidate_models.dart';
import 'package:orbit_platform/features/supervision/models/academic_profile_models.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/features/supervision/models/academic_rubric_models.dart';
import 'package:orbit_platform/features/supervision/models/supervisee_models.dart';
import 'package:orbit_platform/features/supervision/models/supervision_capacity_policy.dart';
import 'package:orbit_platform/features/supervision/views/assessor_examiner_workspace_view.dart';
import 'package:orbit_platform/features/supervision/views/widgets/correction_matrix_modal.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr09_1_chairperson_report_modal.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr09_examiner_report_modal.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr11_1_assessor_report_modal.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr11_2_chairperson_report_modal.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr12_1_supervisor_report_modal.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr12_2_supervisor_report_modal.dart';
import 'package:orbit_platform/features/supervision/views/academic_home_view.dart';
import 'package:orbit_platform/features/supervision/views/supervisor_workspace_view.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_file_service.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';

void main() {
  group('ORBIT V1 Wave 2 — Supervisor & Programme Director Core Tests', () {
    late ApplicationsViewModel viewModel;

    setUp(() {
      viewModel = ApplicationsViewModel();
    });

    test('1. Dynamic Supervisee Roster resolution for Main & Co-Supervisors', () {
      final hamzahSupervisees = viewModel.getDynamicSupervisees('Prof. Dr. Hamzah Ibrahim');
      expect(hamzahSupervisees, isNotEmpty);
      expect(hamzahSupervisees.any((s) => s.candidateId == 'CGS-2023-8819'), isTrue); // Ahmad Razak
      expect(hamzahSupervisees.any((s) => s.candidateId == 'CAND-8821'), isTrue); // Chong Mei Ling

      final norainiSupervisees = viewModel.getDynamicSupervisees('Assoc. Prof. Dr. Noraini Ahmad');
      expect(norainiSupervisees, isNotEmpty);
      expect(norainiSupervisees.any((s) => s.candidateId == 'CGS-2023-8819'), isTrue);
    });

    test('2. PGR01 Supervisor Nomination dynamically adds candidate to Supervisor Docket upon submission', () {
      final initialDocket = viewModel.getDynamicSupervisees('Prof. Dr. Hamzah Ibrahim');
      expect(initialDocket.any((s) => s.candidateId == 'CGS-2024-9102'), isFalse);

      // Nur Aisyah submits PGR01 nomination to Prof. Hamzah
      final app = viewModel.submitPgr01Nomination(
        candidateId: 'CGS-2024-9102',
        candidateName: 'Nur Aisyah binti Mohd Yusof',
        programme: 'Doctor of Philosophy (Business Administration)',
        faculty: 'Faculty of Business and Management',
        proposedResearchTitle: 'Artificial Intelligence Governance Framework for Malaysian Islamic Banking Institutions',
        proposedSupervisors: [
          const AcademicSupervisor(
            name: 'Prof. Dr. Hamzah Ibrahim',
            role: 'Main Supervisor',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            email: 'hamzah.ibrahim@oum.edu.my',
            qualification: 'PhD in Educational Leadership',
          ),
        ],
        candidateJustification: 'Prof Hamzah has extensive institutional governance leadership experience.',
      );

      expect(app.stage, equals(ApplicationStage.supervisorVerification));

      // Dynamic docket should now include Nur Aisyah as pendingAction
      final updatedDocket = viewModel.getDynamicSupervisees('Prof. Dr. Hamzah Ibrahim');
      expect(updatedDocket.any((s) => s.candidateId == 'CGS-2024-9102'), isTrue);

      final aisyahRecord = updatedDocket.firstWhere((s) => s.candidateId == 'CGS-2024-9102');
      expect(aisyahRecord.relationshipStatus, equals(SupervisionRelationshipStatus.pendingAction));

      // Supervisor accepts nomination
      viewModel.supervisorAcceptPgr01(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
      );

      final acceptedDocket = viewModel.getDynamicSupervisees('Prof. Dr. Hamzah Ibrahim');
      final acceptedAisyah = acceptedDocket.firstWhere((s) => s.candidateId == 'CGS-2024-9102');
      expect(acceptedAisyah.relationshipStatus, equals(SupervisionRelationshipStatus.active));
    });

    test('3. Non-destructive separate Correction Progress tracking (Proposal Defence & Viva Voce)', () {
      final records = viewModel.getAllCorrectionRecords();
      expect(records, isNotEmpty);

      // Proposal Defence Minor Correction (PGR11-3)
      final pdCorrection = records.firstWhere((r) => r.candidateId == 'CAND-8821');
      expect(pdCorrection.correctionType, equals(CorrectionStageType.proposalDefenceMinor));
      expect(pdCorrection.correctionType.formCode, equals('PGR11-3'));
      expect(pdCorrection.remainingDays, greaterThanOrEqualTo(0));

      // Viva Voce Minor Correction (PGR09-2)
      final vivaCorrection = records.firstWhere((r) => r.candidateId == 'CGS-2022-9011');
      expect(vivaCorrection.correctionType, equals(CorrectionStageType.vivaVoceMinor));
      expect(vivaCorrection.correctionType.formCode, equals('PGR09-2'));

      // Update correction progress without altering base research writing model
      viewModel.updateCorrectionProgress(
        candidateId: 'CAND-8821',
        completionPercentage: 85.0,
        isAmendedProposalUploaded: true,
        isSupervisorVerified: true,
        supervisorComments: 'Addressed all panel concerns regarding conceptual framework.',
      );

      final updatedPd = viewModel.getCorrectionRecordForCandidate('CAND-8821');
      expect(updatedPd, isNotNull);
      expect(updatedPd!.completionPercentage, equals(85.0));
      expect(updatedPd.isSupervisorVerified, isTrue);
      expect(updatedPd.isAmendedProposalUploaded, isTrue);
    });

    test('4. PGR03 4-Component Progress Verification (30/30/30/10 weighting)', () {
      const record = ProgressVerificationRecord(
        candidateId: 'CGS-2023-8819',
        semester: 'Semester 7',
        chapter1CandidatePercent: 100.0,
        chapter2CandidatePercent: 80.0,
        chapter3CandidatePercent: 70.0,
        formattingCandidatePercent: 50.0,
        chapter1SupervisorPercent: 100.0,
        chapter2SupervisorPercent: 75.0,
        chapter3SupervisorPercent: 65.0,
        formattingSupervisorPercent: 50.0,
        candidateNote: 'Draft ready for supervisor review',
        verificationStatus: ProgressVerificationStatus.submittedForVerification,
      );

      // Candidate overall: (100*0.3) + (80*0.3) + (70*0.3) + (50*0.1) = 30 + 24 + 21 + 5 = 80.0%
      expect(record.overallCandidatePercent, equals(80.0));

      // Supervisor overall: (100*0.3) + (75*0.3) + (65*0.3) + (50*0.1) = 30 + 22.5 + 19.5 + 5 = 77.0%
      expect(record.overallSupervisorPercent, equals(77.0));

      // Execute view model verification
      viewModel.verifyCandidateProgress(
        candidateId: 'CGS-2023-8819',
        chapter1Percent: 100.0,
        chapter2Percent: 75.0,
        chapter3Percent: 65.0,
        formattingPercent: 50.0,
        supervisorComment: 'Solid methodology. Finalise sampling instrumentation.',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        isApproved: true,
      );

      final verified = viewModel.getLatestProgressRecord('CGS-2023-8819');
      expect(verified, isNotNull);
      expect(verified!.verificationStatus, equals(ProgressVerificationStatus.verified));
      expect(verified.overallSupervisorPercent, equals(77.0));
    });

    test('5. Supervision Meeting scheduling, logging minutes, and action items', () {
      final initialMeetings = viewModel.getMeetingsForCandidate('CGS-2023-8819');
      expect(initialMeetings, isNotEmpty);

      // Schedule new meeting
      final meeting = viewModel.scheduleSupervisionMeeting(
        candidateId: 'CGS-2023-8819',
        candidateName: 'Ahmad Razak Bin Ismail',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        dateTime: DateTime.now().add(const Duration(days: 4)),
        format: 'Online (MS Teams)',
        agenda: 'Discussion on Chapter 3 statistical sampling framework',
        locationOrLink: 'https://teams.microsoft.com/l/meetup-join/oum-session-test',
      );

      expect(meeting.status, equals('Scheduled'));
      expect(meeting.agenda, contains('sampling framework'));

      // Log minutes & complete meeting
      viewModel.completeMeetingWithMinutes(
        meetingId: meeting.id,
        minutes: 'Agreed to adopt stratified random sampling across 5 school districts.',
        actionItems: [
          'Draft survey instrumentation questionnaire',
          'Submit ethics clearance form to OUM REC',
        ],
        nextMilestoneTarget: 'Submit Chapter 3 completed draft before next meeting.',
      );

      final completedMeetings = viewModel.getMeetingsForCandidate('CGS-2023-8819');
      final completed = completedMeetings.firstWhere((m) => m.id == meeting.id);
      expect(completed.status, equals('Completed'));
      expect(completed.minutes, isNotNull);
      expect(completed.actionItems.length, equals(2));
    });

    test('6. Academic Profile privacy transformers strictly protect PII', () {
      final profile = AcademicProfileRepository.getProfileByName('Prof. Dr. Hamzah Ibrahim');
      expect(profile.icOrPassportNumber, isNotNull);
      expect(profile.mobileNumber, isNotNull);
      expect(profile.paymentDetails, isNotNull);

      // Candidate Discovery View MUST mask/omit IC, mobile, and bank details
      final candidateView = profile.toCandidateDiscoveryView();
      expect(candidateView.icOrPassportNumber, isNull);
      expect(candidateView.mobileNumber, isNull);
      expect(candidateView.paymentDetails, isNull);
      expect(candidateView.fullName, equals('Hamzah Ibrahim'));
      expect(candidateView.displayNameWithTitle, equals('Prof. Dr. Hamzah Ibrahim'));
      expect(candidateView.isAvailableForNewSupervision, isTrue);

      // PGC Review View MUST omit bank details and private phone
      final pgcView = profile.toPgcSuitabilityView();
      expect(pgcView.paymentDetails, isNull);
      expect(pgcView.mobileNumber, isNull);
      expect(pgcView.icOrPassportNumber, isNull);

      // Admin View retains full operational data
      final adminView = profile.toAdminView();
      expect(adminView.icOrPassportNumber, isNotNull);
      expect(adminView.paymentDetails, isNotNull);
    });

    test('7. Supervisory Capacity Policy implements Authoritative Table 1 Limits', () {
      // Evaluate within limit (3 active for Professor max 50)
      final reportNormal = SupervisionCapacityPolicy.evaluate(
        rankOrName: 'Prof. Dr. Hamzah Ibrahim',
        activeCount: 3,
      );
      expect(reportNormal.status, equals(CapacityStatus.available));
      expect(reportNormal.maxCapacity, equals(50));
      expect(reportNormal.availableCapacity, equals(47));

      // Evaluate at limit (50 active)
      final reportFull = SupervisionCapacityPolicy.evaluate(
        rankOrName: 'Prof. Dr. Hamzah Ibrahim',
        activeCount: 50,
      );
      expect(reportFull.status, equals(CapacityStatus.atCapacity));
      expect(reportFull.availableCapacity, equals(0));

      // Evaluate exceeding limit (51 active)
      final reportExceed = SupervisionCapacityPolicy.evaluate(
        rankOrName: 'Prof. Dr. Hamzah Ibrahim',
        activeCount: 51,
      );
      expect(reportExceed.status, equals(CapacityStatus.exceedsCapacity));
      expect(reportExceed.availableCapacity, equals(-1));
    });

    test('8. Programme Director profiles exist across faculties with empty assignedProgrammes per authoritative rules', () {
      expect(InstitutionConfig.pdProfile.faculty, equals('Faculty of Education'));
      expect(InstitutionConfig.pdFbmProfile.faculty, equals('Faculty of Business and Management'));
      expect(InstitutionConfig.pdFtasProfile.faculty, equals('Faculty of Technology & Applied Sciences'));
      expect(InstitutionConfig.pdFsshProfile.faculty, equals('Faculty of Social Sciences & Humanities'));
      expect(InstitutionConfig.pdFcaProfile.faculty, equals('Faculty affiliation pending authoritative confirmation'));

      // Authoritative rule: prototype personas have assignedProgrammes = const []
      expect(InstitutionConfig.pdProfile.assignedProgrammes, isEmpty);
      expect(InstitutionConfig.pdFbmProfile.assignedProgrammes, isEmpty);
      expect(InstitutionConfig.pdFtasProfile.assignedProgrammes, isEmpty);
      expect(InstitutionConfig.pdFsshProfile.assignedProgrammes, isEmpty);
      expect(InstitutionConfig.pdFcaProfile.assignedProgrammes, isEmpty);
      expect(DoctoralProgrammeList.allProgrammes.length, equals(10));
    });

    test('9. Candidate Protection: Ahmad Razak & Nur Aisyah persona states remain intact', () {
      // Ahmad Razak: Proposal Stage (PhD Education, Sem 7)
      final ahmadApps = viewModel.getApplicationsForCandidate('CGS-2023-8819');
      expect(ahmadApps, isNotEmpty);
      expect(ahmadApps.any((a) => a.candidateId == 'CGS-2023-8819'), isTrue);

      // Nur Aisyah: Pre-Research Stage (PhD BA, Sem 1)
      final aisyahApps = viewModel.getApplicationsForCandidate('CGS-2024-9102');
      // Initially no appointed committee before PGR01
      final aisyahAppTypes = aisyahApps.map((a) => a.applicationType).toSet();
      expect(aisyahAppTypes.contains(ApplicationType.pgr12_1ProposalDefence), isFalse);
      expect(aisyahAppTypes.contains(ApplicationType.pgr12_2VivaVoce), isFalse);
    });

    test('10. Assessor / Examiner Conflict of Interest isolation, Reading Period and Honorarium standards', () {
      // Proposal Defence assessor reading period is 1 calendar month and honorarium is RM300
      expect(EvaluationType.proposalDefence.formCode, equals('PGR11-1'));
      expect(EvaluationType.proposalDefence.honorariumAmount, equals(300.0));

      // Viva Voce internal/external examiner reading period is 1 calendar month and honorarium is RM700
      expect(EvaluationType.vivaVoceInternal.formCode, equals('PGR09-1'));
      expect(EvaluationType.vivaVoceInternal.honorariumAmount, equals(700.0));
      expect(EvaluationType.vivaVoceExternal.formCode, equals('PGR09-1'));
      expect(EvaluationType.vivaVoceExternal.honorariumAmount, equals(700.0));

      // 1 Calendar Month calculation handles month ends correctly (e.g. 31 Jan -> 28 Feb in non-leap year)
      final jan31 = DateTime(2027, 1, 31);
      final dueFeb28 = AssessorExaminerWorkspaceView.calculateDueOneCalendarMonth(jan31);
      expect(dueFeb28.year, equals(2027));
      expect(dueFeb28.month, equals(2));
      expect(dueFeb28.day, equals(28));

      // Academic Isolation: Supervisor cannot examine own supervisees
      final hamzahSuperviseeIds = viewModel
          .getDynamicSupervisees('Prof. Dr. Hamzah Ibrahim')
          .map((s) => s.candidateId)
          .toSet();

      expect(hamzahSuperviseeIds.contains('CGS-2023-8819'), isTrue); // Ahmad Razak is Hamzah's supervisee
      expect(hamzahSuperviseeIds.contains('CAND-8821'), isTrue); // Chong Mei Ling is Hamzah's supervisee
      expect(hamzahSuperviseeIds.contains('CGS-2022-7712'), isTrue); // Siti Hajar is Hamzah's supervisee

      // Evaluating own candidate triggers supervisory COI
      const candidateToEvaluate = 'CGS-2023-8819';
      final isSupervisorConflict = hamzahSuperviseeIds.contains(candidateToEvaluate);
      expect(isSupervisorConflict, isTrue, reason: 'Supervisory COI must be detected when evaluating own supervisee');
    });

    test('11. Claim-driven, Entitlement-configured Honorarium Status & Governance Desk (9-Stage Lifecycle)', () {
      // Fetch claims for Prof. Hamzah
      final hamzahClaims = viewModel.getHonorariumClaimsForUser('Prof. Dr. Hamzah Ibrahim');
      expect(hamzahClaims, isNotEmpty);

      // Verify Claim CLM-2026-0012 (Ahmad Razak - Candidature-level record)
      final pdClaim = hamzahClaims.firstWhere((c) => c.claimId == 'CLM-2026-0012');
      expect(pdClaim.candidateId, equals('CGS-2023-8819'));
      expect(pdClaim.isPayableEntitlementConfigured, isTrue);
      expect(pdClaim.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
      expect(pdClaim.formattedAmount, equals('MYR 7500.00'));
      expect(pdClaim.phase1?.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
      expect(pdClaim.phase2?.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));

      // Trigger academic completion for Phase 1 (e.g. after PGR11-3 verification)
      viewModel.triggerAcademicCompletion(
        claimId: 'CLM-2026-0012',
        completedBy: 'Main Supervisor',
        remarks: 'PGR11-3 verification completed.',
        phase: 1,
      );
      var updated = viewModel.honorariumClaims.firstWhere((c) => c.claimId == 'CLM-2026-0012');
      expect(updated.workflowStatus, equals(SupervisorPaymentWorkflowStatus.readyForOumgcProcessing));
      expect(updated.phase1?.workflowStatus, equals(SupervisorPaymentWorkflowStatus.readyForOumgcProcessing));

      // Advance payment workflow: OUMGC Processing -> Faculty Endorsement -> Director Approval -> Submitted to Finance
      viewModel.advancePaymentWorkflow(
        claimId: 'CLM-2026-0012',
        newStatus: SupervisorPaymentWorkflowStatus.oumgcProcessing,
        actor: 'Staff A (OUMGC)',
        role: 'OUMGC Officer',
      );
      updated = viewModel.honorariumClaims.firstWhere((c) => c.claimId == 'CLM-2026-0012');
      expect(updated.workflowStatus, equals(SupervisorPaymentWorkflowStatus.oumgcProcessing));

      viewModel.advancePaymentWorkflow(
        claimId: 'CLM-2026-0012',
        newStatus: SupervisorPaymentWorkflowStatus.facultyBudgetEndorsed,
        actor: 'Prof. Dr. Faculty Dean',
        role: 'Faculty Dean',
      );
      updated = viewModel.honorariumClaims.firstWhere((c) => c.claimId == 'CLM-2026-0012');
      expect(updated.workflowStatus, equals(SupervisorPaymentWorkflowStatus.facultyBudgetEndorsed));

      viewModel.advancePaymentWorkflow(
        claimId: 'CLM-2026-0012',
        newStatus: SupervisorPaymentWorkflowStatus.directorOumgcApproved,
        actor: 'Director OUMGC',
        role: 'Director',
      );
      updated = viewModel.honorariumClaims.firstWhere((c) => c.claimId == 'CLM-2026-0012');
      expect(updated.workflowStatus, equals(SupervisorPaymentWorkflowStatus.directorOumgcApproved));

      // Advance to Submitted to Finance
      viewModel.advancePaymentWorkflow(
        claimId: 'CLM-2026-0012',
        newStatus: SupervisorPaymentWorkflowStatus.submittedToFinance,
        actor: 'Finance Liaison',
        role: 'OUMGC Finance Desk',
        batchReference: 'FIN-BATCH-2026-0922',
      );
      updated = viewModel.honorariumClaims.firstWhere((c) => c.claimId == 'CLM-2026-0012');
      expect(updated.workflowStatus, equals(SupervisorPaymentWorkflowStatus.submittedToFinance));
      expect(updated.financeReference, equals('FIN-BATCH-2026-0922'));
      expect(updated.financeAgeingDisplay, contains('Submitted to Finance'));

      // Non-entitled unconfigured claim scenario
      final unconfiguredClaim = viewModel.honorariumClaims.firstWhere((c) => c.claimId == 'CLM-2026-0099');
      expect(unconfiguredClaim.isPayableEntitlementConfigured, isFalse);
      expect(unconfiguredClaim.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
    });

    test('12. Proposal Defence (13 criteria) vs Viva Voce (15 criteria) Rubric dimension & scoring fidelity', () {
      final pdRubric = OumRubricTemplates.proposalDefenseQuantitative;
      expect(pdRubric.criteria.length, equals(13));
      final pdTotalWeight = pdRubric.criteria.fold(0.0, (sum, c) => sum + c.weight);
      expect(pdTotalWeight, equals(25.0));
      expect(pdRubric.maxPossibleScore, equals(100.0));

      final vvRubric = OumRubricTemplates.vivaVoceQuantitative;
      expect(vvRubric.criteria.length, equals(15));
      final vvTotalWeight = vvRubric.criteria.fold(0.0, (sum, c) => sum + c.weight);
      expect(vvTotalWeight, equals(25.0));
      expect(vvRubric.maxPossibleScore, equals(100.0));

      // Viva unique criteria: Data Analysis (wt 3.0) and Discussion & Conclusion (wt 3.0)
      expect(vvRubric.criteria.any((c) => c.name == 'DATA ANALYSIS' && c.weight == 3.0), isTrue);
      expect(vvRubric.criteria.any((c) => c.name == 'DISCUSSION & CONCLUSION' && c.weight == 3.0), isTrue);
      expect(pdRubric.criteria.any((c) => c.name == 'DATA ANALYSIS'), isFalse);

      // Qualitative Rubric (30 dimensions)
      final qrRubric = OumRubricTemplates.qualitativeResearch;
      expect(qrRubric.criteria.length, equals(30));
    });

    test('13. Individual Academic Reports: PGR12-1 (6 sections, no Turnitin), PGR12-2 (7 sections), PGR11-1 (8 sections), PGR09 (6 sections)', () {
      // PGR12-1 Supervisor Report (Proposal)
      final pgr12_1 = Pgr12_1SupervisorReport(
        id: 'PGR12-1-001',
        applicationId: 'APP-001',
        candidateId: 'CGS-2023-8819',
        candidateName: 'Ahmad Razak Bin Ismail',
        programme: 'Doctor of Business Administration (DBA)',
        learningCentre: 'Main Campus',
        icPassportNumber: '880112-14-5589',
        intake: 'May 2023',
        currentSemester: 'Semester 4',
        researchTitle: 'Strategic Agility in Malaysian SMEs',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Technology & Applied Sciences',
        certification: Pgr12_1ReadinessCertification.satisfactoryReady,
      );
      expect(pgr12_1.certification.code, equals(1));
      expect(pgr12_1.isDraft, isTrue);

      // PGR12-2 Supervisor Report (Thesis/Viva)
      final pgr12_2 = Pgr12_2SupervisorReport(
        id: 'PGR12-2-001',
        applicationId: 'APP-002',
        candidateId: 'CGS-2021-5544',
        candidateName: 'Kavitha A/P Muniandy',
        programme: 'PhD Business Administration',
        learningCentre: 'Main Campus',
        icPassportNumber: '850320-10-5231',
        intake: 'Jan 2021',
        currentSemester: 'Semester 8',
        researchTitle: 'FinTech Adoption in ASEAN',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Technology & Applied Sciences',
      );
      expect(pgr12_2.certification.code, equals(1));

      // PGR11-1 Assessor Report (PD)
      final pgr11_1 = Pgr11_1AssessorReport(
        id: 'PGR11-1-001',
        assessorId: 'ASM-001',
        assessorName: 'Prof. Dr. Siti Aminah',
        assessorAffiliation: 'Universiti Malaya',
        candidateId: 'CGS-2023-8819',
        candidateName: 'Ahmad Razak',
        programme: 'DBA',
        learningCentre: 'Main Campus',
        intake: 'May 2023',
        researchTitle: 'Strategic Agility in Malaysian SMEs',
        result: Pgr11_1AssessmentResult.passedWithMinorCorrections,
      );
      expect(pgr11_1.result.timeframeMonths, equals(3));

      // PGR09 Examiner Report (Viva)
      final pgr09 = Pgr09ExaminerReport(
        id: 'PGR09-001',
        examinerId: 'EXM-001',
        examinerName: 'Prof. Dr. Wong',
        examinerAffiliation: 'USM',
        candidateId: 'CGS-2021-5544',
        candidateName: 'Kavitha',
        programme: 'PhD',
        thesisTitle: 'FinTech Adoption in ASEAN',
        recommendation: Pgr09Recommendation.acceptableWithMinorCorrections,
      );
      expect(pgr09.recommendation.grade, equals('Good'));
    });

    test('14. Session Governance & Panel Consensus: PGR11-2 (PD Chairperson) and PGR09-1 (Viva Chairperson)', () {
      final pgr11_2 = Pgr11_2ChairpersonReport(
        id: 'PGR11-2-001',
        chairpersonName: 'Assoc. Prof. Dr. Noraini Ahmad',
        candidateId: 'CGS-2023-8819',
        candidateName: 'Ahmad Razak',
        programme: 'DBA',
        originalTitle: 'Strategic Agility in Malaysian SMEs',
        sessionDate: DateTime(2026, 7, 22),
        agreedResult: Pgr11_1AssessmentResult.passedWithMinorCorrections,
      );
      expect(pgr11_2.isFinalised, isTrue);
      expect(pgr11_2.agreedResult.timeframeMonths, equals(3));

      final pgr09_1 = Pgr09_1ChairpersonReport(
        id: 'PGR09-1-001',
        chairpersonName: 'Prof. Dr. Rosli Ismail',
        candidateId: 'CGS-2021-5544',
        candidateName: 'Kavitha',
        programme: 'PhD',
        fieldOfStudy: 'Banking & Finance',
        cluster: 'Business Cluster',
        originalTitle: 'FinTech Adoption in ASEAN',
        sessionDate: DateTime(2026, 7, 28),
        agreedRecommendation: Pgr09Recommendation.acceptableWithMinorCorrections,
      );
      expect(pgr09_1.agreedRecommendation.grade, equals('Good'));
    });

    test('15. Candidate Correction Matrix (PGR11-3 & PGR09-2) and Lifecycle Rules (No Correction / Minor / Major / Resubmission)', () {
      // Correction item traceability
      final item = CorrectionItem(
        id: 'item-1',
        itemNumber: 1,
        sourceFeedback: 'Elaborate on theoretical gap',
        sourceAssessorOrExaminerName: 'Assessor 1',
        candidateAmendment: 'Added theoretical framework in Section 1.3',
        pageNumber: 'pp. 14-17',
        supervisorComment: 'Verified.',
        isSupervisorVerified: true,
        reviewerCompliance: ReviewerComplianceStatus.complied,
      );
      expect(item.reviewerCompliance, equals(ReviewerComplianceStatus.complied));
      expect(item.isSupervisorVerified, isTrue);

      // PGR11-3 matrix
      final pgr11_3Record = CorrectionProgressRecord(
        candidateId: 'CAND-8821',
        correctionType: CorrectionStageType.proposalDefenceMinor,
        outcomeRecordedDate: DateTime.now().subtract(const Duration(days: 10)),
        submissionDeadline: DateTime.now().add(const Duration(days: 80)),
        correctionReportTitle: 'Proposal Defence Corrections',
        completionPercentage: 80.0,
        isAmendedProposalUploaded: true,
        isReviewerEndorsed: false,
        isSupervisorVerified: true,
        items: [item],
      );
      expect(pgr11_3Record.correctionType.formCode, equals('PGR11-3'));
      expect(pgr11_3Record.items.length, equals(1));

      // PGR09-2 matrix
      final pgr09_2Record = CorrectionProgressRecord(
        candidateId: 'CGS-2022-9011',
        correctionType: CorrectionStageType.vivaVoceMinor,
        outcomeRecordedDate: DateTime.now().subtract(const Duration(days: 5)),
        submissionDeadline: DateTime.now().add(const Duration(days: 85)),
        correctionReportTitle: 'Post-Viva Corrections',
        completionPercentage: 90.0,
        isAmendedProposalUploaded: true,
        isReviewerEndorsed: false,
        isSupervisorVerified: true,
        items: [item],
      );
      expect(pgr09_2Record.correctionType.formCode, equals('PGR09-2'));
    });

    test('16. Research Ethics Application Form Catalogued Reference Model', () {
      const ethicsRecord = ResearchEthicsApplicationRecord(
        id: 'ETHICS-001',
        candidateId: 'CGS-2023-8819',
        candidateName: 'Ahmad Razak Bin Ismail',
        projectTitle: 'Strategic Agility in Malaysian SMEs',
        programme: 'Doctor of Business Administration (DBA)',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
      );

      expect(ethicsRecord.supervisorChecklistCompleted, isTrue);
      expect(ethicsRecord.subjectsProfileRisk, equals(EthicsRiskLevel.minimal));
      expect(ethicsRecord.recDecision, equals(EthicsDecision.approvedWithMinor));
      expect(ethicsRecord.status, contains('Reference Catalogued'));
    });

    test('17. Finance Batch CSV/XLSX Reconciliation and Manual Confirmation Fallback', () {
      // Reconcile batch containing CLM-2026-0008 (Siti Hajar), CLM-2026-0012 (Ahmad Razak), and an unknown claim
      final batchRecords = [
        FinanceReconciliationRecord(
          claimId: 'CLM-2026-0008',
          payeeName: 'Prof. Dr. Hamzah Ibrahim',
          amount: 5500.00,
          paymentDate: DateTime(2026, 9, 20),
          financeReference: 'EFT-REC-2026-0920-1',
          outcome: ReconciliationOutcome.matched,
        ),
        FinanceReconciliationRecord(
          claimId: 'CLM-2026-0012',
          payeeName: 'Prof. Dr. Hamzah Ibrahim',
          amount: 2000.00,
          paymentDate: DateTime(2026, 9, 20),
          financeReference: 'EFT-REC-2026-0920-2',
          outcome: ReconciliationOutcome.matched,
        ),
        FinanceReconciliationRecord(
          claimId: 'CLM-UNKNOWN-404',
          payeeName: 'Unregistered Payee',
          amount: 800.00,
          paymentDate: DateTime(2026, 9, 20),
          financeReference: 'EFT-REC-2026-0920-3',
          outcome: ReconciliationOutcome.unmatched,
        ),
      ];

      final batchResult = viewModel.reconcileFinancePaymentBatch(
        records: batchRecords,
        actor: 'Finance Reconciliation Agent',
      );

      expect(batchResult.totalRows, equals(3));
      expect(batchResult.matchedCount, equals(2));
      expect(batchResult.unmatchedCount, equals(1));

      final updatedClaim8 = viewModel.honorariumClaims.firstWhere((c) => c.claimId == 'CLM-2026-0008');
      expect(updatedClaim8.workflowStatus, equals(SupervisorPaymentWorkflowStatus.paid));
      expect(updatedClaim8.paymentVoucherNumber, equals('EFT-REC-2026-0920-1'));

      // Manual confirmation fallback test
      viewModel.manualConfirmPayment(
        claimId: 'CLM-2026-0021',
        paymentReference: 'PV-MANUAL-77881',
        paymentDate: DateTime(2026, 9, 21),
        actor: 'Staff A (OUMGC)',
        remarks: 'Manual bank transmission advice verified.',
        amountPaid: 800.00,
      );

      final manualClaim = viewModel.honorariumClaims.firstWhere((c) => c.claimId == 'CLM-2026-0021');
      expect(manualClaim.workflowStatus, equals(SupervisorPaymentWorkflowStatus.paid));
      expect(manualClaim.paymentVoucherNumber, equals('PV-MANUAL-77881'));
      expect(manualClaim.configuredAmount, equals(800.00));
    });

    test('18. Academic Completion Triggers (Claim-Driven, Entitlement-Governed)', () {
      // Trigger academic completion for CLM-2026-0015
      viewModel.triggerAcademicCompletion(
        claimId: 'CLM-2026-0015',
        completedBy: 'Assoc. Prof. Dr. Noraini Ahmad',
        remarks: 'PGR12-1 co-supervisor review completed.',
      );

      final claim15 = viewModel.honorariumClaims.firstWhere((c) => c.claimId == 'CLM-2026-0015');
      expect(claim15.workflowStatus, equals(SupervisorPaymentWorkflowStatus.readyForOumgcProcessing));
      expect(claim15.academicCompletedDate, isNotNull);

      // Attempting to trigger completion on non-entitled claim does not create entitlement
      viewModel.triggerAcademicCompletion(
        claimId: 'CLM-2026-0099',
        completedBy: 'System User',
      );
      final claim99 = viewModel.honorariumClaims.firstWhere((c) => c.claimId == 'CLM-2026-0099');
      expect(claim99.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
    });

    test('19. Master of Nursing Data Integrity & V1 Doctoral Scope Isolation', () {
      // 1. Authoritative application store retains genuine Master of Nursing candidate
      final allApps = viewModel.applications;
      final masterApp = allApps.where((a) => a.programme == 'Master of Nursing').firstOrNull;
      expect(masterApp, isNotNull, reason: 'Authoritative data store MUST NOT mutate genuine Master of Nursing candidate into Doctor of Nursing.');
      expect(masterApp!.candidateName, equals('Grace Wong Ling'));
      expect(masterApp.faculty, equals('Faculty of Technology & Applied Sciences'));

      // 2. Doctoral-only workspaces must strictly exclude Master of Nursing
      final supervisees = viewModel.getDynamicSupervisees('Prof. Dr. Hamzah Ibrahim');
      for (final s in supervisees) {
        expect(s.programme.toLowerCase(), isNot(contains('master')),
            reason: 'Doctoral workspace query filter must exclude Master\'s programmes');
        expect(s.programme.toLowerCase(), anyOf(contains('doctor'), contains('phd'), contains('dba'), contains('edd')));
      }
    });

    test('20. Contextual Candidate Supervisory Workbench (3-Party & 2-Party Private Messaging)', () {
      // Retrieve initial messages for Ahmad Razak
      final threeParty = viewModel.getSupervisoryMessages('CGS-2023-8819', privateCoSupervisorOnly: false);
      expect(threeParty.length, greaterThanOrEqualTo(3));
      expect(threeParty.any((m) => m.senderRole == 'Candidate'), isTrue);

      final privateChat = viewModel.getSupervisoryMessages('CGS-2023-8819', privateCoSupervisorOnly: true);
      expect(privateChat.length, greaterThanOrEqualTo(2));
      for (final msg in privateChat) {
        expect(msg.channelType, equals('two_party_supervisors_private'));
        expect(msg.senderRole, isNot('Candidate'));
      }

      // Send new message in 3-party channel
      viewModel.sendSupervisoryMessage(
        candidateId: 'CGS-2023-8819',
        channelType: 'three_party_candidate',
        senderName: 'Prof. Dr. Hamzah Ibrahim',
        senderRole: 'Main Supervisor',
        body: 'Please ensure the revised instruments are uploaded before Friday.',
      );

      final updatedThreeParty = viewModel.getSupervisoryMessages('CGS-2023-8819', privateCoSupervisorOnly: false);
      expect(updatedThreeParty.last.body, contains('uploaded before Friday'));
    });

    test('21. Task-Bound Deadline Extension Request Workflow', () {
      final initialExtensions = viewModel.getDeadlineExtensions('CAND-8821');
      expect(initialExtensions, isNotEmpty);
      expect(initialExtensions.first.taskName, contains('PGR11-3'));

      // Submit new extension request
      viewModel.requestDeadlineExtension(
        candidateId: 'CGS-2023-8819',
        taskName: 'PGR12-1 Proposal Defence Readiness Endorsement',
        originalDeadline: DateTime(2026, 10, 15),
        requestedDurationDays: 30,
        proposedDeadline: DateTime(2026, 11, 14),
        reason: 'Candidate recovering from medical procedure with approved hospital memo.',
        requestedBy: 'Prof. Dr. Hamzah Ibrahim (Main Supervisor)',
        supportingDocumentName: 'Medical_Leave_Endorsement.pdf',
      );

      final ahmadExtensions = viewModel.getDeadlineExtensions('CGS-2023-8819');
      expect(ahmadExtensions, isNotEmpty);
      expect(ahmadExtensions.first.requestedDurationDays, equals(30));
      expect(ahmadExtensions.first.status, contains('Under Review'));
      expect(ahmadExtensions.first.supportingDocumentName, equals('Medical_Leave_Endorsement.pdf'));
    });
  });

  group('ORBIT V1 Wave 2R — UAT Governance, RBAC & Payment Reconciliation Tests', () {
    late ApplicationsViewModel viewModel;

    setUp(() {
      viewModel = ApplicationsViewModel();
    });

    testWidgets('22. (Gov 1) Supervisor cannot submit PGR11-1 (read-only inspection)', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final report = Pgr11_1AssessorReport(
        id: 'PGR11-1-TEST',
        assessorId: 'STAFF-8819',
        assessorName: 'Prof. Dr. Hamzah Ibrahim',
        assessorAffiliation: 'Faculty of Education',
        candidateId: 'CGS-2023-8819',
        candidateName: 'Ahmad Razak Bin Ismail',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'KL Learning Centre',
        intake: 'May 2023',
        researchTitle: 'Transformational Leadership',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr11_1AssessorReportModal(
              report: report,
              isReadOnly: true,
            ),
          ),
        ),
      );

      // Verify read-only inspection banner is present
      expect(find.text('READ-ONLY INSPECTION (VIEW ONLY)'), findsOneWidget);
      // Verify submit button is not present
      expect(find.text('Submit Official PGR11-1 Assessor Report'), findsNothing);
    });

    testWidgets('23. (Gov 2) Supervisor cannot submit PGR09 (read-only inspection)', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final report = Pgr09ExaminerReport(
        id: 'PGR09-TEST',
        examinerId: 'STAFF-8819',
        examinerName: 'Prof. Dr. Hamzah Ibrahim',
        examinerAffiliation: 'Faculty of Education',
        candidateId: 'CGS-2022-7712',
        candidateName: 'Siti Hajar binti Osman',
        programme: 'Doctor of Philosophy (Education)',
        thesisTitle: 'STEM Education',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr09ExaminerReportModal(
              report: report,
              isReadOnly: true,
            ),
          ),
        ),
      );

      expect(find.text('READ-ONLY INSPECTION (VIEW ONLY)'), findsOneWidget);
      expect(find.text('Submit Official PGR09 Examiner Report'), findsNothing);
    });

    testWidgets('24. (Gov 3) Supervisor cannot finalise PGR11-2 (read-only inspection)', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final report = Pgr11_2ChairpersonReport(
        id: 'PGR11-2-TEST',
        chairpersonName: 'Prof. Dr. Hamzah Ibrahim',
        candidateId: 'CGS-2023-8819',
        candidateName: 'Ahmad Razak Bin Ismail',
        programme: 'Doctor of Philosophy (Education)',
        originalTitle: 'Transformational Leadership',
        sessionDate: DateTime(2026, 9, 15),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr11_2ChairpersonReportModal(
              report: report,
              isReadOnly: true,
            ),
          ),
        ),
      );

      expect(find.text('READ-ONLY INSPECTION (VIEW ONLY)'), findsOneWidget);
      expect(find.text('Finalise & Submit Official PGR11-2 PD Report'), findsNothing);
    });

    testWidgets('25. (Gov 4) Supervisor cannot finalise PGR09-1 (read-only inspection)', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final report = Pgr09_1ChairpersonReport(
        id: 'PGR09-1-TEST',
        chairpersonName: 'Prof. Dr. Hamzah Ibrahim',
        candidateId: 'CGS-2022-7712',
        candidateName: 'Siti Hajar binti Osman',
        programme: 'Doctor of Philosophy (Education)',
        fieldOfStudy: 'Education',
        cluster: 'Social Sciences',
        originalTitle: 'STEM Education',
        sessionDate: DateTime(2026, 9, 15),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr09_1ChairpersonReportModal(
              report: report,
              isReadOnly: true,
            ),
          ),
        ),
      );

      expect(find.text('READ-ONLY INSPECTION (VIEW ONLY)'), findsOneWidget);
      expect(find.text('Finalise & Submit Official PGR09-1 Viva Report'), findsNothing);
    });

    testWidgets('26. (Gov 5) Supervisor cannot modify Reviewer compliance in PGR11-3 / PGR09-2', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final record = CorrectionProgressRecord(
        candidateId: 'CAND-8821',
        correctionType: CorrectionStageType.proposalDefenceMinor,
        outcomeRecordedDate: DateTime(2026, 8, 15),
        submissionDeadline: DateTime(2026, 11, 15),
        correctionReportTitle: 'Proposal Defence Corrections',
        completionPercentage: 80.0,
        isAmendedProposalUploaded: true,
        isReviewerEndorsed: false,
        isSupervisorVerified: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CorrectionMatrixModal(
              record: record,
              candidateName: 'Chong Mei Ling',
              candidateMatric: 'CAND-8821',
              programme: 'Doctor of Philosophy (Education)',
              researchTitle: 'Gamified Assessment Models in Malaysian Secondary Science Classrooms',
              isSupervisorView: true,
            ),
          ),
        ),
      );

      // Verify modal renders with supervisor view mode
      expect(find.textContaining('PROPOSAL CORRECTION REPORT'), findsWidgets);
      expect(find.text('Supervisor Verification'), findsWidgets);
    });

    test('27. (Gov 6) Academic user sees only own payment claims', () {
      final hamzahClaims = viewModel.getHonorariumClaimsForUser('Prof. Dr. Hamzah Ibrahim');
      for (final claim in hamzahClaims) {
        expect(claim.payeeName, contains('Hamzah'));
      }

      final norainiClaims = viewModel.getHonorariumClaimsForUser('Assoc. Prof. Dr. Noraini Ahmad');
      for (final claim in norainiClaims) {
        expect(claim.payeeName, contains('Noraini'));
      }
    });

    test('28. (Gov 7) Finance unconfigured amount handling', () {
      const nonEntitledClaim = HonorariumClaimRecord(
        claimId: 'TEST-01',
        payeeName: 'Dr. Test',
        payeeId: 'STAFF-1',
        payeeRole: 'Main Supervisor',
        candidateId: 'C1',
        candidateName: 'Candidate 1',
        programme: 'PhD',
        milestoneStage: AcademicMilestoneStage.proposalDefenceSupervisor,
        isPayableEntitlementConfigured: false,
        triggerEventDescription: 'Test',
      );
      expect(nonEntitledClaim.formattedAmount, equals('Not Entitled'));

      const unconfiguredAmountClaim = HonorariumClaimRecord(
        claimId: 'TEST-02',
        payeeName: 'Dr. Test',
        payeeId: 'STAFF-1',
        payeeRole: 'Main Supervisor',
        candidateId: 'C2',
        candidateName: 'Candidate 2',
        programme: 'PhD',
        milestoneStage: AcademicMilestoneStage.proposalDefenceSupervisor,
        isPayableEntitlementConfigured: true,
        configuredAmount: null,
        triggerEventDescription: 'Test',
      );
      expect(unconfiguredAmountClaim.formattedAmount, equals('Amount not configured'));

      const configuredClaim = HonorariumClaimRecord(
        claimId: 'TEST-03',
        payeeName: 'Dr. Test',
        payeeId: 'STAFF-1',
        payeeRole: 'Main Supervisor',
        candidateId: 'C3',
        candidateName: 'Candidate 3',
        programme: 'PhD',
        milestoneStage: AcademicMilestoneStage.proposalDefenceSupervisor,
        isPayableEntitlementConfigured: true,
        configuredAmount: 500.0,
        triggerEventDescription: 'Test',
      );
      expect(configuredClaim.formattedAmount, equals('MYR 500.00'));
    });

    test('29. (Gov 8) PGR12-1 does not trigger Supervisor payable completion', () {
      final initialClaim = viewModel.honorariumClaims.firstWhere((c) => c.claimId == 'CLM-2026-0012');
      expect(initialClaim.triggerEventDescription, contains('PGR11-3'));
      expect(initialClaim.triggerEventDescription, isNot(contains('PGR12-1')));
    });

    test('30. (Gov 9) PGR12-2 does not trigger Supervisor payable completion', () {
      final initialClaim = viewModel.honorariumClaims.firstWhere((c) => c.claimId == 'CLM-2026-0008');
      expect(initialClaim.triggerEventDescription, contains('PGR09-2'));
      expect(initialClaim.triggerEventDescription, isNot(contains('PGR12-2')));
    });

    test('31. (Gov 10) PGR11-3 verification satisfies Supervisor PD academic-completion condition for configured claim', () {
      final beforeClaim = viewModel.honorariumClaims.firstWhere((c) => c.claimId == 'CLM-2026-0012');
      expect(beforeClaim.milestoneStage, equals(AcademicMilestoneStage.doctoralSupervision));
      expect(beforeClaim.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));

      // Update correction progress with supervisor sign-off
      viewModel.updateCorrectionProgress(
        correction: CorrectionProgressRecord(
          candidateId: 'CGS-2023-8819',
          correctionType: CorrectionStageType.proposalDefenceMinor,
          outcomeRecordedDate: DateTime.now().subtract(const Duration(days: 20)),
          submissionDeadline: DateTime.now().add(const Duration(days: 60)),
          correctionReportTitle: 'Proposal Defence Corrections',
          completionPercentage: 100.0,
          isAmendedProposalUploaded: true,
          isReviewerEndorsed: true,
          isSupervisorVerified: true,
        ),
      );

      final afterClaim = viewModel.honorariumClaims.firstWhere((c) => c.claimId == 'CLM-2026-0012');
      expect(afterClaim.workflowStatus, equals(SupervisorPaymentWorkflowStatus.readyForOumgcProcessing));
      expect(afterClaim.phase1?.workflowStatus, equals(SupervisorPaymentWorkflowStatus.readyForOumgcProcessing));
    });

    test('32. (Gov 11) PGR09-2 verification satisfies Supervisor Viva academic-completion condition for configured claim', () {
      final beforeClaim = viewModel.honorariumClaims.firstWhere((c) => c.claimId == 'CLM-2026-0008');
      expect(beforeClaim.milestoneStage, equals(AcademicMilestoneStage.doctoralSupervision));
      expect(beforeClaim.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));

      viewModel.updateCorrectionProgress(
        correction: CorrectionProgressRecord(
          candidateId: 'CGS-2022-7712',
          correctionType: CorrectionStageType.vivaVoceMinor,
          outcomeRecordedDate: DateTime.now().subtract(const Duration(days: 10)),
          submissionDeadline: DateTime.now().add(const Duration(days: 80)),
          correctionReportTitle: 'Post-Viva Thesis Corrections',
          completionPercentage: 100.0,
          isAmendedProposalUploaded: true,
          isReviewerEndorsed: true,
          isSupervisorVerified: true,
        ),
      );

      final afterClaim = viewModel.honorariumClaims.firstWhere((c) => c.claimId == 'CLM-2026-0008');
      expect(afterClaim.workflowStatus, equals(SupervisorPaymentWorkflowStatus.readyForOumgcProcessing));
      expect(afterClaim.phase2?.workflowStatus, equals(SupervisorPaymentWorkflowStatus.readyForOumgcProcessing));
    });

    test('33. (Gov 12) Viva No Correction / Accepted Without Modification triggers Phase 2 Supervisor payment immediately upon official recording', () {
      final candidateId = 'CGS-2022-7712'; // Siti Hajar
      viewModel.recordOfficialVivaOutcome(
        candidateId: candidateId,
        recommendation: Pgr09Recommendation.acceptableWithoutCorrections,
        recordedBy: 'Prof. Dr. Chairperson',
        remarks: 'Official Viva outcome: Accepted Without Modification.',
      );

      final claim = viewModel.honorariumClaims.firstWhere(
        (c) => c.candidateId == candidateId && c.milestoneStage == AcademicMilestoneStage.doctoralSupervision,
      );
      expect(claim.workflowStatus, equals(SupervisorPaymentWorkflowStatus.readyForOumgcProcessing));
      expect(claim.phase2?.workflowStatus, equals(SupervisorPaymentWorkflowStatus.readyForOumgcProcessing));
    });

    test('34. (Gov 13) DueDateAlertState helper computes accurate urgency states', () {
      final now = DateTime.now();
      expect(calculateDueDateAlertState(now.subtract(const Duration(days: 1))), equals(DueDateAlertState.overdue));
      expect(calculateDueDateAlertState(now.add(const Duration(days: 3))), equals(DueDateAlertState.approachingSoon));
      expect(calculateDueDateAlertState(now.add(const Duration(days: 30))), equals(DueDateAlertState.onTrack));
    });

    test('35. (Gov 14) Extension submission does not automatically alter official deadline', () {
      final originalDeadline = DateTime(2026, 11, 15);
      viewModel.requestDeadlineExtension(
        candidateId: 'CAND-8821',
        taskName: 'PGR11-3 Proposal Defence Corrections',
        originalDeadline: originalDeadline,
        requestedDurationDays: 30,
        proposedDeadline: originalDeadline.add(const Duration(days: 30)),
        reason: 'Laboratory testing delays',
        requestedBy: 'Prof. Dr. Hamzah Ibrahim',
      );

      final extensions = viewModel.getDeadlineExtensions('CAND-8821');
      expect(extensions.last.status, equals('Submitted / Under Review'));
      expect(extensions.last.originalDeadline, equals(originalDeadline));

      // Authoritative correction record retains original submissionDeadline until formal faculty approval
      final corr = viewModel.getCorrectionProgress('CAND-8821');
      expect(corr?.submissionDeadline, equals(DateTime(2026, 11, 15)));
    });

    test('36. (Gov 15) Each candidate stage resolves correct Candidate Supervisory Workbench actions', () {
      final supervisees = viewModel.getDynamicSupervisees('Prof. Dr. Hamzah Ibrahim');

      // Proposal Stage
      final ahmad = supervisees.firstWhere((s) => s.candidateId == 'CGS-2023-8819');
      expect(ahmad.currentStage, contains('Proposal'));

      // Post-Proposal Defence Correction Stage
      final chong = supervisees.firstWhere((s) => s.candidateId == 'CAND-8821');
      expect(chong.currentStage, contains('Correction'));

      // Viva Voce Stage
      final siti = supervisees.firstWhere((s) => s.candidateId == 'CGS-2022-7712');
      expect(siti.currentStage, contains('Viva'));
    });

    test('37. (UAT Gov 1) Academic Faculty Architecture and authentic primary faculty vs cross-faculty coverage', () {
      final profile = AcademicProfileRepository.getProfileByName('Prof. Dr. Hamzah Ibrahim');
      expect(profile.primaryHomeFaculty, equals('Faculty of Education'));
      expect(profile.authenticPrimaryFaculty, equals('Faculty of Education'));
      expect(profile.facultyCoverage, contains('Faculty of Education'));
      expect(profile.eligibleProgrammes, contains('Doctor of Philosophy (Education)'));

      // Dynamic Supervisees for Hamzah are strictly 4 active doctoral supervisees
      final supervisees = viewModel.getDynamicSupervisees('Prof. Dr. Hamzah Ibrahim');
      expect(supervisees.length, equals(4));
      final candidateIds = supervisees.map((s) => s.candidateId).toSet();
      expect(candidateIds, equals({'CGS-2023-8819', 'CAND-8821', 'CGS-2022-9011', 'CGS-2022-7712'}));
    });

    test('38. (UAT Gov 2) Scoped Endorsement Queues exclude unrelated candidates and post-viva correction candidates', () {
      final pdQueue = viewModel.getPdEndorsementQueueForSupervisor('Prof. Dr. Hamzah Ibrahim');
      // Must only contain assigned active supervisees awaiting PD endorsement
      for (final app in pdQueue) {
        expect(app.applicationType, equals(ApplicationType.pgr12_1ProposalDefence));
        expect(app.candidateName, isNotEmpty);
      }

      final vivaQueue = viewModel.getVivaEndorsementQueueForSupervisor('Prof. Dr. Hamzah Ibrahim');
      // Siti Hajar has unrecorded actual word count and is in draft / action required, so she must NOT appear in the actionable viva endorsement queue
      final candidateNamesInVivaQueue = vivaQueue.map((a) => a.candidateName).toList();
      expect(candidateNamesInVivaQueue.any((n) => n.toLowerCase().contains('siti hajar')), isFalse);
      expect(candidateNamesInVivaQueue.any((n) => n.toLowerCase().contains('kavitha')), isFalse);
    });

    test('39. (UAT Gov 3) PGR12-1 External Assessor Nomination and qualitative evaluation retention', () {
      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-TEST',
        applicationId: 'APP-TEST-01',
        candidateId: 'CGS-2023-8819',
        candidateName: 'Ahmad Razak Bin Ismail',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus (Kuala Lumpur)',
        icPassportNumber: '880112-14-5589',
        intake: 'September 2023',
        currentSemester: 'Semester 4',
        researchTitle: 'Transformational Leadership in Digital Education',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Technology & Applied Sciences',
        proposedAssessorNominees: [
          ExternalAssessorNominee(
            name: 'Prof. Dr. Zainal Abidin',
            institution: 'Universiti Kebangsaan Malaysia (UKM)',
            qualification: 'PhD in Educational Administration',
            expertise: 'Digital Leadership & Policy',
            email: 'zainal.abidin@ukm.edu.my',
            phone: '+6012-3456789',
          ),
        ],
      );

      // Verify nominee fields
      expect(report.proposedAssessorNominees.length, equals(1));
      expect(report.proposedAssessorNominees.first.name, equals('Prof. Dr. Zainal Abidin'));
      expect(report.proposedAssessorNominees.first.institution, contains('UKM'));

      // Verify qualitative assessment fields exist
      expect(report.overallAssessment, isNotNull);
      expect(report.problemStatementObjectives, isNotNull);
      expect(report.literatureReview, isNotNull);
      expect(report.methodology, isNotNull);
      expect(report.overallPresentation, isNotNull);
      expect(report.otherComments, isNotNull);

      // Verify certification enum
      expect(report.certification, equals(Pgr12_1ReadinessCertification.satisfactoryReady));
    });

    test('40. (UAT Gov 4) PGR12-2 is strictly qualitative thesis endorsement without assessor nominations', () {
      final vivaReport = Pgr12_2SupervisorReport(
        id: 'PGR12-2-TEST',
        applicationId: 'APP-TEST-02',
        candidateId: 'CGS-2022-7712',
        candidateName: 'Siti Hajar binti Osman',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus (Kuala Lumpur)',
        icPassportNumber: '880112-14-5589',
        intake: 'September 2022',
        currentSemester: 'Semester 8',
        researchTitle: 'AI-Driven Adaptive Learning in Higher Education',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Technology & Applied Sciences',
      );

      expect(vivaReport.overallAssessment, isNotNull);
      expect(vivaReport.problemStatementObjectives, isNotNull);
      expect(vivaReport.literatureReview, isNotNull);
      expect(vivaReport.methodology, isNotNull);
      expect(vivaReport.overallPresentation, isNotNull);
      expect(vivaReport.otherComments, isNotNull);
      expect(vivaReport.certification, equals(Pgr12_2ReadinessCertification.satisfactoryReady));
    });

    test('41. (UAT Gov 5) Candidate ownership of deadline extensions with contextual supervisor review', () {
      // Candidate initiates extension
      viewModel.requestDeadlineExtension(
        candidateId: 'CAND-8821',
        taskName: 'PGR11-3 Proposal Defence Corrections',
        originalDeadline: DateTime(2026, 11, 15),
        requestedDurationDays: 30,
        proposedDeadline: DateTime(2026, 12, 15),
        reason: 'Empirical data collection delay due to school semester break.',
        requestedBy: 'Chong Mei Ling',
        supportingDocumentName: 'school_permission_letter.pdf',
      );

      final extensions = viewModel.getDeadlineExtensions('CAND-8821');
      expect(extensions, isNotEmpty);
      final lastExt = extensions.last;
      expect(lastExt.requestedBy, equals('Chong Mei Ling'));
      expect(lastExt.supportingDocumentName, equals('school_permission_letter.pdf'));
      expect(lastExt.status, equals('Submitted / Under Review'));
    });

    testWidgets('42. (UAT Gov 6) 3-Pane Comparison Workspace renders evidence, matrix, and document viewer', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final corrRecord = CorrectionProgressRecord(
        candidateId: 'CAND-8821',
        correctionType: CorrectionStageType.proposalDefenceMinor,
        outcomeRecordedDate: DateTime(2026, 8, 15),
        submissionDeadline: DateTime(2026, 9, 15),
        correctionReportTitle: 'Proposal Defence Minor Corrections',
        completionPercentage: 100.0,
        isAmendedProposalUploaded: true,
        isReviewerEndorsed: true,
        isSupervisorVerified: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 1200,
              height: 800,
              child: CorrectionMatrixModal(
                record: corrRecord,
                candidateName: 'Chong Mei Ling',
                candidateMatric: 'CAND-8821',
                programme: 'Doctor of Philosophy (Education)',
                researchTitle: 'Gamified Assessment Models in Malaysian Secondary Classrooms',
                isSupervisorView: true,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Check Header & 3-Pane Labels
      expect(find.textContaining('PGR11-3'), findsWidgets);
      expect(find.textContaining('3-PANE COMPARISON WORKSPACE'), findsWidgets);
      expect(find.textContaining('PANEL EVIDENCE'), findsWidgets);
      expect(find.textContaining('TRACEABLE AMENDMENT MATRIX'), findsWidgets);
      expect(find.textContaining('Amended_Proposal_v2_Chong_Mei_Ling.pdf'), findsWidgets);

      // Check Jump to Doc buttons exist
      expect(find.text('Jump to Doc'), findsWidgets);
    });

    test('43. (UAT Gov 7) Governance authority terminology safeguard (MJPAU for appointment approving body, Senate for graduation/clearance)', () {
      expect(GovernanceAuthority.mjpau.shortCode, equals('MJPAU'));
      expect(GovernanceAuthority.mjpau.fullName, contains('Majlis Jawatankuasa Pengajian Akademik Universiti'));
      expect(GovernanceAuthority.pgc.shortCode, equals('PGC'));
      expect(GovernanceAuthority.senate.shortCode, equals('Senate'));
      expect(GovernanceAuthority.senate.description, contains('degree conferment'));
    });

    test('44. (UAT Gov 8) Personal consolidated honorarium metrics across Supervisor, Assessor, and Examiner appointments', () {
      final claims = viewModel.honorariumClaims;
      expect(claims, isNotEmpty);

      // Verify Supervisor claims exist
      final svClaims = claims.where((c) =>
          c.milestoneStage == AcademicMilestoneStage.doctoralSupervision ||
          c.milestoneStage == AcademicMilestoneStage.proposalDefenceSupervisor ||
          c.milestoneStage == AcademicMilestoneStage.vivaVoceSupervisor);
      expect(svClaims, isNotEmpty);

      // Verify Assessor claim exists
      final assessorClaims = claims.where((c) => c.milestoneStage == AcademicMilestoneStage.proposalDefenceAssessor);
      expect(assessorClaims, isNotEmpty);

      // Verify Examiner claim exists
      final examinerClaims = claims.where((c) => c.milestoneStage == AcademicMilestoneStage.vivaVoceExaminer);
      expect(examinerClaims, isNotEmpty);
    });

    test('45. (UAT Gov 9) Academic Home dynamic supervisees count, 4 Main / 0 Co distribution, and official MJPAU capacity (4 / 50, 46 places)', () {
      final supervisees = viewModel.getDynamicSupervisees('Prof. Dr. Hamzah Ibrahim');
      expect(supervisees.length, equals(4));

      final mainCount = supervisees.where((s) => s.isMainSupervisor).length;
      final coCount = supervisees.where((s) => !s.isMainSupervisor).length;
      expect(mainCount, equals(4));
      expect(coCount, equals(0));

      final capReport = SupervisionCapacityPolicy.evaluate(
        rankOrName: 'Prof. Dr. Hamzah Ibrahim',
        activeCount: supervisees.length,
      );
      expect(capReport.maxCapacity, equals(50));
      expect(capReport.availableCapacity, equals(46));
      expect(capReport.status, equals(CapacityStatus.available));

      // All 4 supervisees belong to Faculty of Education
      for (final s in supervisees) {
        expect(s.faculty, equals('Faculty of Education'));
      }
    });

    testWidgets('46. (UAT Gov 10) Academic Home widget renders Active Supervisees, dynamic distribution, authoritative rates, and deep-links', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final previousProfile = InstitutionConfig.activeProfileNotifier.value;
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.supervisorProfile;
      addTearDown(() => InstitutionConfig.activeProfileNotifier.value = previousProfile);

      String? navigatedRoute;
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: AcademicHomeView(
              viewModel: viewModel,
              onNavigateToRoute: (r) => navigatedRoute = r,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Active Supervisees title and count
      expect(find.text('Active Supervisees'), findsOneWidget);
      expect(find.text('4 Main · 0 Co-Supervisor'), findsOneWidget);
      expect(find.text('4 / 50 Active'), findsOneWidget);
      expect(find.text('46 Places'), findsOneWidget);
      expect(find.text('Capacity Limit: Not Configured'), findsNothing);

      // Verified presence of authoritative payment rates and absence of obsolete Senate milestone
      expect(find.textContaining('RM300'), findsWidgets);
      expect(find.textContaining('RM700'), findsWidgets);
      expect(find.textContaining('RM2,000'), findsWidgets);
      expect(find.textContaining('RM 1,200.00'), findsNothing);
      expect(find.textContaining('Senate Clearance'), findsNothing);

      // Deep link button routes to supervisor_workspace:honorarium
      final button = find.text('Open Honorarium & Payment Desk');
      expect(button, findsOneWidget);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(navigatedRoute, equals('supervisor_workspace:honorarium'));
    });

    test('47. (UAT Gov 11) Payment allocation is distinct from appointment role (Main SV Full, Ordinary Co-SV Shared, Lead Supervising Co-SV Full, and amount immutability)', () {
      // 1. Full Allocation for Main Supervisor
      final mainSvPhase1 = InstitutionalHonorariumPolicy.resolveSupervisorAmount(
        milestoneStage: AcademicMilestoneStage.proposalDefenceSupervisor,
        allocationCategory: SupervisorPaymentAllocationCategory.fullAllocation,
      );
      final mainSvPhase2 = InstitutionalHonorariumPolicy.resolveSupervisorAmount(
        milestoneStage: AcademicMilestoneStage.vivaVoceSupervisor,
        allocationCategory: SupervisorPaymentAllocationCategory.fullAllocation,
      );
      expect(mainSvPhase1, equals(2000.00));
      expect(mainSvPhase2, equals(5500.00));

      // 2. Shared Allocation for Ordinary Co-Supervisor
      final ordinaryCoSvPhase1 = InstitutionalHonorariumPolicy.resolveSupervisorAmount(
        milestoneStage: AcademicMilestoneStage.proposalDefenceSupervisor,
        allocationCategory: SupervisorPaymentAllocationCategory.sharedAllocation,
      );
      final ordinaryCoSvPhase2 = InstitutionalHonorariumPolicy.resolveSupervisorAmount(
        milestoneStage: AcademicMilestoneStage.vivaVoceSupervisor,
        allocationCategory: SupervisorPaymentAllocationCategory.sharedAllocation,
      );
      expect(ordinaryCoSvPhase1, equals(1000.00));
      expect(ordinaryCoSvPhase2, equals(2750.00));

      // 3. Full Allocation for Lead Supervising Co-Supervisor (Role is Co-Supervisor, but Allocation is Full)
      final leadCoSvPhase1 = InstitutionalHonorariumPolicy.resolveSupervisorAmount(
        milestoneStage: AcademicMilestoneStage.proposalDefenceSupervisor,
        allocationCategory: SupervisorPaymentAllocationCategory.fullAllocation,
      );
      final leadCoSvPhase2 = InstitutionalHonorariumPolicy.resolveSupervisorAmount(
        milestoneStage: AcademicMilestoneStage.vivaVoceSupervisor,
        allocationCategory: SupervisorPaymentAllocationCategory.fullAllocation,
      );
      expect(leadCoSvPhase1, equals(2000.00));
      expect(leadCoSvPhase2, equals(5500.00));

      // 4. Custom Approved Allocation
      final customPhase1 = InstitutionalHonorariumPolicy.resolveSupervisorAmount(
        milestoneStage: AcademicMilestoneStage.proposalDefenceSupervisor,
        allocationCategory: SupervisorPaymentAllocationCategory.customApprovedAllocation,
        customAmount: 1500.00,
      );
      expect(customPhase1, equals(1500.00));

      // 5. Creation of Lead Supervising Co-Supervisor payment record with Full Allocation
      final leadCoSupervisorRecord = HonorariumClaimRecord(
        claimId: 'CLM-LEAD-COSV-01',
        payeeName: 'Assoc. Prof. Dr. Lead Co-Supervisor',
        payeeId: 'STAFF-7711',
        payeeRole: 'Lead Supervising Co-Supervisor',
        candidateId: 'CGS-2024-1100',
        candidateName: 'Test Candidate Lead CoSV',
        programme: 'Doctor of Philosophy (Education)',
        milestoneStage: AcademicMilestoneStage.proposalDefenceSupervisor,
        allocationCategory: SupervisorPaymentAllocationCategory.fullAllocation,
        configuredAmount: InstitutionalHonorariumPolicy.supervisorPhase1FullAllocation,
        isPayableEntitlementConfigured: true,
        isAppointmentAccepted: true,
        triggerEventDescription: 'PGR11-3 Proposal Defence Correction Report verified',
      );
      expect(leadCoSupervisorRecord.configuredAmount, equals(2000.00));
      expect(leadCoSupervisorRecord.formattedAmount, equals('MYR 2000.00'));
      expect(leadCoSupervisorRecord.allocationCategory, equals(SupervisorPaymentAllocationCategory.fullAllocation));

      // 6. Immutability of configuredAmount across the full payment lifecycle
      var currentRecord = leadCoSupervisorRecord;
      final lifecycleStages = [
        SupervisorPaymentWorkflowStatus.readyForOumgcProcessing,
        SupervisorPaymentWorkflowStatus.oumgcProcessing,
        SupervisorPaymentWorkflowStatus.facultyBudgetEndorsed,
        SupervisorPaymentWorkflowStatus.directorOumgcApproved,
        SupervisorPaymentWorkflowStatus.submittedToFinance,
        SupervisorPaymentWorkflowStatus.awaitingFinanceConfirmation,
        SupervisorPaymentWorkflowStatus.paid,
      ];

      for (final stage in lifecycleStages) {
        currentRecord = currentRecord.copyWith(workflowStatus: stage);
        expect(currentRecord.configuredAmount, equals(2000.00));
        expect(currentRecord.formattedAmount, equals('MYR 2000.00'));
      }
    });

    test('48. Candidature-level supervisor payment record granularity and reconciliation for Prof. Hamzah (4 Candidatures)', () {
      final hamzahClaims = viewModel.getHonorariumClaimsForUser('Prof. Dr. Hamzah Ibrahim');
      final supervisorClaims = hamzahClaims.where((c) => c.milestoneStage == AcademicMilestoneStage.doctoralSupervision).toList();

      // Exactly 4 candidature-level supervisor payment records
      expect(supervisorClaims.length, equals(4));

      // 1. Ahmad Razak Bin Ismail (CLM-2026-0012) — Pre-PD
      final ahmad = supervisorClaims.firstWhere((c) => c.candidateId == 'CGS-2023-8819');
      expect(ahmad.claimId, equals('CLM-2026-0012'));
      expect(ahmad.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
      expect(ahmad.phase1?.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
      expect(ahmad.phase2?.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
      expect(ahmad.academicCompletedDate, isNull);

      // 2. Chong Mei Ling (CLM-2026-0014) — Post-PD Correction
      final chong = supervisorClaims.firstWhere((c) => c.candidateId == 'CAND-8821');
      expect(chong.claimId, equals('CLM-2026-0014'));
      expect(chong.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
      expect(chong.phase1?.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
      expect(chong.phase2?.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));

      // 3. Kavitha a/p Rajan (CLM-2026-0003) — Post-Viva Correction
      final kavitha = supervisorClaims.firstWhere((c) => c.candidateId == 'CGS-2022-9011');
      expect(kavitha.claimId, equals('CLM-2026-0003'));
      expect(kavitha.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
      expect(kavitha.phase2?.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
      expect(kavitha.paymentDate, isNull);
      expect(kavitha.paymentVoucherNumber, isNull);

      // 4. Siti Hajar binti Osman (CLM-2026-0008) — Pre-Viva
      final siti = supervisorClaims.firstWhere((c) => c.candidateId == 'CGS-2022-7712');
      expect(siti.claimId, equals('CLM-2026-0008'));
      expect(siti.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
      expect(siti.phase2?.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
      expect(siti.academicCompletedDate, isNull);
      expect(siti.financeSubmittedDate, isNull);
    });

    test('49. Co-Supervisor payment record alignment for Assoc. Prof. Dr. Noraini Ahmad (CLM-2026-0015)', () {
      final norainiClaims = viewModel.getHonorariumClaimsForUser('Assoc. Prof. Dr. Noraini Ahmad');
      expect(norainiClaims.length, equals(1));

      final norainiRecord = norainiClaims.first;
      expect(norainiRecord.claimId, equals('CLM-2026-0015'));
      expect(norainiRecord.candidateId, equals('CGS-2023-8819')); // Ahmad Razak (Pre-PD)
      expect(norainiRecord.payeeRole, equals('Co-Supervisor'));
      expect(norainiRecord.allocationCategory, equals(SupervisorPaymentAllocationCategory.sharedAllocation));
      expect(norainiRecord.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
      expect(norainiRecord.phase1?.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
      expect(norainiRecord.phase2?.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
      expect(norainiRecord.phase1?.configuredAmount, equals(1000.00));
      expect(norainiRecord.phase2?.configuredAmount, equals(2750.00));
    });

    test('50. Grammar helper pluralization across 0, 1, 2+ records', () {
      expect(OrbitGrammarHelper.formatRecords(0), equals('0 Records'));
      expect(OrbitGrammarHelper.formatRecords(1), equals('1 Record'));
      expect(OrbitGrammarHelper.formatRecords(2), equals('2 Records'));
      expect(OrbitGrammarHelper.formatRecords(4), equals('4 Records'));

      expect(OrbitGrammarHelper.formatAppointments(0), equals('0 Appointments'));
      expect(OrbitGrammarHelper.formatAppointments(1), equals('1 Appointment'));
      expect(OrbitGrammarHelper.formatAppointments(2), equals('2 Appointments'));

      expect(OrbitGrammarHelper.formatCandidatures(0), equals('0 Candidatures'));
      expect(OrbitGrammarHelper.formatCandidatures(1), equals('1 Candidature'));
      expect(OrbitGrammarHelper.formatCandidatures(4), equals('4 Candidatures'));
    });

    testWidgets('51. SupervisorWorkspaceView responsive scroll and canonical tab deep linking', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // Test deep link initialTab: 9 (My Honorarium & Payments)
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: viewModel,
              supervisorName: 'Prof. Dr. Hamzah Ibrahim',
              initialTab: 9,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify My Honorarium & Payments tab content is visible immediately
      expect(find.text('My Honorarium & Payments Status Desk'), findsOneWidget);
      expect(find.text('Registered Records'), findsOneWidget);
      expect(find.text('6 Records'), findsOneWidget); // 4 supervisor + 1 assessor + 1 examiner
      expect(find.text('CLM-2026-0012'), findsOneWidget);
      expect(find.text('CLM-2026-0014'), findsOneWidget);
      expect(find.text('CLM-2026-0003'), findsOneWidget);
      expect(find.text('CLM-2026-0008'), findsOneWidget);
    });

    // =========================================================================
    // PGR12-1 EXTERNAL ASSESSOR NOMINATION & READY-FOR-PGC LOCKING (TESTS 52-61)
    // =========================================================================

    // 1. Route A button visible in PGR12-1
    // 2. Route B button visible in PGR12-1
    testWidgets('52. Route A and Route B buttons are visibly available in PGR12-1 modal', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-TEST-01',
        applicationId: 'APP-2026-TEST-01',
        candidateId: 'CAND-TEST-01',
        candidateName: 'Candidate Test One',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus',
        icPassportNumber: '900101-14-1234',
        intake: 'May 2024',
        currentSemester: 'Semester 3',
        researchTitle: 'Research Proposal Title',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        isDraft: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(report: report),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ROUTE A'), findsOneWidget);
      expect(find.text('Browse ORBIT External Academic Directory'), findsOneWidget);
      expect(find.text('ROUTE B'), findsOneWidget);
      expect(find.text('Nominate New External Assessor'), findsOneWidget);
    });

    // 3. Route A restricted to External academics
    // 4. Adjunct Professor excluded from Route A
    testWidgets('53. Route A directory browser strictly restricts to External academics and excludes Adjunct Professor', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-TEST-02',
        applicationId: 'APP-2026-TEST-02',
        candidateId: 'CAND-TEST-02',
        candidateName: 'Candidate Test Two',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus',
        icPassportNumber: '900101-14-1234',
        intake: 'May 2024',
        currentSemester: 'Semester 3',
        researchTitle: 'Research Proposal Title',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        isDraft: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(report: report),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open Route A
      final routeABtn = find.text('Browse ORBIT External Academic Directory');
      await tester.ensureVisible(routeABtn);
      await tester.tap(routeABtn);
      await tester.pumpAndSettle();

      expect(find.text('Route A: Browse ORBIT External Academic Directory'), findsOneWidget);

      // Sourced from AcademicProfileRepository:
      // External Malaysian: Prof. Dr. Zulkifli Rahman, Prof. Dr. Hamzah Ibrahim, Dr. Faridah Kassim
      expect(find.text('Prof. Dr. Zulkifli Rahman'), findsWidgets);

      // Excluded: Regular Internal OUM Academic (Prof. Ahmad Zakaria, Dr. Noraini Ahmad)
      expect(find.text('Prof. Dr. Ahmad Zakaria'), findsNothing);
      expect(find.text('Assoc. Prof. Dr. Noraini Ahmad'), findsNothing);

      // Excluded: Adjunct Professor (Adjunct Prof. Khoo Swee Seng)
      expect(find.text('Adjunct Prof. Khoo Swee Seng'), findsNothing);
    });

    // 5. Existing directory academic with valid CV can be nominated without duplicate upload
    testWidgets('54. Existing directory academic with valid CV reuses CV with CV Available status', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-TEST-03',
        applicationId: 'APP-2026-TEST-03',
        candidateId: 'CAND-TEST-03',
        candidateName: 'Candidate Test Three',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus',
        icPassportNumber: '900101-14-1234',
        intake: 'May 2024',
        currentSemester: 'Semester 3',
        researchTitle: 'Research Proposal Title',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        isDraft: true,
        proposedAssessorNominees: [],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(report: report),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open Route A
      final routeABtn = find.text('Browse ORBIT External Academic Directory');
      await tester.ensureVisible(routeABtn);
      await tester.tap(routeABtn);
      await tester.pumpAndSettle();

      // Select Zulkifli Rahman (has CV on file)
      final zulkifliTile = find.ancestor(
        of: find.text('Prof. Dr. Zulkifli Rahman'),
        matching: find.byType(ListTile),
      );
      final selectBtn = find.descendant(
        of: zulkifliTile,
        matching: find.widgetWithText(ElevatedButton, 'Select Nominee'),
      );
      await tester.tap(selectBtn);
      await tester.pumpAndSettle();

      // Nominee card rendered
      expect(find.text('Prof. Dr. Zulkifli Rahman'), findsOneWidget);
      expect(find.text('ORBIT External Academic Directory'), findsWidgets);
      expect(find.text('CV Available'), findsWidgets);
      expect(find.textContaining('Reused from ORBIT Directory'), findsOneWidget);
    });

    // 6. Directory academic without CV requires upload
    testWidgets('55. Directory academic without CV on file requires CV upload before submission', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-TEST-04',
        applicationId: 'APP-2026-TEST-04',
        candidateId: 'CAND-TEST-04',
        candidateName: 'Candidate Test Four',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus',
        icPassportNumber: '900101-14-1234',
        intake: 'May 2024',
        currentSemester: 'Semester 3',
        researchTitle: 'Research Proposal Title',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        isDraft: true,
        proposedAssessorNominees: [],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(report: report),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open Route A
      final routeABtn = find.text('Browse ORBIT External Academic Directory');
      await tester.ensureVisible(routeABtn);
      await tester.tap(routeABtn);
      await tester.pumpAndSettle();

      // Faridah Kassim has CV Required (Not on File)
      expect(find.text('Dr. Faridah Kassim'), findsOneWidget);
      expect(find.text('CV Required (Not on File)'), findsOneWidget);
    });

    // 7. Route B new External Assessor requires CV
    // 8. Route B submission blocked when CV missing
    testWidgets('56. Route B nominee addition is blocked when CV is not attached', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-TEST-05',
        applicationId: 'APP-2026-TEST-05',
        candidateId: 'CAND-TEST-05',
        candidateName: 'Candidate Test Five',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus',
        icPassportNumber: '900101-14-1234',
        intake: 'May 2024',
        currentSemester: 'Semester 3',
        researchTitle: 'Research Proposal Title',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        isDraft: true,
        proposedAssessorNominees: [],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(report: report),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open Route B
      final routeBBtn = find.text('Nominate New External Assessor');
      await tester.ensureVisible(routeBBtn);
      await tester.tap(routeBBtn);
      await tester.pumpAndSettle();

      // Fill in details without CV
      final nameField = find.widgetWithText(TextField, 'Full Name *').first;
      await tester.enterText(nameField, 'Prof. Dr. Aminah Razali');
      final instField = find.widgetWithText(TextField, 'Affiliated University / Institution *').first;
      await tester.enterText(instField, 'Universiti Malaya');
      final qualField = find.widgetWithText(TextField, 'Highest Academic Qualification *').first;
      await tester.enterText(qualField, 'PhD in Education (UM)');

      // Tap Confirm Nominations
      await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm Nominations'));
      await tester.pumpAndSettle();

      // Dialog is still open and validation error is shown
      expect(find.text('Route B: Nominate New External Assessor'), findsOneWidget);
      expect(find.text('CV is required for a new External Assessor nominee.'), findsWidgets);
    });

    // 9. Actual uploaded CV state stored with nominee via genuine file service
    testWidgets('57. Route B attaches genuine CV and adds nominee with CV Uploaded state', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final mockCv = OrbitPlatformFile(
        name: 'Prof_Aminah_Razali_Official_CV.pdf',
        size: 1024 * 300,
        bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46]), // %PDF
        extension: 'pdf',
        mimeType: 'application/pdf',
      );
      OrbitFileService.setMockResult(file: mockCv);
      addTearDown(() => OrbitFileService.clearMock());

      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-TEST-06',
        applicationId: 'APP-2026-TEST-06',
        candidateId: 'CAND-TEST-06',
        candidateName: 'Candidate Test Six',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus',
        icPassportNumber: '900101-14-1234',
        intake: 'May 2024',
        currentSemester: 'Semester 3',
        researchTitle: 'Research Proposal Title',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        isDraft: true,
        proposedAssessorNominees: [],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(report: report),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open Route B
      final routeBBtn = find.text('Nominate New External Assessor');
      await tester.ensureVisible(routeBBtn);
      await tester.tap(routeBBtn);
      await tester.pumpAndSettle();

      // Fill in details for all 3 required PhD nominees
      await tester.enterText(find.widgetWithText(TextField, 'Full Name *').at(0), 'Prof. Dr. Aminah Razali');
      await tester.enterText(find.widgetWithText(TextField, 'Affiliated University / Institution *').at(0), 'Universiti Malaya');
      await tester.enterText(find.widgetWithText(TextField, 'Highest Academic Qualification *').at(0), 'PhD in Education (UM)');
      await tester.enterText(find.widgetWithText(TextField, 'Area / Domain Expertise *').at(0), 'Educational Leadership');
      final cv1Btn = find.widgetWithText(ElevatedButton, 'Upload CV').first;
      await tester.ensureVisible(cv1Btn);
      await tester.tap(cv1Btn);
      await tester.pumpAndSettle();

      await tester.enterText(find.widgetWithText(TextField, 'Full Name *').at(1), 'Prof. Dr. Robert Chen');
      await tester.enterText(find.widgetWithText(TextField, 'Affiliated University / Institution *').at(1), 'National University of Singapore');
      await tester.enterText(find.widgetWithText(TextField, 'Highest Academic Qualification *').at(1), 'PhD in Education (NUS)');
      await tester.enterText(find.widgetWithText(TextField, 'Area / Domain Expertise *').at(1), 'Curriculum Design');
      final cv2Btn = find.widgetWithText(ElevatedButton, 'Upload CV').first;
      await tester.ensureVisible(cv2Btn);
      await tester.tap(cv2Btn);
      await tester.pumpAndSettle();

      await tester.enterText(find.widgetWithText(TextField, 'Full Name *').at(2), 'Prof. Dr. Sarah Jenkins');
      await tester.enterText(find.widgetWithText(TextField, 'Affiliated University / Institution *').at(2), 'University of Melbourne');
      await tester.enterText(find.widgetWithText(TextField, 'Highest Academic Qualification *').at(2), 'PhD in Education (Melbourne)');
      await tester.enterText(find.widgetWithText(TextField, 'Area / Domain Expertise *').at(2), 'Pedagogy Evaluation');
      final cv3Btn = find.widgetWithText(ElevatedButton, 'Upload CV').first;
      await tester.ensureVisible(cv3Btn);
      await tester.tap(cv3Btn);
      await tester.pumpAndSettle();

      expect(find.text('Prof_Aminah_Razali_Official_CV.pdf'), findsWidgets);

      // Confirm Nominations
      final addBtn = find.widgetWithText(ElevatedButton, 'Confirm Nominations');
      await tester.ensureVisible(addBtn);
      await tester.tap(addBtn);
      await tester.pumpAndSettle();

      // Nominee card rendered
      expect(find.text('Prof. Dr. Aminah Razali'), findsOneWidget);
      expect(find.text('New External Assessor'), findsWidgets);
      expect(find.text('CV Uploaded'), findsWidgets);
      expect(find.textContaining('Prof_Aminah_Razali_Official_CV.pdf'), findsWidgets);
    });

    // 10. Ready for PGC PGR12-1 is read-only
    // 11. Ready for PGC nominee Replace/Remove disabled / hidden
    // 12. Ready for PGC CV change disabled / hidden
    testWidgets('58. Ready for PGC PGR12-1 is locked and completely read-only', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-APP-2026-0103',
        applicationId: 'APP-2026-0103',
        candidateId: 'CGS-2021-4412',
        candidateName: 'Siti Sarah Binti Mansor',
        programme: 'PhD in Education',
        learningCentre: 'Main Campus (Kuala Lumpur)',
        icPassportNumber: '880112-14-5589',
        intake: 'May 2023 Intake',
        currentSemester: 'Semester 4',
        researchTitle: 'Developing a Hybrid Microlearning Pedagogical Framework',
        supervisorName: 'Prof. Dr. Rosli Mohamad',
        supervisorAffiliation: 'Faculty of Education',
        isDraft: false,
        proposedAssessorNominees: [
          ExternalAssessorNominee(
            name: 'Prof. Dr. Zulkifli Tahir',
            institution: 'Universiti Teknologi Malaysia (UTM)',
            country: 'Malaysia',
            qualification: 'PhD in Vocational Pedagogy (Sheffield)',
            expertise: 'TVET Curriculum & Blended Pedagogy',
            source: AssessorNominationSource.newExternalNomination,
            cvFileName: 'CV_Prof_Zulkifli_UTM.pdf',
            governanceStatus: AssessorNominationGovernanceStatus.verifiedForTabling,
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(
              report: report,
              isReadOnly: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Read-Only Status Banner visible
      expect(find.text('STATUS: READY FOR PGC — READ ONLY'), findsOneWidget);
      expect(find.text('SUPERVISOR REPORT — VIEW MODE (LOCKED)'), findsOneWidget);
      expect(find.text('LOCKED'), findsOneWidget);

      // Route A and Route B nomination buttons are HIDDEN
      expect(find.text('ROUTE A'), findsNothing);
      expect(find.text('ROUTE B'), findsNothing);

      // Nominee Remove / Replace / Upload CV are HIDDEN
      expect(find.byIcon(Icons.delete_outline), findsNothing);
      expect(find.text('Replace CV'), findsNothing);
      expect(find.text('Upload CV'), findsNothing);

      // View Details and View CV are available
      expect(find.text('View Details'), findsOneWidget);
      expect(find.text('View CV'), findsOneWidget);

      // Footer: Save Draft and Certify & Submit are HIDDEN
      expect(find.text('Save Draft'), findsNothing);
      expect(find.text('Certify & Submit PGR12-1'), findsNothing);
      expect(find.text('Close'), findsOneWidget);
      expect(find.text('Status: Ready for PGC · Read Only'), findsOneWidget);
    });

    // 13. Supervisor PGR12-1 Desk Scoping (Requirements A & B)
    testWidgets('59. (UAT A & B) Supervisor PGR12-1 Desk Scoping: 0 baseline cases when UAT mode OFF; strictly isolated fixture when UAT mode ON', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final testVm = ApplicationsViewModel();

      // Launch SupervisorWorkspaceView on PGR12-1 Proposal Defence Recommendation Tab (tab index 5)
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: testVm,
              supervisorName: 'Prof. Dr. Hamzah Ibrahim',
              initialTab: 5,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Requirement A: Prof. Hamzah + UAT Mode OFF
      // PGR12-1 desk contains zero baseline cases
      expect(find.text('0 Cases'), findsOneWidget);
      expect(find.text('Siti Sarah Binti Mansor'), findsNothing);
      expect(find.text('Grace Wong Ling'), findsNothing);
      expect(find.text('Faridah Binti Ali'), findsNothing);
      expect(find.text('Lee Mei Ling'), findsNothing);
      expect(find.text('[UAT Test Fixture] Zainal Ariffin (Returned for Action)'), findsNothing);

      // Header metrics remain strictly canonical
      expect(find.text('4 / 50 Active'), findsOneWidget);
      expect(find.text('46 Places'), findsOneWidget);
      expect(find.text('4 Main · 0 Co-Supervisor'), findsOneWidget);

      // Requirement B: Prof. Hamzah + UAT Mode ON
      testVm.setPgr12_1UatMode(true);
      await tester.pumpAndSettle();

      // Isolated APP-2026-RETURNED-01 appears
      expect(find.text('1 Cases'), findsOneWidget);
      expect(find.text('[UAT Test Fixture] Zainal Ariffin (Returned for Action)'), findsOneWidget);

      // Baseline unrelated cases remain absent
      expect(find.text('Siti Sarah Binti Mansor'), findsNothing);
      expect(find.text('Grace Wong Ling'), findsNothing);
      expect(find.text('Faridah Binti Ali'), findsNothing);
      expect(find.text('Lee Mei Ling'), findsNothing);

      // Canonical supervision count & capacity remains strictly untouched
      expect(testVm.getDynamicSupervisees('Prof. Dr. Hamzah Ibrahim').length, equals(4));
      expect(find.text('4 / 50 Active'), findsOneWidget);
      expect(find.text('46 Places'), findsOneWidget);
      expect(find.text('4 Main · 0 Co-Supervisor'), findsOneWidget);
    });

    // 14. Editable Stages (Requirement D)
    testWidgets('60. (UAT D) Editable stages (returnedForAction, returnedForAmendment, draft) render Edit / Open Form PGR12-1', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const hamzahSupervisor = AcademicSupervisor(
        name: 'Prof. Dr. Hamzah Ibrahim',
        role: 'Main Supervisor',
        affiliation: 'External Academic',
        institutionName: 'Open University Malaysia',
        email: 'hamzah.ibrahim@oum.edu.my',
        qualification: 'PhD',
      );

      final returnedActionApp = ApplicationCase(
        id: 'APP-TEST-RET-ACT',
        orbitCaseRef: 'ORB-PGR12-RET-ACT',
        candidateId: 'CGS-2023-8819', // Ahmad Razak (authentic supervisee)
        candidateName: 'Ahmad Razak Bin Ismail',
        candidateEmail: 'razak.ismail@oum.edu.my',
        faculty: 'Faculty of Education',
        programme: 'Doctor of Philosophy (Education)',
        applicationType: ApplicationType.pgr12_1ProposalDefence,
        stage: ApplicationStage.returnedForAction,
        readiness: ReadinessStatus.actionRequired,
        waitingWith: WaitingWithParty.supervisor,
        submittedDate: '12 Sep 2026',
        ageDays: 3,
        titleControl: const TitleControlData(approvedTitle: 'Title Under Amendment Action'),
        ownership: const CaseOwnership(
          team: 'Postgraduate Secretariat',
          primaryOwner: 'Admin User',
          backupOwner: 'Backup User',
        ),
        supervisors: const [hamzahSupervisor],
      );

      final returnedAmendApp = ApplicationCase(
        id: 'APP-TEST-RET-AMD',
        orbitCaseRef: 'ORB-PGR12-RET-AMD',
        candidateId: 'CGS-2023-8819', // Ahmad Razak (authentic supervisee at proposal stage)
        candidateName: 'Ahmad Razak Bin Ismail',
        candidateEmail: 'razak.ismail@oum.edu.my',
        faculty: 'Faculty of Education',
        programme: 'Doctor of Philosophy (Education)',
        applicationType: ApplicationType.pgr12_1ProposalDefence,
        stage: ApplicationStage.returnedForAmendment,
        readiness: ReadinessStatus.actionRequired,
        waitingWith: WaitingWithParty.supervisor,
        submittedDate: '10 Sep 2026',
        ageDays: 5,
        titleControl: const TitleControlData(approvedTitle: 'Title Under Amendment Revision'),
        ownership: const CaseOwnership(
          team: 'Postgraduate Secretariat',
          primaryOwner: 'Admin User',
          backupOwner: 'Backup User',
        ),
        supervisors: const [hamzahSupervisor],
      );

      final draftApp = ApplicationCase(
        id: 'APP-TEST-DRAFT',
        orbitCaseRef: 'ORB-PGR12-DRAFT',
        candidateId: 'CGS-2023-8819', // Ahmad Razak (authentic supervisee at proposal stage)
        candidateName: 'Ahmad Razak Bin Ismail',
        candidateEmail: 'razak.ismail@oum.edu.my',
        faculty: 'Faculty of Education',
        programme: 'Doctor of Philosophy (Education)',
        applicationType: ApplicationType.pgr12_1ProposalDefence,
        stage: ApplicationStage.draft,
        readiness: ReadinessStatus.actionRequired,
        waitingWith: WaitingWithParty.supervisor,
        submittedDate: '14 Sep 2026',
        ageDays: 1,
        titleControl: const TitleControlData(approvedTitle: 'Draft Stage Title'),
        ownership: const CaseOwnership(
          team: 'Postgraduate Secretariat',
          primaryOwner: 'Admin User',
          backupOwner: 'Backup User',
        ),
        supervisors: const [hamzahSupervisor],
      );

      final customVm = ApplicationsViewModel(
        initialData: [returnedActionApp, returnedAmendApp, draftApp],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: customVm,
              supervisorName: 'Prof. Dr. Hamzah Ibrahim',
              initialTab: 5,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // returnedForAction & returnedForAmendment -> Edit Form PGR12-1
      expect(find.widgetWithText(ElevatedButton, 'Edit Form PGR12-1'), findsNWidgets(2));

      // draft -> Open Form PGR12-1
      expect(find.widgetWithText(ElevatedButton, 'Open Form PGR12-1'), findsOneWidget);
    });

    // 15. PGR12-2 still has zero examiner nomination
    testWidgets('61. PGR12-2 Viva readiness report maintains strictly zero examiner nomination boundary', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final report = Pgr12_2SupervisorReport(
        id: 'PGR12-2-TEST-01',
        applicationId: 'APP-2026-TEST-VIVA',
        candidateId: 'CGS-2022-9011',
        candidateName: 'Viva Candidate Test',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus',
        icPassportNumber: '880112-14-5589',
        intake: 'Jan 2022',
        currentSemester: 'Semester 8',
        researchTitle: 'Thesis Title for Viva Voce',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        isDraft: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(report: report),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // PGR12-2 contains 7 qualitative sections, 3 certifications, Turnitin verification
      expect(find.text('FORM PGR12-2'), findsOneWidget);
      expect(find.textContaining('SUPERVISOR’S REPORT (THESIS / DISSERTATION FOR VIVA VOCE)'), findsOneWidget);
      expect(find.textContaining('1. Overall Assessment'), findsOneWidget);
      expect(find.textContaining('5. Findings and Discussion'), findsOneWidget);
      expect(find.text('SUPERVISOR VIVA READINESS CERTIFICATION'), findsOneWidget);

      // Strictly ZERO external assessor or examiner nomination
      expect(find.text('PART C: EXTERNAL ASSESSOR NOMINATION (SUPERVISOR PROPOSAL)'), findsNothing);
      expect(find.text('ROUTE A'), findsNothing);
      expect(find.text('ROUTE B'), findsNothing);
      expect(find.text('Nominate New External Assessor'), findsNothing);
    });

    test('62. Canonical Academic ↔ Faculty: Prof. Hamzah strictly resolves to Faculty of Education', () {
      final hamzahProfile = AcademicProfileRepository.getProfileByName('Prof. Dr. Hamzah Ibrahim');
      expect(hamzahProfile.faculty, equals('Faculty of Education'));
      expect(hamzahProfile.primaryHomeFaculty, equals('Faculty of Education'));
      expect(hamzahProfile.primaryProgramme, equals('Doctor of Philosophy (Education)'));

      // Check repository IDs
      final byId = AcademicProfileRepository.getProfile('supervisor_hamzah');
      expect(byId.faculty, equals('Faculty of Education'));

      // Check InstitutionConfig profile
      expect(InstitutionConfig.supervisorProfile.faculty, equals('Faculty of Education'));
      expect(InstitutionConfig.assessorExaminerProfile.faculty, equals('Faculty of Education'));
    });

    testWidgets('63. (UAT C) Locked/read-only stages (readyForPgc, blockedAdditionalInfo, facultyReview) render View Form PGR12-1', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const hamzahSupervisor = AcademicSupervisor(
        name: 'Prof. Dr. Hamzah Ibrahim',
        role: 'Main Supervisor',
        affiliation: 'External Academic',
        institutionName: 'Open University Malaysia',
        email: 'hamzah.ibrahim@oum.edu.my',
        qualification: 'PhD',
      );

      final readyForPgcApp = ApplicationCase(
        id: 'APP-TEST-PGC',
        orbitCaseRef: 'ORB-PGR12-PGC',
        candidateId: 'CGS-2023-8819',
        candidateName: 'Ahmad Razak Bin Ismail',
        candidateEmail: 'razak.ismail@oum.edu.my',
        faculty: 'Faculty of Education',
        programme: 'Doctor of Philosophy (Education)',
        applicationType: ApplicationType.pgr12_1ProposalDefence,
        stage: ApplicationStage.readyForPgc,
        readiness: ReadinessStatus.readyForPgc,
        waitingWith: WaitingWithParty.pgcCommittee,
        submittedDate: '01 Sep 2026',
        ageDays: 15,
        titleControl: const TitleControlData(approvedTitle: 'Research Title Ready For PGC'),
        ownership: const CaseOwnership(
          team: 'Postgraduate Secretariat',
          primaryOwner: 'Admin User',
          backupOwner: 'Backup User',
        ),
        supervisors: const [hamzahSupervisor],
      );

      final blockedApp = ApplicationCase(
        id: 'APP-TEST-BLOCKED',
        orbitCaseRef: 'ORB-PGR12-BLOCKED',
        candidateId: 'CGS-2023-8819',
        candidateName: 'Ahmad Razak Bin Ismail',
        candidateEmail: 'razak.ismail@oum.edu.my',
        faculty: 'Faculty of Education',
        programme: 'Doctor of Philosophy (Education)',
        applicationType: ApplicationType.pgr12_1ProposalDefence,
        stage: ApplicationStage.blockedAdditionalInfo,
        readiness: ReadinessStatus.actionRequired,
        waitingWith: WaitingWithParty.supervisor,
        submittedDate: '05 Sep 2026',
        ageDays: 10,
        titleControl: const TitleControlData(approvedTitle: 'Research Title Blocked'),
        blockerReason: 'Missing External Assessor CV',
        blockerResponsibleParty: 'Main Supervisor',
        ownership: const CaseOwnership(
          team: 'Postgraduate Secretariat',
          primaryOwner: 'Admin User',
          backupOwner: 'Backup User',
        ),
        supervisors: const [hamzahSupervisor],
      );

      final facultyReviewApp = ApplicationCase(
        id: 'APP-TEST-FAC',
        orbitCaseRef: 'ORB-PGR12-FAC',
        candidateId: 'CGS-2023-8819',
        candidateName: 'Ahmad Razak Bin Ismail',
        candidateEmail: 'razak.ismail@oum.edu.my',
        faculty: 'Faculty of Education',
        programme: 'Doctor of Philosophy (Education)',
        applicationType: ApplicationType.pgr12_1ProposalDefence,
        stage: ApplicationStage.facultyReview,
        readiness: ReadinessStatus.pendingFaculty,
        waitingWith: WaitingWithParty.facultyDean,
        submittedDate: '08 Sep 2026',
        ageDays: 7,
        titleControl: const TitleControlData(approvedTitle: 'Research Title In Faculty Review'),
        ownership: const CaseOwnership(
          team: 'Postgraduate Secretariat',
          primaryOwner: 'Admin User',
          backupOwner: 'Backup User',
        ),
        supervisors: const [hamzahSupervisor],
      );

      final customVm = ApplicationsViewModel(
        initialData: [readyForPgcApp, blockedApp, facultyReviewApp],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: customVm,
              supervisorName: 'Prof. Dr. Hamzah Ibrahim',
              initialTab: 5,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // All 3 locked/read-only cases render 'View Form PGR12-1'
      expect(find.widgetWithText(ElevatedButton, 'View Form PGR12-1'), findsNWidgets(3));

      // Blocker presentation rendered
      expect(find.text('Blocked — Info Required'), findsOneWidget);
      expect(find.textContaining('Missing External Assessor CV'), findsOneWidget);
    });

    testWidgets('64. (UAT E) UAT Fixture Action Button: Edit Form PGR12-1 when returnedForAction, transitions to View Form PGR12-1 after endorsement', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final testVm = ApplicationsViewModel();
      testVm.setPgr12_1UatMode(true);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: testVm,
              supervisorName: 'Prof. Dr. Hamzah Ibrahim',
              initialTab: 5,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initial UAT fixture state is returnedForAction -> 'Edit Form PGR12-1'
      expect(find.widgetWithText(ElevatedButton, 'Edit Form PGR12-1'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'View Form PGR12-1'), findsNothing);

      // Supervisor endorses & submits the PGR12-1 UAT fixture
      testVm.supervisorEndorsePgr12_1(
        applicationId: Pgr12_1UatFixture.fixtureId,
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        nominees: const [
          ExaminerNominee(
            name: 'Prof. Dr. Zainal Abidin',
            role: 'External Assessor',
            institution: 'Universiti Kebangsaan Malaysia (UKM)',
            designation: 'External Assessor',
            qualification: 'PhD in Educational Administration',
            expertise: 'Educational Leadership & Policy',
            isCvAttached: true,
            cvFileName: 'Prof_Zainal_UKM_CV.pdf',
            nominationSource: 'ORBIT External Directory',
          ),
        ],
      );
      await tester.pumpAndSettle();

      // After submission, stage is facultyReview (read-only) -> transitions to 'View Form PGR12-1'
      expect(find.widgetWithText(ElevatedButton, 'Edit Form PGR12-1'), findsNothing);
      expect(find.widgetWithText(ElevatedButton, 'View Form PGR12-1'), findsOneWidget);
    });

    // =========================================================================
    // PGR12-2 VIVA SUBMISSION EVIDENCE & FORMATTING CHECKLIST UAT TESTS (A-J)
    // =========================================================================

    test('65. (A & B) PGR12-2 exposes the existing Formatting Checklist and Supervisor can verify it', () {
      final report = Pgr12_2SupervisorReport(
        id: 'PGR12-2-TEST',
        applicationId: 'APP-2026-0201',
        candidateId: 'CGS-2022-7712',
        candidateName: 'Siti Hajar binti Osman',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus (Kuala Lumpur)',
        icPassportNumber: '880112-14-5589',
        intake: 'January 2021 Intake',
        currentSemester: 'Semester 8',
        researchTitle: 'AI-Driven Adaptive Learning in Malaysian Higher Education',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        overallAssessment: 'Comprehensive doctoral thesis.',
        problemStatementObjectives: 'Sound and focused.',
        literatureReview: 'Extensive and critical.',
        methodology: 'Robust design.',
        findingsAndDiscussion: 'Clear contribution.',
        overallPresentation: 'Formatted per guidelines.',
        otherComments: 'Ready for examination.',
      );

      // (A) Check that 15 authoritative items exist
      expect(report.formattingChecklistItems.length, equals(15));
      expect(report.formattingChecklistItems.first.item, equals('Front Cover'));
      expect(report.formattingChecklistItems.last.item, equals('Appendices'));
      expect(report.isFormattingChecklistVerifiedBySupervisor, isFalse);

      // (B) Supervisor verifies formatting checklist
      report.isFormattingChecklistVerifiedBySupervisor = true;
      report.formattingChecklistVerifiedAt = DateTime(2026, 9, 27, 19, 30);
      report.formattingChecklistVerifiedBy = 'Prof. Dr. Hamzah Ibrahim';

      expect(report.isFormattingChecklistVerifiedBySupervisor, isTrue);
      expect(report.formattingChecklistVerifiedAt, isNotNull);
      expect(report.formattingChecklistVerifiedBy, equals('Prof. Dr. Hamzah Ibrahim'));
    });

    test('66. (C) Unverified Formatting Checklist blocks Certify & Submit', () {
      final report = Pgr12_2SupervisorReport(
        id: 'PGR12-2-TEST',
        applicationId: 'APP-2026-0201',
        candidateId: 'CGS-2022-7712',
        candidateName: 'Siti Hajar binti Osman',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus (Kuala Lumpur)',
        icPassportNumber: '880112-14-5589',
        intake: 'January 2021 Intake',
        currentSemester: 'Semester 8',
        researchTitle: 'AI-Driven Adaptive Learning in Malaysian Higher Education',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        overallAssessment: 'Rigorous work.',
        problemStatementObjectives: 'Clear objectives.',
        literatureReview: 'Thorough review.',
        methodology: 'Valid methodology.',
        findingsAndDiscussion: 'Solid results.',
        overallPresentation: 'Good layout.',
        otherComments: 'Exemplary work.',
        isThesisSubmitted: true,
        turnitinSimilarityScore: 18.0,
        isSupervisorTurnitinConfirmed: true,
        isFormattingChecklistCompletedByCandidate: true,
        isFormattingChecklistVerifiedBySupervisor: false, // UNVERIFIED!
      );

      expect(report.canCertifyAndSubmit, isFalse);
      expect(report.incompletePrerequisites, contains('Thesis Formatting Checklist must be verified by Supervisor.'));
    });

    test('67. (D) Missing Turnitin report blocks Certify & Submit', () {
      final report = Pgr12_2SupervisorReport(
        id: 'PGR12-2-TEST',
        applicationId: 'APP-2026-0201',
        candidateId: 'CGS-2022-7712',
        candidateName: 'Siti Hajar binti Osman',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus (Kuala Lumpur)',
        icPassportNumber: '880112-14-5589',
        intake: 'January 2021 Intake',
        currentSemester: 'Semester 8',
        researchTitle: 'AI-Driven Adaptive Learning in Malaysian Higher Education',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        overallAssessment: 'Rigorous work.',
        problemStatementObjectives: 'Clear objectives.',
        literatureReview: 'Thorough review.',
        methodology: 'Valid methodology.',
        findingsAndDiscussion: 'Solid results.',
        overallPresentation: 'Good layout.',
        otherComments: 'Exemplary work.',
        isThesisSubmitted: true,
        turnitinReportName: '', // MISSING REPORT!
        turnitinSimilarityScore: 18.0,
        isSupervisorTurnitinConfirmed: true,
        isFormattingChecklistCompletedByCandidate: true,
        isFormattingChecklistVerifiedBySupervisor: true,
      );

      expect(report.canCertifyAndSubmit, isFalse);
      expect(report.incompletePrerequisites, contains('Turnitin Similarity Report must be attached.'));
    });

    test('68. (E) Turnitin similarity >30% blocks Certify & Submit', () {
      final report = Pgr12_2SupervisorReport(
        id: 'PGR12-2-TEST',
        applicationId: 'APP-2026-0201',
        candidateId: 'CGS-2022-7712',
        candidateName: 'Siti Hajar binti Osman',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus (Kuala Lumpur)',
        icPassportNumber: '880112-14-5589',
        intake: 'January 2021 Intake',
        currentSemester: 'Semester 8',
        researchTitle: 'AI-Driven Adaptive Learning in Malaysian Higher Education',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        overallAssessment: 'Rigorous work.',
        problemStatementObjectives: 'Clear objectives.',
        literatureReview: 'Thorough review.',
        methodology: 'Valid methodology.',
        findingsAndDiscussion: 'Solid results.',
        overallPresentation: 'Good layout.',
        otherComments: 'Exemplary work.',
        isThesisSubmitted: true,
        turnitinReportName: 'Turnitin_Report.pdf',
        turnitinSimilarityScore: 35.0, // EXCEEDS 30%!
        isSupervisorTurnitinConfirmed: true,
        isFormattingChecklistCompletedByCandidate: true,
        isFormattingChecklistVerifiedBySupervisor: true,
      );

      expect(report.isTurnitinCompliant, isFalse);
      expect(report.canCertifyAndSubmit, isFalse);
      expect(report.incompletePrerequisites.any((p) => p.contains('exceeds the University 30% threshold')), isTrue);
    });

    test('69. (F) Turnitin similarity <=30% plus Supervisor confirmation satisfies the Turnitin gate', () {
      final report = Pgr12_2SupervisorReport(
        id: 'PGR12-2-TEST',
        applicationId: 'APP-2026-0201',
        candidateId: 'CGS-2022-7712',
        candidateName: 'Siti Hajar binti Osman',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus (Kuala Lumpur)',
        icPassportNumber: '880112-14-5589',
        intake: 'January 2021 Intake',
        currentSemester: 'Semester 8',
        researchTitle: 'AI-Driven Adaptive Learning in Malaysian Higher Education',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        overallAssessment: 'Rigorous work.',
        problemStatementObjectives: 'Clear objectives.',
        literatureReview: 'Thorough review.',
        methodology: 'Valid methodology.',
        findingsAndDiscussion: 'Solid results.',
        overallPresentation: 'Good layout.',
        otherComments: 'Exemplary work.',
        isThesisSubmitted: true,
        turnitinReportName: 'Turnitin_Report.pdf',
        turnitinSimilarityScore: 18.0, // <=30%
        isSupervisorTurnitinConfirmed: false, // NOT YET CONFIRMED
        isFormattingChecklistCompletedByCandidate: true,
        isFormattingChecklistVerifiedBySupervisor: true,
      );

      // Unconfirmed blocks submission
      expect(report.isTurnitinCompliant, isTrue);
      expect(report.canCertifyAndSubmit, isFalse);
      expect(report.incompletePrerequisites, contains('Supervisor Turnitin similarity review confirmation required.'));

      // Confirm Turnitin review
      report.isSupervisorTurnitinConfirmed = true;
      expect(report.canCertifyAndSubmit, isTrue);
      expect(report.incompletePrerequisites, isEmpty);
    });

    test('70. (G) Supervisor is not represented as Turnitin report generator', () {
      final report = Pgr12_2SupervisorReport(
        id: 'PGR12-2-TEST',
        applicationId: 'APP-2026-0201',
        candidateId: 'CGS-2022-7712',
        candidateName: 'Siti Hajar binti Osman',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus (Kuala Lumpur)',
        icPassportNumber: '880112-14-5589',
        intake: 'January 2021 Intake',
        currentSemester: 'Semester 8',
        researchTitle: 'AI-Driven Adaptive Learning in Malaysian Higher Education',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        turnitinGeneratingLearningCentre: 'Learning Centre',
      );

      // Turnitin report is generated by Learning Centre, not Supervisor
      expect(report.turnitinGeneratingLearningCentre, equals('Learning Centre'));
      expect(report.supervisorName, isNot(equals(report.turnitinGeneratingLearningCentre)));
    });

    test('71. (H & I) PGR12-2 still contains zero examiner nominations and PGR12-1 assessor nomination controls do not appear', () {
      final report = Pgr12_2SupervisorReport(
        id: 'PGR12-2-TEST',
        applicationId: 'APP-2026-0201',
        candidateId: 'CGS-2022-7712',
        candidateName: 'Siti Hajar binti Osman',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus (Kuala Lumpur)',
        icPassportNumber: '880112-14-5589',
        intake: 'January 2021 Intake',
        currentSemester: 'Semester 8',
        researchTitle: 'AI-Driven Adaptive Learning in Malaysian Higher Education',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
      );

      // Verify Pgr12_2SupervisorReport does not contain assessor/examiner nomination fields
      // and option 3 wording is aligned to authoritative docx without mentioning 'Senate'
      expect(report.certification.label, equals('The thesis/dissertation is satisfactory and the candidate is ready for viva voce.'));
      expect(Pgr12_2ReadinessCertification.notSatisfactoryInsistsToPresent.label,
          equals('The thesis/dissertation is not satisfactory but the candidate insists to present for viva voce.'));
      expect(Pgr12_2ReadinessCertification.notSatisfactoryInsistsToPresent.label.contains('Senate'), isFalse);
    });

    test('72. (J) Siti Hajar remains the existing PGR12-2 fixture with no fabricated data', () {
      final vm = ApplicationsViewModel();
      final app = vm.applications.firstWhere((a) => a.id == 'APP-2026-0201');

      expect(app.candidateName, equals('Siti Hajar binti Osman'));
      expect(app.candidateId, equals('CGS-2022-7712'));
      expect(app.programme, equals('Doctor of Philosophy (Education)'));
      expect(app.faculty, equals('Faculty of Education'));
      expect(app.applicationType, equals(ApplicationType.pgr12_2VivaVoce));
      expect(app.stage, equals(ApplicationStage.draft));
      expect(app.readiness, equals(ReadinessStatus.actionRequired));
      expect(app.waitingWith, equals(WaitingWithParty.candidate));
      expect(app.actualWordCount, isNull);

      // Supervisors check - Hamzah is External Malaysian Academic with null institution (classification display fallback)
      expect(app.supervisors.length, equals(2));
      expect(app.supervisors.first.name, equals('Prof. Dr. Hamzah Ibrahim'));
      expect(app.supervisors.first.role, equals('Main Supervisor'));
      expect(app.supervisors.first.affiliation, equals('External'));
      expect(app.supervisors.first.institutionName, isNull);
      expect(app.supervisors.first.email, isNull);
      expect(app.supervisors.first.displayInstitutionName, equals('External Malaysian Academic'));
      expect(app.supervisors.first.displayEmail, equals('Not Recorded'));
      expect(app.supervisors.last.name, equals('Assoc. Prof. Dr. Noraini Ahmad'));
      expect(app.supervisors.last.role, equals('Co-Supervisor'));
      expect(app.supervisors.last.affiliation, equals('Internal OUM'));

      // Dossier check - neutral prototype demonstration evidence slots
      expect(app.turnitinSimilarity, equals(18.0));
      expect(app.documents.any((d) => d.name.contains('Full_Thesis_Dissertation_Draft.pdf')), isTrue);
      expect(app.documents.any((d) => d.name.contains('Learning_Centre_Turnitin_Report.pdf')), isTrue);
      expect(app.documents.any((d) => d.name.contains('Thesis_Formatting_Checklist.pdf')), isTrue);
    });

    testWidgets('73. PGR12-2 UI renders Viva Evidence Section, Checklist Dialog, and gates submission', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final report = Pgr12_2SupervisorReport(
        id: 'PGR12-2-APP-2026-0201',
        applicationId: 'APP-2026-0201',
        candidateId: 'CGS-2022-7712',
        candidateName: 'Siti Hajar binti Osman',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus (Kuala Lumpur)',
        icPassportNumber: '880112-14-5589',
        intake: 'January 2021 Intake',
        currentSemester: 'Semester 8',
        researchTitle: 'AI-Driven Adaptive Learning in Malaysian Higher Education',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        candidateActualWordCount: 80000,
        isSupervisorTurnitinConfirmed: false,
        isFormattingChecklistVerifiedBySupervisor: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(
              report: report,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Evidence section title
      expect(find.text('VIVA SUBMISSION REQUIREMENTS & READINESS EVIDENCE'), findsOneWidget);
      expect(find.text('Full Thesis / Dissertation'), findsOneWidget);
      expect(find.text('Turnitin Similarity Report'), findsOneWidget);
      expect(find.text('COMPLIANT'), findsOneWidget);
      expect(find.text('Turnitin Similarity Confirmation'), findsOneWidget);
      expect(find.text('Thesis Formatting Checklist (For PhD & Doctorate ONLY)'), findsOneWidget);

      // Verify Certify & Submit button is disabled because prerequisites are not met
      final submitButtonFinder = find.widgetWithText(ElevatedButton, 'Certify & Submit PGR12-2');
      expect(submitButtonFinder, findsOneWidget);
      final submitButton = tester.widget<ElevatedButton>(submitButtonFinder);
      expect(submitButton.onPressed, isNull);

      // Open formatting checklist dialog
      final verifyChecklistBtn = find.widgetWithText(OutlinedButton, 'Verify Formatting Checklist');
      expect(verifyChecklistBtn, findsOneWidget);
      await tester.ensureVisible(verifyChecklistBtn);
      await tester.tap(verifyChecklistBtn);
      await tester.pumpAndSettle();

      // Check dialog content (15 authoritative items)
      expect(find.text('THESIS / DISSERTATION FORMAT CHECKLIST'), findsOneWidget);
      expect(find.text('Front Cover'), findsOneWidget);
      expect(find.text('Verify & Endorse Checklist'), findsOneWidget);

      // Verify all 15 items first, then endorse inside dialog
      await tester.tap(find.widgetWithText(OutlinedButton, 'Verify All 15 Items'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Verify & Endorse Checklist'));
      await tester.pumpAndSettle();

      // Checklist is now verified in main modal
      expect(find.text('Supervisor: Verified'), findsOneWidget);

      // Confirm Turnitin checkbox
      final checkboxFinder = find.byType(Checkbox).first;
      await tester.ensureVisible(checkboxFinder);
      await tester.tap(checkboxFinder);
      await tester.pumpAndSettle();

      // Button is now enabled!
      final enabledSubmitButton = tester.widget<ElevatedButton>(submitButtonFinder);
      expect(enabledSubmitButton.onPressed, isNotNull);
    });

    test('74. Thesis Formatting Checklist preserves complete 3-tier digital responsibility chain and Office Use Only verification', () {
      final signedDate = DateTime(2026, 8, 20);
      final report = Pgr12_2SupervisorReport(
        id: 'PGR12-2-TEST',
        applicationId: 'APP-2026-0201',
        candidateId: 'CGS-2022-7712',
        candidateName: 'Siti Hajar binti Osman',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus (Kuala Lumpur)',
        icPassportNumber: '880112-14-5589',
        intake: 'January 2021 Intake',
        currentSemester: 'Semester 8',
        researchTitle: 'AI-Driven Adaptive Learning in Malaysian Higher Education',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        isFormattingChecklistCompletedByCandidate: true,
        formattingChecklistCandidateSignedAt: signedDate,
        isFormattingChecklistVerifiedBySupervisor: true,
      );

      // Tier 1: Candidate completed and signed-off
      expect(report.isFormattingChecklistCompletedByCandidate, isTrue);
      expect(report.formattingChecklistCandidateSignedAt, equals(signedDate));

      // Tier 2: Supervisor verified and endorsed
      expect(report.isFormattingChecklistVerifiedBySupervisor, isTrue);

      // Tier 3: Office Use Only / OUMGC verification initial state
      expect(report.isFormattingChecklistOfficeVerified, isFalse);
      expect(report.formattingChecklistOfficeVerifiedBy, isNull);
      expect(report.formattingChecklistOfficeVerifiedAt, isNull);
      expect(report.formattingChecklistOfficeRemarks, isNull);

      // Items have Office verification support
      final item = report.formattingChecklistItems.first;
      expect(item.isOfficeVerified, isFalse);
      expect(item.officeRemarks, isNull);

      // Office role verification simulation
      final officeVerifiedAt = DateTime(2026, 8, 25);
      report.formattingChecklistItems[0] = item.copyWith(
        isOfficeVerified: true,
        officeRemarks: 'Format verified compliant with OUM guidelines',
      );
      report.isFormattingChecklistOfficeVerified = true;
      report.formattingChecklistOfficeVerifiedBy = 'OUMGC Examination Secretariat';
      report.formattingChecklistOfficeVerifiedAt = officeVerifiedAt;
      report.formattingChecklistOfficeRemarks = 'All 15 format specifications verified.';

      expect(report.isFormattingChecklistOfficeVerified, isTrue);
      expect(report.formattingChecklistOfficeVerifiedBy, equals('OUMGC Examination Secretariat'));
      expect(report.formattingChecklistOfficeVerifiedAt, equals(officeVerifiedAt));
      expect(report.formattingChecklistOfficeRemarks, equals('All 15 format specifications verified.'));
      expect(report.formattingChecklistItems.first.isOfficeVerified, isTrue);
      expect(report.formattingChecklistItems.first.officeRemarks, equals('Format verified compliant with OUM guidelines'));
    });
  });
}

