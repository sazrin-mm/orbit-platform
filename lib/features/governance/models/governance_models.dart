import 'package:flutter/material.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../workload/models/workload_data.dart';
import '../utils/oum_intake_formatter.dart';
export 'governance_gatekeeper.dart';

/// Represents an academic supervisor entity in the context of PGC / MJPAU
/// Committee Paper generation, Senate meeting extracts, and Master Paper export.
///
/// Note: For candidate-submitted supervisory applications (PGR01 / PGR02),
/// candidate portals, and supervisor workspace dockets, the canonical application-layer
/// model is [AcademicSupervisor] in `lib/features/applications/models/application_models.dart`.
class AcademicSupervisor {
  const AcademicSupervisor({
    required this.name,
    required this.role,
    this.faculty = 'Faculty of Education (FoE)',
    this.affiliation = 'Internal OUM',
    this.institutionName = 'Open University Malaysia (OUM)',
    this.email = 'supervisor@oum.edu.my',
    this.qualification = 'PhD',
    this.expertise = 'Educational Technology & Distance Learning',
    this.expertiseKeywords = const ['Postgraduate Research'],
    this.mainSupervisionCount = 3,
    this.coSupervisionCount = 1,
    this.capacityStatus = 'Within Institutional Limit (<= 5)',
    this.coiStatus = 'COI Declaration Complete',
    bool? isExternal,
    this.cvVersion = 'CV V01',
    this.cvUrl = 'https://orbit.oum.edu.my/evidence/cv/supervisor_v01.pdf',
    this.cvVerificationStatus = 'CV Verified',
    this.appointmentSource = 'LANTIKAN BAHARU',
  }) : _explicitIsExternal = isExternal;

  final String name;
  final String role;
  final String faculty;
  final String affiliation;
  final String institutionName;
  final String email;
  final String qualification;
  final String expertise;
  final List<String> expertiseKeywords;
  final int mainSupervisionCount;
  final int coSupervisionCount;
  final String capacityStatus;
  final String coiStatus;
  final bool? _explicitIsExternal;
  final String cvVersion;
  final String cvUrl;
  final String cvVerificationStatus;
  final String appointmentSource; // 'LANTIKAN BAHARU', 'DIKEKALKAN', 'PENAMBAHAN PGC', 'CADANGAN ASAL CALON'

  String get effectiveExpertise {
    if (name.contains('Ahmad Zaidi')) {
      return 'Human Resource Management, Job Performance, Public Sector Management';
    }
    if (expertise != 'Educational Technology & Distance Learning' && expertise.trim().isNotEmpty) {
      return expertise;
    }
    if (expertiseKeywords.isNotEmpty && !expertiseKeywords.contains('Postgraduate Research')) {
      return expertiseKeywords.join(', ');
    }
    return expertise;
  }

  String get effectiveFaculty {
    if (name.contains('Ahmad Zaidi')) {
      return 'Faculty of Business and Management (FBM)';
    }
    return faculty;
  }

  bool get isMainSupervisor {
    final r = role.trim().toLowerCase();
    if (r.contains('co-') || r.contains('bersama') || r.contains('supervisor 2') || r.contains('penyelia 2')) {
      return false;
    }
    if (r.contains('main') || r.contains('utama') || r.contains('supervisor 1') || r.contains('penyelia 1')) {
      return true;
    }
    // Default to true for primary / single proposed supervisor
    return true;
  }

  String get roleLabelMalay => isMainSupervisor ? 'PENYELIA UTAMA' : 'PENYELIA BERSAMA';
  String get roleLabelBilingual => isMainSupervisor ? 'PENYELIA UTAMA / SUPERVISOR 1' : 'PENYELIA BERSAMA / CO-SUPERVISOR / SUPERVISOR 2';
  String get roleBadgeLabel => roleLabelBilingual;

  bool get isExternal {
    final explicit = _explicitIsExternal;
    if (explicit != null) return explicit;
    if (affiliation.toLowerCase().contains('external')) return true;
    if (!institutionName.contains('Open University Malaysia') && !institutionName.contains('OUM')) return true;
    return false;
  }

  String get affiliationDisplay {
    if (isExternal) {
      return '$institutionName (External)';
    }
    return 'Open University Malaysia (OUM)';
  }

  String get displayNameWithInstitution {
    if (affiliation == 'Internal OUM' || institutionName.contains('Open University Malaysia') || institutionName.contains('OUM')) {
      return '$name, OUM';
    }
    return '$name, $institutionName';
  }

  AcademicSupervisor copyWith({
    String? name,
    String? role,
    String? faculty,
    String? affiliation,
    String? institutionName,
    String? email,
    String? qualification,
    String? expertise,
    List<String>? expertiseKeywords,
    int? mainSupervisionCount,
    int? coSupervisionCount,
    String? capacityStatus,
    String? coiStatus,
    bool? isExternal,
    String? cvVersion,
    String? cvUrl,
    String? cvVerificationStatus,
    String? appointmentSource,
  }) {
    return AcademicSupervisor(
      name: name ?? this.name,
      role: role ?? this.role,
      faculty: faculty ?? this.faculty,
      affiliation: affiliation ?? this.affiliation,
      institutionName: institutionName ?? this.institutionName,
      email: email ?? this.email,
      qualification: qualification ?? this.qualification,
      expertise: expertise ?? this.expertise,
      expertiseKeywords: expertiseKeywords ?? this.expertiseKeywords,
      mainSupervisionCount: mainSupervisionCount ?? this.mainSupervisionCount,
      coSupervisionCount: coSupervisionCount ?? this.coSupervisionCount,
      capacityStatus: capacityStatus ?? this.capacityStatus,
      coiStatus: coiStatus ?? this.coiStatus,
      isExternal: isExternal ?? _explicitIsExternal,
      cvVersion: cvVersion ?? this.cvVersion,
      cvUrl: cvUrl ?? this.cvUrl,
      cvVerificationStatus: cvVerificationStatus ?? this.cvVerificationStatus,
      appointmentSource: appointmentSource ?? this.appointmentSource,
    );
  }
}

class ExaminerNominee {
  const ExaminerNominee({
    this.id,
    required this.name,
    required this.role,
    required this.institution,
    this.designation = 'Assessor',
    this.qualification = 'PhD',
    this.expertise = 'Research Methodology',
    this.coiStatus = 'COI Declaration Verified',
    bool? isExternal,
    this.cvVersion = 'CV V01',
    this.cvUrl = 'https://orbit.oum.edu.my/evidence/cv/examiner_v01.pdf',
    this.cvVerificationStatus = 'CV Verified',
    this.appointmentSource = 'CADANGAN PENYELIA',
    this.isNotApplicable = false,
    this.isPdContinuity = false,
    this.nominationStatus = 'DICADANGKAN OLEH PENYELIA',
    this.activeEvaluationCount = 3,
    this.activePdAssessmentCount = 1,
    this.activeVivaExaminationCount = 2,
    this.nearestDueDate = '18 Sep 2026',
    this.isReplacedByPgc = false,
    this.replacementReason,
    this.replacementJustification,
    this.replacementExaminer,
    this.replacedExaminer,
    this.replacedByMember,
    this.replacedTimestamp,
  }) : _explicitIsExternal = isExternal;

  final String? id;
  final String name;
  final String role;
  final String institution;
  final String designation;
  final String qualification;
  final String expertise;
  final String coiStatus;
  final bool? _explicitIsExternal;
  final String cvVersion;
  final String cvUrl;
  final String cvVerificationStatus;
  final String appointmentSource; // 'CADANGAN PENYELIA', 'LANTIKAN BAHARU', 'LANTIKAN PD', 'PENGGANTIAN PGC'
  final bool isNotApplicable;
  final bool isPdContinuity;
  final String nominationStatus; // 'DICADANGKAN OLEH PENYELIA', 'DIPERAKUKAN PGC'
  final int activeEvaluationCount;
  final int activePdAssessmentCount;
  final int activeVivaExaminationCount;
  final String nearestDueDate;
  final bool isReplacedByPgc;
  final String? replacementReason;
  final String? replacementJustification;
  final ExaminerNominee? replacementExaminer;
  final ExaminerNominee? replacedExaminer;
  final String? replacedByMember;
  final String? replacedTimestamp;

  bool get isHighWorkload => activeEvaluationCount >= 4;
  ExaminerNominee get effectiveExaminer => replacementExaminer ?? this;
  String get effectiveId => id ?? name.replaceAll(RegExp(r'\s+'), '_').toLowerCase();

  bool get isExternal {
    if (isNotApplicable) return false;
    final explicit = _explicitIsExternal;
    if (explicit != null) return explicit;
    final r = role.toLowerCase();
    if (r.contains('luar') || r.contains('external')) return true;
    if (!institution.contains('Open University Malaysia') && !institution.contains('OUM')) return true;
    return false;
  }

  String get expertiseArea => expertise;

  String get affiliationDisplay {
    if (isNotApplicable) return 'TIDAK BERKAITAN';
    if (isExternal) {
      return '$institution (External)';
    }
    return 'Open University Malaysia (OUM)';
  }

  String get roleLabel {
    if (isNotApplicable) return 'TIDAK BERKAITAN';
    final rLower = role.toLowerCase();
    if (rLower.contains('dalam') || rLower.contains('internal')) {
      return 'PEMERIKSA DALAM';
    }
    if (rLower.contains('luar 1') || rLower.contains('external 1') || (isExternal && (rLower.contains('1') || rLower.contains('pemeriksa luar 1')))) {
      return 'PEMERIKSA LUAR 1';
    }
    if (rLower.contains('luar 2') || rLower.contains('external 2') || (isExternal && (rLower.contains('2') || rLower.contains('pemeriksa luar 2')))) {
      return 'PEMERIKSA LUAR 2';
    }
    if (rLower.contains('luar') || rLower.contains('external')) {
      return 'PEMERIKSA LUAR';
    }
    if (rLower.contains('assessor 1') || rLower.contains('penilai 1')) {
      return isExternal ? 'Penilai Luar 1' : 'Penilai Dalam';
    }
    if (rLower.contains('assessor 2') || rLower.contains('penilai 2')) {
      return isExternal ? 'Penilai Luar 2' : 'Penilai Dalam';
    }
    return isExternal ? 'PEMERIKSA LUAR' : 'PEMERIKSA DALAM';
  }

  String? get provenanceLabel => isPdContinuity ? 'PENILAI PD TERDAHULU — CADANGAN PEMERIKSA VIVA' : null;

  String get displayNameWithInstitution {
    if (isNotApplicable) return 'TIDAK BERKAITAN';
    if (institution.contains('Open University Malaysia') || institution.contains('OUM')) {
      return '$name, OUM';
    }
    return '$name, $institution';
  }

  ExaminerNominee copyWith({
    String? id,
    String? name,
    String? role,
    String? institution,
    String? designation,
    String? qualification,
    String? expertise,
    String? coiStatus,
    bool? isExternal,
    String? cvVersion,
    String? cvUrl,
    String? cvVerificationStatus,
    String? appointmentSource,
    bool? isNotApplicable,
    bool? isPdContinuity,
    String? nominationStatus,
    int? activeEvaluationCount,
    int? activePdAssessmentCount,
    int? activeVivaExaminationCount,
    String? nearestDueDate,
    bool? isReplacedByPgc,
    String? replacementReason,
    String? replacementJustification,
    ExaminerNominee? replacementExaminer,
    ExaminerNominee? replacedExaminer,
    String? replacedByMember,
    String? replacedTimestamp,
  }) {
    return ExaminerNominee(
      id: id ?? this.id,
      name: name ?? this.name,
      role: role ?? this.role,
      institution: institution ?? this.institution,
      designation: designation ?? this.designation,
      qualification: qualification ?? this.qualification,
      expertise: expertise ?? this.expertise,
      coiStatus: coiStatus ?? this.coiStatus,
      isExternal: isExternal ?? _explicitIsExternal,
      cvVersion: cvVersion ?? this.cvVersion,
      cvUrl: cvUrl ?? this.cvUrl,
      cvVerificationStatus: cvVerificationStatus ?? this.cvVerificationStatus,
      appointmentSource: appointmentSource ?? this.appointmentSource,
      isNotApplicable: isNotApplicable ?? this.isNotApplicable,
      isPdContinuity: isPdContinuity ?? this.isPdContinuity,
      nominationStatus: nominationStatus ?? this.nominationStatus,
      activeEvaluationCount: activeEvaluationCount ?? this.activeEvaluationCount,
      activePdAssessmentCount: activePdAssessmentCount ?? this.activePdAssessmentCount,
      activeVivaExaminationCount: activeVivaExaminationCount ?? this.activeVivaExaminationCount,
      nearestDueDate: nearestDueDate ?? this.nearestDueDate,
      isReplacedByPgc: isReplacedByPgc ?? this.isReplacedByPgc,
      replacementReason: replacementReason ?? this.replacementReason,
      replacementJustification: replacementJustification ?? this.replacementJustification,
      replacementExaminer: replacementExaminer ?? this.replacementExaminer,
      replacedExaminer: replacedExaminer ?? this.replacedExaminer,
      replacedByMember: replacedByMember ?? this.replacedByMember,
      replacedTimestamp: replacedTimestamp ?? this.replacedTimestamp,
    );
  }
}

/// Committee attendee member for automated attendance in Official MJPAU paper
class CommitteeMember {
  const CommitteeMember({
    required this.name,
    required this.role,
    this.isPresent = true,
    this.isChairperson = false,
    this.isSecretariat = false,
    this.designation = '',
    this.faculty = 'Faculty of Education (FoE)',
  });

  final String name;
  final String role;
  final bool isPresent;
  final bool isChairperson;
  final bool isSecretariat;
  final String designation;
  final String faculty;

  bool get isVotingEligibleRole =>
      isPresent &&
      !isSecretariat &&
      !role.toLowerCase().contains('observer') &&
      !role.toLowerCase().contains('pemerhati') &&
      !role.toLowerCase().contains('urus setia') &&
      !role.toLowerCase().contains('secretariat');
}

/// Supporting evidence item for External Academic CV Evidence Register
class SupportingEvidenceItem {
  const SupportingEvidenceItem({
    required this.caseId,
    required this.candidateName,
    required this.agendaCategory,
    required this.academicName,
    required this.role,
    required this.institution,
    required this.expertise,
    required this.cvVersion,
    required this.cvUrl,
    required this.accessStatus, // 'CV Missing', 'CV Uploaded', 'CV Version Selected', 'CV Link Generated', 'Access Verified', 'CV Verified'
    required this.verifiedDate,
    required this.verifiedBy,
    this.isExternal = true,
  });

  final String caseId;
  final String candidateName;
  final String agendaCategory;
  final String academicName;
  final String role;
  final String institution;
  final String expertise;
  final String cvVersion;
  final String cvUrl;
  final String accessStatus;
  final String verifiedDate;
  final String verifiedBy;
  final bool isExternal;

  bool get isCvVerified =>
      accessStatus == 'CV Verified' ||
      accessStatus == 'Academic Evidence Verified' ||
      accessStatus == 'Access Verified' ||
      accessStatus == 'MJPAU Ready';

  bool get isMjpauReady => isCvVerified;
}

/// Post-MJPAU official minutes record
class MjpauMinutesRecord {
  const MjpauMinutesRecord({
    required this.mjpauCycle,
    required this.mjpauMeetingDate,
    required this.minutesReference,
    this.dateReceived = '18 Oct 2026',
    required this.decisionOutcome,
    required this.minutesExcerpt,
    this.remarksConditions,
    this.sourceMinutesLink = 'https://orbit.oum.edu.my/minutes/mjpau_09_2026.pdf',
    required this.recordedBy,
    required this.recordedTimestamp,
    this.verifiedBy,
  });

  final String mjpauCycle;
  final String mjpauMeetingDate;
  final String minutesReference;
  final String dateReceived;
  final String decisionOutcome;
  final String minutesExcerpt;
  final String? remarksConditions;
  final String sourceMinutesLink;
  final String recordedBy;
  final String recordedTimestamp;
  final String? verifiedBy;
}

/// Header metadata for official MJPAU meeting minutes
class MjpauMinutesHeader {
  const MjpauMinutesHeader({
    required this.mjpauCycle,
    required this.meetingDate,
    required this.minutesReference,
    required this.dateReceived,
    this.sourceMinutesLink = 'https://orbit.oum.edu.my/minutes/mjpau_09_2026.pdf',
    required this.recordedBy,
    required this.verifiedBy,
  });

  final String mjpauCycle;
  final String meetingDate;
  final String minutesReference;
  final String dateReceived;
  final String sourceMinutesLink;
  final String recordedBy;
  final String verifiedBy;
}

/// Per-candidate MJPAU decision input data
class MjpauCaseDecisionInput {
  const MjpauCaseDecisionInput({
    required this.caseId,
    required this.decisionOutcome,
    this.remarksConditions,
    this.returnPoint,
  });

  final String caseId;
  final String decisionOutcome;
  final String? remarksConditions;
  final String? returnPoint;
}

/// Official MJPAU Decision Outcome catalogue
enum MjpauDecisionOutcome {
  diluluskan,
  diluluskanDenganSyarat,
  ditangguhkan,
  tidakDiluluskan;

  String get label {
    switch (this) {
      case MjpauDecisionOutcome.diluluskan:
        return 'Diluluskan';
      case MjpauDecisionOutcome.diluluskanDenganSyarat:
        return 'Diluluskan dengan Syarat';
      case MjpauDecisionOutcome.ditangguhkan:
        return 'Ditangguhkan';
      case MjpauDecisionOutcome.tidakDiluluskan:
        return 'Tidak Diluluskan / Ditolak';
    }
  }

  String get bannerText {
    switch (this) {
      case MjpauDecisionOutcome.diluluskan:
        return 'KEPUTUSAN MJPAU: DILULUSKAN';
      case MjpauDecisionOutcome.diluluskanDenganSyarat:
        return 'KEPUTUSAN MJPAU: DILULUSKAN DENGAN SYARAT';
      case MjpauDecisionOutcome.ditangguhkan:
        return 'KEPUTUSAN MJPAU: DITANGGUHKAN';
      case MjpauDecisionOutcome.tidakDiluluskan:
        return 'KEPUTUSAN MJPAU: TIDAK DILULUSKAN';
    }
  }

  bool get isApproved =>
      this == MjpauDecisionOutcome.diluluskan ||
      this == MjpauDecisionOutcome.diluluskanDenganSyarat;

  OrbitBadgeVariant get badgeVariant {
    switch (this) {
      case MjpauDecisionOutcome.diluluskan:
        return OrbitBadgeVariant.success;
      case MjpauDecisionOutcome.diluluskanDenganSyarat:
        return OrbitBadgeVariant.info;
      case MjpauDecisionOutcome.ditangguhkan:
        return OrbitBadgeVariant.warning;
      case MjpauDecisionOutcome.tidakDiluluskan:
        return OrbitBadgeVariant.critical;
    }
  }
}

/// 8 Official Governance Stages matching ORB-UI-M01 & ORB-UI-M03
enum GovernanceStage {
  readyForPgc,
  pgcScheduled,
  pgcDecisionPending,
  readyForMjpau,
  mjpauScheduled,
  mjpauDecisionPending,
  mjpauApprovedAwaitingExecution,
  mjpauDeferredRemediation;

  String get label {
    switch (this) {
      case GovernanceStage.readyForPgc:
        return 'Ready for PGC';
      case GovernanceStage.pgcScheduled:
        return 'PGC Scheduled';
      case GovernanceStage.pgcDecisionPending:
        return 'PGC Decision Pending';
      case GovernanceStage.readyForMjpau:
        return 'Ready for MJPAU';
      case GovernanceStage.mjpauScheduled:
        return 'MJPAU Scheduled';
      case GovernanceStage.mjpauDecisionPending:
        return 'MJPAU Decision Pending';
      case GovernanceStage.mjpauApprovedAwaitingExecution:
        return 'MJPAU Approved — Awaiting Execution';
      case GovernanceStage.mjpauDeferredRemediation:
        return 'MJPAU Ditangguhkan — Remediation Required';
    }
  }

  OrbitBadgeVariant get badgeVariant {
    switch (this) {
      case GovernanceStage.readyForPgc:
        return OrbitBadgeVariant.warning;
      case GovernanceStage.pgcScheduled:
        return OrbitBadgeVariant.primary;
      case GovernanceStage.pgcDecisionPending:
        return OrbitBadgeVariant.secondary;
      case GovernanceStage.readyForMjpau:
        return OrbitBadgeVariant.info;
      case GovernanceStage.mjpauScheduled:
        return OrbitBadgeVariant.info;
      case GovernanceStage.mjpauDecisionPending:
        return OrbitBadgeVariant.warning;
      case GovernanceStage.mjpauApprovedAwaitingExecution:
        return OrbitBadgeVariant.success;
      case GovernanceStage.mjpauDeferredRemediation:
        return OrbitBadgeVariant.warning;
    }
  }

  IconData get icon {
    switch (this) {
      case GovernanceStage.readyForPgc:
        return Icons.hourglass_top_rounded;
      case GovernanceStage.pgcScheduled:
        return Icons.event_rounded;
      case GovernanceStage.pgcDecisionPending:
        return Icons.pending_actions_rounded;
      case GovernanceStage.readyForMjpau:
        return Icons.arrow_circle_right_outlined;
      case GovernanceStage.mjpauScheduled:
        return Icons.calendar_month_rounded;
      case GovernanceStage.mjpauDecisionPending:
        return Icons.how_to_reg_outlined;
      case GovernanceStage.mjpauApprovedAwaitingExecution:
        return Icons.check_circle_outline_rounded;
      case GovernanceStage.mjpauDeferredRemediation:
        return Icons.assignment_late_rounded;
    }
  }
}

/// Committee type supported in M03
enum CommitteeType {
  pgc,
  mjpau;

  String get label {
    switch (this) {
      case CommitteeType.pgc:
        return 'Postgraduate Committee (PGC)';
      case CommitteeType.mjpau:
        return 'MESYUARAT JAWATANKUASA PENGURUSAN AKADEMIK UNIVERSITI';
    }
  }

  String get shortLabel {
    switch (this) {
      case CommitteeType.pgc:
        return 'PGC';
      case CommitteeType.mjpau:
        return 'MJPAU';
    }
  }
}

/// Committee meeting cycle lifecycle statuses
enum CycleLifecycleStatus {
  draftCycle,
  caseStaging,
  paperPreparation,
  agendaReady,
  meetingScheduled,
  meetingCompleted,
  decisionRecording,
  completed;

  String get label {
    switch (this) {
      case CycleLifecycleStatus.draftCycle:
        return 'Draft Cycle';
      case CycleLifecycleStatus.caseStaging:
        return 'Case Staging';
      case CycleLifecycleStatus.paperPreparation:
        return 'Paper Preparation';
      case CycleLifecycleStatus.agendaReady:
        return 'Agenda Ready';
      case CycleLifecycleStatus.meetingScheduled:
        return 'Meeting Scheduled';
      case CycleLifecycleStatus.meetingCompleted:
        return 'Meeting Completed';
      case CycleLifecycleStatus.decisionRecording:
        return 'Decision Recording';
      case CycleLifecycleStatus.completed:
        return 'Completed';
    }
  }

  OrbitBadgeVariant get badgeVariant {
    switch (this) {
      case CycleLifecycleStatus.draftCycle:
      case CycleLifecycleStatus.caseStaging:
        return OrbitBadgeVariant.secondary;
      case CycleLifecycleStatus.paperPreparation:
        return OrbitBadgeVariant.warning;
      case CycleLifecycleStatus.agendaReady:
      case CycleLifecycleStatus.meetingScheduled:
        return OrbitBadgeVariant.primary;
      case CycleLifecycleStatus.meetingCompleted:
      case CycleLifecycleStatus.decisionRecording:
        return OrbitBadgeVariant.info;
      case CycleLifecycleStatus.completed:
        return OrbitBadgeVariant.success;
    }
  }
}

