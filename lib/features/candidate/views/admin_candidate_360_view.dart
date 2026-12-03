import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:orbit_platform/canonical/services/supervision_handoff_execution_service.dart';
import 'package:orbit_platform/config/institution_config.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/file_service/orbit_file_preview_modal.dart';
import '../../../../shared/services/file_service/orbit_platform_file.dart';
import '../../../../shared/services/exporter/paper_exporter.dart';
import '../../../../shared/services/exporter/master_database_exporter.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../applications/view_models/applications_view_model.dart';
import '../models/candidate_models.dart' show ResearchWritingProgress;

/// Modal dialog launcher for Staff / Admin Candidate 360 Monitoring View.
class AdminCandidate360Modal {
  static bool _isShowing = false;

  static Future<void> show(
    BuildContext context, {
    required String candidateId,
    String candidateName = 'Ahmad Razak Bin Ismail',
    String programme = 'Doctor of Philosophy (Education)',
    String faculty = 'Faculty of Education',
    String intake = 'May 2023 (Semester 3)',
    String currentStage = 'Proposal Stage',
    String researchTitle =
        'Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms',
    ApplicationsViewModel? viewModel,
  }) async {
    if (_isShowing) return;
    _isShowing = true;
    try {
      await showDialog(
        context: context,
        barrierDismissible: true,
        builder: (context) => AdminCandidate360View(
          candidateId: candidateId,
          candidateName: candidateName,
          programme: programme,
          faculty: faculty,
          intake: intake,
          currentStage: currentStage,
          researchTitle: researchTitle,
          viewModel: viewModel,
          isModal: true,
        ),
      );
    } finally {
      _isShowing = false;
    }
  }
}

/// Staff & Admin Candidate 360 Monitoring View.
///
/// Strictly separates Staff/Admin supervision monitoring from candidate self-service.
/// Displays authoritative 4-component progress weighting (30/30/30/10), appointed supervisory
/// committee, formal submission history (PGR01, PGR02, PGR03, PGR12-1), submitted
/// dossier documents with genuine preview inspection, and staff endorsement triggers.
class AdminCandidate360View extends StatefulWidget {
  const AdminCandidate360View({
    super.key,
    this.candidateId = 'CGS-2023-8819',
    this.candidateName = 'Ahmad Razak Bin Ismail',
    this.programme = 'Doctor of Philosophy (Education)',
    this.faculty = 'Faculty of Education',
    this.intake = 'May 2023 (Semester 3)',
    this.currentStage = 'Proposal Stage',
    this.researchTitle =
        'Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms',
    this.viewModel,
    this.isModal = false,
    this.onNavigateToRoute,
  });

  final String candidateId;
  final String candidateName;
  final String programme;
  final String faculty;
  final String intake;
  final String currentStage;
  final String researchTitle;
  final ApplicationsViewModel? viewModel;
  final bool isModal;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<AdminCandidate360View> createState() => _AdminCandidate360ViewState();
}

class _AdminCandidate360ViewState extends State<AdminCandidate360View> {
  String _tableSearchQuery = '';
  String _selectedFacultyFilter = 'All Faculties';
  String _selectedProgrammeFilter = 'All Programmes';
  String _selectedSupervisorFilter = 'All Supervisors';
  String _selectedPeriodFilter = 'All Periods';
  String _selectedStageFilter = 'All Stages';

