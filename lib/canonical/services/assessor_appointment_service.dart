import 'dart:convert';
import 'dart:typed_data';
import '../models/assessor_appointment_models.dart';
import '../registries/academic_registry.dart';
import '../registries/faculty_registry.dart';
import '../registries/programme_registry.dart';
import 'admin_template_repository.dart';
import 'proposal_defence_report_repository.dart';
import '../../shared/services/shared_storage/shared_storage.dart';
import '../../shared/services/notifications/orbit_notification_service.dart';
import '../../features/applications/services/application_storage_service.dart';

/// Authoritative Canonical Service for Assessor Appointments, Proposal Metadata,
/// Reschedule Workflow, Annotation Layer, Proposal Defence Session, and Suitability Governance.
class AssessorAppointmentService {
  AssessorAppointmentService._();

  /// Sazrin's canonical proposal manuscript structure
  /// Invariant: Exactly three substantive chapters. References and Appendices are separate sections.
  static final List<ProposalDocumentSection> sazrinProposalSections = [
    const ProposalDocumentSection(
      chapterNumber: 1,
      title: 'Introduction & Problem Statement',
      startPage: 1,
      endPage: 18,
      type: ProposalSectionType.substantiveChapter,
    ),
    const ProposalDocumentSection(
      chapterNumber: 2,
      title: 'Literature Review & Theoretical Framework',
      startPage: 19,
      endPage: 50,
      type: ProposalSectionType.substantiveChapter,
    ),
    const ProposalDocumentSection(
      chapterNumber: 3,
      title: 'Research Methodology & Empirical Survey Design',
      startPage: 51,
      endPage: 74,
      type: ProposalSectionType.substantiveChapter,
    ),
    const ProposalDocumentSection(
      title: 'Academic & Policy References',
      startPage: 75,
      endPage: 86,
      type: ProposalSectionType.references,
    ),
    const ProposalDocumentSection(
      title: 'Research Instruments & Agency Permissions',
      startPage: 87,
      endPage: 94,
      type: ProposalSectionType.appendices,
    ),
  ];

  /// Proposal Upload Slot State
  static bool _isProposalUploaded = false;
  static String? _uploadedProposalFileName;
  static DateTime? _uploadedProposalDate;

  static bool hasCandidateUploadedProposal(String candidateId) => _isProposalUploaded;
  static String? getUploadedProposalFileName(String candidateId) => _uploadedProposalFileName;
  static DateTime? getUploadedProposalDate(String candidateId) => _uploadedProposalDate;

  static void uploadProposalForCandidate({
    required String candidateId,
    required String fileName,
    Uint8List? fileBytes,
  }) {
    _isProposalUploaded = true;
    _uploadedProposalFileName = fileName;
    _uploadedProposalDate = DateTime.now();
    for (final apt in _appointments.where((a) => a.candidateId == candidateId)) {
      apt.hasUploadedProposal = true;
      apt.uploadedProposalFileName = fileName;
      apt.uploadedProposalDate = _uploadedProposalDate;
    }
  }

