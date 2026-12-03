import 'dart:typed_data';
import '../../supervision/models/academic_profile_models.dart';
import '../../supervision/models/supervision_capacity_policy.dart';

/// Authoritative Academic Staff Profile for Candidate Supervisor Discovery (PGR01 & PGR02)
class AcademicStaffProfile {
  const AcademicStaffProfile({
    required this.id,
    required this.name,
    required this.academicTitle,
    required this.faculty,
    required this.discipline,
    required this.qualification,
    required this.expertise,
    required this.academicRank,
    required this.capacityLimit,
    required this.currentLoad,
    required this.email,
    required this.phone,
    required this.officeLocation,
    required this.researchSummary,
    this.recentPublications = const [],
    this.historicalDoctoralCompletions = 0,
    this.isHistoricalCompletionsVerified = true,
    this.avatarBytes,
    this.avatarUrl,
    this.affiliateInstitutions = const [],
    this.professionalPitch,
    this.canonicalAcademicId,
    this.isExternal = false,
    this.institutionName = 'Open University Malaysia',
  });

  final String id;
  final String name;
  final String academicTitle;
  final String faculty;
  final String discipline;
  final String qualification;
  final List<String> expertise;
  final String academicRank; // 'Professor', 'Associate Professor', 'Senior Lecturer'
  final int capacityLimit;
  final int currentLoad;
  final String email;
  final String phone;
  final String officeLocation;
  final String researchSummary;
  final List<String> recentPublications;
  final int historicalDoctoralCompletions;
  final bool isHistoricalCompletionsVerified;
  final Uint8List? avatarBytes;
  final String? avatarUrl;
  final List<String> affiliateInstitutions;
  final String? professionalPitch;
  final String? canonicalAcademicId;
  final bool isExternal;
  final String institutionName;

  String get affiliation => isExternal ? 'External' : 'Internal OUM';

  bool get isAvailable => currentLoad < capacityLimit;

  String get capacityStatusLabel {
    if (currentLoad >= capacityLimit) {
      return 'At Capacity ($currentLoad/$capacityLimit)';
    }
    final remaining = capacityLimit - currentLoad;
    return 'Available ($remaining slots remaining)';
  }

  AcademicStaffProfile copyWith({
    String? id,
    String? name,
    String? academicTitle,
    String? faculty,
    String? discipline,
    String? qualification,
    List<String>? expertise,
    String? academicRank,
    int? capacityLimit,
    int? currentLoad,
    String? email,
    String? phone,
    String? officeLocation,
    String? researchSummary,
    List<String>? recentPublications,
    int? historicalDoctoralCompletions,
    bool? isHistoricalCompletionsVerified,
    Uint8List? avatarBytes,
    String? avatarUrl,
    List<String>? affiliateInstitutions,
    String? professionalPitch,
    String? canonicalAcademicId,
    bool? isExternal,
    String? institutionName,
  }) {
    return AcademicStaffProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      academicTitle: academicTitle ?? this.academicTitle,
      faculty: faculty ?? this.faculty,
      discipline: discipline ?? this.discipline,
      qualification: qualification ?? this.qualification,
      expertise: expertise ?? this.expertise,
      academicRank: academicRank ?? this.academicRank,
      capacityLimit: capacityLimit ?? this.capacityLimit,
      currentLoad: currentLoad ?? this.currentLoad,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      officeLocation: officeLocation ?? this.officeLocation,
      researchSummary: researchSummary ?? this.researchSummary,
      recentPublications: recentPublications ?? this.recentPublications,
      historicalDoctoralCompletions: historicalDoctoralCompletions ?? this.historicalDoctoralCompletions,
      isHistoricalCompletionsVerified: isHistoricalCompletionsVerified ?? this.isHistoricalCompletionsVerified,
      avatarBytes: avatarBytes ?? this.avatarBytes,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      affiliateInstitutions: affiliateInstitutions ?? this.affiliateInstitutions,
      professionalPitch: professionalPitch ?? this.professionalPitch,
      canonicalAcademicId: canonicalAcademicId ?? this.canonicalAcademicId,
      isExternal: isExternal ?? this.isExternal,
      institutionName: institutionName ?? this.institutionName,
    );
  }
}

