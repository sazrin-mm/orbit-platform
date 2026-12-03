import '../models/application_models.dart';

/// Isolated UAT Fixture for testing PGR12-1 Supervisor Editable Flow & Assessor Nomination.
///
/// NON-AUTHORITATIVE / TEST-ONLY:
/// - Synthetic case strictly for UAT and automated testing.
/// - Excluded from canonical roster, supervision resolver, and capacity limits.
/// - Does not modify or contaminate any master data spreadsheets.
class Pgr12_1UatFixture {
  static const String fixtureId = 'APP-2026-RETURNED-01';
  static const String fixtureCandidateId = 'CAND-UAT-RET01';
  static const String fixtureCandidateName = '[UAT Test Fixture] Zainal Ariffin (Returned for Action)';

  /// PO Requirement K: Synthetic UAT actual word count (isolated to UAT fixture only)
  static const int syntheticUatActualWordCount = 42500;

  static ApplicationCase createReturnedFixture() {
    return ApplicationCase(
      id: fixtureId,
      orbitCaseRef: 'ORB-PGR12-2026-UAT-RET1',
      candidateId: fixtureCandidateId,
      candidateName: fixtureCandidateName,
      candidateEmail: null,
      faculty: 'Faculty of Education',
      programme: 'Doctor of Philosophy (Education)',
      applicationType: ApplicationType.pgr12_1ProposalDefence,
      stage: ApplicationStage.returnedForAction,
      readiness: ReadinessStatus.actionRequired,
      waitingWith: WaitingWithParty.supervisor,
      submittedDate: '15 Sep 2026',
      ageDays: 2,
      dueDays: 5,
      isOverdue: false,
      blockerReason: 'External Assessor nomination requires signed CV and title amendment justification.',
      blockerResponsibleParty: 'Main Supervisor',
      nextAction: 'Action Required: Main Supervisor to revise qualitative evaluation, nominate External Assessor with CV, and resubmit.',
      titleControl: const TitleControlData(
        approvedTitle: 'A Pedagogical Framework for Digital TVET Education in Rural Secondary Schools',
        proposedTitle: 'Developing an Adaptive Digital Pedagogy Framework for TVET in Malaysian Rural Schools',
        hasTitleAmendment: true,
      ),
      ownership: const CaseOwnership(
        team: 'Postgraduate Secretariat',
        primaryOwner: 'Admin User (UAT)',
        backupOwner: 'Backup User',
      ),
      supervisors: const [
        AcademicSupervisor(
          name: 'Prof. Dr. Hamzah Ibrahim',
          role: 'Main Supervisor',
          affiliation: 'External Academic',
          institutionName: null,
          email: 'hamzah.ibrahim@oum.edu.my',
          qualification: 'PhD in Educational Leadership',
          hasFullCv: true,
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
        ),
      ],
      nominees: const [],
      documents: const [
        VersionedDocument(
          id: 'DOC-UAT-RET-01',
          name: 'Proposal_Defence_Draft_v1.2.pdf',
          version: 'v1.2',
          fileType: 'PDF',
          uploadedBy: '[UAT Test Fixture] Zainal Ariffin',
          uploadedDate: '15 Sep 2026',
          sizeBytesString: '4.8 MB',
          status: DocumentStatus.verified,
        ),
      ],
    );
  }
}