  /// Authoritative appointments store
  static final List<AssessorAppointment> _appointments = [
    // 1. Historical Superseded Appointment: Prof. Dr. Hamzah Ibrahim
    AssessorAppointment(
      appointmentId: 'APT-ASSESSOR-HAMZAH-SAZRIN',
      referenceNumber: 'OUM/OUMGC/PD/2026/ASM-0881',
      academicId: AcademicRegistry.profHamzah.academicId, // 'ACAD-HAMZAH'
      assessorName: 'Prof. Dr. Hamzah Ibrahim',
      assessorFacultyId: FacultyRegistry.foe.facultyId, // 'FAC-FoE'
      assessorFacultyName: FacultyRegistry.foe.officialFacultyName, // 'Faculty of Education'
      candidateId: 'CAND-SAZRIN-MOHD',
      candidateMatric: 'CGS-2026-PROP',
      candidateName: 'Sazrin bin Mohd',
      programmeId: ProgrammeRegistry.dba.programmeId, // 'PRG-DBA'
      programmeName:
          '${ProgrammeRegistry.dba.programmeName} (${ProgrammeRegistry.dba.canonicalProgrammeCode})', // 'Doctor of Business Administration (DBA)'
      candidateFacultyId: FacultyRegistry.fbm.facultyId, // 'FAC-FBM'
      candidateFacultyName: FacultyRegistry.fbm.officialFacultyName, // 'Faculty of Business & Management'
      role: 'External Assessor',
      status: AssessorAppointmentStatus.supersededExpertiseMismatch,
      researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
      abstractText:
          'This empirical investigation explores the primary determinants influencing job performance '
          'among public sector employees in Malaysia. It examines the mediating dynamics of public service '
          'motivation, organizational culture, performance appraisal fairness, and transformational leadership.',
      keywords: const [
        'Public Sector Management',
        'Job Performance',
        'Human Resource Management',
        'Organizational Behaviour',
      ],
      sessionDate: DateTime(2026, 11, 18, 10, 0),
      appointedDate: DateTime(2026, 7, 1),
      acceptedDate: DateTime(2026, 7, 16, 9, 30),
      supersededDate: DateTime(2026, 10, 11, 4, 30),
      supersededReason:
          'Expertise mismatch: Assessor specialization is Education (FAC-FoE); candidate DBA research focuses on Public Sector HR Management (FAC-FBM). Superseded per OUMGC panel reconstitution directive.',
      paymentEligibilityStatus: 'Ineligible — Superseded',
      hasUploadedProposal: true,
      uploadedProposalFileName: 'Sazrin_DBA_Proposal_Job_Performance_Public_Sector.pdf',
      uploadedProposalDate: DateTime(2026, 10, 10, 14, 0),
      supervisorName: 'Prof. Dr. Ahmad Zaidi',
    ),

    // 2. Proposed Internal Assessor pending PGC/MJPAU decision: Dr. Nusrah binti Samat
    AssessorAppointment(
      appointmentId: 'APT-ASSESSOR-NUSRAH-SAZRIN',
      referenceNumber: 'OUM/OUMGC/PD/2026/ASM-0901',
      academicId: AcademicRegistry.drNusrahSamat.academicId, // 'ACAD-NUSRAH-SAMAT'
      assessorName: 'Dr. Nusrah binti Samat',
      assessorFacultyId: FacultyRegistry.fbm.facultyId, // 'FAC-FBM'
      assessorFacultyName: FacultyRegistry.fbm.officialFacultyName, // 'Faculty of Business & Management'
      candidateId: 'CAND-SAZRIN-MOHD',
      candidateMatric: 'CGS-2026-PROP',
      candidateName: 'Sazrin bin Mohd',
      programmeId: ProgrammeRegistry.dba.programmeId, // 'PRG-DBA'
      programmeName:
          '${ProgrammeRegistry.dba.programmeName} (${ProgrammeRegistry.dba.canonicalProgrammeCode})',
      candidateFacultyId: FacultyRegistry.fbm.facultyId,
      candidateFacultyName: FacultyRegistry.fbm.officialFacultyName,
      role: 'Internal Assessor',
      status: AssessorAppointmentStatus.nominatedPendingApproval,
      acceptedDate: null,
      acceptedAuditText: null,
      researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
      abstractText:
          'This empirical investigation explores the primary determinants influencing job performance '
          'among public sector employees in Malaysia. It examines the mediating dynamics of public service '
          'motivation, organizational culture, performance appraisal fairness, and transformational leadership.',
      keywords: const [
        'Human Resource Management',
        'Performance Management',
        'Public Sector Management',
        'Organizational Behaviour',
      ],
      sessionDate: null,
      sessionTime: '',
      venue: '',
      meetingUrl: null,
      appointmentLetterPublishedAt: null,
      reportDueAt: null,
      appointedDate: null,
      acceptanceDeadline: null,
      honorariumAmount: 0.0, // Internal academic receives no external honorarium
      paymentEligibilityStatus: 'Pending PGC/MJPAU Approval',
      sourceTemplateId: 'OUMGC-TPL-INT-ASSESSOR-DOCX-2026',
      supervisorName: 'Prof. Dr. Ahmad Zaidi',
      hasUploadedProposal: true,
      uploadedProposalFileName: 'Proposal for PD_Sazrin Bin Mohd.pdf',
      uploadedProposalDate: DateTime(2026, 10, 10, 14, 0),
      isCanonicallyVerified: false, // Hard gate: unlocked ONLY after MJPAU approval & OUMGC release
    ),

    // 2b. Second Active Internal Assessor Appointment: Nurul Aini binti Kassim (Approved in MJPAU Cycle 08/2026)
    AssessorAppointment(
      appointmentId: 'APT-ASSESSOR-NUSRAH-NURUL',
      referenceNumber: 'OUM/OUMGC/PD/2026/ASM-0905',
      academicId: AcademicRegistry.drNusrahSamat.academicId, // 'ACAD-NUSRAH-SAMAT'
      assessorName: 'Dr. Nusrah binti Samat',
      assessorFacultyId: FacultyRegistry.fbm.facultyId, // 'FAC-FBM'
      assessorFacultyName: FacultyRegistry.fbm.officialFacultyName,
      candidateId: 'CAND-NURUL-AINI',
      candidateMatric: 'CGS-2026-PROP-02',
      candidateName: 'Nurul Aini binti Kassim',
      programmeId: ProgrammeRegistry.phdBa.programmeId,
      programmeName: '${ProgrammeRegistry.phdBa.programmeName} (${ProgrammeRegistry.phdBa.canonicalProgrammeCode})',
      candidateFacultyId: FacultyRegistry.fbm.facultyId,
      candidateFacultyName: FacultyRegistry.fbm.officialFacultyName,
      role: 'Internal Assessor',
      status: AssessorAppointmentStatus.offered,
      acceptedDate: null,
      acceptedAuditText: null,
      researchTitle: 'FINTECH ADOPTION, DIGITAL FINANCIAL LITERACY AND SUSTAINABILITY IN MALAYSIAN RURAL SMES',
      abstractText:
          'This empirical investigation explores determinants of FinTech platform adoption and digital financial literacy across rural micro and small enterprises in Malaysia, analyzing structural mediating effects on long-term enterprise sustainability.',
      keywords: const [
        'FinTech Adoption',
        'Digital Financial Literacy',
        'Rural SMEs',
        'Financial Inclusion',
      ],
      sessionDate: DateTime(2026, 11, 25, 14, 30),
      sessionTime: '02:30 PM - 04:30 PM',
      venue: 'Online via Google Meet',
      meetingUrl: 'https://meet.google.com/oum-fbm-nurul',
      appointmentLetterPublishedAt: DateTime(2026, 10, 15, 10, 0),
      reportDueAt: DateTime(2026, 11, 20, 17, 0),
      appointedDate: DateTime(2026, 10, 15),
      acceptanceDeadline: DateTime(2026, 10, 29),
      honorariumAmount: 0.0, // Internal academic
      paymentEligibilityStatus: 'Ineligible (Internal Assessor)',
      sourceTemplateId: 'OUMGC-TPL-INT-ASSESSOR-DOCX-2026',
      supervisorName: 'Assoc. Prof. Dr. Roslan bin Samsudin',
      hasUploadedProposal: true,
      uploadedProposalFileName: 'Proposal for PD_Nurul Aini binti Kassim.pdf',
      uploadedProposalDate: DateTime(2026, 10, 15, 11, 0),
      isCanonicallyVerified: true,
    ),

    // 2c. Active External Assessor for Nurul Aini binti Kassim
    AssessorAppointment(
      appointmentId: 'APT-ASSESSOR-HASSAN-NURUL',
      referenceNumber: 'OUM/OUMGC/PD/2026/ASM-0906',
      academicId: 'ACAD-EXT-MOHD-HASSAN',
      assessorName: 'Prof. Dato\' Dr. Mohd Hassan Mohd Osman',
      assessorFacultyId: 'FAC-EXT-UTM',
      assessorFacultyName: 'Universiti Teknologi Malaysia (UTM)',
      candidateId: 'CAND-NURUL-AINI',
      candidateMatric: 'CGS-2026-PROP-02',
      candidateName: 'Nurul Aini binti Kassim',
      programmeId: ProgrammeRegistry.phdBa.programmeId,
      programmeName: '${ProgrammeRegistry.phdBa.programmeName} (${ProgrammeRegistry.phdBa.canonicalProgrammeCode})',
      candidateFacultyId: FacultyRegistry.fbm.facultyId,
      candidateFacultyName: FacultyRegistry.fbm.officialFacultyName,
      role: 'External Assessor',
      status: AssessorAppointmentStatus.acceptedAndActive,
      acceptedDate: DateTime(2026, 10, 18, 9, 15),
      acceptedAuditText: 'Accepted via ORBIT Academic Portal on 18 Oct 2026',
      researchTitle: 'FINTECH ADOPTION, DIGITAL FINANCIAL LITERACY AND SUSTAINABILITY IN MALAYSIAN RURAL SMES',
      abstractText:
          'This empirical investigation explores determinants of FinTech platform adoption and digital financial literacy across rural micro and small enterprises in Malaysia, analyzing structural mediating effects on long-term enterprise sustainability.',
      keywords: const [
        'FinTech Adoption',
        'Digital Financial Literacy',
        'Rural SMEs',
        'Financial Inclusion',
      ],
      sessionDate: DateTime(2026, 11, 25, 14, 30),
      sessionTime: '02:30 PM - 04:30 PM',
      venue: 'Online via Google Meet',
      meetingUrl: 'https://meet.google.com/oum-fbm-nurul',
      appointmentLetterPublishedAt: DateTime(2026, 10, 15, 10, 0),
      reportDueAt: DateTime(2026, 11, 20, 17, 0),
      appointedDate: DateTime(2026, 10, 15),
      acceptanceDeadline: DateTime(2026, 10, 29),
      honorariumAmount: 300.0,
      paymentEligibilityStatus: 'Pending Session & Report',
      sourceTemplateId: 'OUMGC-TPL-EXT-ASSESSOR-DOCX-2026',
      supervisorName: 'Assoc. Prof. Dr. Roslan bin Samsudin',
      hasUploadedProposal: true,
      uploadedProposalFileName: 'Proposal for PD_Nurul Aini binti Kassim.pdf',
      uploadedProposalDate: DateTime(2026, 10, 15, 11, 0),
      isCanonicallyVerified: true,
    ),

    // 3. Reconstituted Active External Assessor: Assoc. Prof. Dr. Zabeda Abdul Hamid
    AssessorAppointment(
      appointmentId: 'APT-ASSESSOR-ZABEDA-SAZRIN',
      referenceNumber: 'OUM/OUMGC/PD/2026/ASM-0902',
      academicId: 'ACAD-EXT-ZABEDA',
      assessorName: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
      assessorFacultyId: 'FAC-EXT-IIUM',
      assessorFacultyName: 'International Islamic University Malaysia (IIUM)',
      candidateId: 'CAND-SAZRIN-MOHD',
      candidateMatric: 'CGS-2026-PROP',
      candidateName: 'Sazrin bin Mohd',
      programmeId: ProgrammeRegistry.dba.programmeId,
      programmeName:
          '${ProgrammeRegistry.dba.programmeName} (${ProgrammeRegistry.dba.canonicalProgrammeCode})',
      candidateFacultyId: FacultyRegistry.fbm.facultyId,
      candidateFacultyName: FacultyRegistry.fbm.officialFacultyName,
      role: 'External Assessor',
      status: AssessorAppointmentStatus.nominatedPendingApproval,
      acceptedDate: null,
      acceptedAuditText: null,
      researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
      abstractText:
          'This empirical investigation explores the primary determinants influencing job performance '
          'among public sector employees in Malaysia. It examines the mediating dynamics of public service '
          'motivation, organizational culture, performance appraisal fairness, and transformational leadership.',
      keywords: const [
        'Human Resource Management',
        'Job Performance',
        'Public Sector Management',
        'Organizational Behaviour',
      ],
      sessionDate: null,
      sessionTime: '',
      venue: '',
      meetingUrl: null,
      appointmentLetterPublishedAt: null,
      reportDueAt: null,
      appointedDate: null,
      acceptanceDeadline: null,
      honorariumAmount: 0.0,
      paymentEligibilityStatus: 'Pending PGC/MJPAU Approval',
      sourceTemplateId: 'OUMGC-TPL-EXT-ASSESSOR-DOCX-2026',
      supervisorName: 'Prof. Dr. Ahmad Zaidi',
      hasUploadedProposal: true,
      uploadedProposalFileName: 'Proposal for PD_Sazrin Bin Mohd.pdf',
      uploadedProposalDate: DateTime(2026, 10, 10, 14, 0),
      isCanonicallyVerified: false, // Nomination pending PGC / MJPAU approval
    ),

    // 4. Authoritative Active External Assessor: Prof. Dr. Kenneth Tan
    AssessorAppointment(
      appointmentId: 'APT-ASSESSOR-KENNETH-SAZRIN',
      referenceNumber: 'OUM/OUMGC/PD/2026/ASM-0903',
      academicId: 'external_prof_kenneth_tan',
      assessorName: 'Prof. Dr. Kenneth Tan',
      assessorFacultyId: 'FAC-EXT-UM',
      assessorFacultyName: 'Universiti Malaya (UM)',
      candidateId: 'CAND-SAZRIN-MOHD',
      candidateMatric: 'CGS-2026-PROP',
      candidateName: 'Sazrin bin Mohd',
      programmeId: ProgrammeRegistry.dba.programmeId,
      programmeName:
          '${ProgrammeRegistry.dba.programmeName} (${ProgrammeRegistry.dba.canonicalProgrammeCode})',
      candidateFacultyId: FacultyRegistry.fbm.facultyId,
      candidateFacultyName: FacultyRegistry.fbm.officialFacultyName,
      role: 'External Assessor',
      status: AssessorAppointmentStatus.nominatedPendingApproval,
      researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
      abstractText:
          'This empirical investigation explores the primary determinants influencing job performance '
          'among public sector employees in Malaysia. It examines the mediating dynamics of public service '
          'motivation, organizational culture, performance appraisal fairness, and transformational leadership.',
      keywords: const [
        'Human Resource Management',
        'Job Performance',
        'Public Sector Management',
        'Organizational Behaviour',
      ],
      sessionDate: null,
      sessionTime: '',
      venue: '',
      meetingUrl: null,
      appointmentLetterPublishedAt: null,
      reportDueAt: null,
      appointedDate: null,
      acceptanceDeadline: null,
      honorariumAmount: 300.0,
      paymentEligibilityStatus: 'Pending PGC/MJPAU Approval',
      sourceTemplateId: 'OUMGC-TPL-EXT-ASSESSOR-DOCX-2026',
      supervisorName: 'Prof. Dr. Ahmad Zaidi',
      hasUploadedProposal: true,
      uploadedProposalFileName: 'Proposal for PD_Sazrin Bin Mohd.pdf',
      uploadedProposalDate: DateTime(2026, 10, 10, 14, 0),
      isCanonicallyVerified: false,
    ),
    // 5. Prof. Dr. Ahmad Zaidi — Internal Assessor for Harun bin Mat (PhD BA Proposal Defence)
    AssessorAppointment(
      appointmentId: 'APT-2026-ASSESSOR-04',
      referenceNumber: 'OUM/OUMGC/PD/2026/ASM-0904',
      academicId: 'ACAD-AHMAD-ZAIDI',
      assessorName: 'Prof. Dr. Ahmad Zaidi',
      assessorFacultyId: FacultyRegistry.fbm.facultyId,
      assessorFacultyName: FacultyRegistry.fbm.officialFacultyName,
      candidateId: 'CAND-8833',
      candidateMatric: 'CGS00772190',
      candidateName: 'Harun bin Mat',
      programmeId: ProgrammeRegistry.phdBa.programmeId,
      programmeName:
          '${ProgrammeRegistry.phdBa.programmeName} (${ProgrammeRegistry.phdBa.canonicalProgrammeCode})',
      candidateFacultyId: FacultyRegistry.fbm.facultyId,
      candidateFacultyName: FacultyRegistry.fbm.officialFacultyName,
      role: 'Internal Assessor',
      status: AssessorAppointmentStatus.acceptedAndActive,
      researchTitle: 'Strategic Leadership Agility and Organizational Resilience in Malaysian GLCs',
      abstractText:
          'This study investigates how strategic leadership agility shapes organizational resilience '
          'and sustainable competitive performance across Malaysian Government-Linked Companies (GLCs).',
      keywords: const [
        'Strategic Leadership',
        'Organizational Resilience',
        'Corporate Governance',
        'GLCs',
      ],
      sessionDate: DateTime(2026, 11, 18, 10, 0),
      sessionTime: '10:00 AM - 12:00 PM',
      venue: 'Online via Google Meet',
      meetingUrl: 'https://meet.google.com/oum-phd-harun',
      appointmentLetterPublishedAt: DateTime(2026, 10, 12, 9, 0),
      reportDueAt: DateTime(2026, 11, 15, 17, 0),
      appointedDate: DateTime(2026, 10, 12),
      acceptedDate: DateTime(2026, 10, 14, 11, 20),
      acceptanceDeadline: DateTime(2026, 10, 26),
      acceptedAuditText: 'Accepted via ORBIT Academic Portal on 14 Oct 2026',
      honorariumAmount: 0.0,
      paymentEligibilityStatus: 'Internal Academic Appointment (Non-Claimable)',
      sourceTemplateId: 'OUMGC-TPL-INT-ASSESSOR-DOCX-2026',
      supervisorName: 'Dr. Abdul Mutalib bin Mohamed Azim',
      hasUploadedProposal: true,
      uploadedProposalFileName: 'Harun_Mat_PGR12-1_Proposal_v1.pdf',
      uploadedProposalDate: DateTime(2026, 10, 11, 15, 30),
      isCanonicallyVerified: true,
    ),
    // 6. Prof. Dr. Hamzah Ibrahim — Active Internal Assessor for Nurul Ain binti Hassan (PhD Edu Proposal Defence)
    AssessorAppointment(
      appointmentId: 'APT-2026-ASSESSOR-05',
      referenceNumber: 'OUM/OUMGC/PD/2026/ASM-0905',
      academicId: 'ACAD-HAMZAH',
      assessorName: 'Prof. Dr. Hamzah Ibrahim',
      assessorFacultyId: FacultyRegistry.foe.facultyId,
      assessorFacultyName: FacultyRegistry.foe.officialFacultyName,
      candidateId: 'CAND-8834',
      candidateMatric: 'CGS00881234',
      candidateName: 'Nurul Ain binti Hassan',
      programmeId: ProgrammeRegistry.phdEdu.programmeId,
      programmeName:
          '${ProgrammeRegistry.phdEdu.programmeName} (${ProgrammeRegistry.phdEdu.canonicalProgrammeCode})',
      candidateFacultyId: FacultyRegistry.foe.facultyId,
      candidateFacultyName: FacultyRegistry.foe.officialFacultyName,
      role: 'Internal Assessor',
      status: AssessorAppointmentStatus.acceptedAndActive,
      researchTitle: 'Digital Pedagogical Leadership and Teacher Self-Efficacy in Malaysian Secondary Schools',
      abstractText:
          'This study examines the influence of digital pedagogical leadership practices on teacher self-efficacy '
          'and instructional innovation across public secondary schools in Malaysia.',
      keywords: const [
        'Educational Leadership',
        'Digital Pedagogy',
        'Teacher Self-Efficacy',
      ],
      sessionDate: DateTime(2026, 11, 20, 14, 30),
      sessionTime: '02:30 PM - 04:30 PM',
      venue: 'Online via Google Meet',
      meetingUrl: 'https://meet.google.com/oum-phd-nurulain',
      appointmentLetterPublishedAt: DateTime(2026, 10, 15, 9, 0),
      reportDueAt: DateTime(2026, 11, 17, 17, 0),
      appointedDate: DateTime(2026, 10, 15),
      acceptedDate: DateTime(2026, 10, 16, 10, 0),
      acceptanceDeadline: DateTime(2026, 10, 29),
      acceptedAuditText: 'Accepted via ORBIT Academic Portal on 16 Oct 2026',
      honorariumAmount: 0.0,
      paymentEligibilityStatus: 'Internal Academic Appointment (Non-Claimable)',
      sourceTemplateId: 'OUMGC-TPL-INT-ASSESSOR-DOCX-2026',
      supervisorName: 'Assoc. Prof. Dr. Mahani binti Abdul Malik',
      hasUploadedProposal: true,
      uploadedProposalFileName: 'Nurul_Ain_Hassan_Proposal_Chapters_1_3.pdf',
      uploadedProposalDate: DateTime(2026, 10, 14, 16, 0),
      isCanonicallyVerified: true,
    ),
  ];