/// Meeting cycle model for PGC or MJPAU
class CommitteeCycle {
  const CommitteeCycle({
    required this.id,
    required this.committee,
    required this.cycleCode,
    required this.meetingDate,
    required this.meetingTime,
    required this.venue,
    required this.googleMeetUrl,
    required this.cycleOwner,
    required this.status,
    required this.caseCount,
    required this.agendaStatus,
    required this.paperBundleStatus,
    required this.decisionCompletionStatus,
    this.agendaVersion = 'V01',
    this.paperBundleVersion = 'V01',
    this.chairPerson = 'Prof. Dr. Ahmad Zakaria (Dean)',
    this.secretariat = 'Encik Hafiz bin Yusof (Secretariat Officer)',
    this.hasClash = false,
    this.clashDetails,
  });

  final String id;
  final CommitteeType committee;
  final String cycleCode; // e.g. 'PGC Cycle 09/2026'
  final String meetingDate; // e.g. '28 Sep 2026'
  final String meetingTime; // e.g. '10:00 AM - 1:00 PM'
  final String venue; // e.g. 'OUM Senate Meeting Room / Google Meet'
  final String googleMeetUrl;
  final String cycleOwner;
  final CycleLifecycleStatus status;
  final int caseCount;
  final String agendaStatus; // e.g. 'Agenda Finalised (V01)'
  final String paperBundleStatus; // e.g. 'Bundle Ready (V01)'
  final String decisionCompletionStatus; // e.g. '3 / 4 Decisions Recorded'
  final String agendaVersion;
  final String paperBundleVersion;
  final String chairPerson;
  final String secretariat;
  final bool hasClash;
  final String? clashDetails;

  CommitteeCycle copyWith({
    String? id,
    CommitteeType? committee,
    String? cycleCode,
    String? meetingDate,
    String? meetingTime,
    String? venue,
    String? googleMeetUrl,
    String? cycleOwner,
    CycleLifecycleStatus? status,
    int? caseCount,
    String? agendaStatus,
    String? paperBundleStatus,
    String? decisionCompletionStatus,
    String? agendaVersion,
    String? paperBundleVersion,
    String? chairPerson,
    String? secretariat,
    bool? hasClash,
    String? clashDetails,
  }) {
    return CommitteeCycle(
      id: id ?? this.id,
      committee: committee ?? this.committee,
      cycleCode: cycleCode ?? this.cycleCode,
      meetingDate: meetingDate ?? this.meetingDate,
      meetingTime: meetingTime ?? this.meetingTime,
      venue: venue ?? this.venue,
      googleMeetUrl: googleMeetUrl ?? this.googleMeetUrl,
      cycleOwner: cycleOwner ?? this.cycleOwner,
      status: status ?? this.status,
      caseCount: caseCount ?? this.caseCount,
      agendaStatus: agendaStatus ?? this.agendaStatus,
      paperBundleStatus: paperBundleStatus ?? this.paperBundleStatus,
      decisionCompletionStatus: decisionCompletionStatus ?? this.decisionCompletionStatus,
      agendaVersion: agendaVersion ?? this.agendaVersion,
      paperBundleVersion: paperBundleVersion ?? this.paperBundleVersion,
      chairPerson: chairPerson ?? this.chairPerson,
      secretariat: secretariat ?? this.secretariat,
      hasClash: hasClash ?? this.hasClash,
      clashDetails: clashDetails ?? this.clashDetails,
    );
  }
}

/// Prior version snapshot entry for locked paper version control
class PaperVersionSnapshot {
  const PaperVersionSnapshot({
    required this.version,
    required this.generatedDate,
    required this.finalisedDate,
    required this.finalisedBy,
    required this.summaryChanges,
    required this.contentSummary,
    this.supersededBy,
  });

  final String version; // 'V01', 'V02'
  final String generatedDate;
  final String finalisedDate;
  final String finalisedBy;
  final String summaryChanges;
  final String contentSummary;
  final String? supersededBy;

  String get revisionReason => summaryChanges;
}

/// Formatted committee paper model compiled automatically by Automatic Paper Engine
class CommitteePaper {
  const CommitteePaper({
    required this.caseId,
    required this.candidateName,
    required this.candidateId,
    required this.programme,
    required this.faculty,
    required this.applicationType,
    required this.paperTitle,
    required this.approvedResearchTitle,
    this.previousResearchTitle = '',
    this.previousSupervisor,
    this.previousSupervisorRole,
    this.proposedResearchTitle,
    this.hasTitleAmendment = false,
    this.titleAmendmentJustification,
    this.researchAbstract,
    this.supervisors = const [],
    this.originalSupervisors,
    this.examinerNominees = const [],
    this.assessorProposalPool = const [],
    this.pgcAdditionJustification,
    required this.academicJustification,
    required this.facultyRecommendation,
    required this.administrativeVerification,
    required this.governanceRemarks,
    this.version = 'V01',
    this.status = 'Draft', // 'Draft', 'Ready for Finalisation', 'Finalised', 'Superseded'
    this.publicationState = 'Draft', // 'Draft', 'Published for PGC Pre-Read', 'Circular Resolution Open', 'Circulated'
    required this.generatedDate,
    this.finalisedDate,
    this.finalisedBy,
    this.isLocked = false,
    this.versionHistory = const [],
  });

  final String caseId;
  final String candidateName;
  final String candidateId;
  final String programme;
  final String faculty;
  final String applicationType;
  final String paperTitle;
  final String approvedResearchTitle;
  final String previousResearchTitle;
  final String? previousSupervisor;
  final String? previousSupervisorRole;
  final String? proposedResearchTitle;
  final bool hasTitleAmendment;
  final String? titleAmendmentJustification;
  final String? researchAbstract;
  final List<AcademicSupervisor> supervisors;
  final List<AcademicSupervisor>? originalSupervisors;
  final List<ExaminerNominee> examinerNominees;
  final List<ExaminerNominee> assessorProposalPool;
  final String? pgcAdditionJustification;
  final String academicJustification;
  final String facultyRecommendation;
  final String administrativeVerification;
  final String governanceRemarks;
  final String version;
  final String status;
  final String? publicationState;
  final String generatedDate;
  final String? finalisedDate;
  final String? finalisedBy;
  final bool isLocked;
  final List<PaperVersionSnapshot> versionHistory;

  bool get isPreReadPublished => publicationState == 'Published for PGC Pre-Read';

  String get activeTitle => proposedResearchTitle ?? approvedResearchTitle;

  int get wordCount {
    final title = activeTitle.trim();
    if (title.isEmpty) return 0;
    return title.split(RegExp(r'\s+')).length;
  }

  List<AcademicSupervisor> get candidateProposedSupervisors => originalSupervisors ?? supervisors;
  bool get hasPgcAddedSupervisor => originalSupervisors != null && supervisors.length > originalSupervisors!.length;
  AcademicSupervisor? get pgcAddedSupervisor => hasPgcAddedSupervisor
      ? (supervisors.where((s) => s.appointmentSource == 'PENAMBAHAN PGC').firstOrNull ??
         supervisors.where((s) => originalSupervisors != null && !originalSupervisors!.any((o) => o.name == s.name)).firstOrNull)
      : null;

  bool isSupervisorMain(AcademicSupervisor sup, int index) {
    final isPgr02 = applicationType.contains('PGR02') || paperTitle.toLowerCase().contains('pertukaran');
    if (isPgr02) {
      if (sup.appointmentSource == 'PENAMBAHAN PGC') return false;
      final prevRole = previousSupervisorRole?.toLowerCase() ?? '';
      final title = paperTitle.toLowerCase();
      final isReplacingCoSupervisor = prevRole.contains('bersama') || prevRole.contains('co-') || title.contains('penyelia bersama');
      if (isReplacingCoSupervisor) return false;
      return true; // Default for PGR02 replacing Main Supervisor
    }

    final isPgr01 = applicationType.contains('PGR01') || paperTitle.toLowerCase().contains('pelantikan penyelia');
    if (isPgr01) {
      if (sup.appointmentSource == 'PENAMBAHAN PGC' || index >= 1 || sup.role.toLowerCase().contains('bersama') || sup.role.toLowerCase().contains('co-')) {
        return false;
      }
      return true;
    }

    return sup.isMainSupervisor;
  }

  String resolveSupervisorRole(AcademicSupervisor sup, int index) {
    final main = isSupervisorMain(sup, index);
    return main ? 'PENYELIA UTAMA / SUPERVISOR 1' : 'PENYELIA BERSAMA / CO-SUPERVISOR / SUPERVISOR 2';
  }

  String resolveSupervisorMalayRole(AcademicSupervisor sup, int index) {
    final main = isSupervisorMain(sup, index);
    return main ? 'PENYELIA UTAMA' : 'PENYELIA BERSAMA';
  }

  String resolveSupervisorMalayRoleTitleCase(AcademicSupervisor sup, int index) {
    final main = isSupervisorMain(sup, index);
    return main ? 'Penyelia Utama' : 'Penyelia Bersama';
  }

  String get canonicalPaperTitle {
    final isViva = applicationType.contains('PGR12-2') ||
        applicationType.toLowerCase().contains('viva') ||
        paperTitle.toLowerCase().contains('viva') ||
        paperTitle.toLowerCase().contains('pemeriksa');

    if (isViva) {
      final colonIndex = paperTitle.indexOf(':');
      if (colonIndex != -1) {
        final prefix = paperTitle.substring(0, colonIndex + 1).trim();
        return '$prefix Pelantikan Panel Pemeriksa Viva Voce';
      }
      if (paperTitle.toLowerCase().contains('mjpau')) {
        return 'Kertas Cadangan MJPAU: Pelantikan Panel Pemeriksa Viva Voce';
      }
      return 'Kertas Cadangan Pelantikan Panel Pemeriksa Viva Voce';
    }

    return paperTitle;
  }

  List<ExaminerNominee> get activeExaminers =>
      examinerNominees.where((e) => !e.isNotApplicable).toList();

  ExaminerNominee? get vivaInternalExaminer =>
      activeExaminers.where((e) => !e.isExternal).firstOrNull;

  List<ExaminerNominee> get vivaExternalExaminers =>
      activeExaminers.where((e) => e.isExternal).toList();

  List<ExaminerNominee> get proposedExternalAssessors =>
      assessorProposalPool.isNotEmpty
          ? assessorProposalPool
          : examinerNominees.where((e) => e.isExternal && !e.isNotApplicable).toList();

  ExaminerNominee? get pdInternalAssessor =>
      examinerNominees.where((e) => !e.isExternal && !e.isNotApplicable).firstOrNull;

  CommitteePaper copyWith({
    String? caseId,
    String? candidateName,
    String? candidateId,
    String? programme,
    String? faculty,
    String? applicationType,
    String? paperTitle,
    String? approvedResearchTitle,
    String? previousResearchTitle,
    String? previousSupervisor,
    String? previousSupervisorRole,
    String? proposedResearchTitle,
    bool? hasTitleAmendment,
    String? titleAmendmentJustification,
    String? researchAbstract,
    List<AcademicSupervisor>? supervisors,
    List<AcademicSupervisor>? originalSupervisors,
    List<ExaminerNominee>? examinerNominees,
    List<ExaminerNominee>? assessorProposalPool,
    String? pgcAdditionJustification,
    String? academicJustification,
    String? facultyRecommendation,
    String? administrativeVerification,
    String? governanceRemarks,
    String? version,
    String? status,
    String? publicationState,
    String? generatedDate,
    String? finalisedDate,
    String? finalisedBy,
    bool? isLocked,
    List<PaperVersionSnapshot>? versionHistory,
  }) {
    return CommitteePaper(
      caseId: caseId ?? this.caseId,
      candidateName: candidateName ?? this.candidateName,
      candidateId: candidateId ?? this.candidateId,
      programme: programme ?? this.programme,
      faculty: faculty ?? this.faculty,
      applicationType: applicationType ?? this.applicationType,
      paperTitle: paperTitle ?? this.paperTitle,
      approvedResearchTitle: approvedResearchTitle ?? this.approvedResearchTitle,
      previousResearchTitle: previousResearchTitle ?? this.previousResearchTitle,
      previousSupervisor: previousSupervisor ?? this.previousSupervisor,
      previousSupervisorRole: previousSupervisorRole ?? this.previousSupervisorRole,
      proposedResearchTitle: proposedResearchTitle ?? this.proposedResearchTitle,
      hasTitleAmendment: hasTitleAmendment ?? this.hasTitleAmendment,
      titleAmendmentJustification: titleAmendmentJustification ?? this.titleAmendmentJustification,
      researchAbstract: researchAbstract ?? this.researchAbstract,
      supervisors: supervisors ?? this.supervisors,
      originalSupervisors: originalSupervisors ?? this.originalSupervisors,
      examinerNominees: examinerNominees ?? this.examinerNominees,
      assessorProposalPool: assessorProposalPool ?? this.assessorProposalPool,
      pgcAdditionJustification: pgcAdditionJustification ?? this.pgcAdditionJustification,
      academicJustification: academicJustification ?? this.academicJustification,
      facultyRecommendation: facultyRecommendation ?? this.facultyRecommendation,
      administrativeVerification: administrativeVerification ?? this.administrativeVerification,
      governanceRemarks: governanceRemarks ?? this.governanceRemarks,
      version: version ?? this.version,
      status: status ?? this.status,
      publicationState: publicationState ?? this.publicationState,
      generatedDate: generatedDate ?? this.generatedDate,
      finalisedDate: finalisedDate ?? this.finalisedDate,
      finalisedBy: finalisedBy ?? this.finalisedBy,
      isLocked: isLocked ?? this.isLocked,
      versionHistory: versionHistory ?? this.versionHistory,
    );
  }
}

/// PGC Decision Method supported per Faculty configuration
enum PgcDecisionMethod {
  meeting,
  circularResolution;

  String get label {
    switch (this) {
      case PgcDecisionMethod.meeting:
        return 'Formal PGC Meeting';
      case PgcDecisionMethod.circularResolution:
        return 'PGC Circular Resolution';
    }
  }

  String get shortLabel {
    switch (this) {
      case PgcDecisionMethod.meeting:
        return 'Meeting';
      case PgcDecisionMethod.circularResolution:
        return 'Circular';
    }
  }

  OrbitBadgeVariant get badgeVariant {
    switch (this) {
      case PgcDecisionMethod.meeting:
        return OrbitBadgeVariant.primary;
      case PgcDecisionMethod.circularResolution:
        return OrbitBadgeVariant.violet;
    }
  }
}

/// Helper for resolving PgcDecisionMethod dynamically per Faculty
/// Standardized Faculty naming and helper for ORBIT
class OrbitFaculty {
  static const String foe = 'Faculty of Education (FoE)';
  static const String fbm = 'Faculty of Business and Management (FBM)';
  static const String fssh = 'Faculty of Social Sciences and Humanities (FSSH)';
  static const String ftas = 'Faculty of Technology & Applied Sciences (FTAS)';
  static const String fca = 'Faculty of Computing and Analytics (FCA)';

  static const List<String> allFaculties = [foe, fbm, fssh, ftas, fca];

  static String shortName(String faculty) {
    final f = faculty.toUpperCase();
    if (f.contains('EDUCATION') || f.contains('FOE')) return 'FoE';
    if (f.contains('BUSINESS') || f.contains('FBM')) return 'FBM';
    if (f.contains('SOCIAL') || f.contains('FSSH')) return 'FSSH';
    if (f.contains('TECHNOLOGY') || f.contains('FTAS') || f.contains('APPLIED SCIENCES') || f.contains('FAST')) return 'FTAS';
    if (f.contains('COMPUTING') || f.contains('FCA') || f.contains('ANALYTICS')) return 'FCA';
    return faculty;
  }

  static String fullName(String shortOrPartial) {
    final s = shortOrPartial.toUpperCase();
    if (s == 'FOE' || s.contains('EDUCATION')) return foe;
    if (s == 'FBM' || s.contains('BUSINESS')) return fbm;
    if (s == 'FSSH' || s.contains('SOCIAL')) return fssh;
    if (s == 'FTAS' || s.contains('TECHNOLOGY') || s.contains('APPLIED SCIENCES') || s == 'FAST' || s.contains('FAST')) return ftas;
    if (s == 'FCA' || s.contains('COMPUTING') || s.contains('ANALYTICS')) return fca;
    return shortOrPartial;
  }

  /// Authoritative case-insensitive faculty equivalence matching (handles full name, code, acronym)
  static bool matches(String? facultyA, String? facultyB) {
    if (facultyA == null || facultyB == null) return false;
    final a = facultyA.trim().toUpperCase();
    final b = facultyB.trim().toUpperCase();
    if (a.isEmpty || b.isEmpty) return false;
    if (a == b) return true;
    final shortA = shortName(facultyA).toUpperCase();
    final shortB = shortName(facultyB).toUpperCase();
    return shortA == shortB || a.contains(shortB) || b.contains(shortA);
  }
}

/// Helper for resolving PgcDecisionMethod dynamically per Faculty
class PgcDecisionMethodHelper {
  static PgcDecisionMethod resolveForFaculty(String faculty) {
    final f = faculty.toUpperCase();
    if (f.contains('FTAS') ||
        f.contains('TECHNOLOGY') ||
        f.contains('APPLIED SCIENCES') ||
        f.contains('FCA') ||
        f.contains('COMPUTING') ||
        f.contains('ANALYTICS')) {
      return PgcDecisionMethod.circularResolution;
    }
    return PgcDecisionMethod.meeting;
  }
}

/// Program Director Endorsement Statuses for Governance 005A
enum PdEndorsementStatus {
  awaitingPdEndorsement,
  pdEndorsed,
  pdEndorsedWithComments,
  returnedForAmendment,
  notEndorsed;

  String get label {
    switch (this) {
      case PdEndorsementStatus.awaitingPdEndorsement:
        return 'Awaiting Program Director Endorsement';
      case PdEndorsementStatus.pdEndorsed:
        return 'Program Director Endorsed';
      case PdEndorsementStatus.pdEndorsedWithComments:
        return 'Program Director Endorsed with Comments';
      case PdEndorsementStatus.returnedForAmendment:
        return 'Returned for Amendment';
      case PdEndorsementStatus.notEndorsed:
        return 'Not Endorsed';
    }
  }

  OrbitBadgeVariant get badgeVariant {
    switch (this) {
      case PdEndorsementStatus.awaitingPdEndorsement:
        return OrbitBadgeVariant.warning;
      case PdEndorsementStatus.pdEndorsed:
        return OrbitBadgeVariant.success;
      case PdEndorsementStatus.pdEndorsedWithComments:
        return OrbitBadgeVariant.info;
      case PdEndorsementStatus.returnedForAmendment:
        return OrbitBadgeVariant.critical;
      case PdEndorsementStatus.notEndorsed:
        return OrbitBadgeVariant.critical;
    }
  }

  bool get isEndorsed =>
      this == PdEndorsementStatus.pdEndorsed ||
      this == PdEndorsementStatus.pdEndorsedWithComments;
}

/// Immutable record of Program Director Review and Endorsement
class ProgramDirectorEndorsementRecord {
  const ProgramDirectorEndorsementRecord({
    required this.endorserName,
    required this.endorserRole,
    required this.programme,
    required this.faculty,
    required this.endorsedAt,
    required this.status,
    this.comments,
    this.isAlternateEndorsement = false,
    this.originalProgramDirector,
    this.conflictReason,
    this.alternateAuthority,
    this.auditEntry,
  });

  final String endorserName;
  final String endorserRole;
  final String programme;
  final String faculty;
  final String endorsedAt;
  final PdEndorsementStatus status;
  final String? comments;
  final bool isAlternateEndorsement;
  final String? originalProgramDirector;
  final String? conflictReason;
  final String? alternateAuthority;
  final String? auditEntry;

  bool get isEndorsed => status.isEndorsed;

  ProgramDirectorEndorsementRecord copyWith({
    String? endorserName,
    String? endorserRole,
    String? programme,
    String? faculty,
    String? endorsedAt,
    PdEndorsementStatus? status,
    String? comments,
    bool? isAlternateEndorsement,
    String? originalProgramDirector,
    String? conflictReason,
    String? alternateAuthority,
    String? auditEntry,
  }) {
    return ProgramDirectorEndorsementRecord(
      endorserName: endorserName ?? this.endorserName,
      endorserRole: endorserRole ?? this.endorserRole,
      programme: programme ?? this.programme,
      faculty: faculty ?? this.faculty,
      endorsedAt: endorsedAt ?? this.endorsedAt,
      status: status ?? this.status,
      comments: comments ?? this.comments,
      isAlternateEndorsement: isAlternateEndorsement ?? this.isAlternateEndorsement,
      originalProgramDirector: originalProgramDirector ?? this.originalProgramDirector,
      conflictReason: conflictReason ?? this.conflictReason,
      alternateAuthority: alternateAuthority ?? this.alternateAuthority,
      auditEntry: auditEntry ?? this.auditEntry,
    );
  }
}

/// Program Director Application-Specific Review Criteria Model
class PdReviewCriteria {
  const PdReviewCriteria({
    required this.key,
    required this.title,
    required this.description,
    this.isMandatory = true,
  });

  final String key;
  final String title;
  final String description;
  final bool isMandatory;
}

/// Resolves application-specific Program Director review criteria
class PdReviewCriteriaHelper {
  static List<PdReviewCriteria> getCriteriaForApplication(String applicationType) {
    final appUpper = applicationType.toUpperCase();
    if (appUpper.contains('PGR01') || appUpper.contains('SUPERVISOR NOMINATION')) {
      return const [
        PdReviewCriteria(
          key: 'supervisorSuitability',
          title: 'Proposed Supervisor Suitability',
          description: 'Evaluates nominee academic standing, qualifications (PhD/equivalent), and field alignment.',
        ),
        PdReviewCriteria(
          key: 'expertiseAlignment',
          title: 'Expertise Alignment',
          description: 'Nominee research portfolio and subject matter expertise match candidate proposal area.',
        ),
        PdReviewCriteria(
          key: 'appointmentStatus',
          title: 'Internal / External Appointment Arrangement',
          description: 'Internal staff load confirmed or external co-supervisory appointment institutional arrangements in order.',
        ),
        PdReviewCriteria(
          key: 'supportingCv',
          title: 'Supporting Academic CV Verification',
          description: 'Complete academic CV attached with relevant publications and supervision history.',
        ),
      ];
    } else if (appUpper.contains('PGR02') || appUpper.contains('CHANGE OF SUPERVISOR')) {
      return const [
        PdReviewCriteria(
          key: 'changeJustification',
          title: 'Justification for Supervisor Change',
          description: 'Valid academic or administrative grounds established for reallocating supervision.',
        ),
        PdReviewCriteria(
          key: 'replacementSuitability',
          title: 'Proposed Replacement Suitability',
          description: 'Incoming supervisor possesses adequate subject knowledge to guide ongoing research.',
        ),
        PdReviewCriteria(
          key: 'supervisionContinuity',
          title: 'Supervision Continuity Plan',
          description: 'Handover arrangement and remaining candidature timeline are viable.',
        ),
        PdReviewCriteria(
          key: 'conflictConsiderations',
          title: 'Conflict & Independence Review',
          description: 'No academic or personal conflict between candidate and incoming supervisor.',
        ),
      ];
    } else if (appUpper.contains('PGR12-1') || appUpper.contains('PROPOSAL DEFENCE')) {
      return const [
        PdReviewCriteria(
          key: 'proposalReadiness',
          title: 'Proposal Readiness & Milestones',
          description: 'Full research proposal drafted, coursework passed, and proposal defence criteria met.',
        ),
        PdReviewCriteria(
          key: 'assessorSuitability',
          title: 'Proposed Assessor Panel Suitability',
          description: 'Nominated internal/external assessors meet faculty expertise and independence standards.',
        ),
        PdReviewCriteria(
          key: 'supervisorEndorsementCheck',
          title: 'Upstream Supervisor Endorsement',
          description: 'Main supervisor endorsement verified and documented prior to PD review.',
        ),
      ];
    } else if (appUpper.contains('PGR12-2') || appUpper.contains('VIVA VOCE') || appUpper.contains('EXAMINER')) {
      return const [
        PdReviewCriteria(
          key: 'thesisReadiness',
          title: 'Thesis Submission & Viva Readiness',
          description: 'Complete thesis submitted with similarity index verification and supervisor sign-off.',
        ),
        PdReviewCriteria(
          key: 'examinerSuitability',
          title: 'Proposed Examiner Panel Suitability',
          description: 'Internal and external examiners meet seniority, field match, and neutrality criteria.',
        ),
        PdReviewCriteria(
          key: 'supervisorEndorsementCheck',
          title: 'Upstream Supervisor Endorsement',
          description: 'Main supervisor endorsement verified and documented prior to PD review.',
        ),
      ];
    } else {
      return const [
        PdReviewCriteria(
          key: 'generalSuitability',
          title: 'Academic & Programme Compliance',
          description: 'Application complies with faculty postgraduate academic regulations and standards.',
        ),
        PdReviewCriteria(
          key: 'panelAlignment',
          title: 'Panel / Resource Alignment',
          description: 'Nominated academic personnel and programme resources are appropriate.',
        ),
      ];
    }
  }
}

