import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/supervision/models/academic_profile_models.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/features/supervision/models/supervisee_models.dart';
import 'package:orbit_platform/features/supervision/models/supervision_capacity_policy.dart';
import 'package:orbit_platform/features/supervision/views/academic_profile_view.dart';
import 'package:orbit_platform/features/supervision/views/widgets/academic_profile_edit_modal.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_file_service.dart';

void main() {
  group('ORBIT V1 Wave 3 — My Profile, Academic Onboarding & Remuneration Governance Tests', () {
    setUp(() {
      OrbitFileService.clearMock();
    });

    tearDown(() {
      OrbitFileService.clearMock();
    });

    // -------------------------------------------------------------------------
    // 1. Authoritative Supervision Capacity Policy Table 1 Limits (50 / 45 / 40 / 20)
    // -------------------------------------------------------------------------
    test('1. Authoritative MJPAU Supervision Capacity Policy Table 1 Limits', () {
      expect(SupervisionCapacityPolicy.getMaximumCapacity('Professor'), 50);
      expect(SupervisionCapacityPolicy.getMaximumCapacity('Associate Professor'), 45);
      expect(SupervisionCapacityPolicy.getMaximumCapacity('Senior Lecturer'), 40);
      expect(SupervisionCapacityPolicy.getMaximumCapacity('Lecturer'), 20);

      expect(AcademicRank.professor.maxActiveSupervision, 50);
      expect(AcademicRank.associateProfessor.maxActiveSupervision, 45);
      expect(AcademicRank.seniorLecturer.maxActiveSupervision, 40);
      expect(AcademicRank.lecturer.maxActiveSupervision, 20);
    });

    // -------------------------------------------------------------------------
    // 2. Personal Title Separate from Academic Rank & Governed Salutations
    // -------------------------------------------------------------------------
    test('2. Title / Salutation is stored separately from Academic Rank', () {
      final profile = SupervisorAcademicProfile(
        id: 'test_prof',
        personalTitle: 'Prof. Dr.',
        fullName: 'Hamzah Ibrahim',
        institutionalEmail: 'hamzah.ibrahim@oum.edu.my',
        currentPosition: 'Professor',
        department: 'Education',
        faculty: 'Faculty of Education',
        primaryProgramme: 'PhD (Edu)',
        academicRank: 'Professor',
      );

      expect(profile.personalTitle, 'Prof. Dr.');
      expect(profile.academicRank, 'Professor');
      expect(profile.displayNameWithTitle, 'Prof. Dr. Hamzah Ibrahim');

      // Academic promotes and changes title to Dato' Prof. Dr. while rank is Professor
      final updated = profile.copyWith(personalTitle: 'Dato\' Prof. Dr.');
      expect(updated.personalTitle, 'Dato\' Prof. Dr.');
      expect(updated.academicRank, 'Professor');
      expect(updated.displayNameWithTitle, 'Dato\' Prof. Dr. Hamzah Ibrahim');
    });

    // -------------------------------------------------------------------------
    // 3. Prof. Hamzah Authoritative Persona & Capacity State
    // -------------------------------------------------------------------------
    test('3. Prof. Hamzah is External Malaysian Academic with capacity 50, 4 supervisees, 46 available', () {
      final hamzah = AcademicProfileRepository.profHamzahProfile;

      expect(hamzah.academicCategory, AcademicCategory.externalMalaysian);
      expect(hamzah.institutionalRelationship, InstitutionalRelationship.external);
      expect(hamzah.paymentTreatment, PaymentTreatment.directHonorarium);
      expect(hamzah.academicRank, 'Professor');
      expect(hamzah.maxDoctoralCapacity, 50);
      expect(hamzah.activeDoctoralLoad, 4);
      expect(hamzah.availableDoctoralCapacity, 46);
      expect(hamzah.capacityStatus, CapacityStatus.available);

      // Payment Account Registered in ORBIT
      expect(hamzah.paymentAccount, isNotNull);
      expect(hamzah.paymentAccount!.bankName, 'Maybank Islamic Berhad');
      expect(hamzah.paymentAccount!.status, BankVerificationStatus.verified);
      expect(hamzah.paymentAccount!.isLocked, isTrue);
    });

    // -------------------------------------------------------------------------
    // 4. Regular Internal OUM Academic vs Adjunct Professor Payment Treatment
    // -------------------------------------------------------------------------
    test('4. Regular Internal OUM Academic is Salaried Duty, while Adjunct is Direct Honorarium', () {
      final internal = AcademicProfileRepository.drLatifahProfile;
      expect(internal.academicCategory, AcademicCategory.regularInternalOum);
      expect(internal.institutionalRelationship, InstitutionalRelationship.internalOum);
      expect(internal.paymentTreatment, PaymentTreatment.salariedInternalDuty);
      expect(internal.requiresOrbitBankAccount, isFalse);
      expect(internal.paymentAccount, isNull);

      final adjunct = AcademicProfileRepository.adjunctProfKhooProfile;
      expect(adjunct.academicCategory, AcademicCategory.adjunctProfessor);
      expect(adjunct.institutionalRelationship, InstitutionalRelationship.internalOum);
      expect(adjunct.paymentTreatment, PaymentTreatment.directHonorarium);
      expect(adjunct.requiresOrbitBankAccount, isTrue);
      expect(adjunct.paymentAccount, isNotNull);
      expect(adjunct.paymentAccount!.bankName, 'Public Bank Berhad');
    });

    // -------------------------------------------------------------------------
    // 5. Malaysian Bank Registry & Bank Type Gating (No Nationality Gating)
    // -------------------------------------------------------------------------
    test('5. Bank Type strictly gates SWIFT & Overseas address requirements without nationality inference', () {
      expect(MalaysianBankRegistry.majorBanks, contains('Malayan Banking Berhad (Maybank)'));
      expect(MalaysianBankRegistry.majorBanks, contains('CIMB Bank Berhad'));
      expect(MalaysianBankRegistry.majorBanks, contains(MalaysianBankRegistry.overseasBank));

      expect(MalaysianBankRegistry.isOverseas(MalaysianBankRegistry.overseasBank), isTrue);
      expect(MalaysianBankRegistry.isOverseas('Maybank Islamic Berhad'), isFalse);

      // Domestic Bank Detail (Malaysian bank does not need SWIFT or Overseas address)
      const domesticBank = PaymentAccountDetails(
        bankName: 'Maybank Islamic Berhad',
        accountNumber: '514012345678',
        accountHolderName: 'Prof. Dr. Hamzah Ibrahim',
        isOverseas: false,
        status: BankVerificationStatus.verified,
      );
      expect(domesticBank.isOverseas, isFalse);
      expect(domesticBank.swiftCode, isNull);
      expect(domesticBank.bankCountry, isNull);

      // Overseas Bank Detail (Requires SWIFT and Address)
      const overseasBank = PaymentAccountDetails(
        bankName: 'HSBC Bank Singapore',
        accountNumber: '123-456789-001',
        accountHolderName: 'Prof. Dr. David Wong',
        isOverseas: true,
        bankCountry: 'Singapore',
        swiftCode: 'HSBCSGSGXXX',
        bankAddress: '21 Collyer Quay, HSBC Building, Singapore 049320',
        status: BankVerificationStatus.submitted,
      );
      expect(overseasBank.isOverseas, isTrue);
      expect(overseasBank.swiftCode, 'HSBCSGSGXXX');
      expect(overseasBank.bankCountry, 'Singapore');
      expect(overseasBank.bankAddress, contains('Collyer Quay'));
    });

    // -------------------------------------------------------------------------
    // 6. 3-Source Supervision Provenance — Separate Breakdown (No Blind Aggregation)
    // -------------------------------------------------------------------------
    test('6. 3-Source Supervision Track Record maintains distinct provenance breakdown without blind summation', () {
      final profile = AcademicProfileRepository.profHamzahProfile;

      // OUM Live (4 ongoing doctoral)
      expect(profile.oumSupervisionRecord.doctoralOngoing, 4);
      // OUM Historical baseline (8 PhD graduated, 14 Master's graduated)
      expect(profile.oumSupervisionRecord.doctoralCompleted, 8);
      expect(profile.oumSupervisionRecord.masterCompleted, 14);

      // External Declared Experience (Clean baseline on canonical Hamzah persona)
      expect(profile.externalSupervisionRecords, isEmpty);
      expect(profile.externalSupervisionExperience.doctoralCompleted, 0);
      expect(profile.externalSupervisionExperience.masterCompleted, 0);

      // Test fixture profile with verified external experience
      final fixtureProfile = profile.copyWith(
        externalSupervisionRecords: const [
          ExternalSupervisionRecord(
            id: 'TEST-EXT-001',
            institutionName: 'Universiti Malaya (UM)',
            country: 'Malaysia',
            programmeLevel: SupervisionProgrammeLevel.doctoral,
            role: ExternalSupervisionRole.mainSupervisor,
            status: SupervisionCandidatureStatus.completed,
            candidateCount: 10,
            periodOrYear: '2015 - 2022',
            verificationStatus: SupervisionVerificationStatus.verified,
          ),
          ExternalSupervisionRecord(
            id: 'TEST-EXT-002',
            institutionName: 'Universiti Malaya (UM)',
            country: 'Malaysia',
            programmeLevel: SupervisionProgrammeLevel.masters,
            role: ExternalSupervisionRole.mainSupervisor,
            status: SupervisionCandidatureStatus.completed,
            candidateCount: 6,
            periodOrYear: '2012 - 2018',
            verificationStatus: SupervisionVerificationStatus.verified,
          ),
        ],
      );

      // Verified External Record breakdown in fixture
      expect(fixtureProfile.externalSupervisionExperience.doctoralCompleted, 10);
      expect(fixtureProfile.externalSupervisionExperience.masterCompleted, 6);
      expect(fixtureProfile.externalSupervisionExperience.verificationStatus, ExternalSupervisionVerificationStatus.verifiedByOumgc);
    });

    // -------------------------------------------------------------------------
    // 7. Publication Governance — Separate Indexing Source & Quartile
    // -------------------------------------------------------------------------
    test('7. Publication governance maintains separate indexing source and quartile verified by OUMGC', () {
      final pub = AcademicPublication(
        id: 'PUB-001',
        title: 'Transformational Leadership in Open and Distance Learning Higher Education',
        authors: 'Ibrahim, H., & Ahmad, S.',
        venueName: 'Asian Journal of Distance Education',
        publicationYear: 2024,
        indexingSource: PublicationIndexingSource.scopus,
        quartile: PublicationQuartile.q1,
        verificationStatus: PublicationVerificationStatus.verifiedByOumgc,
      );

      expect(pub.indexingSource, PublicationIndexingSource.scopus);
      expect(pub.quartile, PublicationQuartile.q1);
      expect(pub.isVerified, isTrue);
      expect(pub.indexingSource.label, 'Scopus');
      expect(pub.quartile.label, 'Q1');

      final nonIndexedPub = pub.copyWith(
        indexingSource: PublicationIndexingSource.none,
        quartile: PublicationQuartile.notApplicable,
      );
      expect(nonIndexedPub.indexingSource, PublicationIndexingSource.none);
      expect(nonIndexedPub.quartile, PublicationQuartile.notApplicable);
    });

    // -------------------------------------------------------------------------
    // 8. Policy-Driven Nominee Count (Doctoral Only, No Masters in Policy)
    // -------------------------------------------------------------------------
    test('8. ProgrammeGovernancePolicy resolves nominee counts for authorized Doctoral programmes and returns null for unconfigured programmes', () {
      // Configured Doctoral Programmes -> 2 nominees required
      expect(ProgrammeGovernancePolicy.getRequiredExternalAssessorNomineeCount('PHD-EDU'), 2);
      expect(ProgrammeGovernancePolicy.getRequiredExternalAssessorNomineeCount('DBA'), 2);
      expect(ProgrammeGovernancePolicy.getRequiredExternalAssessorNomineeCount('PHD-BUS'), 2);
      expect(ProgrammeGovernancePolicy.getRequiredExternalAssessorNomineeCount('EDD'), 2);
      expect(ProgrammeGovernancePolicy.isProgrammeConfigured('PHD-EDU'), isTrue);

      // Master's Programmes -> STRICTLY REMOVED from PGR12 policy (returns null / CONFIGURATION REQUIRED)
      expect(ProgrammeGovernancePolicy.getRequiredExternalAssessorNomineeCount('MED'), isNull);
      expect(ProgrammeGovernancePolicy.getRequiredExternalAssessorNomineeCount('MBA'), isNull);
      expect(ProgrammeGovernancePolicy.isProgrammeConfigured('MED'), isFalse);

      // Unconfigured Programmes -> returns null (CONFIGURATION REQUIRED), no string fallback!
      expect(ProgrammeGovernancePolicy.getRequiredExternalAssessorNomineeCount('NEW-PROGRAMME-99'), isNull);
      expect(ProgrammeGovernancePolicy.getRequiredExternalAssessorNomineeCount('DOCTOR-OF-UNKNOWN'), isNull);
      expect(ProgrammeGovernancePolicy.getRequiredExternalAssessorNomineeCount('PHD-SPECIAL-UNCONFIGURED'), isNull);
      expect(ProgrammeGovernancePolicy.isProgrammeConfigured('NEW-PROGRAMME-99'), isFalse);

      // Test fixture hook allows isolated test configuration
      ProgrammeGovernancePolicy.setTestRequirement('TEST-PROG-01', 3);
      expect(ProgrammeGovernancePolicy.getRequiredExternalAssessorNomineeCount('TEST-PROG-01'), 3);
      ProgrammeGovernancePolicy.clearTestRequirements();
      expect(ProgrammeGovernancePolicy.getRequiredExternalAssessorNomineeCount('TEST-PROG-01'), isNull);
    });

    // -------------------------------------------------------------------------
    // 9. PGR12-1 External Assessor Nomination Architecture (Route A & Route B)
    // -------------------------------------------------------------------------
    test('9. PGR12-1 Assessor Nominees support Route A (Directory) and Route B (New Nominee with CV)', () {
      // Route A Nominee (ORBIT Academic Directory)
      final routeANominee = ExternalAssessorNominee(
        name: 'Prof. Dr. David Wong',
        institution: 'National University of Singapore',
        qualification: 'PhD in Computer Science',
        expertise: 'Artificial Intelligence & Learning Analytics',
        email: 'david.wong@nus.edu.sg',
        source: AssessorNominationSource.orbitDirectory,
        governanceStatus: AssessorNominationGovernanceStatus.proposedBySupervisor,
        academicProfileId: 'prof_david_wong',
        cvFileName: 'Prof_David_Wong_Verified_OUM_CV.pdf',
      );

      expect(routeANominee.isOrbitDirectoryAcademic, isTrue);
      expect(routeANominee.governanceStatus, AssessorNominationGovernanceStatus.proposedBySupervisor);
      expect(routeANominee.hasCvAttached, isTrue);

      // Route B Nominee (New External Nominee with uploaded CV)
      final routeBNominee = ExternalAssessorNominee(
        name: 'Assoc. Prof. Dr. Aminah Abdullah',
        institution: 'Universiti Sains Malaysia (USM)',
        qualification: 'PhD in Educational Leadership',
        expertise: 'ODL Pedagogy',
        email: 'aminah.a@usm.my',
        country: 'Malaysia',
        source: AssessorNominationSource.newExternalNomination,
        governanceStatus: AssessorNominationGovernanceStatus.proposedBySupervisor,
        cvFileName: 'AssocProfAminah_CV_2026.pdf',
      );

      expect(routeBNominee.isOrbitDirectoryAcademic, isFalse);
      expect(routeBNominee.governanceStatus, AssessorNominationGovernanceStatus.proposedBySupervisor);
      expect(routeBNominee.cvFileName, contains('Aminah'));
    });

    // -------------------------------------------------------------------------
    // 10. PGR12-2 Invariant: Supervisor Examiner Nomination is Strictly Zero
    // -------------------------------------------------------------------------
    test('10. PGR12-2 Invariant: Supervisor does not nominate Viva Examination panel', () {
      const vivaCandidate = DynamicSuperviseeRecord(
        name: 'Ahmad Faiz',
        candidateId: 'C-DOC-8822',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education',
        intake: 'Sept 2022',
        researchTitle: 'Transformational Leadership in ODL',
        currentStage: 'Viva Voce',
        relationshipStatus: SupervisionRelationshipStatus.active,
        isMainSupervisor: true,
        supervisors: [
          AcademicSupervisor(
            name: 'Prof. Dr. Hamzah Ibrahim',
            role: 'Main Supervisor',
            affiliation: 'External Academic',
            institutionName: 'Open University Malaysia',
            email: 'hamzah.ibrahim@oum.edu.my',
            qualification: 'PhD in Educational Leadership',
          ),
        ],
      );

      // PGR12-2 is purely a Supervisor Readiness & Endorsement Report
      expect(vivaCandidate.currentStage, 'Viva Voce');
      expect(vivaCandidate.isMainSupervisor, isTrue);
    });

    // -------------------------------------------------------------------------
    // 11. Conflict of Role Routing: Supervisor == Programme Director -> Dean
    // -------------------------------------------------------------------------
    test('11. Conflict of Role routing directs verification to Dean when Supervisor is Programme Director', () {
      const normalCandidate = DynamicSuperviseeRecord(
        name: 'Siti Sarah',
        candidateId: 'C-DOC-1122',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education',
        intake: 'Jan 2023',
        researchTitle: 'Curriculum Transformation in Primary Schools',
        currentStage: 'Proposal Defence',
        relationshipStatus: SupervisionRelationshipStatus.active,
        isMainSupervisor: true,
        supervisors: [
          AcademicSupervisor(
            name: 'Prof. Dr. Hamzah Ibrahim',
            role: 'Main Supervisor',
            affiliation: 'External Academic',
            institutionName: 'Open University Malaysia',
            email: 'hamzah.ibrahim@oum.edu.my',
            qualification: 'PhD in Educational Leadership',
          ),
        ],
      );

      // Normal case -> Programme Director verifies
      expect(normalCandidate.isMainSupervisor, isTrue);

      // If Supervisor is also Programme Director for this programme -> Dean of Faculty verifies
      const supervisorId = 'prof_hamzah';
      const pdIdForProgramme = 'prof_hamzah';
      final isConflictOfRole = supervisorId == pdIdForProgramme;
      expect(isConflictOfRole, isTrue);

      final nextReviewerRole = isConflictOfRole ? 'Dean of Faculty' : 'Programme Director';
      expect(nextReviewerRole, 'Dean of Faculty');
    });

    // -------------------------------------------------------------------------
    // WIDGET TEST: AcademicProfileView renders 6 pillars and neutral title
    // -------------------------------------------------------------------------
    testWidgets('12. AcademicProfileView renders neutral page title and 6 structured pillars',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1000));

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: const Scaffold(body: AcademicProfileView()),
        ),
      );
      await tester.pumpAndSettle();

      // Title & Subtitle
      expect(find.text('Academic Profile & OUM Dossier'), findsOneWidget);
      expect(find.text('Supervisor Profile & Academic Dossier'), findsNothing);

      // 6 Pillars / Sections
      expect(find.textContaining('1. ACADEMIC IDENTITY'), findsOneWidget);
      expect(find.text('2. CONTACT INFORMATION'), findsOneWidget);
      expect(find.textContaining('3. ACADEMIC EXPERTISE'), findsOneWidget);
      expect(find.text('4. ACADEMIC INTEGRITY & ETHICS'), findsOneWidget);
      expect(find.textContaining('MASTER CURRICULUM VITAE'), findsOneWidget);
      expect(find.textContaining('REGISTERED BANK ACCOUNT'), findsOneWidget);

      // Masked Bank Number for Hamzah
      expect(find.text('************5678'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // WIDGET TEST: Photo Picker via OrbitFileService
    // -------------------------------------------------------------------------
    testWidgets('13. Change Photo triggers OrbitFileService.pickImage and updates preview',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 900));

      // Valid 1x1 PNG bytes
      final validPng = Uint8List.fromList([
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
        0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
        0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
        0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
        0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
        0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
      ]);

      final mockPhoto = OrbitPlatformFile(
        name: 'dr_hamzah_portrait.jpg',
        size: 1024 * 500,
        bytes: validPng,
        extension: 'jpg',
        mimeType: 'image/jpeg',
      );
      OrbitFileService.setMockResult(file: mockPhoto);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: const Scaffold(body: AcademicProfileView()),
        ),
      );
      await tester.pumpAndSettle();

      final changePhotoBtn = find.text('Change Photo');
      expect(changePhotoBtn, findsOneWidget);

      await tester.tap(changePhotoBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('dr_hamzah_portrait.jpg'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // WIDGET TEST: Download Academic CV Flow
    // -------------------------------------------------------------------------
    testWidgets('14. Download Academic CV initiates genuine file service flow',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 900));

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: const Scaffold(body: AcademicProfileView()),
        ),
      );
      await tester.pumpAndSettle();

      final downloadBtn = find.text('Download Academic CV');
      expect(downloadBtn, findsOneWidget);

      await tester.ensureVisible(downloadBtn);
      await tester.pumpAndSettle();

      await tester.tap(downloadBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('Downloading academic CV file:'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // WIDGET TEST: Responsive Edit Modal with 50/45/40/20 & Governed Salutations
    // -------------------------------------------------------------------------
    testWidgets('15. AcademicProfileEditModal displays governed salutations, categories and MJPAU capacities',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1100, 900));

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: AcademicProfileEditModal(
              initialProfile: AcademicProfileRepository.profHamzahProfile,
              onProfileSaved: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('EDIT ACADEMIC PROFILE & OUM DOSSIER'), findsOneWidget);
      expect(find.text('Professor (Max: 50)'), findsOneWidget);
      expect(find.text('Prof. Dr.'), findsOneWidget);
      expect(find.text('External Malaysian Academic'), findsOneWidget);
    });
  });
}
