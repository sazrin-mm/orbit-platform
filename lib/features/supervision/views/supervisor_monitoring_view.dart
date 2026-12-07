import 'package:flutter/material.dart';
import 'widgets/synthetic_supervision_panel.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../applications/view_models/applications_view_model.dart';

/// Institutional Supervisor Monitoring Dashboard for OUMGC Manager and Officers.
///
/// Administrative command centre to monitor university-wide supervisor workloads,
/// active supervisees, milestone progression, SLA compliance, and intervention alerts.
class SupervisorMonitoringView extends StatefulWidget {
  const SupervisorMonitoringView({
    super.key,
    required this.viewModel,
    this.syntheticSupervision,
    this.onNavigateBack,
    this.onNavigateToRoute,
  });

  final ApplicationsViewModel viewModel;
  final SyntheticSupervisionSession? syntheticSupervision;
  final VoidCallback? onNavigateBack;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<SupervisorMonitoringView> createState() => _SupervisorMonitoringViewState();
}

class _SupervisorMonitoringViewState extends State<SupervisorMonitoringView> {
  String _selectedFaculty = 'All Faculties';
  String _searchQuery = '';
  String _workloadFilter = 'All'; // All, Overdue Meeting, Intervention Alert

  final List<Map<String, dynamic>> _supervisorsData = [
    {
      'id': 'prof_hamzah',
      'name': 'Prof. Dr. Hamzah Ibrahim',
      'rank': 'Professor',
      'faculty': 'Faculty of Education (FoE)',
      'capacityLimit': 50,
      'activeMain': 6,
      'activeCo': 0,
      'email': 'hamzah_ibrahim@oum.edu.my',
      'phone': '+6012-211 4981',
      'supervisees': [
        {
          'id': 'CGS-2022-7712',
          'name': 'Siti Hajar binti Mansor',
          'phone': '+6012-850 6141',
          'email': 'sitihajar@oum.edu.my',
          'coSupervisor': 'Assoc. Prof. Dr. Noraini Ahmad',
          'programme': 'Doctor of Philosophy (Education) (PhD EDU)',
          'stage': 'Pre-Viva Examination',
          'progress': 85,
          'daysSinceMeeting': 12,
          'hasInterventionAlert': false,
        },
        {
          'id': 'CGS-2023-8819',
          'name': 'Ahmad Razak Bin Ismail',
          'phone': '+6017-334 8819',
          'email': 'ahmad.razak@oum.edu.my',
          'coSupervisor': 'Assoc. Prof. Dr. Noraini Ahmad',
          'programme': 'Doctor of Philosophy (Education) (PhD EDU)',
          'stage': 'Proposal Defence Preparation',
          'progress': 65,
          'daysSinceMeeting': 8,
          'hasInterventionAlert': false,
        },
        {
          'id': 'CAND-8804',
          'name': 'Chong Mei Ling',
          'phone': '+6011-911 1110',
          'email': 'chongmeiling@oum.edu.my',
          'coSupervisor': 'Assoc. Prof. Dr. Noraini Ahmad',
          'programme': 'Doctor of Philosophy (Science) (PhD SC)',
          'stage': 'Data Collection / Fieldwork',
          'progress': 45,
          'daysSinceMeeting': 28,
          'hasInterventionAlert': false,
        },
        {
          'id': 'CGS00549611',
          'name': 'Edwin Soo Kim Seng',
          'phone': '+6012-349 8812',
          'email': 'edwin.soo@oum.edu.my',
          'coSupervisor': 'Assoc. Prof. Dr. Noraini Ahmad',
          'programme': 'Doctor of Philosophy (Education) (PhD EDU)',
          'stage': 'Proposal Defence Preparation',
          'progress': 65,
          'daysSinceMeeting': 14,
          'hasInterventionAlert': false,
        },
        {
          'id': 'CGS-2022-4412',
          'name': 'Priya Subramaniam',
          'phone': '+6012-987 6543',
          'email': 'priya.subramaniam@oum.edu.my',
          'coSupervisor': 'Assoc. Prof. Dr. Noraini Ahmad',
          'programme': 'Doctor of Philosophy (Education) (PhD EDU)',
          'stage': 'Proposal Defence Preparation',
          'progress': 60,
          'daysSinceMeeting': 18,
          'hasInterventionAlert': false,
        },
        {
          'id': 'CAND-8830',
          'name': 'Zulfaqar bin Osman',
          'phone': '+6012-998 1234',
          'email': 'zulfaqar.osman@oum.edu.my',
          'coSupervisor': 'Assoc. Prof. Dr. Noraini Ahmad',
          'programme': 'Doctor of Philosophy (Education) (PhD EDU)',
          'stage': 'Proposal Stage',
          'progress': 40,
          'daysSinceMeeting': 9,
          'hasInterventionAlert': false,
        },
      ],
    },
    {
      'id': 'prof_ahmad_zaidi',
      'name': 'Prof. Dr. Ahmad Zaidi',
      'rank': 'Professor',
      'faculty': 'Faculty of Business and Management (FBM)',
      'capacityLimit': 50,
      'activeMain': 5,
      'activeCo': 0,
      'email': 'ahmad_zaidi@oum.edu.my',
      'phone': '+6013-228 1092',
      'supervisees': [
        {
          'id': 'CGS-2026-PROP',
          'name': 'Sazrin bin Mohd',
          'phone': '+6012-384 1092',
          'email': 'sazrin@oum.edu.my',
          'coSupervisor': 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
          'programme': 'Doctor of Business Administration (DBA)',
          'stage': 'Proposal Defence Verified (PGR12-1)',
          'progress': 50,
          'daysSinceMeeting': 3,
          'hasInterventionAlert': false,
        },
        {
          'id': 'CAND-8809',
          'name': 'Kavitha a/p Rajan',
          'phone': '+6012-880 9412',
          'email': 'kavitha.rajan@oum.edu.my',
          'coSupervisor': 'Dr. Abdul Mutalib bin Mohamed Azim',
          'programme': 'Doctor of Philosophy (Business Administration) (PhD BA)',
          'stage': 'Proposal Defence Preparation',
          'progress': 35,
          'daysSinceMeeting': 48,
          'hasInterventionAlert': true,
          'alertReason': 'No supervision log recorded for > 45 days. Contact required under Clause 7.2.',
        },
        {
          'id': 'CGS-2021-3904',
          'name': 'David Tan Wei Lun',
          'phone': '+6017-810 9091',
          'email': 'davidtan@oum.edu.my',
          'coSupervisor': 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
          'programme': 'Doctor of Business Administration (DBA)',
          'stage': 'Research & Fieldwork',
          'progress': 60,
          'daysSinceMeeting': 14,
          'hasInterventionAlert': false,
        },
        {
          'id': 'CAND-8823',
          'name': 'Siti Sarah binti Wan',
          'phone': '+6019-860 9140',
          'email': 'sitisarah.wan@oum.edu.my',
          'coSupervisor': 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
          'programme': 'Doctor of Philosophy (Business Administration) (PhD BA)',
          'stage': 'Research & Fieldwork',
          'progress': 55,
          'daysSinceMeeting': 10,
          'hasInterventionAlert': false,
        },
        {
          'id': 'CAND-8834',
          'name': 'Ahmad Faizal bin Rashid',
          'phone': '+6012-776 5432',
          'email': 'faizal.rashid@oum.edu.my',
          'coSupervisor': 'Dr. Abdul Mutalib bin Mohamed Azim',
          'programme': 'Doctor of Business Administration (DBA)',
          'stage': 'Research & Fieldwork',
          'progress': 50,
          'daysSinceMeeting': 16,
          'hasInterventionAlert': false,
        },
      ],
    },
    {
      'id': 'prof_david_wong',
      'name': 'Prof. Dr. David Wong',
      'rank': 'Professor',
      'faculty': 'Faculty of Computing and Analytics (FCA)',
      'capacityLimit': 50,
      'activeMain': 4,
      'activeCo': 0,
      'email': 'dwong@oum.edu.my',
      'phone': '+6012-998 3412',
      'supervisees': [
        {
          'id': 'CAND-8813',
          'name': 'Tan Siew Ling',
          'phone': '+6011-881 3321',
          'email': 'siewling@oum.edu.my',
          'coSupervisor': 'Dr. Salimah binti Omar',
          'programme': 'Doctor of Philosophy (Information Technology) (PhD IT)',
          'stage': 'Proposal Defence Preparation',
          'progress': 30,
          'daysSinceMeeting': 22,
          'hasInterventionAlert': true,
          'alertReason': 'PhD policy requires 3 external assessor nominations (found 2). Action required.',
        },
        {
          'id': 'CAND-8822',
          'name': 'Harun bin Mat',
          'phone': '+6012-771 9021',
          'email': 'harun.mat@oum.edu.my',
          'coSupervisor': 'Assoc. Prof. Dr. Harun bin Ahmad',
          'programme': 'Doctor of Philosophy (Information Technology) (PhD IT)',
          'stage': 'Proposal Defence Preparation',
          'progress': 40,
          'daysSinceMeeting': 16,
          'hasInterventionAlert': false,
        },
        {
          'id': 'CAND-8839',
          'name': 'Mohd Hafiz bin Yusof',
          'phone': '+6016-830 4190',
          'email': 'hafiz.yusof@oum.edu.my',
          'coSupervisor': 'Assoc. Prof. Dr. Harun bin Ahmad',
          'programme': 'Doctor of Philosophy (Information Technology) (PhD IT)',
          'stage': 'Post-Proposal Defence Correction',
          'progress': 90,
          'daysSinceMeeting': 12,
          'hasInterventionAlert': false,
        },
        {
          'id': 'CAND-8833',
          'name': 'Devi a/p Murugan',
          'phone': '+6014-998 7654',
          'email': 'devi.murugan@oum.edu.my',
          'coSupervisor': 'Dr. Salimah binti Omar',
          'programme': 'Doctor of Philosophy (Information Technology) (PhD IT)',
          'stage': 'Proposal Defence Preparation',
          'progress': 35,
          'daysSinceMeeting': 15,
          'hasInterventionAlert': false,
        },
      ],
    },
    {
      'id': 'assoc_prof_mahani',
      'name': 'Assoc. Prof. Dr. Mahani binti Abdul Malik',
      'rank': 'Associate Professor',
      'faculty': 'Faculty of Education (FoE)',
      'capacityLimit': 45,
      'activeMain': 2,
      'activeCo': 2,
      'email': 'mahani_malik@oum.edu.my',
      'phone': '+6012-334 5566',
      'supervisees': [
        {
          'id': 'CAND-8802',
          'name': 'Tan Wei Ming',
          'phone': '+6016-880 2311',
          'email': 'tanweiming@oum.edu.my',
          'coSupervisor': 'Assoc. Prof. Dr. Noraini Ahmad',
          'programme': 'Doctor of Education (EdD)',
          'stage': 'Viva Voce (PGR12-2)',
          'progress': 92,
          'daysSinceMeeting': 5,
          'hasInterventionAlert': false,
        },
        {
          'id': 'CAND-8831',
          'name': 'Fatimah binti Hassan',
          'phone': '+6012-441 9081',
          'email': 'fatimah.hassan@oum.edu.my',
          'coSupervisor': 'Assoc. Prof. Dr. Noraini Ahmad',
          'programme': 'Doctor of Philosophy (Education) (PhD EDU)',
          'stage': 'Proposal Defence Preparation',
          'progress': 50,
          'daysSinceMeeting': 14,
          'hasInterventionAlert': false,
        },
      ],
    },
    {
      'id': 'dr_abdul_mutalib',
      'name': 'Dr. Abdul Mutalib bin Mohamed Azim',
      'rank': 'Senior Lecturer',
      'faculty': 'Faculty of Business and Management (FBM)',
      'capacityLimit': 30,
      'activeMain': 3,
      'activeCo': 2,
      'email': 'abdul_mutalib@oum.edu.my',
      'phone': '+6019-214 7889',
      'supervisees': [
        {
          'id': 'CGS04687429',
          'name': 'CHAN KONG LOONG @ CHAN MATHIVANAN',
          'phone': '+6012-760 1010',
          'email': 'chankongloong@oum.edu.my',
          'coSupervisor': 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
          'programme': 'Doctor of Business Administration (DBA)',
          'stage': 'Viva Voce (PGR12-2)',
          'progress': 88,
          'daysSinceMeeting': 9,
          'hasInterventionAlert': false,
        },
        {
          'id': 'CGS02193629',
          'name': 'Ramesh A/L Surianarayanan',
          'phone': '+6012-339 1827',
          'email': 'ramesh.s@oum.edu.my',
          'coSupervisor': 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
          'programme': 'Doctor of Business Administration (DBA)',
          'stage': 'Proposal Defence Preparation',
          'progress': 40,
          'daysSinceMeeting': 16,
          'hasInterventionAlert': false,
        },
        {
          'id': 'CAND-8832',
          'name': 'Lim Chee Seng',
          'phone': '+6012-554 9900',
          'email': 'limcheeseng@oum.edu.my',
          'coSupervisor': 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
          'programme': 'Doctor of Business Administration (DBA)',
          'stage': 'Viva Voce (PGR12-2)',
          'progress': 85,
          'daysSinceMeeting': 11,
          'hasInterventionAlert': false,
        },
      ],
    },
    {
      'id': 'dr_chiam_chooi_chea',
      'name': 'Dr. Chiam Chooi Chea',
      'rank': 'Senior Lecturer',
      'faculty': 'Faculty of Business and Management (FBM)',
      'capacityLimit': 30,
      'activeMain': 2,
      'activeCo': 0,
      'email': 'chiam_cc@oum.edu.my',
      'phone': '+6012-345 6789',
      'supervisees': [
        {
          'id': 'CGS03471529',
          'name': 'CHEW YEE KING',
          'phone': '+6013-630 7030',
          'email': 'chewyeeking@oum.edu.my',
          'coSupervisor': 'Assoc. Prof. Dr. Harun bin Ahmad',
          'programme': 'Doctor of Business Administration (DBA)',
          'stage': 'Research & Fieldwork',
          'progress': 55,
          'daysSinceMeeting': 14,
          'hasInterventionAlert': false,
        },
        {
          'id': 'CGS-2024-0021',
          'name': 'Mohd Faiz Bin Shahril',
          'phone': '+6017-332 1109',
          'email': 'faiz.shahril@oum.edu.my',
          'coSupervisor': 'Assoc. Prof. Dr. Harun bin Ahmad',
          'programme': 'Doctor of Philosophy (Information Technology) (PhD IT)',
          'stage': 'Supervisor Nomination Staged',
          'progress': 20,
          'daysSinceMeeting': 6,
          'hasInterventionAlert': false,
        },
      ],
    },
    {
      'id': 'assoc_prof_harun',
      'name': 'Assoc. Prof. Dr. Harun bin Ahmad',
      'rank': 'Associate Professor',
      'faculty': 'Faculty of Technology & Applied Sciences (FTAS)',
      'capacityLimit': 45,
      'activeMain': 3,
      'activeCo': 4,
      'email': 'harun_ahmad@oum.edu.my',
      'phone': '+6019-332 7711',
      'supervisees': [
        {
          'id': 'CAND-8812',
          'name': 'Syed Farhan bin Syed Ali',
          'phone': '+6013-881 2901',
          'email': 'syedfarhan@oum.edu.my',
          'coSupervisor': 'Dr. Wendy Lim',
          'programme': 'Doctor of Philosophy (Science) (PhD SC)',
          'stage': 'Supervisor Nomination Staged',
          'progress': 20,
          'daysSinceMeeting': 7,
          'hasInterventionAlert': false,
        },
        {
          'id': 'CGS-2024-5519',
          'name': 'Mariam binti Abdul Rahman',
          'phone': '+6019-830 5191',
          'email': 'mariam.rahman@oum.edu.my',
          'coSupervisor': 'Dr. Wendy Lim',
          'programme': 'Doctor of Nursing (DN)',
          'stage': 'Proposal Defence Preparation',
          'progress': 45,
          'daysSinceMeeting': 15,
          'hasInterventionAlert': false,
        },
        {
          'id': 'CAND-8837',
          'name': 'Nurul Ain binti Hassan',
          'phone': '+6017-882 1092',
          'email': 'nurulain.hassan@oum.edu.my',
          'coSupervisor': 'Dr. Salimah binti Omar',
          'programme': 'Doctor of Philosophy (Information Technology) (PhD IT)',
          'stage': 'Proposal Defence Preparation',
          'progress': 45,
          'daysSinceMeeting': 12,
          'hasInterventionAlert': false,
        },
      ],
    },
    {
      'id': 'assoc_prof_hamidah',
      'name': 'Assoc. Prof. Dr. Hamidah binti Mat',
      'rank': 'Associate Professor',
      'faculty': 'Faculty of Social Sciences and Humanities (FSSH)',
      'capacityLimit': 45,
      'activeMain': 2,
      'activeCo': 0,
      'email': 'hamidah_mat@oum.edu.my',
      'phone': '+6019-554 1122',
      'supervisees': [
        {
          'id': 'CAND-8850',
          'name': 'Norhaslinda binti Ramli',
          'phone': '+6017-711 1901',
          'email': 'norhaslinda@oum.edu.my',
          'coSupervisor': 'Dr. Kamaruddin Yusof',
          'programme': 'Doctor of Philosophy (Arts) (PhD Arts)',
          'stage': 'Post-Viva Corrections',
          'progress': 90,
          'daysSinceMeeting': 8,
          'hasInterventionAlert': false,
        },
        {
          'id': 'CGS-2019-1104',
          'name': 'Azman bin Hashim',
          'phone': '+6013-730 8140',
          'email': 'azman.hashim@oum.edu.my',
          'coSupervisor': 'Dr. Kamaruddin Yusof',
          'programme': 'Doctor of Philosophy (Arts) (PhD Arts)',
          'stage': 'Thesis Manuscript Writing',
          'progress': 75,
          'daysSinceMeeting': 21,
          'hasInterventionAlert': false,
        },
      ],
    },
    {
      'id': 'dr_s_vighnarajah',
      'name': 'Dr. S. Vighnarajah',
      'rank': 'Senior Lecturer',
      'faculty': 'Faculty of Education (FoE)',
      'capacityLimit': 35,
      'activeMain': 2,
      'activeCo': 0,
      'email': 'vighnarajah@oum.edu.my',
      'phone': '+6012-667 8899',
      'supervisees': [
        {
          'id': 'CAND-8815',
          'name': 'Zainab binti Abu Bakar',
          'phone': '+6014-740 6081',
          'email': 'zainab.abubakar@oum.edu.my',
          'coSupervisor': 'Assoc. Prof. Dr. Mahani binti Abdul Malik',
          'programme': 'Doctor of Philosophy (Education) (PhD EDU)',
          'stage': 'Post-Viva Corrections',
          'progress': 92,
          'daysSinceMeeting': 10,
          'hasInterventionAlert': false,
        },
        {
          'id': 'CGS-2019-9012',
          'name': 'Nurul Huda Binti Razali',
          'phone': '+6013-901 2244',
          'email': 'nurul.huda@oum.edu.my',
          'coSupervisor': 'Assoc. Prof. Dr. Mahani binti Abdul Malik',
          'programme': 'Doctor of Philosophy (Education) (PhD EDU)',
          'stage': 'Pre-Viva Examination (PGR12-2)',
          'progress': 78,
          'daysSinceMeeting': 22,
          'hasInterventionAlert': false,
        },
      ],
    },
  ];