/// OUMGC Verification Item for Configurable Verification Framework
class OumgcVerificationItem {
  const OumgcVerificationItem({
    required this.categoryCode,
    required this.categoryTitle,
    required this.key,
    required this.title,
    required this.description,
    this.isApplicable = true,
    this.isBlocking = true,
  });

  final String categoryCode;
  final String categoryTitle;
  final String key;
  final String title;
  final String description;
  final bool isApplicable;
  final bool isBlocking;
}

/// Resolves application-specific OUMGC Verification Checkpoints across 6 categories (A-F)
class OumgcVerificationFrameworkHelper {
  static List<OumgcVerificationItem> getVerificationItems(
    GovernanceCase c, {
    int? configuredSupervisorCapacityLimit,
  }) {
    final appUpper = c.applicationType.toUpperCase();
    final isNomination = appUpper.contains('SUPERVISOR') ||
        appUpper.contains('EXAMINER') ||
        appUpper.contains('ASSESSOR') ||
        appUpper.contains('PGR01') ||
        appUpper.contains('PGR02') ||
        appUpper.contains('PGR12');

    final isNewOrAmendedTitle = c.isNewOrAmendedTitle;

    String workloadDesc;
    if (configuredSupervisorCapacityLimit != null) {
      workloadDesc = 'Evaluated against approved institutional policy cap (≤ $configuredSupervisorCapacityLimit active primary supervisions).';
    } else {
      workloadDesc = 'Workload information displayed for institutional context (no numerical limit configured).';
    }

    return [
      // Category A: Application Requirements
      OumgcVerificationItem(
        categoryCode: 'A',
        categoryTitle: 'A. Application Requirements',
        key: 'catA_formType',
        title: 'Application / Form Type & Reference',
        description: 'Correct postgraduate application form (${c.applicationType}) with valid case reference ${c.orbitCaseRef}.',
      ),
      OumgcVerificationItem(
        categoryCode: 'A',
        categoryTitle: 'A. Application Requirements',
        key: 'catA_upstreamEndorsements',
        title: 'Mandatory Upstream Endorsements',
        description: 'Supervisor endorsement (where applicable) and Program Director endorsement completed.',
      ),
      OumgcVerificationItem(
        categoryCode: 'A',
        categoryTitle: 'A. Application Requirements',
        key: 'catA_supportingDocs',
        title: 'Required Supporting Documentation',
        description: 'All mandatory student submissions and proposal/thesis documents uploaded.',
      ),

      // Category B: Appointment / Nomination Requirements (where applicable)
      if (isNomination) ...[
        OumgcVerificationItem(
          categoryCode: 'B',
          categoryTitle: 'B. Appointment / Nomination Requirements',
          key: 'catB_nomineeDetails',
          title: 'Nominee Details & Status',
          description: 'Full nominee details, institution, and internal/external status recorded.',
        ),
        OumgcVerificationItem(
          categoryCode: 'B',
          categoryTitle: 'B. Appointment / Nomination Requirements',
          key: 'catB_credentialsCv',
          title: 'Academic Credentials & CV Verification',
          description: 'Academic credentials verified and supporting CV attached.',
        ),
        OumgcVerificationItem(
          categoryCode: 'B',
          categoryTitle: 'B. Appointment / Nomination Requirements',
          key: 'catB_supervisorCapacity',
          title: 'Supervisor Workload / Capacity Check',
          description: workloadDesc,
          isBlocking: configuredSupervisorCapacityLimit != null,
        ),
      ],

      // Category C: Governance & Integrity
      OumgcVerificationItem(
        categoryCode: 'C',
        categoryTitle: 'C. Governance & Integrity',
        key: 'catC_conflictChecks',
        title: 'Conflict of Interest (COI) & Independence Clearances',
        description: 'COI declarations verified clear; self-endorsement prohibited and alternate routing confirmed if conflicted.',
      ),
      OumgcVerificationItem(
        categoryCode: 'C',
        categoryTitle: 'C. Governance & Integrity',
        key: 'catC_institutionalEndorsements',
        title: 'Institutional Endorsement & Governance Conformance',
        description: 'All statutory faculty and institutional endorsement pathways satisfied.',
      ),

      // Category D: Candidate / Research Requirements
      OumgcVerificationItem(
        categoryCode: 'D',
        categoryTitle: 'D. Candidate / Research Requirements',
        key: 'catD_candidatureEligibility',
        title: 'Programme & Candidature Eligibility',
        description: 'Candidate enrolment active, fee/registration clear, and pre-requisite progression milestones satisfied.',
      ),
      if (isNewOrAmendedTitle)
        OumgcVerificationItem(
          categoryCode: 'D',
          categoryTitle: 'D. Candidate / Research Requirements',
          key: 'catD_titleRuleValidation',
          title: '16-Word Research Title Rule (New / Amended Title)',
          description: 'New or amended research title verified compliant with 16-word maximum limit.',
        ),

      // Category E: Committee Readiness
      OumgcVerificationItem(
        categoryCode: 'E',
        categoryTitle: 'E. Committee Readiness',
        key: 'catE_facultyProgrammeRouting',
        title: 'Faculty & Programme Staging Routing',
        description: 'Accurate faculty (${c.facultyShort}) and deliberation mode (${c.decisionMethod.label}) assigned.',
      ),
      OumgcVerificationItem(
        categoryCode: 'E',
        categoryTitle: 'E. Committee Readiness',
        key: 'catE_committeePaperGeneration',
        title: 'PGC Committee Paper Data Completeness',
        description: 'Sufficient information available for canonical PGC paper generation and evidence presentation.',
      ),

      // Category F: Administrative Completeness
      OumgcVerificationItem(
        categoryCode: 'F',
        categoryTitle: 'F. Administrative Completeness',
        key: 'catF_mandatoryFields',
        title: 'Mandatory Fields & Version Integrity',
        description: 'All mandatory form fields completed and working document version verified.',
      ),
      OumgcVerificationItem(
        categoryCode: 'F',
        categoryTitle: 'F. Administrative Completeness',
        key: 'catF_clarificationsClosed',
        title: 'Clarification Items Closed & Record Complete',
        description: 'Any previous administrative queries resolved and case ready for final committee staging.',
      ),
    ];
  }
}

/// OUMGC Administrative Verification Statuses
enum OumgcVerificationStatus {
  awaitingOumgcVerification,
  verificationInProgress,
  returnedForClarification,
  verifiedReadyForPgc;

  String get label {
    switch (this) {
      case OumgcVerificationStatus.awaitingOumgcVerification:
        return 'Awaiting OUMGC Verification';
      case OumgcVerificationStatus.verificationInProgress:
        return 'Verification in Progress';
      case OumgcVerificationStatus.returnedForClarification:
        return 'Returned for Clarification';
      case OumgcVerificationStatus.verifiedReadyForPgc:
        return 'OUMGC Verified — Ready for PGC';
    }
  }

  OrbitBadgeVariant get badgeVariant {
    switch (this) {
      case OumgcVerificationStatus.awaitingOumgcVerification:
        return OrbitBadgeVariant.warning;
      case OumgcVerificationStatus.verificationInProgress:
        return OrbitBadgeVariant.info;
      case OumgcVerificationStatus.returnedForClarification:
        return OrbitBadgeVariant.critical;
      case OumgcVerificationStatus.verifiedReadyForPgc:
        return OrbitBadgeVariant.success;
    }
  }

  bool get isVerified => this == OumgcVerificationStatus.verifiedReadyForPgc;
}

/// Official 6-point OUMGC Administrative Verification Record
class OumgcVerificationRecord {
  const OumgcVerificationRecord({
    required this.verifierName,
    required this.verifiedAt,
    required this.status,
    this.notes,
    this.checksCompleted = const {
      'formType': true,
      'supportingDocuments': true,
      'supervisoryLoad': true,
      'conflictChecks': true,
      'continuityCheck': true,
      'dataCompleteness': true,
    },
    this.isReadyForPgc = false,
  });

  final String verifierName;
  final String verifiedAt;
  final String? notes;
  final OumgcVerificationStatus status;
  final Map<String, bool> checksCompleted;
  final bool isReadyForPgc;

  bool get allChecksSatisfied =>
      checksCompleted.values.isNotEmpty &&
      checksCompleted.values.every((checked) => checked == true);

  OumgcVerificationRecord copyWith({
    String? verifierName,
    String? verifiedAt,
    OumgcVerificationStatus? status,
    String? notes,
    Map<String, bool>? checksCompleted,
    bool? isReadyForPgc,
  }) {
    return OumgcVerificationRecord(
      verifierName: verifierName ?? this.verifierName,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      checksCompleted: checksCompleted ?? this.checksCompleted,
      isReadyForPgc: isReadyForPgc ?? this.isReadyForPgc,
    );
  }
}

/// Aggregated PGC Summary per Faculty for Landing Cards
class FacultyPgcSummary {
  const FacultyPgcSummary({
    required this.faculty,
    required this.facultyShort,
    required this.decisionMethod,
    required this.cycleCode,
    this.awaitingPdEndorsementCount = 0,
    this.awaitingOumgcVerificationCount = 0,
    this.readyForPgcCount = 0,
    this.publishedOrCirculatedCount = 0,
    this.decisionPendingCount = 0,
    this.decisionRecordedCount = 0,
    this.readyForMjpauCount = 0,
  });

  final String faculty;
  final String facultyShort;
  final PgcDecisionMethod decisionMethod;
  final String cycleCode;
  final int awaitingPdEndorsementCount;
  final int awaitingOumgcVerificationCount;
  final int readyForPgcCount;
  final int publishedOrCirculatedCount;
  final int decisionPendingCount;
  final int decisionRecordedCount;
  final int readyForMjpauCount;

  int get readyForStagingCount => readyForPgcCount;
  int get decisionInProgressCount => decisionPendingCount;

  int get totalActionable =>
      awaitingPdEndorsementCount +
      awaitingOumgcVerificationCount +
      readyForPgcCount +
      publishedOrCirculatedCount +
      decisionPendingCount;

  int get totalOperationalCases =>
      awaitingPdEndorsementCount +
      awaitingOumgcVerificationCount +
      readyForPgcCount +
      publishedOrCirculatedCount +
      decisionPendingCount +
      decisionRecordedCount +
      readyForMjpauCount;

  int get totalCases => totalOperationalCases;
}

/// Helper for meeting sequences and standardized meeting formatting
class GovernanceMeetingHelper {
  /// Extracts the canonical cycle key (e.g. "09/2026") from any presentation string or identifier
  /// Handles "PGC Cycle 09/2026", "MJPAU Cycle 09/2026", "Bil. 09/2026", "09/2026", "9/2026", "pgc_09_2026", etc.
  static String normalizeCycle(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final s = raw.trim();
    final cycleRegex = RegExp(r'(\d{1,2})[/\-_](\d{4})');
    final match = cycleRegex.firstMatch(s);
    if (match != null) {
      final month = match.group(1)!.padLeft(2, '0');
      final year = match.group(2)!;
      return '$month/$year';
    }
    return s;
  }

  /// Extracts or standardizes a meeting sequence string like "Bil. 09/2026"
  /// Handles "PGC Cycle 09/2026", "MJPAU Cycle 09/2026", "Bil. 09/2026", "09/2026", etc.
  static String formatMeetingNumber(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return 'Bil. 01/2026';
    final norm = normalizeCycle(s);
    if (norm.isNotEmpty && norm.contains('/')) {
      return 'Bil. $norm';
    }
    if (s.startsWith('Bil. ')) return s;
    return s.startsWith('Bil.') ? s : 'Bil. $s';
  }

  /// Formats user-facing meeting title, e.g. "PGC Meeting Bil. 09/2026" or "MJPAU Meeting Bil. 09/2026"
  static String formatMeetingTitle(CommitteeType committee, String raw) {
    final num = formatMeetingNumber(raw);
    final commStr = committee == CommitteeType.pgc ? 'PGC' : 'MJPAU';
    return '$commStr Meeting $num';
  }

  /// Formats official faculty paper reference, e.g. "KERTAS MJPAU FoE BIL. 09/2026"
  static String formatFacultyPaperReference(String rawMeeting, {String? facultyCode}) {
    final num = formatMeetingNumber(rawMeeting).toUpperCase();
    if (facultyCode != null && facultyCode.trim().isNotEmpty) {
      final code = OrbitFaculty.shortName(facultyCode);
      return 'KERTAS MJPAU $code $num';
    }
    return 'KERTAS MJPAU $num';
  }

  /// Formats official PGC faculty paper reference, e.g. "KERTAS PGC FoE BIL. 09/2026"
  static String formatPgcPaperReference(String rawMeeting, {String? facultyCode}) {
    final num = formatMeetingNumber(rawMeeting).toUpperCase();
    if (facultyCode != null && facultyCode.trim().isNotEmpty) {
      final code = OrbitFaculty.shortName(facultyCode);
      return 'KERTAS PGC $code $num';
    }
    return 'KERTAS PGC $num';
  }
}

/// Aggregated MJPAU Summary per Faculty for Meeting Overview Cards
class FacultyMjpauSummary {
  const FacultyMjpauSummary({
    required this.faculty,
    required this.facultyShort,
    required this.mjpauMeetingRef,
    required this.paperReference,
    this.eligibleCasesCount = 0,
    this.selectedCasesCount = 0,
    this.paperVersion = 'V01',
    this.paperStatus = 'Draft',
    this.lastUpdated = 'Today',
    this.submissionStatus = 'Not Submitted',
    this.decisionStatus = 'Pending Deliberation',
    this.submittedTimestamp,
    this.stageCounts = const {},
  });

  final String faculty;
  final String facultyShort;
  final String mjpauMeetingRef;
  final String paperReference;
  final int eligibleCasesCount;
  final int selectedCasesCount;
  final String paperVersion;
  final String paperStatus;
  final String lastUpdated;
  final String submissionStatus;
  final String decisionStatus;
  final String? submittedTimestamp;
  final Map<String, int> stageCounts;

  bool get hasCases => selectedCasesCount > 0 || eligibleCasesCount > 0;
  bool get hasZeroCases => selectedCasesCount == 0 && eligibleCasesCount == 0;
  bool get isConcluded =>
      selectedCasesCount > 0 &&
      decisionStatus == 'Decisions Recorded' &&
      (stageCounts['Decision Pending'] ?? 0) == 0 &&
      (stageCounts['Submitted'] ?? 0) == 0 &&
      (stageCounts['Paper Preparation'] ?? 0) == 0;
  bool get isSubmitted =>
      isConcluded ||
      ((submissionStatus == 'Submitted to Secretariat' ||
              submissionStatus == 'Submitted' ||
              submissionStatus.startsWith('Approved by MJPAU') ||
              paperStatus == 'Submitted' ||
              paperStatus == 'Approved & Locked') &&
          !submissionStatus.toLowerCase().startsWith('not'));
  bool get isReadyToSubmit => selectedCasesCount > 0 && !isSubmitted && !isConcluded;

  int get totalCases => selectedCasesCount;
}

/// Seven Canonical Faculty Workspace Operational Lifecycle Stages
enum FacultyWorkspaceStage {
  awaitingProgramDirector,
  oumgcVerification,
  readyForStaging,
  publishedOrCirculated,
  decisionInProgress,
  decisionRecorded,
  readyForMjpau;

  String get label {
    switch (this) {
      case FacultyWorkspaceStage.awaitingProgramDirector:
        return 'Awaiting Program Director';
      case FacultyWorkspaceStage.oumgcVerification:
        return 'OUMGC Verification';
      case FacultyWorkspaceStage.readyForStaging:
        return 'Ready for Staging';
      case FacultyWorkspaceStage.publishedOrCirculated:
        return 'Published / Circulated';
      case FacultyWorkspaceStage.decisionInProgress:
        return 'Decision in Progress';
      case FacultyWorkspaceStage.decisionRecorded:
        return 'Decision Recorded';
      case FacultyWorkspaceStage.readyForMjpau:
        return 'Ready for MJPAU';
    }
  }
}

/// Helper to map tabs and resolve operational lifecycle stage and liquid audit visibility for any GovernanceCase
class FacultyWorkspaceStageHelper {
  static FacultyWorkspaceStage fromTabName(String tabName) {
    switch (tabName) {
      case 'Awaiting Program Director':
        return FacultyWorkspaceStage.awaitingProgramDirector;
      case 'OUMGC Verification':
        return FacultyWorkspaceStage.oumgcVerification;
      case 'Ready for Staging':
        return FacultyWorkspaceStage.readyForStaging;
      case 'Published / Circulated':
      case 'Published to PGC Member':
      case 'Published to PGC Members':
      case 'published':
        return FacultyWorkspaceStage.publishedOrCirculated;
      case 'Decision in Progress':
        return FacultyWorkspaceStage.decisionInProgress;
      case 'Decision Recorded':
        return FacultyWorkspaceStage.decisionRecorded;
      case 'Ready for MJPAU':
        return FacultyWorkspaceStage.readyForMjpau;
      default:
        return FacultyWorkspaceStage.readyForStaging;
    }
  }

  /// Checks if the case has a recorded PGC decision or subsequent disposition for liquid audit visibility
  static bool hasPgcDecisionRecorded(GovernanceCase c) {
    // Canonical Business Rule: A modern case cannot hold a recorded PGC decision
    // while upstream Program Director endorsement, OUMGC verification, or panel nomination is incomplete.
    if (!c.isGrandfatheredLegacyCase &&
        (!c.isPdEndorsed ||
            !c.isOumgcVerified ||
            !c.hasSufficientAssessorNominees ||
            c.hasMissingPanelNominees)) {
      return false;
    }

    final hasDownstreamMjpauArtifact = c.mjpauDecisionSnapshot != null ||
        c.mjpauMinutesRecord != null ||
        c.operationalHandoff != null ||
        c.stage == GovernanceStage.mjpauScheduled ||
        c.stage == GovernanceStage.mjpauDecisionPending ||
        c.stage == GovernanceStage.mjpauApprovedAwaitingExecution;

    if (hasDownstreamMjpauArtifact) {
      return true;
    }

    if (c.pgcOutcome != PgcDeliberationOutcome.pending) return true;
    if (c.pgcDecisionSnapshot != null && c.pgcDecisionSnapshot!.decision.isNotEmpty) return true;
    if (c.stage == GovernanceStage.readyForMjpau) {
      return true;
    }
    return false;
  }

  /// Resolves the case's current operational lifecycle stage
  static FacultyWorkspaceStage resolveStage(GovernanceCase c) {
    // Upstream Gate 0: Sazrin hard-guard while OUMGC verification is incomplete
    if ((c.id == 'APP-2026-SAZRIN-PGR12-1' ||
            c.candidateId == 'CGS-2026-PROP' ||
            c.candidateName.toLowerCase().contains('sazrin') ||
            c.id.contains('SAZRIN')) &&
        (!c.isOumgcVerified || !c.isReadyForPgcStaging)) {
      return FacultyWorkspaceStage.oumgcVerification;
    }

    // Canonical Upstream Gates (evaluated BEFORE PGC decision / MJPAU gateway for all non-legacy cases):
    if (!c.isGrandfatheredLegacyCase) {
      if (!c.isPdEndorsed) {
        return FacultyWorkspaceStage.awaitingProgramDirector;
      }
      if (!c.isOumgcVerified || !c.isReadyForPgcStaging) {
        return FacultyWorkspaceStage.oumgcVerification;
      }
    }

    // 1. Ready for MJPAU Intake Gateway (Strict positive evidence: PGC approved/endorsed, unassigned to MJPAU cycle, not downstream)
    if (c.isEligibleForMjpauGateway) {
      return FacultyWorkspaceStage.readyForMjpau;
    }

    // 2. Final PGC Decision Recorded / Non-Progressing / Historical Audit (deliberation recorded, locked snapshot, or downstream)
    if (hasPgcDecisionRecorded(c)) {
      return FacultyWorkspaceStage.decisionRecorded;
    }

    // 3. Decision in Progress (active deliberation or pgc decision pending)
    if (c.stage == GovernanceStage.pgcDecisionPending) {
      return FacultyWorkspaceStage.decisionInProgress;
    }

    // 4. Published / Circulated (currently published for pre-read or circular open, pending deliberation)
    if (c.paper.publicationState == 'Published for PGC Pre-Read' ||
        c.paper.publicationState == 'Circular Resolution Open' ||
        c.paper.publicationState == 'Circulated' ||
        (c.circularResolution != null && !c.circularResolution!.isClosed)) {
      return FacultyWorkspaceStage.publishedOrCirculated;
    }

    // 5. Ready for Staging (PD Endorsed + OUMGC Verified, OR legacy scheduled/staged case awaiting publication/circular)
    return FacultyWorkspaceStage.readyForStaging;
  }

  /// Resolves the PGC Readiness badge label
  static String resolvePgcReadinessBadge(GovernanceCase c) {
    if (c.isGrandfatheredLegacyCase) return 'Legacy PGC';
    if (c.isReadyForPgcStaging) return 'Ready for Staging ✅';
    return 'Upstream Gates Pending ⏳';
  }
}

/// Four Official Circular Voting Options
enum CircularVoteOption {
  agree,
  agreeWithAmendment,
  disagree,
  abstain;

  String get label {
    switch (this) {
      case CircularVoteOption.agree:
        return 'Agree';
      case CircularVoteOption.agreeWithAmendment:
        return 'Agree with Amendment';
      case CircularVoteOption.disagree:
        return 'Disagree';
      case CircularVoteOption.abstain:
        return 'Abstain';
    }
  }

  String get labelMalay {
    switch (this) {
      case CircularVoteOption.agree:
        return 'Setuju';
      case CircularVoteOption.agreeWithAmendment:
        return 'Setuju dengan Pindaan';
      case CircularVoteOption.disagree:
        return 'Tidak Setuju';
      case CircularVoteOption.abstain:
        return 'Berkecuali';
    }
  }

  String get malayLabel => labelMalay;

  bool get isSupport =>
      this == CircularVoteOption.agree || this == CircularVoteOption.agreeWithAmendment;

  bool get requiresComment =>
      this == CircularVoteOption.agreeWithAmendment || this == CircularVoteOption.disagree;

  String get commentFieldLabel {
    switch (this) {
      case CircularVoteOption.agreeWithAmendment:
        return 'Proposed Amendment / Condition';
      case CircularVoteOption.disagree:
        return 'Reason for Disagreement';
      default:
        return 'Optional Comments';
    }
  }

  static CircularVoteOption? fromString(String? val) {
    if (val == null) return null;
    final v = val.toLowerCase().trim();
    if (v.contains('amendment') || v.contains('pindaan')) return CircularVoteOption.agreeWithAmendment;
    if (v.contains('disagree') || v.contains('tidak setuju')) return CircularVoteOption.disagree;
    if (v.contains('abstain') || v.contains('berkecuali')) return CircularVoteOption.abstain;
    if (v.contains('agree') || v.contains('setuju')) return CircularVoteOption.agree;
    return null;
  }
}

