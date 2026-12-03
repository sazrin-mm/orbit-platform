import '../../supervision/models/academic_report_forms.dart';
import '../models/application_models.dart';

/// Comprehensive prototype mock data for ORB-UI-M02 Applications Management Centre.
///
/// Features 12 realistic cross-faculty cases representing all 5 Faculties and all required
/// governance edge cases (Conflict routing, Staff candidate, PGR02 history, 16-word rule,
/// Continuous autosave, 4-tier task ownership, Blocked/Returned, and PGC staging).
class MockApplicationsData {
  MockApplicationsData._();

  static final List<ApplicationCase> initialApplications = [
    // -------------------------------------------------------------------------
    // 1. PGR01 - Supervisor Nomination (Ready for PGC)
    // -------------------------------------------------------------------------
    ApplicationCase(
      id: 'APP-2026-0101',
      orbitCaseRef: 'ORB-PGR01-2026-042',
      applicationType: ApplicationType.pgr01Nomination,
      candidateId: 'CGS-2023-8819',
      candidateName: 'Ahmad Razak Bin Ismail',
      candidateEmail: 'ahmad.razak@oum.edu.my',
      faculty: 'Faculty of Education',
      programme: 'PhD in Education',
      stage: ApplicationStage.approved,
      readiness: ReadinessStatus.completedHistorical,
      waitingWith: WaitingWithParty.none,
      submittedDate: '12 Aug 2026',
      completedDate: '24 August 2026',
      queueVisibility: 'archived',
      isCompleted: true,
      isHistorical: true,
      ageDays: 0,
      dueDays: 0,
      isOverdue: false,
      targetPgcCycle: '',
      committeePaperStatus: 'Completed / Historical',
      nextAction: 'Supervisory appointment confirmed (SVN-HAMZAH-AHMAD-RAZAK) — Preserved Historical Record',
      titleControl: const TitleControlData(
        approvedTitle:
            'Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms',
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Academic Governance',
        primaryOwner: 'Prototype Staff A',
        backupOwner: 'Prototype Staff B',
      ),
      supervisors: const [
        AcademicSupervisor(
          name: 'Prof. Dr. Hamzah Ibrahim',
          role: 'Main Supervisor',
          affiliation: 'Internal OUM',
          institutionName: 'Open University Malaysia',
          email: 'hamzah.ibrahim@oum.edu.my',
          qualification: 'PhD in Educational Leadership (UM)',
          expertiseKeywords: ['Educational Leadership', 'Teacher Competency', 'Digital Pedagogy'],
          mainSupervisionCount: 3,
          coSupervisionCount: 1,
          hasFullCv: true,
          cvDocumentUrl: 'CV_Prof_Hamzah_Ibrahim_2026.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
          isExternalEligible: true,
        ),
        AcademicSupervisor(
          name: 'Assoc. Prof. Dr. Noraini Ahmad',
          role: 'Co-Supervisor',
          affiliation: 'Internal OUM',
          institutionName: 'Open University Malaysia',
          email: 'noraini.ahmad@oum.edu.my',
          qualification: 'PhD in Curriculum & Instruction (UKM)',
          expertiseKeywords: ['Curriculum Design', 'Instructional Tech', 'Quantitative Methods'],
          mainSupervisionCount: 2,
          coSupervisionCount: 3,
          hasFullCv: true,
          cvDocumentUrl: 'CV_AssocProf_Noraini_2026.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
          isExternalEligible: true,
        ),
      ],
      verification: VerificationChecklist.createTemplate(
        ApplicationType.pgr01Nomination,
        allCompleted: true,
        verifiedBy: 'Prototype Staff A',
        verificationNotes:
            'All supervisory qualifications, loads and COI declarations verified. Programme Director recommendation endorsed on 15 Aug 2026.',
      ),
      documents: const [
        VersionedDocument(
          id: 'DOC-0101-1',
          name: 'PGR01_Nomination_Form_Signed.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Ahmad Razak (Candidate)',
          uploadedDate: '12 Aug 2026',
          sizeBytesString: '1.4 MB',
          status: DocumentStatus.verified,
        ),
        VersionedDocument(
          id: 'DOC-0101-2',
          name: 'Academic_CV_Prof_Hamzah_Ibrahim.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Prof. Dr. Hamzah Ibrahim',
          uploadedDate: '13 Aug 2026',
          sizeBytesString: '2.1 MB',
          status: DocumentStatus.verified,
        ),
        VersionedDocument(
          id: 'DOC-0101-3',
          name: 'Research_Outline_Brief.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Ahmad Razak',
          uploadedDate: '12 Aug 2026',
          sizeBytesString: '890 KB',
          status: DocumentStatus.verified,
        ),
      ],
      communications: const [
        CommunicationMessage(
          id: 'COM-0101-1',
          sender: 'ORBIT System',
          senderRole: 'System Automation',
          recipient: 'Prof. Dr. Hamzah Ibrahim',
          timestamp: '12 Aug 2026, 09:30 AM',
          subject: 'Supervisor Nomination Acceptance Request (PGR01)',
          body: 'Automated notification dispatched for supervisory endorsement.',
          isAutomaticReminder: true,
        ),
        CommunicationMessage(
          id: 'COM-0101-2',
          sender: 'Prototype Staff A',
          senderRole: 'OUMGC Operations',
          recipient: 'PGC Secretariat',
          timestamp: '18 Aug 2026, 02:15 PM',
          subject: 'Docket Staged for PGC Cycle 09/2026',
          body: 'Administrative checklist 100% complete. Staged for formal approval.',
        ),
      ],
      timeline: const [
        TimelineEvent(
          id: 'TL-0101-1',
          timestamp: '12 Aug 2026, 09:15 AM',
          title: 'PGR01 Application Submitted',
          description: 'Candidate submitted supervisor nomination form online.',
          actor: 'Ahmad Razak',
          actorRole: 'Candidate',
          stage: ApplicationStage.submitted,
        ),
        TimelineEvent(
          id: 'TL-0101-2',
          timestamp: '14 Aug 2026, 03:00 PM',
          title: 'Proposed Supervisor Accepted',
          description: 'Prof. Dr. Hamzah Ibrahim signed supervisory acceptance and capacity declaration.',
          actor: 'Prof. Dr. Hamzah Ibrahim',
          actorRole: 'Proposed Main Supervisor',
          stage: ApplicationStage.supervisorVerification,
        ),
        TimelineEvent(
          id: 'TL-0101-3',
          timestamp: '16 Aug 2026, 11:30 AM',
          title: 'Programme Director Recommendation',
          description: 'Faculty of Education Programme Director endorsed the nomination docket.',
          actor: 'Assoc. Prof. Dr. Rosli (PD)',
          actorRole: 'Programme Director',
          stage: ApplicationStage.facultyReview,
        ),
        TimelineEvent(
          id: 'TL-0101-4',
          timestamp: '18 Aug 2026, 02:15 PM',
          title: 'Verified & Marked Ready for PGC',
          description: 'OUMGC completed full administrative verification checklist.',
          actor: 'Prototype Staff A',
          actorRole: 'OUMGC Operations',
          stage: ApplicationStage.readyForPgc,
          isKeyMilestone: true,
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // 1b. PGR01 - Supervisor Nomination (Completed / Historical — Sazrin bin Mohd)
    // -------------------------------------------------------------------------
    ApplicationCase(
      id: 'APP-2026-SAZRIN-PGR01',
      orbitCaseRef: 'ORB-PGR01-2026-099',
      applicationType: ApplicationType.pgr01Nomination,
      candidateId: 'CGS-2026-PROP',
      candidateName: 'Sazrin bin Mohd',
      candidateEmail: 'sazrin.mohd@oum.edu.my',
      faculty: 'Faculty of Business and Management',
      programme: 'Doctor of Business Administration (DBA)',
      stage: ApplicationStage.approved,
      readiness: ReadinessStatus.completedHistorical,
      waitingWith: WaitingWithParty.none,
      submittedDate: '18 Jan 2026',
      completedDate: '18 January 2026',
      queueVisibility: 'archived',
      isCompleted: true,
      isHistorical: true,
      ageDays: 0,
      dueDays: 0,
      isOverdue: false,
      targetPgcCycle: '',
      committeePaperStatus: 'Completed / Historical',
      nextAction: 'Supervisory appointment confirmed (SVN-AHMAD-ZAIDI-SAZRIN) — Preserved Historical Record',
      titleControl: const TitleControlData(
        approvedTitle:
            'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Academic Governance',
        primaryOwner: '',
        backupOwner: '',
      ),
      supervisors: const [
        AcademicSupervisor(
          name: 'Prof. Dr. Ahmad Zaidi',
          canonicalAcademicId: 'supervisor_ahmad_zaidi',
          role: 'Main Supervisor',
          affiliation: 'Internal OUM Academic',
          institutionName: 'Open University Malaysia',
          email: 'ahmad_zaidi@oum.edu.my',
          qualification: 'PhD in Human Resource Management',
          expertiseKeywords: [
            'Human Resource Management',
            'Job Performance',
            'Public Sector',
            'Organisational Behaviour'
          ],
          mainSupervisionCount: 5,
          coSupervisionCount: 2,
          hasFullCv: true,
          cvDocumentUrl: 'CV_Prof_Ahmad_Zaidi.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
          isExternalEligible: false,
        ),
        AcademicSupervisor(
          name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
          canonicalAcademicId: 'assessor_zabeda',
          role: 'Co-Supervisor',
          affiliation: 'Internal OUM Academic',
          institutionName: 'Open University Malaysia',
          email: 'zabeda@oum.edu.my',
          qualification: 'PhD in Management (UKM)',
          expertiseKeywords: [
            'Strategic Management',
            'Public Sector Governance',
            'Organizational Leadership'
          ],
          mainSupervisionCount: 2,
          coSupervisionCount: 4,
          hasFullCv: true,
          cvDocumentUrl: 'CV_AssocProf_Zabeda.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
          isExternalEligible: false,
        ),
      ],
      nominees: const [],
      verification: VerificationChecklist.createTemplate(
        ApplicationType.pgr01Nomination,
        allCompleted: true,
        verifiedBy: 'Prototype Staff A',
        verificationNotes:
            'Supervisory appointment confirmed under SVN-AHMAD-ZAIDI-SAZRIN by PGC.',
      ),
      timeline: const [
        TimelineEvent(
          id: 'TL-099-1',
          timestamp: '18 Jan 2026, 09:00 AM',
          title: 'PGR01 Application Submitted',
          description: 'Candidate submitted supervisor nomination form online.',
          actor: 'Sazrin bin Mohd',
          actorRole: 'Candidate',
          stage: ApplicationStage.submitted,
        ),
        TimelineEvent(
          id: 'TL-099-2',
          timestamp: '25 Jan 2026, 02:00 PM',
          title: 'Proposed Supervisor Accepted',
          description: 'Prof. Dr. Ahmad Zaidi accepted Main Supervisor nomination.',
          actor: 'Prof. Dr. Ahmad Zaidi',
          actorRole: 'Main Supervisor',
          stage: ApplicationStage.supervisorVerification,
        ),
        TimelineEvent(
          id: 'TL-099-3',
          timestamp: '18 Feb 2026, 10:00 AM',
          title: 'PGC Supervisory Appointment Endorsed',
          description: 'Postgraduate Committee approved appointment (SVN-AHMAD-ZAIDI-SAZRIN).',
          actor: 'PGC Committee',
          actorRole: 'Governance Authority',
          stage: ApplicationStage.approved,
          isKeyMilestone: true,
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // 1c. PGR12-1 - Proposal Defence Application (Ready for PGC — Sazrin bin Mohd)
    // -------------------------------------------------------------------------
    ApplicationCase(
      id: 'APP-2026-SAZRIN-PGR12-1',
      orbitCaseRef: 'ORB-PGR12-1-2026-088',
      applicationType: ApplicationType.pgr12_1ProposalDefence,
      candidateId: 'CGS-2026-PROP',
      candidateName: 'Sazrin bin Mohd',
      candidateEmail: 'sazrin.mohd@oum.edu.my',
      faculty: 'Faculty of Business and Management',
      programme: 'Doctor of Business Administration (DBA)',
      stage: ApplicationStage.readyForPgc,
      readiness: ReadinessStatus.readyForStaging,
      waitingWith: WaitingWithParty.pgcCommittee,
      submittedDate: '14 Oct 2026',
      ageDays: 8,
      dueDays: 2,
      isOverdue: false,
      targetPgcCycle: 'PGC Cycle 09/2026',
      committeePaperStatus: 'Ready for Staging',
      nextAction: 'Staged for PGC Cycle 09/2026 meeting agenda clearance',
      actualWordCount: 32045,
      isCandidateDeclared: true,
      proposalChecklist: authoritativeProposalFormattingChecklist
          .map(
            (item) => item.copyWith(
              isCandidateCompliant: true,
              supervisorStatus: SupervisorItemVerificationStatus.verified,
              isOfficeVerified: true,
            ),
          )
          .toList(),
      turnitinSimilarity: 14.5,
      hasPublicationsMet: false,
      titleControl: const TitleControlData(
        approvedTitle:
            'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Academic Governance',
        primaryOwner: 'Prototype Manager / OUMGC',
        backupOwner: 'Prototype Staff B',
        managerOversight: 'Prototype Manager (OUMGC)',
      ),
      supervisors: const [
        AcademicSupervisor(
          name: 'Prof. Dr. Ahmad Zaidi',
          canonicalAcademicId: 'supervisor_ahmad_zaidi',
          role: 'Main Supervisor',
          affiliation: 'Internal OUM Academic',
          institutionName: 'Open University Malaysia',
          email: 'ahmad_zaidi@oum.edu.my',
          qualification: 'PhD in Human Resource Management',
          expertiseKeywords: [
            'Human Resource Management',
            'Job Performance',
            'Public Sector',
            'Organisational Behaviour'
          ],
          mainSupervisionCount: 1,
          coSupervisionCount: 0,
          hasFullCv: true,
          cvDocumentUrl: 'CV_Prof_Ahmad_Zaidi.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
        ),
        AcademicSupervisor(
          name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
          canonicalAcademicId: 'assessor_zabeda',
          role: 'Co-Supervisor',
          affiliation: 'Internal OUM Academic',
          institutionName: 'Open University Malaysia',
          email: 'zabeda@oum.edu.my',
          qualification: 'PhD in Management (UKM)',
          expertiseKeywords: [
            'Strategic Management',
            'Public Sector Governance',
            'Organizational Leadership'
          ],
          mainSupervisionCount: 2,
          coSupervisionCount: 4,
          hasFullCv: true,
          cvDocumentUrl: 'CV_AssocProf_Zabeda.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
          isExternalEligible: false,
        ),
      ],
      nominees: const [
        ExaminerNominee(
          name: 'Prof. Dr. Kenneth Tan',
          role: 'External Assessor',
          institution: 'Universiti Malaya',
          designation: 'Professor',
          qualification:
              'PhD in Strategic Human Resource Management & Public Governance',
          expertise: 'Public Sector Workforce Productivity',
          isCvAttached: true,
          cvFileName: 'CV_Prof_Dr_Kenneth_Tan.pdf',
          coiStatus: 'COI Declaration Complete',
          isCoiCleared: true,
          nominationSource: 'Main Supervisor',
          email: 'kenneth.tan@um.edu.my',
          phone: '+60 12-334 4112',
          isExternal: true,
        ),
        ExaminerNominee(
          name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
          role: 'External Assessor',
          institution: 'International Islamic University Malaysia',
          designation: 'Associate Professor',
          qualification: 'PhD in Business Administration / Management',
          expertise: 'Public Sector Management, Job Performance',
          isCvAttached: true,
          cvFileName: 'CV_Assoc_Prof_Dr_Zabeda.pdf',
          coiStatus: 'COI Declaration Complete',
          isCoiCleared: true,
          nominationSource: 'Main Supervisor',
          email: 'zabeda@iium.edu.my',
          phone: '+60 3-6421 6421',
          isExternal: true,
        ),
      ],
      isOumgcVerified: true,
      verification: VerificationChecklist.createTemplate(
        ApplicationType.pgr12_1ProposalDefence,
        allCompleted: true,
        verifiedBy: 'Prototype Manager / OUMGC',
        verificationNotes:
            'All mandatory governance criteria verified & cleared for formal PGC staging.',
      ),
      documents: const [
        VersionedDocument(
          id: 'DOC-PROP-SAZRIN',
          name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Sazrin bin Mohd (Candidate)',
          uploadedDate: '14 Oct 2026',
          sizeBytesString: '979.7 KB',
          status: DocumentStatus.verified,
        ),
        VersionedDocument(
          id: 'DOC-SUP-PGR12-SAZRIN',
          name: 'PGR12-1_Supervisor_Endorsement_AhmadZaidi.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Prof. Dr. Ahmad Zaidi (Main Supervisor)',
          uploadedDate: '14 Oct 2026',
          sizeBytesString: '240 KB',
          status: DocumentStatus.verified,
          notes: 'Supervisor 13-item formatting checklist & academic readiness verification endorsed.',
        ),
      ],
      timeline: const [
        TimelineEvent(
          id: 'TL-SAZRIN-PGR12-1',
          timestamp: '14 Oct 2026, 09:30 AM',
          title: 'PGR12-1 Proposal Defence Application Submitted',
          description: 'Candidate lodged manuscript and formatting declaration.',
          actor: 'Sazrin bin Mohd',
          actorRole: 'Candidate',
          stage: ApplicationStage.submitted,
        ),
        TimelineEvent(
          id: 'TL-SAZRIN-PGR12-2',
          timestamp: '14 Oct 2026, 02:00 PM',
          title: 'Supervisor Readiness Endorsed',
          description:
              'Main Supervisor verified 13/13 formatting checklist items and nominated 2 external assessors.',
          actor: 'Prof. Dr. Ahmad Zaidi',
          actorRole: 'Main Supervisor',
          stage: ApplicationStage.facultyReview,
        ),
        TimelineEvent(
          id: 'TL-SAZRIN-PGR12-3',
          timestamp: '15 Oct 2026, 11:00 AM',
          title: 'Programme Director Academic Endorsement Completed',
          description:
              'Programme Director Dr. Nusrah binti Samat verified academic rigor and external assessor nominations.',
          actor: 'Dr. Nusrah binti Samat',
          actorRole: 'Programme Director',
          stage: ApplicationStage.oumgcVerification,
        ),
        TimelineEvent(
          id: 'TL-SAZRIN-PGR12-4',
          timestamp: '15 Oct 2026, 04:30 PM',
          title: 'OUMGC Verification Completed — Ready for PGC',
          description:
              'Administrative checks satisfied. Staged for formal PGC Committee agenda inclusion.',
          actor: 'Prototype Manager / OUMGC',
          actorRole: 'OUMGC Operations',
          stage: ApplicationStage.readyForPgc,
          isKeyMilestone: true,
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // 1d. PGR12-1 - Proposal Defence Application (Ahmad Razak Bin Ismail)
    // -------------------------------------------------------------------------
    ApplicationCase(
      id: 'APP-2026-AHMAD-PGR12-1',
      orbitCaseRef: 'ORB-PGR12-1-2026-089',
      applicationType: ApplicationType.pgr12_1ProposalDefence,
      candidateId: 'CGS-2023-8819',
      candidateName: 'Ahmad Razak Bin Ismail',
      candidateEmail: 'ahmad.razak@oum.edu.my',
      faculty: 'Faculty of Education',
      programme: 'Doctor of Philosophy (Education)',
      stage: ApplicationStage.supervisorVerification,
      readiness: ReadinessStatus.actionRequired,
      waitingWith: WaitingWithParty.supervisor,
      submittedDate: '15 Nov 2026',
      ageDays: 1,
      dueDays: 13,
      isOverdue: false,
      targetPgcCycle: 'PGC Cycle 11/2026',
      committeePaperStatus: 'Awaiting Supervisor Verification',
      nextAction: 'Main Supervisor verification and endorsement for Proposal Defence',
      actualWordCount: 34400,
      isCandidateDeclared: true,
      proposalChecklist: authoritativeProposalFormattingChecklist
          .map(
            (item) => item.copyWith(
              isCandidateCompliant: true,
              supervisorStatus: SupervisorItemVerificationStatus.pendingReview,
              isOfficeVerified: false,
            ),
          )
          .toList(),
      turnitinSimilarity: 12.0,
      hasPublicationsMet: false,
      titleControl: const TitleControlData(
        approvedTitle:
            'Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms',
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Academic Governance',
        primaryOwner: 'Prototype Manager / OUMGC',
        backupOwner: 'Prototype Staff B',
        managerOversight: 'Prototype Manager (OUMGC)',
      ),
      supervisors: const [
        AcademicSupervisor(
          name: 'Prof. Dr. Hamzah Ibrahim',
          canonicalAcademicId: 'supervisor_hamzah',
          role: 'Main Supervisor',
          affiliation: 'Internal OUM Academic',
          institutionName: 'Open University Malaysia',
          email: 'hamzah@oum.edu.my',
          qualification: 'PhD in Educational Leadership & Technology',
          expertiseKeywords: [
            'Educational Leadership',
            'Teacher Competency',
            'Digital Classrooms',
            'Pedagogical Transformation'
          ],
          mainSupervisionCount: 6,
          coSupervisionCount: 0,
          hasFullCv: true,
          cvDocumentUrl: 'CV_Prof_Dr_Hamzah_Ibrahim.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
        ),
        AcademicSupervisor(
          name: 'Assoc. Prof. Dr. Noraini Ahmad',
          canonicalAcademicId: 'supervisor_noraini',
          role: 'Co-Supervisor',
          affiliation: 'Internal OUM Academic',
          institutionName: 'Open University Malaysia',
          email: 'noraini.ahmad@oum.edu.my',
          qualification: 'PhD in Curriculum & Instruction (UKM)',
          expertiseKeywords: [
            'Curriculum Design',
            'Instructional Tech',
            'Quantitative Methods'
          ],
          mainSupervisionCount: 2,
          coSupervisionCount: 3,
          hasFullCv: true,
          cvDocumentUrl: 'CV_AssocProf_Noraini.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
          isExternalEligible: false,
        ),
      ],
      nominees: const [],
      isOumgcVerified: false,
      verification: VerificationChecklist.createTemplate(
        ApplicationType.pgr12_1ProposalDefence,
        allCompleted: false,
        verifiedBy: '',
        verificationNotes: '',
      ),
      documents: const [
        VersionedDocument(
          id: 'DOC-PROP-AHMAD',
          name: 'PROPOSAL FOR PD_AHMAD RAZAK BIN ISMAIL.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Ahmad Razak Bin Ismail (Candidate)',
          uploadedDate: '15 Nov 2026',
          sizeBytesString: '34,400 words',
          status: DocumentStatus.verified,
        ),
      ],
      timeline: const [
        TimelineEvent(
          id: 'TL-AHMAD-PGR12-1',
          timestamp: '15 Nov 2026, 10:00 AM',
          title: 'PGR12-1 Proposal Defence Application Submitted',
          description:
              'Candidate completed 100% proposal writing progress and submitted PGR12-1 application for supervisor verification.',
          actor: 'Ahmad Razak Bin Ismail',
          actorRole: 'Candidate',
          stage: ApplicationStage.supervisorVerification,
          isKeyMilestone: true,
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // 2. PGR02 - Change of Supervisor (Preserving History)
    // -------------------------------------------------------------------------
    ApplicationCase(
      id: 'APP-2026-0102',
      orbitCaseRef: 'ORB-PGR02-2026-019',
      applicationType: ApplicationType.pgr02Change,
      candidateId: 'CGS-2022-7741',
      candidateName: 'David Tan Wei Lun',
      candidateEmail: 'david.tan@oum.edu.my',
      faculty: 'Faculty of Business & Management',
      programme: 'Doctor of Business Administration (DBA)',
      stage: ApplicationStage.oumgcVerification,
      readiness: ReadinessStatus.actionRequired,
      waitingWith: WaitingWithParty.oumgc,
      submittedDate: '15 Aug 2026',
      ageDays: 9,
      dueDays: 1,
      isOverdue: false,
      targetPgcCycle: 'PGC Cycle 09/2026',
      changeReason:
          'Current Main Supervisor (Assoc. Prof. Dr. Richard Goh) retiring on 31 October 2026. Handover completed to Prof. Dr. Zainal Abidin.',
      nextAction: 'Verify supervisory workload for Prof. Dr. Zainal Abidin & clear COI',
      titleControl: const TitleControlData(
        approvedTitle:
            'Dynamic Capabilities and Supply Chain Resilience in Malaysian SME Manufacturing',
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Academic Governance',
        primaryOwner: 'Prototype Staff B',
        backupOwner: 'Prototype Staff A',
      ),
      previousSupervisors: const [
        AcademicSupervisor(
          name: 'Assoc. Prof. Dr. Richard Goh',
          role: 'Main Supervisor (Historical)',
          affiliation: 'Internal OUM',
          institutionName: 'Open University Malaysia',
          email: 'richard.goh@oum.edu.my',
          qualification: 'PhD in Operations Management (USM)',
          expertiseKeywords: ['Supply Chain', 'Operations Management', 'SME Resilience'],
          mainSupervisionCount: 4,
          coSupervisionCount: 0,
          previousSupervisionHistory: 'Supervised candidate from Sept 2022 to Oct 2026 (48 months).',
          replacementJustification: 'Retirement effective 31 Oct 2026; agreed amicable handover.',
        ),
      ],
      supervisors: const [
        AcademicSupervisor(
          name: 'Prof. Dr. Zainal Abidin',
          role: 'Main Supervisor (Proposed)',
          affiliation: 'Internal OUM',
          institutionName: 'Open University Malaysia',
          email: 'zainal.abidin@oum.edu.my',
          qualification: 'PhD in Strategic Management (UM)',
          expertiseKeywords: ['Dynamic Capabilities', 'Strategic Operations', 'Business Logistics'],
          mainSupervisionCount: 2,
          coSupervisionCount: 2,
          hasFullCv: true,
          cvDocumentUrl: 'CV_Prof_Zainal_Abidin_2026.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
          isExternalEligible: true,
        ),
      ],
      verification: VerificationChecklist.createTemplate(
        ApplicationType.pgr02Change,
        allCompleted: false,
      ).copyWith(
        items: VerificationChecklist.createTemplate(ApplicationType.pgr02Change)
            .items
            .asMap()
            .entries
            .map((e) => e.value.copyWith(isCompleted: e.key < 5))
            .toList(),
        verifiedBy: 'Prototype Staff B',
        verificationNotes: 'Pending final COI verification for replacement supervisor.',
      ),
      documents: const [
        VersionedDocument(
          id: 'DOC-0102-1',
          name: 'PGR02_Change_Supervisor_Signed.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'David Tan (Candidate)',
          uploadedDate: '15 Aug 2026',
          sizeBytesString: '1.2 MB',
          status: DocumentStatus.verified,
        ),
        VersionedDocument(
          id: 'DOC-0102-2',
          name: 'Supervisory_Handover_Agreement.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Assoc. Prof. Dr. Richard Goh',
          uploadedDate: '16 Aug 2026',
          sizeBytesString: '950 KB',
          status: DocumentStatus.verified,
        ),
        VersionedDocument(
          id: 'DOC-0102-3',
          name: 'CV_Prof_Zainal_Abidin.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Prof. Dr. Zainal Abidin',
          uploadedDate: '16 Aug 2026',
          sizeBytesString: '2.4 MB',
          status: DocumentStatus.verified,
        ),
      ],
      timeline: const [
        TimelineEvent(
          id: 'TL-0102-1',
          timestamp: '15 Aug 2026, 11:15 AM',
          title: 'PGR02 Change Application Lodged',
          description: 'Candidate requested change of supervisor due to retirement of main supervisor.',
          actor: 'David Tan',
          actorRole: 'Candidate',
          stage: ApplicationStage.submitted,
        ),
        TimelineEvent(
          id: 'TL-0102-2',
          timestamp: '17 Aug 2026, 04:20 PM',
          title: 'Programme Director Endorsement Signed',
          description: 'Programme Director of Faculty of Business & Management approved the supervisory transfer.',
          actor: 'Assoc. Prof. Dr. Siti Mariam',
          actorRole: 'Programme Director',
          stage: ApplicationStage.facultyReview,
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // 3. PGR12-1 - Proposal Defence Application (Ready for PGC)
    // -------------------------------------------------------------------------
    ApplicationCase(
      id: 'APP-2026-0103',
      orbitCaseRef: 'ORB-PGR12-2026-088',
      applicationType: ApplicationType.pgr12_1ProposalDefence,
      candidateId: 'CGS-2021-4412',
      candidateName: 'Siti Sarah Binti Mansor',
      candidateEmail: 'siti.sarah@oum.edu.my',
      faculty: 'Faculty of Education',
      programme: 'PhD in Education',
      stage: ApplicationStage.readyForPgc,
      readiness: ReadinessStatus.readyForPgc,
      waitingWith: WaitingWithParty.pgcCommittee,
      submittedDate: '08 Aug 2026',
      ageDays: 16,
      dueDays: 0,
      isOverdue: false,
      targetPgcCycle: 'PGC Cycle 09/2026',
      committeePaperStatus: 'Ready for Committee Paper',
      nextAction: 'Clear docket for formal appointment of Assessor panel at PGC',
      titleControl: const TitleControlData(
        approvedTitle:
            'Developing a Hybrid Microlearning Pedagogical Framework for Technical and Vocational Education',
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Examination Secretariat',
        primaryOwner: 'Prototype Staff C',
        backupOwner: 'Prototype Staff D',
      ),
      supervisors: const [
        AcademicSupervisor(
          name: 'Prof. Dr. Rosli Mohamad',
          role: 'Main Supervisor',
          affiliation: 'Internal OUM',
          institutionName: 'Open University Malaysia',
          email: 'rosli.mohamad@oum.edu.my',
          qualification: 'PhD in TVET Pedagogy (UTM)',
          expertiseKeywords: ['TVET Pedagogy', 'Microlearning', 'Instructional Design'],
          mainSupervisionCount: 4,
          coSupervisionCount: 2,
          hasFullCv: true,
          cvDocumentUrl: 'CV_Prof_Rosli_Mohamad.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
        ),
      ],
      nominees: const [
        ExaminerNominee(
          name: 'Prof. Dr. Zulkifli Tahir',
          role: 'External Assessor',
          institution: 'Universiti Teknologi Malaysia (UTM)',
          designation: 'Professor of Technical Education',
          qualification: 'PhD in Vocational Pedagogy (Sheffield)',
          expertise: 'TVET Curriculum & Blended Pedagogy',
          isCvAttached: true,
          cvFileName: 'CV_Prof_Zulkifli_UTM.pdf',
          coiStatus: 'COI Declaration Complete',
          isCoiCleared: true,
          nominationSource: 'Main Supervisor',
        ),
      ],
      verification: VerificationChecklist.createTemplate(
        ApplicationType.pgr12_1ProposalDefence,
        allCompleted: true,
        verifiedBy: 'Prototype Staff C',
        verificationNotes:
            'Supervisor verification verified; External Assessor credentials vetted. Docket ready for PGC.',
      ),
      documents: const [
        VersionedDocument(
          id: 'DOC-0103-1',
          name: 'Research_Proposal_Final_v2.0.pdf',
          version: 'v2.0',
          fileType: 'PDF',
          uploadedBy: 'Siti Sarah',
          uploadedDate: '08 Aug 2026',
          sizeBytesString: '4.8 MB',
          status: DocumentStatus.verified,
        ),
        VersionedDocument(
          id: 'DOC-0103-2',
          name: 'Assessor_Nomination_Dossier.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Prof. Dr. Rosli Mohamad',
          uploadedDate: '10 Aug 2026',
          sizeBytesString: '1.9 MB',
          status: DocumentStatus.verified,
        ),
      ],
      timeline: const [
        TimelineEvent(
          id: 'TL-0103-1',
          timestamp: '08 Aug 2026, 09:30 AM',
          title: 'Proposal Defence Application Submitted',
          description: 'Candidate uploaded proposal v2.0 for evaluation.',
          actor: 'Siti Sarah',
          actorRole: 'Candidate',
          stage: ApplicationStage.submitted,
        ),
        TimelineEvent(
          id: 'TL-0103-2',
          timestamp: '11 Aug 2026, 02:00 PM',
          title: 'Main Supervisor Endorsed & Proposed Assessor',
          description: 'Prof. Dr. Rosli proposed Prof. Dr. Zulkifli (UTM) as External Assessor.',
          actor: 'Prof. Dr. Rosli Mohamad',
          actorRole: 'Main Supervisor',
          stage: ApplicationStage.supervisorVerification,
        ),
        TimelineEvent(
          id: 'TL-0103-3',
          timestamp: '17 Aug 2026, 11:00 AM',
          title: 'Verified & Marked Ready for PGC',
          description: 'OUMGC Examination Secretariat marked docket ready for committee paper packaging.',
          actor: 'Prototype Staff C',
          actorRole: 'OUMGC Operations',
          stage: ApplicationStage.readyForPgc,
          isKeyMilestone: true,
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // 3b. PGR12-1 - Proposal Defence Application (Ready for PGC — Tan Wei Ming)
    // -------------------------------------------------------------------------
    ApplicationCase(
      id: 'APP-2026-TAN-PGR12-1',
      orbitCaseRef: 'ORB-2026-FED-0341',
      applicationType: ApplicationType.pgr12_1ProposalDefence,
      candidateId: 'CAND-8802',
      candidateName: 'Tan Wei Ming',
      candidateEmail: 'tan.weiming@oum.edu.my',
      faculty: 'Faculty of Education',
      programme: 'Doctor of Education',
      stage: ApplicationStage.readyForPgc,
      readiness: ReadinessStatus.readyForPgc,
      waitingWith: WaitingWithParty.pgcCommittee,
      submittedDate: '05 Sep 2026',
      ageDays: 12,
      dueDays: 0,
      isOverdue: false,
      targetPgcCycle: 'PGC Cycle 09/2026',
      committeePaperStatus: 'Ready for Committee Paper',
      nextAction: 'Staged for PGC Cycle 09/2026 meeting agenda clearance',
      actualWordCount: 33200,
      turnitinSimilarity: 12.0,
      hasPublicationsMet: false,
      titleControl: const TitleControlData(
        approvedTitle:
            'EDUCATIONAL LEADERSHIP RESILIENCE IN ASEAN POST-DISRUPTION SCHOOLS',
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Examination Secretariat',
        primaryOwner: 'Prototype Staff B',
        backupOwner: 'Prototype Staff C',
      ),
      supervisors: const [
        AcademicSupervisor(
          name: 'Prof. Dr. Ramli bin Ahmad',
          canonicalAcademicId: 'supervisor_ramli_ahmad',
          role: 'Main Supervisor',
          affiliation: 'Internal OUM',
          institutionName: 'Open University Malaysia',
          email: 'ramli@oum.edu.my',
          qualification: 'PhD in Educational Management (Manchester)',
          expertiseKeywords: ['School Leadership', 'Strategic Planning'],
          mainSupervisionCount: 4,
          coSupervisionCount: 1,
          hasFullCv: true,
          cvDocumentUrl: 'CV_Prof_Ramli_Ahmad.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
        ),
      ],
      nominees: const [
        ExaminerNominee(
          name: 'Prof. Dr. David Wong',
          role: 'External Assessor',
          institution: 'Universiti Putra Malaysia',
          designation: 'Professor of Educational Leadership',
          qualification: 'PhD in Educational Leadership (NUS)',
          expertise: 'Educational Leadership, School Management',
          isCvAttached: true,
          cvFileName: 'CV_Prof_David_Wong_UPM.pdf',
          coiStatus: 'COI Declaration Complete',
          isCoiCleared: true,
          nominationSource: 'Main Supervisor',
        ),
      ],
      verification: VerificationChecklist.createTemplate(
        ApplicationType.pgr12_1ProposalDefence,
        allCompleted: true,
        verifiedBy: 'Senior Governance Officer (Puan Roslina)',
        verificationNotes:
            'Supervisor verification verified; External Assessor credentials vetted. Docket ready for PGC.',
      ),
      documents: const [
        VersionedDocument(
          id: 'DOC-TAN-PROP-01',
          name: 'Proposal for PD_Tan Wei Ming.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Tan Wei Ming',
          uploadedDate: '05 Sep 2026',
          sizeBytesString: '950 KB',
          status: DocumentStatus.verified,
        ),
      ],
      timeline: const [
        TimelineEvent(
          id: 'TL-TAN-1',
          timestamp: '05 Sep 2026, 09:30 AM',
          title: 'PGR12-1 Proposal Defence Application Lodged',
          description: 'Candidate submitted manuscript and completed formatting verification checklist.',
          actor: 'Tan Wei Ming',
          actorRole: 'Candidate',
          stage: ApplicationStage.submitted,
        ),
        TimelineEvent(
          id: 'TL-TAN-2',
          timestamp: '05 Sep 2026, 02:00 PM',
          title: 'Supervisor Readiness Endorsed',
          description: 'Main Supervisor Prof. Dr. Ramli bin Ahmad endorsed proposal readiness and submitted assessor nomination.',
          actor: 'Prof. Dr. Ramli bin Ahmad',
          actorRole: 'Main Supervisor',
          stage: ApplicationStage.supervisorVerification,
        ),
        TimelineEvent(
          id: 'TL-TAN-3',
          timestamp: '06 Sep 2026, 11:00 AM',
          title: 'OUMGC Verified & Marked Ready for PGC',
          description: 'OUMGC Examination Secretariat completed intake verification and approved case for PGC committee paper packaging.',
          actor: 'Senior Governance Officer (Puan Roslina)',
          actorRole: 'OUMGC Operations',
          stage: ApplicationStage.readyForPgc,
          isKeyMilestone: true,
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // 4. PGR12-1 - Proposal Defence Application (Blocked / Title Amendment)
    // -------------------------------------------------------------------------
    ApplicationCase(
      id: 'APP-2026-0104',
      orbitCaseRef: 'ORB-PGR12-2026-091',
      applicationType: ApplicationType.pgr12_1ProposalDefence,
      candidateId: 'CGS-2023-1109',
      candidateName: 'Grace Wong Ling',
      candidateEmail: 'grace.wong@oum.edu.my',
      faculty: 'Faculty of Technology & Applied Sciences', // Canonical: FAC-FTAS (Legacy provenance: Faculty of Health Sciences)
      programme: 'Master of Nursing',
      stage: ApplicationStage.blockedAdditionalInfo,
      readiness: ReadinessStatus.blocked,
      waitingWith: WaitingWithParty.supervisor,
      submittedDate: '10 Aug 2026',
      ageDays: 14,
      dueDays: -2,
      isOverdue: true,
      targetPgcCycle: 'PGC Cycle 09/2026',
      blockerReason:
          'Missing signed External Assessor CV for proposed nominee Dr. Tan Mei Ling.',
      blockerResponsibleParty: 'Main Supervisor',
      nextAction: 'Action Required: Main Supervisor to upload signed CV for External Assessor Dr. Tan Mei Ling',
      titleControl: const TitleControlData(
        approvedTitle:
            'Evaluating Telehealth Acceptance and Clinical Outcomes in Rural Sabah',
        proposedTitle:
            'A Multicentre Empirical Investigation into Telehealth Clinical Outcomes in Rural Community Clinics of East Malaysia',
        hasTitleAmendment: true,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Examination Secretariat',
        primaryOwner: 'Prototype Staff C',
        backupOwner: 'Prototype Staff A',
      ),
      supervisors: const [
        AcademicSupervisor(
          name: 'Assoc. Prof. Dr. Faridah Yusof',
          role: 'Main Supervisor',
          affiliation: 'Internal OUM',
          institutionName: 'Open University Malaysia',
          email: 'faridah.yusof@oum.edu.my',
          qualification: 'PhD in Public Health (UM)',
          expertiseKeywords: ['Telehealth', 'Rural Nursing', 'Clinical Protocols'],
          mainSupervisionCount: 3,
          coSupervisionCount: 1,
          hasFullCv: true,
          cvDocumentUrl: 'CV_AssocProf_Faridah.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
        ),
      ],
      nominees: const [
        ExaminerNominee(
          name: 'Dr. Tan Mei Ling',
          role: 'External Assessor',
          institution: 'Universiti Malaysia Sabah (UMS)',
          designation: 'Senior Lecturer',
          qualification: 'PhD in Clinical Nursing (Monash)',
          expertise: 'Rural Health Delivery & Remote Monitoring',
          isCvAttached: false,
          cvFileName: null,
          coiStatus: 'Pending Review',
          isCoiCleared: false,
          nominationSource: 'Main Supervisor',
        ),
      ],
      verification: VerificationChecklist.createTemplate(
        ApplicationType.pgr12_1ProposalDefence,
        allCompleted: false,
      ).copyWith(
        items: VerificationChecklist.createTemplate(ApplicationType.pgr12_1ProposalDefence)
            .items
            .asMap()
            .entries
            .map((e) => e.value.copyWith(isCompleted: e.key < 4))
            .toList(),
        verifiedBy: 'Prototype Staff C',
        verificationNotes:
            'Blocker raised: External Assessor CV missing. Notice sent to Main Supervisor.',
      ),
      documents: const [
        VersionedDocument(
          id: 'DOC-0104-1',
          name: 'Proposal_Draft_v1.0.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Grace Wong',
          uploadedDate: '10 Aug 2026',
          sizeBytesString: '3.2 MB',
          status: DocumentStatus.verified,
        ),
      ],
      communications: const [
        CommunicationMessage(
          id: 'COM-0104-1',
          sender: 'Prototype Staff C',
          senderRole: 'OUMGC Operations',
          recipient: 'Assoc. Prof. Dr. Faridah Yusof',
          timestamp: '19 Aug 2026, 10:00 AM',
          subject: 'Action Required: Missing External Assessor CV (Case Ref: ORB-PGR12-2026-091)',
          body:
              'Please submit the updated structured Academic CV for Dr. Tan Mei Ling (UMS) to enable verification clearance.',
        ),
      ],
      timeline: const [
        TimelineEvent(
          id: 'TL-0104-1',
          timestamp: '10 Aug 2026, 10:00 AM',
          title: 'PD Application Submitted',
          description: 'Candidate submitted Proposal Defence form and proposal draft.',
          actor: 'Grace Wong',
          actorRole: 'Candidate',
          stage: ApplicationStage.submitted,
        ),
        TimelineEvent(
          id: 'TL-0104-2',
          timestamp: '19 Aug 2026, 10:15 AM',
          title: 'Application Blocked — Additional Info Required',
          description: 'OUMGC raised blocker: External Assessor CV missing.',
          actor: 'Prototype Staff C',
          actorRole: 'OUMGC Operations',
          stage: ApplicationStage.blockedAdditionalInfo,
          isKeyMilestone: true,
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // 5. PGR01 - Supervisor Nomination (Supervisor Review)
    // -------------------------------------------------------------------------
    ApplicationCase(
      id: 'APP-2026-0105',
      orbitCaseRef: 'ORB-PGR01-2026-045',
      applicationType: ApplicationType.pgr01Nomination,
      candidateId: 'CGS-2024-0021',
      candidateName: 'Mohd Faiz Bin Shahril',
      candidateEmail: 'faiz.shahril@oum.edu.my',
      faculty: 'Faculty of Computing and Analytics',
      programme: 'PhD in Information Technology',
      stage: ApplicationStage.supervisorVerification,
      readiness: ReadinessStatus.pendingExternal,
      waitingWith: WaitingWithParty.supervisor,
      submittedDate: '18 Aug 2026',
      ageDays: 6,
      dueDays: 4,
      isOverdue: false,
      targetPgcCycle: 'PGC Cycle 10/2026',
      nextAction: 'Awaiting Main Supervisor digital acceptance signature',
      titleControl: const TitleControlData(
        approvedTitle:
            'Federated Learning Optimization for Edge AI in Internet of Medical Things',
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Academic Governance',
        primaryOwner: 'Prototype Staff A',
        backupOwner: 'Prototype Staff B',
      ),
      supervisors: const [
        AcademicSupervisor(
          name: 'Prof. Dr. Lim Chee Seng',
          role: 'Main Supervisor',
          affiliation: 'Internal OUM',
          institutionName: 'Open University Malaysia',
          email: 'lim.cheeseng@oum.edu.my',
          qualification: 'PhD in Computer Science (NTU)',
          expertiseKeywords: ['Federated Learning', 'Edge Computing', 'Cyber-Physical Systems'],
          mainSupervisionCount: 2,
          coSupervisionCount: 1,
          hasFullCv: true,
          cvDocumentUrl: 'CV_Prof_Lim_2026.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
        ),
      ],
      verification: VerificationChecklist.createTemplate(
        ApplicationType.pgr01Nomination,
        allCompleted: false,
      ).copyWith(
        items: VerificationChecklist.createTemplate(ApplicationType.pgr01Nomination)
            .items
            .asMap()
            .entries
            .map((e) => e.value.copyWith(isCompleted: e.key < 2))
            .toList(),
      ),
      documents: const [
        VersionedDocument(
          id: 'DOC-0105-1',
          name: 'PGR01_Nomination_Form.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Mohd Faiz',
          uploadedDate: '18 Aug 2026',
          sizeBytesString: '1.6 MB',
          status: DocumentStatus.pendingReview,
        ),
      ],
      timeline: const [
        TimelineEvent(
          id: 'TL-0105-1',
          timestamp: '18 Aug 2026, 02:30 PM',
          title: 'PGR01 Form Lodged',
          description: 'Candidate submitted nomination for Prof. Dr. Lim Chee Seng.',
          actor: 'Mohd Faiz',
          actorRole: 'Candidate',
          stage: ApplicationStage.submitted,
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // 6. PGR12-2 - Viva Voce Application (Ready for PGC)
    // -------------------------------------------------------------------------
    ApplicationCase(
      id: 'APP-2026-0106',
      orbitCaseRef: 'ORB-PGR12-2026-061',
      applicationType: ApplicationType.pgr12_2VivaVoce,
      candidateId: 'CGS-2020-3321',
      candidateName: 'Kavitha A/P Subramaniam',
      candidateEmail: 'kavitha.s@oum.edu.my',
      faculty: 'Faculty of Business & Management',
      programme: 'PhD in Business Administration',
      stage: ApplicationStage.readyForPgc,
      readiness: ReadinessStatus.readyForPgc,
      waitingWith: WaitingWithParty.pgcCommittee,
      submittedDate: '05 Aug 2026',
      ageDays: 19,
      dueDays: 0,
      isOverdue: false,
      targetPgcCycle: 'PGC Cycle 09/2026',
      committeePaperStatus: 'Ready for Committee Paper',
      turnitinSimilarity: 14.0,
      hasPublicationsMet: true,
      publicationStatus: PublicationRequirementStatus.verified,
      nextAction: 'Staged for formal Examiner Panel appointment at PGC Cycle 09/2026',
      titleControl: const TitleControlData(
        approvedTitle:
            'Corporate Governance and ESG Compliance in ASEAN Listed Maritime Companies',
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Examination Secretariat',
        primaryOwner: 'Prototype Staff D',
        backupOwner: 'Prototype Staff C',
      ),
      supervisors: const [
        AcademicSupervisor(
          name: 'Prof. Dr. Zainal Abidin',
          role: 'Main Supervisor',
          affiliation: 'Internal OUM',
          institutionName: 'Open University Malaysia',
          email: 'zainal.abidin@oum.edu.my',
          qualification: 'PhD in Strategic Management (UM)',
          expertiseKeywords: ['Corporate Governance', 'ESG Strategies', 'Maritime Logistics'],
          mainSupervisionCount: 2,
          coSupervisionCount: 2,
          hasFullCv: true,
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
        ),
      ],
      nominees: const [
        ExaminerNominee(
          name: 'Prof. Dr. Anthony Hopkins',
          role: 'External Examiner',
          institution: 'National University of Singapore (NUS)',
          designation: 'Chair Professor of Corporate Finance',
          qualification: 'PhD in Economics (LSE)',
          expertise: 'ASEAN Corporate Governance & ESG Regulations',
          isCvAttached: true,
          cvFileName: 'CV_Prof_Hopkins_NUS.pdf',
          coiStatus: 'COI Declaration Complete',
          isCoiCleared: true,
          isPriorPdAssessor: true,
          continuityRationale:
              'Assessed Proposal Defence in 2023. PGC to determine independent appointment as Examiner.',
          nominationSource: 'Main Supervisor',
        ),
      ],
      verification: VerificationChecklist.createTemplate(
        ApplicationType.pgr12_2VivaVoce,
        allCompleted: true,
        verifiedBy: 'Prototype Staff D',
        verificationNotes:
            'Thesis repository version verified. Turnitin similarity 14.0% (< 30% standard). Applicable publication requirement status verified.',
      ),
      documents: const [
        VersionedDocument(
          id: 'DOC-0106-1',
          name: 'Examination_Thesis_Final.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Kavitha Subramaniam',
          uploadedDate: '05 Aug 2026',
          sizeBytesString: '12.4 MB',
          status: DocumentStatus.verified,
        ),
        VersionedDocument(
          id: 'DOC-0106-2',
          name: 'Turnitin_Certificate_14pct.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Prof. Dr. Zainal Abidin',
          uploadedDate: '06 Aug 2026',
          sizeBytesString: '1.1 MB',
          status: DocumentStatus.verified,
        ),
        VersionedDocument(
          id: 'DOC-0106-3',
          name: 'Scopus_Publication_Offprint.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Kavitha Subramaniam',
          uploadedDate: '05 Aug 2026',
          sizeBytesString: '2.3 MB',
          status: DocumentStatus.verified,
        ),
      ],
      timeline: const [
        TimelineEvent(
          id: 'TL-0106-1',
          timestamp: '05 Aug 2026, 11:00 AM',
          title: 'Viva Voce Application Submitted',
          description: 'Candidate deposited examination thesis and Turnitin report.',
          actor: 'Kavitha Subramaniam',
          actorRole: 'Candidate',
          stage: ApplicationStage.submitted,
        ),
        TimelineEvent(
          id: 'TL-0106-2',
          timestamp: '08 Aug 2026, 04:30 PM',
          title: 'Main Supervisor Thesis Verification',
          description: 'Supervisor verified readiness and proposed External Examiner.',
          actor: 'Prof. Dr. Zainal Abidin',
          actorRole: 'Main Supervisor',
          stage: ApplicationStage.supervisorVerification,
        ),
        TimelineEvent(
          id: 'TL-0106-3',
          timestamp: '15 Aug 2026, 03:00 PM',
          title: 'Verified & Marked Ready for PGC',
          description: 'Full administrative and academic checks passed.',
          actor: 'Prototype Staff D',
          actorRole: 'OUMGC Operations',
          stage: ApplicationStage.readyForPgc,
          isKeyMilestone: true,
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // 7. PGR01 - Supervisor Nomination (Staff Candidate)
    // -------------------------------------------------------------------------
    ApplicationCase(
      id: 'APP-2026-0107',
      orbitCaseRef: 'ORB-PGR01-2026-048',
      applicationType: ApplicationType.pgr01Nomination,
      candidateId: 'STAFF-2018-092',
      candidateName: 'Azman Bin Hashim',
      candidateEmail: 'azman.hashim@oum.edu.my',
      faculty: 'Faculty of Social Sciences & Humanities',
      programme: 'PhD in Social Sciences',
      stage: ApplicationStage.oumgcVerification,
      readiness: ReadinessStatus.actionRequired,
      waitingWith: WaitingWithParty.oumgc,
      submittedDate: '16 Aug 2026',
      ageDays: 8,
      dueDays: 2,
      isOverdue: false,
      isStaffCandidate: true,
      targetPgcCycle: 'PGC Cycle 09/2026',
      nextAction: 'Staff Candidate Rule: Verify External Nominee requirements apply for subsequent panels',
      titleControl: const TitleControlData(
        approvedTitle:
            'Social Media Political Discourse and Youth Civic Engagement in Urban Malaysia',
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Academic Governance',
        primaryOwner: 'Prototype Staff C',
        backupOwner: 'Prototype Staff B',
      ),
      supervisors: const [
        AcademicSupervisor(
          name: 'Prof. Dr. Syed Mansor',
          role: 'Main Supervisor',
          affiliation: 'Internal OUM',
          institutionName: 'Open University Malaysia',
          email: 'syed.mansor@oum.edu.my',
          qualification: 'PhD in Political Communication (UM)',
          expertiseKeywords: ['Political Communication', 'Youth Engagement', 'Digital Media'],
          mainSupervisionCount: 2,
          coSupervisionCount: 1,
          hasFullCv: true,
          cvDocumentUrl: 'CV_Prof_Syed_Mansor.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
          isExternalEligible: true,
        ),
      ],
      verification: VerificationChecklist.createTemplate(
        ApplicationType.pgr01Nomination,
        isStaff: true,
        allCompleted: false,
      ).copyWith(
        items: VerificationChecklist.createTemplate(ApplicationType.pgr01Nomination, isStaff: true)
            .items
            .asMap()
            .entries
            .map((e) => e.value.copyWith(isCompleted: e.key < 6))
            .toList(),
      ),
      documents: const [
        VersionedDocument(
          id: 'DOC-0107-1',
          name: 'PGR01_Staff_Candidate_Dossier.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Azman Hashim',
          uploadedDate: '16 Aug 2026',
          sizeBytesString: '2.8 MB',
          status: DocumentStatus.verified,
        ),
      ],
      timeline: const [
        TimelineEvent(
          id: 'TL-0107-1',
          timestamp: '16 Aug 2026, 10:45 AM',
          title: 'PGR01 Staff Candidate Lodged',
          description: 'Staff candidate application recorded.',
          actor: 'Azman Hashim',
          actorRole: 'Candidate (Staff)',
          stage: ApplicationStage.submitted,
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // 8. PGR12-1 - Conflict Routing (Main Sup is Programme Director -> Dean)
    // -------------------------------------------------------------------------
    ApplicationCase(
      id: 'APP-2026-0108',
      orbitCaseRef: 'ORB-PGR12-2026-095',
      applicationType: ApplicationType.pgr12_1ProposalDefence,
      candidateId: 'CGS-2024-5519',
      candidateName: 'Mariam binti Abdul Rahman',
      candidateEmail: 'mariam.rahman@oum.edu.my',
      faculty: 'Faculty of Technology & Applied Sciences', // Canonical: FAC-FTAS (Legacy provenance: Faculty of Health Sciences)
      programme: 'Doctor of Nursing (DN)',
      stage: ApplicationStage.facultyReview,
      readiness: ReadinessStatus.pendingFaculty,
      waitingWith: WaitingWithParty.facultyDean,
      submittedDate: '11 Aug 2026',
      ageDays: 13,
      dueDays: 1,
      isOverdue: false,
      hasConflictRouting: true,
      conflictRoutingExplanation:
          'Governance Conflict Detected: Main Supervisor (Prof. Dr. Nor Aziah) is also the Programme Director. Academic review routed directly to Faculty Dean (Prof. Dr. Fauziah) to prevent self-review.',
      targetPgcCycle: 'PGC Cycle 09/2026',
      nextAction: 'Awaiting Faculty Dean independent endorsement due to conflict routing',
      titleControl: const TitleControlData(
        approvedTitle:
            'Critical Care Nursing Competencies in Managing Post-Surgical Sepsis Protocol',
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Examination Secretariat',
        primaryOwner: 'Prototype Staff A',
        backupOwner: 'Prototype Staff D',
      ),
      supervisors: const [
        AcademicSupervisor(
          name: 'Prof. Dr. Nor Aziah (Programme Director)',
          role: 'Main Supervisor',
          affiliation: 'Internal OUM',
          institutionName: 'Open University Malaysia',
          email: 'nor.aziah@oum.edu.my',
          qualification: 'PhD in Critical Care Nursing (UM)',
          expertiseKeywords: ['Sepsis Protocol', 'Critical Care', 'Clinical Nursing'],
          mainSupervisionCount: 3,
          coSupervisionCount: 1,
          hasFullCv: true,
          coiStatus: 'Potential Conflict',
          coiDeclarationCleared: false,
        ),
      ],
      nominees: const [
        ExaminerNominee(
          name: 'Assoc. Prof. Dr. Salmah Kassim',
          role: 'External Assessor',
          institution: 'Universiti Kebangsaan Malaysia (UKM)',
          designation: 'Associate Professor of Nursing',
          qualification: 'PhD in Clinical Protocols (Liverpool)',
          expertise: 'Sepsis Management & Clinical Trials',
          isCvAttached: true,
          cvFileName: 'CV_AssocProf_Salmah_UKM.pdf',
          coiStatus: 'COI Declaration Complete',
          isCoiCleared: true,
          nominationSource: 'Main Supervisor',
        ),
      ],
      verification: VerificationChecklist.createTemplate(
        ApplicationType.pgr12_1ProposalDefence,
        hasConflict: true,
        allCompleted: false,
      ).copyWith(
        items: VerificationChecklist.createTemplate(ApplicationType.pgr12_1ProposalDefence, hasConflict: true)
            .items
            .asMap()
            .entries
            .map((e) => e.value.copyWith(isCompleted: e.key < 5))
            .toList(),
      ),
      documents: const [
        VersionedDocument(
          id: 'DOC-0108-1',
          name: 'Proposal_Sepsis_Protocols.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Faridah Ali',
          uploadedDate: '11 Aug 2026',
          sizeBytesString: '2.1 MB',
          status: DocumentStatus.verified,
        ),
      ],
      timeline: const [
        TimelineEvent(
          id: 'TL-0108-1',
          timestamp: '11 Aug 2026, 09:00 AM',
          title: 'Proposal Defence Form Lodged',
          description: 'Conflict routing activated automatically by ORBIT governance engine.',
          actor: 'Faridah Ali',
          actorRole: 'Candidate',
          stage: ApplicationStage.submitted,
        ),
        TimelineEvent(
          id: 'TL-0108-2',
          timestamp: '13 Aug 2026, 02:30 PM',
          title: 'Main Supervisor Verified & Forwarded to Dean',
          description: 'Supervisor endorsed scope and bypassed Programme Director review.',
          actor: 'Prof. Dr. Nor Aziah',
          actorRole: 'Main Supervisor',
          stage: ApplicationStage.supervisorVerification,
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // 9. PGR12-1 - Staff Candidate Proposal Defence
    // -------------------------------------------------------------------------
    ApplicationCase(
      id: 'APP-2026-0109',
      orbitCaseRef: 'ORB-PGR12-2026-098',
      applicationType: ApplicationType.pgr12_1ProposalDefence,
      candidateId: 'STAFF-2020-044',
      candidateName: 'Lee Mei Ling',
      candidateEmail: 'meiling.lee@oum.edu.my',
      faculty: 'Faculty of Computing and Analytics',
      programme: 'PhD in Information Technology',
      stage: ApplicationStage.supervisorVerification,
      readiness: ReadinessStatus.actionRequired,
      waitingWith: WaitingWithParty.supervisor,
      submittedDate: '14 Aug 2026',
      ageDays: 10,
      dueDays: 2,
      isOverdue: false,
      isStaffCandidate: true,
      targetPgcCycle: 'PGC Cycle 09/2026',
      nextAction: 'Awaiting Main Supervisor (Prof. Dr. Tan Chong Hin) PGR12-1 report and readiness certification',
      titleControl: const TitleControlData(
        approvedTitle:
            'Blockchain-Enabled Secure Data Sharing Architecture for Smart Cities',
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Examination Secretariat',
        primaryOwner: 'Prototype Staff B',
        backupOwner: 'Prototype Staff C',
      ),
      supervisors: const [
        AcademicSupervisor(
          name: 'Prof. Dr. Tan Chong Hin',
          role: 'Main Supervisor',
          affiliation: 'Internal OUM',
          institutionName: 'Open University Malaysia',
          email: 'chonghin.tan@oum.edu.my',
          qualification: 'PhD in Distributed Systems (NUS)',
          expertiseKeywords: ['Blockchain', 'Distributed Security', 'Smart City Architectures'],
          mainSupervisionCount: 3,
          coSupervisionCount: 1,
          hasFullCv: true,
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
        ),
      ],
      nominees: const [
        ExaminerNominee(
          name: 'Prof. Dr. Vikram Nair',
          role: 'External Assessor (Staff Candidate Rule)',
          institution: 'Nanyang Technological University (NTU)',
          designation: 'Professor of Computer Engineering',
          qualification: 'PhD in Cyber Security (Imperial College)',
          expertise: 'Blockchain Protocols & Smart City Security',
          isCvAttached: true,
          cvFileName: 'CV_Prof_Vikram_NTU.pdf',
          coiStatus: 'COI Declaration Complete',
          isCoiCleared: true,
          nominationSource: 'Main Supervisor',
        ),
      ],
      verification: VerificationChecklist.createTemplate(
        ApplicationType.pgr12_1ProposalDefence,
        isStaff: true,
        allCompleted: false,
      ).copyWith(
        items: VerificationChecklist.createTemplate(ApplicationType.pgr12_1ProposalDefence, isStaff: true)
            .items
            .asMap()
            .entries
            .map((e) => e.value.copyWith(isCompleted: e.key < 5))
            .toList(),
      ),
      documents: const [
        VersionedDocument(
          id: 'DOC-0109-1',
          name: 'Proposal_Smart_City_Blockchain.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Lee Mei Ling',
          uploadedDate: '14 Aug 2026',
          sizeBytesString: '3.6 MB',
          status: DocumentStatus.verified,
        ),
      ],
      timeline: const [
        TimelineEvent(
          id: 'TL-0109-1',
          timestamp: '14 Aug 2026, 03:00 PM',
          title: 'PD Application Submitted by Staff Candidate',
          description: 'External Assessor nominated as per staff candidate rule.',
          actor: 'Lee Mei Ling',
          actorRole: 'Candidate (Staff)',
          stage: ApplicationStage.submitted,
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // 10. PGR02 - Change of Supervisor (Unassigned Intake)
    // -------------------------------------------------------------------------
    ApplicationCase(
      id: 'APP-2026-0110',
      orbitCaseRef: 'ORB-PGR02-2026-022',
      applicationType: ApplicationType.pgr02Change,
      candidateId: 'CAND-8836',
      candidateName: 'Mohd Faiz bin Ramli',
      candidateEmail: 'faiz.ramli@oum.edu.my',
      faculty: 'Faculty of Social Sciences & Humanities',
      programme: 'Doctor of Philosophy (Social Sciences)',
      stage: ApplicationStage.oumgcVerification,
      readiness: ReadinessStatus.actionRequired,
      waitingWith: WaitingWithParty.oumgc,
      submittedDate: '19 Aug 2026',
      ageDays: 5,
      dueDays: 3,
      isOverdue: false,
      changeReason:
          'Candidate relocation to Sabah learning centre; requesting transfer to Sabah-based supervisor.',
      nextAction: 'Assign case to OUMGC intake officer for initial triage',
      titleControl: const TitleControlData(
        approvedTitle:
            'Indigenous Community Radio and Cultural Preservation in Rural Borneo',
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Academic Governance',
        primaryOwner: 'Unassigned',
        backupOwner: 'Unassigned',
      ),
      previousSupervisors: const [
        AcademicSupervisor(
          name: 'Dr. Zaleha Binti Omar',
          role: 'Main Supervisor (Historical)',
          affiliation: 'Internal OUM',
          institutionName: 'Open University Malaysia',
          email: 'zaleha.omar@oum.edu.my',
          qualification: 'PhD in Media Studies (UM)',
          expertiseKeywords: ['Indigenous Media', 'Broadcasting', 'Cultural Studies'],
          mainSupervisionCount: 1,
          coSupervisionCount: 1,
          previousSupervisionHistory: 'Supervised candidate from March 2023 to Aug 2026 (41 months).',
          replacementJustification: 'Candidate geographical relocation to Sabah.',
        ),
      ],
      supervisors: const [
        AcademicSupervisor(
          name: 'Assoc. Prof. Dr. Jeffrey Lang',
          role: 'Main Supervisor (Proposed)',
          affiliation: 'Internal OUM',
          institutionName: 'Open University Malaysia (Sabah LC)',
          email: 'jeffrey.lang@oum.edu.my',
          qualification: 'PhD in Cultural Anthropology (UNIMAS)',
          expertiseKeywords: ['Borneo Anthropology', 'Community Radio', 'Oral History'],
          mainSupervisionCount: 1,
          coSupervisionCount: 2,
          hasFullCv: true,
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
        ),
      ],
      verification: VerificationChecklist.createTemplate(
        ApplicationType.pgr02Change,
        allCompleted: false,
      ).copyWith(
        items: VerificationChecklist.createTemplate(ApplicationType.pgr02Change)
            .items
            .asMap()
            .entries
            .map((e) => e.value.copyWith(isCompleted: e.key < 3))
            .toList(),
      ),
      documents: const [
        VersionedDocument(
          id: 'DOC-0110-1',
          name: 'PGR02_Transfer_Request.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Mohd Faiz',
          uploadedDate: '19 Aug 2026',
          sizeBytesString: '850 KB',
          status: DocumentStatus.pendingReview,
        ),
      ],
      timeline: const [
        TimelineEvent(
          id: 'TL-0110-1',
          timestamp: '19 Aug 2026, 08:30 AM',
          title: 'PGR02 Application Received',
          description: 'Awaiting triage and ownership assignment.',
          actor: 'Mohd Faiz',
          actorRole: 'Candidate',
          stage: ApplicationStage.submitted,
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // 11. PGR12-2 - Viva Voce Application (Returned for Action)
    // -------------------------------------------------------------------------
    ApplicationCase(
      id: 'APP-2026-0111',
      orbitCaseRef: 'ORB-PGR12-2026-059',
      applicationType: ApplicationType.pgr12_2VivaVoce,
      candidateId: 'CGS-2019-9012',
      candidateName: 'Nurul Huda Binti Razali',
      candidateEmail: 'nurul.huda@oum.edu.my',
      faculty: 'Faculty of Education',
      programme: 'PhD in Education',
      stage: ApplicationStage.returnedForAction,
      readiness: ReadinessStatus.blocked,
      waitingWith: WaitingWithParty.candidate,
      submittedDate: '02 Aug 2026',
      ageDays: 22,
      dueDays: -5,
      isOverdue: true,
      targetPgcCycle: 'PGC Cycle 10/2026',
      turnitinSimilarity: 32.4, // Exceeds < 30% threshold
      hasPublicationsMet: false,
      publicationStatus: PublicationRequirementStatus.pending,
      blockerReason:
          'Turnitin similarity report is 32.4%, exceeding the approved threshold (< 30%). Revised thesis body / re-check required through the applicable Turnitin process.',
      blockerResponsibleParty: 'Candidate',
      nextAction: 'Awaiting amended thesis resubmission with Turnitin similarity < 30%',
      titleControl: const TitleControlData(
        approvedTitle:
            'Gamification Strategies in Open and Distance Learning for Non-Traditional Students',
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Examination Secretariat',
        primaryOwner: 'Prototype Staff C',
        backupOwner: 'Prototype Staff D',
      ),
      supervisors: const [],
      verification: VerificationChecklist.createTemplate(
        ApplicationType.pgr12_2VivaVoce,
        allCompleted: false,
      ).copyWith(
        items: VerificationChecklist.createTemplate(ApplicationType.pgr12_2VivaVoce)
            .items
            .asMap()
            .entries
            .map((e) => e.value.copyWith(isCompleted: e.key < 4))
            .toList(),
        verifiedBy: 'Prototype Staff C',
        verificationNotes:
            'Turnitin score 32.4% exceeds approved threshold (< 30%). Revised thesis body / re-check required through the applicable Turnitin process.',
      ),
      documents: const [
        VersionedDocument(
          id: 'DOC-0111-1',
          name: 'Thesis_Draft_Returned.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Nurul Huda',
          uploadedDate: '02 Aug 2026',
          sizeBytesString: '15.2 MB',
          status: DocumentStatus.superseded,
          notes: 'Returned due to Turnitin index 32.4%',
        ),
      ],
      timeline: const [
        TimelineEvent(
          id: 'TL-0111-1',
          timestamp: '02 Aug 2026, 11:30 AM',
          title: 'Viva Application Lodged',
          description: 'Candidate uploaded examination thesis.',
          actor: 'Nurul Huda',
          actorRole: 'Candidate',
          stage: ApplicationStage.submitted,
        ),
        TimelineEvent(
          id: 'TL-0111-2',
          timestamp: '07 Aug 2026, 03:15 PM',
          title: 'Application Returned for Action',
          description: 'Turnitin similarity index 32.4% exceeds approved threshold (< 30%). Revised thesis body / re-check required through the applicable Turnitin process.',
          actor: 'Prototype Staff C',
          actorRole: 'OUMGC Operations',
          stage: ApplicationStage.returnedForAction,
          isKeyMilestone: true,
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // 12. PGR01 - Supervisor Nomination (OUMGC Intake Clearance)
    // -------------------------------------------------------------------------
    ApplicationCase(
      id: 'APP-2026-0112',
      orbitCaseRef: 'ORB-PGR01-2026-051',
      applicationType: ApplicationType.pgr01Nomination,
      candidateId: 'CAND-8813',
      candidateName: 'Tan Siew Ling',
      candidateEmail: 'siewling@oum.edu.my',
      faculty: 'Faculty of Computing and Analytics',
      programme: 'Doctor of Philosophy (Information Technology)',
      stage: ApplicationStage.oumgcVerification,
      readiness: ReadinessStatus.actionRequired,
      waitingWith: WaitingWithParty.oumgc,
      submittedDate: '17 Aug 2026',
      ageDays: 7,
      dueDays: 3,
      isOverdue: false,
      targetPgcCycle: 'PGC Cycle 10/2026',
      nextAction: 'Complete OUMGC administrative check on supervisor workload threshold',
      titleControl: const TitleControlData(
        approvedTitle:
            'Zero Trust Architecture Implementation in Hybrid Cloud Banking Infrastructures',
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Academic Governance',
        primaryOwner: 'Prototype Staff A',
        backupOwner: 'Prototype Staff C',
      ),
      supervisors: const [
        AcademicSupervisor(
          name: 'Assoc. Prof. Dr. Ramesh Krishnan',
          role: 'Main Supervisor',
          affiliation: 'Internal OUM',
          institutionName: 'Open University Malaysia',
          email: 'ramesh.krishnan@oum.edu.my',
          qualification: 'PhD in Information Security (UPM)',
          expertiseKeywords: ['Zero Trust', 'Cloud Security', 'Financial Technologies'],
          mainSupervisionCount: 1,
          coSupervisionCount: 2,
          hasFullCv: true,
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
        ),
      ],
      verification: VerificationChecklist.createTemplate(
        ApplicationType.pgr01Nomination,
        allCompleted: false,
      ).copyWith(
        items: VerificationChecklist.createTemplate(ApplicationType.pgr01Nomination)
            .items
            .asMap()
            .entries
            .map((e) => e.value.copyWith(isCompleted: e.key < 5))
            .toList(),
      ),
      documents: const [
        VersionedDocument(
          id: 'DOC-0112-1',
          name: 'PGR01_Zero_Trust.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Tan Siew Ling',
          uploadedDate: '17 Aug 2026',
          sizeBytesString: '1.7 MB',
          status: DocumentStatus.verified,
        ),
      ],
      timeline: const [
        TimelineEvent(
          id: 'TL-0112-1',
          timestamp: '17 Aug 2026, 04:00 PM',
          title: 'PGR01 Application Lodged',
          description: 'Candidate submitted nomination for Assoc. Prof. Dr. Ramesh.',
          actor: 'Tan Siew Ling',
          actorRole: 'Candidate',
          stage: ApplicationStage.submitted,
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // 13. PGR12-2 - Viva Voce Application (Siti Hajar - Candidate Action Required)
    // -------------------------------------------------------------------------
    ApplicationCase(
      id: 'APP-2026-0201',
      orbitCaseRef: 'ORB-PGR12-2026-112',
      applicationType: ApplicationType.pgr12_2VivaVoce,
      candidateId: 'CGS-2022-7712',
      candidateName: 'Siti Hajar binti Osman',
      candidateEmail: 'siti.hajar@oum.edu.my',
      faculty: 'Faculty of Education',
      programme: 'Doctor of Philosophy (Education)',
      stage: ApplicationStage.draft,
      readiness: ReadinessStatus.actionRequired,
      waitingWith: WaitingWithParty.candidate,
      submittedDate: '20 Aug 2026',
      ageDays: 3,
      dueDays: 4,
      isOverdue: false,
      targetPgcCycle: 'PGC Cycle 10/2026',
      nextAction: 'Candidate to record Actual Word Count and submit Form PGR12-2',
      blockerReason: 'Actual Word Count Required',
      blockerResponsibleParty: 'Candidate',
      titleControl: const TitleControlData(
        approvedTitle:
            'AI-Driven Adaptive Learning in Malaysian Higher Education',
        hasTitleAmendment: false,
      ),
      ownership: const CaseOwnership(
        team: 'OUMGC Examination Secretariat',
        primaryOwner: 'Prototype Staff C',
        backupOwner: 'Prototype Staff D',
      ),
      supervisors: const [
        AcademicSupervisor(
          name: 'Prof. Dr. Hamzah Ibrahim',
          role: 'Main Supervisor',
          affiliation: 'External',
          academicCategory: 'External Malaysian Academic',
          institutionName: null,
          email: null,
          qualification: 'PhD in Educational Leadership',
          mainSupervisionCount: 4,
          coSupervisionCount: 1,
          hasFullCv: true,
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
        ),
        AcademicSupervisor(
          name: 'Assoc. Prof. Dr. Noraini Ahmad',
          role: 'Co-Supervisor',
          affiliation: 'Internal OUM',
          institutionName: 'Open University Malaysia',
          email: 'noraini.ahmad@oum.edu.my',
          qualification: 'PhD in Curriculum & Instruction',
          mainSupervisionCount: 2,
          coSupervisionCount: 3,
          hasFullCv: true,
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
        ),
      ],
      turnitinSimilarity: 18.0,
      actualWordCount: null,
      verification: VerificationChecklist.createTemplate(
        ApplicationType.pgr12_2VivaVoce,
        allCompleted: false,
      ),
      documents: const [
        VersionedDocument(
          id: 'DOC-0201-1',
          name: 'Full_Thesis_Dissertation_Draft.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Siti Hajar binti Osman',
          uploadedDate: '20 Aug 2026',
          sizeBytesString: '18.4 MB',
          status: DocumentStatus.verified,
        ),
        VersionedDocument(
          id: 'DOC-0201-2',
          name: 'Learning_Centre_Turnitin_Report.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Learning Centre',
          uploadedDate: '20 Aug 2026',
          sizeBytesString: '2.4 MB',
          status: DocumentStatus.verified,
        ),
        VersionedDocument(
          id: 'DOC-0201-3',
          name: 'Thesis_Formatting_Checklist.pdf',
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: 'Siti Hajar binti Osman',
          uploadedDate: '20 Aug 2026',
          sizeBytesString: '1.1 MB',
          status: DocumentStatus.verified,
        ),
      ],
      timeline: const [
        TimelineEvent(
          id: 'TL-0201-1',
          timestamp: '20 Aug 2026, 10:00 AM',
          title: 'Viva Voce Readiness Application Draft (PGR12-2)',
          description: 'Candidate drafted thesis/dissertation submission. Actual Word Count required before final submission.',
          actor: 'Siti Hajar binti Osman',
          actorRole: 'Candidate',
          stage: ApplicationStage.draft,
        ),
      ],
    ),
  ];
}