  /// Per-candidate Proposal Defence Session Records (eliminates cross-candidate quorum leakage)
  static final Map<String, ProposalDefenceSessionRecord> _defenceSessionsByCandidate = {
    'CAND-SAZRIN-MOHD': _defenceSession,
    'CAND-NURUL-AINI': ProposalDefenceSessionRecord(
      sessionId: 'PDS-2026-NURUL-01',
      candidateId: 'CAND-NURUL-AINI',
      candidateName: 'Nurul Aini binti Kassim',
      candidateMatric: 'CGS-2026-PROP-02',
      programmeName: 'Doctor of Philosophy (Business Administration) (PhD(BA))',
      researchTitle: 'FINTECH ADOPTION, DIGITAL FINANCIAL LITERACY AND SUSTAINABILITY IN MALAYSIAN RURAL SMES',
      sessionDate: DateTime(2026, 11, 25, 14, 30),
      sessionTime: '02:30 PM - 04:30 PM',
      venue: 'Online via Google Meet',
      meetingUrl: 'https://meet.google.com/oum-fbm-nurul',
      chairpersonAcademicId: 'ACAD-WARDAH-MOHAMAD',
      chairpersonName: 'Prof. Dr. Wardah Mohamad',
      internalAssessorId: 'ACAD-NUSRAH-SAMAT',
      internalAssessorName: 'Dr. Nusrah binti Samat',
      externalAssessorId: 'ACAD-EXT-MOHD-HASSAN',
      externalAssessorName: 'Prof. Dato\' Dr. Mohd Hassan Mohd Osman',
      mainSupervisorName: 'Assoc. Prof. Dr. Roslan bin Samsudin',
      coSupervisorName: 'Dr. Abdul Mutalib bin Mohamed Azim',
      status: DefenceSessionStatus.scheduled,
      isPdVerified: true,
      isPgcEndorsed: true,
      isMjpauEndorsed: true,
      hasOumgcSchedulingAuthority: true,
      isPanelComplete: true,
      invitations: [
        SessionInvitation(
          invitationId: 'INV-NURUL-01',
          recipientName: 'Nurul Aini binti Kassim',
          recipientRole: 'Candidate',
          email: 'nurul.aini_cgs@oum.edu.my',
          sentAt: DateTime(2026, 10, 15),
          status: 'Dispatched / Invited',
          attendanceConfirmed: true,
        ),
        SessionInvitation(
          invitationId: 'INV-NURUL-02',
          recipientName: 'Assoc. Prof. Dr. Roslan bin Samsudin',
          recipientRole: 'Main Supervisor',
          email: 'roslan_samsudin@oum.edu.my',
          sentAt: DateTime(2026, 10, 15),
          status: 'Dispatched / Invited',
          attendanceConfirmed: true,
        ),
        SessionInvitation(
          invitationId: 'INV-NURUL-03',
          recipientName: 'Dr. Abdul Mutalib bin Mohamed Azim',
          recipientRole: 'Co-Supervisor',
          email: 'abdul_mutalib@oum.edu.my',
          sentAt: DateTime(2026, 10, 15),
          status: 'Dispatched / Invited',
          attendanceConfirmed: true,
        ),
        SessionInvitation(
          invitationId: 'INV-NURUL-04',
          recipientName: 'Dr. Nusrah binti Samat',
          recipientRole: 'Internal Assessor',
          email: 'nusrah_samat@oum.edu.my',
          sentAt: DateTime(2026, 10, 15),
          status: 'Pending Assessor Acceptance',
          attendanceConfirmed: false,
        ),
        SessionInvitation(
          invitationId: 'INV-NURUL-05',
          recipientName: 'Prof. Dato\' Dr. Mohd Hassan Mohd Osman',
          recipientRole: 'External Assessor',
          email: 'mohd.hassan@utm.my',
          sentAt: DateTime(2026, 10, 15),
          status: 'Appointment Accepted & Confirmed',
          attendanceConfirmed: true,
        ),
        SessionInvitation(
          invitationId: 'INV-NURUL-06',
          recipientName: 'Prof. Dr. Wardah Mohamad',
          recipientRole: 'Chairperson',
          email: 'wardah_mohamad@oum.edu.my',
          sentAt: DateTime(2026, 10, 15),
          status: 'Appointed & Confirmed',
          attendanceConfirmed: true,
        ),
      ],
    ),
  };

  static String _canonicalCandidateKey(String rawId) {
    final upper = rawId.trim().toUpperCase();
    if (upper == 'CAND-SAZRIN-MOHD' || upper == 'CGS-2026-PROP' || upper.contains('SAZRIN')) {
      return 'CAND-SAZRIN-MOHD';
    }
    if (upper == 'CAND-NURUL-AINI' || upper == 'CGS-2026-PROP-02') {
      return 'CAND-NURUL-AINI';
    }
    return upper;
  }

  static ProposalDefenceSessionRecord _ensureSessionRecordForCandidate(String candidateId) {
    final key = _canonicalCandidateKey(candidateId);
    final existing = _defenceSessionsByCandidate[key];
    if (existing != null) return existing;

    // Build an isolated session record from the candidate's own appointments so Sazrin's quorum never leaks
    final apts = _appointments.where((a) =>
        _canonicalCandidateKey(a.candidateId) == key ||
        a.candidateMatric.toUpperCase() == candidateId.trim().toUpperCase()).toList();
    final sample = apts.isNotEmpty ? apts.first : null;
    final internal = apts.where((a) => a.isInternalAssessor).firstOrNull;
    final external = apts.where((a) => a.isExternalAssessor).firstOrNull;
    final candName = sample?.candidateName ?? 'Postgraduate Candidate ($candidateId)';
    final candMatric = sample?.candidateMatric ?? candidateId;
    final supName = sample?.supervisorName ?? 'Assigned Main Supervisor';

    final created = ProposalDefenceSessionRecord(
      sessionId: 'PDS-${candMatric.replaceAll(RegExp(r'[^A-Za-z0-9]'), '-')}',
      candidateId: sample?.candidateId ?? candidateId,
      candidateName: candName,
      candidateMatric: candMatric,
      programmeName: sample?.programmeName ?? 'Doctor of Philosophy',
      researchTitle: sample?.researchTitle ?? 'Doctoral Proposal Research',
      sessionDate: sample?.sessionDate ?? DateTime(2026, 11, 20, 10, 0),
      sessionTime: sample?.sessionTime.isNotEmpty == true ? sample!.sessionTime : '10:00 AM - 12:00 PM',
      venue: sample?.venue.isNotEmpty == true ? sample!.venue : 'Online via Google Meet',
      meetingUrl: sample?.meetingUrl ?? 'https://meet.google.com/oum-pd-${candMatric.toLowerCase()}',
      chairpersonAcademicId: 'ACAD-SHISHI-KUMAR',
      chairpersonName: 'Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal',
      internalAssessorId: internal?.academicId ?? '',
      internalAssessorName: internal?.assessorName ?? 'Internal Assessor Pending',
      externalAssessorId: external?.academicId ?? '',
      externalAssessorName: external?.assessorName ?? 'External Assessor Pending',
      mainSupervisorName: supName,
      coSupervisorName: 'Co-Supervisor (If Applicable)',
      status: DefenceSessionStatus.scheduled,
      isPdVerified: true,
      isPgcEndorsed: true,
      isMjpauEndorsed: true,
      hasOumgcSchedulingAuthority: true,
      isPanelComplete: internal != null && external != null,
      invitations: [
        SessionInvitation(
          invitationId: 'INV-$candMatric-01',
          recipientName: candName,
          recipientRole: 'Candidate',
          email: '${candMatric.toLowerCase()}@oum.edu.my',
          sentAt: DateTime(2026, 10, 15),
          status: 'Dispatched / Invited',
          attendanceConfirmed: true,
        ),
        SessionInvitation(
          invitationId: 'INV-$candMatric-02',
          recipientName: supName,
          recipientRole: 'Main Supervisor',
          email: 'supervisor@oum.edu.my',
          sentAt: DateTime(2026, 10, 15),
          status: 'Dispatched / Invited',
          attendanceConfirmed: true,
        ),
        if (internal != null)
          SessionInvitation(
            invitationId: 'INV-$candMatric-03',
            recipientName: internal.assessorName,
            recipientRole: 'Internal Assessor',
            email: '${internal.academicId.toLowerCase()}@oum.edu.my',
            sentAt: DateTime(2026, 10, 15),
            status: internal.status.isAcceptedAndActive
                ? 'Appointment Accepted & Confirmed'
                : 'Pending Assessor Acceptance',
            attendanceConfirmed: internal.status.isAcceptedAndActive,
          ),
        if (external != null)
          SessionInvitation(
            invitationId: 'INV-$candMatric-04',
            recipientName: external.assessorName,
            recipientRole: 'External Assessor',
            email: '${external.academicId.toLowerCase()}@oum.edu.my',
            sentAt: DateTime(2026, 10, 15),
            status: external.status.isAcceptedAndActive
                ? 'Appointment Accepted & Confirmed'
                : 'Pending Assessor Acceptance',
            attendanceConfirmed: external.status.isAcceptedAndActive,
          ),
        SessionInvitation(
          invitationId: 'INV-$candMatric-05',
          recipientName: 'Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal',
          recipientRole: 'Chairperson',
          email: 'shishi@oum.edu.my',
          sentAt: DateTime(2026, 10, 15),
          status: 'Appointed & Confirmed',
          attendanceConfirmed: true,
        ),
      ],
    );
    _defenceSessionsByCandidate[key] = created;
    return created;
  }