/// Circular Resolution Lifecycle & Outcome Statuses
enum CircularResolutionStatus {
  votingInProgress,
  participationThresholdNotAchieved,
  supportThresholdNotAchieved,
  thresholdAchievedPendingChair,
  supportedWithAmendmentPendingChair,
  confirmed,
  reCirculationRequired,
  referredToMeeting;

  String get label {
    switch (this) {
      case CircularResolutionStatus.votingInProgress:
        return 'Voting in Progress';
      case CircularResolutionStatus.participationThresholdNotAchieved:
        return 'Participation Threshold Not Achieved';
      case CircularResolutionStatus.supportThresholdNotAchieved:
        return 'Support Threshold Not Achieved';
      case CircularResolutionStatus.thresholdAchievedPendingChair:
        return 'Threshold Achieved — Pending Chair Confirmation';
      case CircularResolutionStatus.supportedWithAmendmentPendingChair:
        return 'Supported with Amendment — Pending Chair Confirmation';
      case CircularResolutionStatus.confirmed:
        return 'Confirmed';
      case CircularResolutionStatus.reCirculationRequired:
        return 'Re-Circulation Required';
      case CircularResolutionStatus.referredToMeeting:
        return 'Refer to PGC Meeting';
    }
  }

  OrbitBadgeVariant get badgeVariant {
    switch (this) {
      case CircularResolutionStatus.votingInProgress:
        return OrbitBadgeVariant.secondary;
      case CircularResolutionStatus.participationThresholdNotAchieved:
      case CircularResolutionStatus.supportThresholdNotAchieved:
        return OrbitBadgeVariant.warning;
      case CircularResolutionStatus.thresholdAchievedPendingChair:
        return OrbitBadgeVariant.primary;
      case CircularResolutionStatus.supportedWithAmendmentPendingChair:
        return OrbitBadgeVariant.warning;
      case CircularResolutionStatus.confirmed:
        return OrbitBadgeVariant.success;
      case CircularResolutionStatus.reCirculationRequired:
      case CircularResolutionStatus.referredToMeeting:
        return OrbitBadgeVariant.critical;
    }
  }
}

/// Amendment Classification by Dean / Chair
enum AmendmentClassification {
  minor,
  material;

  String get label {
    switch (this) {
      case AmendmentClassification.minor:
        return 'Minor / Administrative Amendment';
      case AmendmentClassification.material:
        return 'Material Amendment';
    }
  }
}

/// Circular vote cast by an eligible PGC member
class CircularVoteRecord {
  const CircularVoteRecord({
    required this.memberId,
    required this.memberName,
    required this.memberRole,
    this.voteOption,
    this.comment,
    this.timestamp,
    this.isRecused = false,
    this.recusalReason,
  });

  final String memberId;
  final String memberName;
  final String memberRole;
  final CircularVoteOption? voteOption;
  final String? comment;
  final String? timestamp;
  final bool isRecused;
  final String? recusalReason;

  bool get hasVoted => voteOption != null && !isRecused;

  CircularVoteRecord copyWith({
    String? memberId,
    String? memberName,
    String? memberRole,
    CircularVoteOption? voteOption,
    String? comment,
    String? timestamp,
    bool? isRecused,
    String? recusalReason,
  }) {
    return CircularVoteRecord(
      memberId: memberId ?? this.memberId,
      memberName: memberName ?? this.memberName,
      memberRole: memberRole ?? this.memberRole,
      voteOption: voteOption ?? this.voteOption,
      comment: comment ?? this.comment,
      timestamp: timestamp ?? this.timestamp,
      isRecused: isRecused ?? this.isRecused,
      recusalReason: recusalReason ?? this.recusalReason,
    );
  }
}

/// Immutable audit record for vote revision before closure
class CircularVoteRevisionRecord {
  const CircularVoteRevisionRecord({
    required this.memberId,
    required this.memberName,
    required this.previousVoteOption,
    this.previousComment,
    required this.newVoteOption,
    this.newComment,
    required this.timestamp,
  });

  final String memberId;
  final String memberName;
  final CircularVoteOption previousVoteOption;
  final String? previousComment;
  final CircularVoteOption newVoteOption;
  final String? newComment;
  final String timestamp;
}

/// Encapsulates case-level Circular Resolution state and dynamic threshold evaluation
class CircularResolutionState {
  const CircularResolutionState({
    required this.caseId,
    required this.cycleCode,
    required this.votingOpenedAt,
    required this.votingDeadline,
    this.votingClosedAt,
    this.isClosed = false,
    this.votes = const [],
    this.revisionHistory = const [],
    this.amendmentClassification,
    this.chairNotes,
    this.chairConfirmedAt,
    this.chairConfirmedBy,
    this.resolutionStatus,
  });

  final String caseId;
  final String cycleCode;
  final String votingOpenedAt;
  final String votingDeadline;
  final String? votingClosedAt;
  final bool isClosed;
  final List<CircularVoteRecord> votes;
  final List<CircularVoteRevisionRecord> revisionHistory;
  final AmendmentClassification? amendmentClassification;
  final String? chairNotes;
  final String? chairConfirmedAt;
  final String? chairConfirmedBy;
  final CircularResolutionStatus? resolutionStatus;

  int get totalMembersCount => votes.length;
  int get recusedCount => votes.where((v) => v.isRecused).length;
  int get eligibleVoterCount => totalMembersCount - recusedCount;
  int get responseCount => votes.where((v) => v.hasVoted).length;
  int get nonResponseCount => eligibleVoterCount - responseCount;

  int get agreeCount => votes.where((v) => v.hasVoted && v.voteOption == CircularVoteOption.agree).length;
  int get agreeWithAmendmentCount => votes.where((v) => v.hasVoted && v.voteOption == CircularVoteOption.agreeWithAmendment).length;
  int get disagreeCount => votes.where((v) => v.hasVoted && v.voteOption == CircularVoteOption.disagree).length;
  int get abstainCount => votes.where((v) => v.hasVoted && v.voteOption == CircularVoteOption.abstain).length;

  int get supportCount => agreeCount + agreeWithAmendmentCount;

  double get participationPercentage =>
      eligibleVoterCount > 0 ? (responseCount / eligibleVoterCount) * 100.0 : 0.0;

  double get supportPercentage =>
      eligibleVoterCount > 0 ? (supportCount / eligibleVoterCount) * 100.0 : 0.0;

  // At least 75% response of eligible members
  int get requiredResponsesCount => (eligibleVoterCount * 0.75).ceil();
  bool get isParticipationThresholdMet =>
      eligibleVoterCount > 0 && responseCount >= requiredResponsesCount;

  // Strictly exceeds 50% of ALL eligible members
  int get requiredSupportCount => (eligibleVoterCount / 2).floor() + 1;
  bool get isSupportThresholdMet =>
      eligibleVoterCount > 0 && supportCount > (eligibleVoterCount / 2.0);

  CircularResolutionStatus get computedStatus {
    if (resolutionStatus != null) return resolutionStatus!;
    if (chairConfirmedAt != null) return CircularResolutionStatus.confirmed;

    if (isParticipationThresholdMet && isSupportThresholdMet) {
      if (agreeWithAmendmentCount > 0) {
        return CircularResolutionStatus.supportedWithAmendmentPendingChair;
      }
      return CircularResolutionStatus.thresholdAchievedPendingChair;
    }

    return CircularResolutionStatus.votingInProgress;
  }

  CircularResolutionState copyWith({
    String? caseId,
    String? cycleCode,
    String? votingOpenedAt,
    String? votingDeadline,
    String? votingClosedAt,
    bool? isClosed,
    List<CircularVoteRecord>? votes,
    List<CircularVoteRevisionRecord>? revisionHistory,
    AmendmentClassification? amendmentClassification,
    String? chairNotes,
    String? chairConfirmedAt,
    String? chairConfirmedBy,
    CircularResolutionStatus? resolutionStatus,
  }) {
    return CircularResolutionState(
      caseId: caseId ?? this.caseId,
      cycleCode: cycleCode ?? this.cycleCode,
      votingOpenedAt: votingOpenedAt ?? this.votingOpenedAt,
      votingDeadline: votingDeadline ?? this.votingDeadline,
      votingClosedAt: votingClosedAt ?? this.votingClosedAt,
      isClosed: isClosed ?? this.isClosed,
      votes: votes ?? this.votes,
      revisionHistory: revisionHistory ?? this.revisionHistory,
      amendmentClassification: amendmentClassification ?? this.amendmentClassification,
      chairNotes: chairNotes ?? this.chairNotes,
      chairConfirmedAt: chairConfirmedAt ?? this.chairConfirmedAt,
      chairConfirmedBy: chairConfirmedBy ?? this.chairConfirmedBy,
      resolutionStatus: resolutionStatus ?? this.resolutionStatus,
    );
  }
}

/// Immutable locked decision snapshot captured upon PGC decision
class PgcDecisionSnapshot {
  const PgcDecisionSnapshot({
    required this.cycleCode,
    required this.decision,
    required this.decisionNotes,
    this.conditions,
    required this.decisionDate,
    required this.recordedBy,
    required this.verifiedBy,
    required this.snapshotTimestamp,
    this.isLocked = true,
    this.decisionMethod = 'Meeting',
    this.confirmedBy,
    this.confirmedAt,
    this.eligibleVoterCount,
    this.participationCount,
    this.recusedCount,
    this.agreeCount,
    this.agreeWithAmendmentCount,
    this.disagreeCount,
    this.abstainCount,
    this.participationPercentage,
    this.supportPercentage,
    this.votingOpenedAt,
    this.votingDeadline,
    this.votingClosedAt,
    this.amendmentClassification,
  });

  final String cycleCode;
  final String decision;
  final String decisionNotes;
  final String? conditions;
  final String decisionDate;
  final String recordedBy;
  final String verifiedBy;
  final String snapshotTimestamp;
  final bool isLocked;
  final String decisionMethod;
  final String? confirmedBy;
  final String? confirmedAt;
  final int? eligibleVoterCount;
  final int? participationCount;
  final int? recusedCount;
  final int? agreeCount;
  final int? agreeWithAmendmentCount;
  final int? disagreeCount;
  final int? abstainCount;
  final double? participationPercentage;
  final double? supportPercentage;
  final String? votingOpenedAt;
  final String? votingDeadline;
  final String? votingClosedAt;
  final String? amendmentClassification;

  String get decisionOutcome => decision;

  bool get isApproved {
    final d = decision.toLowerCase();
    return d.contains('approved') ||
        d.contains('diluluskan') ||
        d.contains('diperakukan') ||
        d.contains('lulus');
  }

  bool get isConditional {
    final d = decision.toLowerCase();
    return d.contains('pindaan') ||
        d.contains('syarat') ||
        d.contains('conditional') ||
        (conditions != null && conditions!.isNotEmpty);
  }
}

/// Canonical immutable decision snapshot recorded upon formal MJPAU committee outcome
class MjpauDecisionSnapshot {
  const MjpauDecisionSnapshot({
    required this.caseId,
    required this.mjpauCycle,
    required this.decision,
    required this.decisionDate,
    required this.recordedBy,
    this.verifiedBy,
    this.remarks,
    this.conditions,
    required this.sourcePaperVersion,
    required this.snapshotTimestamp,
    this.isLocked = true,
    this.sourcePgcCycle,
    this.sourcePgcDecision,
    this.decisionNotes,
    this.isConditional = false,
    this.isMinutesConfirmed = false,
    this.minutesRecord,
    this.returnPoint,
  });

  final String caseId;
  final String mjpauCycle;
  final String decision;
  final String decisionDate;
  final String recordedBy;
  final String? verifiedBy;
  final String? remarks;
  final String? conditions;
  final String sourcePaperVersion;
  final String snapshotTimestamp;
  final bool isLocked;
  final String? sourcePgcCycle;
  final String? sourcePgcDecision;
  final String? decisionNotes;
  final bool isConditional;
  final bool isMinutesConfirmed;
  final MjpauMinutesRecord? minutesRecord;
  final String? returnPoint;

  /// Compatibility getter for widgets reading cycleCode
  String get cycleCode => mjpauCycle;
  String get decisionOutcome => decision;

  bool get isApproved =>
      decision == 'Approved' ||
      decision == 'Diluluskan' ||
      decision == 'Approved with Minor Conditions' ||
      decision == 'Diluluskan dengan Syarat';

  bool get isConditionalOutcome =>
      isConditional ||
      decision == 'Approved with Minor Conditions' ||
      decision == 'Diluluskan dengan Syarat' ||
      (conditions != null && conditions!.isNotEmpty);

  bool get isDeferred =>
      decision == 'Deferred' ||
      decision == 'Ditangguhkan' ||
      decision.contains('Deferred') ||
      decision.contains('Ditangguhkan');

  bool get isRejected =>
      decision == 'Not Approved (Rejected)' ||
      decision == 'Tidak Diluluskan' ||
      decision.contains('Tidak') ||
      decision.contains('Ditolak') ||
      decision.contains('Rejected');

  bool get isExecutable => isApproved && !isRejected && !isDeferred;

  OrbitBadgeVariant get badgeVariant {
    if (isApproved) {
      return isConditionalOutcome ? OrbitBadgeVariant.info : OrbitBadgeVariant.success;
    }
    if (isDeferred) return OrbitBadgeVariant.warning;
    return OrbitBadgeVariant.critical;
  }
}

/// Operational task generated within a downstream handoff package
class HandoffTask {
  const HandoffTask({
    required this.id,
    required this.title,
    required this.assignee,
    required this.targetSla,
    this.isCompleted = false,
    this.completedAt,
    this.notes,
    this.dependsOnTaskIds = const [],
    this.evidenceReference,
    this.evidenceUrl,
    this.evidenceCapturedAt,
    this.evidenceCapturedBy,
  });

  final String id;
  final String title;
  final String assignee;
  final String targetSla;
  final bool isCompleted;
  final String? completedAt;
  final String? notes;
  final List<String> dependsOnTaskIds;
  final String? evidenceReference;
  final String? evidenceUrl;
  final String? evidenceCapturedAt;
  final String? evidenceCapturedBy;

  String get owner => assignee;

  /// Evaluates whether this task is blocked by one or more incomplete prerequisite tasks.
  bool isBlockedByDependencies(Iterable<HandoffTask> allTasks) {
    if (dependsOnTaskIds.isEmpty) return false;
    final taskMap = {for (final t in allTasks) t.id: t};
    for (final depId in dependsOnTaskIds) {
      final depTask = taskMap[depId];
      if (depTask == null || !depTask.isCompleted) {
        return true;
      }
    }
    return false;
  }

  /// Evaluates whether all prerequisites are met and task can be executed.
  bool isActionable(Iterable<HandoffTask> allTasks) {
    return !isCompleted && !isBlockedByDependencies(allTasks);
  }

  HandoffTask copyWith({
    String? id,
    String? title,
    String? assignee,
    String? targetSla,
    bool? isCompleted,
    String? completedAt,
    String? notes,
    List<String>? dependsOnTaskIds,
    String? evidenceReference,
    String? evidenceUrl,
    String? evidenceCapturedAt,
    String? evidenceCapturedBy,
  }) {
    return HandoffTask(
      id: id ?? this.id,
      title: title ?? this.title,
      assignee: assignee ?? this.assignee,
      targetSla: targetSla ?? this.targetSla,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
      notes: notes ?? this.notes,
      dependsOnTaskIds: dependsOnTaskIds ?? this.dependsOnTaskIds,
      evidenceReference: evidenceReference ?? this.evidenceReference,
      evidenceUrl: evidenceUrl ?? this.evidenceUrl,
      evidenceCapturedAt: evidenceCapturedAt ?? this.evidenceCapturedAt,
      evidenceCapturedBy: evidenceCapturedBy ?? this.evidenceCapturedBy,
    );
  }
}

/// Canonical 8 lifecycle stages for MJPAU Cycle Workspace
enum MjpauWorkspaceStage {
  readyForMjpau,
  paperPreparation,
  submitted,
  decisionPending,
  decisionRecorded,
  awaitingMinutes,
  minutesConfirmed,
  operationalHandoff;

  String get label {
    switch (this) {
      case MjpauWorkspaceStage.readyForMjpau:
        return 'Ready for MJPAU';
      case MjpauWorkspaceStage.paperPreparation:
        return 'Paper Preparation';
      case MjpauWorkspaceStage.submitted:
        return 'Submitted';
      case MjpauWorkspaceStage.decisionPending:
        return 'Decision Pending';
      case MjpauWorkspaceStage.decisionRecorded:
        return 'Decision Recorded';
      case MjpauWorkspaceStage.awaitingMinutes:
        return 'Awaiting Minutes';
      case MjpauWorkspaceStage.minutesConfirmed:
        return 'Minutes Confirmed';
      case MjpauWorkspaceStage.operationalHandoff:
        return 'Operational Handoff';
    }
  }

  OrbitBadgeVariant get badgeVariant {
    switch (this) {
      case MjpauWorkspaceStage.readyForMjpau:
        return OrbitBadgeVariant.primary;
      case MjpauWorkspaceStage.paperPreparation:
        return OrbitBadgeVariant.secondary;
      case MjpauWorkspaceStage.submitted:
        return OrbitBadgeVariant.info;
      case MjpauWorkspaceStage.decisionPending:
        return OrbitBadgeVariant.warning;
      case MjpauWorkspaceStage.decisionRecorded:
        return OrbitBadgeVariant.violet;
      case MjpauWorkspaceStage.awaitingMinutes:
        return OrbitBadgeVariant.warning;
      case MjpauWorkspaceStage.minutesConfirmed:
        return OrbitBadgeVariant.info;
      case MjpauWorkspaceStage.operationalHandoff:
        return OrbitBadgeVariant.success;
    }
  }
}

class MjpauWorkspaceStageHelper {
  static MjpauWorkspaceStage fromTabName(String tabName) {
    switch (tabName) {
      case 'Ready for MJPAU':
        return MjpauWorkspaceStage.readyForMjpau;
      case 'Paper Preparation':
        return MjpauWorkspaceStage.paperPreparation;
      case 'Submitted':
        return MjpauWorkspaceStage.submitted;
      case 'Decision Pending':
        return MjpauWorkspaceStage.decisionPending;
      case 'Decision Recorded':
        return MjpauWorkspaceStage.decisionRecorded;
      case 'Awaiting Minutes':
        return MjpauWorkspaceStage.awaitingMinutes;
      case 'Minutes Confirmed':
        return MjpauWorkspaceStage.minutesConfirmed;
      case 'Operational Handoff':
      case 'Handoff':
        return MjpauWorkspaceStage.operationalHandoff;
      default:
        return MjpauWorkspaceStage.readyForMjpau;
    }
  }

  static MjpauWorkspaceStage resolveStage(GovernanceCase c) {
    // 1. Operational Handoff active & executable
    if (c.operationalHandoff != null && c.operationalHandoff!.isExecutable) {
      return MjpauWorkspaceStage.operationalHandoff;
    }

    // 2. Deferred Remediation lifecycle state
    if (c.stage == GovernanceStage.mjpauDeferredRemediation ||
        (c.mjpauDecisionSnapshot != null && c.mjpauDecisionSnapshot!.isDeferred)) {
      return MjpauWorkspaceStage.decisionRecorded;
    }

    // 3. Minutes Confirmed (formal minutes received & confirmed, or conditional governance follow-up)
    if (c.mjpauMinutesRecord != null || (c.operationalHandoff != null && !c.operationalHandoff!.isExecutable)) {
      if (c.mjpauDecisionSnapshot != null && !c.mjpauDecisionSnapshot!.isApproved) {
        return MjpauWorkspaceStage.decisionRecorded;
      }
      return MjpauWorkspaceStage.minutesConfirmed;
    }

    // 4. Decision Recorded but Awaiting Minutes
    if (c.mjpauDecisionSnapshot != null) {
      return MjpauWorkspaceStage.awaitingMinutes;
    }

    // 5. Submitted to Secretariat / Decision Pending
    if (c.mjpauSubmissionStatus == 'Submitted to Secretariat' ||
        c.stage == GovernanceStage.mjpauDecisionPending ||
        c.readiness.contains('Submitted')) {
      return MjpauWorkspaceStage.submitted;
    }

    // 6. Paper Preparation (scheduled in MJPAU cycle)
    if (c.stage == GovernanceStage.mjpauScheduled ||
        (c.assignedCycleCode != null && c.assignedCycleCode!.startsWith('MJPAU')) ||
        c.readiness.contains('Agenda Ready')) {
      return MjpauWorkspaceStage.paperPreparation;
    }

    // 7. Ready for MJPAU
    return MjpauWorkspaceStage.readyForMjpau;
  }

  static String resolveMjpauStatusLabel(GovernanceCase c) {
    if (c.stage == GovernanceStage.mjpauDeferredRemediation ||
        (c.mjpauDecisionSnapshot != null && c.mjpauDecisionSnapshot!.isDeferred)) {
      return 'Ditangguhkan — Remediation Required';
    }
    final stage = resolveStage(c);
    switch (stage) {
      case MjpauWorkspaceStage.readyForMjpau:
        return 'Eligible (Awaiting Selection)';
      case MjpauWorkspaceStage.paperPreparation:
        return 'Draft / In Preparation';
      case MjpauWorkspaceStage.submitted:
        return 'Submitted to Secretariat';
      case MjpauWorkspaceStage.decisionPending:
        return 'Decision Pending';
      case MjpauWorkspaceStage.decisionRecorded:
        return 'Decision Recorded';
      case MjpauWorkspaceStage.awaitingMinutes:
        return 'Awaiting Minutes';
      case MjpauWorkspaceStage.minutesConfirmed:
        return 'Minutes Confirmed';
      case MjpauWorkspaceStage.operationalHandoff:
        return 'Operational Handoff';
    }
  }

  static OrbitBadgeVariant resolveMjpauStatusVariant(GovernanceCase c) {
    if (c.stage == GovernanceStage.mjpauDeferredRemediation ||
        (c.mjpauDecisionSnapshot != null && c.mjpauDecisionSnapshot!.isDeferred)) {
      return OrbitBadgeVariant.warning;
    }
    final stage = resolveStage(c);
    switch (stage) {
      case MjpauWorkspaceStage.readyForMjpau:
        return OrbitBadgeVariant.secondary;
      case MjpauWorkspaceStage.paperPreparation:
        return OrbitBadgeVariant.warning;
      case MjpauWorkspaceStage.submitted:
        return OrbitBadgeVariant.info;
      case MjpauWorkspaceStage.decisionPending:
        return OrbitBadgeVariant.warning;
      case MjpauWorkspaceStage.decisionRecorded:
        return OrbitBadgeVariant.primary;
      case MjpauWorkspaceStage.awaitingMinutes:
        return OrbitBadgeVariant.warning;
      case MjpauWorkspaceStage.minutesConfirmed:
        return OrbitBadgeVariant.success;
      case MjpauWorkspaceStage.operationalHandoff:
        return OrbitBadgeVariant.violet;
    }
  }
}

class MjpauCycleSummary {
  const MjpauCycleSummary({
    required this.cycleCode,
    this.readyForMjpauCount = 0,
    this.paperPreparationCount = 0,
    this.submittedCount = 0,
    this.decisionPendingCount = 0,
    this.decisionRecordedCount = 0,
    this.awaitingMinutesCount = 0,
    this.minutesConfirmedCount = 0,
    this.handoffCount = 0,
    this.totalCasesCount = 0,
  });

  final String cycleCode;
  final int readyForMjpauCount;
  final int paperPreparationCount;
  final int submittedCount;
  final int decisionPendingCount;
  final int decisionRecordedCount;
  final int awaitingMinutesCount;
  final int minutesConfirmedCount;
  final int handoffCount;
  final int totalCasesCount;
}

