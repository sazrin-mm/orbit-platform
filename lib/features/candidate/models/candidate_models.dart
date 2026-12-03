import 'dart:typed_data';
import 'package:orbit_platform/canonical/services/supervision_handoff_execution_service.dart';
import '../../../shared/services/file_service/orbit_platform_file.dart';
import '../../../config/institution_config.dart';
export '../../applications/view_models/applications_view_model.dart' show CandidateLifecycleStage;

// Authoritative models for Candidate 360, Supervision, Community, and Resources.

/// Candidate Contact & Employment Profile
class CandidateContactProfile {
  const CandidateContactProfile({
    required this.candidateId,
    required this.fullName,
    required this.programme,
    required this.faculty,
    required this.intake,
    required this.semester,
    required this.authEmail,
    this.photoUrl,
    this.photoBytes,
    this.photoSizeFormatted,
    this.phone = '+60 12-345 6789',
    this.contactEmail = 'ahmad.razak@oum.edu.my',
    this.alternativeEmail = 'ahmad.razak.personal@gmail.com',
    this.mailingAddress = 'No. 24, Jalan Pendidikan 3/2, Bandar Baru Bangi, 43650 Selangor, Malaysia',
    this.employmentStatus = 'Employed Full-Time',
    this.employer = 'Ministry of Education Malaysia',
    this.designation = 'Senior Education Officer / Curriculum Specialist',
    this.industry = 'Public Sector / Higher Education',
    this.country = 'Malaysia',
    this.updatedAt,
  });

  final String candidateId;
  final String fullName;
  final String programme;
  final String faculty;
  final String intake;
  final String semester;
  final String authEmail;
  final String? photoUrl;
  final Uint8List? photoBytes;
  final String? photoSizeFormatted;
  final String phone;
  final String contactEmail;
  final String alternativeEmail;
  final String mailingAddress;
  final String employmentStatus;
  final String employer;
  final String designation;
  final String industry;
  final String country;
  final DateTime? updatedAt;

