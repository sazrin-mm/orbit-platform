import 'package:flutter/foundation.dart';

/// Central institutional configuration model for ORBIT.
///
/// This provides configurable terminology and branding so labels such as
/// "Open University Malaysia", "OUM Graduate Centre", and platform nomenclature
/// are managed centrally rather than hard-coded across individual screens.
class InstitutionConfig {
  const InstitutionConfig({
    this.institutionName = 'Open University Malaysia',
    this.institutionShortName = 'OUM',
    this.graduateCentreName = 'OUM Graduate Centre',
    this.graduateCentreShortName = 'OUMGC',
    this.platformName = 'ORBIT',
    this.platformFullName =
        'Open Research Business Intelligence & Transformation',
    this.tagline = 'Connecting Research. Driving Excellence.',
    this.presentationTitle = 'OUM | ORBIT',
    this.environmentLabel = 'PROTOTYPE',
    this.versionLabel = 'ORBIT v0.1',
    this.isPrototypeMode = true,
    this.currentRoleTitle = 'OUMGC Manager',
    this.currentUserDisplayName = 'Prototype Manager',
    this.currentUserEmail = 'manager.demo@oum.edu.my',
    this.logoAssetPath = 'assets/images/oum_logo.png',
    this.candidateLabelSingular = 'Candidate',
    this.candidateLabelPlural = 'Candidates',
    this.supervisorLabelSingular = 'Supervisor',
    this.supervisorLabelPlural = 'Supervisors',
    this.proposalDefenceLabel = 'Proposal Defence',
    this.proposalDefenceShort = 'PD',
    this.vivaVoceLabel = 'Viva Voce',
    this.vivaVoceShort = 'Viva',
    this.pgcLabel = 'PGC / MJPAU',
    // Confirmed OUM Form Codes
    this.formPgr01 = 'PGR01',
    this.formPgr02 = 'PGR02',
    this.formPgr12_1 = 'PGR12-1',
    this.formPgr12_2 = 'PGR12-2',
    // Configurable Labour Cost & ROI Assumptions (Illustrative prototype defaults)
    this.defaultMonthlySalaryAndBenefits = 4500.0,
    this.defaultWorkingDaysPerMonth = 26,
    this.defaultWorkingHoursPerDay = 8,
    this.defaultDevelopmentCost = 50000.0,
    this.defaultAnnualOperatingCost = 12000.0,
  });

  final String institutionName;
  final String institutionShortName;
  final String graduateCentreName;
  final String graduateCentreShortName;
  final String platformName;
  final String platformFullName;
  final String tagline;
  final String presentationTitle;
  final String environmentLabel;
  final String versionLabel;
  final bool isPrototypeMode;
  final String currentRoleTitle;
  final String currentUserDisplayName;
  final String currentUserEmail;
  final String logoAssetPath;

  final String candidateLabelSingular;
  final String candidateLabelPlural;
  final String supervisorLabelSingular;
  final String supervisorLabelPlural;
  final String proposalDefenceLabel;
  final String proposalDefenceShort;
  final String vivaVoceLabel;
  final String vivaVoceShort;
  final String pgcLabel;

  /// Confirmed Form Codes
  final String formPgr01;
  final String formPgr02;
  final String formPgr12_1;
  final String formPgr12_2;

  /// Labour Costing Defaults (Illustrative Prototype Values)
  final double defaultMonthlySalaryAndBenefits;
  final int defaultWorkingDaysPerMonth;
  final int defaultWorkingHoursPerDay;
  final double defaultDevelopmentCost;
  final double defaultAnnualOperatingCost;

  /// Backwards compatibility alias for annual operating cost
  double get defaultAnnualMaintenanceCost => defaultAnnualOperatingCost;

  /// Calculated hourly employment cost based on approved formula:
  /// (Monthly Salary + Benefits) / (Working Days) / (Working Hours)
  double calculateHourlyRate({
    double? monthlySalaryAndBenefits,
    int? workingDays,
    int? workingHours,
  }) {
    final salary = monthlySalaryAndBenefits ?? defaultMonthlySalaryAndBenefits;
    final days = workingDays ?? defaultWorkingDaysPerMonth;
    final hours = workingHours ?? defaultWorkingHoursPerDay;
    if (days <= 0 || hours <= 0) return 0.0;
    return salary / days / hours;
  }

  /// Default singleton configuration for the application.
  static const InstitutionConfig current = InstitutionConfig();

  /// Predefined prototype roles for role-based UAT preview.
  static const OrbitUserProfile managerProfile = OrbitUserProfile(
    id: 'manager',
    displayName: 'Prototype Manager',
    roleTitle: 'OUMGC Manager',
    initials: 'PM',
    email: 'manager.demo@oum.edu.my',
    isManager: true,
  );

  static const OrbitUserProfile officerAProfile = OrbitUserProfile(
    id: 'officer_a',
    displayName: 'Prototype Officer A',
    roleTitle: 'Research Governance Lead',
    initials: 'OA',
    email: 'officer.a@oum.edu.my',
    isManager: false,
  );

  static const OrbitUserProfile officerBProfile = OrbitUserProfile(
    id: 'officer_b',
    displayName: 'Prototype Officer B',
    roleTitle: 'Governance & Examination Officer',
    initials: 'OB',
    email: 'officer.b@oum.edu.my',
    isManager: false,
  );

  static const OrbitUserProfile officerCProfile = OrbitUserProfile(
    id: 'officer_c',
    displayName: 'Prototype Officer C',
    roleTitle: 'Candidature & Defence Coordinator',
    initials: 'OC',
    email: 'officer.c@oum.edu.my',
    isManager: false,
  );