  /// Proposal Defence Session Record (Primary fixture for Sazrin)
  static final ProposalDefenceSessionRecord _defenceSession = ProposalDefenceSessionRecord(
    sessionId: 'PDS-2026-SAZRIN-01',
    candidateId: 'CAND-SAZRIN-MOHD',
    candidateName: 'Sazrin bin Mohd',
    candidateMatric: 'CGS-2026-PROP',
    programmeName: 'Doctor of Business Administration (DBA)',
    researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
    sessionDate: DateTime(2026, 11, 4, 10, 0),
    sessionTime: '10:00 AM - 12:00 PM',
    venue: 'Online via Google Meet',
    meetingUrl: 'https://meet.google.com/oum-dba-sazrin',
    chairpersonAcademicId: 'ACAD-SHISHI-KUMAR',
    chairpersonName: 'Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal',
    internalAssessorId: 'ACAD-NUSRAH-SAMAT',
    internalAssessorName: 'Dr. Nusrah binti Samat',
    externalAssessorId: 'ACAD-EXT-ZABEDA',
    externalAssessorName: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
    mainSupervisorName: 'Prof. Dr. Ahmad Zaidi',
    coSupervisorName: 'Assoc. Prof. Dr. Noraini Ahmad',
    status: DefenceSessionStatus.blockedPendingGovernance,
    isPdVerified: true,
    isPgcEndorsed: false,
    isMjpauEndorsed: false,
    hasOumgcSchedulingAuthority: false,
    isPanelComplete: false,
    invitations: [
      SessionInvitation(
        invitationId: 'INV-01',
        recipientName: 'Sazrin bin Mohd',
        recipientRole: 'Candidate',
        email: 'sazrin_cgs@oum.edu.my',
        sentAt: DateTime(2026, 10, 10),
        status: 'Dispatched / Invited',
        attendanceConfirmed: true,
      ),
      SessionInvitation(
        invitationId: 'INV-02',
        recipientName: 'Prof. Dr. Ahmad Zaidi',
        recipientRole: 'Main Supervisor',
        email: 'ahmad_zaidi@oum.edu.my',
        sentAt: DateTime(2026, 10, 10),
        status: 'Dispatched / Invited',
        attendanceConfirmed: true,
      ),
      SessionInvitation(
        invitationId: 'INV-03',
        recipientName: 'Assoc. Prof. Dr. Noraini Ahmad',
        recipientRole: 'Co-Supervisor',
        email: 'noraini.ahmad@oum.edu.my',
        sentAt: DateTime(2026, 10, 10),
        status: 'Dispatched / Invited',
        attendanceConfirmed: true,
      ),
      SessionInvitation(
        invitationId: 'INV-04',
        recipientName: 'Dr. Nusrah binti Samat',
        recipientRole: 'Internal Assessor',
        email: 'nusrah_samat@oum.edu.my',
        sentAt: DateTime(2026, 10, 10),
        status: 'Pending Assessor Acceptance',
        attendanceConfirmed: false,
      ),
      SessionInvitation(
        invitationId: 'INV-05',
        recipientName: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        recipientRole: 'External Assessor',
        email: 'zabeda@iium.edu.my',
        sentAt: DateTime(2026, 10, 10),
        status: 'Pending Assessor Acceptance',
        attendanceConfirmed: false,
      ),
      SessionInvitation(
        invitationId: 'INV-06',
        recipientName: 'Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal',
        recipientRole: 'Chairperson',
        email: 'shishi@oum.edu.my',
        sentAt: DateTime(2026, 10, 10),
        status: 'Appointed & Confirmed',
        attendanceConfirmed: true,
      ),
    ],
  );

  /// Canonical Reschedule Requests Store
  static final List<DefenceRescheduleRequest> _rescheduleRequests = [];

  /// Saved Annotation Layers Store
  static final List<AssessorAnnotation> _annotations = [
    AssessorAnnotation(
      id: 'ANN-001',
      documentId: 'OUM-DBA-2026-PROP',
      pageNumber: 5,
      type: AnnotationType.highlight,
      content: 'Solid justification of public sector performance measures.',
      selectedText: 'public service motivation mediating job performance',
      authorName: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
      authorId: 'ACAD-EXT-ZABEDA',
      createdAt: DateTime(2026, 10, 11, 10, 15),
      colorHex: '#FDE047',
    ),
    AssessorAnnotation(
      id: 'ANN-002',
      documentId: 'OUM-DBA-2026-PROP',
      pageNumber: 22,
      type: AnnotationType.stickyComment,
      content: 'Consider incorporating Perry & Wise (1990) public service motivation constructs.',
      selectedText: 'theoretical framework operationalization',
      authorName: 'Dr. Nusrah binti Samat',
      authorId: 'ACAD-NUSRAH-SAMAT',
      createdAt: DateTime(2026, 10, 11, 11, 30),
      colorHex: '#38BDF8',
    ),
  ];

  static final List<AssessorReviewPackage> _savedReviewPackages = [];

  // ===========================================================================
  // QUERY METHODS (Exact boundary enforcement)
  // ===========================================================================

  /// Normalizes academic identifiers to match canonical records.
  static bool matchesAcademicId(String queryId, String targetId) {
    final q = queryId.trim().toUpperCase().replaceAll('_', '-');
    final t = targetId.trim().toUpperCase().replaceAll('_', '-');
    if (q == t) return true;
    if ((q.contains('HAMZAH')) && (t.contains('HAMZAH'))) return true;
    if ((q.contains('ZAIDI')) && (t.contains('ZAIDI'))) return true;
    if ((q.contains('KENNETH')) && (t.contains('KENNETH'))) return true;
    if ((q.contains('MUTALIB')) && (t.contains('MUTALIB'))) return true;
    if ((q.contains('ZABEDA')) && (t.contains('ZABEDA'))) return true;
    if ((q.contains('NORAINI')) && (t.contains('NORAINI'))) return true;
    if ((q.contains('DAVID')) && (t.contains('DAVID'))) return true;
    if ((q.contains('FARIDAH')) && (t.contains('FARIDAH'))) return true;
    if ((q.contains('NUSRAH')) && (t.contains('NUSRAH'))) return true;
    if ((q.contains('HARVINDER')) && (t.contains('HARVINDER'))) return true;
    return false;
  }

  static void _restorePersistedAcceptance(AssessorAppointment apt) {
    try {
      final isReleased = SharedStorageService.getString('assessor_mjpau_released_${apt.appointmentId}');
      if (isReleased == 'true' && apt.status == AssessorAppointmentStatus.nominatedPendingApproval) {
        apt.status = AssessorAppointmentStatus.offered;
        apt.isCanonicallyVerified = true;
        apt.appointedDate ??= DateTime.now();
        apt.appointmentLetterPublishedAt ??= DateTime.now();
        apt.sessionDate ??= DateTime(2026, 11, 4, 10, 0);
        if (apt.sessionTime.isEmpty) apt.sessionTime = '10:00 AM - 12:00 PM';
        if (apt.venue.isEmpty) apt.venue = 'Online via Google Meet';
        apt.meetingUrl ??= 'https://meet.google.com/oum-dba-sazrin';
        apt.paymentEligibilityStatus = apt.isInternalAssessor
            ? 'Ineligible (Internal Assessor)'
            : 'Pending Session & Report';
      }
    } catch (_) {}

    if (apt.isNomination) return;
    if ((apt.candidateMatric == 'CGS-2026-PROP' || apt.candidateName.contains('Sazrin')) &&
        ApplicationStorageService.isSazrinSimulationReset()) {
      return;
    }
    try {
      final isAccepted = SharedStorageService.getString('assessor_accepted_${apt.appointmentId}');
      if (isAccepted == 'true') {
        final dStr = SharedStorageService.getString('assessor_accepted_date_${apt.appointmentId}');
        final audit = SharedStorageService.getString('assessor_accepted_audit_${apt.appointmentId}');
        apt.status = AssessorAppointmentStatus.acceptedAndActive;
        if (dStr != null) {
          apt.acceptedDate = DateTime.tryParse(dStr) ?? DateTime.now();
        } else {
          apt.acceptedDate = DateTime.now();
        }
        apt.acceptedAuditText = audit ?? 'Accepted via ORBIT Academic Portal';
        if (!apt.isInternalAssessor) {
          apt.paymentEligibilityStatus = 'Pending Session & Report';
        }
      }
    } catch (_) {}
  }

  /// Traces active Assessor appointments for an academic (Internal or External).
  /// Strictly checks:
  /// - academicId
  /// - role is Assessor (excludes Examiners!)
  /// - status == offered or acceptedAndActive (excludes nominatedPendingApproval prior to MJPAU release & superseded!)
  static List<AssessorAppointment> getActiveAssessorAppointmentsForAcademic(String academicId) {
    final matched = _appointments.where((apt) {
      _restorePersistedAcceptance(apt);
      if (!matchesAcademicId(academicId, apt.academicId)) return false;
      if (apt.isExaminer) return false;
      if (apt.status == AssessorAppointmentStatus.nominatedPendingApproval ||
          apt.status == AssessorAppointmentStatus.declined ||
          apt.status == AssessorAppointmentStatus.cancelled ||
          apt.status == AssessorAppointmentStatus.supersededExpertiseMismatch) {
        return false;
      }
      return true;
    }).toList();
    return matched;
  }

  /// Traces historical / superseded appointments for an academic (for auditability).
  static List<AssessorAppointment> getHistoricalAppointmentsForAcademic(String academicId) {
    return _appointments.where((apt) {
      if (!matchesAcademicId(academicId, apt.academicId)) return false;
      return apt.status == AssessorAppointmentStatus.supersededExpertiseMismatch;
    }).toList();
  }

  /// Traces unique active Assessor candidates for an academic.
  /// Prevents counting the same candidate twice even if multiple workflow records exist.
  static List<AssessorAppointment> getActiveAssessorCandidatesForAcademic(String academicId) {
    final all = getActiveAssessorAppointmentsForAcademic(academicId);
    final seenCandidateIds = <String>{};
    final unique = <AssessorAppointment>[];
    for (final apt in all) {
      if (seenCandidateIds.add(apt.candidateId)) {
        unique.add(apt);
      }
    }
    return unique;
  }

  /// Authoritative count for sidebar badge and roster parity.
  static int getActiveAssessorCandidateCount(String academicId) {
    return getActiveAssessorCandidatesForAcademic(academicId).length;
  }

  /// Returns the entire panel for a candidate (active and historical)
  static List<AssessorAppointment> getPanelForCandidate(String candidateId) {
    return _appointments.where((a) {
      _restorePersistedAcceptance(a);
      return a.candidateId == candidateId;
    }).toList();
  }

  /// Returns exactly the ACTIVE panel for candidate (offered or acceptedAndActive)
  static List<AssessorAppointment> getActivePanelForCandidate(String candidateId) {
    return _appointments.where((a) {
      _restorePersistedAcceptance(a);
      if (a.candidateId != candidateId && a.candidateMatric != candidateId) return false;
      if (a.status == AssessorAppointmentStatus.supersededExpertiseMismatch ||
          a.status == AssessorAppointmentStatus.declined ||
          a.status == AssessorAppointmentStatus.cancelled ||
          a.status == AssessorAppointmentStatus.nominatedPendingApproval ||
          a.pendingAdministrativeConfirmation) {
        return false;
      }
      return true;
    }).toList();
  }

