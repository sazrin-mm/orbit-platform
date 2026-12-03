import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../view_models/applications_view_model.dart';

/// Payment Operations View for OUMGC Manager/Officers.
///
/// Adapted from master dataset:
/// `local_reference/reference_centre/PAYMENT OCTOBER 2026/WORKING PAYMENT _ 1 OCT - 31 OCT 2026.xlsx`.
/// Separates budget allocations by faculty (FBM, FoE, FSSH, FTAS), calculates total
/// university honorarium expenditure managed by OUMGC, and links directly to Analytics.
class PaymentOperationsView extends StatefulWidget {
  const PaymentOperationsView({
    super.key,
    required this.viewModel,
    this.onNavigateBack,
    this.onNavigateToRoute,
  });

  final ApplicationsViewModel viewModel;
  final VoidCallback? onNavigateBack;
  final void Function(String route)? onNavigateToRoute;

  @override
  State<PaymentOperationsView> createState() => _PaymentOperationsViewState();
}

class _PaymentVoucherRecord {
  _PaymentVoucherRecord({
    required this.voucherNo,
    required this.appointeeName,
    required this.institution,
    required this.role,
    required this.candidateName,
    required this.candidateId,
    required this.programme,
    required this.faculty,
    required this.amount,
    required this.dateDelivered,
    required this.status,
    required this.budgetCode,
    this.quarter = 'Q4',
  });

  final String voucherNo;
  final String appointeeName;
  final String institution;
  final String role;
  final String candidateName;
  final String candidateId;
  final String programme;
  final String faculty;
  final double amount;
  final String dateDelivered;
  String status;
  final String budgetCode;
  final String quarter;
}

class _PaymentOperationsViewState extends State<PaymentOperationsView> {
  int _selectedFacultyTab = 0; // 0 = All/Overview, 1 = FBM, 2 = FoE, 3 = FSSH, 4 = FTAS
  String _selectedStatusFilter = 'All';
  String _selectedRoleFilter = 'All';
  final Set<String> _selectedVouchers = {};

  late List<_PaymentVoucherRecord> _vouchers;

