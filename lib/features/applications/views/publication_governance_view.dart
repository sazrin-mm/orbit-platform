import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_button.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../../shared/widgets/orbit_toast.dart';
import '../view_models/applications_view_model.dart';

/// Postgraduate Research Publications Governance View for Manager/Officers.
///
/// Implements graduation clearance checks adapted from Registrar's Circular 18/2020
/// (Requirements for Publication as Graduation Criterion for Postgraduate Programmes).
class PublicationGovernanceView extends StatefulWidget {
  const PublicationGovernanceView({
    super.key,
    required this.viewModel,
    this.onNavigateBack,
    this.onNavigateToRoute,
  });

  final ApplicationsViewModel viewModel;
  final VoidCallback? onNavigateBack;
  final void Function(String route)? onNavigateToRoute;

  @override
  State<PublicationGovernanceView> createState() => _PublicationGovernanceViewState();
}

class _PublicationGovernanceViewState extends State<PublicationGovernanceView> {
  String _selectedFaculty = 'All Faculties';
  String _selectedStatus = 'All Statuses';
  String _selectedYear = 'All Years';
  String _searchQuery = '';

  late List<Map<String, dynamic>> _publications;

  @override
  void initState() {
    super.initState();
    _publications = [
      {
        'id': 'PUB-2026-001',
        'candidateId': 'CAND-8802',
        'candidateName': 'Tan Wei Ming',
        'programme': 'Doctor of Education (EdD)',
        'faculty': 'Faculty of Education (FoE)',
        'title': 'Transformational Leadership in Open and Distance Learning: A Structural Equation Modelling Approach',
        'journal': 'International Review of Research in Open and Distributed Learning',
        'publisher': 'Athabasca University Press',
        'year': '2026',
        'volume': 'Vol. 27, No. 2, pp. 112-134',
        'indexing': 'Scopus (Q1) / WoS',
        'url': 'https://doi.org/10.19173/irrodl.v27i2.5489',
        'status': 'Verified by PD',
        'pdName': 'Assoc. Prof. Dr. Harvinder Kaur',
        'dateVerified': '14 Aug 2026',
        'fulfilsGraduation': true,
        'circularRequirement': 'EdD: 1 Peer-Reviewed Refereed Paper (Fulfilled)',
      },
      {
        'id': 'PUB-2026-002',
        'candidateId': 'CGS-2026-PROP',
        'candidateName': 'Sazrin bin Mohd',
        'programme': 'Doctor of Business Administration (DBA)',
        'faculty': 'Faculty of Business and Management (FBM)',
        'title': 'Maximizing Job Performance Among Public Sector Employees in Malaysia: The Mediating Role of Work Engagement',
        'journal': 'Asian Journal of Business and Accounting',
        'publisher': 'Universiti Malaya Press',
        'year': '2026',
        'volume': 'Vol. 19, No. 1, pp. 45-70',
        'indexing': 'Scopus (Q2) / MyCite',
        'url': 'https://doi.org/10.22452/ajba.vol19no1.3',
        'status': 'Verified by PD',
        'pdName': 'Dr. Nusrah binti Samat',
        'dateVerified': '28 Oct 2026',
        'fulfilsGraduation': true,
        'circularRequirement': 'DBA: 1 Refereed / Indexed Paper (Fulfilled)',
      },
      {
        'id': 'PUB-2026-003',
        'candidateId': 'CAND-8812',
        'candidateName': 'Syed Farhan bin Syed Ali',
        'programme': 'Doctor of Philosophy (Science)',
        'faculty': 'Faculty of Technology & Applied Sciences (FTAS)',
        'title': 'Federated Edge Learning Architectures for Privacy-Preserving Health IoT Sensor Networks',
        'journal': 'IEEE Internet of Things Journal',
        'publisher': 'IEEE',
        'year': '2025',
        'volume': 'Vol. 12, Issue 8, pp. 6721-6735',
        'indexing': 'Scopus (Q1) / WoS',
        'url': 'https://doi.org/10.1109/JIOT.2025.3289011',
        'status': 'Verified by PD',
        'pdName': 'Assoc. Prof. Dr. Harun bin Ahmad',
        'dateVerified': '22 Jan 2026',
        'fulfilsGraduation': true,
        'circularRequirement': 'PhD: 1 Scopus/WoS Paper (Fulfilled)',
      },
      {
        'id': 'PUB-2026-004',
        'candidateId': 'CAND-8837',
        'candidateName': 'Nurul Ain binti Hassan',
        'programme': 'Doctor of Philosophy (Information Technology)',
        'faculty': 'Faculty of Computing & Analytics (FCA)',
        'title': 'Zero-Trust Security Framework in Multi-Tenant Cloud Data Storage: A Comparative Empirical Study',
        'journal': 'Computers & Security',
        'publisher': 'Elsevier',
        'year': '2026',
        'volume': 'Vol. 140, 103752',
        'indexing': 'Scopus (Q1)',
        'url': 'https://doi.org/10.1016/j.cose.2026.103752',
        'status': 'Under Review by PD',
        'pdName': 'Prof. Dr. David Wong',
        'dateVerified': null,
        'fulfilsGraduation': true,
        'circularRequirement': 'PhD: 1 Scopus/WoS Paper (Pending PD Endorsement)',
      },
      {
        'id': 'PUB-2026-005',
        'candidateId': 'CAND-8850',
        'candidateName': 'Norhaslinda binti Ramli',
        'programme': 'Doctor of Philosophy (Arts)',
        'faculty': 'Faculty of Social Sciences and Humanities (FSSH)',
        'title': 'Digital Heritage Preservation and Malay Cultural Identity in the Era of Generative AI',
        'journal': 'Journal of Southeast Asian Studies',
        'publisher': 'Cambridge University Press',
        'year': '2025',
        'volume': 'Vol. 55, No. 3, pp. 410-432',
        'indexing': 'Scopus / WoS / ERA',
        'url': 'https://doi.org/10.1017/S002246342400031X',
        'status': 'Verified by PD',
        'pdName': 'Assoc. Prof. Dr. Hamidah binti Mat',
        'dateVerified': '10 Nov 2025',
        'fulfilsGraduation': true,
        'circularRequirement': 'PhD: 1 Scopus/WoS Paper (Fulfilled)',
      },
    ];
  }