  /// Returns historical / superseded records
  static List<AssessorAppointment> getHistoricalPanelForCandidate(String candidateId) {
    return _appointments.where((a) {
      return a.candidateId == candidateId &&
          a.status == AssessorAppointmentStatus.supersededExpertiseMismatch;
    }).toList();
  }

  /// Returns appointment by ID
  static AssessorAppointment? getAppointmentById(String appointmentId) {
    try {
      final apt = _appointments.firstWhere((a) => a.appointmentId == appointmentId);
      _restorePersistedAcceptance(apt);
      return apt;
    } catch (_) {
      return null;
    }
  }

  // ===========================================================================
  // OFFER, GOVERNANCE & ACCEPTANCE WORKFLOW
  // ===========================================================================

  /// Invariant: Appointment scheduling must be allowed after Programme Director verification,
  /// PGC endorsement, MJPAU endorsement, complete assessor panel, and OUMGC scheduling authority.
  /// Scheduling does NOT depend on assessor acceptance.
  static bool isScheduleBlockedUntilGovernanceAndPanelReady(String candidateId) {
    final session = _ensureSessionRecordForCandidate(candidateId);
    final activePanel = getActivePanelForCandidate(candidateId);
    final hasInternal = activePanel.any((a) => a.isInternalAssessor);
    final hasExternal = activePanel.any((a) => a.isExternalAssessor);
    final isPanelComplete = hasInternal && hasExternal;

    final isPdVerified = session.isPdVerified;
    final isPgcEndorsed = session.isPgcEndorsed;
    final isMjpauEndorsed = session.isMjpauEndorsed;
    final hasAuthority = session.hasOumgcSchedulingAuthority;

    return !(isPdVerified && isPgcEndorsed && isMjpauEndorsed && hasAuthority && isPanelComplete);
  }

  static bool isScheduleBlocked(String candidateId) =>
      isScheduleBlockedUntilGovernanceAndPanelReady(candidateId);

  /// Assessor acceptance controls access to proposal assessment, annotations, autosave,
  /// rubric completion, and report submission. It does NOT block session scheduling.
  static bool canAssessorAccessAssessment(String appointmentId) {
    final apt = getAppointmentById(appointmentId);
    if (apt == null) return false;
    return apt.status == AssessorAppointmentStatus.acceptedAndActive;
  }

  /// Releases pending assessor appointments for a candidate ONLY after MJPAU approval and OUMGC execution.
  /// Unlocks Assessor Workspace visibility for the assigned Internal & External Assessors and dispatches notifications.
  static List<AssessorAppointment> releaseAppointmentsForCandidate(
    String candidateId, {
    DateTime? sessionDate,
    String? sessionTime,
    String? meetingUrl,
    String actor = 'OUMGC Secretariat',
  }) {
    final candKey = _canonicalCandidateKey(candidateId);
    final matching = _appointments.where((a) {
      return (_canonicalCandidateKey(a.candidateId) == candKey ||
              a.candidateMatric.toUpperCase() == candidateId.trim().toUpperCase()) &&
          a.status != AssessorAppointmentStatus.supersededExpertiseMismatch &&
          a.status != AssessorAppointmentStatus.cancelled &&
          a.status != AssessorAppointmentStatus.declined;
    }).toList();

    final effectiveDate = sessionDate ?? DateTime(2026, 11, 4, 10, 0);
    final effectiveTime = (sessionTime != null && sessionTime.isNotEmpty)
        ? sessionTime
        : '10:00 AM - 12:00 PM';
    final effectiveMeet = (meetingUrl != null && meetingUrl.isNotEmpty)
        ? meetingUrl
        : (candKey == 'CAND-SAZRIN-MOHD'
            ? 'https://meet.google.com/oum-dba-sazrin'
            : 'https://meet.google.com/oum-pd-${candidateId.toLowerCase()}');
    final now = DateTime.now();

    for (final apt in matching) {
      if (apt.status == AssessorAppointmentStatus.nominatedPendingApproval) {
        apt.status = AssessorAppointmentStatus.offered;
      }
      apt.isCanonicallyVerified = true;
      apt.appointedDate ??= now;
      apt.appointmentLetterPublishedAt ??= now;
      apt.reportDueAt ??= now.add(const Duration(days: 30));
      apt.acceptanceDeadline ??= now.add(const Duration(days: 14));
      apt.sessionDate ??= effectiveDate;
      if (apt.sessionTime.isEmpty) apt.sessionTime = effectiveTime;
      if (apt.venue.isEmpty) apt.venue = 'Online via Google Meet';
      apt.meetingUrl ??= effectiveMeet;
      if (apt.isInternalAssessor) {
        apt.paymentEligibilityStatus = 'Ineligible (Internal Assessor)';
      } else {
        apt.honorariumAmount = 300.0;
        if (!apt.status.isAcceptedAndActive) {
          apt.paymentEligibilityStatus = 'Pending Session & Report';
        }
      }

      try {
        SharedStorageService.setString('assessor_mjpau_released_${apt.appointmentId}', 'true');
      } catch (_) {}

      final personaId = apt.academicId.contains('NUSRAH')
          ? 'pd_nusrah'
          : (apt.academicId.contains('ZABEDA')
              ? 'assessor_zabeda'
              : (apt.academicId.contains('MUTALIB') ? 'assessor_mutalib' : apt.academicId));
      OrbitNotificationService.instance.addNotification(
        OrbitNotificationItem(
          id: 'NOTIF-APT-REL-${apt.appointmentId}-${now.microsecondsSinceEpoch}',
          personaId: personaId,
          title: 'Official Assessor Appointment Released — ${apt.candidateName}',
          message:
              '$actor has issued your official ${apt.role} appointment for ${apt.candidateName} (${apt.candidateMatric}) following MJPAU approval. Please review and accept in Assessor Workspace.',
          timestamp: now,
          destinationRoute: 'assessor_workspace',
          targetEntityId: apt.candidateMatric,
          requiredRole: 'assessor',
        ),
      );
    }

    final session = _ensureSessionRecordForCandidate(candidateId);
    session.isPdVerified = true;
    session.isPgcEndorsed = true;
    session.isMjpauEndorsed = true;
    session.hasOumgcSchedulingAuthority = true;
    session.isPanelComplete = true;
    if (session.status == DefenceSessionStatus.blockedPendingGovernance) {
      session.status = DefenceSessionStatus.scheduled;
    }

    return matching;
  }

  static void acceptAppointment(String appointmentId, {String? actorName, String? actorId}) {
    final apt = getAppointmentById(appointmentId);
    if (apt == null || apt.isNomination) return;
    apt.acceptAppointment(
      actorName: actorName ?? apt.assessorName,
      actorId: actorId ?? apt.academicId,
    );
    apt.isCanonicallyVerified = true;

    try {
      SharedStorageService.setString('assessor_accepted_$appointmentId', 'true');
      SharedStorageService.setString('assessor_accepted_status_$appointmentId', 'acceptedAndActive');
      SharedStorageService.setString('assessor_accepted_appointment_id_$appointmentId', appointmentId);
      SharedStorageService.setString('assessor_accepted_assessor_id_$appointmentId', actorId ?? apt.academicId);
      if (apt.acceptedDate != null) {
        SharedStorageService.setString('assessor_accepted_date_$appointmentId', apt.acceptedDate!.toIso8601String());
      }
      if (apt.acceptedAuditText != null) {
        SharedStorageService.setString('assessor_accepted_audit_$appointmentId', apt.acceptedAuditText!);
      }
    } catch (_) {}

    // Update invitation status on this specific candidate's session
    final targetSession = _ensureSessionRecordForCandidate(apt.candidateId);
    if (targetSession.invitations.isNotEmpty) {
      final inv = targetSession.invitations.firstWhere(
        (i) => i.recipientName.contains(apt.assessorName) || i.recipientRole == apt.role,
        orElse: () => targetSession.invitations.first,
      );
      inv.status = 'Appointment Accepted & Confirmed';
      inv.attendanceConfirmed = true;
    }
  }

  static void declineAppointment(String appointmentId, {String reason = 'Schedule conflict'}) {
    final apt = getAppointmentById(appointmentId);
    if (apt == null) return;
    apt.declineAppointment(reason: reason);

    try {
      SharedStorageService.remove('assessor_accepted_$appointmentId');
      SharedStorageService.remove('assessor_accepted_date_$appointmentId');
      SharedStorageService.remove('assessor_accepted_audit_$appointmentId');
    } catch (_) {}

    final targetSession = _ensureSessionRecordForCandidate(apt.candidateId);
    if (targetSession.invitations.isNotEmpty) {
      final inv = targetSession.invitations.firstWhere(
        (i) => i.recipientName.contains(apt.assessorName) || i.recipientRole == apt.role,
        orElse: () => targetSession.invitations.first,
      );
      inv.status = 'Declined';
      inv.attendanceConfirmed = false;
    }
  }

  /// Resets an assessor appointment offer state for acceptance testing and simulation
  static void resetAssessorAcceptance(String appointmentId) {
    try {
      final apt = _appointments.firstWhere((a) => a.appointmentId == appointmentId);
      apt.status = AssessorAppointmentStatus.offered;
      apt.acceptedDate = null;
      apt.acceptedAuditText = null;
    } catch (_) {}

    try {
      SharedStorageService.remove('assessor_accepted_$appointmentId');
      SharedStorageService.remove('assessor_accepted_status_$appointmentId');
      SharedStorageService.remove('assessor_accepted_appointment_id_$appointmentId');
      SharedStorageService.remove('assessor_accepted_assessor_id_$appointmentId');
      SharedStorageService.remove('assessor_accepted_date_$appointmentId');
      SharedStorageService.remove('assessor_accepted_audit_$appointmentId');
    } catch (_) {}
  }

  // ===========================================================================
  // PROPOSAL DEFENCE SESSION & INVITATIONS
  // ===========================================================================

  static ProposalDefenceSessionRecord getProposalDefenceSession(String candidateId) {
    final session = _ensureSessionRecordForCandidate(candidateId);
    if (isScheduleBlockedUntilGovernanceAndPanelReady(candidateId)) {
      session.status = DefenceSessionStatus.blockedPendingGovernance;
    } else if (session.status == DefenceSessionStatus.blockedPendingGovernance) {
      session.status = DefenceSessionStatus.scheduled;
    }
    return session;
  }

  /// Whether an authoritative, fully scheduled defence session exists for the candidate.
  static bool hasScheduledDefenceSession({String candidateId = 'CGS-2026-PROP'}) {
    final session = getProposalDefenceSession(candidateId);
    return session.status == DefenceSessionStatus.scheduled &&
        !isScheduleBlockedUntilGovernanceAndPanelReady(candidateId) &&
        session.sessionTime.trim().isNotEmpty &&
        session.venue.trim().isNotEmpty;
  }

