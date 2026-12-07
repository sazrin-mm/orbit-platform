import 'package:flutter/foundation.dart';
import '../shared/services/shared_storage/shared_storage.dart';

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

  static const OrbitUserProfile budgetCoordinatorProfile = OrbitUserProfile(
    id: 'budget_coordinator',
    displayName: 'Puan Zaiton binti Sulaiman',
    roleTitle: 'Budget & Finance Coordinator, OUMGC',
    initials: 'ZS',
    email: 'zaiton_sulaiman@oum.edu.my',
    faculty: 'OUM Graduate Centre (Finance Unit)',
  );

  static const OrbitUserProfile officerMuniraProfile = OrbitUserProfile(
    id: 'officer_munira',
    displayName: 'Nor Munira Binti Mahmood',
    roleTitle: 'Senior Governance & Operations Officer',
    initials: 'NM',
    email: 'munira.mahmood@oum.edu.my',
    isManager: false,
  );

  static const OrbitUserProfile officerAzrulProfile = OrbitUserProfile(
    id: 'officer_azrul',
    displayName: 'Muhammad Azrul Bin Mosri',
    roleTitle: 'Research Candidature & Examination Officer',
    initials: 'MA',
    email: 'azrul.mosri@oum.edu.my',
    isManager: false,
  );

  static const OrbitUserProfile officerSitiAminahTempProfile = OrbitUserProfile(
    id: 'officer_siti_aminah_temp',
    displayName: 'Siti Aminah binti Razali (Temp)',
    roleTitle: 'Temporary Examination & VIVA Logistics Assistant',
    initials: 'SA',
    email: 'siti.aminah@oum.edu.my',
    isManager: false,
  );

  /// Backwards-compatible symbol aliases mapped to canonical real OUMGC staff
  static const OrbitUserProfile officerAProfile = officerMuniraProfile;
  static const OrbitUserProfile officerBProfile = officerAzrulProfile;
  static const OrbitUserProfile officerCProfile = officerMuniraProfile;
  static const OrbitUserProfile officerDProfile = officerSitiAminahTempProfile;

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

  static const OrbitUserProfile thesisCandidateProfile = OrbitUserProfile(
    id: 'candidate_siti_hajar',
    displayName: 'Siti Hajar binti Osman',
    roleTitle: 'Doctoral Candidate — Thesis / PGR12-2',
    initials: 'SH',
    email: 'siti.hajar@oum.edu.my',
    isCandidate: true,
    candidateId: 'CGS-2022-7712',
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
    roleTitle: 'Professor & Doctoral Supervisor',
    initials: 'HI',
    email: 'hamzah.ibrahim@oum.edu.my',
    isAcademic: true,
    isSupervisor: true,
    isAssessor: true,
    isExaminer: true,
    academicId: 'ACAD-HAMZAH-IBRAHIM',
    faculty: 'Faculty of Education',
    programme: 'Doctor of Philosophy (Education)',
  );

  static const OrbitUserProfile coSupervisorProfile = OrbitUserProfile(
    id: 'co_supervisor_noraini',
    displayName: 'Assoc. Prof. Dr. Noraini Ahmad',
    roleTitle: 'Co-Supervisor',
    initials: 'NA',
    email: 'noraini.ahmad@oum.edu.my',
    isAcademic: true,
    isSupervisor: true,
    isCoSupervisor: true,
    isAssessor: true,
    isExaminer: true,
    academicId: 'ACAD-NORAINI-AHMAD',
    faculty: 'Faculty of Education',
    programme: 'Doctor of Philosophy (Education)',
  );

  static const OrbitUserProfile pdProfile = OrbitUserProfile(
    id: 'pd_nor_aziah',
    displayName: 'Dr. Nor Aziah',
    roleTitle: 'Academic rank pending authoritative confirmation',
    initials: 'NA',
    email: 'nor.aziah@oum.edu.my',
    isAcademic: true,
    isSupervisor: true,
    isAssessor: true,
    isExaminer: true,
    isProgrammeDirector: false,
    faculty: 'Faculty affiliation pending authoritative confirmation',
    assignedProgrammes: [],
  );

  static const OrbitUserProfile pdFbmProfile = OrbitUserProfile(
    id: 'pd_siti_mariam',
    displayName: 'Assoc. Prof. Dr. Siti Mariam',
    roleTitle: 'Associate Professor (FBM)',
    initials: 'SM',
    email: 'siti.mariam@oum.edu.my',
    isAcademic: true,
    isSupervisor: true,
    isAssessor: true,
    isExaminer: true,
    isProgrammeDirector: false,
    faculty: 'Faculty of Business and Management',
    assignedProgrammes: [],
  );

  static const OrbitUserProfile pdFtasProfile = OrbitUserProfile(
    id: 'pd_david_wong',
    displayName: 'Prof. Dr. David Wong',
    roleTitle: 'Professor & Senior Academic Fellow (FTAS)',
    initials: 'DW',
    email: 'david.wong@oum.edu.my',
    isAcademic: true,
    isSupervisor: true,
    isAssessor: true,
    isExaminer: true,
    isProgrammeDirector: false,
    academicId: 'PD_DAVID_WONG',
    faculty: 'Faculty of Technology & Applied Sciences',
    assignedProgrammes: [
      'Doctor of Philosophy (Information Technology)',
      'Doctor of Philosophy (Science)',
    ],
  );

  static const OrbitUserProfile pdFsshProfile = OrbitUserProfile(
    id: 'pd_kamaruddin',
    displayName: 'Dr. Kamaruddin Yusof',
    roleTitle: 'Senior Lecturer (FSSH)',
    initials: 'KY',
    email: 'kamaruddin.y@oum.edu.my',
    isAcademic: true,
    isSupervisor: true,
    isAssessor: true,
    isExaminer: true,
    isProgrammeDirector: false,
    faculty: 'Faculty of Social Sciences & Humanities',
    assignedProgrammes: [],
  );

  static const OrbitUserProfile pdFcaProfile = OrbitUserProfile(
    id: 'pd_faridah',
    displayName: 'Dr. Faridah Binti Hassan',
    roleTitle: 'Senior Lecturer',
    initials: 'FH',
    email: 'faridah.hassan@oum.edu.my',
    isAcademic: true,
    isSupervisor: true,
    isAssessor: true,
    isExaminer: true,
    isProgrammeDirector: false,
    faculty: 'Faculty of Computing and Analytics',
    assignedProgrammes: [],
  );

  static const OrbitUserProfile pdHarvinderProfile = OrbitUserProfile(
    id: 'pd_harvinder',
    displayName: 'Assoc. Prof. Dr. Harvinder Kaur',
    roleTitle: 'Programme Director',
    initials: 'HK',
    email: 'harvinder_kaur@oum.edu.my',
    isAcademic: true,
    isSupervisor: true,
    isAssessor: true,
    isExaminer: true,
    isProgrammeDirector: true,
    isPgcMember: true,
    isChairperson: true,
    academicId: 'ACAD-HARVINDER-KAUR',
    faculty: 'Faculty of Education',
    programme: 'Doctor of Philosophy (Education)',
    assignedProgrammes: [
      'Doctor of Philosophy (Education)',
      'PhD in Education',
      'PHD(EDU)',
      'PhD (Edu)',
    ],
  );

  static const OrbitUserProfile pdHazalinaFcaProfile = OrbitUserProfile(
    id: 'pd_hazalina_fca',
    displayName: 'Dr. Hazalina binti Hashim',
    roleTitle: 'Programme Director (PhD IT) & FCA PGC Member',
    initials: 'HH',
    email: 'hazalina_hashim@oum.edu.my',
    isAcademic: true,
    isSupervisor: true,
    isAssessor: true,
    isExaminer: true,
    isProgrammeDirector: true,
    isPgcMember: true,
    academicId: 'ACAD-HAZALINA-HASHIM',
    faculty: 'Faculty of Computing and Analytics',
    programme: 'Doctor of Philosophy (Information Technology)',
    assignedProgrammes: [
      'Doctor of Philosophy (Information Technology)',
      'PhD in Information Technology',
      'PhD (IT)',
      'PHD (IT)',
      'PRG-PHD-IT',
    ],
  );

  static const OrbitUserProfile candidateSazrinProfile = OrbitUserProfile(
    id: 'candidate_sazrin',
    displayName: 'Sazrin bin Mohd',
    roleTitle: 'Doctoral Candidate — DBA / Proposal Defence',
    initials: 'SM',
    email: 'sazrin.mohd@oum.edu.my',
    isCandidate: true,
    candidateId: 'CGS-2026-PROP',
    programme: 'Doctor of Business Administration (DBA)',
    faculty: 'Faculty of Business and Management',
  );

  static const OrbitUserProfile supervisorAhmadZaidiProfile = OrbitUserProfile(
    id: 'supervisor_ahmad_zaidi',
    displayName: 'Prof. Dr. Ahmad Zaidi',
    roleTitle: 'Professor & Main Supervisor (FBM)',
    initials: 'AZ',
    email: 'ahmad_zaidi@oum.edu.my',
    isAcademic: true,
    isSupervisor: true,
    isAssessor: true,
    isExaminer: true,
    academicId: 'ACAD-AHMAD-ZAIDI',
    faculty: 'Faculty of Business and Management',
    programme: 'Doctor of Business Administration (DBA)',
  );

  static const OrbitUserProfile pdNusrahProfile = OrbitUserProfile(
    id: 'pd_nusrah',
    displayName: 'Dr. Nusrah binti Samat',
    roleTitle: 'Programme Director (DBA)',
    initials: 'NS',
    email: 'nusrah_samat@oum.edu.my',
    isAcademic: true,
    isSupervisor: true,
    isAssessor: true,
    isExaminer: true,
    isProgrammeDirector: true,
    isPgcMember: true,
    isChairperson: true,
    academicId: 'ACAD-NUSRAH-SAMAT',
    faculty: 'Faculty of Business and Management',
    programme: 'Doctor of Business Administration (DBA)',
    assignedProgrammes: [
      'Doctor of Business Administration (DBA)',
      'Doctor of Business Administration',
      'DBA',
      'PRG-DBA',
    ],
  );

  static const OrbitUserProfile assessorZabedaProfile = OrbitUserProfile(
    id: 'assessor_zabeda',
    displayName: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
    roleTitle: 'External Assessor & Co-Supervisor (IIUM)',
    initials: 'ZA',
    email: 'zabeda@iium.edu.my',
    isAcademic: true,
    isSupervisor: true,
    isCoSupervisor: true,
    isAssessor: true,
    isExaminer: true,
    academicId: 'ACAD-EXT-ZABEDA',
    institution: 'International Islamic University Malaysia',
    faculty: 'International Islamic University Malaysia',
    programme: 'Doctor of Business Administration (DBA)',
  );

  static const OrbitUserProfile drAbdulMutalibProfile = OrbitUserProfile(
    id: 'assessor_mutalib',
    displayName: 'Dr. Abdul Mutalib bin Mohamed Azim',
    roleTitle: 'Internal Assessor & Programme Director (PhD BA)',
    initials: 'AM',
    email: 'abdul_mutalib@oum.edu.my',
    isAcademic: true,
    isSupervisor: true,
    isAssessor: true,
    isExaminer: true,
    isProgrammeDirector: true,
    isPgcMember: true,
    isChairperson: true,
    academicId: 'ACAD-ABDUL-MUTALIB',
    faculty: 'Faculty of Business & Management',
    programme: 'Doctor of Philosophy (Business Administration)',
    assignedProgrammes: [
      'Doctor of Philosophy (Business Administration)',
      'PhD in Business Administration',
      'PhD (BA)',
      'PhD (Business Administration)',
      'PRG-PHD-BA',
    ],
  );

  static const OrbitUserProfile supervisorSitiRahmahProfile = OrbitUserProfile(
    id: 'supervisor_siti_rahmah',
    displayName: 'Assoc. Prof. Dr. Siti Rahmah',
    roleTitle: 'Associate Professor & Doctoral Supervisor (FBM)',
    initials: 'SR',
    email: 'siti.rahmah@oum.edu.my',
    isAcademic: true,
    isSupervisor: true,
    isAssessor: true,
    isExaminer: true,
    academicId: 'ACAD-SITI-RAHMAH',
    faculty: 'Faculty of Business and Management',
    programme: 'Doctor of Philosophy (Business Administration)',
  );

  static const OrbitUserProfile supervisorIsmailZakariaProfile = OrbitUserProfile(
    id: 'supervisor_ismail_zakaria',
    displayName: 'Prof. Dr. Ismail bin Zakaria',
    roleTitle: 'Professor & Doctoral Supervisor (FBM)',
    initials: 'IZ',
    email: 'ismail.zakaria@oum.edu.my',
    isAcademic: true,
    isSupervisor: true,
    isAssessor: true,
    isExaminer: true,
    academicId: 'ACAD-ISMAIL-ZAKARIA',
    faculty: 'Faculty of Business and Management',
    programme: 'Doctor of Philosophy (Business Administration)',
  );

  /// Backwards-compatible aliases for single canonical Dr. Abdul Mutalib identity
  static const OrbitUserProfile assessorMutalibProfile = drAbdulMutalibProfile;
  static const OrbitUserProfile pdMutalibProfile = drAbdulMutalibProfile;

  /// Backwards-compatible alias for single canonical Hamzah identity
  static const OrbitUserProfile assessorExaminerProfile = supervisorProfile;

  static const List<OrbitUserProfile> availableProfiles = [
    managerProfile,
    budgetCoordinatorProfile,
    officerMuniraProfile,
    officerAzrulProfile,
    officerSitiAminahTempProfile,
    supervisorSitiRahmahProfile,
    supervisorIsmailZakariaProfile,
    pdHazalinaFcaProfile,
    candidateSazrinProfile,
    supervisorAhmadZaidiProfile,
    pdNusrahProfile,
    drAbdulMutalibProfile,
    assessorZabedaProfile,
    candidateProfile,
    thesisCandidateProfile,
    preResearchCandidateProfile,
    supervisorProfile,
    coSupervisorProfile,
    pdHarvinderProfile,
    pdProfile,
    pdFbmProfile,
    pdFtasProfile,
    pdFsshProfile,
    pdFcaProfile,
  ];

  static const String kActiveProfileStorageKey = 'orbit_active_profile_id';

  static OrbitUserProfile getInitialProfile({String? initialRoute}) {
    try {
      final savedId = SharedStorageService.getString(kActiveProfileStorageKey);
      if (savedId != null && savedId.isNotEmpty) {
        if (savedId == 'assessor_examiner_hamzah' || savedId == 'supervisor_hamzah') {
          return supervisorProfile;
        }
        if (savedId == 'assessor_mutalib' || savedId == 'pd_mutalib' || savedId == 'dr_abdul_mutalib') {
          return drAbdulMutalibProfile;
        }
        if (savedId == 'assessor_zabeda') {
          return assessorZabedaProfile;
        }
        if (savedId == 'officer_a' || savedId == 'officer_c') {
          return officerMuniraProfile;
        }
        if (savedId == 'officer_b') {
          return officerAzrulProfile;
        }
        if (savedId == 'officer_d') {
          return officerSitiAminahTempProfile;
        }
        final match = availableProfiles.firstWhere(
          (p) => p.id == savedId,
          orElse: () => candidateProfile,
        );
        return match;
      }
    } catch (_) {}

    // Never default an academic/PD route session to candidateProfile/Ahmad Razak
    if (initialRoute != null) {
      final clean = initialRoute.replaceAll('#/', '').replaceAll('/', '').split('?').first;
      if (clean == 'programme_director' || clean == 'pd_action_centre') {
        return pdHarvinderProfile;
      } else if (clean == 'academic_home' || clean == 'academic_profile') {
        return pdHarvinderProfile;
      } else if (clean == 'supervisor_workspace' || clean == 'supervision') {
        return supervisorProfile;
      } else if (clean == 'assessor_workspace' || clean == 'examiner_workspace') {
        return supervisorProfile;
      } else if (clean == 'academic_profile_verification') {
        return managerProfile;
      }
    }

    return candidateProfile;
  }

  /// Global active profile notifier
  static final ValueNotifier<OrbitUserProfile> activeProfileNotifier = () {
    final notifier = ValueNotifier<OrbitUserProfile>(getInitialProfile());
    notifier.addListener(() {
      try {
        SharedStorageService.setString(kActiveProfileStorageKey, notifier.value.id);
      } catch (_) {}
    });
    return notifier;
  }();

  /// Global candidate avatar notifier for synchronized live photo updates (filename)
  static final ValueNotifier<String?> candidateAvatarNotifier =
      ValueNotifier<String?>(null);

  /// Global candidate avatar bytes notifier for direct live image synchronization
  static final ValueNotifier<Uint8List?> candidateAvatarBytesNotifier =
      ValueNotifier<Uint8List?>(null);

  /// Persona-based candidate photo bytes map for persistence across switches
  static final Map<String, Uint8List?> candidatePhotoBytesMap = {};

  static OrbitUserProfile get activeProfile => activeProfileNotifier.value;

  static void Function(OrbitUserProfile profile)? onPersonaSwitchRequested;

  static void switchPersona(OrbitUserProfile profile) {
    if (onPersonaSwitchRequested != null) {
      onPersonaSwitchRequested!(profile);
    } else {
      setActiveProfile(profile);
    }
  }

  static void setActiveProfile(OrbitUserProfile profile) {
    if (onPersonaSwitchRequested != null) {
      onPersonaSwitchRequested!(profile);
      return;
    }
    commitActiveProfile(profile);
  }

  static void commitActiveProfile(OrbitUserProfile profile) {
    activeProfileNotifier.value = profile;
    try {
      SharedStorageService.setString(kActiveProfileStorageKey, profile.id);
    } catch (_) {}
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
    this.isAcademic = false,
    this.isSupervisor = false,
    this.isCoSupervisor = false,
    this.isProgrammeDirector = false,
    this.isAssessor = false,
    this.isExaminer = false,
    this.isPgcMember = false,
    this.isChairperson = false,
    this.candidateId,
    this.academicId,
    this.programme,
    this.faculty,
    this.institution,
    this.assignedProgrammes = const [],
  });

  final String id;
  final String displayName;
  final String roleTitle;
  final String initials;
  final String email;
  final bool isManager;
  final bool isCandidate;
  final bool isAcademic;
  final bool isSupervisor;
  final bool isCoSupervisor;
  final bool isProgrammeDirector;
  final bool isAssessor;
  final bool isExaminer;
  final bool isPgcMember;
  final bool isChairperson;
  final String? candidateId;
  final String? academicId;
  final String? programme;
  final String? faculty;
  final String? institution;
  final List<String> assignedProgrammes;

  String get name => displayName;
  String get title => roleTitle;
  bool get isOfficer => !isManager && !isAcademicRole;
  bool get isAcademicRole => isAcademic || isCandidate || isSupervisor || isCoSupervisor || isProgrammeDirector || isAssessor || isExaminer || isChairperson;
  bool get canVerifyAcademicProfiles {
    if (isAcademicRole) return false;
    // Strict authority: Prototype Manager / OUMGC Manager or designated verification officers
    if (id == 'manager' || roleTitle.contains('OUMGC Manager')) return true;
    if (roleTitle.toLowerCase().contains('verification officer')) return true;
    return false;
  }
}
