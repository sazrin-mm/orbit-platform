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

  static const List<OrbitUserProfile> availableProfiles = [
    managerProfile,
    officerAProfile,
    officerBProfile,
    officerCProfile,
    officerDProfile,
  ];

  /// Global active profile notifier
  static final ValueNotifier<OrbitUserProfile> activeProfileNotifier =
      ValueNotifier<OrbitUserProfile>(managerProfile);

  static OrbitUserProfile get activeProfile => activeProfileNotifier.value;

  static void setActiveProfile(OrbitUserProfile profile) {
    activeProfileNotifier.value = profile;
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
  });

  final String id;
  final String displayName;
  final String roleTitle;
  final String initials;
  final String email;
  final bool isManager;

  String get name => displayName;
  String get title => roleTitle;
  bool get isOfficer => !isManager;
}