  static const OrbitUserProfile officerDProfile = OrbitUserProfile(
    id: 'officer_d',
    displayName: 'Prototype Officer D',
    roleTitle: 'Academic Workflow Officer',
    initials: 'OD',
    email: 'officer.d@oum.edu.my',
    isManager: false,
  );

  static const OrbitUserProfile candidateProfile = OrbitUserProfile(
    id: 'candidate_ahmad',
    displayName: 'Ahmad Razak Bin Ismail',
    roleTitle: 'Doctoral Candidate',
    initials: 'AR',
    email: 'ahmad.razak@oum.edu.my',
    isCandidate: true,
    candidateId: 'CGS-2023-8819',
    programme: 'Doctor of Philosophy (Education)',
    faculty: 'Faculty of Education',
  );

  static const OrbitUserProfile preResearchCandidateProfile = OrbitUserProfile(
    id: 'candidate_aisyah',
    displayName: 'Nur Aisyah Binti Rahman',
    roleTitle: 'Doctoral Candidate — Pre-Research / PGR01 Required',
    initials: 'NA',
    email: 'aisyah.rahman@oum.edu.my',
    isCandidate: true,
    candidateId: 'CGS-2024-9102',
    programme: 'Doctor of Philosophy (Business Administration)',
    faculty: 'Faculty of Business and Management',
  );

  static const OrbitUserProfile supervisorProfile = OrbitUserProfile(
    id: 'supervisor_hamzah',
    displayName: 'Prof. Dr. Hamzah Ibrahim',
    roleTitle: 'Main Supervisor',
    initials: 'HI',
    email: 'hamzah.ibrahim@oum.edu.my',
    isSupervisor: true,
    faculty: 'Faculty of Education',
    programme: 'Doctor of Philosophy (Education)',
  );

  static const OrbitUserProfile coSupervisorProfile = OrbitUserProfile(
    id: 'co_supervisor_noraini',
    displayName: 'Assoc. Prof. Dr. Noraini Ahmad',
    roleTitle: 'Co-Supervisor',
    initials: 'NA',
    email: 'noraini.ahmad@oum.edu.my',
    isSupervisor: true,
    isCoSupervisor: true,
    faculty: 'Faculty of Education',
    programme: 'Doctor of Philosophy (Education)',
  );

  static const OrbitUserProfile pdProfile = OrbitUserProfile(
    id: 'pd_nor_aziah',
    displayName: 'Dr. Nor Aziah',
    roleTitle: 'Programme Director (PhD Edu)',
    initials: 'NA',
    email: 'nor.aziah@oum.edu.my',
    isProgrammeDirector: true,
    faculty: 'Faculty of Education',
    programme: 'Doctor of Philosophy (Education)',
    assignedProgrammes: [
      'Doctor of Philosophy (Education)',
      'PhD in Education',
      'PhD (Edu)',
      'EDD',
      'Doctor of Education',
    ],
  );

  static const List<OrbitUserProfile> availableProfiles = [
    managerProfile,
    officerAProfile,
    officerBProfile,
    officerCProfile,
    officerDProfile,
    candidateProfile,
    preResearchCandidateProfile,
    supervisorProfile,
    coSupervisorProfile,
    pdProfile,
  ];

  /// Global active profile notifier
  static final ValueNotifier<OrbitUserProfile> activeProfileNotifier =
      ValueNotifier<OrbitUserProfile>(candidateProfile);

  /// Global candidate avatar notifier for synchronized live photo updates (filename)
  static final ValueNotifier<String?> candidateAvatarNotifier =
      ValueNotifier<String?>(null);

  /// Global candidate avatar bytes notifier for direct live image synchronization
  static final ValueNotifier<Uint8List?> candidateAvatarBytesNotifier =
      ValueNotifier<Uint8List?>(null);

  /// Persona-based candidate photo bytes map for persistence across switches
  static final Map<String, Uint8List?> candidatePhotoBytesMap = {};

  static OrbitUserProfile get activeProfile => activeProfileNotifier.value;

  static void setActiveProfile(OrbitUserProfile profile) {
    activeProfileNotifier.value = profile;
    if (profile.isCandidate) {
      final id = profile.candidateId ?? profile.id;
      candidateAvatarBytesNotifier.value = candidatePhotoBytesMap[id];
    } else {
      candidateAvatarBytesNotifier.value = null;
    }
  }
}

/// Profile representation for role-based experience previews
class OrbitUserProfile {
  const OrbitUserProfile({
    required this.id,
    required this.displayName,
    required this.roleTitle,
    required this.initials,
    required this.email,
    this.isManager = false,
    this.isCandidate = false,
    this.isSupervisor = false,
    this.isCoSupervisor = false,
    this.isProgrammeDirector = false,
    this.candidateId,
    this.programme,
    this.faculty,
    this.assignedProgrammes = const [],
  });

  final String id;
  final String displayName;
  final String roleTitle;
  final String initials;
  final String email;
  final bool isManager;
  final bool isCandidate;
  final bool isSupervisor;
  final bool isCoSupervisor;
  final bool isProgrammeDirector;
  final String? candidateId;
  final String? programme;
  final String? faculty;
  final List<String> assignedProgrammes;

  String get name => displayName;
  String get title => roleTitle;
  bool get isOfficer => !isManager && !isAcademicRole;
  bool get isAcademicRole => isCandidate || isSupervisor || isProgrammeDirector;
}