/// Downstream operational handoff package generated upon approval
class OperationalHandoff {
  const OperationalHandoff({
    required this.id,
    required this.caseId,
    required this.candidateName,
    required this.candidateId,
    required this.applicationType,
    required this.approvalDate,
    required this.pgcCycle,
    this.mjpauCycle,
    required this.finalGovernanceStatus,
    required this.primaryOwner,
    required this.backupOwner,
    required this.operationalTeam,
    required this.nextRequiredAction,
    required this.handoffDate,
    this.executionStatus = 'Awaiting Execution', // 'Awaiting Execution', 'In Progress', 'Completed'
    this.tasks = const [],
    this.minutesReference,
    this.decisionMethod = 'Meeting',
    this.conditionFulfilledDate,
    this.conditionFulfilledBy,
    this.releasedBy,
    this.releasedAt,
    this.sessionScheduling,
    this.isStaffCandidate = false,
    this.panelTracking,
    this.sessionLogistics,
  });

  final String id;
  final String caseId;
  final String candidateName;
  final String candidateId;
  final String applicationType;
  final String approvalDate;
  final String pgcCycle;
  final String? mjpauCycle;
  final String finalGovernanceStatus;
  final String primaryOwner;
  final String backupOwner;
  final String operationalTeam;
  final String nextRequiredAction;
  final String handoffDate;
  final String executionStatus;
  final List<HandoffTask> tasks;
  final String? minutesReference;
  final String decisionMethod;
  final String? conditionFulfilledDate;
  final String? conditionFulfilledBy;
  final String? releasedBy;
  final String? releasedAt;
  final SessionSchedulingState? sessionScheduling;
  final bool isStaffCandidate;
  final PanelExecutionTracking? panelTracking;
  final SessionLogisticsRecord? sessionLogistics;

  int get completedTasksCount => tasks.where((t) => t.isCompleted).length;
  int get totalTasksCount => tasks.length;
  double get taskProgressRatio => tasks.isEmpty ? 0.0 : completedTasksCount / totalTasksCount;
  bool get isExecutionCompleted =>
      (tasks.isNotEmpty && completedTasksCount == totalTasksCount) ||
      executionStatus.toLowerCase().contains('complete') ||
      executionStatus.toLowerCase().contains('ready');
  bool get isExecutable =>
      executionStatus != 'Blocked Pending Condition' &&
      (conditionFulfilledDate != null ||
          (!finalGovernanceStatus.toLowerCase().contains('condition') &&
              !finalGovernanceStatus.toLowerCase().contains('syarat')));
  bool get isConditionalApproval =>
      finalGovernanceStatus.toLowerCase().contains('condition') ||
      finalGovernanceStatus.toLowerCase().contains('syarat');

  OperationalHandoff copyWith({
    String? id,
    String? caseId,
    String? candidateName,
    String? candidateId,
    String? applicationType,
    String? approvalDate,
    String? pgcCycle,
    String? mjpauCycle,
    String? finalGovernanceStatus,
    String? primaryOwner,
    String? backupOwner,
    String? operationalTeam,
    String? nextRequiredAction,
    String? handoffDate,
    String? executionStatus,
    List<HandoffTask>? tasks,
    String? minutesReference,
    String? decisionMethod,
    String? conditionFulfilledDate,
    String? conditionFulfilledBy,
    String? releasedBy,
    String? releasedAt,
    SessionSchedulingState? sessionScheduling,
    bool? isStaffCandidate,
    PanelExecutionTracking? panelTracking,
    SessionLogisticsRecord? sessionLogistics,
  }) {
    return OperationalHandoff(
      id: id ?? this.id,
      caseId: caseId ?? this.caseId,
      candidateName: candidateName ?? this.candidateName,
      candidateId: candidateId ?? this.candidateId,
      applicationType: applicationType ?? this.applicationType,
      approvalDate: approvalDate ?? this.approvalDate,
      pgcCycle: pgcCycle ?? this.pgcCycle,
      mjpauCycle: mjpauCycle ?? this.mjpauCycle,
      finalGovernanceStatus: finalGovernanceStatus ?? this.finalGovernanceStatus,
      primaryOwner: primaryOwner ?? this.primaryOwner,
      backupOwner: backupOwner ?? this.backupOwner,
      operationalTeam: operationalTeam ?? this.operationalTeam,
      nextRequiredAction: nextRequiredAction ?? this.nextRequiredAction,
      handoffDate: handoffDate ?? this.handoffDate,
      executionStatus: executionStatus ?? this.executionStatus,
      tasks: tasks ?? this.tasks,
      minutesReference: minutesReference ?? this.minutesReference,
      decisionMethod: decisionMethod ?? this.decisionMethod,
      conditionFulfilledDate: conditionFulfilledDate ?? this.conditionFulfilledDate,
      conditionFulfilledBy: conditionFulfilledBy ?? this.conditionFulfilledBy,
      releasedBy: releasedBy ?? this.releasedBy,
      releasedAt: releasedAt ?? this.releasedAt,
      sessionScheduling: sessionScheduling ?? this.sessionScheduling,
      isStaffCandidate: isStaffCandidate ?? this.isStaffCandidate,
      panelTracking: panelTracking ?? this.panelTracking,
      sessionLogistics: sessionLogistics ?? this.sessionLogistics,
    );
  }
}

/// Official PGC Deliberation Outcome
enum PgcDeliberationOutcome {
  diperakukan,
  diperakukanDenganPindaan,
  ditangguhkan,
  tidakDiperakukan,
  pending;

  String get label {
    switch (this) {
      case PgcDeliberationOutcome.diperakukan:
        return 'Diperakukan';
      case PgcDeliberationOutcome.diperakukanDenganPindaan:
        return 'Diperakukan dengan Pindaan';
      case PgcDeliberationOutcome.ditangguhkan:
        return 'Ditangguhkan';
      case PgcDeliberationOutcome.tidakDiperakukan:
        return 'Tidak Diperakukan';
      case PgcDeliberationOutcome.pending:
        return 'Menunggu Keputusan PGC';
    }
  }

  String get bannerText {
    switch (this) {
      case PgcDeliberationOutcome.diperakukan:
        return 'KEPUTUSAN PGC: DIPERAKUKAN';
      case PgcDeliberationOutcome.diperakukanDenganPindaan:
        return 'KEPUTUSAN PGC: DIPERAKUKAN DENGAN PINDAAN';
      case PgcDeliberationOutcome.ditangguhkan:
        return 'KEPUTUSAN PGC: DITANGGUHKAN';
      case PgcDeliberationOutcome.tidakDiperakukan:
        return 'KEPUTUSAN PGC: TIDAK DIPERAKUKAN';
      case PgcDeliberationOutcome.pending:
        return 'STATUS PGC: SEDANG DALAM PERBINCANGAN';
    }
  }

  OrbitBadgeVariant get badgeVariant {
    switch (this) {
      case PgcDeliberationOutcome.diperakukan:
        return OrbitBadgeVariant.success;
      case PgcDeliberationOutcome.diperakukanDenganPindaan:
        return OrbitBadgeVariant.info;
      case PgcDeliberationOutcome.ditangguhkan:
        return OrbitBadgeVariant.warning;
      case PgcDeliberationOutcome.tidakDiperakukan:
        return OrbitBadgeVariant.critical;
      case PgcDeliberationOutcome.pending:
        return OrbitBadgeVariant.neutral;
    }
  }

  bool get isApproved => this == PgcDeliberationOutcome.diperakukan || this == PgcDeliberationOutcome.diperakukanDenganPindaan;
}

/// Committee Vote Tally for optional Call for Vote mechanism
class PgcVoteTally {
  const PgcVoteTally({
    this.isVotingActive = false,
    this.memberVotes = const {},
  });

  final bool isVotingActive;
  final Map<String, String> memberVotes; // memberName -> 'Setuju' | 'Tidak Setuju' | 'Berkecuali'

  int get setujuCount => memberVotes.values.where((v) => v == 'Setuju').length;
  int get tidakSetujuCount => memberVotes.values.where((v) => v == 'Tidak Setuju').length;
  int get berkecualiCount => memberVotes.values.where((v) => v == 'Berkecuali').length;
  int get totalVotes => memberVotes.length;

  PgcVoteTally copyWith({
    bool? isVotingActive,
    Map<String, String>? memberVotes,
  }) {
    return PgcVoteTally(
      isVotingActive: isVotingActive ?? this.isVotingActive,
      memberVotes: memberVotes ?? this.memberVotes,
    );
  }
}

/// Immutable audit record created when a locked PGC decision is reopened with justification
class PgcReopenAuditRecord {
  const PgcReopenAuditRecord({
    required this.reopenedBy,
    required this.reopenedTimestamp,
    required this.reopenReason,
    required this.previousDecision,
    this.previousDecisionNotes,
    this.previousAmendments,
    this.previousDecisionMethod,
  });

  final String reopenedBy;
  final String reopenedTimestamp;
  final String reopenReason;
  final String previousDecision;
  final String? previousDecisionNotes;
  final String? previousAmendments;
  final String? previousDecisionMethod;
}

/// Authoritative Programme Short-Form Derivation Helper
class ProgrammeShortFormHelper {
  static String derive(String programme) {
    final lower = programme.toLowerCase();

    // Professional Doctorates
    if (lower.contains('doctor of business administration') || lower == 'dba') return 'DBA';
    if (lower.contains('doctor of education') || lower == 'edd') return 'EDD';
    if (lower.contains('doctor of nursing') || lower == 'dn') return 'DN';

    // PhD / Doctoral qualifications
    if (lower.contains('doctor of philosophy') || lower.contains('phd') || lower.contains('ph.d') || lower.contains('doktor falsafah')) {
      if (lower.contains('information technology') || lower.contains('it') || lower.contains('teknologi maklumat')) return 'PhD (IT)';
      if (lower.contains('education') || lower.contains('edu') || lower.contains('pendidikan')) return 'PhD (Edu)';
      if (lower.contains('business') || lower.contains('administration') || lower.contains('perniagaan')) return 'PhD (BA)';
      if (lower.contains('data analytics') || lower.contains('analytics')) return 'PhD (Analytics)';
      if (lower.contains('science') || lower.contains('sains')) return 'PhD (Sci)';
      if (lower.contains('arts') || lower.contains('humanities') || lower.contains('sastera')) return 'PhD (Arts)';
      if (lower.contains('engineering') || lower.contains('kejuruteraan')) return 'PhD (Eng)';
      return 'PhD';
    }

    // Master / Sarjana qualifications
    if (lower.contains('master') || lower.contains('sarjana') || lower.contains('msc') || lower.contains('med') || lower.contains('mba') || lower.contains('mit')) {
      if (lower.contains('information technology') || lower.contains('it') || lower.contains('teknologi maklumat')) return 'MSc (IT)';
      if (lower.contains('education') || lower.contains('edu') || lower.contains('pendidikan')) return 'MEd';
      if (lower.contains('business administration') || lower.contains('mba') || lower.contains('pentadbiran perniagaan')) return 'MBA';
      if (lower.contains('data analytics') || lower.contains('analytics')) return 'MSc (Analytics)';
      if (lower.contains('science') || lower.contains('sains')) return 'MSc';
      if (lower.contains('arts') || lower.contains('sastera')) return 'MA';
      if (lower.contains('engineering') || lower.contains('kejuruteraan')) return 'MEng';
      return 'Master';
    }

    // Bachelor / Sarjana Muda qualifications
    if (lower.contains('bachelor') || lower.contains('sarjana muda') || lower.contains('degree')) {
      if (lower.contains('software engineering') || lower.contains('kejuruteraan perisian')) return 'BSE (Hons)';
      if (lower.contains('information technology') || lower.contains('it') || lower.contains('teknologi maklumat')) return 'BIT (Hons)';
      if (lower.contains('computer science') || lower.contains('sains komputer')) return 'BCS (Hons)';
      if (lower.contains('education') || lower.contains('edu') || lower.contains('pendidikan')) return 'BEd';
      if (lower.contains('business') || lower.contains('perniagaan')) return 'BBA';
      return 'Bachelor';
    }

    return programme;
  }
}

/// Authoritative Academic Programme Level Classification
enum ProgrammeLevel {
  doctoral,
  master,
  other;

  String get label {
    switch (this) {
      case ProgrammeLevel.doctoral:
        return 'Doctoral';
      case ProgrammeLevel.master:
        return "Master's";
      case ProgrammeLevel.other:
        return 'Other';
    }
  }
}

/// Centralized Authoritative Programme Level Resolution Service
class ProgrammeLevelHelper {
  static ProgrammeLevel resolve(String programme) {
    final p = programme.toLowerCase();
    if (p.contains('doctor') ||
        p.contains('phd') ||
        p.contains('edd') ||
        p.contains('dba') ||
        p.contains('d.phil') ||
        p.contains('dr.')) {
      return ProgrammeLevel.doctoral;
    }
    if (p.contains('master') ||
        p.contains('msc') ||
        p.contains('mba') ||
        p.contains('med') ||
        p.contains('m.phil') ||
        p.contains('mtech') ||
        p.contains('sarjana')) {
      return ProgrammeLevel.master;
    }
    return ProgrammeLevel.other;
  }
}

/// Full governance case model across PGC and MJPAU cycles
class GovernanceCase {
  const GovernanceCase({
    required this.id,
    required this.candidateId,
    required this.candidateName,
    required this.programme,
    required this.faculty,
    required this.applicationType, // 'PGR01', 'PGR02', 'PGR12-1', 'PGR12-2'
    required this.orbitCaseRef,
    required this.submissionDate,
    required this.stage,
    required this.verificationStatus,
    required this.currentOwner,
    required this.backupOwner,
    required this.team,
    required this.managerOversight,
    required this.ageDays,
    this.proposedCycleCode,
    this.assignedCycleCode,
    this.agendaSequence,
    required this.readiness, // 'Ready', 'Incomplete Evidence', 'Governance Review', 'Clash Detected'
    this.governanceIssues,
    required this.paper,
    this.pgcDecisionSnapshot,
    this.mjpauDecisionSnapshot,
    this.operationalHandoff,
    this.intake = '183',
    String? programmeShortForm,
    this.explicitProgrammeLevel,
    this.repeatExamIndicator = 'Normal',
    this.previousResearchTitle,
    this.previousSupervisor,
    this.previousSupervisorRole,
    this.pgcDecisionStatus = 'Pending Deliberation',
    this.mjpauSubmissionStatus = 'Draft',
    this.mjpauMinutesRecord,
    this.recusedMemberNames = const [],
    this.pgcVoteTally,
    this.pgcDeliberationAmendments,
    this.pgcDecisionMethod, // 'Consensus' or 'Vote'
    this.reopenAuditHistory = const [],
    this.isAmendmentVerified = false,
    this.amendmentVerifiedBy,
    this.amendmentVerifiedTimestamp,
    this.candidateProposedSupervisors,
    this.explicitDecisionMethod,
    this.circularResolution,
    this.pdEndorsement,
    this.oumgcVerification,
    this.assignedProgramDirector,
    this.isPdConflicted = false,
    this.pdConflictReason,
    this.supervisorEndorsementStatus,
    this.supervisorEndorsedAt,
    this.supervisorEndorsedBy,
    this.isNewTitle = false,
    this.isTitleAmendment = false,
    this.isLegacyMigrated = false,
    this.legacyMigrationSource,
    this.pgcMeetingRef,
    this.mjpauMeetingRef,
    this.sessionScheduling,
    this.isStaffCandidate = false,
    this.panelTracking,
    String? waitingWith,
    // ignore: prefer_initializing_formals
  }) : _programmeShortForm = programmeShortForm,
       // ignore: prefer_initializing_formals
       _waitingWith = waitingWith;

  final String id;
  String get applicationId => id;
  final String? _waitingWith;
  String get waitingWith => _waitingWith ?? (stage == GovernanceStage.readyForPgc ? 'PGC Committee / PGC Secretariat' : (stage == GovernanceStage.readyForMjpau ? 'Senate / MJPAU Secretariat' : currentOwner));
  final String candidateId;
  final String candidateName;
  final String programme;
  final String faculty;
  final String applicationType;
  final String orbitCaseRef;
  final String submissionDate;
  final GovernanceStage stage;
  final String verificationStatus; // e.g. '100% Verified in M02'
  final String currentOwner;
  final String backupOwner;
  final String team;
  final String managerOversight;
  final int ageDays;
  final String? proposedCycleCode;
  final String? assignedCycleCode;
  final int? agendaSequence;
  final String readiness;
  final String? governanceIssues;
  final CommitteePaper paper;
  final PgcDecisionSnapshot? pgcDecisionSnapshot;
  final MjpauDecisionSnapshot? mjpauDecisionSnapshot;
  final OperationalHandoff? operationalHandoff;
  final String intake;
  final String? _programmeShortForm;
  String get programmeShortForm => _programmeShortForm ?? ProgrammeShortFormHelper.derive(programme);
  final ProgrammeLevel? explicitProgrammeLevel;
  ProgrammeLevel get programmeLevel =>
      explicitProgrammeLevel ?? ProgrammeLevelHelper.resolve(programme);
  bool get isDoctoral => programmeLevel == ProgrammeLevel.doctoral;
  bool get isMasters => programmeLevel == ProgrammeLevel.master;
  final String repeatExamIndicator;
  final String? previousResearchTitle;
  final String? previousSupervisor;
  final String? previousSupervisorRole;
  final String pgcDecisionStatus;
  final String mjpauSubmissionStatus;
  final MjpauMinutesRecord? mjpauMinutesRecord;
  final List<String> recusedMemberNames;
  final PgcVoteTally? pgcVoteTally;
  final String? pgcDeliberationAmendments;
  final String? pgcDecisionMethod;
  final List<PgcReopenAuditRecord> reopenAuditHistory;
  final bool isAmendmentVerified;
  final String? amendmentVerifiedBy;
  final String? amendmentVerifiedTimestamp;
  final List<AcademicSupervisor>? candidateProposedSupervisors;
  final PgcDecisionMethod? explicitDecisionMethod;
  final CircularResolutionState? circularResolution;
  final ProgramDirectorEndorsementRecord? pdEndorsement;
  final OumgcVerificationRecord? oumgcVerification;
  final String? assignedProgramDirector;
  final bool isPdConflicted;
  final String? pdConflictReason;
  final String? supervisorEndorsementStatus;
  final String? supervisorEndorsedAt;
  final String? supervisorEndorsedBy;
  final bool isNewTitle;
  final bool isTitleAmendment;
  final bool isLegacyMigrated;
  final String? legacyMigrationSource;
  final String? pgcMeetingRef;
  final String? mjpauMeetingRef;
  final SessionSchedulingState? sessionScheduling;
  final bool isStaffCandidate;
  final PanelExecutionTracking? panelTracking;

  /// Canonical Effective Panel Execution Tracking
  /// Guarantees that panel members are never missing/empty for PGR12 cases:
  /// 1. Uses explicit case panelTracking or operationalHandoff.panelTracking if populated.
  /// 2. If missing or empty, synthesizes MemberExecutionRecords automatically from MJPAU/PGC-approved paper.examinerNominees.
  PanelExecutionTracking get effectivePanelTracking {
    final explicit = panelTracking ?? operationalHandoff?.panelTracking;
    if (explicit != null && explicit.members.isNotEmpty) {
      return explicit;
    }
    // Synthesize from approved examiner nominees in paper if available
    final nominees = paper.examinerNominees.where((n) => !n.isNotApplicable).toList();
    if (nominees.isNotEmpty) {
      final members = nominees.map((n) {
        return MemberExecutionRecord(
          nomineeId: n.id ?? n.name,
          displayName: n.name,
          role: n.role,
          isExternal: n.isExternal,
          appointmentStatus: NomineeAppointmentStatus.readyToRelease,
          coiStatus: NomineeCoiStatus.pendingDeclaration,
          reportStatus: ReportReceiptStatus.pending,
        );
      }).toList();
      return PanelExecutionTracking(
        members: members,
        chairperson: explicit?.chairperson,
      );
    }
    return explicit ?? const PanelExecutionTracking();
  }

  /// Independent PGC source meeting provenance
  String get pgcSourceMeetingReference {
    if (pgcMeetingRef != null && pgcMeetingRef!.isNotEmpty) {
      return GovernanceMeetingHelper.formatMeetingNumber(pgcMeetingRef!);
    }
    if (pgcDecisionSnapshot != null && pgcDecisionSnapshot!.cycleCode.isNotEmpty) {
      return GovernanceMeetingHelper.formatMeetingNumber(pgcDecisionSnapshot!.cycleCode);
    }
    if (assignedCycleCode != null && assignedCycleCode!.toUpperCase().contains('PGC')) {
      return GovernanceMeetingHelper.formatMeetingNumber(assignedCycleCode!);
    }
    if (proposedCycleCode != null && proposedCycleCode!.isNotEmpty && proposedCycleCode!.toUpperCase().contains('PGC')) {
      return GovernanceMeetingHelper.formatMeetingNumber(proposedCycleCode!);
    }
    if (assignedCycleCode != null) {
      return GovernanceMeetingHelper.formatMeetingNumber(assignedCycleCode!);
    }
    return 'Bil. 09/2026';
  }

  String get pgcSourceMeetingTitle => 'PGC Meeting $pgcSourceMeetingReference';

  /// Independent MJPAU destination meeting reference
  String? get mjpauDestinationMeetingReference {
    if (mjpauMeetingRef != null && mjpauMeetingRef!.isNotEmpty) {
      return GovernanceMeetingHelper.formatMeetingNumber(mjpauMeetingRef!);
    }
    if (mjpauDecisionSnapshot != null && mjpauDecisionSnapshot!.mjpauCycle.isNotEmpty) {
      return GovernanceMeetingHelper.formatMeetingNumber(mjpauDecisionSnapshot!.mjpauCycle);
    }
    if (assignedCycleCode != null && (assignedCycleCode!.contains('MJPAU') || assignedCycleCode!.contains('Bil.'))) {
      return GovernanceMeetingHelper.formatMeetingNumber(assignedCycleCode!);
    }
    if (proposedCycleCode != null && proposedCycleCode!.toUpperCase().contains('MJPAU')) {
      return GovernanceMeetingHelper.formatMeetingNumber(proposedCycleCode!);
    }
    return null;
  }

  String? get mjpauDestinationMeetingTitle =>
      mjpauDestinationMeetingReference != null ? 'MJPAU Meeting $mjpauDestinationMeetingReference' : null;

  bool get isGrandfatheredLegacyCase {
    // 1. Explicit migration metadata takes authoritative precedence
    if (isLegacyMigrated || legacyMigrationSource != null) {
      return true;
    }
    // 2. Cases with active modern endorsement / verification are NEVER grandfathered
    if (isPdEndorsed || isOumgcVerified || pdEndorsement != null || oumgcVerification != null) {
      return false;
    }
    // 3. Modern circular resolution cases are NEVER grandfathered
    if (circularResolution != null || isCircularResolution) {
      return false;
    }
    // 4. Modern staging or pre-pgc cases are NEVER grandfathered
    if (id.startsWith('GOV-STAGE-') || id.startsWith('GOV-PRE-')) {
      return false;
    }
    // ID prefix alone is NEVER sufficient to classify a case as legacy.
    return false;
  }

  bool get isNewOrAmendedTitle =>
      isNewTitle ||
      isTitleAmendment ||
      applicationType.toLowerCase().contains('title amendment') ||
      applicationType.toLowerCase().contains('new title') ||
      applicationType.toLowerCase().contains('proposal defence') ||
      applicationType.toLowerCase().contains('pgr12-1');

  bool get isTitleRuleApplicable => isNewOrAmendedTitle;

  PgcDecisionMethod get decisionMethod =>
      explicitDecisionMethod ?? PgcDecisionMethodHelper.resolveForFaculty(faculty);
  bool get isCircularResolution => decisionMethod == PgcDecisionMethod.circularResolution;
  bool get isMeetingMode => decisionMethod == PgcDecisionMethod.meeting;