  CandidateContactProfile copyWith({
    String? photoUrl,
    Uint8List? photoBytes,
    String? photoSizeFormatted,
    String? phone,
    String? contactEmail,
    String? alternativeEmail,
    String? mailingAddress,
    String? employmentStatus,
    String? employer,
    String? designation,
    String? industry,
    String? country,
    DateTime? updatedAt,
  }) {
    return CandidateContactProfile(
      candidateId: candidateId,
      fullName: fullName,
      programme: programme,
      faculty: faculty,
      intake: intake,
      semester: semester,
      authEmail: authEmail,
      photoUrl: photoUrl ?? this.photoUrl,
      photoBytes: photoBytes ?? this.photoBytes,
      photoSizeFormatted: photoSizeFormatted ?? this.photoSizeFormatted,
      phone: phone ?? this.phone,
      contactEmail: contactEmail ?? this.contactEmail,
      alternativeEmail: alternativeEmail ?? this.alternativeEmail,
      mailingAddress: mailingAddress ?? this.mailingAddress,
      employmentStatus: employmentStatus ?? this.employmentStatus,
      employer: employer ?? this.employer,
      designation: designation ?? this.designation,
      industry: industry ?? this.industry,
      country: country ?? this.country,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Default baseline profile for Ahmad Razak
  static CandidateContactProfile get ahmadRazakDefault => CandidateContactProfile(
        candidateId: 'CGS-2023-8819',
        fullName: 'Ahmad Razak Bin Ismail',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education',
        intake: 'May 2023 (Semester 7)',
        semester: 'Semester 7',
        authEmail: 'ahmad.razak@oum.edu.my',
        phone: '+60 12-345 6789',
        contactEmail: 'ahmad.razak@oum.edu.my',
        alternativeEmail: 'ahmad.razak.personal@gmail.com',
        mailingAddress: 'No. 24, Jalan Pendidikan 3/2, Bandar Baru Bangi, 43650 Selangor, Malaysia',
        employmentStatus: 'Employed Full-Time',
        employer: 'Ministry of Education Malaysia',
        designation: 'Senior Education Officer / Curriculum Specialist',
        industry: 'Education & Training / Public Sector',
        country: 'Malaysia',
        updatedAt: DateTime(2026, 8, 14, 11, 30),
      );

  /// Default baseline profile for Nur Aisyah (Pre-Research)
  static CandidateContactProfile get nurAisyahDefault => CandidateContactProfile(
        candidateId: 'CGS-2024-9102',
        fullName: 'Nur Aisyah Binti Rahman',
        programme: 'Doctor of Philosophy (Business Administration)',
        faculty: 'Faculty of Business and Management',
        intake: 'September 2024 (Semester 1)',
        semester: 'Semester 1',
        authEmail: 'aisyah.rahman@oum.edu.my',
        phone: '+60 13-987 6543',
        contactEmail: 'aisyah.rahman@oum.edu.my',
        alternativeEmail: 'aisyah.rahman.work@gmail.com',
        mailingAddress: 'Block B-12-05, Residensi Bangsar South, 59200 Kuala Lumpur, Malaysia',
        employmentStatus: 'Employed Full-Time',
        employer: 'Corporate Strategy Consultants Sdn Bhd',
        designation: 'Senior Strategy Analyst',
        industry: 'Management Consulting / Corporate Strategy',
        country: 'Malaysia',
        updatedAt: DateTime(2026, 9, 1, 9, 0),
      );

  /// Default baseline profile for Siti Hajar (Thesis / Viva)
  static CandidateContactProfile get sitiHajarDefault => CandidateContactProfile(
        candidateId: 'CGS-2022-7712',
        fullName: 'Siti Hajar binti Osman',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education',
        intake: 'September 2022 (Semester 8)',
        semester: 'Semester 8',
        authEmail: 'siti.hajar@oum.edu.my',
        phone: '+60 12-987 1122',
        contactEmail: 'siti.hajar@oum.edu.my',
        alternativeEmail: 'siti.hajar.personal@gmail.com',
        mailingAddress: 'No. 15, Jalan Kemboja 4, Presint 9, 62250 Putrajaya, Malaysia',
        employmentStatus: 'Employed Full-Time',
        employer: 'National Institute of Educational Management',
        designation: 'Senior Educational Researcher',
        industry: 'Education & Educational Technology',
        country: 'Malaysia',
        updatedAt: DateTime(2026, 8, 20, 10, 0),
      );

  /// Default baseline profile for Sazrin bin Mohd (DBA / Proposal Defence)
  static CandidateContactProfile get sazrinMohdDefault => CandidateContactProfile(
        candidateId: 'CGS-2026-PROP',
        fullName: 'Sazrin bin Mohd',
        programme: 'Doctor of Business Administration (DBA)',
        faculty: 'Faculty of Business & Management',
        intake: 'January 2026 (Semester 2)',
        semester: 'Semester 2',
        authEmail: 'sazrin.mohd@oum.edu.my',
        phone: '+60 19-333 4455',
        contactEmail: 'sazrin.mohd@oum.edu.my',
        alternativeEmail: 'sazrin.mohd.personal@gmail.com',
        mailingAddress: 'Kompleks Jabatan Perdana Menteri, Presint 1, 62000 Putrajaya, Malaysia',
        employmentStatus: 'Employed Full-Time',
        employer: 'Public Service Department of Malaysia (JPA)',
        designation: 'Principal Assistant Director (Human Capital Development)',
        industry: 'Public Sector / Human Resource Management',
        country: 'Malaysia',
        updatedAt: DateTime(2026, 10, 10, 14, 0),
      );

  /// Session store per candidate ID to persist edits and prevent stale mixed state
  static final Map<String, CandidateContactProfile> sessionProfilesMap = {};

  /// Resolves the authoritative CandidateContactProfile for the given user profile
  static CandidateContactProfile profileForUser(dynamic user) {
    final String id = user is String
        ? user
        : (user?.candidateId as String? ??
            (user?.id == 'candidate_aisyah'
                ? 'CGS-2024-9102'
                : (user?.id == 'candidate_siti_hajar'
                    ? 'CGS-2022-7712'
                    : (user?.id == 'candidate_sazrin'
                        ? 'CGS-2026-PROP'
                        : 'CGS-2023-8819'))));
    if (sessionProfilesMap.containsKey(id)) {
      return sessionProfilesMap[id]!;
    }
    if (id == 'CGS-2026-PROP' ||
        (user != null && user.toString().toLowerCase().contains('sazrin'))) {
      return sazrinMohdDefault;
    }
    if (id == 'CGS-2024-9102' || (user != null && user.toString().contains('aisyah'))) {
      return nurAisyahDefault;
    }
    if (id == 'CGS-2022-7712' || (user != null && user.toString().toLowerCase().contains('siti'))) {
      return sitiHajarDefault;
    }
    return ahmadRazakDefault;
  }

  /// Current session prototype store to persist edits across in-app navigation
  static CandidateContactProfile get currentSessionProfile {
    final active = InstitutionConfig.activeProfile;
    if (active.candidateId != null && active.candidateId!.isNotEmpty) {
      return profileForUser(active.candidateId!);
    }
    if (active.id == 'candidate_sazrin') {
      return sazrinMohdDefault;
    }
    return profileForUser('CGS-2023-8819');
  }

  static set currentSessionProfile(CandidateContactProfile p) {
    sessionProfilesMap[p.candidateId] = p;
  }
}

/// Authoritative Doctoral Programme Record in ORBIT V1
class DoctoralProgramme {
  const DoctoralProgramme({
    required this.code,
    required this.title,
    required this.faculty,
  });

  final String code;
  final String title;
  final String faculty;
}

/// Authoritative Doctoral Programmes in ORBIT V1 (10 programmes, Master's strictly excluded)
class DoctoralProgrammeList {
  static const List<DoctoralProgramme> allProgrammes = [
    DoctoralProgramme(code: 'EDD', title: 'Doctor of Education', faculty: 'Faculty of Education'),
    DoctoralProgramme(code: 'PHD(EDU)', title: 'Doctor of Philosophy (Education)', faculty: 'Faculty of Education'),
    DoctoralProgramme(code: 'DBA', title: 'Doctor of Business Administration', faculty: 'Faculty of Business & Management'),
    DoctoralProgramme(code: 'PHD(BA)', title: 'Doctor of Philosophy (Business Administration)', faculty: 'Faculty of Business & Management'),
    DoctoralProgramme(code: 'DN', title: 'Doctor of Nursing', faculty: 'Faculty of Technology & Applied Sciences'),
    DoctoralProgramme(code: 'PHD(E)', title: 'Doctor of Philosophy (Engineering)', faculty: 'Faculty of Technology & Applied Sciences'),
    DoctoralProgramme(code: 'PHD(SC)', title: 'Doctor of Philosophy (Science)', faculty: 'Faculty of Technology & Applied Sciences'),
    DoctoralProgramme(code: 'PHD(IT)', title: 'Doctor of Philosophy (Information Technology)', faculty: 'Faculty of Technology & Applied Sciences'),
    DoctoralProgramme(code: 'PHD (ARTS)', title: 'Doctor of Philosophy (Arts)', faculty: 'Faculty of Social Sciences & Humanities'),
    DoctoralProgramme(code: 'PHD (ARTS)-310', title: 'Doctor of Philosophy (Arts - Specialisation 310)', faculty: 'Faculty of Social Sciences & Humanities'),
  ];

  static const List<Map<String, String>> v1DoctoralProgrammes = [
    {'code': 'EDD', 'name': 'Doctor of Education'},
    {'code': 'PHD(EDU)', 'name': 'Doctor of Philosophy (Education)'},
    {'code': 'DBA', 'name': 'Doctor of Business Administration'},
    {'code': 'PHD(BA)', 'name': 'Doctor of Philosophy (Business Administration)'},
    {'code': 'DN', 'name': 'Doctor of Nursing'},
    {'code': 'PHD(E)', 'name': 'Doctor of Philosophy (Engineering)'},
    {'code': 'PHD(SC)', 'name': 'Doctor of Philosophy (Science)'},
    {'code': 'PHD(IT)', 'name': 'Doctor of Philosophy (Information Technology)'},
    {'code': 'PHD (ARTS)', 'name': 'Doctor of Philosophy (Arts)'},
    {'code': 'PHD (ARTS)-310', 'name': 'Doctor of Philosophy (Arts - Research)'},
  ];
}

/// PGR03 Stage-Aware Research Writing Progress Record
///
/// Implements authoritative ORBIT V1 Proposal Progress Weighting:
/// - Chapter 1: 30%
/// - Chapter 2: 30%
/// - Chapter 3: 30%
/// - Formatting / References / Final Preparation: 10%
/// TOTAL = 100%
class ResearchWritingProgress {
  ResearchWritingProgress({
    required this.candidateId,
    required this.researchStage, // 'Proposal Stage' / 'Thesis Stage'
    this.chapter1CompletionPercent = 100, // 0 - 100 within component (Weight: 30%)
    this.chapter2CompletionPercent = 100, // 0 - 100 within component (Weight: 30%)
    this.chapter3CompletionPercent = 10,  // 0 - 100 within component (Weight: 30%)
    this.formattingReferenceCompletionPercent = 20, // 0 - 100 within component (Weight: 10%)
    int? progressPercent, // Explicit override for Thesis Stage
    required this.progressNote,
    required this.updatedBy,
    required this.updatedAt,
    this.supervisorVerificationStatus = 'Candidate Reported', // 'Candidate Reported' or 'Supervisor Verified'
    this.verifiedBy,
    this.verifiedAt,
    this.supervisorRemarks,
  }) : _explicitProgressPercent = progressPercent;

  final String candidateId;
  final String researchStage;
  final int chapter1CompletionPercent;
  final int chapter2CompletionPercent;
  final int chapter3CompletionPercent;
  final int formattingReferenceCompletionPercent;
  final int? _explicitProgressPercent;
  final String progressNote;
  final String updatedBy;
  final DateTime updatedAt;
  final String supervisorVerificationStatus;
  final String? verifiedBy;
  final DateTime? verifiedAt;
  final String? supervisorRemarks;

  // Weighted contributions
  double get chapter1Contribution => (chapter1CompletionPercent.clamp(0, 100) * 0.30);
  double get chapter2Contribution => (chapter2CompletionPercent.clamp(0, 100) * 0.30);
  double get chapter3Contribution => (chapter3CompletionPercent.clamp(0, 100) * 0.30);
  double get formattingReferenceContribution => (formattingReferenceCompletionPercent.clamp(0, 100) * 0.10);

  /// Calculated overall percentage based on locked 30/30/30/10 formula
  int get calculatedOverallPercent {
    if (researchStage.toLowerCase().contains('thesis')) {
      return _explicitProgressPercent ?? 0;
    }
    final total = chapter1Contribution + chapter2Contribution + chapter3Contribution + formattingReferenceContribution;
    return total.round().clamp(0, 100);
  }

  int get progressPercent => calculatedOverallPercent;

  bool get isSupervisorVerified => supervisorVerificationStatus == 'Supervisor Verified';

  String get stageTitle {
    if (researchStage.toLowerCase().contains('thesis') || researchStage.toLowerCase().contains('viva')) {
      return 'THESIS / DISSERTATION WRITING PROGRESS';
    }
    return 'PROPOSAL WRITING PROGRESS';
  }

  ResearchWritingProgress copyWith({
    String? researchStage,
    int? chapter1CompletionPercent,
    int? chapter2CompletionPercent,
    int? chapter3CompletionPercent,
    int? formattingReferenceCompletionPercent,
    int? progressPercent,
    String? progressNote,
    String? updatedBy,
    DateTime? updatedAt,
    String? supervisorVerificationStatus,
    String? verifiedBy,
    DateTime? verifiedAt,
    String? supervisorRemarks,
  }) {
    return ResearchWritingProgress(
      candidateId: candidateId,
      researchStage: researchStage ?? this.researchStage,
      chapter1CompletionPercent: chapter1CompletionPercent ?? this.chapter1CompletionPercent,
      chapter2CompletionPercent: chapter2CompletionPercent ?? this.chapter2CompletionPercent,
      chapter3CompletionPercent: chapter3CompletionPercent ?? this.chapter3CompletionPercent,
      formattingReferenceCompletionPercent:
          formattingReferenceCompletionPercent ?? this.formattingReferenceCompletionPercent,
      progressPercent: progressPercent ?? _explicitProgressPercent,
      progressNote: progressNote ?? this.progressNote,
      updatedBy: updatedBy ?? this.updatedBy,
      updatedAt: updatedAt ?? this.updatedAt,
      supervisorVerificationStatus: supervisorVerificationStatus ?? this.supervisorVerificationStatus,
      verifiedBy: verifiedBy ?? this.verifiedBy,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      supervisorRemarks: supervisorRemarks ?? this.supervisorRemarks,
    );
  }

  /// Default baseline progress for Ahmad Razak in Proposal Stage:
  /// Ch1 = 100% * 0.30 = 30%
  /// Ch2 = 100% * 0.30 = 30%
  /// Ch3 = 10%  * 0.30 = 3%
  /// Formatting = 20% * 0.10 = 2%
  /// TOTAL = 65%
  static ResearchWritingProgress get ahmadRazakDefault => ResearchWritingProgress(
        candidateId: 'CGS-2023-8819',
        researchStage: 'Proposal Stage',
        chapter1CompletionPercent: 100,
        chapter2CompletionPercent: 100,
        chapter3CompletionPercent: 10,
        formattingReferenceCompletionPercent: 20,
        progressNote:
            'Draft Chapters 1–3 completed. Currently refining quantitative sampling stratification per Prof. Hamzah & Dr. Noraini consultation.',
        updatedBy: 'Ahmad Razak Bin Ismail',
        updatedAt: DateTime(2026, 9, 14, 15, 30),
        supervisorVerificationStatus: 'Candidate Reported',
      );

  /// Session store for Research Writing Progress by candidateId
  static final Map<String, ResearchWritingProgress> sessionProgressMap = {};

  /// Resolves the authoritative ResearchWritingProgress for a given candidate
  static ResearchWritingProgress progressForCandidate(String candidateId) {
    if (sessionProgressMap.containsKey(candidateId)) {
      return sessionProgressMap[candidateId]!;
    }
    if (candidateId == 'CGS-2024-9102') {
      return ResearchWritingProgress(
        candidateId: 'CGS-2024-9102',
        researchStage: 'Supervisor Nomination / Pre-Research Stage',
        chapter1CompletionPercent: 0,
        chapter2CompletionPercent: 0,
        chapter3CompletionPercent: 0,
        formattingReferenceCompletionPercent: 0,
        progressNote: 'Supervisor nomination in progress (PGR01).',
        updatedBy: 'Nur Aisyah Binti Rahman',
        updatedAt: DateTime(2026, 9, 1),
      );
    }
    if (candidateId == 'CGS-2022-7712') {
      return ResearchWritingProgress(
        candidateId: 'CGS-2022-7712',
        researchStage: 'Thesis Examination & Viva Voce (Pre-Viva)',
        chapter1CompletionPercent: 100,
        chapter2CompletionPercent: 100,
        chapter3CompletionPercent: 100,
        formattingReferenceCompletionPercent: 100,
        progressPercent: 100,
        progressNote:
            'Doctoral thesis manuscript completed. Preparing Form PGR12-2 for Viva Voce examination.',
        updatedBy: 'Siti Hajar binti Osman',
        updatedAt: DateTime(2026, 8, 20),
      );
    }
    if (candidateId == 'CGS-2026-PROP' || candidateId.toLowerCase().contains('sazrin')) {
      return ResearchWritingProgress(
        candidateId: 'CGS-2026-PROP',
        researchStage: 'Proposal Development Stage',
        chapter1CompletionPercent: 100,
        chapter2CompletionPercent: 100,
        chapter3CompletionPercent: 100,
        formattingReferenceCompletionPercent: 100,
        progressNote:
            'DBA Proposal Defence readiness attained. Chapters 1–3 completed and verified by Prof. Dr. Ahmad Zaidi.',
        updatedBy: 'Sazrin bin Mohd',
        updatedAt: DateTime(2026, 10, 10, 14, 0),
        supervisorVerificationStatus: 'Supervisor Verified',
        verifiedBy: 'Prof. Dr. Ahmad Zaidi',
        verifiedAt: DateTime(2026, 10, 10, 16, 0),
        supervisorRemarks: 'Ready for PGR12-1 Proposal Defence examination panel nomination.',
      );
    }
    return ahmadRazakDefault;
  }

  /// Current session store for Research Writing Progress (Ahmad default)
  static ResearchWritingProgress get currentSessionProgress {
    final active = InstitutionConfig.activeProfile;
    if (active.candidateId != null && active.candidateId!.isNotEmpty) {
      return progressForCandidate(active.candidateId!);
    }
    if (active.id == 'candidate_sazrin') {
      return progressForCandidate('CGS-2026-PROP');
    }
    return progressForCandidate('CGS-2023-8819');
  }

  static set currentSessionProgress(ResearchWritingProgress p) {
    sessionProgressMap[p.candidateId] = p;
  }
}

/// Research Title Change Record
class ResearchTitleRecord {
  const ResearchTitleRecord({
    required this.id,
    required this.currentApprovedTitle,
    required this.proposedTitle,
    required this.justification,
    required this.status,
    required this.submittedAt,
    this.approvedAt,
    this.supervisorRemarks,
  });

  final String id;
  final String currentApprovedTitle;
  final String proposedTitle;
  final String justification;
  final String status; // 'Under Supervisor Verification', 'Approved', 'Rejected'
  final DateTime submittedAt;
  final DateTime? approvedAt;
  final String? supervisorRemarks;
}

/// Supervision Discussion Message (supports Reply Context & Reactions)
class SupervisionDiscussionMessage {
  const SupervisionDiscussionMessage({
    required this.id,
    required this.senderName,
    required this.senderRole,
    required this.senderInitials,
    required this.content,
    required this.timestamp,
    this.isFromSupervisor = false,
    this.attachmentName,
    this.attachmentUrl,
    this.repliedToMessageId,
    this.repliedToAuthor,
    this.repliedToContent,
    this.reactions = const {},
    this.topicTitle,
  });

  final String id;
  final String senderName;
  final String senderRole;
  final String senderInitials;
  final String content;
  final DateTime timestamp;
  final bool isFromSupervisor;
  final String? attachmentName;
  final String? attachmentUrl;
  final String? repliedToMessageId;
  final String? repliedToAuthor;
  final String? repliedToContent;
  final Map<String, int> reactions;
  final String? topicTitle;

  SupervisionDiscussionMessage copyWith({
    String? id,
    String? senderName,
    String? senderRole,
    String? senderInitials,
    String? content,
    DateTime? timestamp,
    bool? isFromSupervisor,
    String? attachmentName,
    String? attachmentUrl,
    String? repliedToMessageId,
    String? repliedToAuthor,
    String? repliedToContent,
    Map<String, int>? reactions,
    String? topicTitle,
  }) {
    return SupervisionDiscussionMessage(
      id: id ?? this.id,
      senderName: senderName ?? this.senderName,
      senderRole: senderRole ?? this.senderRole,
      senderInitials: senderInitials ?? this.senderInitials,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      isFromSupervisor: isFromSupervisor ?? this.isFromSupervisor,
      attachmentName: attachmentName ?? this.attachmentName,
      attachmentUrl: attachmentUrl ?? this.attachmentUrl,
      repliedToMessageId: repliedToMessageId ?? this.repliedToMessageId,
      repliedToAuthor: repliedToAuthor ?? this.repliedToAuthor,
      repliedToContent: repliedToContent ?? this.repliedToContent,
      reactions: reactions ?? this.reactions,
      topicTitle: topicTitle ?? this.topicTitle,
    );
  }
}

/// Individual Supervision Discussion Thread (Private Committee Workspace)
class IndividualSupervisionThread {
  const IndividualSupervisionThread({
    required this.id,
    required this.title,
    required this.starterName,
    required this.starterRole,
    required this.starterInitials,
    required this.createdAt,
    required this.messages,
    this.attachmentName,
    this.linkUrl,
    this.isPinned = false,
  });

  final String id;
  final String title;
  final String starterName;
  final String starterRole;
  final String starterInitials;
  final DateTime createdAt;
  final List<SupervisionDiscussionMessage> messages;
  final String? attachmentName;
  final String? linkUrl;
  final bool isPinned;

  int get replyCount => messages.length > 1 ? messages.length - 1 : 0;
  DateTime get latestActivity => messages.isNotEmpty ? messages.last.timestamp : createdAt;

  IndividualSupervisionThread copyWith({
    String? id,
    String? title,
    String? starterName,
    String? starterRole,
    String? starterInitials,
    DateTime? createdAt,
    List<SupervisionDiscussionMessage>? messages,
    String? attachmentName,
    String? linkUrl,
    bool? isPinned,
  }) {
    return IndividualSupervisionThread(
      id: id ?? this.id,
      title: title ?? this.title,
      starterName: starterName ?? this.starterName,
      starterRole: starterRole ?? this.starterRole,
      starterInitials: starterInitials ?? this.starterInitials,
      createdAt: createdAt ?? this.createdAt,
      messages: messages ?? this.messages,
      attachmentName: attachmentName ?? this.attachmentName,
      linkUrl: linkUrl ?? this.linkUrl,
      isPinned: isPinned ?? this.isPinned,
    );
  }
}

/// Supervision Draft Submission in the Draft Submission Tray
class SupervisionDraftSubmission {
  const SupervisionDraftSubmission({
    required this.id,
    required this.title,
    required this.stage,
    required this.fileName,
    required this.fileSize,
    required this.uploadedAt,
    required this.status, // 'Submitted', 'Under Review', 'Reviewed with Comments'
    this.supervisorComments,
    this.returnedFileName,
    this.externalLink,
    this.platformFile,
  });

  final String id;
  final String title;
  final String stage; // 'Proposal Stage' / 'Thesis Stage'
  final String fileName;
  final String fileSize;
  final DateTime uploadedAt;
  final String status;
  final String? supervisorComments;
  final String? returnedFileName;
  final String? externalLink;
  final OrbitPlatformFile? platformFile;
}

/// Supervision Meeting Proposal / Lifecycle
class SupervisionMeetingProposal {
  const SupervisionMeetingProposal({
    required this.id,
    required this.title,
    required this.date,
    required this.time,
    required this.purpose,
    required this.status, // 'Requested', 'Confirmed', 'Reschedule Proposed', 'Declined', 'Completed'
    required this.proposedBy,
    required this.attendees,
    this.meetUrl,
    this.supervisorNotes,
    this.isOfficialExamination = false,
    this.calendarDate,
    this.googleCalendarSynced = true,
  });

  final String id;
  final String title;
  final String date;
  final String time;
  final String purpose;
  final String status;
  final String proposedBy;
  final List<String> attendees;
  final String? meetUrl;
  final String? supervisorNotes;
  final bool isOfficialExamination;
  final DateTime? calendarDate;
  final bool googleCalendarSynced;
}

/// Supervisor Group Discussion Post (supports Reactions)
class SupervisorGroupPost {
  const SupervisorGroupPost({
    required this.id,
    required this.authorName,
    required this.authorRole,
    required this.authorInitials,
    required this.authorStage, // 'Proposal Development Stage' or 'Thesis / Viva Stage'
    required this.title,
    required this.content,
    required this.category,
    required this.createdAt,
    this.replies = const [],
    this.attachmentName,
    this.linkUrl,
    this.isPinned = false,
    this.reactions = const {},
  });

  final String id;
  final String authorName;
  final String authorRole;
  final String authorInitials;
  final String authorStage;
  final String title;
  final String content;
  final String category;
  final DateTime createdAt;
  final List<SupervisorGroupReply> replies;
  final String? attachmentName;
  final String? linkUrl;
  final bool isPinned;
  final Map<String, int> reactions;

  SupervisorGroupPost copyWith({
    String? id,
    String? authorName,
    String? authorRole,
    String? authorInitials,
    String? authorStage,
    String? title,
    String? content,
    String? category,
    DateTime? createdAt,
    List<SupervisorGroupReply>? replies,
    String? attachmentName,
    String? linkUrl,
    bool? isPinned,
    Map<String, int>? reactions,
  }) {
    return SupervisorGroupPost(
      id: id ?? this.id,
      authorName: authorName ?? this.authorName,
      authorRole: authorRole ?? this.authorRole,
      authorInitials: authorInitials ?? this.authorInitials,
      authorStage: authorStage ?? this.authorStage,
      title: title ?? this.title,
      content: content ?? this.content,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
      replies: replies ?? this.replies,
      attachmentName: attachmentName ?? this.attachmentName,
      linkUrl: linkUrl ?? this.linkUrl,
      isPinned: isPinned ?? this.isPinned,
      reactions: reactions ?? this.reactions,
    );
  }
}

/// Supervisor Group Reply (supports Reply Context & Reactions)
class SupervisorGroupReply {
  const SupervisorGroupReply({
    required this.id,
    required this.authorName,
    required this.authorRole,
    required this.authorInitials,
    required this.content,
    required this.createdAt,
    this.isSupervisor = false,
    this.attachmentName,
    this.repliedToMessageId,
    this.repliedToAuthor,
    this.repliedToContent,
    this.reactions = const {},
  });

  final String id;
  final String authorName;
  final String authorRole;
  final String authorInitials;
  final String content;
  final DateTime createdAt;
  final bool isSupervisor;
  final String? attachmentName;
  final String? repliedToMessageId;
  final String? repliedToAuthor;
  final String? repliedToContent;
  final Map<String, int> reactions;

  SupervisorGroupReply copyWith({
    String? id,
    String? authorName,
    String? authorRole,
    String? authorInitials,
    String? content,
    DateTime? createdAt,
    bool? isSupervisor,
    String? attachmentName,
    String? repliedToMessageId,
    String? repliedToAuthor,
    String? repliedToContent,
    Map<String, int>? reactions,
  }) {
    return SupervisorGroupReply(
      id: id ?? this.id,
      authorName: authorName ?? this.authorName,
      authorRole: authorRole ?? this.authorRole,
      authorInitials: authorInitials ?? this.authorInitials,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      isSupervisor: isSupervisor ?? this.isSupervisor,
      attachmentName: attachmentName ?? this.attachmentName,
      repliedToMessageId: repliedToMessageId ?? this.repliedToMessageId,
      repliedToAuthor: repliedToAuthor ?? this.repliedToAuthor,
      repliedToContent: repliedToContent ?? this.repliedToContent,
      reactions: reactions ?? this.reactions,
    );
  }
}

/// Authoritative Candidate Supervision Context & Workspace State
class CandidateSupervisionContext {
  const CandidateSupervisionContext({
    required this.candidateId,
    required this.candidateName,
    required this.candidateStage,
    required this.hasSupervisoryCommittee,
    this.mainSupervisor,
    this.coSupervisor,
    this.supervisorGroupName,
    this.progress,
    this.individualThreads = const [],
    this.groupPosts = const [],
    this.drafts = const [],
    this.meetings = const [],
    this.sharedLinks = const [],
  });

  final String candidateId;
  final String candidateName;
  final String candidateStage;
  final bool hasSupervisoryCommittee;
  final String? mainSupervisor;
  final String? coSupervisor;
  final String? supervisorGroupName;
  final ResearchWritingProgress? progress;
  final List<IndividualSupervisionThread> individualThreads;
  final List<SupervisorGroupPost> groupPosts;
  final List<SupervisionDraftSubmission> drafts;
  final List<SupervisionMeetingProposal> meetings;
  final List<Map<String, String>> sharedLinks;

  /// Session store by candidateId to ensure absolute candidate isolation
  static final Map<String, CandidateSupervisionContext> sessionSupervisionMap = {};

  /// Resolves the candidate-scoped supervision context
  static CandidateSupervisionContext contextForCandidate({
    required String candidateId,
    String? candidateName,
    String? candidateStage,
    bool? hasSupervisoryCommittee,
    String? mainSupervisor,
    String? coSupervisor,
  }) {
    if (sessionSupervisionMap.containsKey(candidateId)) {
      final cached = sessionSupervisionMap[candidateId]!;
      final acceptedHandover = SupervisionHandoffExecutionService.instance
          .getAcceptedOfferForCandidate(candidateId);
      if (acceptedHandover == null ||
          cached.mainSupervisor == acceptedHandover.incomingSupervisorName) {
        return cached;
      }
    }

    final acceptedHandover = SupervisionHandoffExecutionService.instance
        .getAcceptedOfferForCandidate(candidateId);
    if (acceptedHandover != null || candidateId == 'CAND-8823') {
      final prevSup =
          acceptedHandover?.previousSupervisorName ?? 'Prof. Dr. Ismail bin Zakaria';
      final activeMainSup = acceptedHandover?.incomingSupervisorName ??
          mainSupervisor ??
          'Prof. Dr. Ismail bin Zakaria';
      final candDisplayName =
          acceptedHandover?.candidateName ?? candidateName ?? 'Siti Sarah binti Wan';
      final ctx = CandidateSupervisionContext(
        candidateId: candidateId,
        candidateName: candDisplayName,
        candidateStage: candidateStage ?? 'Proposal Development Stage (65% Complete)',
        hasSupervisoryCommittee: true,
        mainSupervisor: activeMainSup,
        coSupervisor: coSupervisor ?? acceptedHandover?.coSupervisorName,
        supervisorGroupName: '$activeMainSup — Supervision Group',
        progress: ResearchWritingProgress.progressForCandidate(candidateId),
        individualThreads: [
          IndividualSupervisionThread(
            id: 'handover-th-1-$candidateId',
            title:
                'Prior Supervisor Consultation Log (Transferred from $prevSup)',
            starterName: prevSup,
            starterRole: 'Former Main Supervisor (Archived)',
            starterInitials: 'IZ',
            createdAt: DateTime(2026, 8, 18, 10, 30),
            isPinned: true,
            attachmentName: 'Fintech_Adoption_ASEAN_Chapters_1_to_3_Draft_V2.pdf',
            messages: [
              SupervisionDiscussionMessage(
                id: 'handover-m1-$candidateId',
                senderName: prevSup,
                senderRole: 'Former Main Supervisor',
                senderInitials: 'IZ',
                content:
                    'Chapters 1–3 review completed at 65% readiness. Please preserve the ASEAN micro-enterprise PLS-SEM construct matrix for incoming supervisor continuity.',
                timestamp: DateTime(2026, 8, 18, 10, 30),
                isFromSupervisor: true,
                reactions: {'👍': 1},
              ),
              if (acceptedHandover != null)
                SupervisionDiscussionMessage(
                  id: 'handover-m2-$candidateId',
                  senderName: activeMainSup,
                  senderRole: 'Appointed Main Supervisor',
                  senderInitials: 'SR',
                  content:
                      'Supervision handover dossier and prior PGR03 Semester 1–3 progress logs received following MJPAU (${acceptedHandover.mjpauReference}) appointment.',
                  timestamp: DateTime(2026, 9, 30, 9, 45),
                  isFromSupervisor: true,
                ),
            ],
          ),
        ],
        groupPosts: List.from(_defaultAhmadGroupPosts),
        drafts: [
          SupervisionDraftSubmission(
            id: 'DRF-HANDOVER-01-$candidateId',
            title:
                'Chapters 1–3 Proposal Draft (Reviewed with $prevSup prior to handover)',
            stage: 'Proposal Stage',
            fileName: 'Fintech_Adoption_ASEAN_Chapters_1_to_3_Draft_V2.pdf',
            fileSize: '3.1 MB',
            uploadedAt: DateTime(2026, 8, 15, 14, 0),
            status: 'Reviewed — Transferred to $activeMainSup',
            supervisorComments:
                'Handover verified: Literature synthesis & ASEAN SME survey design approved at 65% completion.',
          ),
        ],
        meetings: List.from(_defaultAhmadMeetings),
        sharedLinks: List.from(_defaultAhmadSharedLinks),
      );
      sessionSupervisionMap[candidateId] = ctx;
      return ctx;
    }

    final bool isSazrinCandidate = candidateId == 'CGS-2026-PROP' ||
        (candidateName != null && candidateName.toLowerCase().contains('sazrin'));

    final bool isPreResearch = !isSazrinCandidate &&
        (hasSupervisoryCommittee == false ||
            candidateId == 'CGS-2024-9102' ||
            (candidateStage != null &&
                (candidateStage.toLowerCase().contains('pre-research') ||
                    candidateStage.toLowerCase().contains('nomination'))) ||
            (candidateName != null &&
                candidateName.toLowerCase().contains('aisyah')));

    if (isPreResearch) {
      final ctx = CandidateSupervisionContext(
        candidateId: candidateId,
        candidateName: candidateName ?? 'Nur Aisyah Binti Rahman',
        candidateStage: candidateStage ?? 'Supervisor Nomination / Pre-Research Stage',
        hasSupervisoryCommittee: false,
        mainSupervisor: null,
        coSupervisor: null,
        supervisorGroupName: null,
        progress: null,
        individualThreads: const [],
        groupPosts: const [],
        drafts: const [],
        meetings: const [],
        sharedLinks: const [],
      );
      sessionSupervisionMap[candidateId] = ctx;
      return ctx;
    }

    if (isSazrinCandidate) {
      final ctx = CandidateSupervisionContext(
        candidateId: candidateId,
        candidateName: candidateName ?? 'Sazrin bin Mohd',
        candidateStage: candidateStage ?? 'Proposal Development Stage',
        hasSupervisoryCommittee: true,
        mainSupervisor: mainSupervisor ?? 'Prof. Dr. Ahmad Zaidi',
        coSupervisor: coSupervisor ?? 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        supervisorGroupName: 'Prof. Dr. Ahmad Zaidi — All Supervisees Group',
        progress: ResearchWritingProgress.progressForCandidate(candidateId),
        individualThreads: [
          IndividualSupervisionThread(
            id: 'saz-th-1',
            title: 'PGR12-1 Proposal Defence Readiness & Chapters 1–3 Verification',
            starterName: 'Prof. Dr. Ahmad Zaidi',
            starterRole: 'Main Supervisor',
            starterInitials: 'AZ',
            createdAt: DateTime(2026, 10, 10, 10, 0),
            isPinned: true,
            attachmentName: 'Proposal for PD_Sazrin Bin Mohd.pdf',
            messages: [
              SupervisionDiscussionMessage(
                id: 'saz-m1',
                senderName: 'Prof. Dr. Ahmad Zaidi',
                senderRole: 'Main Supervisor',
                senderInitials: 'AZ',
                content: 'Sazrin, I have reviewed your submitted PGR12-1 proposal manuscript (32,045 words) and verified all 13/13 formatting checklist items.',
                timestamp: DateTime(2026, 10, 10, 10, 0),
                isFromSupervisor: true,
                reactions: {'👍': 2},
              ),
              SupervisionDiscussionMessage(
                id: 'saz-m2',
                senderName: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
                senderRole: 'Co-Supervisor',
                senderInitials: 'ZA',
                content: 'I concur with Prof. Dr. Ahmad Zaidi. The Public Service Motivation mediating framework and structural equation modeling plan in Chapter 3 are well-aligned for Proposal Defence.',
                timestamp: DateTime(2026, 10, 10, 11, 30),
                isFromSupervisor: true,
                reactions: {'👏': 1},
              ),
              SupervisionDiscussionMessage(
                id: 'saz-m3',
                senderName: 'Sazrin bin Mohd',
                senderRole: 'Doctoral Candidate',
                senderInitials: 'SM',
                content: 'Thank you Prof. Dr. Ahmad Zaidi and Assoc. Prof. Dr. Zabeda! I have prepared my presentation slides for our upcoming online video consultation.',
                timestamp: DateTime(2026, 10, 10, 14, 15),
                isFromSupervisor: false,
                reactions: {'👍': 2},
              ),
            ],
          ),
        ],
        groupPosts: List.from(_defaultAhmadGroupPosts),
        drafts: List.from(_defaultAhmadDrafts),
        meetings: List.from(_defaultAhmadMeetings),
        sharedLinks: List.from(_defaultAhmadSharedLinks),
      );
      sessionSupervisionMap[candidateId] = ctx;
      return ctx;
    }

    if (candidateId == 'CGS-2022-7712' || (candidateName != null && candidateName.toLowerCase().contains('siti'))) {
      final ctx = CandidateSupervisionContext(
        candidateId: candidateId,
        candidateName: candidateName ?? 'Siti Hajar binti Osman',
        candidateStage: candidateStage ?? 'Thesis Examination & Viva Voce Stage',
        hasSupervisoryCommittee: true,
        mainSupervisor: mainSupervisor ?? 'Prof. Dr. Hamzah Ibrahim',
        coSupervisor: coSupervisor ?? 'Assoc. Prof. Dr. Noraini Ahmad',
        supervisorGroupName: 'Prof. Dr. Hamzah Ibrahim — All Supervisees Group',
        progress: ResearchWritingProgress.progressForCandidate(candidateId),
        individualThreads: List.from(_defaultAhmadIndividualThreads),
        groupPosts: List.from(_defaultAhmadGroupPosts),
        drafts: List.from(_defaultAhmadDrafts),
        meetings: List.from(_defaultAhmadMeetings),
        sharedLinks: List.from(_defaultAhmadSharedLinks),
      );
      sessionSupervisionMap[candidateId] = ctx;
      return ctx;
    }

    final ctx = CandidateSupervisionContext(
      candidateId: candidateId,
      candidateName: candidateName ?? 'Ahmad Razak Bin Ismail',
      candidateStage: candidateStage ?? 'Proposal Development Stage',
      hasSupervisoryCommittee: true,
      mainSupervisor: mainSupervisor ?? 'Prof. Dr. Hamzah Ibrahim',
      coSupervisor: coSupervisor ?? 'Assoc. Prof. Dr. Noraini Ahmad',
      supervisorGroupName: 'Prof. Dr. Hamzah Ibrahim — Supervision Group',
      progress: ResearchWritingProgress.progressForCandidate(candidateId),
      individualThreads: List.from(_defaultAhmadIndividualThreads),
      groupPosts: List.from(_defaultAhmadGroupPosts),
      drafts: List.from(_defaultAhmadDrafts),
      meetings: List.from(_defaultAhmadMeetings),
      sharedLinks: List.from(_defaultAhmadSharedLinks),
    );
    sessionSupervisionMap[candidateId] = ctx;
    return ctx;
  }

  /// Adds a new draft record into the candidate-scoped supervision context
  static void addDraftForCandidate(String candidateId, SupervisionDraftSubmission draft) {
    final ctx = contextForCandidate(candidateId: candidateId);
    ctx.drafts.insert(0, draft);
  }

  /// Clears the session map for test teardown
  static void clearSessionMap() {
    sessionSupervisionMap.clear();
  }
}

final List<IndividualSupervisionThread> _defaultAhmadIndividualThreads = [
  IndividualSupervisionThread(
    id: 'th-1',
    title: 'Chapter 2 Conceptual Framework & Indicator Stratification',
    starterName: 'Prof. Dr. Hamzah Ibrahim',
    starterRole: 'Main Supervisor',
    starterInitials: 'HI',
    createdAt: DateTime(2026, 9, 12, 14, 30),
    isPinned: true,
    attachmentName: 'Conceptual_Framework_Matrix.pdf',
    messages: [
      SupervisionDiscussionMessage(
        id: 'm1',
        senderName: 'Prof. Dr. Hamzah Ibrahim',
        senderRole: 'Main Supervisor',
        senderInitials: 'HI',
        content:
            'Ahmad, please review the latest framework indicators in Chapter 2. Ensure each construct maps cleanly to your survey instrument variables.',
        timestamp: DateTime(2026, 9, 12, 14, 30),
        isFromSupervisor: true,
        reactions: {'👍': 2, '💡': 1},
      ),
      SupervisionDiscussionMessage(
        id: 'm2',
        senderName: 'Assoc. Prof. Dr. Noraini Ahmad',
        senderRole: 'Co-Supervisor',
        senderInitials: 'NA',
        content:
            'I concur with Prof Hamzah. Also, check the sampling frame in Chapter 3 to ensure the 350-teacher target is adequately stratified across urban and rural schools.',
        timestamp: DateTime(2026, 9, 13, 9, 15),
        isFromSupervisor: true,
        reactions: {'👍': 1},
      ),
      SupervisionDiscussionMessage(
        id: 'm3',
        senderName: 'Ahmad Razak Bin Ismail',
        senderRole: 'Doctoral Candidate',
        senderInitials: 'AR',
        content:
            'Thank you Prof Hamzah and Dr Noraini. I have adjusted the sampling stratification in Chapter 3 and updated the conceptual diagram. I will upload Draft v3 into the submission tray shortly.',
        timestamp: DateTime(2026, 9, 14, 11, 45),
        isFromSupervisor: false,
        repliedToMessageId: 'm2',
        repliedToAuthor: 'Assoc. Prof. Dr. Noraini Ahmad',
        repliedToContent:
            'check the sampling frame in Chapter 3 to ensure the 350-teacher target is adequately stratified...',
        reactions: {'👏': 1},
      ),
    ],
  ),
  IndividualSupervisionThread(
    id: 'th-2',
    title: 'PGR12-1 Proposal Defence Readiness & Formatting Compliance',
    starterName: 'Ahmad Razak Bin Ismail',
    starterRole: 'Doctoral Candidate',
    starterInitials: 'AR',
    createdAt: DateTime(2026, 9, 14, 10, 0),
    linkUrl: 'https://docs.google.com/document/d/oum-thesis-draft-v3',
    messages: [
      SupervisionDiscussionMessage(
        id: 'm4',
        senderName: 'Ahmad Razak Bin Ismail',
        senderRole: 'Doctoral Candidate',
        senderInitials: 'AR',
        content:
            'Salam Prof Hamzah and Dr Noraini. I have finalized Chapters 1–3 and formatted them according to the OUM Thesis Manual 2026. Could we schedule a brief readiness review prior to my PGR12-1 submission?',
        timestamp: DateTime(2026, 9, 14, 10, 0),
        isFromSupervisor: false,
        reactions: {'👍': 2},
      ),
      SupervisionDiscussionMessage(
        id: 'm5',
        senderName: 'Prof. Dr. Hamzah Ibrahim',
        senderRole: 'Main Supervisor',
        senderInitials: 'HI',
        content:
            'Salam Ahmad. Your draft looks in good order. Please book a slot on the Supervision Meeting Calendar for next Tuesday to run through the presentation slides.',
        timestamp: DateTime(2026, 9, 14, 11, 30),
        isFromSupervisor: true,
        repliedToMessageId: 'm4',
        repliedToAuthor: 'Ahmad Razak Bin Ismail',
        reactions: {'✅': 1},
      ),
    ],
  ),
];

final List<SupervisorGroupPost> _defaultAhmadGroupPosts = [
  SupervisorGroupPost(
    id: 'gp-1',
    authorName: 'Prof. Dr. Hamzah Ibrahim',
    authorRole: 'Main Supervisor',
    authorInitials: 'HI',
    authorStage: 'Proposal Development Stage',
    title: 'November PGR12-1 Proposal Defence Cycle: Scheduling & Guidelines',
    content:
        'To all supervisees in Proposal stage: Ensure your operational definitions directly map to your conceptual framework variables before finalizing Chapter 3 instruments.',
    category: 'Methodology Guidance',
    createdAt: DateTime(2026, 9, 10, 9, 0),
    isPinned: true,
    attachmentName: 'Guideline_Construct_Validity_2026.pdf',
    reactions: {'👍': 4, '💡': 3},
    replies: [
      SupervisorGroupReply(
        id: 'gpr-1',
        authorName: 'Ahmad Razak Bin Ismail',
        authorRole: 'Doctoral Candidate',
        authorInitials: 'AR',
        content: 'Thank you Prof Hamzah. I have cross-checked the construct mappings with our Chapter 2 matrix.',
        createdAt: DateTime(2026, 9, 10, 10, 15),
        reactions: {'👍': 2},
      ),
      SupervisorGroupReply(
        id: 'gpr-2',
        authorName: 'Siti Sarah Binti Abdullah',
        authorRole: 'Doctoral Candidate',
        authorInitials: 'SS',
        content: 'Noted Prof. This guideline is very helpful for our pilot test preparations.',
        createdAt: DateTime(2026, 9, 10, 11, 30),
        reactions: {'🙏': 1},
      ),
    ],
  ),
  SupervisorGroupPost(
    id: 'gp-2',
    authorName: 'Zainab Binti Kassim',
    authorRole: 'Doctoral Candidate',
    authorInitials: 'ZK',
    authorStage: 'Proposal Development Stage',
    title: 'Instrument Validity & SEM Pilot Factor Loadings for Chapter 3',
    content:
        'Colleagues, for survey-based educational research with ~300 target sample, what is the recommended pilot size for instrument reliability verification?',
    category: 'Peer Discussion',
    createdAt: DateTime(2026, 9, 11, 14, 0),
    reactions: {'💡': 2},
    replies: [
      SupervisorGroupReply(
        id: 'gpr-3',
        authorName: 'Prof. Dr. Hamzah Ibrahim',
        authorRole: 'Main Supervisor',
        authorInitials: 'HI',
        content:
            'Zainab, conducting a pilot test with 30-50 respondents and presenting initial Cronbach Alpha and EFA loadings significantly strengthens your defense against methodology queries.',
        createdAt: DateTime(2026, 9, 11, 15, 30),
        isSupervisor: true,
        reactions: {'💡': 2, '👏': 1},
      ),
      SupervisorGroupReply(
        id: 'gpr-4',
        authorName: 'Ahmad Razak Bin Ismail',
        authorRole: 'Doctoral Candidate',
        authorInitials: 'AR',
        content:
            'I agree with Prof Hamzah. In my Chapter 3, I included the pilot reliability metrics from 40 trial teacher surveys which helped clarify construct validity.',
        createdAt: DateTime(2026, 9, 11, 16, 45),
        repliedToAuthor: 'Prof. Dr. Hamzah Ibrahim',
        repliedToContent: 'Zainab, conducting a pilot test with 30-50 respondents...',
        reactions: {'👍': 1},
      ),
    ],
  ),
  SupervisorGroupPost(
    id: 'gp-3',
    authorName: 'Ahmad Razak Bin Ismail',
    authorRole: 'Doctoral Candidate',
    authorInitials: 'AR',
    authorStage: 'Proposal Development Stage',
    title: 'Sampling Stratification: Urban vs Rural Cluster Selection in Digital Classrooms',
    content:
        'Sharing our discussion with Dr Noraini regarding stratified sampling across state education departments. We found that clustering by urban/rural school categories provides balanced variance across technological infrastructure variables.',
    category: 'Research Design',
    createdAt: DateTime(2026, 9, 14, 11, 0),
    linkUrl: 'https://docs.google.com/document/d/oum-sampling-matrix',
    reactions: {'💡': 3, '👏': 2},
    replies: [
      SupervisorGroupReply(
        id: 'gpr-5',
        authorName: 'Chong Wei Lun',
        authorRole: 'Doctoral Candidate',
        authorInitials: 'CW',
        content: 'Very helpful insight Ahmad! I had a similar question for Selangor cluster sampling.',
        createdAt: DateTime(2026, 9, 14, 14, 10),
        reactions: {'👍': 1},
      ),
    ],
  ),
  SupervisorGroupPost(
    id: 'gp-4',
    authorName: 'Siti Sarah Binti Abdullah',
    authorRole: 'Doctoral Candidate',
    authorInitials: 'SS',
    authorStage: 'Thesis / Viva Stage',
    title: 'Post-Proposal Data Collection & Viva Preparation Experience',
    content:
        'To all peers in Thesis stage: Make sure your ethics clearance and Ministry approval letters (EPRD) are submitted immediately after PGC endorses your Proposal Defence outcome. That saves 4–6 weeks of waiting time before fieldwork.',
    category: 'Viva & Milestones',
    createdAt: DateTime(2026, 9, 8, 16, 40),
    reactions: {'✅': 3},
    replies: [
      SupervisorGroupReply(
        id: 'gpr-6',
        authorName: 'David Tan',
        authorRole: 'Doctoral Candidate',
        authorInitials: 'DT',
        content: 'Thank you for the advice Siti! Will prepare the EPRD application in parallel.',
        createdAt: DateTime(2026, 9, 9, 8, 30),
        reactions: {'👍': 1},
      ),
    ],
  ),
];

final List<SupervisionDraftSubmission> _defaultAhmadDrafts = [
  SupervisionDraftSubmission(
    id: 'd3',
    title: 'Research Proposal Chapters 1-3 (Draft v3 - Revised Methodology)',
    stage: 'Proposal Stage',
    fileName: 'Proposal_Draft_v3_Ahmad_Razak.pdf',
    fileSize: '3.4 MB',
    uploadedAt: DateTime(2026, 9, 15, 16, 20),
    status: 'Under Review',
    supervisorComments: 'Pending Prof. Hamzah & Dr. Noraini review.',
  ),
  SupervisionDraftSubmission(
    id: 'd2',
    title: 'Research Proposal Chapter 2 (Literature Review & Framework)',
    stage: 'Proposal Stage',
    fileName: 'Proposal_Draft_v2_Chapter2.pdf',
    fileSize: '2.1 MB',
    uploadedAt: DateTime(2026, 9, 5, 10, 30),
    status: 'Reviewed with Comments',
    supervisorComments: 'Annotated copy returned with framework adjustments.',
    returnedFileName: 'Chapter2_Annotated_Hamzah.pdf',
  ),
  SupervisionDraftSubmission(
    id: 'd1',
    title: 'Research Proposal Chapter 1 (Introduction & Problem Statement)',
    stage: 'Proposal Stage',
    fileName: 'Proposal_Draft_v1_Chapter1.pdf',
    fileSize: '1.8 MB',
    uploadedAt: DateTime(2026, 8, 20, 14, 0),
    status: 'Reviewed with Comments',
    supervisorComments: 'Problem statement approved. Proceed to Chapter 2.',
  ),
];

final List<SupervisionMeetingProposal> _defaultAhmadMeetings = [
  SupervisionMeetingProposal(
    id: 'mtg-2',
    title: 'Proposal Defence Readiness & Instrument Review',
    date: '22 Sep 2026',
    time: '02:30 PM - 03:30 PM (MYT)',
    purpose: 'Review updated Chapter 3 sampling frame and discuss PGR12-1 readiness endorsement.',
    status: 'Confirmed',
    proposedBy: 'Ahmad Razak Bin Ismail',
    attendees: ['Prof. Dr. Hamzah Ibrahim', 'Assoc. Prof. Dr. Noraini Ahmad', 'Ahmad Razak Bin Ismail'],
    meetUrl: 'https://meet.google.com/oum-sup-hamzah-ahmad',
    supervisorNotes: 'Accepted by Prof. Hamzah and Dr. Noraini.',
    calendarDate: DateTime(2026, 9, 22),
    googleCalendarSynced: true,
  ),
  SupervisionMeetingProposal(
    id: 'mtg-1',
    title: 'Chapter 2 Literature Review Progress Consultation',
    date: '08 Sep 2026',
    time: '10:00 AM - 11:00 AM (MYT)',
    purpose: 'Discussion of transformational leadership constructs and theoretical foundations.',
    status: 'Completed',
    proposedBy: 'Ahmad Razak Bin Ismail',
    attendees: ['Prof. Dr. Hamzah Ibrahim', 'Ahmad Razak Bin Ismail'],
    meetUrl: 'https://meet.google.com/oum-sup-prev-0809',
    supervisorNotes: 'Meeting concluded with recommendations to adjust conceptual model.',
    calendarDate: DateTime(2026, 9, 8),
    googleCalendarSynced: true,
  ),
];

final List<Map<String, String>> _defaultAhmadSharedLinks = [
  {
    'title': 'Google Drive — Working Proposal Manuscript & Instrument Tables',
    'url': 'https://drive.google.com/drive/folders/oum-ahmad-phd-research-2026',
    'addedAt': '10 Aug 2026',
  },
  {
    'title': 'Google Doc — Chapter 3 Questionnaire Items & Pilot Matrix',
    'url': 'https://docs.google.com/document/d/oum-questionnaire-matrix-v2',
    'addedAt': '01 Sep 2026',
  },
];

/// Candidate Calendar & Upcoming Events
class CandidateCalendarEvent {
  const CandidateCalendarEvent({
    required this.id,
    required this.title,
    required this.date,
    required this.time,
    required this.category, // 'Supervision Meeting', 'PGR03 Progress Report', 'Proposal Defence', 'Viva Voce', 'Correction Deadline', 'Candidature Deadline'
    required this.status, // 'Upcoming', 'Confirmed', 'Pending Action', 'Completed'
    this.meetUrl,
    this.location,
    this.description,
  });

  final String id;
  final String title;
  final String date;
  final String time;
  final String category;
  final String status;
  final String? meetUrl;
  final String? location;
  final String? description;
}

/// Doctoral Community Post (supports Reactions)
class DoctoralCommunityPost {
  const DoctoralCommunityPost({
    required this.id,
    required this.authorName,
    required this.authorProgramme,
    required this.authorInitials,
    required this.title,
    required this.content,
    required this.category,
    required this.createdAt,
    this.likesCount = 0,
    this.isPinned = false,
    this.replies = const [],
    this.attachmentName,
    this.linkUrl,
    this.reactions = const {},
  });

  final String id;
  final String authorName;
  final String authorProgramme;
  final String authorInitials;
  final String title;
  final String content;
  final String category;
  final DateTime createdAt;
  final int likesCount;
  final bool isPinned;
  final List<DoctoralCommunityReply> replies;
  final String? attachmentName;
  final String? linkUrl;
  final Map<String, int> reactions;

  DoctoralCommunityPost copyWith({
    String? id,
    String? authorName,
    String? authorProgramme,
    String? authorInitials,
    String? title,
    String? content,
    String? category,
    DateTime? createdAt,
    int? likesCount,
    bool? isPinned,
    List<DoctoralCommunityReply>? replies,
    String? attachmentName,
    String? linkUrl,
    Map<String, int>? reactions,
  }) {
    return DoctoralCommunityPost(
      id: id ?? this.id,
      authorName: authorName ?? this.authorName,
      authorProgramme: authorProgramme ?? this.authorProgramme,
      authorInitials: authorInitials ?? this.authorInitials,
      title: title ?? this.title,
      content: content ?? this.content,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
      likesCount: likesCount ?? this.likesCount,
      isPinned: isPinned ?? this.isPinned,
      replies: replies ?? this.replies,
      attachmentName: attachmentName ?? this.attachmentName,
      linkUrl: linkUrl ?? this.linkUrl,
      reactions: reactions ?? this.reactions,
    );
  }
}

/// Doctoral Community Reply (supports Reply Context & Reactions)
class DoctoralCommunityReply {
  const DoctoralCommunityReply({
    required this.id,
    required this.authorName,
    required this.authorProgramme,
    required this.authorInitials,
    required this.content,
    required this.createdAt,
    this.isSupervisor = false,
    this.repliedToMessageId,
    this.repliedToAuthor,
    this.repliedToContent,
    this.attachmentName,
    this.reactions = const {},
  });

  final String id;
  final String authorName;
  final String authorProgramme;
  final String authorInitials;
  final String content;
  final DateTime createdAt;
  final bool isSupervisor;
  final String? repliedToMessageId;
  final String? repliedToAuthor;
  final String? repliedToContent;
  final String? attachmentName;
  final Map<String, int> reactions;

  DoctoralCommunityReply copyWith({
    String? id,
    String? authorName,
    String? authorProgramme,
    String? authorInitials,
    String? content,
    DateTime? createdAt,
    bool? isSupervisor,
    String? repliedToMessageId,
    String? repliedToAuthor,
    String? repliedToContent,
    String? attachmentName,
    Map<String, int>? reactions,
  }) {
    return DoctoralCommunityReply(
      id: id ?? this.id,
      authorName: authorName ?? this.authorName,
      authorProgramme: authorProgramme ?? this.authorProgramme,
      authorInitials: authorInitials ?? this.authorInitials,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      isSupervisor: isSupervisor ?? this.isSupervisor,
      repliedToMessageId: repliedToMessageId ?? this.repliedToMessageId,
      repliedToAuthor: repliedToAuthor ?? this.repliedToAuthor,
      repliedToContent: repliedToContent ?? this.repliedToContent,
      attachmentName: attachmentName ?? this.attachmentName,
      reactions: reactions ?? this.reactions,
    );
  }
}

/// Candidate Announcement
class CandidateAnnouncement {
  const CandidateAnnouncement({
    required this.id,
    required this.title,
    required this.category,
    required this.publishedDate,
    required this.summary,
    required this.fullDetail,
    this.isPinned = false,
    this.isRead = false,
    this.expiryDate,
  });

  final String id;
  final String title;
  final String category;
  final DateTime publishedDate;
  final String summary;
  final String fullDetail;
  final bool isPinned;
  final bool isRead;
  final DateTime? expiryDate;
}

/// Knowledge Centre Article
class KnowledgeArticle {
  const KnowledgeArticle({
    required this.id,
    required this.title,
    required this.category,
    required this.summary,
    required this.content,
    this.downloadFileName,
    this.downloadFileSize,
    this.tags = const [],
  });

  final String id;
  final String title;
  final String category;
  final String summary;
  final String content;
  final String? downloadFileName;
  final String? downloadFileSize;
  final List<String> tags;
}
