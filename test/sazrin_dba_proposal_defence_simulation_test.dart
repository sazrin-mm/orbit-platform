import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/models/academic_models.dart';
import 'package:orbit_platform/canonical/models/assessor_appointment_models.dart';
import 'package:orbit_platform/canonical/registries/academic_registry.dart';
import 'package:orbit_platform/canonical/registries/faculty_registry.dart';
import 'package:orbit_platform/canonical/registries/organisational_assignment_resolver.dart';
import 'package:orbit_platform/canonical/registries/programme_registry.dart';
import 'package:orbit_platform/canonical/services/admin_template_repository.dart';
import 'package:orbit_platform/canonical/services/assessor_appointment_service.dart';
import 'package:orbit_platform/canonical/services/supervision_resolver.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/data/academic_directory_repository.dart';
import 'package:orbit_platform/features/candidate/models/candidate_models.dart';
import 'package:orbit_platform/features/supervision/models/academic_profile_models.dart'
    hide InstitutionalRelationship;
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AssessorAppointmentService.resetSimulationState();
    AdminTemplateRepository.resetDefaults();
  });

  group('Sazrin Supervisor Identity & DBA Proposal Defence Simulation Tests', () {
    test('1. Sazrin programme and faculty correction (PRG-DBA, FAC-FBM)', () {
      final profile = CandidateContactProfile.profileForUser('CGS-2026-PROP');
      expect(profile.candidateId, equals('CGS-2026-PROP'));
      expect(profile.programme, equals('Doctor of Business Administration (DBA)'));
      expect(profile.faculty, equals('Faculty of Business & Management'));

      // Registry validation
      expect(ProgrammeRegistry.dba.programmeId, equals('PRG-DBA'));
      expect(ProgrammeRegistry.dba.owningFacultyId, equals('FAC-FBM'));
      expect(FacultyRegistry.fbm.facultyId, equals('FAC-FBM'));
    });

    test('2. Sazrin research-title correction and absence of legacy FTAS/Cloud strings', () {
      final panel = AssessorAppointmentService.getPanelForCandidate('CAND-SAZRIN-MOHD');
      expect(panel.isNotEmpty, isTrue);
      for (final apt in panel) {
        expect(
          apt.researchTitle,
          equals('MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA'),
        );
        expect(apt.candidateFacultyId, equals('FAC-FBM'));
        expect(apt.candidateFacultyName, equals('Faculty of Business & Management'));
        expect(apt.researchTitle, isNot(contains('Automated Microservice')));
        expect(apt.candidateFacultyName, isNot(contains('Technology & Applied Sciences')));
      }

      final progress = ResearchWritingProgress.progressForCandidate('CGS-2026-PROP');
      expect(progress.verifiedBy, equals('Prof. Dr. Ahmad Zaidi'));
    });

    test('3. Ahmad Zaidi as Main Supervisor for Sazrin', () {
      // Academic Registry verification
      final ahmadZaidi = AcademicRegistry.profAhmadZaidi;
      expect(ahmadZaidi.academicId, equals('ACAD-AHMAD-ZAIDI'));
      expect('${ahmadZaidi.title} ${ahmadZaidi.legalName}', equals('Prof. Dr. Ahmad Zaidi'));
      expect(ahmadZaidi.legalName, equals('Ahmad Zaidi'));
      expect(ahmadZaidi.academicRank, equals(AcademicRank.professor));
      expect(ahmadZaidi.institutionalRelationship, equals(InstitutionalRelationship.internal));

      // Supervision Resolver verification
      final activeApts =
          SupervisionResolver.getAllActiveAppointmentsForSupervisor('ACAD-AHMAD-ZAIDI');
      expect(activeApts.any((a) => a.candidateId == 'CGS-2026-PROP'), isTrue);

      // Candidate Supervision Context
      final context = CandidateSupervisionContext.contextForCandidate(candidateId: 'CGS-2026-PROP');
      expect(context.mainSupervisor, equals('Prof. Dr. Ahmad Zaidi'));
      expect(context.mainSupervisor, isNot(contains('Hamzah')));

      // Academic Directory repository discovery
      final dirProfile = AcademicDirectoryRepository.getProfileByCanonicalId('ACAD-AHMAD-ZAIDI');
      expect(dirProfile, isNotNull);
      expect(dirProfile!.name, equals('Prof. Dr. Ahmad Zaidi'));
      expect(dirProfile.faculty, contains('Business'));

      // Supervisor academic profile dossier
      final dossier = AcademicProfileRepository.getProfile('supervisor_ahmad_zaidi');
      expect(dossier, isNotNull);
      expect(dossier.fullName, equals('Ahmad Zaidi'));
      expect(dossier.faculty, contains('Business'));

      // Applications ViewModel dynamic supervisees
      final vm = ApplicationsViewModel();
      final supervisees = vm.getDynamicSupervisees('ACAD-AHMAD-ZAIDI');
      expect(supervisees.any((s) => s.candidateId == 'CGS-2026-PROP'), isTrue);
    });

    test('4. Hamzah absent from Sazrin’s active supervisor and assessor records', () {
      // Hamzah is not supervisor for Sazrin
      final hamzahSupervisions =
          SupervisionResolver.getAllActiveAppointmentsForSupervisor('ACAD-HAMZAH');
      expect(hamzahSupervisions.any((a) => a.candidateId == 'CGS-2026-PROP'), isFalse);

      // Hamzah has no active assessor appointments
      final hamzahActive =
          AssessorAppointmentService.getActiveAssessorAppointmentsForAcademic('ACAD-HAMZAH');
      expect(hamzahActive, isEmpty);

      // Hamzah historical record is retained only as superseded
      final hamzahHistorical =
          AssessorAppointmentService.getHistoricalAppointmentsForAcademic('ACAD-HAMZAH');
      expect(hamzahHistorical.length, equals(1));
      expect(
        hamzahHistorical.first.status,
        equals(AssessorAppointmentStatus.supersededExpertiseMismatch),
      );
      expect(hamzahHistorical.first.supersededReason, contains('Expertise mismatch'));

      // Sazrin active panel does not contain Hamzah
      final activePanel =
          AssessorAppointmentService.getActivePanelForCandidate('CAND-SAZRIN-MOHD');
      expect(activePanel.any((a) => a.academicId == 'ACAD-HAMZAH'), isFalse);
    });

    test('5. Nusrah DBA-only Programme Director authority', () {
      final authProgrammes =
          OrganisationalAssignmentResolver.getAuthorizedProgrammesForAcademic(
        academicId: 'ACAD-NUSRAH-SAMAT',
      );
      expect(authProgrammes.isNotEmpty, isTrue);
      expect(
        authProgrammes.every((p) =>
            p.canonicalProgrammeCode == 'DBA' ||
            p.programmeId == 'PRG-DBA' ||
            p.programmeName.contains('Business Administration')),
        isTrue,
      );
      expect(authProgrammes.any((p) => p.programmeId == 'PRG-PHD-BA'), isFalse);
      expect(authProgrammes.any((p) => p.canonicalProgrammeCode == 'PHD-BA'), isFalse);
      expect(authProgrammes.any((p) => p.programmeId == 'PRG-PHD-IT'), isFalse);

      expect(
        OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: 'PhD (Business Administration)',
          academicId: 'ACAD-NUSRAH-SAMAT',
        ),
        isFalse,
      );
      expect(
        OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: 'Doctor of Business Administration',
          academicId: 'ACAD-NUSRAH-SAMAT',
        ),
        isTrue,
      );

      final pdProfile = InstitutionConfig.pdNusrahProfile;
      expect(pdProfile.assignedProgrammes.contains('PRG-DBA'), isTrue);
      expect(
        pdProfile.assignedProgrammes.every((p) =>
            p.contains('DBA') || p.contains('Doctor of Business Administration')),
        isTrue,
      );
      expect(pdProfile.assignedProgrammes.contains('PRG-PHD-BA'), isFalse);
      expect(pdProfile.faculty, equals('Faculty of Business & Management'));
      expect(pdProfile.displayName, equals('Dr. Nusrah binti Samat'));
      expect(pdProfile.isProgrammeDirector, isTrue);
    });

    test('6. Mutalib selectable internal assessor persona', () {
      final available = InstitutionConfig.availableProfiles;
      final mutalib = available.firstWhere((p) => p.id == 'assessor_mutalib');
      expect(mutalib, isNotNull);
      expect(mutalib.displayName, equals('Dr. Abdul Mutalib bin Mohamed Azim'));
      expect(mutalib.academicId, equals('ACAD-ABDUL-MUTALIB'));
      expect(mutalib.faculty, equals('Faculty of Business & Management'));
      expect(mutalib.isAssessor, isTrue);
      expect(mutalib.roleTitle, contains('Internal Assessor'));
    });

    test('7. Notification delivery to Mutalib (nomination and formal offer)', () {
      final notifs = OrbitNotificationService.instance.getNotifications('ACAD-ABDUL-MUTALIB');
      expect(notifs.length, greaterThanOrEqualTo(2));

      final nominationNotif = notifs.firstWhere(
        (n) => n.id == 'NOTIF-MUTALIB-NOMINATION',
      );
      expect(nominationNotif.title, contains('Assessor Nomination Dossier'));
      expect(nominationNotif.message, contains('Sazrin bin Mohd'));

      final offerNotif = notifs.firstWhere(
        (n) => n.id == 'NOTIF-MUTALIB-OFFER',
      );
      expect(offerNotif.title, contains('Assessor Appointment Offer'));
      expect(offerNotif.message, contains('CGS-2026-PROP'));
      expect(offerNotif.message, contains('Doctor of Business Administration'));
      expect(offerNotif.message, contains('MAXIMIZING JOB PERFORMANCE'));
      expect(offerNotif.message, contains('04 Nov 2026'));
      expect(offerNotif.message, contains('https://meet.google.com/oum-dba-sazrin'));
      expect(offerNotif.message, contains('Report Due Date'));
    });

    test('8. Formal appointment acceptance transitions to Accepted & Active', () {
      final aptBefore =
          AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-MUTALIB-SAZRIN');
      expect(aptBefore, isNotNull);
      expect(aptBefore!.status.isAcceptedAndActive, isFalse);

      AssessorAppointmentService.acceptAppointment('APT-ASSESSOR-MUTALIB-SAZRIN');

      final aptAfter =
          AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-MUTALIB-SAZRIN');
      expect(aptAfter!.status, equals(AssessorAppointmentStatus.acceptedAndActive));
      expect(aptAfter.status.isAcceptedAndActive, isTrue);
      expect(aptAfter.acceptedDate, isNotNull);
    });

    test('9. Assessment locked before acceptance', () {
      expect(
        AssessorAppointmentService.canAssessorAccessAssessment('APT-ASSESSOR-MUTALIB-SAZRIN'),
        isFalse,
      );

      // Submitting report before acceptance throws StateError
      expect(
        () => AssessorAppointmentService.submitPgr11Report(
          appointmentId: 'APT-ASSESSOR-MUTALIB-SAZRIN',
          totalScore: 85.0,
          outcomeVerdict: 'Passed',
          comments: 'Early submission attempt',
        ),
        throwsStateError,
      );
    });

    test('10. Assessment unlocked after acceptance', () {
      AssessorAppointmentService.acceptAppointment('APT-ASSESSOR-MUTALIB-SAZRIN');
      expect(
        AssessorAppointmentService.canAssessorAccessAssessment('APT-ASSESSOR-MUTALIB-SAZRIN'),
        isTrue,
      );
    });

    test('11. Three-chapter proposal viewer structure', () {
      final sections = AssessorAppointmentService.sazrinProposalSections;
      final substantiveChapters = sections.where((s) => s.isSubstantiveChapter).toList();
      expect(substantiveChapters.length, equals(3));
      expect(substantiveChapters[0].chapterNumber, equals(1));
      expect(substantiveChapters[1].chapterNumber, equals(2));
      expect(substantiveChapters[2].chapterNumber, equals(3));

      final references = sections.firstWhere((s) => s.type == ProposalSectionType.references);
      expect(references.chapterNumber, isNull);

      final appendices = sections.firstWhere((s) => s.type == ProposalSectionType.appendices);
      expect(appendices.chapterNumber, isNull);
    });

    test('12. PGR11-1 rubric verification', () {
      final rubricReview = AssessorAppointmentService.evaluateAssessorSuitability(
        candidateName: 'Sazrin bin Mohd',
        candidateMatric: 'CGS-2026-PROP',
        candidateProgramme: 'Doctor of Business Administration (DBA)',
        candidateProgrammeFaculty: 'Faculty of Business & Management',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        researchKeywords: ['Human Resource Management', 'Job Performance'],
        assessorName: 'Dr. Abdul Mutalib bin Mohamed Azim',
        assessorAcademicId: 'ACAD-ABDUL-MUTALIB',
        assessorFaculty: 'Faculty of Business & Management',
        assessorExpertiseAreas: ['Human Resource Management', 'Organizational Behaviour'],
        isDoctoralEligible: true,
        isExternalAndIndependent: false,
        hasConflictOfInterest: false,
      );
      expect(rubricReview.outcome, equals(AssessorSuitabilityOutcome.suitable));
    });

    test('13. Autosave draft and report submission', () {
      AssessorAppointmentService.acceptAppointment('APT-ASSESSOR-MUTALIB-SAZRIN');

      // Autosave annotations
      final newAnn = AssessorAnnotation(
        id: 'ANN-TEST-AUTOSAVE-MUTALIB',
        documentId: 'OUM-DBA-2026-PROP',
        pageNumber: 1,
        type: AnnotationType.highlight,
        content: 'Clear conceptual framework.',
        authorName: 'Dr. Abdul Mutalib',
        authorId: 'ACAD-ABDUL-MUTALIB',
        createdAt: DateTime.now(),
      );
      AssessorAppointmentService.addAnnotation(newAnn);
      final annotations = AssessorAppointmentService.getAnnotationsForDocument('OUM-DBA-2026-PROP');
      expect(annotations.any((a) => a.id == 'ANN-TEST-AUTOSAVE-MUTALIB'), isTrue);
      AssessorAppointmentService.deleteAnnotation('ANN-TEST-AUTOSAVE-MUTALIB');

      // Submit PGR11 report
      AssessorAppointmentService.submitPgr11Report(
        appointmentId: 'APT-ASSESSOR-MUTALIB-SAZRIN',
        totalScore: 88.0,
        outcomeVerdict: 'Approved with Minor Modifications',
        comments: 'Strong theoretical alignment and empirical rigor.',
      );

      final aptSubmitted =
          AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-MUTALIB-SAZRIN');
      expect(aptSubmitted!.isPgr11ReportSubmitted, isTrue);
      expect(aptSubmitted.pgr11SubmittedAt, isNotNull);
    });

    test('14. Rescheduling with maximum three dates', () {
      final validDates = [
        ProposedRescheduleOption(
          optionNumber: 1,
          proposedDate: DateTime(2026, 11, 10, 10, 0),
          timeSlot: '10:00 AM',
        ),
        ProposedRescheduleOption(
          optionNumber: 2,
          proposedDate: DateTime(2026, 11, 12, 14, 0),
          timeSlot: '02:00 PM',
        ),
        ProposedRescheduleOption(
          optionNumber: 3,
          proposedDate: DateTime(2026, 11, 15, 9, 30),
          timeSlot: '09:30 AM',
        ),
      ];

      expect(
        () => AssessorAppointmentService.submitRescheduleRequest(
          appointmentId: 'APT-ASSESSOR-MUTALIB-SAZRIN',
          candidateId: 'CAND-SAZRIN-MOHD',
          requestedByAcademicId: 'ACAD-ABDUL-MUTALIB',
          requestedByAcademicName: 'Dr. Abdul Mutalib bin Mohamed Azim',
          reason: 'Academic conference commitment',
          proposedOptions: validDates,
        ),
        returnsNormally,
      );

      // 4 options must fail
      expect(
        () => AssessorAppointmentService.submitRescheduleRequest(
          appointmentId: 'APT-ASSESSOR-MUTALIB-SAZRIN',
          candidateId: 'CAND-SAZRIN-MOHD',
          requestedByAcademicId: 'ACAD-ABDUL-MUTALIB',
          requestedByAcademicName: 'Dr. Abdul Mutalib bin Mohamed Azim',
          reason: 'Too many dates',
          proposedOptions: [
            ...validDates,
            ProposedRescheduleOption(
              optionNumber: 4,
              proposedDate: DateTime(2026, 11, 18, 10, 0),
              timeSlot: '10:00 AM',
            ),
          ],
        ),
        throwsArgumentError,
      );
    });

    test('15. Revised letter and audit trail preservation', () {
      final apt = AssessorAppointmentService.getAppointmentById('APT-ASSESSOR-MUTALIB-SAZRIN')!;
      final originalSessionDate = apt.sessionDate;
      final originalReportDue = apt.reportDueAt;

      final req = AssessorAppointmentService.submitRescheduleRequest(
        appointmentId: 'APT-ASSESSOR-MUTALIB-SAZRIN',
        candidateId: 'CAND-SAZRIN-MOHD',
        requestedByAcademicId: 'ACAD-ABDUL-MUTALIB',
        requestedByAcademicName: 'Dr. Abdul Mutalib bin Mohamed Azim',
        reason: 'Conference commitment',
        proposedOptions: [
          ProposedRescheduleOption(
            optionNumber: 1,
            proposedDate: DateTime(2026, 11, 12, 14, 0),
            timeSlot: '02:00 PM - 04:00 PM',
          ),
        ],
      );

      AssessorAppointmentService.confirmRescheduleOption(
        requestId: req.requestId,
        optionIndex: 0,
        adminNote: 'Confirmed by OUMGC Administrative Officer',
      );

      expect(apt.letterVersion, equals(2));
      expect(apt.appointmentLetterVersion, equals('v1.1'));
      expect(apt.previousSessionDates.isNotEmpty, isTrue);
      expect(apt.previousSessionDates.first, equals(originalSessionDate));

      // Report due date did not silently change
      expect(apt.reportDueAt, equals(originalReportDue));
    });

    test('16. Internal letter with no honorarium or payment language', () {
      final letter = AssessorAppointmentService.generateAppointmentLetter(
        appointmentId: 'APT-ASSESSOR-MUTALIB-SAZRIN',
      )!;
      expect(letter.signatoryName, equals('Assoc. Prof. Ts. Dr. Shishi Kumar A/L Piaralal'));
      expect(letter.signatoryTitle, equals('Director'));
      expect(letter.assessorRole, equals('Internal Assessor'));

      final fullText = letter.mergedBody.toLowerCase();
      expect(fullText, isNot(contains('rm300')));
      expect(fullText, isNot(contains('rm 300')));
      expect(fullText, isNot(contains('honorarium')));
      expect(fullText, isNot(contains('bank account')));
      expect(fullText, isNot(contains('payment')));
    });

    test('17. External letter contains RM300 clause and no bank details', () {
      final letter = AssessorAppointmentService.generateAppointmentLetter(
        appointmentId: 'APT-ASSESSOR-ZABEDA-SAZRIN',
      )!;
      expect(letter.assessorRole, equals('External Assessor'));
      expect(letter.mergedBody, contains('RM 300.00'));
      expect(letter.mergedBody.toLowerCase(), contains('honorarium'));
      expect(letter.mergedBody.toLowerCase(), isNot(contains('account number')));
      expect(letter.mergedBody.toLowerCase(), isNot(contains('maybank')));
      expect(letter.mergedBody.toLowerCase(), isNot(contains('cimb')));
    });

    test('18. No cross-persona leakage', () {
      // Hamzah sees 0 supervisees for Sazrin and 0 assessor cases
      final hamzahCases =
          AssessorAppointmentService.getActiveAssessorAppointmentsForAcademic('ACAD-HAMZAH');
      expect(hamzahCases, isEmpty);

      // Mutalib only sees his assigned assessor cases
      final mutalibCases =
          AssessorAppointmentService.getActiveAssessorAppointmentsForAcademic('ACAD-ABDUL-MUTALIB');
      for (final apt in mutalibCases) {
        expect(apt.academicId, equals('ACAD-ABDUL-MUTALIB'));
      }

      // Nusrah only has DBA authority
      final nusrahProgs =
          OrganisationalAssignmentResolver.getAuthorizedProgrammesForAcademic(
        academicId: 'ACAD-NUSRAH-SAMAT',
      );
      expect(
        nusrahProgs.every((p) =>
            p.canonicalProgrammeCode == 'DBA' ||
            p.programmeId == 'PRG-DBA' ||
            p.programmeName.contains('Business Administration')),
        isTrue,
      );
      expect(nusrahProgs.any((p) => p.programmeId == 'PRG-PHD-BA'), isFalse);
    });
  });
}