  /// Dispatches a Proposal Defence hearing notification ONLY if:
  /// - a defence session record actually exists;
  /// - date and time are valid;
  /// - meeting details are confirmed;
  /// - the case has been scheduled.
  static bool dispatchHearingScheduledNotification({
    required String candidateId,
    required String candidateName,
    required String targetAppId,
  }) {
    if (!hasScheduledDefenceSession(candidateId: candidateId)) {
      // Reject hearing notification when no valid defence session exists
      return false;
    }
    final session = getProposalDefenceSession(candidateId);
    OrbitNotificationService.instance.addNotification(
      OrbitNotificationItem(
        id: 'NOTIF-HEARING-$candidateId-${DateTime.now().millisecondsSinceEpoch}',
        personaId: 'ACAD-AHMAD-ZAIDI',
        title: 'Proposal Defence Hearing Scheduled — $candidateName',
        message: 'Proposal Defence hearing for $candidateName ($candidateId) has been confirmed for ${session.sessionDate} at ${session.sessionTime}.',
        timestamp: DateTime.now(),
        destinationRoute: 'academic_home',
        targetEntityId: targetAppId,
        requiredRole: 'supervisor',
      ),
    );
    return true;
  }

  static void conductProposalDefenceSession(String sessionId) {
    final target = _defenceSessionsByCandidate.values
        .where((s) => s.sessionId == sessionId)
        .firstOrNull;
    if (target == null) return;
    target.status = DefenceSessionStatus.conducted;
    target.conductedAt = DateTime.now();
    target.consolidatedOutcome =
        'Minor Corrections (Approved with 3 Months Correction Period)';
    target.chairpersonReportPgr11_2 =
        'The Proposal Defence hearing was successfully conducted. Both Internal and External Assessors confirmed readiness of candidate ${target.candidateName} to advance to doctoral fieldwork following incorporation of minor methodology recommendations.';

    if (target.candidateMatric == 'CGS-2026-PROP' || target.candidateId == 'CAND-SAZRIN-MOHD') {
      ProposalDefenceReportRepository.instance.advanceSazrinSimulation(SazrinSimulationStage.pgr11_2Submitted);
    }

    // Check payment readiness for active external assessors
    for (final apt in _appointments.where((a) => _canonicalCandidateKey(a.candidateId) == _canonicalCandidateKey(target.candidateId))) {
      if (apt.isExternalAssessor &&
          apt.status != AssessorAppointmentStatus.supersededExpertiseMismatch &&
          apt.isPgr11ReportSubmitted) {
        apt.paymentEligibilityStatus = 'Claim Ready / Eligible';
      }
    }
  }

  /// Generates the canonical appointment letter for an assessor appointment
  static GeneratedLetter? generateAppointmentLetter({required String appointmentId}) {
    final apt = getAppointmentById(appointmentId);
    if (apt == null) return null;
    final tpl = AdminTemplateRepository.getActiveTemplate(
      roleType: apt.role,
      documentType: 'Appointment Letter',
      programmeFaculty: apt.programmeName,
    );
    final session = getProposalDefenceSession(apt.candidateId);
    if (tpl == null) {
      return AdminTemplateRepository.createPrototypeDemonstrationSample(
        candidateName: apt.candidateName,
        candidateId: apt.candidateMatric,
        candidateProgramme: apt.programmeName,
        candidateFaculty: apt.candidateFacultyName,
        assessorName: apt.assessorName,
        assessorRole: apt.role,
        referenceNumber: apt.referenceNumber,
        appointmentDate: apt.appointedDate ?? DateTime.now(),
        acceptanceStatus: apt.status.displayName,
        isAccepted: apt.status.isAcceptedAndActive,
      );
    }
    return tpl.generateLetter(
      candidateName: apt.candidateName,
      candidateId: apt.candidateMatric,
      candidateProgramme: apt.programmeName,
      candidateFaculty: apt.candidateFacultyName,
      assessorName: apt.assessorName,
      assessorRole: apt.role,
      referenceNumber: apt.referenceNumber,
      appointmentDate: apt.appointedDate ?? DateTime.now(),
      acceptanceStatus: apt.status.displayName,
      isAccepted: apt.status.isAcceptedAndActive,
      sessionDate: apt.sessionDate ?? session.sessionDate,
      sessionTime: apt.sessionTime,
      venue: apt.venue,
      meetingUrl: session.meetingUrl,
      publicationDate: apt.appointmentLetterPublishedAt,
      reportDueAt: apt.reportDueAt,
      researchTitle: apt.researchTitle,
      letterVersion: apt.letterVersion,
    );
  }

  // ===========================================================================
  // REPORTING & RUBRIC WORKFLOW
  // ===========================================================================

  static void submitPgr11Report({
    required String appointmentId,
    required double totalScore,
    required String outcomeVerdict,
    required String comments,
  }) {
    final apt = getAppointmentById(appointmentId);
    if (apt == null) return;
    if (apt.status == AssessorAppointmentStatus.supersededExpertiseMismatch) {
      throw StateError('Cannot submit report for superseded appointment.');
    }
    if (apt.status != AssessorAppointmentStatus.acceptedAndActive) {
      throw StateError('Cannot submit report before appointment is accepted.');
    }

    apt.isPgr11ReportSubmitted = true;
    apt.pgr11Score = totalScore;
    apt.pgr11Verdict = outcomeVerdict;
    apt.pgr11SubmittedAt = DateTime.now();

    if (apt.candidateMatric == 'CGS-2026-PROP' || apt.candidateId == 'CAND-SAZRIN-MOHD') {
      ProposalDefenceReportRepository.instance.advanceSazrinSimulation(SazrinSimulationStage.pgr11_1Submitted);
    }

    // Check payment readiness
    final session = getProposalDefenceSession(apt.candidateId);
    if (apt.isExternalAssessor && session.isConducted) {
      apt.paymentEligibilityStatus = 'Claim Ready / Eligible';
    }
  }

  // ===========================================================================
  // PAYMENT RULE VALIDATION
  // ===========================================================================

  /// Payment rule:
  /// - External PD Assessor: RM300
  /// - Internal Assessor: RM0
  /// - Payment readiness only after required assessor report AND Proposal Defence session are completed
  /// - Claim-driven and subject to OUMGC processing
  /// - Superseded appointment receives no payment
  static bool isExternalAssessorEligibleForPayment(String appointmentId) {
    final apt = getAppointmentById(appointmentId);
    if (apt == null) return false;
    if (apt.status == AssessorAppointmentStatus.supersededExpertiseMismatch) return false;
    if (!apt.isExternalAssessor) return false;
    if (!apt.isPgr11ReportSubmitted) return false;
    return getProposalDefenceSession(apt.candidateId).isConducted;
  }

  static bool isAssessorEligibleForPayment(String appointmentId) =>
      isExternalAssessorEligibleForPayment(appointmentId);

  /// Clears all assessor acceptance/release state and uploaded state for a specific candidate.
  /// For seeded Sazrin records, resets them back to `nominatedPendingApproval` (pre-MJPAU) rather than deleting
  /// them permanently, so downstream post-MJPAU release works cleanly if Sazrin re-completes governance.
  static void clearAppointmentsForCandidate(String candidateId) {
    final matching = _appointments.where((a) =>
        a.candidateId == candidateId ||
        a.candidateMatric == candidateId ||
        (candidateId == 'CGS-2026-PROP' && a.candidateName.contains('Sazrin'))).toList();
    for (final apt in matching) {
      final id = apt.appointmentId;
      SharedStorageService.remove('assessor_accepted_$id');
      SharedStorageService.remove('assessor_accepted_status_$id');
      SharedStorageService.remove('assessor_accepted_appointment_id_$id');
      SharedStorageService.remove('assessor_accepted_assessor_id_$id');
      SharedStorageService.remove('assessor_accepted_date_$id');
      SharedStorageService.remove('assessor_accepted_audit_$id');
      SharedStorageService.remove('assessor_mjpau_released_$id');
    }

    if (candidateId == 'CGS-2026-PROP' || candidateId == 'CAND-SAZRIN-MOHD') {
      const knownIds = [
        'APT-ASSESSOR-ZABEDA-SAZRIN',
        'APT-ASSESSOR-NUSRAH-SAZRIN',
        'APT-ASSESSOR-KENNETH-SAZRIN',
        'APT-ASSESSOR-MUTALIB-SAZRIN',
        'APT-ASSESSOR-HAMZAH-SAZRIN',
      ];
      for (final id in knownIds) {
        SharedStorageService.remove('assessor_accepted_$id');
        SharedStorageService.remove('assessor_accepted_status_$id');
        SharedStorageService.remove('assessor_accepted_appointment_id_$id');
        SharedStorageService.remove('assessor_accepted_assessor_id_$id');
        SharedStorageService.remove('assessor_accepted_date_$id');
        SharedStorageService.remove('assessor_accepted_audit_$id');
        SharedStorageService.remove('assessor_mjpau_released_$id');
      }
      resetSimulationState();
      return;
    }

    _appointments.removeWhere((a) =>
        a.candidateId == candidateId ||
        a.candidateMatric == candidateId);
    _isProposalUploaded = false;
    _uploadedProposalFileName = null;
    _uploadedProposalDate = null;
    _annotations.clear();
    _savedReviewPackages.clear();
  }

  /// Resets state back to initial simulation values for test purity
  static void resetSimulationState() {
    _isProposalUploaded = false;
    _uploadedProposalFileName = null;
    _uploadedProposalDate = null;

    for (final apt in _appointments) {
      SharedStorageService.remove('assessor_mjpau_released_${apt.appointmentId}');
      if (apt.appointmentId == 'APT-ASSESSOR-HAMZAH-SAZRIN') {
        apt.status = AssessorAppointmentStatus.supersededExpertiseMismatch;
        apt.paymentEligibilityStatus = 'Ineligible — Superseded';
        apt.isPgr11ReportSubmitted = false;
        apt.pgr11Score = null;
        apt.pgr11Verdict = null;
        apt.pgr11SubmittedAt = null;
        apt.letterVersion = 1;
        apt.replacementWorkflowStatus = 'None';
      } else if (apt.appointmentId == 'APT-ASSESSOR-NUSRAH-SAZRIN' ||
          apt.appointmentId == 'APT-ASSESSOR-ZABEDA-SAZRIN' ||
          apt.appointmentId == 'APT-ASSESSOR-KENNETH-SAZRIN' ||
          apt.appointmentId == 'APT-ASSESSOR-MUTALIB-SAZRIN') {
        apt.status = AssessorAppointmentStatus.nominatedPendingApproval;
        apt.sessionDate = null;
        apt.sessionTime = '';
        apt.venue = '';
        apt.meetingUrl = null;
        apt.appointmentLetterPublishedAt = null;
        apt.reportDueAt = null;
        apt.appointedDate = null;
        apt.acceptanceDeadline = null;
        apt.honorariumAmount = 0.0;
        apt.paymentEligibilityStatus = 'Pending PGC/MJPAU Approval';
        apt.isCanonicallyVerified = false;
        apt.letterVersion = 1;
        apt.replacementWorkflowStatus = 'None';
        apt.acceptedDate = null;
        apt.acceptedAuditText = null;
        apt.isPgr11ReportSubmitted = false;
        apt.pgr11Score = null;
        apt.pgr11Verdict = null;
        apt.pgr11SubmittedAt = null;
      }
    }

    _defenceSession.sessionDate = DateTime(2026, 11, 4, 10, 0);
    _defenceSession.sessionTime = '10:00 AM - 12:00 PM';
    _defenceSession.venue = 'Online via Google Meet';
    _defenceSession.status = DefenceSessionStatus.blockedPendingGovernance;
    _defenceSession.isPdVerified = true;
    _defenceSession.isPgcEndorsed = false;
    _defenceSession.isMjpauEndorsed = false;
    _defenceSession.hasOumgcSchedulingAuthority = false;
    _defenceSession.isPanelComplete = false;
    _defenceSession.conductedAt = null;
    _defenceSession.consolidatedOutcome = null;
    _defenceSession.chairpersonReportPgr11_2 = null;
    for (final inv in _defenceSession.invitations) {
      if (inv.recipientRole.contains('Assessor')) {
        inv.status = 'Pending Assessor Acceptance';
        inv.attendanceConfirmed = false;
      }
    }
    _rescheduleRequests.clear();
    ProposalDefenceReportRepository.instance.resetToInitialState();
  }

