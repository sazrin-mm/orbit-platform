import 'package:flutter/material.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../utils/oum_intake_formatter.dart';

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
    this.sourceMinutesLink = 'https://orbit.oum.edu.my/minutes/mjpau_04_2026.pdf',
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
    this.sourceMinutesLink = 'https://orbit.oum.edu.my/minutes/mjpau_04_2026.pdf',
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
  });

  final String caseId;
  final String decisionOutcome;
  final String? remarksConditions;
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

/// 7 Official Governance Stages matching ORB-UI-M01 & ORB-UI-M03
enum GovernanceStage {
  readyForPgc,
  pgcScheduled,
  pgcDecisionPending,
  readyForMjpau,
  mjpauScheduled,
  mjpauDecisionPending,
  mjpauApprovedAwaitingExecution;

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

/// Helper to map tabs and resolve mutually exclusive operational lifecycle stage for any GovernanceCase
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

  /// Resolves the case's current operational lifecycle stage
  static FacultyWorkspaceStage resolveStage(GovernanceCase c) {
    // 1. Ready for MJPAU and downstream stages
    if (c.isReadyForMjpau ||
        c.stage == GovernanceStage.readyForMjpau ||
        c.stage == GovernanceStage.mjpauScheduled ||
        c.stage == GovernanceStage.mjpauDecisionPending ||
        c.stage == GovernanceStage.mjpauApprovedAwaitingExecution ||
        c.verificationStatus.contains('Ready for MJPAU') ||
        c.verificationStatus.contains('MJPAU Approved') ||
        c.readiness.contains('MJPAU') ||
        c.paper.status == 'Finalised' ||
        c.verificationStatus.contains('V01 Finalised — Ready for MJPAU Staging')) {
      return FacultyWorkspaceStage.readyForMjpau;
    }

    // 2. Final PGC Decision Recorded (not yet transitioned to MJPAU)
    if (c.pgcOutcome != PgcDeliberationOutcome.pending || c.isPgcDecisionLocked) {
      return FacultyWorkspaceStage.decisionRecorded;
    }

    // 3. Upstream Gate 1: Program Director Endorsement (unless grandfathered legacy)
    if (!c.isPdEndorsed && !c.isGrandfatheredLegacyCase) {
      return FacultyWorkspaceStage.awaitingProgramDirector;
    }

    // 4. Upstream Gate 2: OUMGC Verification (unless grandfathered legacy)
    if (!c.isOumgcVerified && !c.isGrandfatheredLegacyCase) {
      return FacultyWorkspaceStage.oumgcVerification;
    }

    // 5. Decision in Progress (active deliberation or pgc decision pending)
    if (c.stage == GovernanceStage.pgcDecisionPending) {
      return FacultyWorkspaceStage.decisionInProgress;
    }

    // 6. Published / Circulated (currently published for pre-read or circular open, pending deliberation)
    if (c.paper.publicationState == 'Published for PGC Pre-Read' ||
        c.paper.publicationState == 'Circular Resolution Open' ||
        c.paper.publicationState == 'Circulated' ||
        (c.circularResolution != null && !c.circularResolution!.isClosed)) {
      return FacultyWorkspaceStage.publishedOrCirculated;
    }

    // 7. Ready for Staging (PD Endorsed + OUMGC Verified, OR legacy scheduled/staged case awaiting publication/circular)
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
    this.programmeShortForm = 'PhD (Edu)',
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
  });

  final String id;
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
  final PgcDecisionSnapshot? mjpauDecisionSnapshot;
  final OperationalHandoff? operationalHandoff;
  final String intake;
  final String programmeShortForm;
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
  bool get isPgcDecisionLocked => pgcOutcome != PgcDeliberationOutcome.pending;
  bool get isReadyForMjpau =>
      pgcOutcome == PgcDeliberationOutcome.diperakukan ||
      (pgcOutcome == PgcDeliberationOutcome.diperakukanDenganPindaan && isAmendmentVerified);

  bool get isPdEndorsed => pdEndorsement != null && pdEndorsement!.isEndorsed;
  bool get isOumgcVerified => oumgcVerification != null && oumgcVerification!.isReadyForPgc;
  bool get isReadyForPgcStaging => (isPdEndorsed && isOumgcVerified) || isGrandfatheredLegacyCase;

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
    final status = pgcDecisionStatus.toLowerCase();
    if (status.contains('pindaan') || status.contains('amendment')) {
      return PgcDeliberationOutcome.diperakukanDenganPindaan;
    }
    if (status.contains('tidak diperakukan') || status.contains('rejected') || status.contains('not approved')) {
      return PgcDeliberationOutcome.tidakDiperakukan;
    }
    if (status.contains('ditangguhkan') || status.contains('deferred')) {
      return PgcDeliberationOutcome.ditangguhkan;
    }
    if (status.contains('diperakukan') || status.contains('endorsed') || status.contains('approved')) {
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
    PgcDecisionSnapshot? mjpauDecisionSnapshot,
    OperationalHandoff? operationalHandoff,
    String? intake,
    String? programmeShortForm,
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
      assignedCycleCode: assignedCycleCode ?? this.assignedCycleCode,
      agendaSequence: agendaSequence ?? this.agendaSequence,
      readiness: readiness ?? this.readiness,
      governanceIssues: governanceIssues ?? this.governanceIssues,
      paper: paper ?? this.paper,
      pgcDecisionSnapshot: pgcDecisionSnapshot ?? this.pgcDecisionSnapshot,
      mjpauDecisionSnapshot: mjpauDecisionSnapshot ?? this.mjpauDecisionSnapshot,
      operationalHandoff: operationalHandoff ?? this.operationalHandoff,
      intake: intake ?? this.intake,
      programmeShortForm: programmeShortForm ?? this.programmeShortForm,
      repeatExamIndicator: repeatExamIndicator ?? this.repeatExamIndicator,
      previousResearchTitle: previousResearchTitle ?? this.previousResearchTitle,
      previousSupervisor: previousSupervisor ?? this.previousSupervisor,
      previousSupervisorRole: previousSupervisorRole ?? this.previousSupervisorRole,
      pgcDecisionStatus: pgcDecisionStatus ?? this.pgcDecisionStatus,
      mjpauSubmissionStatus: mjpauSubmissionStatus ?? this.mjpauSubmissionStatus,
      mjpauMinutesRecord: mjpauMinutesRecord ?? this.mjpauMinutesRecord,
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
      circularResolution: circularResolution ?? this.circularResolution,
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