  String get formattedIntake => OumIntakeFormatter.format(intake);
  bool get isRepeatExam => repeatExamIndicator.startsWith('RE-');
  bool get isPgcDecisionLocked =>
      pgcOutcome != PgcDeliberationOutcome.pending ||
      (pgcDecisionSnapshot != null && pgcDecisionSnapshot!.isLocked);
  bool get isReadyForMjpau {
    if (!isGrandfatheredLegacyCase && (!isPdEndorsed || !isOumgcVerified)) {
      return false;
    }
    if (pgcOutcome == PgcDeliberationOutcome.diperakukanDenganPindaan) {
      return isAmendmentVerified;
    }
    if (pgcOutcome == PgcDeliberationOutcome.diperakukan) {
      return true;
    }
    if (pgcOutcome == PgcDeliberationOutcome.ditangguhkan ||
        pgcOutcome == PgcDeliberationOutcome.tidakDiperakukan) {
      return false;
    }
    if (pgcDecisionSnapshot != null) {
      if (pgcDecisionSnapshot!.decision.contains('Pindaan') ||
          pgcDecisionSnapshot!.isConditional) {
        return isAmendmentVerified;
      }
      return pgcDecisionSnapshot!.isApproved;
    }
    return false;
  }

  /// Hard Gate: Case can only enter MJPAU cycle if it has a canonical PGC approval/recommendation
  bool get canEnterMjpau => isReadyForMjpau || isGrandfatheredLegacyCase;

  /// Canonical Intake Gateway Eligibility Predicate:
  /// A case is eligible for the Ready-for-MJPAU intake gateway iff:
  /// 1. Upstream PD Endorsement and OUMGC Verification are satisfied (unless grandfathered legacy)
  /// 2. Canonical PGC endorsement exists (isReadyForMjpau is true, meaning PGC outcome is Diperakukan or locked approved snapshot)
  /// 3. It has not already been consumed/assigned into an active or completed downstream MJPAU stage
  /// 4. It does not already have an active/completed downstream MJPAU artifact (mjpauDecisionSnapshot == null && mjpauMinutesRecord == null && operationalHandoff == null)
  /// 5. It is not already in downstream MJPAU stages (mjpauScheduled, mjpauDecisionPending, mjpauApprovedAwaitingExecution)
  bool get isEligibleForMjpauGateway {
    if (!isGrandfatheredLegacyCase && (!isPdEndorsed || !isOumgcVerified)) {
      return false;
    }
    if (!isReadyForMjpau && stage != GovernanceStage.readyForMjpau) return false;
    if (mjpauDecisionSnapshot != null || mjpauMinutesRecord != null || operationalHandoff != null) return false;
    if (stage == GovernanceStage.mjpauScheduled ||
        stage == GovernanceStage.mjpauDecisionPending ||
        stage == GovernanceStage.mjpauApprovedAwaitingExecution ||
        stage == GovernanceStage.mjpauDeferredRemediation) {
      return false;
    }
    if (stage != GovernanceStage.readyForMjpau &&
        assignedCycleCode != null &&
        assignedCycleCode!.toUpperCase().contains('MJPAU')) {
      return false;
    }
    return true;
  }

  /// Whether required panel nominees are missing for PGR12-1 or PGR12-2 cases.
  /// When true, surfaces a clear operational blocker in My Tasks & Operational Workspace.
  bool get hasMissingPanelNominees {
    if (applicationType != 'PGR12-1' && applicationType != 'PGR12-2') return false;
    final nominees = paper.examinerNominees.where((n) => !n.isNotApplicable).toList();
    final trackingMembers = (panelTracking ?? operationalHandoff?.panelTracking)?.members ?? [];
    return nominees.isEmpty && trackingMembers.isEmpty;
  }

  String? get mjpauCycleCode => mjpauDecisionSnapshot?.mjpauCycle ?? assignedCycleCode ?? proposedCycleCode;

  bool get isPdEndorsed => pdEndorsement != null && pdEndorsement!.isEndorsed;
  bool get isOumgcVerified => oumgcVerification != null && oumgcVerification!.isReadyForPgc;

  /// Validates required quantity of proposed external assessors from the supervisor:
  /// - All PhD Programmes: requires at least 3 proposed external assessors.
  /// - Professional Doctoral Programmes (EDD, DN, DBA): requires at least 2 nomination of assessors.
  bool get hasSufficientAssessorNominees {
    final appType = applicationType.toUpperCase();
    if (!appType.contains('PGR12-1') && !appType.contains('PROPOSAL DEFENCE')) {
      return true; // Non-PD applications (PGR01, PGR02, PGR12-2) handled by their respective gates
    }
    final progUpper = programmeShortForm.toUpperCase();
    final isPhd = progUpper.contains('PHD') || programme.toUpperCase().contains('PHILOSOPHY');
    final isDoctoral = progUpper == 'DBA' || progUpper == 'EDD' || progUpper == 'DN' ||
        progUpper.contains('DBA') || progUpper.contains('EDD') || progUpper.contains('DN');

    final extCount = proposedExternalAssessors.length;

    if (isPhd) {
      return extCount >= 3;
    }
    if (isDoctoral) {
      return extCount >= 2;
    }
    return extCount >= 1;
  }

  bool get isReadyForPgcStaging =>
      ((isPdEndorsed && isOumgcVerified && hasSufficientAssessorNominees) || isGrandfatheredLegacyCase);

  /// Authoritative Hard Gate: Case can only enter PGC Deliberation if upstream gates are cleared
  /// and the case has formally entered the deliberation phase beyond Ready for Staging.
  ///
  /// For normal Governance 005A cases:
  /// - Program Director Endorsed (isPdEndorsed) AND OUMGC Verified (isOumgcVerified)
  /// - AND formally entered deliberation:
  ///   - Meeting Mode: published for PGC pre-read (isPreReadPublished) OR active meeting deliberation (stage == pgcDecisionPending or paper.status == 'Deliberating')
  ///   - Circular Resolution Mode: circular resolution formally opened (Circular Resolution Open or circularResolution != null)
  /// Note: Merely assigning assignedCycleCode while at Ready for Staging does NOT satisfy deliberation entry.
  ///
  /// Legacy Exception:
  /// - Grandfathered historical cases (isGrandfatheredLegacyCase) preserve legacy progression evidence.
  bool get canEnterPgcDeliberation {
    if (isGrandfatheredLegacyCase) {
      return assignedCycleCode != null ||
          stage == GovernanceStage.pgcScheduled ||
          stage == GovernanceStage.pgcDecisionPending ||
          verificationStatus.contains('Verified in M02') ||
          paper.publicationState == 'Published for PGC Pre-Read' ||
          paper.publicationState == 'Circular Resolution Open' ||
          circularResolution != null;
    }

    if (!isPdEndorsed || !isOumgcVerified) {
      return false;
    }

    // Formal deliberation phase entry beyond Ready for Staging
    if (isMeetingMode) {
      return paper.publicationState == 'Published for PGC Pre-Read' ||
          paper.isPreReadPublished ||
          stage == GovernanceStage.pgcDecisionPending ||
          paper.status == 'Deliberating';
    } else {
      // Circular Resolution Mode
      return paper.publicationState == 'Circular Resolution Open' ||
          paper.publicationState == 'Published for Circular Resolution' ||
          paper.status == 'Circulated' ||
          circularResolution != null;
    }
  }

  String get facultyShort => OrbitFaculty.shortName(faculty);
  String get pdEndorsementStatusLabel {
    if (isPdConflicted) return 'Program Director COI';
    if (isGrandfatheredLegacyCase) return 'Grandfathered (Legacy PGC)';
    if (pdEndorsement != null) return pdEndorsement!.status.label;
    return 'Awaiting Program Director Endorsement';
  }

  String get oumgcVerificationStatusLabel {
    if (isGrandfatheredLegacyCase) return 'Legacy M02 Verified';
    if (oumgcVerification != null) return oumgcVerification!.status.label;
    return 'Awaiting OUMGC Verification';
  }

  PgcDeliberationOutcome get pgcOutcome {
    String status = pgcDecisionStatus.toLowerCase();
    if (status.isEmpty && pgcDecisionSnapshot != null) {
      status = pgcDecisionSnapshot!.decision.toLowerCase();
    }
    if (status.isEmpty ||
        status == 'pending' ||
        status == 'awaiting decision' ||
        status.contains('awaiting program director') ||
        status.contains('awaiting oumgc') ||
        status.contains('awaiting endorsement') ||
        status.contains('not yet endorsed') ||
        status.contains('pending endorsement')) {
      return PgcDeliberationOutcome.pending;
    }
    if (status.contains('pindaan') || status.contains('amendment') || status.contains('conditional')) {
      return PgcDeliberationOutcome.diperakukanDenganPindaan;
    }
    if (status.contains('tidak diperakukan') || status.contains('rejected') || status.contains('not approved') || status.contains('ditolak')) {
      return PgcDeliberationOutcome.tidakDiperakukan;
    }
    if (status.contains('ditangguhkan') || status.contains('deferred')) {
      return PgcDeliberationOutcome.ditangguhkan;
    }
    if (status.contains('diperakukan') ||
        status.contains('approved') ||
        status.contains('pgc endorsed') ||
        status.contains('lulus') ||
        (status.contains('endorsed') && !status.contains('awaiting') && !status.contains('pending'))) {
      return PgcDeliberationOutcome.diperakukan;
    }
    return PgcDeliberationOutcome.pending;
  }

  GovernanceCase copyWith({
    String? id,
    String? candidateId,
    String? candidateName,
    String? programme,
    String? faculty,
    String? applicationType,
    String? orbitCaseRef,
    String? submissionDate,
    GovernanceStage? stage,
    String? verificationStatus,
    String? currentOwner,
    String? backupOwner,
    String? team,
    String? managerOversight,
    int? ageDays,
    String? proposedCycleCode,
    String? assignedCycleCode,
    int? agendaSequence,
    String? readiness,
    String? governanceIssues,
    CommitteePaper? paper,
    PgcDecisionSnapshot? pgcDecisionSnapshot,
    MjpauDecisionSnapshot? mjpauDecisionSnapshot,
    OperationalHandoff? operationalHandoff,
    String? intake,
    String? programmeShortForm,
    ProgrammeLevel? explicitProgrammeLevel,
    String? repeatExamIndicator,
    String? previousResearchTitle,
    String? previousSupervisor,
    String? previousSupervisorRole,
    String? pgcDecisionStatus,
    String? mjpauSubmissionStatus,
    MjpauMinutesRecord? mjpauMinutesRecord,
    List<String>? recusedMemberNames,
    PgcVoteTally? pgcVoteTally,
    String? pgcDeliberationAmendments,
    String? pgcDecisionMethod,
    List<PgcReopenAuditRecord>? reopenAuditHistory,
    bool? isAmendmentVerified,
    String? amendmentVerifiedBy,
    String? amendmentVerifiedTimestamp,
    List<AcademicSupervisor>? candidateProposedSupervisors,
    PgcDecisionMethod? explicitDecisionMethod,
    CircularResolutionState? circularResolution,
    ProgramDirectorEndorsementRecord? pdEndorsement,
    OumgcVerificationRecord? oumgcVerification,
    String? assignedProgramDirector,
    bool? isPdConflicted,
    String? pdConflictReason,
    String? supervisorEndorsementStatus,
    String? supervisorEndorsedAt,
    String? supervisorEndorsedBy,
    bool? isNewTitle,
    bool? isTitleAmendment,
    bool? isLegacyMigrated,
    String? legacyMigrationSource,
    String? pgcMeetingRef,
    String? mjpauMeetingRef,
    SessionSchedulingState? sessionScheduling,
    bool? isStaffCandidate,
    PanelExecutionTracking? panelTracking,
    String? waitingWith,
    bool clearPgcDecisionSnapshot = false,
    bool clearMjpauDecisionSnapshot = false,
    bool clearMjpauMinutesRecord = false,
    bool clearAssignedCycleCode = false,
    bool clearMjpauMeetingRef = false,
    bool clearOperationalHandoff = false,
    bool clearCircularResolution = false,
  }) {
    return GovernanceCase(
      id: id ?? this.id,
      candidateId: candidateId ?? this.candidateId,
      candidateName: candidateName ?? this.candidateName,
      programme: programme ?? this.programme,
      faculty: faculty ?? this.faculty,
      applicationType: applicationType ?? this.applicationType,
      orbitCaseRef: orbitCaseRef ?? this.orbitCaseRef,
      submissionDate: submissionDate ?? this.submissionDate,
      stage: stage ?? this.stage,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      currentOwner: currentOwner ?? this.currentOwner,
      backupOwner: backupOwner ?? this.backupOwner,
      team: team ?? this.team,
      managerOversight: managerOversight ?? this.managerOversight,
      ageDays: ageDays ?? this.ageDays,
      proposedCycleCode: proposedCycleCode ?? this.proposedCycleCode,
      assignedCycleCode: clearAssignedCycleCode ? null : (assignedCycleCode ?? this.assignedCycleCode),
      agendaSequence: agendaSequence ?? this.agendaSequence,
      readiness: readiness ?? this.readiness,
      governanceIssues: governanceIssues ?? this.governanceIssues,
      paper: paper ?? this.paper,
      pgcDecisionSnapshot: clearPgcDecisionSnapshot ? null : (pgcDecisionSnapshot ?? this.pgcDecisionSnapshot),
      mjpauDecisionSnapshot: clearMjpauDecisionSnapshot ? null : (mjpauDecisionSnapshot ?? this.mjpauDecisionSnapshot),
      operationalHandoff: clearOperationalHandoff ? null : (operationalHandoff ?? this.operationalHandoff),
      intake: intake ?? this.intake,
      programmeShortForm: programmeShortForm ?? this.programmeShortForm,
      explicitProgrammeLevel: explicitProgrammeLevel ?? this.explicitProgrammeLevel,
      repeatExamIndicator: repeatExamIndicator ?? this.repeatExamIndicator,
      previousResearchTitle: previousResearchTitle ?? this.previousResearchTitle,
      previousSupervisor: previousSupervisor ?? this.previousSupervisor,
      previousSupervisorRole: previousSupervisorRole ?? this.previousSupervisorRole,
      pgcDecisionStatus: pgcDecisionStatus ?? this.pgcDecisionStatus,
      mjpauSubmissionStatus: mjpauSubmissionStatus ?? this.mjpauSubmissionStatus,
      mjpauMinutesRecord: clearMjpauMinutesRecord ? null : (mjpauMinutesRecord ?? this.mjpauMinutesRecord),
      recusedMemberNames: recusedMemberNames ?? this.recusedMemberNames,
      pgcVoteTally: pgcVoteTally ?? this.pgcVoteTally,
      pgcDeliberationAmendments: pgcDeliberationAmendments ?? this.pgcDeliberationAmendments,
      pgcDecisionMethod: pgcDecisionMethod ?? this.pgcDecisionMethod,
      reopenAuditHistory: reopenAuditHistory ?? this.reopenAuditHistory,
      isAmendmentVerified: isAmendmentVerified ?? this.isAmendmentVerified,
      amendmentVerifiedBy: amendmentVerifiedBy ?? this.amendmentVerifiedBy,
      amendmentVerifiedTimestamp: amendmentVerifiedTimestamp ?? this.amendmentVerifiedTimestamp,
      candidateProposedSupervisors: candidateProposedSupervisors ?? this.candidateProposedSupervisors,
      explicitDecisionMethod: explicitDecisionMethod ?? this.explicitDecisionMethod,
      circularResolution: clearCircularResolution ? null : (circularResolution ?? this.circularResolution),
      pdEndorsement: pdEndorsement ?? this.pdEndorsement,
      oumgcVerification: oumgcVerification ?? this.oumgcVerification,
      assignedProgramDirector: assignedProgramDirector ?? this.assignedProgramDirector,
      isPdConflicted: isPdConflicted ?? this.isPdConflicted,
      pdConflictReason: pdConflictReason ?? this.pdConflictReason,
      supervisorEndorsementStatus: supervisorEndorsementStatus ?? this.supervisorEndorsementStatus,
      supervisorEndorsedAt: supervisorEndorsedAt ?? this.supervisorEndorsedAt,
      supervisorEndorsedBy: supervisorEndorsedBy ?? this.supervisorEndorsedBy,
      isNewTitle: isNewTitle ?? this.isNewTitle,
      isTitleAmendment: isTitleAmendment ?? this.isTitleAmendment,
      isLegacyMigrated: isLegacyMigrated ?? this.isLegacyMigrated,
      legacyMigrationSource: legacyMigrationSource ?? this.legacyMigrationSource,
      pgcMeetingRef: pgcMeetingRef ?? this.pgcMeetingRef,
      mjpauMeetingRef: clearMjpauMeetingRef ? null : (mjpauMeetingRef ?? this.mjpauMeetingRef),
      sessionScheduling: sessionScheduling ?? this.sessionScheduling,
      isStaffCandidate: isStaffCandidate ?? this.isStaffCandidate,
      panelTracking: panelTracking ?? this.panelTracking,
      waitingWith: waitingWith ?? _waitingWith,
    );
  }

  bool get isPgr01 => applicationType.contains('PGR01') || paper.paperTitle.toLowerCase().contains('pelantikan penyelia');
  bool get isPgr02 => applicationType.contains('PGR02') || paper.paperTitle.toLowerCase().contains('pertukaran');
  bool get isProposalDefense => applicationType.contains('PGR12-1') || applicationType.toLowerCase().contains('proposal defense') || applicationType.toLowerCase().contains('penilai');
  bool get isViva => applicationType.contains('PGR12-2') || applicationType.toLowerCase().contains('viva') || applicationType.toLowerCase().contains('pemeriksa');

  String get canonicalPaperTitle => paper.canonicalPaperTitle;

  String resolveSupervisorRole(AcademicSupervisor sup, int index) =>
      paper.resolveSupervisorRole(sup, index);

  String resolveSupervisorMalayRole(AcademicSupervisor sup, int index) =>
      paper.resolveSupervisorMalayRole(sup, index);

  String resolveSupervisorMalayRoleTitleCase(AcademicSupervisor sup, int index) =>
      paper.resolveSupervisorMalayRoleTitleCase(sup, index);

  bool isSupervisorMain(AcademicSupervisor sup, int index) =>
      paper.isSupervisorMain(sup, index);

  List<ExaminerNominee> get activeExaminers => paper.activeExaminers;
  ExaminerNominee? get vivaInternalExaminer => paper.vivaInternalExaminer;
  List<ExaminerNominee> get vivaExternalExaminers => paper.vivaExternalExaminers;
  List<ExaminerNominee> get proposedExternalAssessors => paper.proposedExternalAssessors;
  ExaminerNominee? get pdInternalAssessor => paper.pdInternalAssessor;
}

/// Formally recorded committee decision entry
class DecisionRecord {
  const DecisionRecord({
    required this.id,
    required this.committee,
    required this.cycleCode,
    required this.caseId,
    required this.candidateName,
    required this.candidateId,
    required this.applicationType,
    required this.decisionOutcome,
    required this.decisionNotes,
    this.conditions,
    required this.decisionDate,
    required this.recordedBy,
    required this.verifiedBy,
    required this.effectiveStatus,
    required this.nextStage,
  });

  final String id;
  final CommitteeType committee;
  final String cycleCode;
  final String caseId;
  final String candidateName;
  final String candidateId;
  final String applicationType;
  final String decisionOutcome; // e.g. 'Approved', 'Approved with Minor Conditions'
  final String decisionNotes;
  final String? conditions;
  final String decisionDate;
  final String recordedBy;
  final String verifiedBy;
  final String effectiveStatus;
  final GovernanceStage nextStage;
}

/// Meeting records archive item
class MeetingRecord {
  const MeetingRecord({
    required this.cycleId,
    required this.committee,
    required this.cycleCode,
    required this.meetingDate,
    required this.meetingTime,
    required this.agendaVersion,
    required this.paperBundleVersion,
    required this.totalCases,
    required this.decisionsCompleted,
    required this.meetingStatus,
    required this.minutesStatus,
    required this.authorisedRecorder,
  });

  final String cycleId;
  final CommitteeType committee;
  final String cycleCode;
  final String meetingDate;
  final String meetingTime;
  final String agendaVersion;
  final String paperBundleVersion;
  final int totalCases;
  final int decisionsCompleted;
  final String meetingStatus; // 'Completed', 'Scheduled'
  final String minutesStatus; // 'Draft Minutes Ready', 'Minutes Confirmed'
  final String authorisedRecorder;
}

/// Chronological timeline event for audit trail (DEC-403)
class GovernanceTimelineEvent {
  const GovernanceTimelineEvent({
    required this.id,
    required this.caseId,
    required this.timestamp,
    required this.title,
    required this.description,
    required this.actor,
    required this.eventType,
    this.badgeVariant = OrbitBadgeVariant.primary,
  });

  final String id;
  final String caseId;
  final String timestamp;
  final String title;
  final String description;
  final String actor;
  final String eventType;
  final OrbitBadgeVariant badgeVariant;
}

/// Pre-configured decision catalogue item
class DecisionCatalogueOption {
  const DecisionCatalogueOption({
    required this.id,
    required this.label,
    required this.description,
    required this.isApproval,
    this.requiresConditions = false,
    required this.badgeVariant,
  });

  final String id;
  final String label;
  final String description;
  final bool isApproval;
  final bool requiresConditions;
  final OrbitBadgeVariant badgeVariant;
}

// ============================================================================
// PHASE 2A-R SESSION SCHEDULING & READINESS FOUNDATION
// ============================================================================

/// Doctoral award tiers for governance panel composition rules
enum DoctoralAwardTier {
  phd,
  professionalDoc;

  String get label {
    switch (this) {
      case DoctoralAwardTier.phd:
        return 'Doctor of Philosophy (PhD)';
      case DoctoralAwardTier.professionalDoc:
        return 'Professional Doctorate (DBA/EdD/DN)';
    }
  }

  String get shortLabel {
    switch (this) {
      case DoctoralAwardTier.phd:
        return 'PhD';
      case DoctoralAwardTier.professionalDoc:
        return 'ProfDoc';
    }
  }
}

/// Exception thrown when a programme cannot be definitively resolved to an authorised doctoral tier.
/// Safeguard: Prevents guessing or silent fallback to wrong governance rules.
class UnsupportedDoctoralProgrammeException implements Exception {
  final String programme;
  final String? programmeCode;
  final String message;

  const UnsupportedDoctoralProgrammeException(this.programme, {this.programmeCode, String? message})
      : message = message ?? 'Unknown or unsupported doctoral programme: "$programme"${programmeCode != null ? " (Code: $programmeCode)" : ""}. Manual administrative review is required.';

  @override
  String toString() => 'UnsupportedDoctoralProgrammeException: $message';
}

/// Canonical registry for resolving doctoral programmes to their award tier.
/// Enforces Section 2 safeguard: Never guess or default to Professional Doctorate.
class DoctoralProgrammeRegistry {
  static const Map<String, DoctoralAwardTier> _knownProgrammes = {
    // PhD variants
    'doctor of philosophy': DoctoralAwardTier.phd,
    'doctor of philosophy (education)': DoctoralAwardTier.phd,
    'doctor of philosophy (business administration)': DoctoralAwardTier.phd,
    'doctor of philosophy (social sciences)': DoctoralAwardTier.phd,
    'doctor of philosophy (information technology)': DoctoralAwardTier.phd,
    'doctor of philosophy (data analytics)': DoctoralAwardTier.phd,
    'doctor of philosophy (arts)': DoctoralAwardTier.phd,
    'doctor of philosophy (science)': DoctoralAwardTier.phd,
    'phd': DoctoralAwardTier.phd,
    'phd (edu)': DoctoralAwardTier.phd,
    'phd (ba)': DoctoralAwardTier.phd,
    'phd (it)': DoctoralAwardTier.phd,
    'phd (arts)': DoctoralAwardTier.phd,
    'phd (sci)': DoctoralAwardTier.phd,
    'phd (data analytics)': DoctoralAwardTier.phd,
    'phd (social sciences)': DoctoralAwardTier.phd,
    'phd-edu': DoctoralAwardTier.phd,
    'phd-ba': DoctoralAwardTier.phd,
    'phd-it': DoctoralAwardTier.phd,
    'phd-arts': DoctoralAwardTier.phd,
    'phd-sci': DoctoralAwardTier.phd,
    'phd-da': DoctoralAwardTier.phd,
    'phd-soc': DoctoralAwardTier.phd,

    // Professional Doctorate - DBA
    'doctor of business administration': DoctoralAwardTier.professionalDoc,
    'doctor of business administration (dba)': DoctoralAwardTier.professionalDoc,
    'doctor of business admin': DoctoralAwardTier.professionalDoc,
    'dba': DoctoralAwardTier.professionalDoc,
    'dba-fbm': DoctoralAwardTier.professionalDoc,

    // Professional Doctorate - EdD
    'doctor of education': DoctoralAwardTier.professionalDoc,
    'doctor of education (edd)': DoctoralAwardTier.professionalDoc,
    'edd': DoctoralAwardTier.professionalDoc,
    'ed.d': DoctoralAwardTier.professionalDoc,
    'edd-fed': DoctoralAwardTier.professionalDoc,

    // Professional Doctorate - DN
    'doctor of nursing': DoctoralAwardTier.professionalDoc,
    'doctor of nursing (dn)': DoctoralAwardTier.professionalDoc,
    'dn': DoctoralAwardTier.professionalDoc,
    'dn-fca': DoctoralAwardTier.professionalDoc,
  };

