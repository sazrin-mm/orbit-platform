import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/canonical.dart';

void main() {
  group('ORBIT Phase 2A — Canonical Foundation Test Suite', () {
    // =========================================================================
    // 1. CANONICAL FACULTY REGISTRY TESTS
    // =========================================================================
    group('Faculty Registry', () {
      test('Contains exactly five (5) active canonical faculties', () {
        expect(FacultyRegistry.all.length, equals(5));
        final facultyCodes = FacultyRegistry.all.map((f) => f.facultyCode).toSet();
        expect(facultyCodes, equals({'FBM', 'FSSH', 'FoE', 'FTAS', 'FCA'}));
      });

      test('Cost centres are correctly mapped string identifiers', () {
        expect(FacultyRegistry.getByCode('FBM')?.costCentreCode, equals('5410'));
        expect(FacultyRegistry.getByCode('FSSH')?.costCentreCode, equals('5420'));
        expect(FacultyRegistry.getByCode('FoE')?.costCentreCode, equals('5430'));
        expect(FacultyRegistry.getByCode('FTAS')?.costCentreCode, equals('5440'));
        expect(FacultyRegistry.getByCode('FCA')?.costCentreCode, equals('5450'));
      });

      test('Rejects legacy/deprecated faculty codes', () {
        expect(FacultyRegistry.getByCode('FBSS'), isNull);
        expect(FacultyRegistry.getByCode('FEH'), isNull);
        expect(FacultyRegistry.getByCode('FAMS'), isNull);
      });
    });

    // =========================================================================
    // 2. CANONICAL PROGRAMME REGISTRY & LEVEL TESTS
    // =========================================================================
    group('Programme Registry', () {
      test('Contains exactly thirty-four (34) official programmes', () {
        expect(ProgrammeRegistry.totalCount, equals(34));
      });

      test('Contains exactly eleven (11) Level 6 Doctoral programmes', () {
        expect(ProgrammeRegistry.doctoralCount, equals(11));
        final doctoralCodes = ProgrammeRegistry.doctoralProgrammes
            .map((p) => p.canonicalProgrammeCode)
            .toSet();
        expect(
          doctoralCodes,
          equals({
            'DBA',
            'PHD(BA)',
            'PHD(ARTS)',
            'PHD(ARTS)-220',
            'PHD(ARTS)-310',
            'EDD',
            'PHD(EDU)',
            'PHD(ECE)',
            'DN',
            'PHD(SC)',
            'PHD(IT)',
          }),
        );
      });

      test('Contains exactly twenty-three (23) Level 5 Master/PgDip programmes', () {
        expect(ProgrammeRegistry.masterCount, equals(23));
        expect(ProgrammeRegistry.getByCode('PGDT')?.programmeLevelCode, equals(5));
        expect(ProgrammeRegistry.getByCode('MEd')?.programmeLevelCode, equals(5));
        expect(ProgrammeRegistry.getByCode('MEd')?.canonicalProgrammeCode, equals('MEd'));
      });

      test('Every programme links to an active canonical faculty', () {
        for (final p in ProgrammeRegistry.all) {
          final faculty = FacultyRegistry.getById(p.owningFacultyId);
          expect(
            faculty,
            isNotNull,
            reason: '${p.canonicalProgrammeCode} must resolve to a valid faculty',
          );
        }
      });

      test('Nursing programmes (MN and DN) belong strictly to FAC-FTAS', () {
        final mn = ProgrammeRegistry.getByCode('MN');
        final dn = ProgrammeRegistry.getByCode('DN');
        expect(mn?.owningFacultyId, equals('FAC-FTAS'));
        expect(dn?.owningFacultyId, equals('FAC-FTAS'));
      });
    });

    // =========================================================================
    // 3. PROGRAMME CODE NORMALIZATION TESTS
    // =========================================================================
    group('Programme Code Normalization', () {
      test('Normalizes PhD codes with whitespace to canonical format', () {
        expect(Programme.normalizeCode('PHD (ARTS)'), equals('PHD(ARTS)'));
        expect(Programme.normalizeCode('PHD (ARTS) -220'), equals('PHD(ARTS)-220'));
        expect(Programme.normalizeCode('PHD (ARTS)-310'), equals('PHD(ARTS)-310'));
        expect(Programme.normalizeCode('PHD (BA)'), equals('PHD(BA)'));
        expect(Programme.normalizeCode('PHD (IT)'), equals('PHD(IT)'));
      });

      test('Preserves MEd canonical casing', () {
        expect(Programme.normalizeCode('MEd'), equals('MEd'));
        expect(Programme.normalizeCode('med'), equals('MEd'));
      });

      test('Lookup resolves variants to canonical programme', () {
        final prog = ProgrammeRegistry.getByCode('PHD (ARTS)-220');
        expect(prog, isNotNull);
        expect(prog?.canonicalProgrammeCode, equals('PHD(ARTS)-220'));
      });
    });

    // =========================================================================
    // 4. CANONICAL SEMESTER ENGINE TESTS
    // =========================================================================
    group('Semester Engine', () {
      test('Calculates next and previous semesters sequentially', () {
        expect(SemesterEngine.nextSemester('261'), equals('262'));
        expect(SemesterEngine.nextSemester('262'), equals('263'));
        expect(SemesterEngine.nextSemester('263'), equals('271'));
        expect(SemesterEngine.previousSemester('271'), equals('263'));
        expect(SemesterEngine.previousSemester('263'), equals('262'));
        expect(SemesterEngine.previousSemester('262'), equals('261'));
      });

      test('Adds semesters correctly across calendar years', () {
        expect(SemesterEngine.addSemesters('261', 3), equals('271'));
        expect(SemesterEngine.addSemesters('261', 6), equals('281'));
        expect(SemesterEngine.addSemesters('263', 2), equals('272'));
      });

      test('Calculates semesters between two codes', () {
        expect(SemesterEngine.semestersBetween('261', '261'), equals(0));
        expect(SemesterEngine.semestersBetween('261', '262'), equals(1));
        expect(SemesterEngine.semestersBetween('261', '263'), equals(2));
        expect(SemesterEngine.semestersBetween('261', '271'), equals(3));
      });

      test('Computes programme-level semester code', () {
        expect(SemesterEngine.programmeLevelSemesterCode(5, '261'), equals('5261'));
        expect(SemesterEngine.programmeLevelSemesterCode(6, '261'), equals('6261'));
      });

      test('Computes candidature and research semester numbers (1-based)', () {
        expect(SemesterEngine.candidatureSemesterNumber('261', '261'), equals(1));
        expect(SemesterEngine.candidatureSemesterNumber('261', '263'), equals(3));
        expect(SemesterEngine.candidatureSemesterNumber('261', '271'), equals(4));

        expect(SemesterEngine.researchSemesterNumber('263', '263'), equals(1));
        expect(SemesterEngine.researchSemesterNumber('263', '271'), equals(2));
      });
    });

    // =========================================================================
    // 5. CANONICAL CANDIDATE IDENTITY & FACULTY DERIVATION TESTS
    // =========================================================================
    group('Candidate Domain & Faculty Derivation', () {
      test('Candidate derives owning faculty strictly via Programme Registry', () {
        const candidate = Candidate(
          candidateId: 'CAND-001',
          studentId: 'CGS01899031',
          fullName: 'Ahmad bin Abdullah',
          email: 'ahmad@demo.com',
          programmeId: 'PRG-PHD-IT',
          intakeSemesterCode: '261',
          currentStageCode: 'PRP-01',
        );

        expect(candidate.owningFacultyId, equals('FAC-FCA'));
        expect(candidate.faculty, equals('FAC-FCA'));
        expect(candidate.canonicalProgrammeCode, equals('PHD(IT)'));
        expect(candidate.isDoctoral, isTrue);
      });
    });

    // =========================================================================
    // 6. ACADEMICIAN MASTER & PROF. HAMZAH PERSONA TESTS
    // =========================================================================
    group('Academic Registry & Personas', () {
      test('Prof. Hamzah persona matches canonical profile invariants', () {
        final hamzah = AcademicRegistry.profHamzah;
        expect(hamzah.institutionalRelationship, equals(InstitutionalRelationship.external));
        expect(hamzah.academicCategory, equals(AcademicCategory.externalMalaysian));
        expect(hamzah.academicRank, equals(AcademicRank.professor));
        expect(hamzah.paymentTreatment, equals(PaymentTreatment.directHonorarium));
        expect(hamzah.supervisionCapacity, equals(50));

        final primaryFaculty = AcademicRegistry.getPrimaryFacultyId(hamzah.academicId);
        expect(primaryFaculty, equals('FAC-FoE'));
      });

      test('Regular internal academics are marked SALARIED_INTERNAL', () {
        final dean = AcademicRegistry.profAhmadZainuddin;
        expect(dean.institutionalRelationship, equals(InstitutionalRelationship.internal));
        expect(dean.paymentTreatment, equals(PaymentTreatment.salariedInternal));
        expect(dean.isPayableHonorarium, isFalse);
      });
    });

    // =========================================================================
    // 7. ORGANISATIONAL ASSIGNMENTS & PGR12 CONFLICT ROUTER TESTS
    // =========================================================================
    group('Organisational Assignments & Conflict Router', () {
      test('Resolves active Deans for each faculty', () {
        expect(
          OrganisationalAssignmentResolver.getActiveDeanAcademicId('FAC-FBM'),
          equals('ACAD-ZAHIR-OSMAN'),
        );
        expect(
          OrganisationalAssignmentResolver.getActiveDeanAcademicId('FAC-FoE'),
          equals('ACAD-MAHANI-MALIK'),
        );
      });

      test('PGR12 Case 1: Standard verification routes to Programme Director', () {
        final verifier = OrganisationalAssignmentResolver.resolvePgr12Verifier(
          supervisorAcademicId: 'ACAD-HAMZAH',
          programmeId: 'PRG-DBA',
        );
        expect(verifier, equals('ACAD-NUSRAH-SAMAT'));
      });

      test('PGR12 Case 2: Conflict of interest (Supervisor == PD) routes to Dean', () {
        final verifier = OrganisationalAssignmentResolver.resolvePgr12Verifier(
          supervisorAcademicId: 'ACAD-NUSRAH-SAMAT',
          programmeId: 'PRG-DBA',
        );
        expect(verifier, equals('ACAD-ZAHIR-OSMAN'));
      });
    });

    // =========================================================================
    // 8. RESEARCH STAGE REGISTRY TESTS (EXACTLY 19 STAGES)
    // =========================================================================
    group('Research Stage Registry', () {
      test('Contains exactly nineteen (19) canonical research stages', () {
        expect(ResearchStageRegistry.stageCount, equals(19));
      });

      test('Includes all required phases and repeat sub-stages', () {
        expect(ResearchStageRegistry.getByCode('PRE-01'), isNotNull);
        expect(ResearchStageRegistry.getByCode('PRP-01'), isNotNull);
        expect(ResearchStageRegistry.getByCode('PRP-05'), isNotNull);
        expect(ResearchStageRegistry.getByCode('PRP-R1')?.isRepeatLoop, isTrue);
        expect(ResearchStageRegistry.getByCode('PRP-R3')?.isRepeatLoop, isTrue);
        expect(ResearchStageRegistry.getByCode('THS-01'), isNotNull);
        expect(ResearchStageRegistry.getByCode('VVA-01'), isNotNull);
        expect(ResearchStageRegistry.getByCode('VVA-02'), isNotNull);
        expect(ResearchStageRegistry.getByCode('VVA-R1')?.isRepeatLoop, isTrue);
        expect(ResearchStageRegistry.getByCode('VVA-R3')?.isRepeatLoop, isTrue);
        expect(ResearchStageRegistry.getByCode('CMP-01'), isNotNull);
        expect(ResearchStageRegistry.getByCode('CMP-03'), isNotNull);
      });

      test('Explicitly excludes non-canonical stage codes', () {
        expect(ResearchStageRegistry.getByCode('PRP-06'), isNull);
        expect(ResearchStageRegistry.getByCode('VVA-03'), isNull);
        expect(ResearchStageRegistry.getByCode('VVA-04'), isNull);
        expect(ResearchStageRegistry.getByCode('VVA-05'), isNull);
      });
    });

    // =========================================================================
    // 9. REPEATABLE ASSESSMENT ATTEMPT INVARIANT TESTS
    // =========================================================================
    group('Assessment Attempt Model', () {
      test('Repeated attempts use data-driven attempt numbers linked to same Candidate', () {
        final attempt1 = ResearchAssessmentAttempt(
          assessmentAttemptId: 'ATT-001',
          candidateId: 'CAND-001',
          applicationCaseId: 'APP-001',
          assessmentType: AssessmentType.proposalDefence,
          attemptNo: 1,
          outcomeCode: 'PD-RESUB',
          createdAt: DateTime(2026, 3, 1),
        );

        final attempt2 = ResearchAssessmentAttempt(
          assessmentAttemptId: 'ATT-002',
          candidateId: 'CAND-001',
          applicationCaseId: 'APP-001',
          assessmentType: AssessmentType.proposalDefence,
          attemptNo: 2,
          previousAttemptId: attempt1.assessmentAttemptId,
          outcomeCode: 'PD-MINOR',
          createdAt: DateTime(2026, 9, 1),
        );

        expect(attempt1.candidateId, equals(attempt2.candidateId));
        expect(attempt1.isInitialAttempt, isTrue);
        expect(attempt2.isRepeatAttempt, isTrue);
        expect(attempt2.previousAttemptId, equals('ATT-001'));
      });
    });

    // =========================================================================
    // 10. CANDIDATURE POLICY TESTS
    // =========================================================================
    group('Candidature Policy Registry', () {
      test('Professional doctorates (DBA, EDD, DN) have 6 coursework + 6 research semesters', () {
        final policy = CandidaturePolicyRegistry.getPolicyForProgramme('DBA');
        expect(policy.courseworkSemesters, equals(6));
        expect(policy.normalResearchSemesters, equals(6));
        expect(policy.normalStudySemesters, equals(12));
        expect(policy.maximumStudySemesters, equals(24));
      });

      test('PhD streams have 1 coursework + 12 research semesters', () {
        final policy = CandidaturePolicyRegistry.getPolicyForProgramme('PHD(IT)');
        expect(policy.courseworkSemesters, equals(1));
        expect(policy.normalResearchSemesters, equals(12));
        expect(policy.normalStudySemesters, equals(12));
        expect(policy.maximumStudySemesters, equals(24));
      });
    });

    // =========================================================================
    // 11. PAYMENT POLICY & TRIGGER TESTS
    // =========================================================================
    group('Payment Policy Registry', () {
      test('Calculates correct honoraria for external payable academics', () {
        expect(
          PaymentPolicyRegistry.calculatePayableAmount(
            roleName: 'External PD Assessor',
            paymentTreatment: PaymentTreatment.directHonorarium,
          ),
          equals(300.0),
        );
        expect(
          PaymentPolicyRegistry.calculatePayableAmount(
            roleName: 'External Viva Examiner',
            paymentTreatment: PaymentTreatment.directHonorarium,
          ),
          equals(700.0),
        );
        expect(
          PaymentPolicyRegistry.calculatePayableAmount(
            roleName: 'External Reviewer',
            paymentTreatment: PaymentTreatment.directHonorarium,
          ),
          equals(150.0),
        );
        expect(
          PaymentPolicyRegistry.calculatePayableAmount(
            roleName: 'Supervisor (Phase 1 — Proposal Defence)',
            paymentTreatment: PaymentTreatment.directHonorarium,
            isSharedAllocation: false,
          ),
          equals(2000.0),
        );
        expect(
          PaymentPolicyRegistry.calculatePayableAmount(
            roleName: 'Supervisor (Phase 1 — Proposal Defence)',
            paymentTreatment: PaymentTreatment.directHonorarium,
            isSharedAllocation: true,
          ),
          equals(1000.0),
        );
      });

      test('Internal regular academics receive RM0 (SALARIED_INTERNAL)', () {
        expect(
          PaymentPolicyRegistry.calculatePayableAmount(
            roleName: 'External PD Assessor',
            paymentTreatment: PaymentTreatment.salariedInternal,
          ),
          equals(0.0),
        );
      });

      test('Payment readiness strictly requires appointment acceptance first', () {
        expect(
          PaymentPolicyRegistry.isReadyForProcessing(
            trigger: PaymentTrigger.assessorPdSessionConducted,
            appointmentAccepted: false,
            milestoneCompleted: true,
          ),
          isFalse,
        );
        expect(
          PaymentPolicyRegistry.isReadyForProcessing(
            trigger: PaymentTrigger.assessorPdSessionConducted,
            appointmentAccepted: true,
            milestoneCompleted: true,
          ),
          isTrue,
        );
      });
    });
  });
}