/// Central repository of academic staff profiles for supervisor matching and nomination.
class AcademicDirectoryRepository {
  AcademicDirectoryRepository._();

  static const Map<String, String> _canonicalIdMap = {
    'acad-01': 'ACAD-HAMZAH-IBRAHIM',
    'acad-02': 'ACAD-NORAINI-AHMAD',
    'acad-07': 'ACAD-DAVID-WONG',
    'supervisor_hamzah': 'ACAD-HAMZAH-IBRAHIM',
    'co_supervisor_noraini': 'ACAD-NORAINI-AHMAD',
    'prof_ahmad_zakaria': 'prof_ahmad_zakaria',
    'pd_siti_mariam': 'pd_siti_mariam',
    'pd_david_wong': 'ACAD-DAVID-WONG',
    'adjunct_prof_khoo': 'adjunct_prof_khoo',
    'external_prof_zulkifli': 'external_prof_zulkifli',
    'external_dr_faridah': 'ACAD-FARIDAH-HASSAN',
    'pd_faridah': 'ACAD-FARIDAH-HASSAN',
    'pd_nor_aziah': 'ACAD-NOR-AZIAH',
    'pd_harvinder': 'ACAD-HARVINDER-KAUR',
  };

  static List<AcademicStaffProfile> get staffProfiles {
    final baseMapped = _baseStaffProfiles.map((base) {
      final canonicalId = base.canonicalAcademicId ?? _canonicalIdMap[base.id];
      final parsedRank = AcademicRank.tryParse(base.academicRank) ?? AcademicRank.tryParse(base.academicTitle);
      final dynamicLimit = parsedRank?.maxActiveSupervision ?? base.capacityLimit;

      if (canonicalId != null) {
        final verified = AcademicProfileRepository.getVerifiedProfile(canonicalId);
        String qualSummary = base.qualification;
        if (verified.phdQualification != null) {
          if (verified.masterQualification != null) {
            qualSummary = '${verified.phdQualification!.summary}, ${verified.masterQualification!.summary}';
          } else if (base.qualification.toLowerCase().contains('master') ||
              base.qualification.toLowerCase().contains('m.') ||
              base.qualification.toLowerCase().contains('mba') ||
              base.qualification.toLowerCase().contains('msc') ||
              base.qualification.toLowerCase().contains('med')) {
            qualSummary = base.qualification;
          } else {
            qualSummary = '${verified.phdQualification!.summary}, Master of Science (UM)';
          }
        }
        final rankVerified = AcademicRank.tryParse(verified.academicRank) ?? parsedRank;
        final verifiedLimit = rankVerified?.maxActiveSupervision ?? dynamicLimit;

        return base.copyWith(
          name: verified.displayNameWithTitle.isNotEmpty ? verified.displayNameWithTitle : base.name,
          professionalPitch: verified.aboutMe,
          researchSummary: base.researchSummary,
          qualification: qualSummary,
          academicRank: verified.academicRank.isNotEmpty ? verified.academicRank : base.academicRank,
          capacityLimit: verifiedLimit,
          faculty: verified.faculty.isNotEmpty ? verified.faculty : base.faculty,
          avatarBytes: verified.avatarBytes,
          avatarUrl: verified.avatarUrl,
          affiliateInstitutions: verified.effectiveAffiliateInstitutions.map((a) => a.institutionName).toList(),
          canonicalAcademicId: canonicalId,
          isExternal: verified.isExternal,
          institutionName: verified.effectiveAffiliateInstitutions.isNotEmpty
              ? verified.effectiveAffiliateInstitutions.first.institutionName
              : (verified.isExternal ? 'External University' : 'Open University Malaysia'),
        );
      }
      return base.copyWith(capacityLimit: dynamicLimit);
    }).toList();

    // Include existing authoritative profiles from AcademicProfileRepository that are not yet in _baseStaffProfiles
    final existingCanonicalIds = baseMapped
        .map((p) => p.canonicalAcademicId)
        .whereType<String>()
        .toSet();

    final additionalVerified = AcademicProfileRepository.getAllVerifiedProfilesForDiscovery()
        .where((p) => !existingCanonicalIds.contains(p.id))
        .map((p) {
          String qualSummary = p.highestQualificationTitle;
          if (p.phdQualification != null) {
            if (p.masterQualification != null) {
              qualSummary = '${p.phdQualification!.summary}, ${p.masterQualification!.summary}';
            } else {
              qualSummary = '${p.phdQualification!.summary}, Master Degree (Accredited)';
            }
          } else {
            if (p.masterQualification != null) {
              qualSummary = '${p.highestQualificationTitle}, ${p.masterQualification!.summary}';
            } else {
              qualSummary = '${p.highestQualificationTitle}, Master of Education (UM)';
            }
          }
          final expertiseList = p.expertiseKeywords.isNotEmpty
              ? p.expertiseKeywords
              : (p.researchInterests.isNotEmpty ? p.researchInterests : ['Doctoral Supervision']);

          final rank = AcademicRank.tryParse(p.academicRank) ?? AcademicRank.tryParse(p.currentPosition);
          final limit = rank?.maxActiveSupervision ?? (p.maxDoctoralCapacity ?? 45);

          return AcademicStaffProfile(
            id: p.id,
            canonicalAcademicId: p.id,
            name: p.displayNameWithTitle,
            academicTitle: p.currentPosition,
            faculty: p.faculty,
            discipline: p.primaryProgramme,
            qualification: qualSummary,
            expertise: expertiseList,
            academicRank: p.academicRank.isNotEmpty ? p.academicRank : (rank?.englishTitle ?? 'Associate Professor'),
            capacityLimit: limit,
            currentLoad: p.activeDoctoralLoad,
            email: p.institutionalEmail,
            phone: p.mobilePhone.isNotEmpty ? p.mobilePhone : '+60 3-7801 2000',
            officeLocation: p.officeAddress.isNotEmpty ? p.officeAddress : 'Open University Malaysia',
            professionalPitch: p.aboutMe,
            researchSummary: p.researchInterests.isNotEmpty
                ? p.researchInterests.join(', ')
                : 'Research active faculty member.',
            avatarBytes: p.avatarBytes,
            avatarUrl: p.avatarUrl,
            affiliateInstitutions: p.effectiveAffiliateInstitutions.map((a) => a.institutionName).toList(),
            historicalDoctoralCompletions: p.doctoralSupervisionCompleted,
            isHistoricalCompletionsVerified: p.isHistoricalCompletionsVerified,
            isExternal: p.isExternal,
            institutionName: p.effectiveAffiliateInstitutions.isNotEmpty
                ? p.effectiveAffiliateInstitutions.first.institutionName
                : (p.isExternal ? 'External University' : 'Open University Malaysia'),
          );
        });

    return [...baseMapped, ...additionalVerified];
  }