  // ===========================================================================
  // RESCHEDULE WORKFLOW
  // ===========================================================================

  static DefenceRescheduleRequest? getLatestRescheduleRequest(String appointmentId) {
    final matches = _rescheduleRequests.where((r) => r.appointmentId == appointmentId).toList();
    if (matches.isEmpty) return null;
    return matches.last;
  }

  static DefenceRescheduleRequest submitRescheduleRequest({
    required String appointmentId,
    required String candidateId,
    required String requestedByAcademicId,
    required String requestedByAcademicName,
    required String reason,
    required List<ProposedRescheduleOption> proposedOptions,
    String? assessorNote,
  }) {
    if (proposedOptions.isEmpty || proposedOptions.length > 3) {
      throw ArgumentError('Reschedule request must specify between 1 and 3 proposed options.');
    }

    final req = DefenceRescheduleRequest(
      requestId: 'RESCHED-${DateTime.now().millisecondsSinceEpoch}',
      appointmentId: appointmentId,
      candidateId: candidateId,
      requestedByAcademicId: requestedByAcademicId,
      requestedByAcademicName: requestedByAcademicName,
      reason: reason,
      proposedOptions: proposedOptions,
      assessorNote: assessorNote,
      submittedAt: DateTime.now(),
      status: RescheduleStatus.submitted,
    );
    _rescheduleRequests.add(req);
    return req;
  }

  /// OUMGC administrative confirmation
  static void confirmRescheduleOption({
    required String requestId,
    required int optionIndex,
    required String adminNote,
    bool republishLetter = false,
  }) {
    final req = _rescheduleRequests.firstWhere((r) => r.requestId == requestId);
    if (optionIndex < 0 || optionIndex >= req.proposedOptions.length) {
      throw ArgumentError('Invalid option index');
    }
    final chosen = req.proposedOptions[optionIndex];
    req.confirmSchedule(
      optionIndex: optionIndex,
      confirmedDate: chosen.proposedDate,
      adminNote: adminNote,
    );

    // Update appointment official date only upon formal confirmation
    final apt = _appointments.firstWhere((a) => a.appointmentId == req.appointmentId);
    if (apt.sessionDate != null) {
      apt.previousSessionDates.add(apt.sessionDate!);
    }
    apt.sessionDate = chosen.proposedDate;
    apt.sessionTime = chosen.timeSlot;
    apt.letterVersion += 1; // Revised appointment letter version
    final session = _ensureSessionRecordForCandidate(apt.candidateId);
    session.sessionDate = chosen.proposedDate;
    session.sessionTime = chosen.timeSlot;

    // Rescheduling does NOT recalculate reportDueAt unless explicitly republished
    if (republishLetter) {
      apt.appointmentLetterPublishedAt = DateTime.now();
      apt.reportDueAt = apt.appointmentLetterPublishedAt!.add(const Duration(days: 30));
    }
  }

  // ===========================================================================
  // ANNOTATION LAYER (Scoped per Assessor ID + Application ID + Version)
  // ===========================================================================

  static String buildAnnotationScopeKey({
    required String assessorId,
    required String applicationId,
    String documentVersion = 'v1.0',
  }) {
    return '${assessorId.trim().toUpperCase()}::${applicationId.trim().toUpperCase()}::${documentVersion.trim().toLowerCase()}';
  }

  static final Map<String, List<AssessorAnnotation>> _scopedAnnotations = {};

  /// Retrieves annotations strictly scoped by assessor ID + application ID + document version.
  /// Prevents one assessor's annotations from appearing under another assessor.
  static List<AssessorAnnotation> getScopedAnnotations({
    required String assessorId,
    required String applicationId,
    String documentVersion = 'v1.0',
  }) {
    final key = buildAnnotationScopeKey(
      assessorId: assessorId,
      applicationId: applicationId,
      documentVersion: documentVersion,
    );

    if (!_scopedAnnotations.containsKey(key)) {
      final storageKey = 'orbit_ann_$key';
      final persistedJson = SharedStorageService.getString(storageKey);
      if (persistedJson != null && persistedJson.isNotEmpty) {
        try {
          final decoded = jsonDecode(persistedJson) as List<dynamic>;
          _scopedAnnotations[key] = decoded
              .map((item) => AssessorAnnotation.fromJson(item as Map<String, dynamic>))
              .toList();
        } catch (_) {
          _scopedAnnotations[key] = [];
        }
      } else {
        final initial = _annotations
            .where((a) => matchesAcademicId(a.authorId, assessorId))
            .map((a) => AssessorAnnotation(
                  id: a.id,
                  documentId: a.documentId,
                  pageNumber: a.pageNumber,
                  type: a.type,
                  content: a.content,
                  selectedText: a.selectedText,
                  authorName: a.authorName,
                  authorId: a.authorId,
                  createdAt: a.createdAt,
                  xPercent: a.xPercent,
                  yPercent: a.yPercent,
                  isResolved: a.isResolved,
                  colorHex: a.colorHex,
                ))
            .toList();
        _scopedAnnotations[key] = initial;
      }
    }
    return _scopedAnnotations[key] ?? [];
  }

  static void addScopedAnnotation({
    required String assessorId,
    required String applicationId,
    String documentVersion = 'v1.0',
    required AssessorAnnotation annotation,
  }) {
    final list = getScopedAnnotations(
      assessorId: assessorId,
      applicationId: applicationId,
      documentVersion: documentVersion,
    );
    list.add(annotation);
    saveScopedAnnotations(
      assessorId: assessorId,
      applicationId: applicationId,
      documentVersion: documentVersion,
    );
  }

  static void removeScopedAnnotation({
    required String assessorId,
    required String applicationId,
    String documentVersion = 'v1.0',
    required String annotationId,
  }) {
    final list = getScopedAnnotations(
      assessorId: assessorId,
      applicationId: applicationId,
      documentVersion: documentVersion,
    );
    list.removeWhere((a) => a.id == annotationId);
    saveScopedAnnotations(
      assessorId: assessorId,
      applicationId: applicationId,
      documentVersion: documentVersion,
    );
  }

  static void clearAllScopedAnnotations({
    required String assessorId,
    required String applicationId,
    String documentVersion = 'v1.0',
  }) {
    final list = getScopedAnnotations(
      assessorId: assessorId,
      applicationId: applicationId,
      documentVersion: documentVersion,
    );
    list.clear();
    saveScopedAnnotations(
      assessorId: assessorId,
      applicationId: applicationId,
      documentVersion: documentVersion,
    );
  }

  static void saveScopedAnnotations({
    required String assessorId,
    required String applicationId,
    String documentVersion = 'v1.0',
  }) {
    final key = buildAnnotationScopeKey(
      assessorId: assessorId,
      applicationId: applicationId,
      documentVersion: documentVersion,
    );
    final list = _scopedAnnotations[key] ?? [];
    final storageKey = 'orbit_ann_$key';
    final jsonStr = jsonEncode(list.map((a) => a.toJson()).toList());
    SharedStorageService.setString(storageKey, jsonStr);
  }

  static List<AssessorAnnotation> restoreScopedAnnotations({
    required String assessorId,
    required String applicationId,
    String documentVersion = 'v1.0',
  }) {
    final key = buildAnnotationScopeKey(
      assessorId: assessorId,
      applicationId: applicationId,
      documentVersion: documentVersion,
    );
    _scopedAnnotations.remove(key);
    return getScopedAnnotations(
      assessorId: assessorId,
      applicationId: applicationId,
      documentVersion: documentVersion,
    );
  }

  static List<AssessorAnnotation> getAnnotationsForDocument(String documentId) {
    return _annotations.where((a) => a.documentId == documentId).toList();
  }

  static void addAnnotation(AssessorAnnotation annotation) {
    _annotations.add(annotation);
  }

  static void deleteAnnotation(String annotationId) {
    _annotations.removeWhere((a) => a.id == annotationId);
  }

  static void toggleAnnotationResolved(String annotationId) {
    for (final list in _scopedAnnotations.values) {
      for (final a in list) {
        if (a.id == annotationId) {
          a.isResolved = !a.isResolved;
          return;
        }
      }
    }
    final ann = _annotations.firstWhere((a) => a.id == annotationId);
    ann.isResolved = !ann.isResolved;
  }

  static AssessorReviewPackage saveReviewPackage({
    required String documentId,
    required String authorName,
  }) {
    final versionNumber = _savedReviewPackages.length + 1;
    final package = AssessorReviewPackage(
      packageId: 'PKG-$documentId-V$versionNumber',
      versionTag: 'v1.$versionNumber-annotated',
      originalFileRef: 'Sazrin_DBA_Proposal_Job_Performance_Public_Sector.pdf (immutable original)',
      annotations: List.unmodifiable(_annotations.where((a) => a.documentId == documentId)),
      savedAt: DateTime.now(),
      authorName: authorName,
    );
    _savedReviewPackages.add(package);
    return package;
  }

  static List<AssessorReviewPackage> getSavedPackages(String documentId) {
    return _savedReviewPackages.where((p) => p.packageId.contains(documentId)).toList();
  }

  // ===========================================================================
  // ASSESSOR SUITABILITY AND EXPERTISE ALIGNMENT EVALUATION
  // ===========================================================================

  /// Evaluates the suitability of an assessor against Sazrin's research topic:
  /// "MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA"
  static AssessorSuitabilityReviewRecord evaluateSuitability({
    required AssessorAppointment appointment,
    required List<String> assessorExpertise,
  }) {
    return evaluateAssessorSuitability(
      candidateName: appointment.candidateName,
      candidateMatric: appointment.candidateMatric,
      candidateProgramme: appointment.programmeName,
      candidateProgrammeFaculty: appointment.candidateFacultyName,
      researchTitle: appointment.researchTitle,
      researchKeywords: appointment.keywords,
      assessorName: appointment.assessorName,
      assessorAcademicId: appointment.academicId,
      assessorFaculty: appointment.assessorFacultyName,
      assessorExpertiseAreas: assessorExpertise,
      isDoctoralEligible: true,
      isExternalAndIndependent: appointment.isExternalAssessor,
      hasConflictOfInterest: false,
    );
  }

