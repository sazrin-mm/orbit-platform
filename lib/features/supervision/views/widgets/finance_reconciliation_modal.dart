import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../applications/view_models/applications_view_model.dart';
import '../../models/supervisee_models.dart';

/// Modal dialog for Finance Payment Batch Reconciliation (CSV / XLSX import simulation)
/// and authorized manual confirmation fallback.
class FinanceReconciliationModal extends StatefulWidget {
  const FinanceReconciliationModal({
    super.key,
    required this.viewModel,
    required this.actorName,
    this.targetClaim,
  });

  final ApplicationsViewModel viewModel;
  final String actorName;
  final HonorariumClaimRecord? targetClaim;

  static Future<void> show(
    BuildContext context, {
    required ApplicationsViewModel viewModel,
    required String actorName,
    HonorariumClaimRecord? targetClaim,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => FinanceReconciliationModal(
        viewModel: viewModel,
        actorName: actorName,
        targetClaim: targetClaim,
      ),
    );
  }

  @override
  State<FinanceReconciliationModal> createState() =>
      _FinanceReconciliationModalState();
}

class _FinanceReconciliationModalState
    extends State<FinanceReconciliationModal> {
  int _activeTab = 0; // 0: Batch Import, 1: Manual Confirmation

  // Batch Reconciliation State
  FinanceReconciliationBatchResult? _batchResult;
  bool _isProcessingBatch = false;

  // Manual Confirmation State
  late TextEditingController _claimIdController;
  late TextEditingController _payeeController;
  late TextEditingController _paymentRefController;
  late TextEditingController _amountController;
  late TextEditingController _remarksController;
  final DateTime _paymentDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _claimIdController = TextEditingController(text: widget.targetClaim?.claimId ?? 'CLM-2026-0008');
    _payeeController = TextEditingController(text: widget.targetClaim?.payeeName ?? 'Prof. Dr. Hamzah Ibrahim');
    _paymentRefController = TextEditingController(text: 'EFT-PV-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}');
    _amountController = TextEditingController(
      text: widget.targetClaim?.configuredAmount?.toStringAsFixed(2) ?? '',
    );
    _remarksController = TextEditingController(text: 'Verified against University Bank Transmission Advice.');

    if (widget.targetClaim != null) {
      _activeTab = 1; // Open directly to manual confirmation if a specific claim was clicked
    }
  }

  @override
  void dispose() {
    _claimIdController.dispose();
    _payeeController.dispose();
    _paymentRefController.dispose();
    _amountController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  void _runSampleBatchReconciliation() {
    setState(() => _isProcessingBatch = true);

    // Realistic Finance batch data containing matched, unmatched, and discrepancy rows
    final sampleBatch = [
      FinanceReconciliationRecord(
        claimId: 'CLM-2026-0008',
        payeeName: 'Prof. Dr. Hamzah Ibrahim',
        amount: 2500.00,
        paymentDate: DateTime.now(),
        financeReference: 'EFT-2026-0922-01',
        outcome: ReconciliationOutcome.matched,
      ),
      FinanceReconciliationRecord(
        claimId: 'CLM-2026-0012',
        payeeName: 'Prof. Dr. Hamzah Ibrahim',
        amount: 1500.00,
        paymentDate: DateTime.now(),
        financeReference: 'EFT-2026-0922-02',
        outcome: ReconciliationOutcome.matched,
      ),
      FinanceReconciliationRecord(
        claimId: 'CLM-2026-0015',
        payeeName: 'Assoc. Prof. Dr. Noraini Ahmad',
        amount: 1000.00,
        paymentDate: DateTime.now(),
        financeReference: 'EFT-2026-0922-03',
        outcome: ReconciliationOutcome.matched,
      ),
      FinanceReconciliationRecord(
        claimId: 'CLM-UNKNOWN-9999',
        payeeName: 'External Assessor Non-Existent',
        amount: 800.00,
        paymentDate: DateTime.now(),
        financeReference: 'EFT-2026-0922-04',
        outcome: ReconciliationOutcome.unmatched,
      ),
    ];

    final result = widget.viewModel.reconcileFinancePaymentBatch(
      records: sampleBatch,
      actor: widget.actorName,
    );

    setState(() {
      _batchResult = result;
      _isProcessingBatch = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: OrbitColors.success,
        content: Text(
          'Batch reconciled: ${result.matchedCount} matched & updated to Paid, ${result.unmatchedCount} unmatched.',
        ),
      ),
    );
  }

  void _submitManualConfirmation() {
    final claimId = _claimIdController.text.trim();
    final paymentRef = _paymentRefController.text.trim();
    if (claimId.isEmpty || paymentRef.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: OrbitColors.critical,
          content: Text('Claim ID and Payment Reference are required.'),
        ),
      );
      return;
    }

    final double? parsedAmount = double.tryParse(_amountController.text.trim());

    widget.viewModel.manualConfirmPayment(
      claimId: claimId,
      paymentReference: paymentRef,
      paymentDate: _paymentDate,
      actor: widget.actorName,
      remarks: _remarksController.text.trim(),
      amountPaid: parsedAmount,
    );

    Navigator.of(context).pop();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: OrbitColors.success,
        content: Text('Payment confirmed and recorded for Claim $claimId. Status updated to Paid.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780, maxHeight: 680),
        child: Padding(
          padding: const EdgeInsets.all(OrbitSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F2A4A).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.account_balance_wallet_outlined, color: Color(0xFF0F2A4A), size: 24),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Finance Payment Reconciliation & Confirmation',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                          ),
                          Text(
                            'Reconcile disbursement files from University Finance or record manual payment voucher.',
                            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                          ),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Segmented Tab Toggle
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => setState(() => _activeTab = 0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: _activeTab == 0 ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                            boxShadow: _activeTab == 0
                                ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4)]
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Batch File Reconciliation (CSV / XLSX)',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: _activeTab == 0 ? FontWeight.bold : FontWeight.w500,
                              color: _activeTab == 0 ? const Color(0xFF0F2A4A) : const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: () => setState(() => _activeTab = 1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: _activeTab == 1 ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                            boxShadow: _activeTab == 1
                                ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4)]
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Manual Confirmation Fallback',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: _activeTab == 1 ? FontWeight.bold : FontWeight.w500,
                              color: _activeTab == 1 ? const Color(0xFF0F2A4A) : const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Tab Body
              Expanded(
                child: _activeTab == 0
                    ? _buildBatchReconciliationView()
                    : _buildManualConfirmationView(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBatchReconciliationView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              const Icon(Icons.upload_file_outlined, color: Color(0xFF0284C7), size: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text('Import University Finance Disbursement File', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    Text('Supported formats: .CSV, .XLSX containing ClaimID, PayeeName, Amount, PaymentDate, PaymentRef.', style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: _isProcessingBatch ? null : _runSampleBatchReconciliation,
                icon: const Icon(Icons.sync_rounded, size: 16),
                label: Text(_isProcessingBatch ? 'Processing...' : 'Run Simulation Import'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F2A4A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (_batchResult == null)
          Expanded(
            child: Container(
              alignment: Alignment.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.table_rows_outlined, size: 48, color: Color(0xFFCBD5E1)),
                  SizedBox(height: 10),
                  Text('No reconciliation batch run yet. Click "Run Simulation Import" to execute.', style: TextStyle(color: Color(0xFF64748B), fontSize: 12.5)),
                ],
              ),
            ),
          )
        else ...[
          // Metrics summary
          Row(
            children: [
              _buildMetricChip('Total Processed', '${_batchResult!.totalRows}', const Color(0xFF475569)),
              const SizedBox(width: 8),
              _buildMetricChip('Matched & Paid', '${_batchResult!.matchedCount}', const Color(0xFF16A34A)),
              const SizedBox(width: 8),
              _buildMetricChip('Unmatched', '${_batchResult!.unmatchedCount}', const Color(0xFFDC2626)),
              const SizedBox(width: 8),
              _buildMetricChip('Discrepancies', '${_batchResult!.discrepancyCount}', const Color(0xFFD97706)),
            ],
          ),
          const SizedBox(height: 12),

          // Records Table
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE2E8F0)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ListView.separated(
                itemCount: _batchResult!.records.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final rec = _batchResult!.records[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(rec.claimId, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                              Text(rec.payeeName, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                            ],
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text('MYR ${rec.amount.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(rec.financeReference, style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569))),
                        ),
                        OrbitBadge(label: rec.outcome.label, variant: rec.outcome.badgeVariant),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMetricChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Text('$label: ', style: TextStyle(fontSize: 11.5, color: color, fontWeight: FontWeight.w500)),
          Text(value, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildManualConfirmationView() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7).withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: const Text(
              'Fallback Mechanism: Use manual confirmation only when automated EFT reconciliation is unavailable or requires manual intervention with verified payment voucher proof.',
              style: TextStyle(fontSize: 11.5, color: Color(0xFF92400E)),
            ),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Claim ID *', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _claimIdController,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Payee Name', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _payeeController,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Payment Reference / PV Number *', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _paymentRefController,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Amount Paid (Optional Configured Rate)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _amountController,
                      decoration: InputDecoration(
                        hintText: 'Leave blank to use configured rate',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          const Text('Remarks / Audit Justification', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
          const SizedBox(height: 6),
          TextField(
            controller: _remarksController,
            maxLines: 2,
            decoration: InputDecoration(
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
              contentPadding: const EdgeInsets.all(10),
            ),
          ),
          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: _submitManualConfirmation,
                icon: const Icon(Icons.check_circle_outline, size: 16),
                label: const Text('Confirm & Mark as Paid'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
