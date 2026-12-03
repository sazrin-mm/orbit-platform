import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_button.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../../shared/widgets/orbit_toast.dart';

/// Postgraduate Student Enquiries Management Desk View for Manager/Officers.
/// Aligned with Departmental KPI #5 (Average response within 3 working days).
class EnquiriesManagementView extends StatefulWidget {
  const EnquiriesManagementView({
    super.key,
    this.onNavigateBack,
    this.onNavigateToRoute,
  });

  final VoidCallback? onNavigateBack;
  final void Function(String route)? onNavigateToRoute;

  @override
  State<EnquiriesManagementView> createState() => _EnquiriesManagementViewState();
}

class _EnquiriesManagementViewState extends State<EnquiriesManagementView> {
  String _selectedStatus = 'All Statuses';
  String _selectedPriority = 'All Priorities';
  String _searchQuery = '';

  final List<Map<String, dynamic>> _enquiries = [
    {
      'ticketId': 'ENQ-2026-104',
      'candidateName': 'Siti Sarah binti Mansor',
      'candidateId': 'CGS-2021-4412',
      'programme': 'PhD in Education',
      'faculty': 'Faculty of Education (FoE)',
      'subject': 'Clarification on Proposal Defence formatting checklist and Turnitin index limit / Penjelasan senarai semak format Proposal Defence dan had indeks Turnitin',
      'category': 'Defence Scheduling / Penjadualan Sesi',
      'priority': 'High',
      'submittedDate': '06 Nov 2026 (2 days ago / 2 hari lalu)',
      'daysOpen': 2,
      'slaTargetDays': 3,
      'status': 'Under Review / Dalam Semakan',
      'assignedTo': 'Prototype Staff A',
      'latestResponse': 'Turnitin digital receipt verified; chapters 1-3 format cleared. / Resit digital Turnitin telah disahkan; format bab 1-3 diluluskan.',
    },
    {
      'ticketId': 'ENQ-2026-103',
      'candidateName': 'Syed Farhan bin Syed Ali',
      'candidateId': 'CAND-8812',
      'programme': 'PhD in Information Technology',
      'faculty': 'Faculty of Technology & Applied Sciences (FTAS)',
      'subject': 'Inquiry regarding PGC Cycle 09/2026 co-supervisor appointment confirmation / Pertanyaan mengenai pengesahan pelantikan penyelia bersama PGC Kitaran 09/2026',
      'category': 'Supervisory Nomination / Pelantikan Penyelia',
      'priority': 'Medium',
      'submittedDate': '05 Nov 2026 (3 days ago / 3 hari lalu)',
      'daysOpen': 3,
      'slaTargetDays': 3,
      'status': 'Answered / Dijawab',
      'assignedTo': 'Prototype Staff C',
      'latestResponse': 'Official letter of appointment issued upon MJPAU ratification. / Surat pelantikan rasmi akan dikeluarkan selepas perakuan MJPAU.',
    },
    {
      'ticketId': 'ENQ-2026-102',
      'candidateName': 'Ahmad Razak bin Ismail',
      'candidateId': 'CGS-2022-7719',
      'programme': 'Doctor of Business Administration (DBA)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'subject': 'Technical assistance: Uploading proposal document during PGR12-1 submission / Bantuan teknikal: Memuat naik dokumen proposal semasa penghantaran PGR12-1',
      'category': 'System & IT Support / Sokongan IT & Sistem',
      'priority': 'Urgent',
      'submittedDate': '07 Nov 2026 (1 day ago / 1 hari lalu)',
      'daysOpen': 1,
      'slaTargetDays': 3,
      'status': 'In Progress / Sedang Diproses',
      'assignedTo': 'IT Technical Support',
      'latestResponse': 'Server storage quota verified; candidate advised to re-attempt submission. / Kuota storan pelayan telah disahkan; calon dinasihatkan mencuba semula.',
    },
    {
      'ticketId': 'ENQ-2026-101',
      'candidateName': 'Chong Mei Ling',
      'candidateId': 'CAND-8814',
      'programme': 'PhD in Arts',
      'faculty': 'Faculty of Social Sciences and Humanities (FSSH)',
      'subject': 'Status of PGR02 co-supervisor addition and ethics clearance review / Status penambahan penyelia bersama PGR02 dan semakan pelepasan etika',
      'category': 'Supervisory Change / Pertukaran Penyelia',
      'priority': 'Low',
      'submittedDate': '02 Nov 2026 (6 days ago / 6 hari lalu)',
      'daysOpen': 6,
      'slaTargetDays': 3,
      'status': 'Overdue SLA / Melepasi SLA',
      'assignedTo': 'Prototype Staff B',
      'latestResponse': 'Pending endorsement signature from Faculty Dean. / Menunggu tandatangan perakuan daripada Dekan Fakulti.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final filtered = _enquiries.where((e) {
      if (_selectedStatus != 'All Statuses' && e['status'] != _selectedStatus) return false;
      if (_selectedPriority != 'All Priorities' && e['priority'] != _selectedPriority) return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final match = e['subject'].toString().toLowerCase().contains(q) ||
            e['candidateName'].toString().toLowerCase().contains(q) ||
            e['candidateId'].toString().toLowerCase().contains(q) ||
            e['ticketId'].toString().toLowerCase().contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: widget.onNavigateBack ?? () => widget.onNavigateToRoute?.call('home'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Postgraduate Enquiries Management / Pengurusan Pertanyaan Pascasiswazah',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary),
                        ),
                        const SizedBox(width: 10),
                        const OrbitBadge(
                          label: 'Bilingual Desk: EN | BM',
                          variant: OrbitBadgeVariant.primary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Manage, assign, and answer candidate & supervisor enquiries bilingually (English & Bahasa Melayu). SLA Target: Response within 3 working days / Sasaran SLA: ≤ 3 Hari Bekerja (KPI #5).',
                      style: TextStyle(fontSize: 13, color: OrbitColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.lg),

          // SLA & Summary
          Row(
            children: [
              Expanded(child: _buildMetricCard('Total Enquiries / Jumlah Pertanyaan', '${_enquiries.length}', 'Active tickets', Icons.inbox_outlined, OrbitColors.primary)),
              const SizedBox(width: 12),
              Expanded(child: _buildMetricCard('SLA Compliance / Pematuhan SLA', '85.7%', 'Target: ≥ 81% within 3 days', Icons.timer_outlined, OrbitColors.success)),
              const SizedBox(width: 12),
              Expanded(child: _buildMetricCard('In Progress / Sedang Diproses', '2', 'Under investigation', Icons.pending_outlined, OrbitColors.warning)),
              const SizedBox(width: 12),
              Expanded(child: _buildMetricCard('Overdue SLA / Melepasi SLA', '1', 'Requires immediate answer', Icons.warning_amber_rounded, OrbitColors.error)),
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
                      hintText: 'Search enquiries by candidate, ticket ID, or subject...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v),
                  ),
                ),
                const SizedBox(width: 16),
                DropdownButton<String>(
                  value: _selectedStatus,
                  items: const [
                    DropdownMenuItem(value: 'All Statuses', child: Text('All Statuses')),
                    DropdownMenuItem(value: 'Under Review', child: Text('Under Review')),
                    DropdownMenuItem(value: 'In Progress', child: Text('In Progress')),
                    DropdownMenuItem(value: 'Answered', child: Text('Answered')),
                    DropdownMenuItem(value: 'Overdue SLA', child: Text('Overdue SLA')),
                  ],
                  onChanged: (v) => setState(() => _selectedStatus = v ?? 'All Statuses'),
                ),
                const SizedBox(width: 16),
                DropdownButton<String>(
                  value: _selectedPriority,
                  items: const [
                    DropdownMenuItem(value: 'All Priorities', child: Text('All Priorities')),
                    DropdownMenuItem(value: 'Urgent', child: Text('Urgent')),
                    DropdownMenuItem(value: 'High', child: Text('High')),
                    DropdownMenuItem(value: 'Medium', child: Text('Medium')),
                    DropdownMenuItem(value: 'Low', child: Text('Low')),
                  ],
                  onChanged: (v) => setState(() => _selectedPriority = v ?? 'All Priorities'),
                ),
              ],
            ),
          ),
          const SizedBox(height: OrbitSpacing.md),

          // Tickets List
          OrbitCard(
            padding: EdgeInsets.zero,
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = filtered[index];
                final isOverdue = item['status'] == 'Overdue SLA';
                return Padding(
                  padding: const EdgeInsets.all(OrbitSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isOverdue ? OrbitColors.error.withOpacity(0.1) : OrbitColors.primary.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          isOverdue ? Icons.error_outline : Icons.mail_outline,
                          color: isOverdue ? OrbitColors.error : OrbitColors.primary,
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
                                OrbitBadge(label: item['ticketId'], variant: OrbitBadgeVariant.secondary),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    item['subject'],
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OrbitBadge(
                                  label: item['priority'],
                                  variant: item['priority'] == 'Urgent'
                                      ? OrbitBadgeVariant.critical
                                      : (item['priority'] == 'High' ? OrbitBadgeVariant.warning : OrbitBadgeVariant.secondary),
                                ),
                                const SizedBox(width: 8),
                                OrbitBadge(
                                  label: item['status'],
                                  variant: isOverdue ? OrbitBadgeVariant.critical : OrbitBadgeVariant.primary,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${item['candidateName']} (${item['candidateId']}) · ${item['programme']} · Category: ${item['category']}',
                              style: const TextStyle(fontSize: 13, color: OrbitColors.textSecondary),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(6)),
                              child: Row(
                                children: [
                                  const Icon(Icons.reply, size: 16, color: OrbitColors.secondary),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Latest: ${item['latestResponse']}',
                                      style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: OrbitColors.textSecondary),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text('Submitted: ${item['submittedDate']} · Assigned to: ${item['assignedTo']}', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        children: [
                          OrbitButton(
                            label: 'Reply to Ticket',
                            variant: OrbitButtonVariant.primary,
                            icon: Icons.send_rounded,
                            onPressed: () {
                              _showReplyDialog(context, item);
                            },
                          ),
                          const SizedBox(height: 6),
                          OrbitButton(
                            label: 'Reassign',
                            variant: OrbitButtonVariant.ghost,
                            icon: Icons.person_add_alt_1_outlined,
                            onPressed: () {
                              OrbitToast.show(context, message: 'Ticket ${item['ticketId']} reassigned to Programme Director.', type: OrbitToastType.info);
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

  void _showReplyDialog(BuildContext context, Map<String, dynamic> item) {
    final replyController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reply to Enquiry: ${item['ticketId']} / Maklum Balas Pertanyaan'),
        content: SizedBox(
          width: 580,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('To / Kepada: ${item['candidateName']} (${item['candidateId']})', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('Subject: ${item['subject']}', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
              const SizedBox(height: 10),
              const Text('Quick Bilingual Templates / Templat Pantas Dwibahasa:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: OrbitColors.primary)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ActionChip(
                    label: const Text('EN: Format Approved', style: TextStyle(fontSize: 11)),
                    onPressed: () {
                      replyController.text = 'Dear Candidate, your submission format and Turnitin receipt have been officially verified by OUMGC. You may proceed with the next milestone.';
                    },
                  ),
                  ActionChip(
                    label: const Text('BM: Format Diluluskan', style: TextStyle(fontSize: 11)),
                    onPressed: () {
                      replyController.text = 'Salam sejahtera. Format penghantaran dan resit Turnitin anda telah disahkan oleh pihak OUMGC. Anda boleh meneruskan ke langkah seterusnya.';
                    },
                  ),
                  ActionChip(
                    label: const Text('EN: Under PGC Staging', style: TextStyle(fontSize: 11)),
                    onPressed: () {
                      replyController.text = 'Dear Candidate, your nomination dossier is currently staged for PGC deliberation. Formal notification will be dispatched upon ratification.';
                    },
                  ),
                  ActionChip(
                    label: const Text('BM: Dalam Proses PGC', style: TextStyle(fontSize: 11)),
                    onPressed: () {
                      replyController.text = 'Salam sejahtera. Doket pencalonan anda kini sedang dalam proses deliberasi PGC. Notis rasmi akan dikeluarkan selepas pengesahan mesyuarat.';
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: replyController,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText: 'Enter official OUMGC response or guidance (English / Bahasa Melayu)...',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel / Batal')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                item['status'] = 'Answered / Dijawab';
                item['latestResponse'] = replyController.text.isNotEmpty ? replyController.text : 'Response dispatched to candidate / Maklum balas dihantar kepada calon.';
              });
              OrbitToast.show(context, message: 'Official reply dispatched to candidate. SLA logged. / Jawapan rasmi dihantar.', type: OrbitToastType.success);
            },
            child: const Text('Send Response & Close / Hantar & Tutup'),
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
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold).copyWith(fontWeight: FontWeight.bold, color: color)),
              Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary)),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}