  final List<Map<String, String>> _masterCandidates = [
    {
      'name': 'Sazrin bin Mohd',
      'id': 'CGS-2026-PROP',
      'ic': '820412105423',
      'intake': 'January 2026 (Sem 2)',
      'programme': 'Doctor of Business Administration (DBA)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'candidatePhone': '+6012-384 1092',
      'candidateEmail': 'sazrin@oum.edu.my',
      'supervisor': 'Prof. Dr. Ahmad Zaidi',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Business and Management (FBM)',
      'supervisorPhone': '+6013-228 1092',
      'supervisorEmail': 'ahmad_zaidi@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 5 / 50 Active (Available)',
      'coSupervisor': 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Business and Management (FBM)',
      'coSupervisorPhone': '+6019-332 4410',
      'coSupervisorEmail': 'zabeda@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 4 / 45 Active (Available)',
      'stage': 'Proposal Defence Verified (PGR12-1)',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
    },
    {
      'name': 'Ahmad Razak Bin Ismail',
      'id': 'CGS-2023-8819',
      'ic': '790507025485',
      'intake': 'May 2023 (Semester 3)',
      'programme': 'Doctor of Philosophy (Education) (PhD EDU)',
      'faculty': 'Faculty of Education (FoE)',
      'candidatePhone': '+6017-334 8819',
      'candidateEmail': 'ahmad.razak@oum.edu.my',
      'supervisor': 'Prof. Dr. Hamzah Ibrahim',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Education (FoE)',
      'supervisorPhone': '+6012-211 4981',
      'supervisorEmail': 'hamzah.ibrahim@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 4 / 50 Active (Available)',
      'coSupervisor': 'Assoc. Prof. Dr. Noraini Ahmad',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Education (FoE)',
      'coSupervisorPhone': '+6017-554 9021',
      'coSupervisorEmail': 'noraini.ahmad@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 3 / 45 Active (Available)',
      'stage': 'Proposal Stage',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms',
    },
    {
      'name': 'Tan Wei Ming',
      'id': 'CAND-8802',
      'ic': '800314525466',
      'intake': 'September 2023 (Sem 6)',
      'programme': 'Doctor of Education (EdD)',
      'faculty': 'Faculty of Education (FoE)',
      'candidatePhone': '+6016-880 2311',
      'candidateEmail': 'tanweiming@oum.edu.my',
      'supervisor': 'Assoc. Prof. Dr. Mahani binti Abdul Malik',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Education (FoE)',
      'supervisorPhone': '+6012-334 5566',
      'supervisorEmail': 'mahani_malik@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 4 / 45 Active (Available)',
      'coSupervisor': 'Assoc. Prof. Dr. Noraini Ahmad',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Education (FoE)',
      'coSupervisorPhone': '+6017-554 9021',
      'coSupervisorEmail': 'noraini.ahmad@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 8 / 45 Active (Available)',
      'stage': 'Viva Voce (PGR12-2)',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'Transformational Leadership and School Performance in Malaysian Secondary Institutions',
    },
    {
      'name': 'Syed Farhan bin Syed Ali',
      'id': 'CAND-8812',
      'ic': '870925235362',
      'intake': 'September 2024 (Sem 2)',
      'programme': 'Doctor of Philosophy (Science) (PhD SC)',
      'faculty': 'Faculty of Technology & Applied Sciences (FTAS)',
      'candidatePhone': '+6013-881 2901',
      'candidateEmail': 'syedfarhan@oum.edu.my',
      'supervisor': 'Assoc. Prof. Dr. Harun bin Ahmad',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Technology & Applied Sciences (FTAS)',
      'supervisorPhone': '+6019-332 7711',
      'supervisorEmail': 'harun_ahmad@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 7 / 45 Active (Available)',
      'coSupervisor': 'Dr. Wendy Lim',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Technology & Applied Sciences (FTAS)',
      'coSupervisorPhone': '+6012-445 9988',
      'coSupervisorEmail': 'wendy_lim@usm.my',
      'coSupervisorCapacity': 'External Co-Supervisor (2 Active)',
      'stage': 'Supervisor Nomination Staged',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'Federated Edge Learning Architectures for Privacy-Preserving Health IoT',
    },
    {
      'name': 'CHAN KONG LOONG @ CHAN MATHIVANAN',
      'id': 'CGS04687429',
      'ic': '760101087291',
      'intake': 'May 2025 (Sem 4)',
      'programme': 'Doctor of Business Administration (DBA)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'candidatePhone': '+6012-760 1010',
      'candidateEmail': 'chankongloong@oum.edu.my',
      'supervisor': 'Dr. Abdul Mutalib bin Mohamed Azim',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Business and Management (FBM)',
      'supervisorPhone': '+6019-214 7889',
      'supervisorEmail': 'abdul_mutalib@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 5 / 30 Active (Available)',
      'coSupervisor': 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Business and Management (FBM)',
      'coSupervisorPhone': '+6019-332 4410',
      'coSupervisorEmail': 'zabeda@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 6 / 45 Active (Available)',
      'stage': 'Viva Voce (PGR12-2)',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'Dynamic Capabilities and Business Model Innovation in Malaysian SMEs',
    },
    {
      'name': 'CHEW YEE KING',
      'id': 'CGS03471529',
      'ic': '630703015927',
      'intake': 'January 2024 (Sem 5)',
      'programme': 'Doctor of Business Administration (DBA)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'candidatePhone': '+6013-630 7030',
      'candidateEmail': 'chewyeeking@oum.edu.my',
      'supervisor': 'Dr. Chiam Chooi Chea',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Business and Management (FBM)',
      'supervisorPhone': '+6012-345 6789',
      'supervisorEmail': 'chiam_cc@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 2 / 30 Active (Available)',
      'coSupervisor': 'Assoc. Prof. Dr. Harun bin Ahmad',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Technology & Applied Sciences (FTAS)',
      'coSupervisorPhone': '+6019-332 7711',
      'coSupervisorEmail': 'harun_ahmad@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 7 / 45 Active (Available)',
      'stage': 'Research & Fieldwork',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'Financial Prudence and Risk Management in Supply Chain Networks',
    },
    {
      'name': 'David Tan Wei Lun',
      'id': 'CGS-2021-3904',
      'ic': '810909105431',
      'intake': 'January 2021 (Sem 11)',
      'programme': 'Doctor of Business Administration (DBA)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'candidatePhone': '+6017-810 9091',
      'candidateEmail': 'davidtan@oum.edu.my',
      'supervisor': 'Prof. Dr. Ahmad Zaidi',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Business and Management (FBM)',
      'supervisorPhone': '+6013-228 1092',
      'supervisorEmail': 'ahmad_zaidi@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 5 / 50 Active (Available)',
      'coSupervisor': 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Business and Management (FBM)',
      'coSupervisorPhone': '+6019-332 4410',
      'coSupervisorEmail': 'zabeda@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 4 / 45 Active (Available)',
      'stage': 'Research & Fieldwork',
      'periodOfStudy': '5-6 years',
      'status': 'Active',
      'title': 'Strategic Agility and Organizational Resilience in ASEAN Manufacturing Firms',
    },
    {
      'name': 'Kavitha a/p Rajan',
      'id': 'CAND-8809',
      'ic': '880213355357',
      'intake': 'September 2024 (Sem 3)',
      'programme': 'Doctor of Philosophy (Business Administration) (PhD BA)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'candidatePhone': '+6012-880 9412',
      'candidateEmail': 'kavitha.rajan@oum.edu.my',
      'supervisor': 'Prof. Dr. Ahmad Zaidi',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Business and Management (FBM)',
      'supervisorPhone': '+6013-228 1092',
      'supervisorEmail': 'ahmad_zaidi@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 5 / 50 Active (Available)',
      'coSupervisor': 'Dr. Abdul Mutalib bin Mohamed Azim',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Business and Management (FBM)',
      'coSupervisorPhone': '+6019-214 7889',
      'coSupervisorEmail': 'abdul_mutalib@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 2 / 30 Active (Available)',
      'stage': 'Proposal Defence Preparation',
      'periodOfStudy': '< 4 years',
      'status': 'Overdue Log',
      'title': 'Corporate ESG Disclosure and Capital Allocation in Emerging Markets',
    },
    {
      'name': 'Siti Sarah binti Wan',
      'id': 'CAND-8823',
      'ic': '860914035612',
      'intake': 'January 2024 (Sem 5)',
      'programme': 'Doctor of Philosophy (Business Administration) (PhD BA)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'candidatePhone': '+6019-860 9140',
      'candidateEmail': 'sitisarah.wan@oum.edu.my',
      'supervisor': 'Prof. Dr. Ismail bin Zakaria',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Business and Management (FBM)',
      'supervisorPhone': '+6013-228 1092',
      'supervisorEmail': 'ismail.zakaria@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 4 / 50 Active (Available)',
      'coSupervisor': '',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Business and Management (FBM)',
      'coSupervisorPhone': '',
      'coSupervisorEmail': '',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 4 / 45 Active (Available)',
      'stage': 'Research & Fieldwork',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'Fintech Adoption in Micro-Enterprises Across ASEAN Markets',
    },
    {
      'name': 'Tan Siew Ling',
      'id': 'CAND-8813',
      'ic': '890815145892',
      'intake': 'September 2024 (Sem 2)',
      'programme': 'Doctor of Philosophy (Information Technology) (PhD IT)',
      'faculty': 'Faculty of Computing & Analytics (FCA)',
      'candidatePhone': '+6011-881 3321',
      'candidateEmail': 'siewling@oum.edu.my',
      'supervisor': 'Prof. Dr. David Wong',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Computing & Analytics (FCA)',
      'supervisorPhone': '+6012-998 3412',
      'supervisorEmail': 'dwong@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 4 / 50 Active (Available)',
      'coSupervisor': 'Dr. Salimah binti Omar',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Computing & Analytics (FCA)',
      'coSupervisorPhone': '+6012-771 9021',
      'coSupervisorEmail': 'salimah@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 2 / 40 Active (Available)',
      'stage': 'Proposal Defence Preparation',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'Quantum-Resilient Cryptographic Protocols for Distributed Edge Networks',
    },
    {
      'name': 'Mariam binti Abdul Rahman',
      'id': 'CGS-2024-5519',
      'ic': '830519105432',
      'intake': 'May 2024 (Sem 3)',
      'programme': 'Doctor of Nursing (DN)',
      'faculty': 'Faculty of Technology & Applied Sciences (FTAS)',
      'candidatePhone': '+6019-830 5191',
      'candidateEmail': 'mariam.rahman@oum.edu.my',
      'supervisor': 'Assoc. Prof. Dr. Harun bin Ahmad',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Technology & Applied Sciences (FTAS)',
      'supervisorPhone': '+6019-332 7711',
      'supervisorEmail': 'harun_ahmad@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 3 / 45 Active (Available)',
      'coSupervisor': 'Dr. Wendy Lim',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Technology & Applied Sciences (FTAS)',
      'coSupervisorPhone': '+6012-445 9988',
      'coSupervisorEmail': 'wendy_lim@usm.my',
      'coSupervisorCapacity': 'External Co-Supervisor',
      'stage': 'Proposal Defence Preparation',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'Evidence-Based Clinical Nursing Interventions in Geriatric Critical Care',
    },
    {
      'name': 'Siti Hajar binti Mansor',
      'id': 'CGS-2022-7712',
      'ic': '850614105214',
      'intake': 'September 2022 (Sem 7)',
      'programme': 'Doctor of Philosophy (Education) (PhD EDU)',
      'faculty': 'Faculty of Education (FoE)',
      'candidatePhone': '+6012-850 6141',
      'candidateEmail': 'sitihajar@oum.edu.my',
      'supervisor': 'Prof. Dr. Hamzah Ibrahim',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Education (FoE)',
      'supervisorPhone': '+6012-211 4981',
      'supervisorEmail': 'hamzah.ibrahim@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 4 / 50 Active (Available)',
      'coSupervisor': 'Assoc. Prof. Dr. Noraini Ahmad',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Education (FoE)',
      'coSupervisorPhone': '+6017-554 9021',
      'coSupervisorEmail': 'noraini.ahmad@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 3 / 45 Active (Available)',
      'stage': 'Pre-Viva Examination',
      'periodOfStudy': '5-6 years',
      'status': 'Active',
      'title': 'Pedagogical Efficacy of Blended Learning Models in Technical Colleges',
    },
    {
      'name': 'Harun bin Mat',
      'id': 'CAND-8822',
      'ic': '841210075622',
      'intake': 'January 2025 (Sem 3)',
      'programme': 'Doctor of Philosophy (Information Technology) (PhD IT)',
      'faculty': 'Faculty of Computing & Analytics (FCA)',
      'candidatePhone': '+6014-841 2100',
      'candidateEmail': 'harunmat@oum.edu.my',
      'supervisor': 'Prof. Dr. David Wong',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Computing & Analytics (FCA)',
      'supervisorPhone': '+6012-998 3412',
      'supervisorEmail': 'dwong@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 3 / 50 Active (Available)',
      'coSupervisor': 'Assoc. Prof. Dr. Harun bin Ahmad',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Computing & Analytics (FCA)',
      'coSupervisorPhone': '+6019-332 7711',
      'coSupervisorEmail': 'harun_ahmad@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 3 / 45 Active (Available)',
      'stage': 'Proposal Defence Preparation',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'Zero-Trust Cybersecurity Frameworks for Cloud-Native Enterprise Systems',
    },
    {
      'name': 'Chong Mei Ling',
      'id': 'CAND-8804',
      'ic': '911111016054',
      'intake': 'May 2024 (Sem 3)',
      'programme': 'Doctor of Philosophy (Science) (PhD SC)',
      'faculty': 'Faculty of Technology & Applied Sciences (FTAS)',
      'candidatePhone': '+6011-911 1110',
      'candidateEmail': 'chongmeiling@oum.edu.my',
      'supervisor': 'Prof. Dr. Hamzah Ibrahim',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Technology & Applied Sciences (FTAS)',
      'supervisorPhone': '+6012-211 4981',
      'supervisorEmail': 'hamzah.ibrahim@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 4 / 50 Active (Available)',
      'coSupervisor': 'Assoc. Prof. Dr. Noraini Ahmad',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Technology & Applied Sciences (FTAS)',
      'coSupervisorPhone': '+6017-554 9021',
      'coSupervisorEmail': 'noraini.ahmad@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 3 / 45 Active (Available)',
      'stage': 'Data Collection / Fieldwork',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'Bioactive Compound Extraction from Tropical Flora for Pharmaceutical Utility',
    },
    {
      'name': 'Norhaslinda binti Ramli',
      'id': 'CAND-8850',
      'ic': '771119016057',
      'intake': 'September 2023 (Sem 6)',
      'programme': 'Doctor of Philosophy (Arts) (PhD Arts)',
      'faculty': 'Faculty of Social Sciences and Humanities (FSSH)',
      'candidatePhone': '+6017-711 1901',
      'candidateEmail': 'norhaslinda@oum.edu.my',
      'supervisor': 'Assoc. Prof. Dr. Hamidah binti Mat',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Social Sciences and Humanities (FSSH)',
      'supervisorPhone': '+6019-554 1122',
      'supervisorEmail': 'hamidah_mat@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 2 / 40 Active (Available)',
      'coSupervisor': 'Dr. Kamaruddin Yusof',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Social Sciences and Humanities (FSSH)',
      'coSupervisorPhone': '+6012-772 3409',
      'coSupervisorEmail': 'kamaruddin_yusof@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 2 / 40 Active (Available)',
      'stage': 'Post-Viva Corrections',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'Preserving Intangible Cultural Heritage Through Community Digital Repositories',
    },
    {
      'name': 'Zainab binti Abu Bakar',
      'id': 'CAND-8815',
      'ic': '740608115249',
      'intake': 'January 2023 (Sem 7)',
      'programme': 'Doctor of Philosophy (Education) (PhD EDU)',
      'faculty': 'Faculty of Education (FoE)',
      'candidatePhone': '+6014-740 6081',
      'candidateEmail': 'zainab.abubakar@oum.edu.my',
      'supervisor': 'Dr. S. Vighnarajah',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Education (FoE)',
      'supervisorPhone': '+6012-667 8899',
      'supervisorEmail': 'vighnarajah@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 2 / 35 Active (Available)',
      'coSupervisor': 'Assoc. Prof. Dr. Mahani binti Abdul Malik',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Education (FoE)',
      'coSupervisorPhone': '+6012-334 5566',
      'coSupervisorEmail': 'mahani_malik@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 4 / 45 Active (Available)',
      'stage': 'Post-Viva Corrections',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'Metacognitive Strategies and Mathematical Problem Solving Among Distance Learners',
    },
    {
      'name': 'Azman bin Hashim',
      'id': 'CGS-2019-1104',
      'ic': '730814085433',
      'intake': 'May 2019 (Sem 13)',
      'programme': 'Doctor of Philosophy (Arts) (PhD Arts)',
      'faculty': 'Faculty of Social Sciences and Humanities (FSSH)',
      'candidatePhone': '+6013-730 8140',
      'candidateEmail': 'azman.hashim@oum.edu.my',
      'supervisor': 'Assoc. Prof. Dr. Hamidah binti Mat',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Social Sciences and Humanities (FSSH)',
      'supervisorPhone': '+6019-554 1122',
      'supervisorEmail': 'hamidah_mat@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 2 / 40 Active (Available)',
      'coSupervisor': 'Dr. Kamaruddin Yusof',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Social Sciences and Humanities (FSSH)',
      'coSupervisorPhone': '+6012-772 3409',
      'coSupervisorEmail': 'kamaruddin_yusof@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 2 / 40 Active (Available)',
      'stage': 'Thesis Manuscript Writing',
      'periodOfStudy': '7-8 years',
      'status': 'Extended',
      'title': 'Youth Civic Participation and Digital Governance in Urban Communities',
    },
    {
      'name': 'Mohd Faiz Bin Shahril',
      'id': 'CGS-2024-0021',
      'ic': '850322105193',
      'intake': 'January 2024 (Sem 5)',
      'programme': 'Doctor of Philosophy (Information Technology) (PhD IT)',
      'faculty': 'Faculty of Computing & Analytics (FCA)',
      'candidatePhone': '+6017-332 1109',
      'candidateEmail': 'faiz.shahril@oum.edu.my',
      'supervisor': 'Dr. Chiam Chooi Chea',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Business and Management (FBM)',
      'supervisorPhone': '+6012-345 6789',
      'supervisorEmail': 'chiam_cc@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 2 / 30 Active (Available)',
      'coSupervisor': 'Assoc. Prof. Dr. Harun bin Ahmad',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Technology & Applied Sciences (FTAS)',
      'coSupervisorPhone': '+6019-332 7711',
      'coSupervisorEmail': 'harun_ahmad@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 3 / 45 Active (Available)',
      'stage': 'Supervisor Nomination Staged',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'Federated Learning Optimization for Edge AI in Internet of Medical Things',
    },
    {
      'name': 'Nurul Huda Binti Razali',
      'id': 'CGS-2019-9012',
      'ic': '800214085912',
      'intake': 'September 2019 (Sem 12)',
      'programme': 'Doctor of Philosophy (Education) (PhD EDU)',
      'faculty': 'Faculty of Education (FoE)',
      'candidatePhone': '+6013-901 2244',
      'candidateEmail': 'nurul.huda@oum.edu.my',
      'supervisor': 'Dr. S. Vighnarajah',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Education (FoE)',
      'supervisorPhone': '+6012-667 8899',
      'supervisorEmail': 'vighnarajah@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 2 / 35 Active (Available)',
      'coSupervisor': 'Assoc. Prof. Dr. Mahani binti Abdul Malik',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Education (FoE)',
      'coSupervisorPhone': '+6012-334 5566',
      'coSupervisorEmail': 'mahani_malik@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 2 / 45 Active (Available)',
      'stage': 'Pre-Viva Examination',
      'periodOfStudy': '7-8 years',
      'status': 'Active',
      'title': 'Gamification Strategies in Open and Distance Learning for Non-Traditional Students',
    },
    {
      'name': 'Nurul Ain binti Hassan',
      'id': 'CAND-8837',
      'ic': '880719105432',
      'intake': 'May 2024 (Sem 3)',
      'programme': 'Doctor of Philosophy (Information Technology) (PhD IT)',
      'faculty': 'Faculty of Computing & Analytics (FCA)',
      'candidatePhone': '+6017-882 1092',
      'candidateEmail': 'nurulain.hassan@oum.edu.my',
      'supervisor': 'Assoc. Prof. Dr. Harun bin Ahmad',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Technology & Applied Sciences (FTAS)',
      'supervisorPhone': '+6019-332 7711',
      'supervisorEmail': 'harun_ahmad@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 3 / 45 Active (Available)',
      'coSupervisor': 'Dr. Salimah binti Omar',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Computing & Analytics (FCA)',
      'coSupervisorPhone': '+6012-771 9021',
      'coSupervisorEmail': 'salimah@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 2 / 40 Active (Available)',
      'stage': 'Proposal Defence Preparation',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'Deep Learning Architectures for Anomaly Detection in Critical Infrastructure Networks',
    },
    {
      'name': 'Ramesh A/L Surianarayanan',
      'id': 'CGS02193629',
      'ic': '821104105291',
      'intake': 'January 2023 (Sem 7)',
      'programme': 'Doctor of Business Administration (DBA)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'candidatePhone': '+6012-339 1827',
      'candidateEmail': 'ramesh.s@oum.edu.my',
      'supervisor': 'Dr. Abdul Mutalib bin Mohamed Azim',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Business and Management (FBM)',
      'supervisorPhone': '+6019-214 7889',
      'supervisorEmail': 'abdul_mutalib@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 3 / 30 Active (Available)',
      'coSupervisor': 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Business and Management (FBM)',
      'coSupervisorPhone': '+6019-332 4410',
      'coSupervisorEmail': 'zabeda@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 4 / 45 Active (Available)',
      'stage': 'Proposal Defence Preparation',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'Strategic Agility, Digital Transformation and Performance in Malaysian Logistics Firms',
    },
    {
      'name': 'Mohd Hafiz bin Yusof',
      'id': 'CAND-8839',
      'ic': '830419085623',
      'intake': 'September 2023 (Sem 6)',
      'programme': 'Doctor of Philosophy (Information Technology) (PhD IT)',
      'faculty': 'Faculty of Computing & Analytics (FCA)',
      'candidatePhone': '+6016-830 4190',
      'candidateEmail': 'hafiz.yusof@oum.edu.my',
      'supervisor': 'Prof. Dr. David Wong',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Computing & Analytics (FCA)',
      'supervisorPhone': '+6012-998 3412',
      'supervisorEmail': 'dwong@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 4 / 50 Active (Available)',
      'coSupervisor': 'Assoc. Prof. Dr. Harun bin Ahmad',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Technology & Applied Sciences (FTAS)',
      'coSupervisorPhone': '+6019-332 7711',
      'coSupervisorEmail': 'harun_ahmad@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 3 / 45 Active (Available)',
      'stage': 'Post-Proposal Defence Correction',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'Autonomous Threat Intelligence Sharing Protocols Using Permissioned Blockchains',
    },
    {
      'name': 'Zulfaqar bin Osman',
      'id': 'CAND-8830',
      'ic': '810612105193',
      'intake': 'January 2024 (Sem 5)',
      'programme': 'Doctor of Philosophy (Education) (PhD EDU)',
      'faculty': 'Faculty of Education (FoE)',
      'candidatePhone': '+6012-998 1234',
      'candidateEmail': 'zulfaqar.osman@oum.edu.my',
      'supervisor': 'Prof. Dr. Hamzah Ibrahim',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Education (FoE)',
      'supervisorPhone': '+6012-211 4981',
      'supervisorEmail': 'hamzah.ibrahim@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 6 / 50 Active (Available)',
      'coSupervisor': 'Assoc. Prof. Dr. Noraini Ahmad',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Education (FoE)',
      'coSupervisorPhone': '+6017-554 9021',
      'coSupervisorEmail': 'noraini.ahmad@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 3 / 45 Active (Available)',
      'stage': 'Proposal Stage',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'Instructional Leadership, Teacher Efficacy and Student Outcomes in TVET Institutions',
    },
    {
      'name': 'Fatimah binti Hassan',
      'id': 'CAND-8831',
      'ic': '840915105822',
      'intake': 'May 2023 (Sem 4)',
      'programme': 'Doctor of Philosophy (Education) (PhD EDU)',
      'faculty': 'Faculty of Education (FoE)',
      'candidatePhone': '+6012-441 9081',
      'candidateEmail': 'fatimah.hassan@oum.edu.my',
      'supervisor': 'Assoc. Prof. Dr. Mahani binti Abdul Malik',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Education (FoE)',
      'supervisorPhone': '+6012-334 5566',
      'supervisorEmail': 'mahani_malik@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 2 / 45 Active (Available)',
      'coSupervisor': 'Assoc. Prof. Dr. Noraini Ahmad',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Education (FoE)',
      'coSupervisorPhone': '+6017-554 9021',
      'coSupervisorEmail': 'noraini.ahmad@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 3 / 45 Active (Available)',
      'stage': 'Proposal Defence Preparation',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'Cognitive Load Theory and Micro-Learning Interventions in Distance Higher Education',
    },
    {
      'name': 'Lim Chee Seng',
      'id': 'CAND-8832',
      'ic': '780512085433',
      'intake': 'September 2021 (Sem 10)',
      'programme': 'Doctor of Business Administration (DBA)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'candidatePhone': '+6012-554 9900',
      'candidateEmail': 'limcheeseng@oum.edu.my',
      'supervisor': 'Dr. Abdul Mutalib bin Mohamed Azim',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Business and Management (FBM)',
      'supervisorPhone': '+6019-214 7889',
      'supervisorEmail': 'abdul_mutalib@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 3 / 30 Active (Available)',
      'coSupervisor': 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Business and Management (FBM)',
      'coSupervisorPhone': '+6019-332 4410',
      'coSupervisorEmail': 'zabeda@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 4 / 45 Active (Available)',
      'stage': 'Viva Voce (PGR12-2)',
      'periodOfStudy': '5-6 years',
      'status': 'Active',
      'title': 'Supply Chain Resilience and Circular Economy Adoption among Malaysian Manufacturers',
    },
    {
      'name': 'Devi a/p Murugan',
      'id': 'CAND-8833',
      'ic': '860321105942',
      'intake': 'January 2024 (Sem 5)',
      'programme': 'Doctor of Philosophy (Information Technology) (PhD IT)',
      'faculty': 'Faculty of Computing & Analytics (FCA)',
      'candidatePhone': '+6014-998 7654',
      'candidateEmail': 'devi.murugan@oum.edu.my',
      'supervisor': 'Prof. Dr. David Wong',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Computing & Analytics (FCA)',
      'supervisorPhone': '+6012-998 3412',
      'supervisorEmail': 'dwong@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 4 / 50 Active (Available)',
      'coSupervisor': 'Dr. Salimah binti Omar',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Computing & Analytics (FCA)',
      'coSupervisorPhone': '+6012-771 9021',
      'coSupervisorEmail': 'salimah@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 2 / 40 Active (Available)',
      'stage': 'Proposal Defence Preparation',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'Explainable AI Models for Automated Clinical Decision Support in Telemedicine',
    },
    {
      'name': 'Ahmad Faizal bin Rashid',
      'id': 'CAND-8834',
      'ic': '850824105231',
      'intake': 'May 2023 (Sem 4)',
      'programme': 'Doctor of Business Administration (DBA)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'candidatePhone': '+6012-776 5432',
      'candidateEmail': 'faizal.rashid@oum.edu.my',
      'supervisor': 'Prof. Dr. Ahmad Zaidi',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Business and Management (FBM)',
      'supervisorPhone': '+6013-228 1092',
      'supervisorEmail': 'ahmad_zaidi@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 5 / 50 Active (Available)',
      'coSupervisor': 'Dr. Abdul Mutalib bin Mohamed Azim',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Business and Management (FBM)',
      'coSupervisorPhone': '+6019-214 7889',
      'coSupervisorEmail': 'abdul_mutalib@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 3 / 30 Active (Available)',
      'stage': 'Research & Fieldwork',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'Green Innovation and ESG Compliance in Malaysian Port Logistics Operations',
    },
    {
      'name': 'Edwin Soo Kim Seng',
      'id': 'CGS00549611',
      'ic': '810416145621',
      'intake': 'January 2023 (Sem 7)',
      'programme': 'Doctor of Philosophy (Education) (PhD EDU)',
      'faculty': 'Faculty of Education (FoE)',
      'candidatePhone': '+6012-349 8812',
      'candidateEmail': 'edwin.soo@oum.edu.my',
      'supervisor': 'Prof. Dr. Hamzah Ibrahim',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Education (FoE)',
      'supervisorPhone': '+6012-211 4981',
      'supervisorEmail': 'hamzah.ibrahim@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 6 / 50 Active (Available)',
      'coSupervisor': 'Assoc. Prof. Dr. Noraini Ahmad',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Education (FoE)',
      'coSupervisorPhone': '+6017-554 9021',
      'coSupervisorEmail': 'noraini.ahmad@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 3 / 45 Active (Available)',
      'stage': 'Proposal Defence Preparation',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'A Framework for Enhancing Digital Competency among TVET Educators in Malaysia',
    },
    {
      'name': 'Priya Subramaniam',
      'id': 'CGS-2022-4412',
      'ic': '871020085432',
      'intake': 'September 2022 (Sem 7)',
      'programme': 'Doctor of Philosophy (Education) (PhD EDU)',
      'faculty': 'Faculty of Education (FoE)',
      'candidatePhone': '+6012-987 6543',
      'candidateEmail': 'priya.subramaniam@oum.edu.my',
      'supervisor': 'Prof. Dr. Hamzah Ibrahim',
      'supervisorRole': 'Main Supervisor',
      'supervisorFaculty': 'Faculty of Education (FoE)',
      'supervisorPhone': '+6012-211 4981',
      'supervisorEmail': 'hamzah.ibrahim@oum.edu.my',
      'supervisorCapacity': 'MJPAU-Endorsed Capacity: 6 / 50 Active (Available)',
      'coSupervisor': 'Assoc. Prof. Dr. Noraini Ahmad',
      'coSupervisorRole': 'Co-Supervisor',
      'coSupervisorFaculty': 'Faculty of Education (FoE)',
      'coSupervisorPhone': '+6017-554 9021',
      'coSupervisorEmail': 'noraini.ahmad@oum.edu.my',
      'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 3 / 45 Active (Available)',
      'stage': 'Proposal Defence Preparation',
      'periodOfStudy': '< 4 years',
      'status': 'Active',
      'title': 'Hybrid Learning Pedagogical Models in Malaysian Higher Education',
    },
  ];
  void _openFilePreview(String fileName, int sizeBytes, String summary) {
    final previewFile = OrbitPlatformFile(
      name: fileName,
      bytes: Uint8List.fromList('Official CGS Academic Dossier\nCandidate: ${widget.candidateName} (${widget.candidateId})\nDocument: $fileName\n\n$summary\n\nCertified by Centre for Graduate Studies.'.codeUnits),
      size: sizeBytes,
    );
    OrbitFilePreviewModal.show(context, file: previewFile);
  }