  static AssessorSuitabilityReviewRecord evaluateAssessorSuitability({
    required String candidateName,
    required String candidateMatric,
    required String candidateProgramme,
    required String candidateProgrammeFaculty,
    required String researchTitle,
    required List<String> researchKeywords,
    required String assessorName,
    required String assessorAcademicId,
    required String assessorFaculty,
    required List<String> assessorExpertiseAreas,
    bool isDoctoralEligible = true,
    bool isExternalAndIndependent = true,
    bool hasConflictOfInterest = false,
  }) {
    const relevantKeywords = [
      'human resource',
      'human resource management',
      'performance management',
      'job performance',
      'organisational behaviour',
      'organizational behavior',
      'public sector',
      'public sector management',
      'strategic management',
      'management',
      'employment',
      'workforce',
      'gelagat organisasi',
      'pengurusan sumber manusia',
      'pengurusan',
    ];

    final hasRelevantExpertise = assessorExpertiseAreas.any((e) {
      final clean = e.toLowerCase();
      return relevantKeywords.any((k) => clean.contains(k));
    });

    final isEducationOnly = assessorExpertiseAreas.every((e) {
      final clean = e.toLowerCase();
      return clean.contains('education') ||
          clean.contains('pedagogy') ||
          clean.contains('curriculum') ||
          clean.contains('tvet') ||
          clean.contains('odl') ||
          clean.contains('stem') ||
          clean.contains('instructional');
    });

    AssessorSuitabilityOutcome outcome;
    String governanceNote;

    if (hasConflictOfInterest) {
      outcome = AssessorSuitabilityOutcome.notSuitable;
      governanceNote = 'Conflict of interest identified with candidate or supervision team.';
    } else if (!isDoctoralEligible) {
      outcome = AssessorSuitabilityOutcome.notSuitable;
      governanceNote =
          'Academic rank or doctoral qualification does not satisfy doctoral assessment criteria.';
    } else if (isEducationOnly || (!hasRelevantExpertise && assessorFaculty.contains('Education'))) {
      outcome = AssessorSuitabilityOutcome.notSuitable;
      governanceNote =
          'Assessor specialization is exclusively Education-focused (FAC-FoE). Not aligned with DBA research topic on public sector job performance and human resource management.';
    } else if (hasRelevantExpertise) {
      outcome = AssessorSuitabilityOutcome.suitable;
      governanceNote =
          'Documented expertise in Human Resource Management / Organizational Behaviour directly aligns with the research focus.';
    } else {
      outcome = AssessorSuitabilityOutcome.requiresAdministrativeReview;
      governanceNote =
          'Multidisciplinary or adjacent management discipline. Requires OUMGC Senate Committee confirmation.';
    }

    return AssessorSuitabilityReviewRecord(
      candidateName: candidateName,
      candidateMatric: candidateMatric,
      candidateProgramme: candidateProgramme,
      candidateProgrammeFaculty: candidateProgrammeFaculty,
      researchTitle: researchTitle,
      researchKeywords: researchKeywords,
      assessorName: assessorName,
      assessorAcademicId: assessorAcademicId,
      assessorFaculty: assessorFaculty,
      assessorExpertiseAreas: assessorExpertiseAreas,
      isDoctoralEligible: isDoctoralEligible,
      isExternalAndIndependent: isExternalAndIndependent,
      hasConflictOfInterest: hasConflictOfInterest,
      outcome: outcome,
      governanceNote: governanceNote,
      adminDecision: outcome == AssessorSuitabilityOutcome.suitable
          ? 'Suitable — may proceed for appointment'
          : (outcome == AssessorSuitabilityOutcome.notSuitable
              ? 'Not Suitable — expertise or governance requirement is not met'
              : 'Requires Administrative Review'),
      decisionReason: governanceNote,
      auditedAt: DateTime.now(),
    );
  }

  // ===========================================================================
  // PGR12-1 PROPOSAL DEFENCE ASSESSOR NOMINATION & PRELIMINARY OUTREACH
  // ===========================================================================

  static final List<ProposalDefenceAssessorNomination> _nominations = [];
  static final List<ExternalAcademicPoolEntry> _externalAcademicPool = [];
  static final List<OutboundEmailRecord> _outboundEmails = [];

  static List<ProposalDefenceAssessorNomination> get nominations =>
      List.unmodifiable(_nominations);

  static List<ExternalAcademicPoolEntry> get externalAcademicPool =>
      List.unmodifiable(_externalAcademicPool);

  static List<OutboundEmailRecord> get outboundEmails =>
      List.unmodifiable(_outboundEmails);

  static void queueOutboundEmail(OutboundEmailRecord record) {
    _outboundEmails.add(record);
  }

  static void clearOutboundEmails() {
    _outboundEmails.clear();
  }

  /// Submits a PGR12-1 Proposal Defence assessor nomination.
  ///
  /// Required: proposedAssessorName, assessorType, nominationRationale.
  /// Optional: email, cvFileName, academicTitle, institution, expertise, researchArea, etc.
  /// If email or CV is missing, an OUMGC follow-up task is registered.
  /// If email is available, a preliminary outreach message (NOT an official appointment) is dispatched.
  static ProposalDefenceAssessorNomination submitPgr12_1Nomination({
    required String candidateId,
    required String candidateName,
    required String candidateMatric,
    required String programmeName,
    required String researchTitle,
    required String supervisorId,
    required String supervisorName,
    required String proposedAssessorName,
    required String assessorType, // 'Internal Assessor' or 'External Assessor'
    required String nominationRationale,
    String? academicTitle,
    String? institution,
    String? qualification,
    String? email,
    String? expertise,
    String? researchArea,
    String? professionalProfileLink,
    String? cvFileName,
    String? phone,
    String? remarks,
    bool isExistingOrbitAccount = false,
  }) {
    final nominationId = 'NOM-PGR12_1-${DateTime.now().millisecondsSinceEpoch}';
    final hasEmail = email != null && email.trim().isNotEmpty;
    final hasCv = cvFileName != null && cvFileName.trim().isNotEmpty;

    String? followUpTask;
    ExternalAcademicPoolStatus initialStatus;

    if (!hasEmail || !hasCv) {
      followUpTask =
          'Proposed Proposal Defence assessor identified. Contact and suitability information pending OUMGC follow-up.';
      initialStatus = !hasEmail
          ? ExternalAcademicPoolStatus.contactInformationPending
          : ExternalAcademicPoolStatus.profileIncomplete;
    } else {
      initialStatus = ExternalAcademicPoolStatus.nomineeIdentified;
    }

    bool invitationSent = false;
    String? invitationContent;
    String? regToken;

    if (hasEmail) {
      invitationSent = true;
      invitationContent =
          'You have been nominated for consideration as a Proposal Defence assessor for candidate '
          '$candidateName ($programmeName). This is an initial expression of interest only and is not an '
          'official appointment. Appointment remains subject to Programme Director verification, PGC endorsement, '
          'MJPAU endorsement, and formal OUMGC appointment.';
      initialStatus = ExternalAcademicPoolStatus.preliminaryInvitationSent;
      if (!isExistingOrbitAccount) {
        regToken = 'REG-EXT-ASSESSOR-TOKEN-${DateTime.now().millisecondsSinceEpoch}';
      }
      queueOutboundEmail(
        OutboundEmailRecord(
          id: 'OUTBOX-${DateTime.now().millisecondsSinceEpoch}-${_outboundEmails.length}',
          recipient: email.trim(),
          recipientName: proposedAssessorName,
          subject: 'Proposal Defence Assessor Nomination — $candidateName ($programmeName)',
          body: invitationContent,
          timestamp: DateTime.now(),
          applicationId: 'APP-2026-SAZRIN-PGR12-1',
          candidateId: candidateId,
        ),
      );
    }

    final nom = ProposalDefenceAssessorNomination(
      nominationId: nominationId,
      candidateId: candidateId,
      candidateName: candidateName,
      candidateMatric: candidateMatric,
      programmeName: programmeName,
      researchTitle: researchTitle,
      supervisorId: supervisorId,
      supervisorName: supervisorName,
      proposedAssessorName: proposedAssessorName,
      assessorType: assessorType,
      nominationRationale: nominationRationale,
      academicTitle: academicTitle,
      institution: institution,
      qualification: qualification,
      email: email,
      expertise: expertise,
      researchArea: researchArea,
      professionalProfileLink: professionalProfileLink,
      cvFileName: cvFileName,
      phone: phone,
      remarks: remarks,
      poolStatus: initialStatus,
      oumgcFollowUpTask: followUpTask,
      hasPreliminaryInvitationSent: invitationSent,
      preliminaryInvitationContent: invitationContent,
      isExistingOrbitAccount: isExistingOrbitAccount,
      secureRegistrationToken: regToken,
    );

    _nominations.add(nom);
    return nom;
  }

  /// Records preliminary willingness to be considered.
  /// Strictly distinct from final appointment acceptance.
  static void recordPreliminaryWillingness({
    required String nominationId,
    required bool isWilling,
  }) {
    final idx = _nominations.indexWhere((n) => n.nominationId == nominationId);
    if (idx >= 0) {
      final nom = _nominations[idx];
      nom.preliminaryWillingness = isWilling;
      nom.poolStatus = isWilling
          ? ExternalAcademicPoolStatus.willingToBeConsidered
          : ExternalAcademicPoolStatus.declined;
    }
  }

  /// Enters a consented external academic into the External Academic Pool
  static ExternalAcademicPoolEntry addToExternalAcademicPool({
    required String fullName,
    String? academicTitle,
    required String institution,
    required String expertise,
    String? researchArea,
    required bool hasConsent,
  }) {
    assert(hasConsent, 'Candidate consent is required to enter the External Academic Pool');
    final entry = ExternalAcademicPoolEntry(
      poolId: 'POOL-EXT-${DateTime.now().millisecondsSinceEpoch}',
      fullName: fullName,
      academicTitle: academicTitle,
      institution: institution,
      expertise: expertise,
      researchArea: researchArea,
      consentGivenAt: DateTime.now(),
      auditHistory: [
        '${DateTime.now().toIso8601String().substring(0, 16)}: Added to authorized External Academic Pool with explicit consent.',
      ],
    );
    _externalAcademicPool.add(entry);
    return entry;
  }

  /// Updates contact information for pending nominations (OUMGC task resolution)
  static void resolveOumgcContactTask({
    required String nominationId,
    required String email,
    String? cvFileName,
  }) {
    final idx = _nominations.indexWhere((n) => n.nominationId == nominationId);
    if (idx >= 0) {
      final nom = _nominations[idx];
      nom.email = email;
      if (cvFileName != null) nom.cvFileName = cvFileName;
      nom.oumgcFollowUpTask = null;
      nom.hasPreliminaryInvitationSent = true;
      nom.preliminaryInvitationContent =
          'You have been nominated for consideration as a Proposal Defence assessor for candidate '
          '${nom.candidateName} (${nom.programmeName}). This is an initial expression of interest only and is not an '
          'official appointment. Appointment remains subject to Programme Director verification, PGC endorsement, '
          'MJPAU endorsement, and formal OUMGC appointment.';
      nom.poolStatus = ExternalAcademicPoolStatus.preliminaryInvitationSent;
      queueOutboundEmail(
        OutboundEmailRecord(
          id: 'OUTBOX-${DateTime.now().millisecondsSinceEpoch}-${_outboundEmails.length}',
          recipient: email.trim(),
          recipientName: nom.proposedAssessorName,
          subject: 'Proposal Defence Assessor Nomination — ${nom.candidateName} (${nom.programmeName})',
          body: nom.preliminaryInvitationContent ?? '',
          timestamp: DateTime.now(),
          applicationId: 'APP-2026-SAZRIN-PGR12-1',
          candidateId: nom.candidateId,
        ),
      );
    }
  }
}

/// Outbound prototype email record for nominated assessors
class OutboundEmailRecord {
  const OutboundEmailRecord({
    required this.id,
    required this.recipient,
    required this.recipientName,
    required this.subject,
    required this.body,
    required this.timestamp,
    this.deliveryStatus = 'Prototype email queued — preview only; no external email was sent.',
    this.applicationId,
    this.candidateId,
  });

  final String id;
  final String recipient;
  final String recipientName;
  final String subject;
  final String body;
  final DateTime timestamp;
  final String deliveryStatus;
  final String? applicationId;
  final String? candidateId;
}


