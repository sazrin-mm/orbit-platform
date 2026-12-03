import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/canonical.dart';

void main() {
  group('ORBIT Phase 2B — System Architecture Integration Tests', () {
    // =========================================================================
    // 2B-3: Candidate -> Programme -> Faculty Integration
    // =========================================================================
    group('2B-3: Candidate / Programme / Faculty Derivation Chain', () {
      test('Candidate derives owning Faculty strictly via Programme registry', () {
        const candidate = Candidate(
          candidateId: 'CAND-PHD-EDU-001',
          studentId: 'CGS01899031',
          fullName: 'Ahmad Razak bin Ismail',
          email: 'ahmad.razak@oum.edu.my',
          programmeId: 'PRG-PHD-EDU',
          intakeSemesterCode: '221',
          currentStageCode: 'PRP-01',
        );

        // Faculty is derived through Programme -> Owning Faculty
        expect(candidate.programmeId, equals('PRG-PHD-EDU'));
        expect(candidate.owningFacultyId, equals('FAC-FoE'));
        expect(candidate.faculty, equals('FAC-FoE'));
        expect(candidate.isDoctoral, isTrue);
        expect(candidate.programmeLevelCode, equals(6));
      });

      test('Compatibility adapter derives owning faculty and checks level', () {
        expect(
          CanonicalCompatibilityAdapter.deriveOwningFacultyId('PRG-PHD-EDU'),
          equals('FAC-FoE'),
        );
        expect(
          CanonicalCompatibilityAdapter.deriveOwningFacultyId('PRG-DBA'),
          equals('FAC-FBM'),
        );
        expect(
          CanonicalCompatibilityAdapter.deriveOwningFacultyId('PRG-MN'),
          equals('FAC-FTAS'),
        );
        expect(
          CanonicalCompatibilityAdapter.isDoctoralProgramme('PRG-PHD-EDU'),
          isTrue,
        );
        expect(
          CanonicalCompatibilityAdapter.isDoctoralProgramme('PRG-MN'),
          isFalse,
        );
      });

      test('Nursing programmes (MN and DN) belong strictly to FAC-FTAS', () {
        final mnFaculty =
            CanonicalCompatibilityAdapter.deriveOwningFacultyId('PRG-MN');
        final dnFaculty =
            CanonicalCompatibilityAdapter.deriveOwningFacultyId('PRG-DN');

        expect(mnFaculty, equals('FAC-FTAS'));
        expect(dnFaculty, equals('FAC-FTAS'));
        expect(mnFaculty, isNot(equals('FBSS')));
        expect(mnFaculty, isNot(equals('FAMS')));
      });

      test('Candidate identity is unique and not duplicated across cycles', () {
        const c1 = Candidate(
          candidateId: 'CAND-001',
          studentId: 'S001',
          fullName: 'Test Candidate',
          email: 'test@oum.edu.my',
          programmeId: 'PRG-PHD-IT',
          intakeSemesterCode: '231',
          currentStageCode: 'PRP-01',
        );
        const c2 = Candidate(
          candidateId: 'CAND-001',
          studentId: 'S001',
          fullName: 'Test Candidate (Resubmission)',
          email: 'test@oum.edu.my',
          programmeId: 'PRG-PHD-IT',
          intakeSemesterCode: '231',
          currentStageCode: 'PRP-R1',
        );

        expect(c1, equals(c2));
      });

      test('Authoritative APP-2026-0103 / Siti Sarah programme, faculty, and locking invariant', () {
        // Authoritative resolution of Siti Sarah application case
        final programme = ProgrammeRegistry.getById('PRG-PHD-EDU');
        expect(programme, isNotNull);
        expect(programme!.canonicalProgrammeCode, equals('PHD(EDU)'));
        expect(programme.programmeName, equals('Doctor of Philosophy (Education)'));
        expect(programme.programmeLevelCode, equals(6));
        expect(programme.owningFacultyId, equals('FAC-FoE'));

        // Faculty resolves to Faculty of Education
        final faculty = FacultyRegistry.getById(programme.owningFacultyId);
        expect(faculty?.officialFacultyName, equals('Faculty of Education'));

        // Verification routing: Supervisor != PD (Harvinder) -> PD
        final verifier = WorkflowRelationshipResolver.resolveVerifierAcademicId(
          supervisorAcademicId: 'ACAD-ROSLI',
          programmeId: 'PRG-PHD-EDU',
        );
        expect(verifier, equals(AcademicRegistry.assocProfHarvinderKaur.academicId));

        // Siti Sarah stage 'readyForPgc' is strictly locked
        expect(WorkflowRelationshipResolver.canSupervisorEditCase('readyForPgc'), isFalse);
        expect(WorkflowRelationshipResolver.canEndorseReadiness('readyForPgc'), isFalse);
      });
    });

    // =========================================================================
    // 2B-4: Academic / Assignment / Appointment Wiring
    // =========================================================================
    group('2B-4: Academic Identity & Organisational Role Assignments', () {
      test('ONE Academic identity: Prof. Hamzah persona invariants', () {
        final hamzah = AcademicRegistry.profHamzah;

        expect(hamzah.academicId, equals('ACAD-HAMZAH'));
        expect(hamzah.legalName, isNull);
        expect(hamzah.displayLegalName, equals('Not Recorded'));
        expect(hamzah.academicRank, equals(AcademicRank.professor));
        expect(hamzah.academicCategory, equals(AcademicCategory.externalMalaysian));
        expect(hamzah.isExternal, isTrue);
        expect(hamzah.isInternal, isFalse);

        expect(hamzah.employerInstitution, isNull);
        expect(hamzah.displayEmployerInstitution, equals('External Malaysian Academic'));
        expect(hamzah.email, isNull);
        expect(hamzah.displayEmail, equals('Not Recorded'));

        // Primary Faculty Affiliation
        final primaryFaculty =
            AcademicRegistry.getPrimaryFacultyId(hamzah.academicId);
        expect(primaryFaculty, equals('FAC-FoE'));
      });

      test('Organisational assignments link to Academic, not separate person databases', () {
        // Dean of FoE (Assoc. Prof. Dr. Mahani binti Abdul Malik)
        final foeDeanId = OrganisationalAssignmentResolver.getActiveDeanAcademicId('FAC-FoE');
        expect(foeDeanId, isNotNull);
        expect(foeDeanId, equals(AcademicRegistry.assocProfMahani.academicId));

        // Programme Director for PhD Education (Assoc. Prof. Dr. Harvinder Kaur)
        final pdEduId = OrganisationalAssignmentResolver.getActiveProgrammeDirectorAcademicId('PRG-PHD-EDU');
        expect(pdEduId, isNotNull);
        expect(pdEduId, equals(AcademicRegistry.assocProfHarvinderKaur.academicId));

        // Budget Coordinator for FoE
        final foeBc = OrganisationalAssignmentResolver.budgetCoordinatorAssignments
            .firstWhere((bc) => bc.facultyId == 'FAC-FoE');
        expect(foeBc.costCentreCode, equals('5430'));
        expect(foeBc.budgetCode, equals('611004'));
      });
    });

    // =========================================================================
    // 2B-5: Supervisor / PGR12 Workflow Wiring
    // =========================================================================
    group('2B-5: Supervisor Roster, Capacity, Scope & PGR12 Workflow', () {
      test('Prof. Hamzah active doctoral roster is exactly four (4) candidates', () {
        final appointments = SupervisionResolver.getActiveDoctorialSupervisees(
          AcademicRegistry.profHamzah.academicId,
        );

        expect(appointments.length, equals(4));

        final candidateIds = appointments.map((a) => a.candidateId).toSet();
        expect(candidateIds, contains('CAND-AHMAD-RAZAK'));
        expect(candidateIds, contains('CAND-CHONG-MEI-LING'));
        expect(candidateIds, contains('CAND-KAVITHA-RAJAN'));
        expect(candidateIds, contains('CAND-SITI-HAJAR-OSMAN'));
      });

      test('Grace Wong Ling (MN, Level 5, FAC-FTAS) is strictly EXCLUDED from Prof. Hamzah', () {
        final isGraceSupervisee = SupervisionResolver.isSuperviseeOf(
          AcademicRegistry.profHamzah.academicId,
          'CAND-GRACE-WONG-LING',
        );

        expect(isGraceSupervisee, isFalse);

        // Verify Grace Wong is supervised by Faridah Yusof
        final graceSupervisor =
            SupervisionResolver.resolveMainSupervisorId('CAND-GRACE-WONG-LING');
        expect(graceSupervisor, equals('ACAD-FARIDAH-YUSOF'));
        expect(graceSupervisor, isNot(equals(AcademicRegistry.profHamzah.academicId)));

        // Compatibility adapter check
        expect(
          CanonicalCompatibilityAdapter.isGraceWongExcludedFromSupervisor(
            AcademicRegistry.profHamzah.academicId,
          ),
          isTrue,
        );
      });

      test('Supervisor capacity enforces canonical rank maxima (50 / 45 / 40 / 20)', () {
        // Prof. Hamzah (Professor): 50 max, 4 active, 46 available
        final hamzahCap = SupervisionResolver.getSupervisorCapacity(
          AcademicRegistry.profHamzah.academicId,
        );
        expect(hamzahCap.maxCapacity, equals(50));
        expect(hamzahCap.activeDoctoralCount, equals(4));
        expect(hamzahCap.availableSlots, equals(46));

        // Capacity resolution for other ranks
        expect(
          SupervisionResolver.getSupervisorCapacity('ACAD-FARIDAH-YUSOF').maxCapacity,
          equals(20), // conservative default for unregistered academic
        );
      });

      test('PGR12 Stage-Locking Guard enforces business-logic boundary', () {
        // Supervisor editable stages: ONLY draft, returnedForAction, returnedForAmendment
        expect(WorkflowRelationshipResolver.canSupervisorEditCase('draft'), isTrue);
        expect(WorkflowRelationshipResolver.canSupervisorEditCase('returnedForAction'), isTrue);
        expect(WorkflowRelationshipResolver.canSupervisorEditCase('returnedForAmendment'), isTrue);

        // All other stages are strictly LOCKED for supervisor mutation
        expect(WorkflowRelationshipResolver.canSupervisorEditCase('submitted'), isFalse);
        expect(WorkflowRelationshipResolver.canSupervisorEditCase('supervisorVerification'), isFalse);
        expect(WorkflowRelationshipResolver.canSupervisorEditCase('blockedAdditionalInfo'), isFalse);
        expect(WorkflowRelationshipResolver.canSupervisorEditCase('facultyReview'), isFalse);
        expect(WorkflowRelationshipResolver.canSupervisorEditCase('oumgcVerification'), isFalse);
        expect(WorkflowRelationshipResolver.canSupervisorEditCase('readyForPgc'), isFalse);
        expect(WorkflowRelationshipResolver.canSupervisorEditCase('submittedToPgc'), isFalse);
        expect(WorkflowRelationshipResolver.canSupervisorEditCase('pgcConsideration'), isFalse);
        expect(WorkflowRelationshipResolver.canSupervisorEditCase('mjpauApproved'), isFalse);
        expect(WorkflowRelationshipResolver.canSupervisorEditCase('approved'), isFalse);
        expect(WorkflowRelationshipResolver.canSupervisorEditCase('rejected'), isFalse);

        // canEndorseReadiness shares identical locking guard
        expect(WorkflowRelationshipResolver.canEndorseReadiness('readyForPgc'), isFalse);
        expect(WorkflowRelationshipResolver.canEndorseReadiness('facultyReview'), isFalse);
        expect(WorkflowRelationshipResolver.canEndorseReadiness('draft'), isTrue);
      });

      test('PGR12 Conflict Routing: Supervisor == PD routes to Dean; otherwise to PD', () {
        // Case 1: Supervisor (Hamzah) != PD (assocProfHarvinderKaur) for PRG-PHD-EDU -> routes to PD
        final verifierStandard = WorkflowRelationshipResolver.resolveVerifierAcademicId(
          supervisorAcademicId: AcademicRegistry.profHamzah.academicId,
          programmeId: 'PRG-PHD-EDU',
        );
        expect(verifierStandard, equals(AcademicRegistry.assocProfHarvinderKaur.academicId));

        // Case 2: Supervisor == PD (assocProfHarvinderKaur) -> CONFLICT routes to Dean of FoE (assocProfMahani)
        final verifierConflict = WorkflowRelationshipResolver.resolveVerifierAcademicId(
          supervisorAcademicId: AcademicRegistry.assocProfHarvinderKaur.academicId,
          programmeId: 'PRG-PHD-EDU',
        );
        expect(verifierConflict, equals(AcademicRegistry.assocProfMahani.academicId));
      });

      test('PGR12-2 Viva Voce invariant: strictly zero Supervisor Examiner nominations', () {
        expect(
          WorkflowRelationshipResolver.validateZeroSupervisorExaminerNominations(0),
          isTrue,
        );
        expect(
          WorkflowRelationshipResolver.validateZeroSupervisorExaminerNominations(1),
          isFalse,
        );
        expect(
          WorkflowRelationshipResolver.validateZeroSupervisorExaminerNominations(2),
          isFalse,
        );

        // Application type check
        expect(
          WorkflowRelationshipResolver.isSupervisorExaminerNominationAllowed('PGR12-2'),
          isFalse,
        );
        expect(
          WorkflowRelationshipResolver.isSupervisorExaminerNominationAllowed('PGR12-1'),
          isTrue,
        );
      });
    });

    // =========================================================================
    // 2B-6: Research Stage / AssessmentAttempt / Panel Wiring
    // =========================================================================
    group('2B-6: Research Stage, AssessmentAttempt & Panel Wiring', () {
      test('Authoritative 19 canonical Research Stages are preserved', () {
        expect(ResearchStageRegistry.allStages.length, equals(19));
        expect(ResearchStageRegistry.stageCount, equals(19));
        expect(ResearchStageRegistry.getByCode('PRE-01'), isNotNull);
        expect(ResearchStageRegistry.getByCode('PRP-01'), isNotNull);
        expect(ResearchStageRegistry.getByCode('PRP-R1'), isNotNull);
        expect(ResearchStageRegistry.getByCode('THS-01'), isNotNull);
        expect(ResearchStageRegistry.getByCode('VVA-01'), isNotNull);
        expect(ResearchStageRegistry.getByCode('VVA-R1'), isNotNull);
        expect(ResearchStageRegistry.getByCode('CMP-01'), isNotNull);
      });

      test('Repeated PD/Viva cycles use data-driven attempt sequence (attemptNo + previousAttemptId)', () {
        final attempt1 = ResearchAssessmentAttempt(
          assessmentAttemptId: 'ATT-CHONG-MEI-PD-1',
          candidateId: 'CAND-CHONG-MEI-LING',
          applicationCaseId: 'APP-CHONG-MEI-PD-1',
          assessmentType: AssessmentType.proposalDefence,
          attemptNo: 1,
          createdAt: DateTime(2023, 1, 1),
          outcomeCode: 'PD-RESUBMIT',
        );

        final attempt2 = WorkflowRelationshipResolver.createRepeatAttempt(
          newAttemptId: 'ATT-CHONG-MEI-PD-2',
          previousAttempt: attempt1,
          applicationCaseId: 'APP-CHONG-MEI-PD-2',
        );

        expect(attempt2.attemptNo, equals(2));
        expect(attempt2.previousAttemptId, equals('ATT-CHONG-MEI-PD-1'));
        expect(attempt2.candidateId, equals(attempt1.candidateId)); // same Candidate
        expect(attempt2.isRepeatAttempt, isTrue);
        expect(attempt2.isInitialAttempt, isFalse);

        // Resolve next attempt number helper
        final nextNo = WorkflowRelationshipResolver.resolveNextAttemptNumber(
          [attempt1, attempt2],
          AssessmentType.proposalDefence,
        );
        expect(nextNo, equals(3));
      });

      test('PanelNomination and PanelAppointment entities correctly link to AssessmentAttempt', () {
        final nomination = PanelNomination(
          nominationId: 'NOM-001',
          assessmentAttemptId: 'ATT-CHONG-MEI-PD-1',
          nomineeName: 'Prof. Dr. Zulkifli',
          institution: 'Universiti Malaya',
          email: 'zulkifli@um.edu.my',
          qualification: 'PhD in Education',
          fieldOfExpertise: 'Curriculum Development',
          nominationRoute: NominationRoute.routeA,
          cvStatus: CvStatus.available,
          nominatedAt: DateTime(2026, 1, 1),
        );

        expect(nomination.assessmentAttemptId, equals('ATT-CHONG-MEI-PD-1'));
        expect(nomination.isCvReady, isTrue);
        expect(nomination.nominationRoute, equals(NominationRoute.routeA));

        const appointment = PanelAppointment(
          panelAppointmentId: 'PANEL-001',
          assessmentAttemptId: 'ATT-CHONG-MEI-PD-1',
          academicId: 'ACAD-PROF-ZULKIFLI',
          panelRole: PanelRole.assessor,
          nominationId: 'NOM-001',
          appointmentStatus: PanelAppointmentStatus.acceptedByAcademic,
          isExternal: true,
        );

        expect(appointment.assessmentAttemptId, equals('ATT-CHONG-MEI-PD-1'));
        expect(appointment.panelRole, equals(PanelRole.assessor));
        expect(appointment.panelRole.code, equals('ASSESSOR'));
        expect(appointment.isPayable, isTrue);
      });
    });

    // =========================================================================
    // 2B-7: Payment / Budget Relationship Wiring
    // =========================================================================
    group('2B-7: Payment / Budget Relational Chain', () {
      test('PaymentRecord resolves full relational chain', () {
        final paymentRecord = CanonicalCompatibilityAdapter.buildPaymentRecord(
          paymentRecordId: 'PAY-2026-0001',
          academicId: AcademicRegistry.profHamzah.academicId,
          appointmentId: 'SVN-HAMZAH-AHMAD-RAZAK',
          candidateId: 'CAND-AHMAD-RAZAK',
          programmeId: 'PRG-PHD-EDU',
          policyRoleName: 'Supervisor (Phase 1 — Proposal Defence)',
          honorariumAmount: 2000.0,
        );

        // Full relational chain verified
        expect(paymentRecord.paymentRecordId, equals('PAY-2026-0001'));
        expect(paymentRecord.academicId, equals(AcademicRegistry.profHamzah.academicId));
        expect(paymentRecord.candidateId, equals('CAND-AHMAD-RAZAK'));
        expect(paymentRecord.programmeId, equals('PRG-PHD-EDU'));
        expect(paymentRecord.facultyId, equals('FAC-FoE'));
        expect(paymentRecord.costCentreCode, equals('5430'));
        expect(paymentRecord.budgetCode, equals('611004'));
        expect(paymentRecord.budgetAccountId, equals('ACC-FAC-FoE-611004'));
        expect(paymentRecord.honorariumAmount, equals(2000.0));
      });

      test('Universal budget code 611004 and cost centres across all 5 faculties', () {
        expect(
          CanonicalCompatibilityAdapter.resolveCostCentreForFaculty('FAC-FBM'),
          equals('5410'),
        );
        expect(
          CanonicalCompatibilityAdapter.resolveCostCentreForFaculty('FAC-FSSH'),
          equals('5420'),
        );
        expect(
          CanonicalCompatibilityAdapter.resolveCostCentreForFaculty('FAC-FoE'),
          equals('5430'),
        );
        expect(
          CanonicalCompatibilityAdapter.resolveCostCentreForFaculty('FAC-FTAS'),
          equals('5440'),
        );
        expect(
          CanonicalCompatibilityAdapter.resolveCostCentreForFaculty('FAC-FCA'),
          equals('5450'),
        );
        expect(
          CanonicalCompatibilityAdapter.universalBudgetCode,
          equals('611004'),
        );
      });

      test('Reviewer payability constraint: only external panel members appointed as Reviewer', () {
        final reviewerPolicy = PaymentPolicyReference.externalReviewer;

        expect(reviewerPolicy.fullHonorariumRate, equals(150.0));
        expect(
          reviewerPolicy.readinessTrigger,
          equals(PaymentTrigger.reviewerCorrectionApproved),
        );
        expect(
          reviewerPolicy.description,
          contains('Payable exclusively to external panel members appointed as Reviewer'),
        );
      });

      test('Reviewer Payment Classification A: Regular Internal OUM Reviewer -> RM0 (SALARIED_INTERNAL)', () {
        // 1. Evaluated via PaymentTreatment
        final eligibleByTreatment = PaymentPolicyRegistry.isReviewerEligibleForHonorarium(
          hasFormalReviewerAppointment: true,
          wasAppointedAssessorOrExaminerOnSameAttempt: true,
          paymentTreatment: PaymentTreatment.salariedInternal,
        );
        expect(eligibleByTreatment, isFalse);
        expect(
          PaymentPolicyRegistry.calculateReviewerPayableAmount(
            hasFormalReviewerAppointment: true,
            wasAppointedAssessorOrExaminerOnSameAttempt: true,
            paymentTreatment: PaymentTreatment.salariedInternal,
          ),
          equals(0.0),
        );

        // 2. Evaluated via AcademicCategory (regularFaculty)
        final eligibleByCategory = PaymentPolicyRegistry.isReviewerEligibleByCategory(
          hasFormalReviewerAppointment: true,
          wasAppointedAssessorOrExaminerOnSameAttempt: true,
          academicCategory: AcademicCategory.regularFaculty,
        );
        expect(eligibleByCategory, isFalse);
        expect(
          PaymentPolicyRegistry.calculateReviewerPayableAmountByCategory(
            hasFormalReviewerAppointment: true,
            wasAppointedAssessorOrExaminerOnSameAttempt: true,
            academicCategory: AcademicCategory.regularFaculty,
          ),
          equals(0.0),
        );

        // 3. Evaluated via verifyReviewerEligibility with attempt panel appointments
        final appointments = [
          const PanelAppointment(
            panelAppointmentId: 'PA-001',
            assessmentAttemptId: 'ATT-2026-PD-1',
            academicId: 'ACAD-INTERNAL-01',
            panelRole: PanelRole.assessor,
            appointmentStatus: PanelAppointmentStatus.completed,
            isExternal: false,
          ),
          const PanelAppointment(
            panelAppointmentId: 'PA-002',
            assessmentAttemptId: 'ATT-2026-PD-1',
            academicId: 'ACAD-INTERNAL-01',
            panelRole: PanelRole.reviewer,
            appointmentStatus: PanelAppointmentStatus.acceptedByAcademic,
            isExternal: false,
          ),
        ];
        final isEligible = PaymentPolicyRegistry.verifyReviewerEligibility(
          reviewerAcademicId: 'ACAD-INTERNAL-01',
          assessmentAttemptId: 'ATT-2026-PD-1',
          appointmentsOnAttempt: appointments,
          paymentTreatment: PaymentTreatment.salariedInternal,
        );
        expect(isEligible, isFalse);
      });

      test('Reviewer Payment Classification B: Adjunct Assessor/Examiner + Reviewer, same attempt -> RM150 entitlement', () {
        const adjunctAcademic = Academic(
          academicId: 'ACAD-ADJUNCT-01',
          title: 'Prof. Dr.',
          legalName: 'Prof. Adjunct Specialist',
          academicRank: AcademicRank.professor,
          institutionalRelationship: InstitutionalRelationship.internal,
          academicCategory: AcademicCategory.adjunctProfessor,
          paymentTreatment: PaymentTreatment.directHonorarium,
          employerInstitution: 'Open University Malaysia',
          email: 'adjunct@oum.edu.my',
        );
        expect(adjunctAcademic.institutionalRelationship, equals(InstitutionalRelationship.internal));
        expect(adjunctAcademic.academicCategory, equals(AcademicCategory.adjunctProfessor));
        expect(adjunctAcademic.isInternal, isTrue);
        expect(adjunctAcademic.isExternal, isFalse);

        // Adjunct Professor holds directHonorarium payment treatment exception
        expect(
          PaymentPolicyRegistry.resolvePaymentTreatmentForCategory(AcademicCategory.adjunctProfessor),
          equals(PaymentTreatment.directHonorarium),
        );

        final isEligible = PaymentPolicyRegistry.isReviewerEligibleByCategory(
          hasFormalReviewerAppointment: true,
          wasAppointedAssessorOrExaminerOnSameAttempt: true,
          academicCategory: AcademicCategory.adjunctProfessor,
        );
        expect(isEligible, isTrue);

        final payable = PaymentPolicyRegistry.calculateReviewerPayableAmountByCategory(
          hasFormalReviewerAppointment: true,
          wasAppointedAssessorOrExaminerOnSameAttempt: true,
          academicCategory: AcademicCategory.adjunctProfessor,
        );
        expect(payable, equals(150.0));

        // Evaluated via verifyReviewerEligibility on same attempt
        final appointments = [
          const PanelAppointment(
            panelAppointmentId: 'PA-ADJ-001',
            assessmentAttemptId: 'ATT-2026-PD-1',
            academicId: 'ACAD-ADJUNCT-01',
            panelRole: PanelRole.assessor,
            appointmentStatus: PanelAppointmentStatus.completed,
          ),
          const PanelAppointment(
            panelAppointmentId: 'PA-ADJ-002',
            assessmentAttemptId: 'ATT-2026-PD-1',
            academicId: 'ACAD-ADJUNCT-01',
            panelRole: PanelRole.reviewer,
            appointmentStatus: PanelAppointmentStatus.acceptedByAcademic,
          ),
        ];
        final isVerified = PaymentPolicyRegistry.verifyReviewerEligibility(
          reviewerAcademicId: 'ACAD-ADJUNCT-01',
          assessmentAttemptId: 'ATT-2026-PD-1',
          appointmentsOnAttempt: appointments,
          paymentTreatment: PaymentTreatment.directHonorarium,
        );
        expect(isVerified, isTrue);
      });

      test('Reviewer Payment Classification C: External Assessor/Examiner + Reviewer, same attempt -> RM150 entitlement', () {
        for (final category in [AcademicCategory.externalMalaysian, AcademicCategory.externalInternational]) {
          expect(
            PaymentPolicyRegistry.resolvePaymentTreatmentForCategory(category),
            equals(PaymentTreatment.directHonorarium),
          );

          final isEligible = PaymentPolicyRegistry.isReviewerEligibleByCategory(
            hasFormalReviewerAppointment: true,
            wasAppointedAssessorOrExaminerOnSameAttempt: true,
            academicCategory: category,
          );
          expect(isEligible, isTrue);

          final payable = PaymentPolicyRegistry.calculateReviewerPayableAmountByCategory(
            hasFormalReviewerAppointment: true,
            wasAppointedAssessorOrExaminerOnSameAttempt: true,
            academicCategory: category,
          );
          expect(payable, equals(150.0));
        }

        // Evaluated via verifyReviewerEligibility on same attempt for External
        final appointments = [
          const PanelAppointment(
            panelAppointmentId: 'PA-EXT-001',
            assessmentAttemptId: 'ATT-2026-PD-1',
            academicId: 'ACAD-EXTERNAL-01',
            panelRole: PanelRole.examiner,
            appointmentStatus: PanelAppointmentStatus.completed,
          ),
          const PanelAppointment(
            panelAppointmentId: 'PA-EXT-002',
            assessmentAttemptId: 'ATT-2026-PD-1',
            academicId: 'ACAD-EXTERNAL-01',
            panelRole: PanelRole.reviewer,
            appointmentStatus: PanelAppointmentStatus.acceptedByAcademic,
          ),
        ];
        final isVerified = PaymentPolicyRegistry.verifyReviewerEligibility(
          reviewerAcademicId: 'ACAD-EXTERNAL-01',
          assessmentAttemptId: 'ATT-2026-PD-1',
          appointmentsOnAttempt: appointments,
          paymentTreatment: PaymentTreatment.directHonorarium,
        );
        expect(isVerified, isTrue);
      });

      test('Reviewer Payment Classification D: Direct-honorarium academic with Reviewer appointment but no qualifying prior panel service -> RM0', () {
        // D1: Missing formal appointment
        final missingAppointment = PaymentPolicyRegistry.isReviewerEligibleByCategory(
          hasFormalReviewerAppointment: false,
          wasAppointedAssessorOrExaminerOnSameAttempt: true,
          academicCategory: AcademicCategory.externalMalaysian,
        );
        expect(missingAppointment, isFalse);
        expect(
          PaymentPolicyRegistry.calculateReviewerPayableAmountByCategory(
            hasFormalReviewerAppointment: false,
            wasAppointedAssessorOrExaminerOnSameAttempt: true,
            academicCategory: AcademicCategory.externalMalaysian,
          ),
          equals(0.0),
        );

        // D2: Appointee did NOT serve as Assessor or Examiner on same attempt
        final notAssessorOrExaminer = PaymentPolicyRegistry.isReviewerEligibleByCategory(
          hasFormalReviewerAppointment: true,
          wasAppointedAssessorOrExaminerOnSameAttempt: false,
          academicCategory: AcademicCategory.externalMalaysian,
        );
        expect(notAssessorOrExaminer, isFalse);
        expect(
          PaymentPolicyRegistry.calculateReviewerPayableAmountByCategory(
            hasFormalReviewerAppointment: true,
            wasAppointedAssessorOrExaminerOnSameAttempt: false,
            academicCategory: AcademicCategory.externalMalaysian,
          ),
          equals(0.0),
        );

        // D3: Adjunct Professor with missing appointment
        final adjunctMissingAppt = PaymentPolicyRegistry.isReviewerEligibleByCategory(
          hasFormalReviewerAppointment: false,
          wasAppointedAssessorOrExaminerOnSameAttempt: true,
          academicCategory: AcademicCategory.adjunctProfessor,
        );
        expect(adjunctMissingAppt, isFalse);
        expect(
          PaymentPolicyRegistry.calculateReviewerPayableAmountByCategory(
            hasFormalReviewerAppointment: false,
            wasAppointedAssessorOrExaminerOnSameAttempt: true,
            academicCategory: AcademicCategory.adjunctProfessor,
          ),
          equals(0.0),
        );

        // D4: verifyReviewerEligibility when only Reviewer is appointed, no Assessor/Examiner
        final appointmentsNoAssessor = [
          const PanelAppointment(
            panelAppointmentId: 'PA-EXT-003',
            assessmentAttemptId: 'ATT-2026-PD-1',
            academicId: 'ACAD-EXTERNAL-02',
            panelRole: PanelRole.reviewer,
            appointmentStatus: PanelAppointmentStatus.acceptedByAcademic,
          ),
        ];
        final isVerifiedNoAssessor = PaymentPolicyRegistry.verifyReviewerEligibility(
          reviewerAcademicId: 'ACAD-EXTERNAL-02',
          assessmentAttemptId: 'ATT-2026-PD-1',
          appointmentsOnAttempt: appointmentsNoAssessor,
          paymentTreatment: PaymentTreatment.directHonorarium,
        );
        expect(isVerifiedNoAssessor, isFalse);
      });

      test('Reviewer Payment Classification E: Different assessment attempt -> RM0', () {
        // Appointee served as Assessor on Attempt 1, but is appointed as Reviewer on Attempt 2
        // without prior Assessor/Examiner appointment on Attempt 2.
        final appointmentsAcrossAttempts = [
          const PanelAppointment(
            panelAppointmentId: 'PA-ATT1-001',
            assessmentAttemptId: 'ATT-2026-PD-1',
            academicId: 'ACAD-EXTERNAL-01',
            panelRole: PanelRole.assessor,
            appointmentStatus: PanelAppointmentStatus.completed,
          ),
          const PanelAppointment(
            panelAppointmentId: 'PA-ATT2-001',
            assessmentAttemptId: 'ATT-2026-PD-2',
            academicId: 'ACAD-EXTERNAL-01',
            panelRole: PanelRole.reviewer,
            appointmentStatus: PanelAppointmentStatus.acceptedByAcademic,
          ),
        ];

        // Attempt-matching invariant: Attempt 2 has no qualifying Assessor/Examiner service for this academic
        final isEligibleOnAttempt2 = PaymentPolicyRegistry.verifyReviewerEligibility(
          reviewerAcademicId: 'ACAD-EXTERNAL-01',
          assessmentAttemptId: 'ATT-2026-PD-2',
          appointmentsOnAttempt: appointmentsAcrossAttempts,
          paymentTreatment: PaymentTreatment.directHonorarium,
        );
        expect(isEligibleOnAttempt2, isFalse);

        // Also test for Adjunct Professor across different attempts
        final isAdjunctEligibleOnAttempt2 = PaymentPolicyRegistry.verifyReviewerEligibility(
          reviewerAcademicId: 'ACAD-ADJUNCT-01',
          assessmentAttemptId: 'ATT-2026-PD-2',
          appointmentsOnAttempt: [
            const PanelAppointment(
              panelAppointmentId: 'PA-ADJ-ATT1-001',
              assessmentAttemptId: 'ATT-2026-PD-1',
              academicId: 'ACAD-ADJUNCT-01',
              panelRole: PanelRole.assessor,
              appointmentStatus: PanelAppointmentStatus.completed,
            ),
            const PanelAppointment(
              panelAppointmentId: 'PA-ADJ-ATT2-001',
              assessmentAttemptId: 'ATT-2026-PD-2',
              academicId: 'ACAD-ADJUNCT-01',
              panelRole: PanelRole.reviewer,
              appointmentStatus: PanelAppointmentStatus.acceptedByAcademic,
            ),
          ],
          paymentTreatment: PaymentTreatment.directHonorarium,
        );
        expect(isAdjunctEligibleOnAttempt2, isFalse);
      });
    });

    // =========================================================================
    // Role-Based Analytics Scope Queries (Relationship-Ready)
    // =========================================================================
    group('Role-Based Analytics Scope Resolver', () {
      test('Dean Scope resolves faculty and all programmes in that faculty', () {
        // Test Mahani as Dean of FoE
        final foeDeanScope = AnalyticsScopeResolver.getDeanScope(
          AcademicRegistry.assocProfMahani.academicId,
        );

        expect(foeDeanScope.isActive, isTrue);
        expect(foeDeanScope.facultyId, equals('FAC-FoE'));
        expect(foeDeanScope.programmeIds, contains('PRG-PHD-EDU'));
        expect(foeDeanScope.programmeIds, contains('PRG-MED'));
      });

      test('Programme Director Scope resolves assigned programmes', () {
        final pdScope = AnalyticsScopeResolver.getProgrammeDirectorScope(
          AcademicRegistry.assocProfHarvinderKaur.academicId,
        );

        expect(pdScope.isActive, isTrue);
        expect(pdScope.programmeIds, contains('PRG-PHD-EDU'));
      });

      test('Budget Coordinator Scope resolves faculty, cost centre, and budget code', () {
        // FoE BC
        final foeBc = OrganisationalAssignmentResolver.budgetCoordinatorAssignments
            .firstWhere((bc) => bc.facultyId == 'FAC-FoE');
        final bcScope = AnalyticsScopeResolver.getBudgetCoordinatorScope(
          foeBc.academicId,
        );

        expect(bcScope.isActive, isTrue);
        expect(bcScope.facultyIds, contains('FAC-FoE'));
        expect(bcScope.costCentreCodes, contains('5430'));
      });

      test('PGC Scope resolves relevant governance stages', () {
        final pgcAcademic = OrganisationalAssignmentResolver.pgcMemberships.first;
        final pgcScope = AnalyticsScopeResolver.getPgcScope(pgcAcademic.academicId);

        expect(pgcScope.isActive, isTrue);
        expect(pgcScope.relevantStages, contains('readyForPgc'));
        expect(pgcScope.relevantStages, contains('submittedToPgc'));
        expect(pgcScope.relevantStages, contains('pgcConsideration'));
      });

      test('OUMGC Institutional Scope spans all faculties institution-wide', () {
        final oumgcScope = AnalyticsScopeResolver.getOumgcInstitutionalScope();

        expect(oumgcScope.isInstitutionWide, isTrue);
        expect(oumgcScope.facultyIds.length, equals(5));
        expect(oumgcScope.programmeIds.length, equals(34));
      });

      test('Supervisor Doctoral Scope returns active doctoral candidates only', () {
        final candidateIds = AnalyticsScopeResolver.getSupervisorDoctoralScope(
          AcademicRegistry.profHamzah.academicId,
        );

        expect(candidateIds.length, equals(4));
        expect(candidateIds, contains('CAND-AHMAD-RAZAK'));
        expect(candidateIds, contains('CAND-CHONG-MEI-LING'));
        expect(candidateIds, contains('CAND-KAVITHA-RAJAN'));
        expect(candidateIds, contains('CAND-SITI-HAJAR-OSMAN'));
        expect(candidateIds, isNot(contains('CAND-GRACE-WONG-LING')));
      });
    });
  });
}

