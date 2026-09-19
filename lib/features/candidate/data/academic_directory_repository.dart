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

  bool get isAvailable => currentLoad < capacityLimit;

  String get capacityStatusLabel {
    if (currentLoad >= capacityLimit) {
      return 'At Capacity ($currentLoad/$capacityLimit)';
    }
    final remaining = capacityLimit - currentLoad;
    return 'Available ($remaining slots remaining)';
  }
}

/// Central repository of academic staff profiles for supervisor matching and nomination.
class AcademicDirectoryRepository {
  AcademicDirectoryRepository._();

  static const List<AcademicStaffProfile> staffProfiles = [
    AcademicStaffProfile(
      id: 'acad-01',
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
      qualification: 'PhD in Computer Science & Educational Technology (UK), B.Sc (Hons)',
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
      faculty: 'Faculty of Health Sciences',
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
  ];

  static List<AcademicStaffProfile> search({
    String query = '',
    String faculty = 'All Faculties',
    String? rank,
    bool availableOnly = false,
  }) {
    return staffProfiles.where((p) {
      if (faculty != 'All Faculties' && p.faculty != faculty) {
        return false;
      }
      if (rank != null && rank != 'All Ranks' && p.academicRank != rank) {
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
        return matchName || matchTitle || matchDiscipline || matchExpertise || matchQual;
      }
      return true;
    }).toList();
  }
}