  void _openSendNoticeModal(Map<String, dynamic> supervisor, Map<String, dynamic> candidate) {
    showDialog(
      context: context,
      builder: (context) => _SupervisionNoticeModal(
        supervisorName: supervisor['name'],
        supervisorEmail: supervisor['email'],
        candidateName: candidate['name'],
        candidateId: candidate['id'],
        programme: candidate['programme'],
        daysSinceMeeting: candidate['daysSinceMeeting'],
        onSent: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Official Supervision Notice (Clause 7.2) successfully dispatched to ${supervisor['name']} for candidate ${candidate['name']}.',
              ),
              backgroundColor: OrbitColors.success,
            ),
          );
        },
      ),
    );
  }

  void _openChatWithSupervisorModal(Map<String, dynamic> supervisor) {
    showDialog(
      context: context,
      builder: (context) => _ChatWithSupervisorDialog(
        supervisorName: supervisor['name'],
        supervisorRank: supervisor['rank'],
        faculty: supervisor['faculty'],
        email: supervisor['email'],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.syntheticSupervision case final session?) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        child: SyntheticSupervisionPanel(
          session: session,
          surface: SupervisionSurface.monitoring,
          title: 'Supervision Monitoring',
        ),
      );
    }
    final filteredSupervisors = _supervisorsData.where((s) {
      if (_selectedFaculty != 'All Faculties' && !s['faculty'].toString().contains(_selectedFaculty)) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final name = s['name'].toString().toLowerCase();
        final email = s['email'].toString().toLowerCase();
        final supervisees = (s['supervisees'] as List)
            .map((sup) => '${sup['name']} ${sup['coSupervisor'] ?? ''}'.toLowerCase())
            .join(' ');
        if (!name.contains(q) && !email.contains(q) && !supervisees.contains(q)) {
          return false;
        }
      }
      if (_workloadFilter == 'Overdue Meeting') {
        final hasOverdue = (s['supervisees'] as List).any((sup) => sup['daysSinceMeeting'] > 30);
        if (!hasOverdue) return false;
      } else if (_workloadFilter == 'Intervention Alert') {
        final hasAlert = (s['supervisees'] as List).any((sup) => sup['hasInterventionAlert'] == true);
        if (!hasAlert) return false;
      }
      return true;
    }).toList();

    final totalSupervisors = _supervisorsData.length;
    final totalActiveSupervisees = _supervisorsData.fold<int>(
      0,
      (sum, s) => sum + (s['activeMain'] as int),
    );
    final interventionCount = _supervisorsData.fold<int>(
      0,
      (sum, s) => sum + (s['supervisees'] as List).where((sup) => sup['hasInterventionAlert'] == true).length,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(OrbitSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: OrbitColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.supervisor_account_rounded, size: 30, color: OrbitColors.primary),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Postgraduate Supervision Monitoring Centre',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                            ),
                            const SizedBox(width: 10),
                            const OrbitBadge(label: 'OUMGC COMMAND CENTRE', variant: OrbitBadgeVariant.secondary),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Monitor university-wide supervision capacity, candidate milestone progression, supervision logs, and SLA compliance.',
                          style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // 3 Stat Cards
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    title: 'Total Appointed Supervisors',
                    value: '$totalSupervisors',
                    subtitle: 'Across 5 OUM Faculties',
                    color: OrbitColors.primary,
                    icon: Icons.badge_outlined,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildMetricCard(
                    title: 'Active Supervisees',
                    value: '$totalActiveSupervisees',
                    subtitle: 'Main & Co-Supervisors',
                    color: OrbitColors.success,
                    icon: Icons.school_outlined,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildMetricCard(
                    title: 'Cases Requiring Intervention',
                    value: '$interventionCount',
                    subtitle: 'Meeting reminders & Clause 7.2 notices',
                    color: interventionCount > 0 ? const Color(0xFFDC2626) : Colors.grey,
                    icon: Icons.warning_amber_rounded,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Filter Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: 'Search supervisor name, candidate name, or email...',
                        prefixIcon: Icon(Icons.search, size: 20, color: Color(0xFF94A3B8)),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                      onChanged: (val) => setState(() => _searchQuery = val),
                    ),
                  ),
                  const SizedBox(width: 16),
                  DropdownButton<String>(
                    value: _selectedFaculty,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: 'All Faculties', child: Text('All Faculties')),
                      DropdownMenuItem(value: 'FBM', child: Text('FBM (Business & Management)')),
                      DropdownMenuItem(value: 'FTAS', child: Text('FTAS (Tech & Applied Sci)')),
                      DropdownMenuItem(value: 'FoE', child: Text('FoE (Education)')),
                      DropdownMenuItem(value: 'FSSH', child: Text('FSSH (Social Sci & Humanities)')),
                      DropdownMenuItem(value: 'FCA', child: Text('FCA (Computing & Analytics)')),
                    ],
                    onChanged: (val) => setState(() => _selectedFaculty = val ?? 'All Faculties'),
                  ),
                  const SizedBox(width: 16),
                  DropdownButton<String>(
                    value: _workloadFilter,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: 'All', child: Text('All Statuses')),
                      DropdownMenuItem(value: 'Overdue Meeting', child: Text('Meeting Overdue (>30 Days)')),
                      DropdownMenuItem(value: 'Intervention Alert', child: Text('Intervention Required')),
                    ],
                    onChanged: (val) => setState(() => _workloadFilter = val ?? 'All'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Supervisor List Cards
            ...filteredSupervisors.map((s) {
              final supName = s['name'].toString();
              final mainSupervisees = (s['supervisees'] as List).map<Map<String, dynamic>>((sup) {
                return {
                  ...Map<String, dynamic>.from(sup as Map),
                  'supervisoryRole': 'Main SV',
                  'mainSupervisor': supName,
                };
              }).toList();

              final coSupervisees = <Map<String, dynamic>>[];
              for (final otherSup in _supervisorsData) {
                if (otherSup['id'] == s['id']) continue;
                final otherMainName = otherSup['name'].toString();
                for (final rawCand in (otherSup['supervisees'] as List)) {
                  final cand = Map<String, dynamic>.from(rawCand as Map);
                  if (cand['coSupervisor']?.toString().toLowerCase() == supName.toLowerCase()) {
                    coSupervisees.add({
                      ...cand,
                      'supervisoryRole': 'Co-SV',
                      'mainSupervisor': otherMainName,
                    });
                  }
                }
              }

              final supervisees = <Map<String, dynamic>>[...mainSupervisees, ...coSupervisees];
              final hasAlert = supervisees.any((sup) => sup['hasInterventionAlert'] == true);
              final activeCount = (s['activeMain'] as int) + (s['activeCo'] as int);
              final remainingQuota = (s['capacityLimit'] as int) - activeCount;

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: hasAlert ? const Color(0xFFFCA5A5) : const Color(0xFFE2E8F0),
                    width: hasAlert ? 1.5 : 1.0,
                  ),
                ),
                child: ExpansionTile(
                  initiallyExpanded: true,
                  title: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: OrbitColors.primary.withValues(alpha: 0.1),
                        child: Text(
                          s['rank'].toString().contains('Prof') ? 'PD' : 'AP',
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: OrbitColors.primary),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        s['name'],
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F2A4A)),
                      ),
                      const SizedBox(width: 8),
                      OrbitBadge(
                        label: s['rank'],
                        variant: s['rank'] == 'Professor' ? OrbitBadgeVariant.primary : OrbitBadgeVariant.secondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${s['faculty']}${s['email'] != null ? ' • ${s['email']}' : ''}${s['phone'] != null ? ' • ${s['phone']}' : ''}',
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      children: [
                        Text(
                          'Supervision Quota: $activeCount / ${s['capacityLimit']} active (${s['activeMain']} Main • ${s['activeCo']} Co-SV • $remainingQuota available)',
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                        ),
                        if (hasAlert) ...[
                          const SizedBox(width: 12),
                          const OrbitBadge(label: 'INTERVENTION REQUIRED', variant: OrbitBadgeVariant.warning),
                        ],
                      ],
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF1F5F9),
                          foregroundColor: OrbitColors.primary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        icon: const Icon(Icons.chat_bubble_outline, size: 14),
                        label: const Text('Chat with Supervisor', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        onPressed: () => _openChatWithSupervisorModal(s),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.expand_more),
                    ],
                  ),
                  children: [
                    const Divider(height: 1),
                    if (supervisees.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No active candidates currently supervised.', style: TextStyle(color: Color(0xFF64748B), fontStyle: FontStyle.italic)),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('List of Supervised Candidates:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A))),
                            const SizedBox(height: 10),
                            Table(
                              columnWidths: const {
                                0: FlexColumnWidth(1.1), // ID
                                1: FlexColumnWidth(1.8), // Name
                                2: FlexColumnWidth(1.8), // Co-Supervisor
                                3: FlexColumnWidth(1.8), // Programme
                                4: FlexColumnWidth(1.6), // Current Stage
                                5: FlexColumnWidth(1.3), // Progress %
                                6: FlexColumnWidth(1.2), // Last Meeting
                                7: FlexColumnWidth(1.5), // Action
                              },
                              children: [
                                const TableRow(
                                  decoration: BoxDecoration(color: Color(0xFFF8FAFC)),
                                  children: [
                                    Padding(padding: EdgeInsets.all(8), child: Text('Candidate ID', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                                    Padding(padding: EdgeInsets.all(8), child: Text('Candidate Name', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                                    Padding(padding: EdgeInsets.all(8), child: Text('Role & Committee Partner', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                                    Padding(padding: EdgeInsets.all(8), child: Text('Programme', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                                    Padding(padding: EdgeInsets.all(8), child: Text('Current Stage', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                                    Padding(padding: EdgeInsets.all(8), child: Text('Progress (%)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                                    Padding(padding: EdgeInsets.all(8), child: Text('Last Meeting', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                                    Padding(padding: EdgeInsets.all(8), child: Text('Actions', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                                  ],
                                ),
                                ...supervisees.map((sup) {
                                  final prog = sup['progress'] as int? ?? 50;
                                  final isCoRole = sup['supervisoryRole'] == 'Co-SV';
                                  final partnerLabel = isCoRole
                                      ? 'Main SV: ${sup['mainSupervisor'] ?? '—'}'
                                      : 'Co-SV: ${sup['coSupervisor'] ?? '—'}';
                                  return TableRow(
                                    children: [
                                      Padding(padding: const EdgeInsets.all(8), child: Text(sup['id'], style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5))),
                                      Padding(
                                        padding: const EdgeInsets.all(8),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(sup['name'], style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                                            if (sup['phone'] != null || sup['email'] != null)
                                              Text(
                                                '${sup['phone'] ?? ''}${sup['email'] != null ? ' • ${sup['email']}' : ''}',
                                                style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
                                              ),
                                          ],
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(8),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: isCoRole ? const Color(0xFFEDE9FE) : const Color(0xFFDBEAFE),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                isCoRole ? 'Co-Supervisor' : 'Main Supervisor',
                                                style: TextStyle(
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: isCoRole ? const Color(0xFF6D28D9) : const Color(0xFF1D4ED8),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              partnerLabel,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF0F2A4A),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Padding(padding: const EdgeInsets.all(8), child: Text(sup['programme'], style: const TextStyle(fontSize: 11.5))),
                                      Padding(padding: const EdgeInsets.all(8), child: Text(sup['stage'], style: const TextStyle(fontSize: 11.5, color: Color(0xFF0F766E)))),
                                      Padding(
                                        padding: const EdgeInsets.all(8),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text('$prog%', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
                                            const SizedBox(height: 3),
                                            ClipRRect(
                                              borderRadius: BorderRadius.circular(4),
                                              child: LinearProgressIndicator(
                                                value: prog / 100.0,
                                                minHeight: 5,
                                                backgroundColor: Colors.grey.shade200,
                                                valueColor: AlwaysStoppedAnimation<Color>(
                                                  prog >= 75 ? OrbitColors.success : (prog >= 40 ? OrbitColors.primary : OrbitColors.warning),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(8),
                                        child: Text(
                                          '${sup['daysSinceMeeting']} days ago',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: sup['daysSinceMeeting'] > 30 ? const Color(0xFFDC2626) : const Color(0xFF166534),
                                            fontWeight: sup['daysSinceMeeting'] > 30 ? FontWeight.bold : FontWeight.normal,
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(4),
                                        child: OutlinedButton(
                                          style: OutlinedButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            visualDensity: VisualDensity.compact,
                                          ),
                                          onPressed: () => _openSendNoticeModal(s, sup),
                                          child: const Text('Send Notice', style: TextStyle(fontSize: 11)),
                                        ),
                                      ),
                                    ],
                                  );
                                }),
                              ],
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
                Text(subtitle, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Official Notice Modal derived from OUM Postgraduate Supervision Operational Policy — Clause 7.2.
class _SupervisionNoticeModal extends StatefulWidget {
  const _SupervisionNoticeModal({
    required this.supervisorName,
    required this.supervisorEmail,
    required this.candidateName,
    required this.candidateId,
    required this.programme,
    required this.daysSinceMeeting,
    required this.onSent,
  });

  final String supervisorName;
  final String supervisorEmail;
  final String candidateName;
  final String candidateId;
  final String programme;
  final int daysSinceMeeting;
  final VoidCallback onSent;

  @override
  State<_SupervisionNoticeModal> createState() => _SupervisionNoticeModalState();
}

class _SupervisionNoticeModalState extends State<_SupervisionNoticeModal> {
  bool _sendEmail = true;
  bool _sendPush = true;
  bool _logTo360 = true;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 680),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626), size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Supervision Progress Compliance Notice',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Derived from OUM Postgraduate Supervision Operational Policy — Clause 7.2',
                          style: TextStyle(fontSize: 12, color: OrbitColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const Divider(height: 24),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline, color: Color(0xFFDC2626), size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Intervention Trigger: Last supervision interaction for ${widget.candidateName} was recorded ${widget.daysSinceMeeting} days ago, exceeding the 30-day institutional SLA limit.',
                                style: const TextStyle(fontSize: 12, color: Color(0xFF991B1B), fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Official Notification Template (Clause 7.2):',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Subject: NOTICE OF SUPERVISORY MEETING & PROGRESS COMPLIANCE — ${widget.candidateName.toUpperCase()} (${widget.candidateId})',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Dear ${widget.supervisorName},\n\n'
                              'Pursuant to the OUM Postgraduate Supervision Operational Policy (Clause 7.2 — Supervision Frequency & Active Progress Monitoring), supervisors are required to maintain structured consultations with candidates at least once every calendar month.\n\n'
                              'Our monitoring records indicate that no supervision log or milestone progress update has been registered for:\n'
                              '• Candidate: ${widget.candidateName} (${widget.candidateId})\n'
                              '• Programme: ${widget.programme}\n'
                              '• Last Recorded Consultation: ${widget.daysSinceMeeting} days ago\n\n'
                              'You are kindly requested to schedule a supervision meeting within five (5) working days and submit the consultation record via your Supervisor Workspace in ORBIT.\n\n'
                              'Sincerely,\nOUM Graduate Centre (OUMGC)\nOpen University Malaysia',
                              style: const TextStyle(fontSize: 11.5, height: 1.45, color: Color(0xFF1E293B)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      CheckboxListTile(
                        value: _sendEmail,
                        onChanged: (v) => setState(() => _sendEmail = v ?? true),
                        title: Text('Dispatch email to supervisor (${widget.supervisorEmail})', style: const TextStyle(fontSize: 12.5)),
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                      CheckboxListTile(
                        value: _sendPush,
                        onChanged: (v) => setState(() => _sendPush = v ?? true),
                        title: const Text('Send instant push notification to supervisor mobile & portal', style: TextStyle(fontSize: 12.5)),
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                      CheckboxListTile(
                        value: _logTo360,
                        onChanged: (v) => setState(() => _logTo360 = v ?? true),
                        title: const Text('Record compliance notice in Candidate 360 governance audit trail', style: TextStyle(fontSize: 12.5)),
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: const Text('Dispatch Official Notice'),
                    onPressed: () {
                      widget.onSent();
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// In-Platform Chat Modal for Direct Communication with Supervisor.
class _ChatWithSupervisorDialog extends StatefulWidget {
  const _ChatWithSupervisorDialog({
    required this.supervisorName,
    required this.supervisorRank,
    required this.faculty,
    required this.email,
  });

  final String supervisorName;
  final String supervisorRank;
  final String faculty;
  final String email;

  @override
  State<_ChatWithSupervisorDialog> createState() => _ChatWithSupervisorDialogState();
}

class _ChatWithSupervisorDialogState extends State<_ChatWithSupervisorDialog> {
  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, String>> _messages = [
    {
      'sender': 'OUMGC Officer',
      'text': 'Dear Professor, we noticed the supervision meeting log for candidate Kavitha has not been updated recently. Could you advise on her progress?',
      'time': '10:15 AM',
      'isMe': 'true',
    },
    {
      'sender': 'Supervisor',
      'text': 'Greetings. We conducted an online briefing on Sunday. She is currently revising Chapter 3 questionnaire instrumentation. I will log the session today.',
      'time': '10:32 AM',
      'isMe': 'false',
    },
  ];

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _messages.add({
        'sender': 'OUMGC Officer',
        'text': text,
        'time': 'Just now',
        'isMe': 'true',
      });
      _messageController.clear();
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 600),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: OrbitColors.primary,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    child: const Icon(Icons.person, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.supervisorName,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        Text(
                          '${widget.supervisorRank} • ${widget.faculty}',
                          style: TextStyle(fontSize: 11.5, color: Colors.white.withValues(alpha: 0.85)),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _messages.length,
                itemBuilder: (context, idx) {
                  final msg = _messages[idx];
                  final isMe = msg['isMe'] == 'true';
                  return Align(
                    alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      constraints: const BoxConstraints(maxWidth: 420),
                      decoration: BoxDecoration(
                        color: isMe ? OrbitColors.primary.withValues(alpha: 0.1) : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isMe ? OrbitColors.primary.withValues(alpha: 0.3) : Colors.grey.shade300,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                        children: [
                          Text(
                            msg['text']!,
                            style: const TextStyle(fontSize: 12.5, color: Color(0xFF0F172A), height: 1.4),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            msg['time']!,
                            style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: InputDecoration(
                        hintText: 'Type message to supervisor...',
                        hintStyle: TextStyle(fontSize: 12.5, color: Colors.grey.shade400),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: Colors.grey.shade300)),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.send_rounded, color: OrbitColors.primary),
                    onPressed: _sendMessage,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
