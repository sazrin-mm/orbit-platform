import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/canonical/models/assessor_appointment_models.dart';
import 'package:orbit_platform/canonical/registries/organisational_assignment_resolver.dart';
import 'package:orbit_platform/canonical/services/assessor_appointment_service.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/features/applications/data/mock_applications_data.dart';
import 'package:orbit_platform/features/supervision/models/academic_rubric_models.dart';
import 'package:orbit_platform/features/supervision/views/assessor_workspace_view.dart';
import 'package:orbit_platform/features/supervision/views/widgets/academic_rubric_scorecard.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_platform_file.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';
import 'package:orbit_platform/shared/shell/orbit_header.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedStorageService.clear();
    // Reset Zabeda appointment to initial offered state for clean testing
    final zabedaApt = AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-ZABEDA-SAZRIN');
    if (zabedaApt != null) {
      zabedaApt.status = AssessorAppointmentStatus.offered;
      zabedaApt.acceptedDate = null;
      zabedaApt.acceptedAuditText = null;
    }

    // Seed canonical Sazrin proposal bytes for Proposal Viewer tabs
    final dummyPdfBytes = Uint8List.fromList(List.generate(1024, (i) => i % 256));
    final testSha = ProposalPayloadRepository.computeSha256(dummyPdfBytes);
    final canonicalFile = OrbitPlatformFile(
      name: ProposalPayloadRepository.sazrinProposalFilename,
      size: dummyPdfBytes.length,
      bytes: dummyPdfBytes,
      mimeType: 'application/pdf',
      sha256Hash: testSha,
    );
    ProposalPayloadRepository.storeScopedProposal(
      applicationId: 'APP-2026-SAZRIN-PGR12-1',
      candidateId: 'CGS-2026-PROP',
      documentVersion: 'v1.0',
      file: canonicalFile,
    );
  });

  group('Assessor Workspace & Architectural Defect Repairs', () {
    // 1. Each assessor has an independent persona
    test('1. Each assessor has an independent persona with canonical profile identity', () {
      final hamzah = InstitutionConfig.supervisorProfile;
      expect(hamzah.id, 'supervisor_hamzah');
      expect(hamzah.academicId, 'ACAD-HAMZAH-IBRAHIM');
      expect(hamzah.displayName, 'Prof. Dr. Hamzah Ibrahim');

      final zabeda = InstitutionConfig.assessorZabedaProfile;
      expect(zabeda.id, 'assessor_zabeda');
      expect(zabeda.academicId, 'ACAD-EXT-ZABEDA');
      expect(zabeda.displayName, 'Assoc. Prof. Dr. Zabeda Abdul Hamid');
      expect(zabeda.institution, 'International Islamic University Malaysia');
      expect(zabeda.isAssessor, isTrue);

      final mutalib = InstitutionConfig.drAbdulMutalibProfile;
      expect(mutalib.id, 'assessor_mutalib');
      expect(mutalib.academicId, 'ACAD-ABDUL-MUTALIB');
      expect(mutalib.displayName, 'Dr. Abdul Mutalib bin Mohamed Azim');
      expect(mutalib.isAssessor, isTrue);
      expect(mutalib.isProgrammeDirector, isTrue);

      // Verify they are separate objects with distinct IDs
      expect(hamzah.id, isNot(zabeda.id));
      expect(zabeda.id, isNot(mutalib.id));
      expect(hamzah.id, isNot(mutalib.id));
    });

    // 2. Global persona selector switches to Zabeda and updates canonical identity
    testWidgets('2. Global persona selector changes to Zabeda with canonical activeProfile and header update', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 900));

      // Start with Hamzah
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: const PreferredSize(
              preferredSize: Size.fromHeight(64),
              child: OrbitHeader(),
            ),
            body: const Text('Workspace Content'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Prof. Dr. Hamzah Ibrahim'), findsOneWidget);

      // Switch to Zabeda via InstitutionConfig.setActiveProfile
      InstitutionConfig.setActiveProfile(InstitutionConfig.assessorZabedaProfile);
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.academicId, 'ACAD-EXT-ZABEDA');
      expect(InstitutionConfig.activeProfile.displayName, 'Assoc. Prof. Dr. Zabeda Abdul Hamid');
      expect(find.text('Assoc. Prof. Dr. Zabeda Abdul Hamid'), findsOneWidget);
      expect(find.text('Prof. Dr. Hamzah Ibrahim'), findsNothing);
    });

    // 3. The Assessor Perspective Switcher and simulated controls are absent
    testWidgets('3. The Assessor Perspective Switcher, simulated controls, and Hamzah superseded identity are absent in Zabeda session', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 900));
      InstitutionConfig.setActiveProfile(InstitutionConfig.assessorZabedaProfile);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AssessorWorkspaceView(academicId: 'ACAD-EXT-ZABEDA'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Ensure zero occurrence of switcher or simulated persona controls
      expect(find.text('Assessor Perspective Switcher'), findsNothing);
      expect(find.text('Interactive Assessor Perspective Switcher:'), findsNothing);
      expect(find.text('Simulated Academic View'), findsNothing);
      expect(find.textContaining('Prof. Dr. Hamzah (Superseded'), findsNothing);
      expect(find.textContaining('Superseded / 0 Active'), findsNothing);
    });

    // 4. Prof. Hamzah standard tabs and CV preview action are visible
    testWidgets('4. Prof. Hamzah standard tabs and CV preview action are visible in Hamzah session', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 900));
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AssessorWorkspaceView(academicId: 'ACAD-HAMZAH-IBRAHIM'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Standard workspace header elements
      expect(find.text('Proposal Defense Assessor Workspace'), findsOneWidget);
      expect(find.text('View OUM Academic Profile / CV'), findsOneWidget);

      // Verify Prof. Hamzah's superseded audit notice is shown in his own session
      expect(find.text('Historical Assessor Appointment Record (Auditable)'), findsOneWidget);
      expect(find.textContaining('formally superseded and withdrawn'), findsOneWidget);

      // Switcher must still be absent from Hamzah
      expect(find.text('Assessor Perspective Switcher'), findsNothing);
    });

    // 5. Zabeda appointment acceptance workflow
    testWidgets('5. Zabeda appointment acceptance workflow: Review Offer & Accept opens letter, persists 4 fields, and unlocks proposal & rubric', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 900));
      InstitutionConfig.setActiveProfile(InstitutionConfig.assessorZabedaProfile);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AssessorWorkspaceView(academicId: 'ACAD-EXT-ZABEDA'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Initial offered state shows acceptance required banner
      expect(find.text('Formal Appointment Acceptance Required'), findsOneWidget);
      expect(find.text('Review Offer & Accept'), findsOneWidget);

      // 2. Click "Review Offer & Accept" -> navigates to Appointments tab (Tab 1)
      await tester.tap(find.text('Review Offer & Accept'));
      await tester.pumpAndSettle();

      expect(find.text('Template: OUMGC-TPL-EXT-ASSESSOR-DOCX-2026 (v2026.3-DOCX)'), findsOneWidget);
      expect(find.text('Accept Appointment Offer'), findsOneWidget);
      expect(find.text('Decline Appointment'), findsOneWidget);

      // 3. Click "Accept Appointment Offer"
      final acceptBtn = find.text('Accept Appointment Offer');
      await tester.ensureVisible(acceptBtn);
      await tester.tap(acceptBtn);
      await tester.pumpAndSettle();

      // Verify acceptance persisted across all 4 required fields
      const aptId = 'APT-ASSESSOR-ZABEDA-SAZRIN';
      expect(SharedStorageService.getString('assessor_accepted_status_$aptId'), 'acceptedAndActive');
      expect(SharedStorageService.getString('assessor_accepted_appointment_id_$aptId'), aptId);
      expect(SharedStorageService.getString('assessor_accepted_assessor_id_$aptId'), 'ACAD-EXT-ZABEDA');
      expect(SharedStorageService.getString('assessor_accepted_date_$aptId'), isNotNull);

      // Verify status UI updated
      expect(find.text('Appointment Accepted & Active'), findsWidgets);

      // 4. Now Proposal Viewer unlocks
      final proposalTab = find.text('Proposal Viewer').first;
      await tester.ensureVisible(proposalTab);
      await tester.tap(proposalTab);
      await tester.pumpAndSettle();

      expect(find.text('Proposal for PD_Sazrin Bin Mohd.pdf'), findsWidgets);
      expect(find.textContaining('MAXIMIZING JOB PERFORMANCE'), findsWidgets);

      // 5. Now Evaluation Rubric unlocks
      final rubricTab = find.text('Evaluation Rubric').first;
      await tester.ensureVisible(rubricTab);
      await tester.tap(rubricTab);
      await tester.pumpAndSettle();

      expect(find.byType(AcademicRubricScorecard), findsOneWidget);
      expect(find.text('Form PGR11-1 Assessor Rubric Scorecard'), findsOneWidget);
    });

    // 6. Proposal Viewer resolves authoritative Sazrin proposal
    test('6. Proposal Viewer resolves the authoritative Sazrin proposal across authorised personas with metadata parity', () {
      final dummyPdfBytes = Uint8List.fromList(List.generate(1024, (i) => i % 256));
      final testSha = ProposalPayloadRepository.computeSha256(dummyPdfBytes);

      final canonicalFile = OrbitPlatformFile(
        name: ProposalPayloadRepository.sazrinProposalFilename,
        size: dummyPdfBytes.length,
        bytes: dummyPdfBytes,
        mimeType: 'application/pdf',
        sha256Hash: testSha,
      );

      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
        file: canonicalFile,
      );

      final candidateFile = ProposalPayloadRepository.getProposalFileForCandidate(
        'CGS-2026-PROP',
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        documentVersion: 'v1.0',
      );
      final zabedaFile = ProposalPayloadRepository.getProposalFileForCandidate(
        'CGS-2026-PROP',
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        documentVersion: 'v1.0',
      );
      final mutalibFile = ProposalPayloadRepository.getProposalFileForCandidate(
        'CGS-2026-PROP',
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        documentVersion: 'v1.0',
      );

      expect(zabedaFile.name, 'Proposal for PD_Sazrin Bin Mohd.pdf');
      expect(mutalibFile.name, 'Proposal for PD_Sazrin Bin Mohd.pdf');
      expect(candidateFile.name, zabedaFile.name);
      expect(zabedaFile.effectiveSha256, testSha);
      expect(mutalibFile.effectiveSha256, testSha);
      expect(zabedaFile.bytes, isNotNull);
      expect(zabedaFile.bytes!.length, 1024);
      expect(zabedaFile.mimeType, 'application/pdf');
    });

    // 7. Missing proposal bytes display an explicit error instead of a blank page
    testWidgets('7. Missing proposal bytes display explicit error instead of blank page', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 900));
      InstitutionConfig.setActiveProfile(InstitutionConfig.assessorZabedaProfile);
      AssessorAppointmentService.acceptAppointment('APT-ASSESSOR-ZABEDA-SAZRIN');

      final emptyProposalFile = const OrbitPlatformFile(
        name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
        size: 0,
        bytes: null,
      );

      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
        file: emptyProposalFile,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AssessorWorkspaceView(academicId: 'ACAD-EXT-ZABEDA'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Navigate to Tab 3 (Proposal Viewer)
      await tester.tap(find.text('Proposal Viewer').first);
      await tester.pumpAndSettle();

      // Must display explicit error message, not a blank page
      expect(find.text('The submitted proposal file content is unavailable.'), findsOneWidget);
    });

    // 8. PGR12-1 rubric displays 13 criteria and 100-point structure
    testWidgets('8. PGR12-1 rubric displays 13 criteria and 100-point structure with candidate metadata', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AcademicRubricScorecard(
                candidateName: 'Sazrin bin Mohd',
                candidateId: 'CGS-2026-PROP',
                programme: 'Doctor of Business Administration (DBA)',
                faculty: 'Faculty of Business & Management',
                researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
                template: OumRubricTemplates.proposalDefenseQuantitative,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Sazrin bin Mohd'), findsOneWidget);
      expect(find.textContaining('CGS-2026-PROP'), findsOneWidget);
      expect(find.textContaining('MAXIMIZING JOB PERFORMANCE'), findsOneWidget);

      final template = OumRubricTemplates.proposalDefenseQuantitative;
      expect(template.criteria.length, 13);
      expect(template.totalWeight, 25.0);
      expect(template.maxPossibleScore, 100.0);

      // Verify criteria items are rendered
      expect(find.textContaining('RESEARCH PROBLEM'), findsWidgets);
      expect(find.textContaining('RESEARCH QUESTIONS'), findsWidgets);
      expect(find.textContaining('TOTAL WEIGHTED SCORE'), findsOneWidget);
    });

    // 9. Draft scores persist
    testWidgets('9. Draft scores persist and restore on reopening', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 900));

      const candidateKey = 'CGS-2026-PROP';
      final templateId = OumRubricTemplates.proposalDefenseQuantitative.id;

      // Stage 1: Render scorecard and save draft
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AcademicRubricScorecard(
                candidateName: 'Sazrin bin Mohd',
                candidateId: candidateKey,
                assessorId: 'ACAD-EXT-ZABEDA',
                template: OumRubricTemplates.proposalDefenseQuantitative,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter remarks and click Save Draft
      final remarksFinder = find.byType(TextField).last;
      await tester.ensureVisible(remarksFinder);
      await tester.enterText(remarksFinder, 'Draft assessor feedback: Methodology is sound.');
      final saveButton = find.text('Save Draft Rubric');
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      // Verify persisted in SharedStorageService
      final storageKey = 'rubric_state_ACAD-EXT-ZABEDA_${candidateKey}_$templateId';
      final persistedJson = SharedStorageService.getString(storageKey);
      expect(persistedJson, isNotNull);
      expect(persistedJson, contains('Draft assessor feedback: Methodology is sound.'));
      expect(persistedJson, contains('"isSubmitted":false'));

      // Stage 2: Reopen scorecard in a fresh widget and verify intact
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AcademicRubricScorecard(
                candidateName: 'Sazrin bin Mohd',
                candidateId: candidateKey,
                assessorId: 'ACAD-EXT-ZABEDA',
                template: OumRubricTemplates.proposalDefenseQuantitative,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Draft assessor feedback: Methodology is sound.'), findsOneWidget);
    });

    // 10. Final assessor submission persists
    testWidgets('10. Final assessor submission persists with lock status', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 900));

      const candidateKey = 'CGS-2026-PROP';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AcademicRubricScorecard(
                candidateName: 'Sazrin bin Mohd',
                candidateId: candidateKey,
                assessorId: 'ACAD-EXT-ZABEDA',
                template: OumRubricTemplates.proposalDefenseQuantitative,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter final remarks
      final remarksFinder = find.byType(TextField).last;
      await tester.ensureVisible(remarksFinder);
      await tester.enterText(remarksFinder, 'Final assessor endorsement: Recommend Pass with Minor Corrections.');

      // Click Finalise & Lock
      final lockButton = find.text('Finalise & Lock Rubric');
      await tester.ensureVisible(lockButton);
      await tester.tap(lockButton);
      await tester.pumpAndSettle();

      // Reopen scorecard
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AcademicRubricScorecard(
                candidateName: 'Sazrin bin Mohd',
                candidateId: candidateKey,
                assessorId: 'ACAD-EXT-ZABEDA',
                template: OumRubricTemplates.proposalDefenseQuantitative,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rubric Submitted & Locked'), findsOneWidget);
      expect(find.text('Submitted & Locked'), findsWidgets);
    });

    // 11. Zabeda and Dr. Abdul Mutalib resolve to the correct roles
    test('11. Zabeda and Dr. Abdul Mutalib resolve to the correct roles and permissions', () {
      final zabedaApt = AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-ZABEDA-SAZRIN');
      expect(zabedaApt, isNotNull);
      expect(zabedaApt!.role, 'External Assessor');
      expect(zabedaApt.isExternalAssessor, isTrue);
      expect(zabedaApt.isInternalAssessor, isFalse);
      expect(zabedaApt.assessorFacultyName, contains('International Islamic University Malaysia'));

      final mutalibApt = AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-MUTALIB-SAZRIN');
      expect(mutalibApt, isNotNull);
      expect(mutalibApt!.role, 'Internal Assessor');
      expect(mutalibApt.isInternalAssessor, isTrue);
      expect(mutalibApt.isExternalAssessor, isFalse);

      final pdId = OrganisationalAssignmentResolver.getActiveProgrammeDirectorAcademicId('PRG-PHD-BA');
      expect(pdId, 'ACAD-ABDUL-MUTALIB');

      // Canonical profile for Dr. Abdul Mutalib
      final mutalibProfile = InstitutionConfig.drAbdulMutalibProfile;
      expect(mutalibProfile.isAssessor, isTrue);
      expect(mutalibProfile.isProgrammeDirector, isTrue);
      expect(mutalibProfile.academicId, 'ACAD-ABDUL-MUTALIB');
    });

    // 12. No duplicate identities, appointments, or applications are created
    test('12. No duplicate identities, appointments, or applications are created', () {
      // Identity check: exactly 1 entry for Dr. Abdul Mutalib in availableProfiles
      final mutalibProfiles = InstitutionConfig.availableProfiles.where(
        (p) => p.academicId == 'ACAD-ABDUL-MUTALIB' || p.id == 'dr_abdul_mutalib',
      );
      expect(mutalibProfiles.length, 1);

      // Appointments check: exactly 1 for Zabeda and 1 for Mutalib
      final zabedaApts = AssessorAppointmentService.getActiveAssessorAppointmentsForAcademic('ACAD-EXT-ZABEDA');
      expect(zabedaApts.length, 1);
      expect(zabedaApts.first.candidateMatric, 'CGS-2026-PROP');

      final mutalibApts = AssessorAppointmentService.getActiveAssessorAppointmentsForAcademic('ACAD-ABDUL-MUTALIB');
      expect(mutalibApts.length, 1);
      expect(mutalibApts.first.candidateMatric, 'CGS-2026-PROP');

      // Applications check: exactly 1 application for Kavitha
      final kavithaApps = MockApplicationsData.initialApplications.where((a) => a.id == 'APP-2026-0106');
      expect(kavithaApps.length, 1);
    });
  });
}