  /// Resolves award tier from programme name, short form, or programme code.
  /// Returns null if not recognised (safeguard: does NOT guess).
  static DoctoralAwardTier? resolveAwardTier({
    String? programme,
    String? programmeCode,
    String? programmeShortForm,
  }) {
    if (programmeCode != null && programmeCode.trim().isNotEmpty) {
      final codeKey = programmeCode.trim().toLowerCase();
      if (_knownProgrammes.containsKey(codeKey)) {
        return _knownProgrammes[codeKey];
      }
    }
    if (programmeShortForm != null && programmeShortForm.trim().isNotEmpty) {
      final shortKey = programmeShortForm.trim().toLowerCase();
      if (_knownProgrammes.containsKey(shortKey)) {
        return _knownProgrammes[shortKey];
      }
    }
    if (programme != null && programme.trim().isNotEmpty) {
      final progKey = programme.trim().toLowerCase();
      if (_knownProgrammes.containsKey(progKey)) {
        return _knownProgrammes[progKey];
      }
    }
    return null;
  }

  /// Resolves award tier or throws [UnsupportedDoctoralProgrammeException].
  static DoctoralAwardTier resolveAwardTierOrThrow({
    String? programme,
    String? programmeCode,
    String? programmeShortForm,
  }) {
    final tier = resolveAwardTier(
      programme: programme,
      programmeCode: programmeCode,
      programmeShortForm: programmeShortForm,
    );
    if (tier == null) {
      throw UnsupportedDoctoralProgrammeException(
        programme ?? 'Unspecified',
        programmeCode: programmeCode ?? programmeShortForm,
      );
    }
    return tier;
  }
}

/// Specifications for required panel composition according to approved rules
class RequiredPanelComposition {
  const RequiredPanelComposition({
    required this.awardTier,
    required this.isStaffCandidate,
    required this.requiredInternalCount,
    required this.requiredExternalCount,
    this.requiresChairperson = true,
  });

  final DoctoralAwardTier awardTier;
  final bool isStaffCandidate;
  final int requiredInternalCount;
  final int requiredExternalCount;
  final bool requiresChairperson;

  int get totalAssessorsOrExaminers => requiredInternalCount + requiredExternalCount;

  String get summaryLabel {
    final staffTag = isStaffCandidate ? ' (OUM Staff Candidate Override)' : '';
    return '${awardTier.label}: $requiredInternalCount Internal, $requiredExternalCount External + Chairperson separately$staffTag';
  }
}

/// Resolves doctoral panel composition rules approved under Section 3
class DoctoralPanelCompositionResolver {
  const DoctoralPanelCompositionResolver();

  /// Resolves the exact panel composition rules:
  /// Normal Candidate:
  /// - PhD: 1 Internal + 2 External + Chairperson separately
  /// - DBA/EdD/DN: 1 Internal + 1 External + Chairperson separately
  ///
  /// OUM Staff Candidate Override:
  /// - PhD: 0 Internal + 3 External + Chairperson separately
  /// - DBA/EdD/DN: 0 Internal + 2 External + Chairperson separately
  ///
  /// Chairperson is NOT counted as an assessor/examiner.
  static RequiredPanelComposition resolve({
    required DoctoralAwardTier awardTier,
    bool isStaffCandidate = false,
  }) {
    if (isStaffCandidate) {
      switch (awardTier) {
        case DoctoralAwardTier.phd:
          return const RequiredPanelComposition(
            awardTier: DoctoralAwardTier.phd,
            isStaffCandidate: true,
            requiredInternalCount: 0,
            requiredExternalCount: 3,
            requiresChairperson: true,
          );
        case DoctoralAwardTier.professionalDoc:
          return const RequiredPanelComposition(
            awardTier: DoctoralAwardTier.professionalDoc,
            isStaffCandidate: true,
            requiredInternalCount: 0,
            requiredExternalCount: 2,
            requiresChairperson: true,
          );
      }
    } else {
      switch (awardTier) {
        case DoctoralAwardTier.phd:
          return const RequiredPanelComposition(
            awardTier: DoctoralAwardTier.phd,
            isStaffCandidate: false,
            requiredInternalCount: 1,
            requiredExternalCount: 2,
            requiresChairperson: true,
          );
        case DoctoralAwardTier.professionalDoc:
          return const RequiredPanelComposition(
            awardTier: DoctoralAwardTier.professionalDoc,
            isStaffCandidate: false,
            requiredInternalCount: 1,
            requiredExternalCount: 1,
            requiresChairperson: true,
          );
      }
    }
  }

  /// Convenience resolver from programme name/code
  static RequiredPanelComposition resolveForProgramme({
    String? programme,
    String? programmeCode,
    String? programmeShortForm,
    bool isStaffCandidate = false,
  }) {
    final tier = DoctoralProgrammeRegistry.resolveAwardTierOrThrow(
      programme: programme,
      programmeCode: programmeCode,
      programmeShortForm: programmeShortForm,
    );
    return resolve(awardTier: tier, isStaffCandidate: isStaffCandidate);
  }
}

/// Delivery mode of session
enum SessionDeliveryMode {
  physical,
  online,
  hybrid;

  String get label {
    switch (this) {
      case SessionDeliveryMode.physical:
        return 'Physical';
      case SessionDeliveryMode.online:
        return 'Online (MS Teams / Zoom)';
      case SessionDeliveryMode.hybrid:
        return 'Hybrid';
    }
  }
}

/// Operational scheduling lifecycle status
enum SchedulingStatus {
  notStarted,
  dateCoordinating,
  dateEstablished,
  appointmentReleased,
  finalSessionReady,
  completed;

  String get label {
    switch (this) {
      case SchedulingStatus.notStarted:
        return 'Not Started';
      case SchedulingStatus.dateCoordinating:
        return 'Date Coordinating';
      case SchedulingStatus.dateEstablished:
        return 'Session Date Established';
      case SchedulingStatus.appointmentReleased:
        return 'Appointment Released';
      case SchedulingStatus.finalSessionReady:
        return 'Final Session Ready';
      case SchedulingStatus.completed:
        return 'Session Completed';
    }
  }
}

/// Clash severity level
enum ClashSeverity {
  hardConflict,
  warning;

  String get label => this == ClashSeverity.hardConflict ? 'Hard Conflict' : 'Warning';
}

/// Record of an identified scheduling clash or warning
class SchedulingClashRecord {
  const SchedulingClashRecord({
    required this.id,
    required this.severity,
    this.participantId,
    required this.participantName,
    required this.reason,
    this.conflictingSessionRef,
    this.isResolved = false,
    this.resolvedAt,
    this.resolvedBy,
  });

  final String id;
  final ClashSeverity severity;
  final String? participantId;
  final String participantName;
  final String reason;
  final String? conflictingSessionRef;
  final bool isResolved;
  final String? resolvedAt;
  final String? resolvedBy;

  SchedulingClashRecord copyWith({
    String? id,
    ClashSeverity? severity,
    String? participantId,
    String? participantName,
    String? reason,
    String? conflictingSessionRef,
    bool? isResolved,
    String? resolvedAt,
    String? resolvedBy,
  }) {
    return SchedulingClashRecord(
      id: id ?? this.id,
      severity: severity ?? this.severity,
      participantId: participantId ?? this.participantId,
      participantName: participantName ?? this.participantName,
      reason: reason ?? this.reason,
      conflictingSessionRef: conflictingSessionRef ?? this.conflictingSessionRef,
      isResolved: isResolved ?? this.isResolved,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      resolvedBy: resolvedBy ?? this.resolvedBy,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'severity': severity.name,
    'participantId': participantId,
    'participantName': participantName,
    'reason': reason,
    'conflictingSessionRef': conflictingSessionRef,
    'isResolved': isResolved,
    'resolvedAt': resolvedAt,
    'resolvedBy': resolvedBy,
  };

  factory SchedulingClashRecord.fromJson(Map<String, dynamic> json) {
    return SchedulingClashRecord(
      id: json['id'] as String? ?? 'CLASH-${DateTime.now().millisecondsSinceEpoch}',
      severity: json['severity'] == 'warning' ? ClashSeverity.warning : ClashSeverity.hardConflict,
      participantId: json['participantId'] as String?,
      participantName: json['participantName'] as String? ?? '',
      reason: json['reason'] as String? ?? '',
      conflictingSessionRef: json['conflictingSessionRef'] as String?,
      isResolved: json['isResolved'] as bool? ?? false,
      resolvedAt: json['resolvedAt'] as String?,
      resolvedBy: json['resolvedBy'] as String?,
    );
  }
}

/// Availability response and status for a panel member with stable identity
class PanelMemberAvailability {
  const PanelMemberAvailability({
    required this.nomineeId,
    required this.displayName,
    required this.role,
    this.isExternal = false,
    this.availabilityStatus = 'Pending',
    this.isConfirmed = false,
    this.confirmedDate,
    this.alternativeDates = const [],
    this.respondedAt,
    this.notes,
  });

  final String nomineeId;
  final String displayName;
  final String role;
  final bool isExternal;
  final String availabilityStatus; // 'Pending', 'Available', 'Unavailable', 'Tentative', 'Confirmed'
  final bool isConfirmed;
  final String? confirmedDate;
  final List<String> alternativeDates;
  final String? respondedAt;
  final String? notes;

  bool get isChairperson {
    final r = role.toLowerCase();
    return r.contains('chair') || r.contains('pengerusi');
  }