  void _openSubmitPublicationModal() {
    final titleController = TextEditingController();
    final journalController = TextEditingController();
    final publisherController = TextEditingController();
    final yearController = TextEditingController(text: '2026');
    final volumeController = TextEditingController();
    final urlController = TextEditingController();
    String selectedCandidate = 'Sazrin bin Mohd (CGS-2026-PROP)';
    String selectedIndexing = 'Scopus (Q1) / WoS';

    final candidates = [
      'Sazrin bin Mohd (CGS-2026-PROP)',
      'Tan Wei Ming (CAND-8802)',
      'Ahmad Razak Bin Ismail (CGS-2021-4412)',
      'Syed Farhan bin Syed Ali (CAND-8812)',
      'Chong Mei Ling (CAND-8804)',
      'Harun bin Mat (CAND-8822)',
    ];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680, maxHeight: 720),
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
                          color: OrbitColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.post_add_rounded, color: OrbitColors.primary, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Submit Research Publication for Verification',
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              'Graduation Criterion Check pursuant to Registrar\'s Circular 18/2020',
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
                          const Text('Select Candidate:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: selectedCandidate,
                                isExpanded: true,
                                items: candidates.map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 13)))).toList(),
                                onChanged: (v) => setModalState(() => selectedCandidate = v!),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text('Article Title:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          TextField(
                            controller: titleController,
                            decoration: InputDecoration(
                              hintText: 'Enter full manuscript title...',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Journal Name:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 6),
                                    TextField(
                                      controller: journalController,
                                      decoration: InputDecoration(
                                        hintText: 'e.g. Asian Journal of Management',
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Indexing Status:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: Colors.grey.shade300),
                                      ),
                                      child: DropdownButtonHideUnderline(
                                        child: DropdownButton<String>(
                                          value: selectedIndexing,
                                          isExpanded: true,
                                          items: const [
                                            DropdownMenuItem(value: 'Scopus (Q1) / WoS', child: Text('Scopus (Q1)')),
                                            DropdownMenuItem(value: 'Scopus (Q2) / WoS', child: Text('Scopus (Q2)')),
                                            DropdownMenuItem(value: 'Scopus (Q3/Q4)', child: Text('Scopus (Q3/Q4)')),
                                            DropdownMenuItem(value: 'ERA / MyCite', child: Text('ERA / MyCite')),
                                            DropdownMenuItem(value: 'Peer-Reviewed Refereed', child: Text('Peer-Reviewed')),
                                          ],
                                          onChanged: (v) => setModalState(() => selectedIndexing = v!),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Publisher:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 6),
                                    TextField(
                                      controller: publisherController,
                                      decoration: InputDecoration(
                                        hintText: 'e.g. Universiti Malaya Press',
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Year & Volume:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 6),
                                    TextField(
                                      controller: volumeController,
                                      decoration: InputDecoration(
                                        hintText: 'e.g. Vol. 18, No. 2, pp. 1-25',
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Text('DOI / Public URL:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          TextField(
                            controller: urlController,
                            decoration: InputDecoration(
                              hintText: 'https://doi.org/10.xxxx/...',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0FDF4),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFF86EFAC)),
                            ),
                            child: Row(
                              children: const [
                                Icon(Icons.verified_outlined, color: Color(0xFF166534), size: 20),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Institutional Policy: Registrars Circular 18/2020 specifies that publication proofs are automatically routed to the Programme Director for formal clearance.',
                                    style: TextStyle(fontSize: 11.5, color: Color(0xFF166534)),
                                  ),
                                ),
                              ],
                            ),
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
                          backgroundColor: OrbitColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        ),
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: const Text('Submit for PD Verification'),
                        onPressed: () {
                          final name = selectedCandidate.split(' (').first;
                          final id = selectedCandidate.split(' (').last.replaceAll(')', '');
                          setState(() {
                            _publications.insert(0, {
                              'id': 'PUB-2026-${_publications.length + 1}',
                              'candidateId': id,
                              'candidateName': name,
                              'programme': 'Doctor of Business Administration (DBA)',
                              'faculty': 'Faculty of Business and Management (FBM)',
                              'title': titleController.text.trim().isNotEmpty ? titleController.text.trim() : 'Empirical Research in Management Practices',
                              'journal': journalController.text.trim().isNotEmpty ? journalController.text.trim() : 'Asian Journal of Business',
                              'publisher': publisherController.text.trim().isNotEmpty ? publisherController.text.trim() : 'Academic Press',
                              'year': yearController.text.trim(),
                              'volume': volumeController.text.trim().isNotEmpty ? volumeController.text.trim() : 'Vol. 1, Issue 1',
                              'indexing': selectedIndexing,
                              'url': urlController.text.trim().isNotEmpty ? urlController.text.trim() : 'https://doi.org/10.1000/oum.pub',
                              'status': 'Under Review by PD',
                              'pdName': 'Dr. Nusrah binti Samat',
                              'dateVerified': null,
                              'fulfilsGraduation': true,
                              'circularRequirement': 'Circular 18/2020: Indexed Publication Submitted',
                            });
                          });
                          Navigator.of(context).pop();
                          OrbitToast.show(context, message: 'Publication record submitted and routed to Programme Director for verification.', type: OrbitToastType.success);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _publications.where((p) {
      if (_selectedFaculty != 'All Faculties' && !p['faculty'].toString().contains(_selectedFaculty)) {
        return false;
      }
      if (_selectedStatus != 'All Statuses' && p['status'] != _selectedStatus) return false;
      if (_selectedYear != 'All Years' && p['year'] != _selectedYear) return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final match = p['title'].toString().toLowerCase().contains(q) ||
            p['candidateName'].toString().toLowerCase().contains(q) ||
            p['candidateId'].toString().toLowerCase().contains(q) ||
            p['journal'].toString().toLowerCase().contains(q) ||
            p['programme'].toString().toLowerCase().contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();

    final verifiedCount = _publications.where((p) => p['status'] == 'Verified by PD').length;
    final pendingCount = _publications.where((p) => p['status'] != 'Verified by PD').length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (widget.onNavigateBack != null)
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: widget.onNavigateBack,
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Text(
                          'Postgraduate Publications Governance',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary),
                        ),
                        SizedBox(width: 10),
                        OrbitBadge(label: 'REGISTRAR CIRCULAR 18/2020', variant: OrbitBadgeVariant.primary),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Verify research publication requirements prior to Viva Voce and graduation clearance under Senate guidelines.',
                      style: TextStyle(fontSize: 13, color: OrbitColors.textSecondary),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: const Icon(Icons.add_circle_outline, size: 18),
                label: const Text('+ Submit Research Publication'),
                onPressed: _openSubmitPublicationModal,
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.lg),

          // Metrics
          Row(
            children: [
              Expanded(child: _buildMetricCard('Total Submissions', '${_publications.length}', 'Research outputs', Icons.article_outlined, OrbitColors.primary)),
              const SizedBox(width: 12),
              Expanded(child: _buildMetricCard('Verified by PD', '$verifiedCount', 'Senate graduation eligible', Icons.verified_outlined, OrbitColors.success)),
              const SizedBox(width: 12),
              Expanded(child: _buildMetricCard('Pending Verification', '$pendingCount', 'Awaiting PD Action', Icons.pending_outlined, OrbitColors.warning)),
              const SizedBox(width: 12),
              Expanded(child: _buildMetricCard('Scopus Q1/Q2', '4', '80% high impact tier', Icons.stars_outlined, const Color(0xFF6366F1))),
            ],
          ),
          const SizedBox(height: OrbitSpacing.lg),

          // Filters
          OrbitCard(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search by candidate name, ID or programme...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v),
                  ),
                ),
                const SizedBox(width: 16),
                DropdownButton<String>(
                  value: _selectedFaculty,
                  items: const [
                    DropdownMenuItem(value: 'All Faculties', child: Text('All Faculties')),
                    DropdownMenuItem(value: 'FoE', child: Text('Faculty of Education (FoE)')),
                    DropdownMenuItem(value: 'FBM', child: Text('Faculty of Business & Management (FBM)')),
                    DropdownMenuItem(value: 'FTAS', child: Text('Faculty of Technology & Applied Sciences (FTAS)')),
                    DropdownMenuItem(value: 'FSSH', child: Text('Faculty of Social Sciences & Humanities (FSSH)')),
                    DropdownMenuItem(value: 'FCA', child: Text('Faculty of Computing & Analytics (FCA)')),
                  ],
                  onChanged: (v) => setState(() => _selectedFaculty = v ?? 'All Faculties'),
                ),
                const SizedBox(width: 16),
                DropdownButton<String>(
                  value: _selectedStatus,
                  items: const [
                    DropdownMenuItem(value: 'All Statuses', child: Text('All Statuses')),
                    DropdownMenuItem(value: 'Verified by PD', child: Text('Verified by PD')),
                    DropdownMenuItem(value: 'Under Review by PD', child: Text('Under Review by PD')),
                  ],
                  onChanged: (v) => setState(() => _selectedStatus = v ?? 'All Statuses'),
                ),
              ],
            ),
          ),
          const SizedBox(height: OrbitSpacing.md),

          // Table
          OrbitCard(
            padding: EdgeInsets.zero,
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = filtered[index];
                final isVerified = item['status'] == 'Verified by PD';
                return Padding(
                  padding: const EdgeInsets.all(OrbitSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isVerified ? OrbitColors.success.withValues(alpha: 0.1) : OrbitColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          isVerified ? Icons.verified_user : Icons.article,
                          color: isVerified ? OrbitColors.success : OrbitColors.primary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item['title'],
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OrbitBadge(
                                  label: item['indexing'],
                                  variant: OrbitBadgeVariant.secondary,
                                ),
                                const SizedBox(width: 8),
                                OrbitBadge(
                                  label: item['status'],
                                  variant: isVerified ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${item['candidateName']} (${item['candidateId']}) · ${item['programme']} · ${item['faculty']}',
                              style: const TextStyle(fontSize: 13, color: OrbitColors.textSecondary, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Text('Journal: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                Text('${item['journal']} (${item['publisher']}, ${item['year']})', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                                const SizedBox(width: 12),
                                Text(item['volume'], style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            SelectableText(
                              'DOI: ${item['url']}',
                              style: const TextStyle(fontSize: 12, color: OrbitColors.primary, decoration: TextDecoration.underline),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: isVerified ? const Color(0xFFF0FDF4) : const Color(0xFFFEFCE8),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: isVerified ? const Color(0xFFBBF7D0) : const Color(0xFFFEF08A)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(isVerified ? Icons.check_circle : Icons.info, size: 14, color: isVerified ? const Color(0xFF16A34A) : const Color(0xFFCA8A04)),
                                  const SizedBox(width: 6),
                                  Text(
                                    item['circularRequirement'] ?? 'Circular 18/2020: Cleared for Graduation',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: isVerified ? const Color(0xFF166534) : const Color(0xFF854D0E),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isVerified) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Endorsed by Programme Director: ${item['pdName']} (${item['dateVerified']})',
                                style: const TextStyle(fontSize: 12, color: OrbitColors.success, fontStyle: FontStyle.italic),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        children: [
                          OrbitButton(
                            label: 'View Proof PDF',
                            variant: OrbitButtonVariant.secondary,
                            icon: Icons.picture_as_pdf_outlined,
                            onPressed: () {
                              OrbitToast.show(context, message: 'Opening publication proof dossier for ${item['candidateName']}', type: OrbitToastType.info);
                            },
                          ),
                          const SizedBox(height: 6),
                          OrbitButton(
                            label: isVerified ? 'PD Endorsed' : 'Verify as PD',
                            variant: isVerified ? OrbitButtonVariant.ghost : OrbitButtonVariant.primary,
                            icon: isVerified ? Icons.verified : Icons.fact_check_outlined,
                            onPressed: isVerified
                                ? null
                                : () {
                                    setState(() {
                                      item['status'] = 'Verified by PD';
                                      item['dateVerified'] = 'Today';
                                    });
                                    OrbitToast.show(context, message: 'Publication endorsed for ${item['candidateName']}', type: OrbitToastType.success);
                                  },
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, String subtitle, IconData icon, Color color) {
    return OrbitCard(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
              Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary)),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}