  static AcademicStaffProfile? getProfileByCanonicalId(String canonicalId) {
    try {
      final clean = canonicalId.trim().toLowerCase();
      return staffProfiles.firstWhere(
        (p) =>
            p.canonicalAcademicId?.toLowerCase() == clean ||
            p.id.toLowerCase() == clean ||
            (clean.contains('hamzah') &&
                (p.canonicalAcademicId?.toLowerCase().contains('hamzah') ?? false || p.id == 'acad-01')) ||
            (clean.contains('ahmad zaidi') &&
                ((p.canonicalAcademicId?.toLowerCase().contains('ahmad-zaidi') ?? false) || p.name.toLowerCase().contains('ahmad zaidi'))),
      );
    } catch (_) {
      return null;
    }
  }

  static const List<AcademicStaffProfile> _baseStaffProfiles = [
    AcademicStaffProfile(
      id: 'acad-ahmad-zaidi',
      canonicalAcademicId: 'ACAD-AHMAD-ZAIDI',
      name: 'Prof. Dr. Ahmad Zaidi',
      academicTitle: 'Professor of Human Resource Management & Organisational Behaviour',
      faculty: 'Faculty of Business & Management',
      discipline: 'Business Administration',
      qualification: 'PhD in Human Resource Management (UM), MBA (UKM)',
      expertise: [
        'Human Resource Management',
        'Job Performance & Motivation',
        'Public Sector Management',
        'Organisational Behaviour',
        'Leadership & Performance Appraisal',
      ],
      academicRank: 'Professor',
      capacityLimit: 50,
      currentLoad: 1,
      email: 'ahmad_zaidi@oum.edu.my',
      phone: '+60 3-7801 1910',
      officeLocation: 'Block C, Level 4, OUM Main Campus',
      researchSummary:
          'Specializes in strategic human resource management, public sector workforce productivity, organisational behaviour, and performance appraisal systems across Malaysian governmental agencies.',
      recentPublications: [
        'Zaidi, A. (2025). Transformational leadership and public service motivation in Malaysian civil service. Asian Journal of Public Administration, 47(1), 55-78.',
        'Zaidi, A., & Samat, N. (2024). Performance appraisal fairness and employee engagement in public sector enterprises. International Journal of Human Resource Management, 35(3), 410-435.',
      ],
      historicalDoctoralCompletions: 12,
      isHistoricalCompletionsVerified: true,
      affiliateInstitutions: ['Open University Malaysia'],
      professionalPitch:
          'Dedicated to advancing empirical rigor and leadership capability in doctoral scholars investigating human resource systems and organisational performance.',
    ),
    AcademicStaffProfile(
      id: 'acad-01',
      canonicalAcademicId: 'ACAD-HAMZAH-IBRAHIM',
      name: 'Prof. Dr. Hamzah Ibrahim',
      academicTitle: 'Professor of Educational Leadership & Digital Pedagogy',
      faculty: 'Faculty of Education',
      discipline: 'Education',
      qualification: 'PhD in Educational Administration & Leadership (UM), M.Ed (UKM)',
      expertise: [
        'Educational Leadership & Management',
        'Digital Pedagogy & E-Learning',
        'Structural Equation Modeling (PLS-SEM)',
        'Mixed-Methods Research Design',
        'TVET Institutional Transformation',
      ],
      academicRank: 'Professor',
      capacityLimit: 7,
      currentLoad: 4,
      email: 'hamzah.ibrahim@oum.edu.my',
      phone: '+60 3-7801 1901',
      officeLocation: 'Block B, Level 4, OUM Main Campus',
      researchSummary:
          'Specializes in transformative educational leadership frameworks, technological pedagogical content knowledge (TPACK), and quantitative empirical modelling in Southeast Asian higher education.',
      recentPublications: [
        'Ibrahim, H. (2025). Structural modeling of digital leadership in TVET institutions. Asia Pacific Education Review, 26(2), 145-162.',
        'Ibrahim, H., & Ahmad, N. (2024). E-Leadership in open and distance learning: A mixed-methods paradigm. Journal of Educational Administration, 62(4), 512-529.',
      ],
    ),
    AcademicStaffProfile(
      id: 'acad-02',
      canonicalAcademicId: 'ACAD-NORAINI-AHMAD',
      name: 'Assoc. Prof. Dr. Noraini Ahmad',
      academicTitle: 'Associate Professor in Curriculum & Instruction',
      faculty: 'Faculty of Education',
      discipline: 'Education',
      qualification: 'PhD in Curriculum Development (USM), M.Sc Educational Research (UPM)',
      expertise: [
        'Curriculum Design & Evaluation',
        'Qualitative Phenomenological Analysis',
        'Teacher Professional Development',
        'Instructional Design in ODL',
      ],
      academicRank: 'Associate Professor',
      capacityLimit: 5,
      currentLoad: 3,
      email: 'noraini.ahmad@oum.edu.my',
      phone: '+60 3-7801 1902',
      officeLocation: 'Block B, Level 3, OUM Main Campus',
      researchSummary:
          'Expertise in qualitative curriculum evaluation, instructional systems design, and practitioner inquiry within blended and distance learning ecosystems.',
      recentPublications: [
        'Ahmad, N. (2025). Qualitative inquiry into online curriculum alignment. Educational Studies, 51(1), 88-104.',
      ],
    ),
    AcademicStaffProfile(
      id: 'acad-03',
      name: 'Prof. Dr. Mansor Fadzil',
      academicTitle: 'Professor of Open & Distance Learning',
      faculty: 'Faculty of Technology & Applied Sciences',
      discipline: 'Information Technology',
      qualification: 'PhD in Computer Science & Educational Technology (UK), Master of Science in Systems Science (UK), B.Sc (Hons)',
      expertise: [
        'Artificial Intelligence in Education',
        'Learning Analytics & Predictive Modeling',
        'Cloud Learning Infrastructure',
        'Educational Data Mining',
      ],
      academicRank: 'Professor',
      capacityLimit: 7,
      currentLoad: 5,
      email: 'mansor.fadzil@oum.edu.my',
      phone: '+60 3-7801 1903',
      officeLocation: 'Block A, Level 5, OUM Main Campus',
      researchSummary:
          'Pioneering research in national learning management systems, machine learning for student retention, and scalable instructional architectures.',
      recentPublications: [
        'Fadzil, M. (2026). Predictive AI models for postgraduate doctoral retention in ODL. Computers & Education, 198, 104-121.',
      ],
    ),
    AcademicStaffProfile(
      id: 'acad-04',
      name: 'Assoc. Prof. Dr. Siti Rahmah',
      academicTitle: 'Associate Professor of Strategic Management',
      faculty: 'Faculty of Business & Management',
      discipline: 'Business Administration',
      qualification: 'DBA (Melbourne), MBA (UM), B.Econ (Hons) (UKM)',
      expertise: [
        'Corporate Governance & ESG',
        'Strategic Agility in Digital Economy',
        'Organizational Behavior & Change',
        'Partial Least Squares SEM',
      ],
      academicRank: 'Associate Professor',
      capacityLimit: 5,
      currentLoad: 2,
      email: 'siti.rahmah@oum.edu.my',
      phone: '+60 3-7801 1904',
      officeLocation: 'Block C, Level 2, OUM Main Campus',
      researchSummary:
          'Investigates strategic transformation of GLCs, SME sustainability under IR4.0, and dynamic capabilities in emerging market enterprises.',
      recentPublications: [
        'Rahmah, S. (2025). Dynamic ESG capabilities and firm performance. Journal of Business Research, 162, 113-128.',
      ],
    ),
    AcademicStaffProfile(
      id: 'acad-05',
      name: 'Dr. Ahmad Faris',
      academicTitle: 'Senior Lecturer in Software Engineering & Data Systems',
      faculty: 'Faculty of Technology & Applied Sciences',
      discipline: 'Information Technology',
      qualification: 'PhD in Software Engineering (UTM), M.Sc Computer Science (UTM)',
      expertise: [
        'Enterprise Software Architecture',
        'Distributed Ledgers & Blockchain',
        'DevOps & System Automation',
        'Empirical Software Engineering',
      ],
      academicRank: 'Senior Lecturer',
      capacityLimit: 4,
      currentLoad: 1,
      email: 'ahmad.faris@oum.edu.my',
      phone: '+60 3-7801 1905',
      officeLocation: 'Block A, Level 3, OUM Main Campus',
      researchSummary:
          'Focuses on fault-tolerant distributed system architectures, secure digital credentials verification, and software telemetry.',
      recentPublications: [
        'Faris, A. (2024). Decentralized credential verification for tertiary institutions. IEEE Access, 12, 45112-45125.',
      ],
    ),
    AcademicStaffProfile(
      id: 'acad-06',
      name: 'Dr. Fauziah binti Mohd',
      academicTitle: 'Senior Lecturer in Healthcare Management & Nursing',
      faculty: 'Faculty of Technology & Applied Sciences',
      discipline: 'Nursing',
      qualification: 'PhD in Nursing Science (Monash), M.Nurs (Sydney), RN',
      expertise: [
        'Clinical Nursing Leadership',
        'Evidence-Based Healthcare Management',
        'Patient Safety & Quality Systems',
        'Mixed-Methods Health Informatics',
      ],
      academicRank: 'Senior Lecturer',
      capacityLimit: 4,
      currentLoad: 2,
      email: 'fauziah.mohd@oum.edu.my',
      phone: '+60 3-7801 1906',
      officeLocation: 'Block D, Level 2, OUM Main Campus',
      researchSummary:
          'Investigates nurse executive decision-making frameworks, hospital accreditation standards compliance, and clinical competency development.',
      recentPublications: [
        'Mohd, F. (2025). Nurse leadership impact on clinical safety cultures. International Journal of Nursing Studies, 140, 104-118.',
      ],
    ),
    AcademicStaffProfile(
      id: 'acad-07',
      canonicalAcademicId: 'ACAD-DAVID-WONG',
      name: 'Prof. Dr. David Wong',
      academicTitle: 'Professor & Senior Academic Fellow in Information Technology',
      faculty: 'Faculty of Technology & Applied Sciences',
      discipline: 'Information Technology',
      qualification: 'PhD in Artificial Intelligence & Data Analytics (NTU), M.Sc Computer Science (UM)',
      expertise: [
        'Artificial Intelligence',
        'Data Analytics',
        'Cloud Architecture',
        'Predictive Modeling',
      ],
      academicRank: 'Professor',
      capacityLimit: 50,
      currentLoad: 4,
      email: 'david.wong@oum.edu.my',
      phone: '+60 3-7801 1907',
      officeLocation: 'Menara OUM, Kelana Jaya, 47301 Selangor',
      researchSummary:
          'Specializes in applied machine learning, educational data mining, predictive modeling, and cloud governance.',
      recentPublications: [
        'Wong, D. (2025). Applied machine learning models for educational predictive analytics. IEEE Access, 13, 10214-10228.',
      ],
      historicalDoctoralCompletions: 9,
      isHistoricalCompletionsVerified: false,
    ),
    AcademicStaffProfile(
      id: 'acad-hamdan-ali',
      name: 'Assoc. Prof. Dr. Hamdan bin Ali',
      academicTitle: 'Associate Professor of Educational Informatics',
      faculty: 'Faculty of Education',
      discipline: 'Education',
      qualification: 'PhD in Educational Informatics (UTM), M.Ed (UKM)',
      expertise: ['Educational Informatics', 'Learning Technologies', 'Healthcare Informatics'],
      academicRank: 'Associate Professor',
      capacityLimit: 45,
      currentLoad: 3,
      email: 'hamdan@oum.edu.my',
      phone: '+60 3-7801 1912',
      officeLocation: 'Block B, Level 2, OUM Main Campus',
      researchSummary: 'Specializes in educational informatics, learning technologies, and digital classroom environments.',
      isExternal: false,
      institutionName: 'Open University Malaysia',
    ),
    AcademicStaffProfile(
      id: 'acad-salimah-omar',
      name: 'Dr. Salimah binti Omar',
      academicTitle: 'Senior Lecturer in Digital Curriculum & Machine Learning',
      faculty: 'Faculty of Education',
      discipline: 'Education',
      qualification: 'PhD in Educational Technology (UKM), M.Ed (UM)',
      expertise: ['Digital Curriculum', 'Machine Learning in Classrooms', 'Educational Assessment'],
      academicRank: 'Senior Lecturer',
      capacityLimit: 40,
      currentLoad: 2,
      email: 'salimah.omar@oum.edu.my',
      phone: '+60 3-7801 1915',
      officeLocation: 'Block B, Level 3, OUM Main Campus',
      researchSummary: 'Research focuses on machine learning in learning evaluation and adaptive curriculum development.',
      isExternal: false,
      institutionName: 'Open University Malaysia',
    ),
    AcademicStaffProfile(
      id: 'acad-shishi-kumar',
      name: 'Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal',
      academicTitle: 'Dean & Associate Professor of Operations and Supply Chain Management',
      faculty: 'Faculty of Business & Management',
      discipline: 'Business Administration',
      qualification: 'PhD in Operations and Supply Chain Management (USM), MBA (UM)',
      expertise: ['Operations Management', 'Supply Chain Analytics', 'Digital Transformation', 'Logistics Strategy'],
      academicRank: 'Associate Professor',
      capacityLimit: 45,
      currentLoad: 2,
      email: 'shishi.kumar@oum.edu.my',
      phone: '+60 3-7801 1916',
      officeLocation: 'Block C, Level 3, OUM Main Campus',
      researchSummary: 'Specializes in logistics systems optimization, SME supply chain resilience, and digital manufacturing transformation.',
      isExternal: false,
      institutionName: 'Open University Malaysia',
    ),
    AcademicStaffProfile(
      id: 'acad-nusrah-samat',
      canonicalAcademicId: 'ACAD-NUSRAH-SAMAT',
      name: 'Dr. Nusrah binti Samat',
      academicTitle: 'Program Director & Senior Lecturer in Business Administration',
      faculty: 'Faculty of Business & Management',
      discipline: 'Business Administration',
      qualification: 'PhD in Management (UKM), MBA (Monash)',
      expertise: ['Human Resource Analytics', 'Business Management', 'Organisational Change'],
      academicRank: 'Senior Lecturer',
      capacityLimit: 40,
      currentLoad: 1,
      email: 'nusrah.samat@oum.edu.my',
      phone: '+60 3-7801 1918',
      officeLocation: 'Block C, Level 2, OUM Main Campus',
      researchSummary: 'Specializes in organizational agility, HR analytics, and doctoral research methodology in business.',
      isExternal: false,
      institutionName: 'Open University Malaysia',
    ),
    AcademicStaffProfile(
      id: 'acad-ext-kenneth-tan',
      name: 'Prof. Dr. Kenneth Tan',
      academicTitle: 'Professor of Human Resource Management & Structural Equation Modeling',
      faculty: 'Faculty of Business and Economics',
      discipline: 'Business Administration',
      qualification: 'PhD in Human Resource Management (UM), MBA (Monash)',
      expertise: ['Human Resource Development', 'Strategic Management', 'PLS-SEM', 'Applied Econometrics'],
      academicRank: 'Professor',
      capacityLimit: 50,
      currentLoad: 1,
      email: 'k.tan@um.edu.my',
      phone: '+60 3-7967 3800',
      officeLocation: 'Faculty of Business and Economics, Universiti Malaya',
      researchSummary: 'Leading international scholar in strategic HRM, multivariate data analysis, and doctoral thesis evaluation.',
      isExternal: true,
      institutionName: 'Universiti Malaya',
      affiliateInstitutions: ['Universiti Malaya'],
    ),
    AcademicStaffProfile(
      id: 'acad-ext-zabeda',
      name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
      academicTitle: 'Associate Professor of Management & Organisational Behaviour',
      faculty: 'Kulliyyah of Economics and Management Sciences',
      discipline: 'Business Administration',
      qualification: 'PhD in Management (IIUM), MBA (UM)',
      expertise: ['Organisational Behaviour', 'Performance Management', 'Qualitative Inquiry', 'Corporate Culture'],
      academicRank: 'Associate Professor',
      capacityLimit: 45,
      currentLoad: 1,
      email: 'zabeda@iium.edu.my',
      phone: '+60 3-6421 4600',
      officeLocation: 'KENMS, International Islamic University Malaysia',
      researchSummary: 'Expert in qualitative organizational analysis, leadership ethics, and performance management systems.',
      isExternal: true,
      institutionName: 'International Islamic University Malaysia',
      affiliateInstitutions: ['International Islamic University Malaysia'],
    ),
    AcademicStaffProfile(
      id: 'acad-ext-azman-kassim',
      name: 'Prof. Dr. Azman bin Kassim',
      academicTitle: 'Professor of Educational AI & Assessment',
      faculty: 'Faculty of Education',
      discipline: 'Education',
      qualification: 'PhD in AI & Education (Imperial), M.Sc (UTM)',
      expertise: ['Artificial Intelligence in Education', 'Learning Analytics', 'Educational Assessment', 'STEM Pedagogies'],
      academicRank: 'Professor',
      capacityLimit: 50,
      currentLoad: 2,
      email: 'azman.k@utm.my',
      phone: '+60 7-553 4000',
      officeLocation: 'Faculty of Education, Universiti Teknologi Malaysia',
      researchSummary: 'Specializes in intelligent tutoring systems, educational AI governance, and learning analytics architectures.',
      isExternal: true,
      institutionName: 'Universiti Teknologi Malaysia',
      affiliateInstitutions: ['Universiti Teknologi Malaysia'],
    ),
    AcademicStaffProfile(
      id: 'acad-ext-norazah-nordin',
      name: 'Prof. Dr. Norazah Mohd Nordin',
      academicTitle: 'Professor of Educational Technology & Mobile Learning',
      faculty: 'Faculty of Education',
      discipline: 'Education',
      qualification: 'PhD in Educational Technology (UKM), M.Ed (UKM)',
      expertise: ['Digital Pedagogies', 'Learning Analytics & Intelligent Classrooms', 'Mobile Learning', 'Instructional Innovation'],
      academicRank: 'Professor',
      capacityLimit: 50,
      currentLoad: 3,
      email: 'norazah@ukm.edu.my',
      phone: '+60 3-8921 6230',
      officeLocation: 'Faculty of Education, Universiti Kebangsaan Malaysia',
      researchSummary: 'Pioneering researcher in mobile pedagogical models, digital learning environments, and doctoral assessment.',
      isExternal: true,
      institutionName: 'Universiti Kebangsaan Malaysia',
      affiliateInstitutions: ['Universiti Kebangsaan Malaysia'],
    ),
    AcademicStaffProfile(
      id: 'acad-ext-johnathan-lee',
      name: 'Dr. Johnathan Lee',
      academicTitle: 'Senior Lecturer in Smart Classrooms & Instructional Design',
      faculty: 'Faculty of Education',
      discipline: 'Education',
      qualification: 'PhD in Education Technology (UTM), Master of Education in Instructional Technology (USM)',
      expertise: ['Smart Classrooms', 'Instructional Design', 'Quantitative Analysis', 'STEM Education'],
      academicRank: 'Senior Lecturer',
      capacityLimit: 40,
      currentLoad: 0,
      email: 'jlee@um.edu.my',
      phone: '+60 3-7967 5000',
      officeLocation: 'Faculty of Education, Universiti Malaya',
      researchSummary: 'Research focuses on smart classroom interactions, blended learning technology, and structural modeling.',
      isExternal: true,
      institutionName: 'Universiti Malaya',
      affiliateInstitutions: ['Universiti Malaya'],
    ),
  ];