  @override
  void initState() {
    super.initState();
    _vouchers = [
      // FBM
      _PaymentVoucherRecord(
        voucherNo: 'FIN-2026-FBM-01',
        appointeeName: 'Prof. Dr. Kenneth Tan',
        institution: 'Universiti Malaya (UM)',
        role: 'External Assessor (PD)',
        candidateName: 'Sazrin bin Mohd',
        candidateId: 'CGS-2026-PROP',
        programme: 'Doctor of Business Administration (DBA)',
        faculty: 'FBM',
        amount: 350.0,
        dateDelivered: '28 Oct 2026',
        status: 'Processed & Verified',
        budgetCode: 'BGT-OUMGC-FBM-2026',
      ),
      _PaymentVoucherRecord(
        voucherNo: 'FIN-2026-FBM-02',
        appointeeName: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        institution: 'International Islamic University Malaysia',
        role: 'External Assessor (PD)',
        candidateName: 'Sazrin bin Mohd',
        candidateId: 'CGS-2026-PROP',
        programme: 'Doctor of Business Administration (DBA)',
        faculty: 'FBM',
        amount: 350.0,
        dateDelivered: '28 Oct 2026',
        status: 'Processed & Verified',
        budgetCode: 'BGT-OUMGC-FBM-2026',
      ),
      _PaymentVoucherRecord(
        voucherNo: 'FIN-2026-FBM-03',
        appointeeName: 'Prof. Dr. Ahmad Zaidi',
        institution: 'Open University Malaysia',
        role: 'Main Supervisor (Milestone 1)',
        candidateName: 'Sazrin bin Mohd',
        candidateId: 'CGS-2026-PROP',
        programme: 'Doctor of Business Administration (DBA)',
        faculty: 'FBM',
        amount: 500.0,
        dateDelivered: '28 Oct 2026',
        status: 'Processed & Verified',
        budgetCode: 'BGT-OUMGC-FBM-2026',
      ),
      _PaymentVoucherRecord(
        voucherNo: 'FIN-2026-FBM-04',
        appointeeName: 'Prof. Dr. Zainal Abidin',
        institution: 'Universiti Kebangsaan Malaysia (UKM)',
        role: 'External Examiner (Viva Voce)',
        candidateName: 'CHAN KONG LOONG @ CHAN MATHIVANAN',
        candidateId: 'CGS04687429',
        programme: 'Doctor of Business Administration (DBA)',
        faculty: 'FBM',
        amount: 750.0,
        dateDelivered: '18 Oct 2026',
        status: 'Disbursed',
        budgetCode: 'BGT-OUMGC-FBM-2026',
      ),
      _PaymentVoucherRecord(
        voucherNo: 'FIN-2026-FBM-05',
        appointeeName: 'Dr. Abdul Mutalib bin Mohamed Azim',
        institution: 'Open University Malaysia',
        role: 'Chairperson Honorarium',
        candidateName: 'CHAN KONG LOONG @ CHAN MATHIVANAN',
        candidateId: 'CGS04687429',
        programme: 'Doctor of Business Administration (DBA)',
        faculty: 'FBM',
        amount: 250.0,
        dateDelivered: '18 Oct 2026',
        status: 'Processed & Verified',
        budgetCode: 'BGT-OUMGC-FBM-2026',
      ),

      // FoE
      _PaymentVoucherRecord(
        voucherNo: 'FIN-2026-FOE-01',
        appointeeName: 'Prof. Dr. Rosinah Mahmood',
        institution: 'Universiti Malaya (UM)',
        role: 'External Examiner (Viva Voce)',
        candidateName: 'Tan Wei Ming',
        candidateId: 'CAND-8802',
        programme: 'Doctor of Education (EdD)',
        faculty: 'FoE',
        amount: 750.0,
        dateDelivered: '12 Oct 2026',
        status: 'Disbursed',
        budgetCode: 'BGT-OUMGC-FOE-2026',
      ),
      _PaymentVoucherRecord(
        voucherNo: 'FIN-2026-FOE-02',
        appointeeName: 'Prof. Dr. Jamalul Lail',
        institution: 'Universiti Kebangsaan Malaysia (UKM)',
        role: 'External Examiner (Viva Voce)',
        candidateName: 'Tan Wei Ming',
        candidateId: 'CAND-8802',
        programme: 'Doctor of Education (EdD)',
        faculty: 'FoE',
        amount: 750.0,
        dateDelivered: '12 Oct 2026',
        status: 'Disbursed',
        budgetCode: 'BGT-OUMGC-FOE-2026',
      ),
      _PaymentVoucherRecord(
        voucherNo: 'FIN-2026-FOE-03',
        appointeeName: 'Assoc. Prof. Dr. Harvinder Kaur',
        institution: 'Open University Malaysia',
        role: 'Chairperson Honorarium',
        candidateName: 'Tan Wei Ming',
        candidateId: 'CAND-8802',
        programme: 'Doctor of Education (EdD)',
        faculty: 'FoE',
        amount: 250.0,
        dateDelivered: '12 Oct 2026',
        status: 'Processed & Verified',
        budgetCode: 'BGT-OUMGC-FOE-2026',
      ),

      // FTAS
      _PaymentVoucherRecord(
        voucherNo: 'FIN-2026-FTAS-01',
        appointeeName: 'Prof. Dr. Mazlan bin Hashim',
        institution: 'Universiti Teknologi Malaysia (UTM)',
        role: 'External Assessor (PD)',
        candidateName: 'Syed Farhan bin Syed Ali',
        candidateId: 'CAND-8812',
        programme: 'Doctor of Philosophy (Science)',
        faculty: 'FTAS',
        amount: 350.0,
        dateDelivered: '14 Oct 2026',
        status: 'Pending Finance Push',
        budgetCode: 'BGT-OUMGC-FTAS-2026',
      ),
      _PaymentVoucherRecord(
        voucherNo: 'FIN-2026-FTAS-02',
        appointeeName: 'Assoc. Prof. Dr. Wendy Lim',
        institution: 'Universiti Sains Malaysia (USM)',
        role: 'External Assessor (PD)',
        candidateName: 'Syed Farhan bin Syed Ali',
        candidateId: 'CAND-8812',
        programme: 'Doctor of Philosophy (Science)',
        faculty: 'FTAS',
        amount: 350.0,
        dateDelivered: '14 Oct 2026',
        status: 'Pending Finance Push',
        budgetCode: 'BGT-OUMGC-FTAS-2026',
      ),

      // FSSH
      _PaymentVoucherRecord(
        voucherNo: 'FIN-2026-FSSH-01',
        appointeeName: 'Prof. Dr. Fatimah Yusooff',
        institution: 'Universiti Kebangsaan Malaysia (UKM)',
        role: 'External Examiner (Viva Voce)',
        candidateName: 'Norhaslinda binti Ramli',
        candidateId: 'CAND-8850',
        programme: 'Doctor of Philosophy (Arts)',
        faculty: 'FSSH',
        amount: 750.0,
        dateDelivered: '28 Oct 2026',
        status: 'Processed & Verified',
        budgetCode: 'BGT-OUMGC-FSSH-2026',
      ),
      _PaymentVoucherRecord(
        voucherNo: 'FIN-2026-FSSH-02',
        appointeeName: 'Assoc. Prof. Dr. Hamidah binti Mat',
        institution: 'Open University Malaysia',
        role: 'Main Supervisor (Milestone 2)',
        candidateName: 'Norhaslinda binti Ramli',
        candidateId: 'CAND-8850',
        programme: 'Doctor of Philosophy (Arts)',
        faculty: 'FSSH',
        amount: 500.0,
        dateDelivered: '28 Oct 2026',
        status: 'Processed & Verified',
        budgetCode: 'BGT-OUMGC-FSSH-2026',
      ),
    ];
  }