  void _exportCandidateRecord() {
    final candidateData = _masterCandidates.firstWhere(
      (m) =>
          m['id'] == widget.candidateId ||
          (m['name'] != null &&
              m['name']!.toLowerCase() == widget.candidateName.toLowerCase()),
      orElse: () => {
        'supervisor': 'Prof. Dr. Ahmad Zaidi',
        'supervisorFaculty': widget.faculty,
        'coSupervisor': 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        'coSupervisorFaculty': widget.faculty,
      },
    );
    final mainSupName = candidateData['supervisor'] ?? 'Prof. Dr. Ahmad Zaidi';
    final mainSupFac = candidateData['supervisorFaculty'] ?? widget.faculty;
    final coSupName = (candidateData['coSupervisor'] ?? '').isNotEmpty
        ? candidateData['coSupervisor']!
        : 'None Appointed';
    final coSupFac = candidateData['coSupervisorFaculty'] ?? widget.faculty;

    final summaryText = '''
================================================================================
CENTRE FOR GRADUATE STUDIES — POSTGRADUATE CANDIDATE 360 RECORD
================================================================================
Generated: ${DateTime.now().toIso8601String()}
Candidate ID: ${widget.candidateId}
Candidate Name: ${widget.candidateName}
Programme: ${widget.programme}
Faculty: ${widget.faculty}
Intake: ${widget.intake}
Candidature Status: Active — Good Standing (Semester 3 / Month 14 of 36)
Research Stage: ${widget.currentStage}

APPROVED RESEARCH TITLE:
${widget.researchTitle}

SUPERVISORY COMMITTEE:
1. Main Supervisor: $mainSupName ($mainSupFac) - Appointed: 12 June 2023
2. Co-Supervisor: $coSupName ($coSupFac) - Appointed: 12 June 2023

WEIGHTED PROGRESSION METRICS (OVERALL: 65.0%):
- Component 1: Coursework / Core Methodology (30% weight) -> 100% Completed (30.0%)
- Component 2: Research Proposal & Defence (30% weight) -> In Preparation / PGR12-1 Active (19.5%)
- Component 3: Thesis Manuscript Writing (30% weight) -> Pending Proposal Defence (0.0%)
- Component 4: Viva Voce & Notice (10% weight) -> Pending (0.0%)

MILESTONE & FORMAL SUBMISSION HISTORY:
- PGR01 (Supervisory Nomination & Topic Approval): Approved by PGC (14 June 2023)
- PGR02 (Supervisory Restructuring): No change requested
- PGR03 (Semester 2 Progress): Satisfactory (Grade A)
- PGR12-1 (Notice of Proposal Defence): Active / In Preparation (Turnitin exempt at Proposal Stage)
================================================================================
''';

    final exportFile = OrbitPlatformFile(
      name: '${widget.candidateId}_candidate_360_monitoring_record.txt',
      bytes: Uint8List.fromList(summaryText.codeUnits),
      size: summaryText.length,
    );
    OrbitFilePreviewModal.show(context, file: exportFile);
  }