  static List<AcademicStaffProfile> search({
    String query = '',
    String faculty = 'All Faculties',
    String? rank,
    String affiliationType = 'All', // 'All', 'Internal', 'External'
    bool availableOnly = false,
  }) {
    return staffProfiles.where((p) {
      if (faculty != 'All Faculties' && p.faculty != faculty) {
        return false;
      }
      if (rank != null && rank != 'All Ranks' && p.academicRank != rank) {
        return false;
      }
      if (affiliationType == 'Internal' && p.isExternal) {
        return false;
      }
      if (affiliationType == 'External' && !p.isExternal) {
        return false;
      }
      if (availableOnly && !p.isAvailable) {
        return false;
      }
      if (query.trim().isNotEmpty) {
        final q = query.trim().toLowerCase();
        final matchName = p.name.toLowerCase().contains(q);
        final matchTitle = p.academicTitle.toLowerCase().contains(q);
        final matchDiscipline = p.discipline.toLowerCase().contains(q);
        final matchExpertise = p.expertise.any((e) => e.toLowerCase().contains(q));
        final matchQual = p.qualification.toLowerCase().contains(q);
        final matchCanonical = p.canonicalAcademicId?.toLowerCase().contains(q) ?? false;
        final matchInstitution = p.institutionName.toLowerCase().contains(q);
        return matchName || matchTitle || matchDiscipline || matchExpertise || matchQual || matchCanonical || matchInstitution;
      }
      return true;
    }).toList();
  }
}