  double _getFacultyTotal(String fac) {
    return _vouchers
        .where((v) => v.faculty == fac)
        .fold<double>(0.0, (sum, v) => sum + v.amount);
  }

  double get _overallManagedTotal {
    return _vouchers.fold<double>(0.0, (sum, v) => sum + v.amount);
  }

  List<_PaymentVoucherRecord> get _filteredVouchers {
    return _vouchers.where((v) {
      if (_selectedFacultyTab == 1 && v.faculty != 'FBM') return false;
      if (_selectedFacultyTab == 2 && v.faculty != 'FoE') return false;
      if (_selectedFacultyTab == 3 && v.faculty != 'FSSH') return false;
      if (_selectedFacultyTab == 4 && v.faculty != 'FTAS') return false;
      if (_selectedStatusFilter != 'All' && !v.status.contains(_selectedStatusFilter)) return false;
      if (_selectedRoleFilter != 'All' && !v.role.contains(_selectedRoleFilter)) return false;
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredVouchers;
    final fbmTotal = _getFacultyTotal('FBM');
    final foeTotal = _getFacultyTotal('FoE');
    final fsshTotal = _getFacultyTotal('FSSH');
    final ftasTotal = _getFacultyTotal('FTAS');

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(OrbitSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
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
                            'Institutional Payment & Honorarium Operations',
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                          ),
                          SizedBox(width: 10),
                          OrbitBadge(label: 'OCTOBER 2026 CYCLE', variant: OrbitBadgeVariant.primary),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Adapted from WORKING PAYMENT _ 1 OCT - 31 OCT 2026. Faculty budget allocations, FIN01 voucher verification, and expenditure governance.',
                        style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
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
                  icon: const Icon(Icons.analytics_outlined, size: 18),
                  label: const Text('Honorarium Analytics'),
                  onPressed: () => widget.onNavigateToRoute?.call('analytics'),
                ),
              ],
            ),

            const SizedBox(height: OrbitSpacing.lg),