  PanelMemberAvailability copyWith({
    String? nomineeId,
    String? displayName,
    String? role,
    bool? isExternal,
    String? availabilityStatus,
    bool? isConfirmed,
    String? confirmedDate,
    List<String>? alternativeDates,
    String? respondedAt,
    String? notes,
  }) {
    return PanelMemberAvailability(
      nomineeId: nomineeId ?? this.nomineeId,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      isExternal: isExternal ?? this.isExternal,
      availabilityStatus: availabilityStatus ?? this.availabilityStatus,
      isConfirmed: isConfirmed ?? this.isConfirmed,
      confirmedDate: confirmedDate ?? this.confirmedDate,
      alternativeDates: alternativeDates ?? this.alternativeDates,
      respondedAt: respondedAt ?? this.respondedAt,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
    'nomineeId': nomineeId,
    'displayName': displayName,
    'role': role,
    'isExternal': isExternal,
    'availabilityStatus': availabilityStatus,
    'isConfirmed': isConfirmed,
    'confirmedDate': confirmedDate,
    'alternativeDates': alternativeDates,
    'respondedAt': respondedAt,
    'notes': notes,
  };

  factory PanelMemberAvailability.fromJson(Map<String, dynamic> json) {
    return PanelMemberAvailability(
      nomineeId: json['nomineeId'] as String? ?? 'NOM-${DateTime.now().millisecondsSinceEpoch}',
      displayName: json['displayName'] as String? ?? '',
      role: json['role'] as String? ?? '',
      isExternal: json['isExternal'] as bool? ?? false,
      availabilityStatus: json['availabilityStatus'] as String? ?? 'Pending',
      isConfirmed: json['isConfirmed'] as bool? ?? false,
      confirmedDate: json['confirmedDate'] as String?,
      alternativeDates: (json['alternativeDates'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [],
      respondedAt: json['respondedAt'] as String?,
      notes: json['notes'] as String?,
    );
  }
}

/// Canonical operational scheduling source of truth for PD and Viva sessions.
class SessionSchedulingState {
  const SessionSchedulingState({
    required this.id,
    required this.caseId,
    required this.orbitCaseRef,
    required this.applicationType,
    required this.candidateId,
    required this.candidateName,
    this.isStaffCandidate = false,
    this.awardTier,
    this.scheduledDate,
    this.scheduledTime,
    this.deliveryMode,
    this.venueOrLink,
    this.status = SchedulingStatus.notStarted,
    this.candidateAvailable = false,
    this.memberAvailabilities = const [],
    this.clashRecords = const [],
    this.chairpersonNomineeId,
    this.chairpersonName,
    this.chairpersonConfirmed = false,
    this.actualDispatchDate,
    this.readingDueDate,
    this.dateEstablishedAt,
    this.dateEstablishedBy,
    this.appointmentReleasedAt,
    this.finalReadinessVerifiedAt,
    this.sessionLogistics,
    this.notes,
  });

  final String id;
  final String caseId;
  final String orbitCaseRef;
  final String applicationType;
  final String candidateId;
  final String candidateName;
  final bool isStaffCandidate;
  final DoctoralAwardTier? awardTier;
  final String? scheduledDate;
  final String? scheduledTime;
  final SessionDeliveryMode? deliveryMode;
  final String? venueOrLink;
  final SchedulingStatus status;
  final bool candidateAvailable;
  final List<PanelMemberAvailability> memberAvailabilities;
  final List<SchedulingClashRecord> clashRecords;
  final String? chairpersonNomineeId;
  final String? chairpersonName;
  final bool chairpersonConfirmed;
  final String? actualDispatchDate;
  final String? readingDueDate;
  final String? dateEstablishedAt;
  final String? dateEstablishedBy;
  final String? appointmentReleasedAt;
  final String? finalReadinessVerifiedAt;
  final SessionLogisticsRecord? sessionLogistics;
  final String? notes;

  bool get hasHardConflicts => clashRecords.any((c) => c.severity == ClashSeverity.hardConflict && !c.isResolved);
  bool get hasWarnings => clashRecords.any((c) => c.severity == ClashSeverity.warning && !c.isResolved);

  bool get isLogisticsReady =>
      sessionLogistics?.isReady ?? (venueOrLink != null && venueOrLink!.trim().isNotEmpty);

  /// Checks if required assessors/examiners availability is established.
  /// Does NOT require chairperson confirmation.
  bool get areRequiredAssessorsAvailable {
    final assessorMembers = memberAvailabilities.where((m) => !m.isChairperson).toList();
    if (assessorMembers.isEmpty) return false;
    return assessorMembers.every((m) => m.isConfirmed || m.availabilityStatus == 'Available' || m.availabilityStatus == 'Confirmed');
  }

  /// Session Date Established milestone:
  /// Requires:
  /// - candidate/session availability reconciled
  /// - required assessor/examiner availability established
  /// - confirmed date
  /// - confirmed time
  /// - session delivery mode identified
  /// - no unresolved HARD scheduling conflict
  ///
  /// Chairperson confirmation is NOT required.
  bool get isSessionDateEstablished {
    if (!candidateAvailable) return false;
    if (scheduledDate == null || scheduledDate!.trim().isEmpty) return false;
    if (scheduledTime == null || scheduledTime!.trim().isEmpty) return false;
    if (deliveryMode == null) return false;
    if (hasHardConflicts) return false;
    return true;
  }

  SessionSchedulingState copyWith({
    String? id,
    String? caseId,
    String? orbitCaseRef,
    String? applicationType,
    String? candidateId,
    String? candidateName,
    bool? isStaffCandidate,
    DoctoralAwardTier? awardTier,
    String? scheduledDate,
    String? scheduledTime,
    SessionDeliveryMode? deliveryMode,
    String? venueOrLink,
    SchedulingStatus? status,
    bool? candidateAvailable,
    List<PanelMemberAvailability>? memberAvailabilities,
    List<SchedulingClashRecord>? clashRecords,
    String? chairpersonNomineeId,
    String? chairpersonName,
    bool? chairpersonConfirmed,
    String? actualDispatchDate,
    String? readingDueDate,
    String? dateEstablishedAt,
    String? dateEstablishedBy,
    String? appointmentReleasedAt,
    String? finalReadinessVerifiedAt,
    SessionLogisticsRecord? sessionLogistics,
    String? notes,
  }) {
    return SessionSchedulingState(
      id: id ?? this.id,
      caseId: caseId ?? this.caseId,
      orbitCaseRef: orbitCaseRef ?? this.orbitCaseRef,
      applicationType: applicationType ?? this.applicationType,
      candidateId: candidateId ?? this.candidateId,
      candidateName: candidateName ?? this.candidateName,
      isStaffCandidate: isStaffCandidate ?? this.isStaffCandidate,
      awardTier: awardTier ?? this.awardTier,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      deliveryMode: deliveryMode ?? this.deliveryMode,
      venueOrLink: venueOrLink ?? this.venueOrLink,
      status: status ?? this.status,
      candidateAvailable: candidateAvailable ?? this.candidateAvailable,
      memberAvailabilities: memberAvailabilities ?? this.memberAvailabilities,
      clashRecords: clashRecords ?? this.clashRecords,
      chairpersonNomineeId: chairpersonNomineeId ?? this.chairpersonNomineeId,
      chairpersonName: chairpersonName ?? this.chairpersonName,
      chairpersonConfirmed: chairpersonConfirmed ?? this.chairpersonConfirmed,
      actualDispatchDate: actualDispatchDate ?? this.actualDispatchDate,
      readingDueDate: readingDueDate ?? this.readingDueDate,
      dateEstablishedAt: dateEstablishedAt ?? this.dateEstablishedAt,
      dateEstablishedBy: dateEstablishedBy ?? this.dateEstablishedBy,
      appointmentReleasedAt: appointmentReleasedAt ?? this.appointmentReleasedAt,
      finalReadinessVerifiedAt: finalReadinessVerifiedAt ?? this.finalReadinessVerifiedAt,
      sessionLogistics: sessionLogistics ?? this.sessionLogistics,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'caseId': caseId,
    'orbitCaseRef': orbitCaseRef,
    'applicationType': applicationType,
    'candidateId': candidateId,
    'candidateName': candidateName,
    'isStaffCandidate': isStaffCandidate,
    'awardTier': awardTier?.name,
    'scheduledDate': scheduledDate,
    'scheduledTime': scheduledTime,
    'deliveryMode': deliveryMode?.name,
    'venueOrLink': venueOrLink,
    'status': status.name,
    'candidateAvailable': candidateAvailable,
    'memberAvailabilities': memberAvailabilities.map((m) => m.toJson()).toList(),
    'clashRecords': clashRecords.map((c) => c.toJson()).toList(),
    'chairpersonNomineeId': chairpersonNomineeId,
    'chairpersonName': chairpersonName,
    'chairpersonConfirmed': chairpersonConfirmed,
    'actualDispatchDate': actualDispatchDate,
    'readingDueDate': readingDueDate,
    'dateEstablishedAt': dateEstablishedAt,
    'dateEstablishedBy': dateEstablishedBy,
    'appointmentReleasedAt': appointmentReleasedAt,
    'finalReadinessVerifiedAt': finalReadinessVerifiedAt,
    if (sessionLogistics != null) 'sessionLogistics': sessionLogistics!.toJson(),
    'notes': notes,
  };

  factory SessionSchedulingState.fromJson(Map<String, dynamic> json) {
    DoctoralAwardTier? resolvedTier;
    if (json['awardTier'] != null) {
      resolvedTier = json['awardTier'] == 'phd' ? DoctoralAwardTier.phd : DoctoralAwardTier.professionalDoc;
    }

    SessionDeliveryMode? resolvedMode;
    if (json['deliveryMode'] != null) {
      resolvedMode = SessionDeliveryMode.values.firstWhere(
        (m) => m.name == json['deliveryMode'],
        orElse: () => SessionDeliveryMode.physical,
      );
    }

    SchedulingStatus resolvedStatus = SchedulingStatus.notStarted;
    if (json['status'] != null) {
      resolvedStatus = SchedulingStatus.values.firstWhere(
        (s) => s.name == json['status'],
        orElse: () => SchedulingStatus.notStarted,
      );
    }

    return SessionSchedulingState(
      id: json['id'] as String? ?? 'SCHED-${DateTime.now().millisecondsSinceEpoch}',
      caseId: json['caseId'] as String? ?? '',
      orbitCaseRef: json['orbitCaseRef'] as String? ?? '',
      applicationType: json['applicationType'] as String? ?? '',
      candidateId: json['candidateId'] as String? ?? '',
      candidateName: json['candidateName'] as String? ?? '',
      isStaffCandidate: json['isStaffCandidate'] as bool? ?? false,
      awardTier: resolvedTier,
      scheduledDate: json['scheduledDate'] as String?,
      scheduledTime: json['scheduledTime'] as String?,
      deliveryMode: resolvedMode,
      venueOrLink: json['venueOrLink'] as String?,
      status: resolvedStatus,
      candidateAvailable: json['candidateAvailable'] as bool? ?? false,
      memberAvailabilities: (json['memberAvailabilities'] as List<dynamic>?)
              ?.map((e) => PanelMemberAvailability.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      clashRecords: (json['clashRecords'] as List<dynamic>?)
              ?.map((e) => SchedulingClashRecord.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      chairpersonNomineeId: json['chairpersonNomineeId'] as String?,
      chairpersonName: json['chairpersonName'] as String?,
      chairpersonConfirmed: json['chairpersonConfirmed'] as bool? ?? false,
      actualDispatchDate: json['actualDispatchDate'] as String?,
      readingDueDate: json['readingDueDate'] as String?,
      dateEstablishedAt: json['dateEstablishedAt'] as String?,
      dateEstablishedBy: json['dateEstablishedBy'] as String?,
      appointmentReleasedAt: json['appointmentReleasedAt'] as String?,
      finalReadinessVerifiedAt: json['finalReadinessVerifiedAt'] as String?,
      sessionLogistics: json['sessionLogistics'] != null
          ? SessionLogisticsRecord.fromJson(json['sessionLogistics'] as Map<String, dynamic>)
          : null,
      notes: json['notes'] as String?,
    );
  }
}

/// Evaluates whether assessor/examiner appointment release is operationally permissible.
/// Chairperson does NOT block this gate.
class AppointmentReleaseReadiness {
  const AppointmentReleaseReadiness({
    required this.isReady,
    required this.sessionDateEstablished,
    required this.assessorsAvailable,
    required this.noHardConflicts,
    required this.missingGates,
    required this.summary,
  });

  final bool isReady;
  final bool sessionDateEstablished;
  final bool assessorsAvailable;
  final bool noHardConflicts;
  final List<String> missingGates;
  final String summary;

  static AppointmentReleaseReadiness evaluate(
    SessionSchedulingState state, {
    RequiredPanelComposition? composition,
  }) {
    final missing = <String>[];
    final dateEstablished = state.isSessionDateEstablished;
    if (!dateEstablished) {
      missing.add('Session date and time not yet established');
    }

    final assessorMembers = state.memberAvailabilities.where((m) => !m.isChairperson).toList();
    final confirmedAssessors = assessorMembers.where((m) => m.isConfirmed || m.availabilityStatus == 'Available' || m.availabilityStatus == 'Confirmed').length;
    final requiredAssessorCount = composition?.totalAssessorsOrExaminers ?? (assessorMembers.isNotEmpty ? assessorMembers.length : 2);
    final assessorsAvailable = confirmedAssessors >= requiredAssessorCount && assessorMembers.isNotEmpty;
    if (!assessorsAvailable) {
      missing.add('Required assessor/examiner availability incomplete ($confirmedAssessors/$requiredAssessorCount confirmed)');
    }

    final noHardConflicts = !state.hasHardConflicts;
    if (!noHardConflicts) {
      missing.add('Unresolved hard scheduling conflict detected');
    }

    final isReady = dateEstablished && assessorsAvailable && noHardConflicts;
    return AppointmentReleaseReadiness(
      isReady: isReady,
      sessionDateEstablished: dateEstablished,
      assessorsAvailable: assessorsAvailable,
      noHardConflicts: noHardConflicts,
      missingGates: missing,
      summary: isReady
          ? 'APPOINTMENT RELEASE READY: Session date established and required assessor/examiner availability reconciled. (Chairperson coordination in parallel).'
          : 'APPOINTMENT RELEASE BLOCKED: ${missing.join("; ")}',
    );
  }
}

/// Evaluates whether the PD/Viva session is ready to sit / proceed.
/// Chairperson confirmation IS required here.
class FinalSessionReadiness {
  const FinalSessionReadiness({
    required this.isReady,
    required this.appointmentReleaseReady,
    required this.chairpersonConfirmed,
    required this.timelineValid,
    required this.panelCompositionSatisfied,
    required this.missingGates,
    required this.summary,
  });

  final bool isReady;
  final bool appointmentReleaseReady;
  final bool chairpersonConfirmed;
  final bool timelineValid;
  final bool panelCompositionSatisfied;
  final List<String> missingGates;
  final String summary;

  static FinalSessionReadiness evaluate(
    SessionSchedulingState state, {
    RequiredPanelComposition? composition,
    DateTime? actualDispatchDate,
  }) {
    final missing = <String>[];
    final apptReadiness = AppointmentReleaseReadiness.evaluate(state, composition: composition);
    if (!apptReadiness.isReady) {
      missing.addAll(apptReadiness.missingGates);
    }

    // Chairperson is strictly required for Final Session Readiness
    final chairConfirmed = state.chairpersonConfirmed;
    if (!chairConfirmed) {
      missing.add('Chairperson confirmation required for final session readiness');
    }

    // Reading period timeline check
    bool timelineValid = true;
    final dispatchToEvaluate = actualDispatchDate ?? (state.actualDispatchDate != null ? DateTime.tryParse(state.actualDispatchDate!) : null);
    if (dispatchToEvaluate != null && state.scheduledDate != null) {
      final sessionDate = DateTime.tryParse(state.scheduledDate!);
      if (sessionDate != null) {
        final timelineResult = TimelineGuard.validate(
          actualDispatchDate: dispatchToEvaluate,
          scheduledSessionDate: sessionDate,
          applicationType: state.applicationType,
        );
        timelineValid = timelineResult.isValid;
        if (!timelineValid) {
          missing.add(timelineResult.statusLabel);
        }
      }
    }

    // Panel composition checks
    bool panelSatisfied = true;
    if (composition != null) {
      final internalCount = state.memberAvailabilities.where((m) => !m.isChairperson && !m.isExternal && (m.isConfirmed || m.availabilityStatus == 'Available' || m.availabilityStatus == 'Confirmed')).length;
      final externalCount = state.memberAvailabilities.where((m) => !m.isChairperson && m.isExternal && (m.isConfirmed || m.availabilityStatus == 'Available' || m.availabilityStatus == 'Confirmed')).length;
      if (internalCount < composition.requiredInternalCount || externalCount < composition.requiredExternalCount) {
        panelSatisfied = false;
        missing.add('Panel composition quota unmet (Internal: $internalCount/${composition.requiredInternalCount}, External: $externalCount/${composition.requiredExternalCount})');
      }
    }

    final isReady = apptReadiness.isReady && chairConfirmed && timelineValid && panelSatisfied;
    return FinalSessionReadiness(
      isReady: isReady,
      appointmentReleaseReady: apptReadiness.isReady,
      chairpersonConfirmed: chairConfirmed,
      timelineValid: timelineValid,
      panelCompositionSatisfied: panelSatisfied,
      missingGates: missing,
      summary: isReady
          ? 'FINAL SESSION READY: All governance, panel, chairperson, and timeline gates satisfied.'
          : 'FINAL SESSION NOT READY: ${missing.join("; ")}',
    );
  }
}

// ============================================================================
// PHASE 2B-1 CORE PGR12 OPERATIONAL DATA & TRACKING FOUNDATION
// ============================================================================

/// Status of individual nominee appointment
enum NomineeAppointmentStatus {
  notReady,
  readyToRelease,
  released,
  accepted,
  declined,
  replacementRequired;

  String get label {
    switch (this) {
      case NomineeAppointmentStatus.notReady:
        return 'Not Ready';
      case NomineeAppointmentStatus.readyToRelease:
        return 'Ready to Release';
      case NomineeAppointmentStatus.released:
        return 'Appointment Released';
      case NomineeAppointmentStatus.accepted:
        return 'Appointment Accepted';
      case NomineeAppointmentStatus.declined:
        return 'Appointment Declined';
      case NomineeAppointmentStatus.replacementRequired:
        return 'Replacement Required';
    }
  }
}

/// Status of individual nominee Conflict of Interest (COI) declaration
enum NomineeCoiStatus {
  pendingDeclaration,
  declaredClear,
  conflictIdentified,
  governanceReviewRequired;

  String get label {
    switch (this) {
      case NomineeCoiStatus.pendingDeclaration:
        return 'Pending COI Declaration';
      case NomineeCoiStatus.declaredClear:
        return 'COI Declared & Verified Clear';
      case NomineeCoiStatus.conflictIdentified:
        return 'Conflict Identified / Disclosed';
      case NomineeCoiStatus.governanceReviewRequired:
        return 'Governance Review Required';
    }
  }
}

/// Status of individual assessor/examiner report receipt
enum ReportReceiptStatus {
  pending,
  submittedOnTime,
  submittedLate,
  overdue;

  String get label {
    switch (this) {
      case ReportReceiptStatus.pending:
        return 'Report Pending';
      case ReportReceiptStatus.submittedOnTime:
        return 'Report Submitted (On Time)';
      case ReportReceiptStatus.submittedLate:
        return 'Report Submitted (Late)';
      case ReportReceiptStatus.overdue:
        return 'Report Overdue';
    }
  }
}

/// Structured per-member operational execution record
class MemberExecutionRecord {
  const MemberExecutionRecord({
    required this.nomineeId,
    required this.displayName,
    required this.role,
    this.isExternal = false,
    this.appointmentStatus = NomineeAppointmentStatus.notReady,
    this.appointmentReleasedAt,
    this.appointmentAcceptedAt,
    this.appointmentDeclinedAt,
    this.appointmentDeclineReason,
    this.coiStatus = NomineeCoiStatus.pendingDeclaration,
    this.coiDeclaredAt,
    this.coiEvidenceRef,
    this.coiConflictNotes,
    this.actualDispatchDate,
    this.documentVersion,
    this.dispatchEvidenceRef,
    this.readingDueDate,
    this.reportStatus = ReportReceiptStatus.pending,
    this.reportReceivedAt,
    this.reportDocumentRef,
  });

  final String nomineeId;
  final String displayName;
  final String role;
  final bool isExternal;
  final NomineeAppointmentStatus appointmentStatus;
  final String? appointmentReleasedAt;
  final String? appointmentAcceptedAt;
  final String? appointmentDeclinedAt;
  final String? appointmentDeclineReason;
  final NomineeCoiStatus coiStatus;
  final String? coiDeclaredAt;
  final String? coiEvidenceRef;
  final String? coiConflictNotes;
  final String? actualDispatchDate;
  final String? documentVersion;
  final String? dispatchEvidenceRef;
  final String? readingDueDate;
  final ReportReceiptStatus reportStatus;
  final String? reportReceivedAt;
  final String? reportDocumentRef;

  bool get isAppointmentAccepted => appointmentStatus == NomineeAppointmentStatus.accepted;
  bool get isCoiClear => coiStatus == NomineeCoiStatus.declaredClear;

  /// Critical Gate: Document dispatch requires BOTH Appointment Accepted AND COI Clear.
  bool get isClearedForDispatch => isAppointmentAccepted && isCoiClear;

  bool get isDispatched => actualDispatchDate != null && actualDispatchDate!.trim().isNotEmpty;

  bool get isReportReceived =>
      reportStatus == ReportReceiptStatus.submittedOnTime ||
      reportStatus == ReportReceiptStatus.submittedLate ||
      (reportReceivedAt != null && reportReceivedAt!.trim().isNotEmpty);

  MemberExecutionRecord copyWith({
    String? nomineeId,
    String? displayName,
    String? role,
    bool? isExternal,
    NomineeAppointmentStatus? appointmentStatus,
    String? appointmentReleasedAt,
    String? appointmentAcceptedAt,
    String? appointmentDeclinedAt,
    String? appointmentDeclineReason,
    NomineeCoiStatus? coiStatus,
    String? coiDeclaredAt,
    String? coiEvidenceRef,
    String? coiConflictNotes,
    String? actualDispatchDate,
    String? documentVersion,
    String? dispatchEvidenceRef,
    String? readingDueDate,
    ReportReceiptStatus? reportStatus,
    String? reportReceivedAt,
    String? reportDocumentRef,
  }) {
    return MemberExecutionRecord(
      nomineeId: nomineeId ?? this.nomineeId,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      isExternal: isExternal ?? this.isExternal,
      appointmentStatus: appointmentStatus ?? this.appointmentStatus,
      appointmentReleasedAt: appointmentReleasedAt ?? this.appointmentReleasedAt,
      appointmentAcceptedAt: appointmentAcceptedAt ?? this.appointmentAcceptedAt,
      appointmentDeclinedAt: appointmentDeclinedAt ?? this.appointmentDeclinedAt,
      appointmentDeclineReason: appointmentDeclineReason ?? this.appointmentDeclineReason,
      coiStatus: coiStatus ?? this.coiStatus,
      coiDeclaredAt: coiDeclaredAt ?? this.coiDeclaredAt,
      coiEvidenceRef: coiEvidenceRef ?? this.coiEvidenceRef,
      coiConflictNotes: coiConflictNotes ?? this.coiConflictNotes,
      actualDispatchDate: actualDispatchDate ?? this.actualDispatchDate,
      documentVersion: documentVersion ?? this.documentVersion,
      dispatchEvidenceRef: dispatchEvidenceRef ?? this.dispatchEvidenceRef,
      readingDueDate: readingDueDate ?? this.readingDueDate,
      reportStatus: reportStatus ?? this.reportStatus,
      reportReceivedAt: reportReceivedAt ?? this.reportReceivedAt,
      reportDocumentRef: reportDocumentRef ?? this.reportDocumentRef,
    );
  }

  Map<String, dynamic> toJson() => {
    'nomineeId': nomineeId,
    'displayName': displayName,
    'role': role,
    'isExternal': isExternal,
    'appointmentStatus': appointmentStatus.name,
    'appointmentReleasedAt': appointmentReleasedAt,
    'appointmentAcceptedAt': appointmentAcceptedAt,
    'appointmentDeclinedAt': appointmentDeclinedAt,
    'appointmentDeclineReason': appointmentDeclineReason,
    'coiStatus': coiStatus.name,
    'coiDeclaredAt': coiDeclaredAt,
    'coiEvidenceRef': coiEvidenceRef,
    'coiConflictNotes': coiConflictNotes,
    'actualDispatchDate': actualDispatchDate,
    'documentVersion': documentVersion,
    'dispatchEvidenceRef': dispatchEvidenceRef,
    'readingDueDate': readingDueDate,
    'reportStatus': reportStatus.name,
    'reportReceivedAt': reportReceivedAt,
    'reportDocumentRef': reportDocumentRef,
  };

  factory MemberExecutionRecord.fromJson(Map<String, dynamic> json) {
    NomineeAppointmentStatus apptStatus = NomineeAppointmentStatus.notReady;
    if (json['appointmentStatus'] != null) {
      apptStatus = NomineeAppointmentStatus.values.firstWhere(
        (e) => e.name == json['appointmentStatus'],
        orElse: () => NomineeAppointmentStatus.notReady,
      );
    }

    NomineeCoiStatus coiStat = NomineeCoiStatus.pendingDeclaration;
    if (json['coiStatus'] != null) {
      coiStat = NomineeCoiStatus.values.firstWhere(
        (e) => e.name == json['coiStatus'],
        orElse: () => NomineeCoiStatus.pendingDeclaration,
      );
    }

    ReportReceiptStatus repStatus = ReportReceiptStatus.pending;
    if (json['reportStatus'] != null) {
      repStatus = ReportReceiptStatus.values.firstWhere(
        (e) => e.name == json['reportStatus'],
        orElse: () => ReportReceiptStatus.pending,
      );
    }

    return MemberExecutionRecord(
      nomineeId: json['nomineeId'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      role: json['role'] as String? ?? '',
      isExternal: json['isExternal'] as bool? ?? false,
      appointmentStatus: apptStatus,
      appointmentReleasedAt: json['appointmentReleasedAt'] as String?,
      appointmentAcceptedAt: json['appointmentAcceptedAt'] as String?,
      appointmentDeclinedAt: json['appointmentDeclinedAt'] as String?,
      appointmentDeclineReason: json['appointmentDeclineReason'] as String?,
      coiStatus: coiStat,
      coiDeclaredAt: json['coiDeclaredAt'] as String?,
      coiEvidenceRef: json['coiEvidenceRef'] as String?,
      coiConflictNotes: json['coiConflictNotes'] as String?,
      actualDispatchDate: json['actualDispatchDate'] as String?,
      documentVersion: json['documentVersion'] as String?,
      dispatchEvidenceRef: json['dispatchEvidenceRef'] as String?,
      readingDueDate: json['readingDueDate'] as String?,
      reportStatus: repStatus,
      reportReceivedAt: json['reportReceivedAt'] as String?,
      reportDocumentRef: json['reportDocumentRef'] as String?,
    );
  }
}

/// Structured Chairperson execution record
class ChairpersonExecutionRecord {
  const ChairpersonExecutionRecord({
    required this.nomineeId,
    required this.displayName,
    this.isConfirmed = false,
    this.confirmedAt,
    this.notes,
  });

  final String nomineeId;
  final String displayName;
  final bool isConfirmed;
  final String? confirmedAt;
  final String? notes;

  ChairpersonExecutionRecord copyWith({
    String? nomineeId,
    String? displayName,
    bool? isConfirmed,
    String? confirmedAt,
    String? notes,
  }) {
    return ChairpersonExecutionRecord(
      nomineeId: nomineeId ?? this.nomineeId,
      displayName: displayName ?? this.displayName,
      isConfirmed: isConfirmed ?? this.isConfirmed,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
    'nomineeId': nomineeId,
    'displayName': displayName,
    'isConfirmed': isConfirmed,
    'confirmedAt': confirmedAt,
    'notes': notes,
  };

  factory ChairpersonExecutionRecord.fromJson(Map<String, dynamic> json) {
    return ChairpersonExecutionRecord(
      nomineeId: json['nomineeId'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      isConfirmed: json['isConfirmed'] as bool? ?? false,
      confirmedAt: json['confirmedAt'] as String?,
      notes: json['notes'] as String?,
    );
  }
}

/// Overall panel execution tracking container
class PanelExecutionTracking {
  const PanelExecutionTracking({
    this.members = const [],
    this.chairperson,
  });

  final List<MemberExecutionRecord> members;
  final ChairpersonExecutionRecord? chairperson;

  bool get areAllAppointmentsReleased =>
      members.isNotEmpty &&
      members.every((m) =>
          m.appointmentStatus != NomineeAppointmentStatus.notReady &&
          m.appointmentStatus != NomineeAppointmentStatus.readyToRelease);

  bool get areAllAcceptancesComplete =>
      members.isNotEmpty && members.every((m) => m.isAppointmentAccepted);

  bool get areAllCoiClear =>
      members.isNotEmpty && members.every((m) => m.isCoiClear);

  bool get areAllDispatchesComplete =>
      members.isNotEmpty && members.every((m) => m.isDispatched);

  bool get areAllReportsReceived =>
      members.isNotEmpty && members.every((m) => m.isReportReceived);

  bool get isChairpersonReady =>
      chairperson != null && chairperson!.isConfirmed;

  int get totalMembersCount => members.length;
  int get acceptedMembersCount => members.where((m) => m.isAppointmentAccepted).length;
  int get coiClearMembersCount => members.where((m) => m.isCoiClear).length;
  int get dispatchedMembersCount => members.where((m) => m.isDispatched).length;
  int get reportsReceivedCount => members.where((m) => m.isReportReceived).length;

  double get appointmentProgressRatio =>
      members.isEmpty ? 0.0 : (acceptedMembersCount + coiClearMembersCount) / (members.length * 2);
  double get dispatchProgressRatio =>
      members.isEmpty ? 0.0 : dispatchedMembersCount / members.length;
  double get reportProgressRatio =>
      members.isEmpty ? 0.0 : reportsReceivedCount / members.length;

  MemberExecutionRecord? getMember(String nomineeId) {
    final normId = nomineeId.trim().toLowerCase();
    for (final m in members) {
      if (m.nomineeId.trim().toLowerCase() == normId || m.displayName.trim().toLowerCase() == normId) {
        return m;
      }
    }
    return null;
  }

  PanelExecutionTracking updateMember(MemberExecutionRecord updated) {
    final updatedList = members.map((m) {
      if (m.nomineeId == updated.nomineeId || m.displayName == updated.displayName) {
        return updated;
      }
      return m;
    }).toList();
    return copyWith(members: updatedList);
  }

  PanelExecutionTracking copyWith({
    List<MemberExecutionRecord>? members,
    ChairpersonExecutionRecord? chairperson,
  }) {
    return PanelExecutionTracking(
      members: members ?? this.members,
      chairperson: chairperson ?? this.chairperson,
    );
  }

  Map<String, dynamic> toJson() => {
    'members': members.map((m) => m.toJson()).toList(),
    if (chairperson != null) 'chairperson': chairperson!.toJson(),
  };

  factory PanelExecutionTracking.fromJson(Map<String, dynamic> json) {
    return PanelExecutionTracking(
      members: (json['members'] as List<dynamic>?)
              ?.map((e) => MemberExecutionRecord.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      chairperson: json['chairperson'] != null
          ? ChairpersonExecutionRecord.fromJson(json['chairperson'] as Map<String, dynamic>)
          : null,
    );
  }
}

/// Helper for Chairperson role-clash detection using stable identifiers
class ChairpersonRoleClashDetector {
  const ChairpersonRoleClashDetector();

  /// Validates that prospective chairperson does NOT clash with Candidate Supervisors or Assessors/Examiners.
  /// Rule: Chairperson != Supervisor AND Chairperson != Assessor/Examiner.
  /// Stable Person ID is primary authoritative comparison; normalized name is legacy fallback.
  static bool hasRoleClash({
    required String chairpersonPersonIdOrName,
    String? chairpersonPersonId,
    required List<AcademicSupervisor> supervisors,
    required List<ExaminerNominee> examinerNominees,
  }) {
    final chairId = (chairpersonPersonId != null && chairpersonPersonId.trim().isNotEmpty)
        ? chairpersonPersonId.trim().toLowerCase()
        : null;
    final normalizedChair = _normalizeIdentifier(chairpersonPersonIdOrName);
    if (normalizedChair.isEmpty && chairId == null) return false;

    // 1. Clash with Supervisors
    for (final sup in supervisors) {
      if (chairId != null && sup.email.isNotEmpty && chairId == sup.email.toLowerCase()) {
        return true;
      }
      if (normalizedChair.isNotEmpty && _normalizeIdentifier(sup.name) == normalizedChair) {
        return true;
      }
    }

    // 2. Clash with Assessors / Examiners
    for (final nom in examinerNominees) {
      if (chairId != null && nom.id != null && chairId == nom.id!.toLowerCase()) {
        return true;
      }
      if (nom.id != null && _normalizeIdentifier(nom.id!) == normalizedChair) {
        return true;
      }
      if (normalizedChair.isNotEmpty && _normalizeIdentifier(nom.name) == normalizedChair) {
        return true;
      }
    }

    return false;
  }

  static String _normalizeIdentifier(String raw) {
    return raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }
}

/// Thrown when an invalid operational state transition is attempted
class InvalidStateTransitionException implements Exception {
  const InvalidStateTransitionException(this.message);
  final String message;

  @override
  String toString() => 'InvalidStateTransitionException: $message';
}

/// Structured record for PD / Viva session logistics and notice readiness (TASK-06)
class SessionLogisticsRecord {
  const SessionLogisticsRecord({
    this.deliveryMode = SessionDeliveryMode.online,
    this.meetingPlatform = 'Google Meet',
    this.meetingUrl = 'https://meet.google.com/oum-viva-session',
    this.isNoticeIssued = false,
    this.noticeIssuedAt,
    this.isCalendarInviteSent = false,
    this.calendarInviteSentAt,
    this.briefingPackNotes,
  });

  final SessionDeliveryMode deliveryMode;
  final String meetingPlatform;
  final String meetingUrl;
  final bool isNoticeIssued;
  final String? noticeIssuedAt;
  final bool isCalendarInviteSent;
  final String? calendarInviteSentAt;
  final String? briefingPackNotes;

  /// Authoritative readiness check: confirmed Google Meet / approved online meeting link and notice ready.
  /// Briefing pack is optional metadata.
  bool get isReady =>
      meetingUrl.trim().isNotEmpty &&
      isNoticeIssued &&
      isCalendarInviteSent;

  SessionLogisticsRecord copyWith({
    SessionDeliveryMode? deliveryMode,
    String? meetingPlatform,
    String? meetingUrl,
    bool? isNoticeIssued,
    String? noticeIssuedAt,
    bool? isCalendarInviteSent,
    String? calendarInviteSentAt,
    String? briefingPackNotes,
  }) {
    return SessionLogisticsRecord(
      deliveryMode: deliveryMode ?? this.deliveryMode,
      meetingPlatform: meetingPlatform ?? this.meetingPlatform,
      meetingUrl: meetingUrl ?? this.meetingUrl,
      isNoticeIssued: isNoticeIssued ?? this.isNoticeIssued,
      noticeIssuedAt: noticeIssuedAt ?? this.noticeIssuedAt,
      isCalendarInviteSent: isCalendarInviteSent ?? this.isCalendarInviteSent,
      calendarInviteSentAt: calendarInviteSentAt ?? this.calendarInviteSentAt,
      briefingPackNotes: briefingPackNotes ?? this.briefingPackNotes,
    );
  }

  Map<String, dynamic> toJson() => {
    'deliveryMode': deliveryMode.name,
    'meetingPlatform': meetingPlatform,
    'meetingUrl': meetingUrl,
    'isNoticeIssued': isNoticeIssued,
    'noticeIssuedAt': noticeIssuedAt,
    'isCalendarInviteSent': isCalendarInviteSent,
    'calendarInviteSentAt': calendarInviteSentAt,
    if (briefingPackNotes != null) 'briefingPackNotes': briefingPackNotes,
  };

  factory SessionLogisticsRecord.fromJson(Map<String, dynamic> json) {
    SessionDeliveryMode mode = SessionDeliveryMode.online;
    if (json['deliveryMode'] != null) {
      mode = SessionDeliveryMode.values.firstWhere(
        (e) => e.name == json['deliveryMode'],
        orElse: () => SessionDeliveryMode.online,
      );
    }
    return SessionLogisticsRecord(
      deliveryMode: mode,
      meetingPlatform: json['meetingPlatform'] as String? ?? 'Google Meet',
      meetingUrl: json['meetingUrl'] as String? ?? '',
      isNoticeIssued: json['isNoticeIssued'] as bool? ?? false,
      noticeIssuedAt: json['noticeIssuedAt'] as String?,
      isCalendarInviteSent: json['isCalendarInviteSent'] as bool? ?? false,
      calendarInviteSentAt: json['calendarInviteSentAt'] as String?,
      briefingPackNotes: json['briefingPackNotes'] as String?,
    );
  }
}