  @override
  Widget build(BuildContext context) {
    final content = SelectionArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(OrbitSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Candidate Header Banner Card
            _buildCandidateHeaderCard(),

            const SizedBox(height: OrbitSpacing.lg),

            // 4-Component Progress Metrics Section
            _buildProgressMetricsSection(),

            const SizedBox(height: OrbitSpacing.lg),

            // Two-Column Grid: Supervisory Committee & Academic Dossiers
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth > 800) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildSupervisoryCommitteeCard()),
                      const SizedBox(width: OrbitSpacing.lg),
                      Expanded(child: _buildSubmittedDossiersCard()),
                    ],
                  );
                } else {
                  return Column(
                    children: [
                      _buildSupervisoryCommitteeCard(),
                      const SizedBox(height: OrbitSpacing.lg),
                      _buildSubmittedDossiersCard(),
                    ],
                  );
                }
              },
            ),

            const SizedBox(height: OrbitSpacing.lg),

            // Milestone & Formal Submissions Workflow Timeline
            _buildMilestonesTimelineCard(),

            const SizedBox(height: OrbitSpacing.lg),

            // Staff & Admin Action Hub
            _buildStaffActionHub(),
          ],
        ),
      ),
    );

    if (widget.isModal) {
      return OrbitWindowModal(
        title: 'Candidate 360 Monitoring Profile',
        subtitle: '${widget.candidateName} (${widget.candidateId}) · Staff & Administrative View',
        titleIcon: Icons.badge_outlined,
        statusBadge: 'Staff 360 View',
        statusBadgeVariant: OrbitBadgeVariant.primary,
        normalMaxWidth: 980,
        normalMaxHeight: 860,
        body: content,
      );
    }

    return _buildCandidatesDatabaseView();
  }

  void _exportMasterDatabaseXlsx() {
    try {
      final xlsxBytes = MasterDatabaseExporter.generateXlsx(_masterCandidates);
      exportBytesToBrowser(
        filename: 'OUMGC_Doctorate_Candidates_Master_Database_2026.xlsx',
        bytes: xlsxBytes,
        mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Master Database exported and downloaded directly to browser as true Excel (.xlsx).'),
          backgroundColor: OrbitColors.success,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Export error: $e'),
          backgroundColor: OrbitColors.critical,
        ),
      );
    }
  }

  void _exportMasterDatabasePdf() async {
    try {
      final pdfBytes = await MasterDatabaseExporter.generatePdf(_masterCandidates);
      exportBytesToBrowser(
        filename: 'OUMGC_Doctorate_Candidates_Master_Database_2026.pdf',
        bytes: pdfBytes,
        mimeType: 'application/pdf',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Master Database exported and downloaded directly to browser as PDF document.'),
          backgroundColor: OrbitColors.success,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Export error: $e'),
          backgroundColor: OrbitColors.critical,
        ),
      );
    }
  }

  Widget _buildCandidatesDatabaseView() {
    final filtered = _masterCandidates.where((c) {
      if (_selectedFacultyFilter != 'All Faculties' &&
          !c['faculty']!.toLowerCase().contains(_selectedFacultyFilter.toLowerCase())) {
        return false;
      }
      if (_selectedProgrammeFilter != 'All Programmes') {
        final selected = _selectedProgrammeFilter.toLowerCase();
        final prog = (c['programme'] ?? '').toLowerCase();
        final codeMatch = RegExp(r'\((.*?)\)').firstMatch(selected);
        final code = codeMatch != null ? codeMatch.group(1)!.trim().toLowerCase() : '';
        final matchesFull = prog.contains(selected);
        final matchesCode = code.isNotEmpty && (prog.contains('($code)') || prog.contains(' $code'));
        if (!matchesFull && !matchesCode) {
          return false;
        }
      }
      if (_selectedSupervisorFilter != 'All Supervisors') {
        final filterSup = _selectedSupervisorFilter.toLowerCase();
        final matchesMain = (c['supervisor'] ?? '').toLowerCase().contains(filterSup);
        final matchesCo = (c['coSupervisor'] ?? '').toLowerCase().contains(filterSup);
        if (!matchesMain && !matchesCo) {
          return false;
        }
      }
      if (_selectedPeriodFilter != 'All Periods' &&
          c['periodOfStudy'] != _selectedPeriodFilter) {
        return false;
      }
      if (_selectedStageFilter != 'All Stages' &&
          !c['stage']!.toLowerCase().contains(_selectedStageFilter.toLowerCase())) {
        return false;
      }
      if (_tableSearchQuery.trim().isNotEmpty) {
        final q = _tableSearchQuery.trim().toLowerCase();
        final matchesName = (c['name'] ?? '').toLowerCase().contains(q);
        final matchesId = (c['id'] ?? '').toLowerCase().contains(q);
        final matchesIc = (c['ic'] ?? '').toLowerCase().contains(q);
        final matchesProg = (c['programme'] ?? '').toLowerCase().contains(q);
        final matchesSup = (c['supervisor'] ?? '').toLowerCase().contains(q);
        final matchesCoSup = (c['coSupervisor'] ?? '').toLowerCase().contains(q);
        final matchesStage = (c['stage'] ?? '').toLowerCase().contains(q);
        final matchesTitle = (c['title'] ?? '').toLowerCase().contains(q);
        final matchesFaculty = (c['faculty'] ?? '').toLowerCase().contains(q);
        if (!matchesName && !matchesId && !matchesIc && !matchesProg && !matchesSup && !matchesCoSup && !matchesStage && !matchesTitle && !matchesFaculty) {
          return false;
        }
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(OrbitSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Header
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: const [
                          Text(
                            'Doctorate Candidates Master Database',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          OrbitBadge(
                            label: '1,060 CANDIDATES',
                            variant: OrbitBadgeVariant.primary,
                          ),
                          OrbitBadge(
                            label: 'OUMGC MASTER REGISTRY',
                            variant: OrbitBadgeVariant.neutral,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Authoritative candidate registry adapted from OUMGC Master Database. Real-time progression, supervisory committee, milestones, and dossier inspection.',
                        style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF107C41), // Excel green
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.table_chart_outlined, size: 17),
                      label: const Text('Export Master Database (XLSX)', style: TextStyle(fontWeight: FontWeight.w700)),
                      onPressed: _exportMasterDatabaseXlsx,
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFDC2626), // PDF red
                        side: const BorderSide(color: Color(0xFFDC2626)),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      icon: const Icon(Icons.picture_as_pdf_outlined, size: 17),
                      label: const Text('Export PDF (.pdf)', style: TextStyle(fontWeight: FontWeight.w700)),
                      onPressed: _exportMasterDatabasePdf,
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: OrbitSpacing.lg),

            // Metrics Overview
            Row(
              children: [
                Expanded(
                  child: _buildMetricTile(
                    title: 'Total Registered Candidates',
                    value: '1,060',
                    subtitle: '942 Active • 68 Deferred • 50 Graduated',
                    icon: Icons.people_outline,
                    color: OrbitColors.primary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _buildMetricTile(
                    title: 'Proposal & Defence Stage',
                    value: '412',
                    subtitle: 'PGR01 / PGR02 / PGR12-1 Active',
                    icon: Icons.edit_document,
                    color: const Color(0xFF0284C7),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _buildMetricTile(
                    title: 'Research & Fieldwork Stage',
                    value: '388',
                    subtitle: 'Data Collection, Chapters 4-5 Writing',
                    icon: Icons.biotech_outlined,
                    color: const Color(0xFF10B981),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _buildMetricTile(
                    title: 'Viva Voce & Corrections',
                    value: '260',
                    subtitle: 'PGR12-2, Minor & Major Amendments',
                    icon: Icons.gavel_outlined,
                    color: const Color(0xFFF59E0B),
                  ),
                ),
              ],
            ),

            const SizedBox(height: OrbitSpacing.xl),

            // Search and Filters
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Wrap(
                spacing: 14,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 280,
                    child: TextField(
                      onChanged: (val) => setState(() => _tableSearchQuery = val),
                      decoration: InputDecoration(
                        hintText: 'Search name, ID, IC, supervisor...',
                        hintStyle: TextStyle(fontSize: 12, color: Colors.grey.shade400),
                        prefixIcon: const Icon(Icons.search, size: 18),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                    ),
                  ),
                  _buildTableDropdown(
                    label: 'Faculty',
                    value: _selectedFacultyFilter,
                    items: const ['All Faculties', 'FBM', 'FoE', 'FTAS', 'FSSH', 'FCA'],
                    onChanged: (v) => setState(() => _selectedFacultyFilter = v!),
                  ),
                  _buildTableDropdown(
                    label: 'Program',
                    value: _selectedProgrammeFilter,
                    items: const [
                      'All Programmes',
                      'Doctor of Business Administration (DBA)',
                      'Doctor of Philosophy (Business Administration) (PhD BA)',
                      'Doctor of Education (EdD)',
                      'Doctor of Philosophy (Education) (PhD EDU)',
                      'Doctor of Philosophy in Early Childhood Education (PhD ECE)',
                      'Doctor of Nursing (DN)',
                      'Doctor of Philosophy (Science) (PhD SC)',
                      'Doctor of Philosophy (Information Technology) (PhD IT)',
                      'Doctor of Philosophy (Arts) (PhD Arts)',
                    ],
                    onChanged: (v) => setState(() => _selectedProgrammeFilter = v!),
                  ),
                  _buildTableDropdown(
                    label: 'Supervisory Committee',
                    value: _selectedSupervisorFilter,
                    items: const [
                      'All Supervisors',
                      'Prof. Dr. Ahmad Zaidi',
                      'Prof. Dr. Hamzah Ibrahim',
                      'Assoc. Prof. Dr. Mahani binti Abdul Malik',
                      'Assoc. Prof. Dr. Harun bin Ahmad',
                      'Dr. Abdul Mutalib bin Mohamed Azim',
                      'Dr. Chiam Chooi Chea',
                      'Assoc. Prof. Dr. Hamidah binti Mat',
                      'Dr. S. Vighnarajah',
                      'Prof. Dr. David Wong',
                      'Assoc. Prof. Dr. Zabeda Abdul Hamid',
                      'Assoc. Prof. Dr. Noraini Ahmad',
                      'Dr. Salimah binti Omar',
                      'Dr. Kamaruddin Yusof',
                      'Dr. Wendy Lim',
                    ],
                    onChanged: (v) => setState(() => _selectedSupervisorFilter = v!),
                  ),
                  _buildTableDropdown(
                    label: 'Period of study',
                    value: _selectedPeriodFilter,
                    items: const [
                      'All Periods',
                      '< 4 years',
                      '5-6 years',
                      '7-8 years',
                      '> 8 years',
                    ],
                    onChanged: (v) => setState(() => _selectedPeriodFilter = v!),
                  ),
                  _buildTableDropdown(
                    label: 'Current Stage',
                    value: _selectedStageFilter,
                    items: const [
                      'All Stages',
                      'Proposal Stage',
                      'Proposal Defence',
                      'Fieldwork',
                      'Pre-Viva',
                      'Viva Voce',
                      'Post-Viva Corrections',
                    ],
                    onChanged: (v) => setState(() => _selectedStageFilter = v!),
                  ),
                ],
              ),
            ),

            const SizedBox(height: OrbitSpacing.md),

            // Table
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Table(
                  columnWidths: const {
                    0: FixedColumnWidth(44),   // No.
                    1: FlexColumnWidth(2.6),  // Candidate Name & ID
                    2: FlexColumnWidth(1.6),  // IC / Passport No.
                    3: FlexColumnWidth(1.6),  // Intake
                    4: FlexColumnWidth(2.4),  // Programme & Faculty
                    5: FlexColumnWidth(2.0),  // Supervisory Committee
                    6: FlexColumnWidth(2.0),  // Current Stage
                    7: FlexColumnWidth(1.2),  // Status
                    8: FlexColumnWidth(1.6),  // Action
                  },
                  border: TableBorder(horizontalInside: BorderSide(color: Colors.grey.shade100)),
                  children: [
                    TableRow(
                      decoration: BoxDecoration(color: Colors.grey.shade50),
                      children: [
                        _tblTh('No.'),
                        _tblTh('Candidate Name & ID'),
                        _tblTh('IC / Passport No.'),
                        _tblTh('Intake'),
                        _tblTh('Programme & Faculty'),
                        _tblTh('Supervisory Committee'),
                        _tblTh('Current Stage'),
                        _tblTh('Status'),
                        _tblTh('Action'),
                      ],
                    ),
                    ...filtered.asMap().entries.map((entry) {
                      final idx = entry.key + 1;
                      final c = entry.value;
                      final isOverdue = c['status'] == 'Overdue Log';

                      return TableRow(
                        children: [
                          _tblTd(Center(child: Text('$idx', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)))),
                          _tblTd(Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c['name']!,
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                              ),
                              Text(
                                c['id']!,
                                style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                              ),
                            ],
                          )),
                          _tblTd(Text(c['ic']!, style: const TextStyle(fontSize: 12))),
                          _tblTd(Text(c['intake']!, style: const TextStyle(fontSize: 11.5))),
                          _tblTd(Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c['programme']!, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                              Text(c['faculty']!, style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                            ],
                          )),
                          _tblTd(Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(top: 1, right: 5),
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDBEAFE),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'Main SV',
                                      style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Color(0xFF1D4ED8)),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      SupervisionHandoffExecutionService
                                              .instance
                                              .getAcceptedOfferForCandidate(
                                                c['id']!,
                                              )
                                              ?.incomingSupervisorName ??
                                          c['supervisor']!,
                                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                                    ),
                                  ),
                                ],
                              ),
                              if ((c['coSupervisor'] ?? '').isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      margin: const EdgeInsets.only(top: 1, right: 5),
                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEDE9FE),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        'Co-SV',
                                        style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Color(0xFF6D28D9)),
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        c['coSupervisor']!,
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          )),
                          _tblTd(Text(c['stage']!, style: const TextStyle(fontSize: 11.5, color: Color(0xFF0F766E), fontWeight: FontWeight.w600))),
                          _tblTd(OrbitBadge(
                            label: c['status']!,
                            variant: isOverdue ? OrbitBadgeVariant.warning : OrbitBadgeVariant.success,
                          )),
                          _tblTd(ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: OrbitColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                            onPressed: () {
                              AdminCandidate360Modal.show(
                                context,
                                candidateId: c['id']!,
                                candidateName: c['name']!,
                                programme: c['programme']!,
                                faculty: c['faculty']!,
                                intake: c['intake']!,
                                currentStage: c['stage']!,
                                researchTitle: c['title'] ?? 'Approved Doctorate Research Investigation',
                                viewModel: widget.viewModel,
                              );
                            },
                            child: const Text('View 360 Dossier', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                          )),
                        ],
                      );
                    }),
                  ],
                ),
              ),
            ),

            const SizedBox(height: OrbitSpacing.md),

            // Dynamic Candidate Filter Count & Status Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.filter_list_rounded, size: 16, color: OrbitColors.blueHorizon),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Filtered Registry Result: ${filtered.length} candidates found'
                      '${_selectedProgrammeFilter != 'All Programmes' ? ' • Programme: $_selectedProgrammeFilter' : ''}'
                      '${_selectedFacultyFilter != 'All Faculties' ? ' • Faculty: $_selectedFacultyFilter' : ''}'
                      '${_selectedSupervisorFilter != 'All Supervisors' ? ' • Supervisor: $_selectedSupervisorFilter' : ''}'
                      '${_selectedPeriodFilter != 'All Periods' ? ' • Period: $_selectedPeriodFilter' : ''}'
                      '${_selectedStageFilter != 'All Stages' ? ' • Stage: $_selectedStageFilter' : ''}',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Total: ${filtered.length} candidates',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: OrbitColors.blueHorizon),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricTile({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF64748B))),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                Text(subtitle, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableDropdown({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isDense: true,
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF0F172A), fontWeight: FontWeight.w600),
              items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _tblTh(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: Color(0xFF475569),
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _tblTd(Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: child,
    );
  }

  Widget _buildCandidateHeaderCard() {
    final candidateData = _masterCandidates.firstWhere(
      (m) =>
          m['id'] == widget.candidateId ||
          (m['name'] != null &&
              m['name']!.toLowerCase() == widget.candidateName.toLowerCase()),
      orElse: () => {
        'candidatePhone': '+6012-384 1092',
        'candidateEmail': '${widget.candidateName.toLowerCase().replaceAll(' ', '.')}@oum.edu.my',
      },
    );
    final cPhone = candidateData['candidatePhone'] ?? '+6012-384 1092';
    final cEmail = candidateData['candidateEmail'] ?? '${widget.candidateName.toLowerCase().replaceAll(' ', '.')}@oum.edu.my';

    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: OrbitColors.blueHorizon,
            child: Text(
              widget.candidateName.split(' ').map((w) => w.isNotEmpty ? w[0] : '').take(2).join(),
              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: OrbitSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      widget.candidateName,
                      style: OrbitTypography.pageTitle().copyWith(fontSize: 20),
                    ),
                    const OrbitBadge(label: 'Active — Good Standing', variant: OrbitBadgeVariant.success),
                    OrbitBadge(label: widget.currentStage, variant: OrbitBadgeVariant.primary),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${widget.candidateId} · ${widget.programme} · ${widget.faculty}',
                  style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary).copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  'Intake: ${widget.intake} · Candidature Timeline: Month 14 of 36 (Full-Time)',
                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.phone_outlined, size: 13, color: OrbitColors.blueHorizon),
                    const SizedBox(width: 4),
                    Text(cPhone, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
                    const SizedBox(width: 14),
                    const Icon(Icons.email_outlined, size: 13, color: OrbitColors.blueHorizon),
                    const SizedBox(width: 4),
                    Text(cEmail, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: OrbitColors.surfaceSubdued,
                    borderRadius: OrbitSpacing.borderRadiusSm,
                    border: Border.all(color: OrbitColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.menu_book_rounded, size: 16, color: OrbitColors.blueHorizon),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'APPROVED RESEARCH TITLE',
                              style: OrbitTypography.bodySmall(color: OrbitColors.blueHorizon).copyWith(fontWeight: FontWeight.w700, fontSize: 11),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.researchTitle,
                              style: OrbitTypography.body(fontWeight: FontWeight.w600).copyWith(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressMetricsSection() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.analytics_outlined, size: 18, color: OrbitColors.blueHorizon),
                  const SizedBox(width: 8),
                  Text('RESEARCH PROGRESS & CANDIDATURE LIFECYCLE MONITORING', style: OrbitTypography.tableHeader()),
                ],
              ),
              Builder(
                builder: (context) {
                  final candProgress = ResearchWritingProgress.progressForCandidate(widget.candidateId);
                  return Text(
                    'Current Stage: ${widget.currentStage} · Indicative Proposal Progress: ${candProgress.progressPercent}% (${candProgress.supervisorVerificationStatus})',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Builder(
            builder: (context) {
              final candProgress = ResearchWritingProgress.progressForCandidate(widget.candidateId);
              return ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (candProgress.progressPercent / 100.0).clamp(0.0, 1.0),
                  backgroundColor: OrbitColors.border,
                  valueColor: const AlwaysStoppedAnimation<Color>(OrbitColors.blueHorizon),
                  minHeight: 10,
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final candProgress = ResearchWritingProgress.progressForCandidate(widget.candidateId);
              final isWide = constraints.maxWidth > 700;
              final items = [
                _buildProgressComponentCard(
                  title: '1. Coursework & Core Methods',
                  weight: 'Milestone Completed',
                  status: 'Completed (100%)',
                  points: 'Core Methods Cleared',
                  variant: OrbitBadgeVariant.success,
                  icon: Icons.check_circle_rounded,
                ),
                _buildProgressComponentCard(
                  title: '2. Research Proposal & Defence',
                  weight: 'Active Milestone',
                  status: candProgress.progressPercent >= 100
                      ? 'Proposal Completed (${candProgress.progressPercent}%)'
                      : 'In Progress (PGR12-1)',
                  points: 'Indicative Progress: ${candProgress.progressPercent}% (${candProgress.supervisorVerificationStatus})',
                  variant: candProgress.progressPercent >= 100 ? OrbitBadgeVariant.success : OrbitBadgeVariant.primary,
                  icon: candProgress.progressPercent >= 100 ? Icons.check_circle_outline : Icons.pending_rounded,
                ),
                _buildProgressComponentCard(
                  title: '3. Thesis Manuscript Writing',
                  weight: 'Future Milestone',
                  status: 'Pending Proposal Defence',
                  points: 'Not Started',
                  variant: OrbitBadgeVariant.secondary,
                  icon: Icons.schedule_rounded,
                ),
                _buildProgressComponentCard(
                  title: '4. Notice & Final Viva Voce',
                  weight: 'Future Milestone',
                  status: 'Pending Submission',
                  points: 'Not Started',
                  variant: OrbitBadgeVariant.secondary,
                  icon: Icons.schedule_rounded,
                ),
              ];

              if (isWide) {
                return Row(
                  children: items
                      .map((w) => Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: w,
                            ),
                          ))
                      .toList(),
                );
              } else {
                return Column(
                  children: items
                      .map((w) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: w,
                          ))
                      .toList(),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildProgressComponentCard({
    required String title,
    required String weight,
    required String status,
    required String points,
    required OrbitBadgeVariant variant,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: OrbitColors.blueHorizon),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              OrbitBadge(label: weight, variant: OrbitBadgeVariant.secondary),
              OrbitBadge(label: status, variant: variant),
            ],
          ),
          const SizedBox(height: 6),
          Text(points, style: OrbitTypography.bodySmall(color: OrbitColors.blueHorizon).copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _buildSupervisoryCommitteeCard() {
    final cleanId = widget.candidateId.trim().toUpperCase();
    final cleanName = widget.candidateName.trim().toLowerCase();

    final candidateData = _masterCandidates.firstWhere(
      (m) {
        final mId = (m['id'] ?? '').trim().toUpperCase();
        final mName = (m['name'] ?? '').trim().toLowerCase();
        if (mId == cleanId || mName == cleanName) return true;
        if ((cleanId == 'CGS-2023-8819' || cleanName.contains('ahmad razak')) &&
            mName.contains('ahmad razak')) {
          return true;
        }
        if ((cleanId == 'CGS-2022-9011' || cleanName.contains('kavitha')) &&
            mName.contains('kavitha')) {
          return true;
        }
        if ((cleanId == 'CAND-8821' || cleanName.contains('chong mei ling')) &&
            mName.contains('chong mei ling')) {
          return true;
        }
        if (cleanName.contains('siti hajar') && mName.contains('siti hajar')) {
          return true;
        }
        if (cleanName.contains('chan kong loong') && mName.contains('chan kong loong')) {
          return true;
        }
        return false;
      },
      orElse: () => {
        'supervisor': cleanId == 'CGS-2024-9102' ? '' : 'Prof. Dr. Ahmad Zaidi',
        'supervisorRole': 'Main Supervisor',
        'supervisorFaculty': widget.faculty,
        'supervisorEmail': 'ahmad_zaidi@oum.edu.my',
        'supervisorPhone': '+6013-228 1092',
        'supervisorCapacity': 'MJPAU-Endorsed Capacity: 5 / 50 Active (Available)',
        'coSupervisor': cleanId == 'CGS-2024-9102' ? '' : 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        'coSupervisorRole': 'Co-Supervisor',
        'coSupervisorFaculty': widget.faculty,
        'coSupervisorEmail': 'zabeda@oum.edu.my',
        'coSupervisorPhone': '+6019-332 4410',
        'coSupervisorCapacity': 'MJPAU-Endorsed Capacity: 6 / 45 Active (Available)',
      },
    );

    final acceptedOffer = SupervisionHandoffExecutionService.instance
        .getAcceptedOfferForCandidate(widget.candidateId);
    final mainSupName = acceptedOffer?.incomingSupervisorName ??
        (candidateData['supervisor'] ?? '');
    final isPreResearch = mainSupName.isEmpty ||
        widget.candidateId == 'CGS-2024-9102' ||
        widget.currentStage.toLowerCase().contains('pre-research');
    final mainSupRole = acceptedOffer?.incomingSupervisorRole ??
        (candidateData['supervisorRole'] ?? 'Main Supervisor');
    final mainSupFaculty = candidateData['supervisorFaculty'] ?? candidateData['faculty'] ?? widget.faculty;
    final mainSupEmail = acceptedOffer?.incomingSupervisorEmail ??
        (candidateData['supervisorEmail'] ?? 'ahmad_zaidi@oum.edu.my');
    final mainSupPhone = candidateData['supervisorPhone'] ?? '+6013-228 1092';
    final mainSupCapacity = acceptedOffer != null
        ? 'MJPAU-Endorsed Capacity: 3 / 45 Active (Available)'
        : (candidateData['supervisorCapacity'] ?? 'MJPAU-Endorsed Capacity: 5 / 50 Active (Available)');

    final coSupName = candidateData['coSupervisor'] ?? '';
    final coSupRole = candidateData['coSupervisorRole'] ?? 'Co-Supervisor';
    final coSupFaculty = candidateData['coSupervisorFaculty'] ?? candidateData['faculty'] ?? widget.faculty;
    final coSupEmail = candidateData['coSupervisorEmail'] ?? '';
    final coSupPhone = candidateData['coSupervisorPhone'] ?? '';
    final coSupCapacity = candidateData['coSupervisorCapacity'] ?? 'MJPAU-Endorsed Capacity: 4 / 45 Active (Available)';

    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.people_alt_outlined, size: 18, color: OrbitColors.blueHorizon),
              const SizedBox(width: 8),
              Expanded(
                child: Text('APPOINTED SUPERVISORY COMMITTEE', style: OrbitTypography.tableHeader()),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (isPreResearch)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: OrbitSpacing.borderRadiusSm,
                border: Border.all(color: OrbitColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 16, color: OrbitColors.blueHorizon),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'No supervisory committee appointed yet. Candidate is currently in Pre-Research Stage / PGR01 Supervisor Nomination.',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            _buildSupervisorRow(
              name: mainSupName,
              role: mainSupRole,
              faculty: mainSupFaculty,
              appointedDate: acceptedOffer?.acceptedAt ?? '12 June 2023',
              email: mainSupEmail,
              phone: mainSupPhone,
              capacity: mainSupCapacity,
            ),
            if (acceptedOffer != null &&
                acceptedOffer.isChangeOfSupervisor &&
                acceptedOffer.previousSupervisorName != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: OrbitColors.surfaceSubdued,
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.inventory_2_outlined,
                      size: 16,
                      color: OrbitColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Former Supervisor (Archived — End of Service): ${acceptedOffer.previousSupervisorName} · Tenure: ${acceptedOffer.previousTenurePeriod} · Ref: ${acceptedOffer.endOfServiceNoticeRef}',
                        style: OrbitTypography.bodySmall(
                          color: OrbitColors.textSecondary,
                        ),
                      ),
                    ),
                    const OrbitBadge(
                      label: 'Archived Record',
                      variant: OrbitBadgeVariant.secondary,
                    ),
                  ],
                ),
              ),
            ],
            const Divider(height: OrbitSpacing.md),
            if (coSupName.isNotEmpty)
              _buildSupervisorRow(
                name: coSupName,
                role: coSupRole,
                faculty: coSupFaculty,
                appointedDate: '12 June 2023',
                email: coSupEmail,
                phone: coSupPhone,
                capacity: coSupCapacity,
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: OrbitColors.surfaceSubdued,
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.person_off_outlined, size: 15, color: OrbitColors.textMuted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Co-Supervisor: None Appointed / Single Supervisor Scheme',
                        style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildSupervisorRow({
    required String name,
    required String role,
    required String faculty,
    required String appointedDate,
    required String email,
    required String phone,
    required String capacity,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: OrbitColors.blueHorizon.withValues(alpha: 0.15),
          child: const Icon(Icons.person, color: OrbitColors.blueHorizon, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  OrbitBadge(label: role, variant: OrbitBadgeVariant.primary),
                ],
              ),
              const SizedBox(height: 2),
              Text('$faculty · Appointed: $appointedDate', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
              Text(
                'Contact: $email${phone.isNotEmpty ? ' · Mobile: $phone' : ''} · $capacity',
                style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSubmittedDossiersCard() {
    final isAdminOrStaffViewer = !InstitutionConfig.activeProfile.isCandidate;
    final storedOffer = SupervisionHandoffExecutionService.instance
        .getOfferForCandidate(widget.candidateId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isAdminOrStaffViewer &&
            storedOffer != null &&
            (storedOffer.isDispatched || storedOffer.isAccepted)) ...[
          Container(
            margin: const EdgeInsets.only(bottom: OrbitSpacing.lg),
            padding: const EdgeInsets.all(OrbitSpacing.lg),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Icon(
                      Icons.lock_person_rounded,
                      size: 18,
                      color: Color(0xFFB45309),
                    ),
                    Text(
                      'ADMIN CONFIDENTIAL GOVERNANCE & APPOINTMENT FOLDER',
                      style: OrbitTypography.tableHeader(),
                    ),
                    const OrbitBadge(
                      label: 'Admin-Only · Hidden from Candidate View',
                      variant: OrbitBadgeVariant.warning,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Internal OUMGC supervision appointment letters and signed acceptance slips recorded under Candidate Folder (${widget.candidateId}). Restricted from Candidate Portal visibility.',
                  style: OrbitTypography.bodySmall(
                    color: const Color(0xFF92400E),
                  ),
                ),
                const SizedBox(height: 12),
                if (storedOffer.isAccepted) ...[
                  _buildDossierFileTile(
                    title:
                        'Signed Supervision Acceptance Slip — ${storedOffer.incomingSupervisorName}',
                    fileName: '${storedOffer.acceptanceSlipRef}.pdf',
                    sizeFormatted: '312 KB',
                    tag: 'Signed & Filed (${storedOffer.acceptedAt})',
                    sizeBytes: 319488,
                  ),
                  const SizedBox(height: 8),
                ],
                _buildDossierFileTile(
                  title:
                      'Official Supervisor Appointment Letter (${storedOffer.incomingSupervisorName})',
                  fileName:
                      '${storedOffer.letterReference.replaceAll('/', '_')}.pdf',
                  sizeFormatted: '428 KB',
                  tag: 'Dispatched (${storedOffer.mjpauReference})',
                  sizeBytes: 438272,
                ),
                if (storedOffer.isChangeOfSupervisor &&
                    storedOffer.previousSupervisorName != null) ...[
                  const SizedBox(height: 8),
                  _buildDossierFileTile(
                    title:
                        'Outgoing Supervisor End-of-Service Statement (${storedOffer.previousSupervisorName})',
                    fileName:
                        '${(storedOffer.endOfServiceNoticeRef ?? 'EOS').replaceAll('/', '_')}.pdf',
                    sizeFormatted: '390 KB',
                    tag: 'Issued & Archived',
                    sizeBytes: 399360,
                  ),
                ],
              ],
            ),
          ),
        ],
        Container(
          padding: const EdgeInsets.all(OrbitSpacing.lg),
          decoration: BoxDecoration(
            color: OrbitColors.surface,
            borderRadius: OrbitSpacing.borderRadiusMd,
            border: Border.all(color: OrbitColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.folder_open_outlined, size: 18, color: OrbitColors.blueHorizon),
                  const SizedBox(width: 8),
                  Text('SUBMITTED DOSSIER DOCUMENTS', style: OrbitTypography.tableHeader()),
                ],
              ),
              const SizedBox(height: 12),
              _buildDossierFileTile(
                title: 'Formal Research Proposal Draft (Chapters 1-3)',
                fileName: 'Proposal_Draft_V3_Final.pdf',
                sizeFormatted: '4.2 MB',
                tag: 'Candidate Upload',
                sizeBytes: 4404019,
              ),
              const SizedBox(height: 8),
              _buildDossierFileTile(
                title: 'Presentation Slide Deck for Proposal Defence',
                fileName: 'PD_Presentation_Deck_2026.pdf',
                sizeFormatted: '2.8 MB',
                tag: 'Candidate Upload',
                sizeBytes: 2936012,
              ),
              const SizedBox(height: 8),
              _buildDossierFileTile(
                title: 'Ethics Clearance Certificate (OUM-REC)',
                fileName: 'Ethics_Approval_REC_2024_08.pdf',
                sizeFormatted: '850 KB',
                tag: 'Official Approval',
                sizeBytes: 870400,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDossierFileTile({
    required String title,
    required String fileName,
    required String sizeFormatted,
    required String tag,
    required int sizeBytes,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.picture_as_pdf_outlined, color: OrbitColors.critical, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                Text('$fileName ($sizeFormatted) · $tag', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: () => _openFilePreview(fileName, sizeBytes, 'Academic submission record for $title.\nVerified by Faculty and CGS.'),
            icon: const Icon(Icons.visibility_outlined, size: 14),
            label: const Text('Inspect'),
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbitColors.blueHorizon,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMilestonesTimelineCard() {
    final isPreResearch = widget.candidateId == 'CGS-2024-9102' ||
        widget.currentStage.toLowerCase().contains('pre-research') ||
        widget.currentStage.toLowerCase().contains('nomination');

    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.history_edu_outlined, size: 18, color: OrbitColors.blueHorizon),
              const SizedBox(width: 8),
              Text('FORMAL MILESTONE & SUBMISSION HISTORY', style: OrbitTypography.tableHeader()),
            ],
          ),
          const SizedBox(height: 12),
          if (isPreResearch) ...[
            _buildMilestoneItem(
              code: 'PGR01',
              name: 'Supervisory Nomination & Research Topic Approval',
              status: 'In Progress / Action Required',
              date: '1 September 2026',
              remarks: 'Candidate eligible to browse eligible doctoral supervisors and submit PGR01.',
              variant: OrbitBadgeVariant.warning,
              isLast: true,
            ),
          ] else ...[
            _buildMilestoneItem(
              code: 'PGR01',
              name: 'Supervisory Nomination & Research Topic Approval',
              status: 'Approved & Certified',
              date: '14 June 2023',
              remarks: 'Prof. Hamzah & Dr. Noraini endorsed. Approved by Postgraduate Committee.',
              variant: OrbitBadgeVariant.success,
            ),
            _buildMilestoneItem(
              code: 'PGR03 (S2)',
              name: 'Biannual Semester 2 Progress Evaluation',
              status: 'Satisfactory (Grade A)',
              date: '15 January 2024',
              remarks: 'Supervisors noted solid progress across literature review and methodology.',
              variant: OrbitBadgeVariant.success,
            ),
            _buildMilestoneItem(
              code: 'PGR12-1',
              name: 'Notice of Intention for Proposal Defence',
              status: 'In Preparation / Active',
              date: '18 September 2026',
              remarks: 'Candidate preparing Chapters 1-3 for formal submission. Turnitin exempt for Proposal Defence.',
              variant: OrbitBadgeVariant.primary,
              isLast: true,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMilestoneItem({
    required String code,
    required String name,
    required String status,
    required String date,
    required String remarks,
    required OrbitBadgeVariant variant,
    bool isLast = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
              borderRadius: OrbitSpacing.borderRadiusSm,
            ),
            child: Text(
              code,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11, color: OrbitColors.blueHorizon),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    OrbitBadge(label: status, variant: variant),
                  ],
                ),
                const SizedBox(height: 2),
                Text('Date: $date · $remarks', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStaffActionHub() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.admin_panel_settings_outlined, size: 18, color: OrbitColors.blueHorizon),
              const SizedBox(width: 8),
              Text('STAFF & ADMINISTRATIVE ACTION HUB', style: OrbitTypography.tableHeader()),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                key: const Key('admin_360_export_record_button'),
                onPressed: _exportCandidateRecord,
                icon: const Icon(Icons.download_rounded, size: 16),
                label: const Text('Export Candidate 360 Record'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.blueHorizon,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Supervisory monitoring notes recorded in CGS candidate audit trail.'),
                      backgroundColor: OrbitColors.success,
                    ),
                  );
                },
                icon: const Icon(Icons.note_add_outlined, size: 16),
                label: const Text('Record Audit Note'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: OrbitColors.blueHorizon,
                  side: const BorderSide(color: OrbitColors.blueHorizon),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