            // Stat Cards - Overall Spending
            Row(
              children: [
                Expanded(
                  child: _buildMetricTile(
                    title: 'Total Managed Spending',
                    value: 'RM ${_overallManagedTotal.toStringAsFixed(2)}',
                    subtitle: 'October 2026 Honorarium Batch',
                    icon: Icons.account_balance_wallet_outlined,
                    color: OrbitColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricTile(
                    title: 'FBM Spending',
                    value: 'RM ${fbmTotal.toStringAsFixed(2)}',
                    subtitle: '5 Vouchers Processed',
                    icon: Icons.business_outlined,
                    color: const Color(0xFF0284C7),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricTile(
                    title: 'FoE Spending',
                    value: 'RM ${foeTotal.toStringAsFixed(2)}',
                    subtitle: '3 Vouchers Processed',
                    icon: Icons.school_outlined,
                    color: const Color(0xFF10B981),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricTile(
                    title: 'FTAS & FSSH Spending',
                    value: 'RM ${(ftasTotal + fsshTotal).toStringAsFixed(2)}',
                    subtitle: 'FTAS: RM ${ftasTotal.toStringAsFixed(0)} • FSSH: RM ${fsshTotal.toStringAsFixed(0)}',
                    icon: Icons.biotech_outlined,
                    color: const Color(0xFFF59E0B),
                  ),
                ),
              ],
            ),

            const SizedBox(height: OrbitSpacing.xl),

            // Faculty Tabs
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(10),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFacultyTab(0, 'All Faculties (Overall OUMGC)'),
                    _buildFacultyTab(1, 'FBM (Business & Management)'),
                    _buildFacultyTab(2, 'FoE (Education)'),
                    _buildFacultyTab(3, 'FSSH (Social Sciences & Humanities)'),
                    _buildFacultyTab(4, 'FTAS (Technology & Applied Sciences)'),
                  ],
                ),
              ),
            ),

            const SizedBox(height: OrbitSpacing.md),

            // Table of Payment Vouchers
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
                    0: FlexColumnWidth(1.4), // Voucher No.
                    1: FlexColumnWidth(2.2), // Appointee & Institution
                    2: FlexColumnWidth(1.8), // Appointment Role
                    3: FlexColumnWidth(2.2), // Candidate & Programme
                    4: FlexColumnWidth(1.0), // Faculty
                    5: FlexColumnWidth(1.3), // Amount (RM)
                    6: FlexColumnWidth(1.2), // Date Delivered
                    7: FlexColumnWidth(1.6), // Status
                    8: FlexColumnWidth(1.5), // Action
                  },
                  border: TableBorder(horizontalInside: BorderSide(color: Colors.grey.shade100)),
                  children: [
                    TableRow(
                      decoration: BoxDecoration(color: Colors.grey.shade50),
                      children: [
                        _th('Voucher No.'),
                        _th('Appointee & Institution'),
                        _th('Appointment Role'),
                        _th('Candidate & Programme'),
                        _th('Faculty'),
                        _th('Amount'),
                        _th('Delivered'),
                        _th('Status'),
                        _th('Action'),
                      ],
                    ),
                    ...filtered.map((v) {
                      final isDisbursed = v.status.contains('Disbursed');

                      return TableRow(
                        children: [
                          _td(Text(v.voucherNo, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)))),
                          _td(Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(v.appointeeName, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                              Text(v.institution, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                            ],
                          )),
                          _td(Text(v.role, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF0F766E)))),
                          _td(Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${v.candidateName} (${v.candidateId})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                              Text(v.programme, style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                            ],
                          )),
                          _td(OrbitBadge(label: v.faculty, variant: OrbitBadgeVariant.primary)),
                          _td(Text(
                            'RM ${v.amount.toStringAsFixed(2)}',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                          )),
                          _td(Text(v.dateDelivered, style: const TextStyle(fontSize: 11.5))),
                          _td(OrbitBadge(
                            label: v.status,
                            variant: isDisbursed ? OrbitBadgeVariant.success : OrbitBadgeVariant.neutral,
                          )),
                          _td(ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isDisbursed ? Colors.grey.shade100 : OrbitColors.primary,
                              foregroundColor: isDisbursed ? const Color(0xFF334155) : Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('FIN01 Payment Voucher ${v.voucherNo} verification dossier opened for ${v.appointeeName}.'),
                                  backgroundColor: OrbitColors.success,
                                ),
                              );
                            },
                            child: Text(isDisbursed ? 'View FIN01' : 'Verify & Push', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                          )),
                        ],
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFacultyTab(int idx, String title) {
    final isSelected = _selectedFacultyTab == idx;
    return InkWell(
      onTap: () => setState(() => _selectedFacultyTab = idx),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isSelected ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4)] : null,
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? OrbitColors.primary : const Color(0xFF475569),
          ),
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
                Text(value, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                Text(subtitle, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _th(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF475569)),
      ),
    );
  }

  Widget _td(Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: child,
    );
  }
}
