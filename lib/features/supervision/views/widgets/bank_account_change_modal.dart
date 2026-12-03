import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../models/academic_profile_models.dart';

/// Step 1 Modal: Submitting a governed Bank Account Change Request (Reason only, no replacement details)
class BankAccountChangeModal extends StatefulWidget {
  const BankAccountChangeModal({
    super.key,
    required this.currentProfile,
    required this.onSubmitted,
  });

  final SupervisorAcademicProfile currentProfile;
  final ValueChanged<BankAccountChangeRequest> onSubmitted;

  static Future<void> show(
    BuildContext context, {
    required SupervisorAcademicProfile currentProfile,
    required ValueChanged<BankAccountChangeRequest> onSubmitted,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => BankAccountChangeModal(
        currentProfile: currentProfile,
        onSubmitted: onSubmitted,
      ),
    );
  }

  @override
  State<BankAccountChangeModal> createState() => _BankAccountChangeModalState();
}

class _BankAccountChangeModalState extends State<BankAccountChangeModal> {
  final TextEditingController _reasonController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();

  String? _errorMessage;

  @override
  void dispose() {
    _reasonController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    final reason = _reasonController.text.trim();
    if (reason.isEmpty) {
      setState(() {
        _errorMessage = 'Please provide a reason for the bank account update request.';
      });
      return;
    }

    final req = BankAccountChangeRequest(
      requestId: 'REQ-BANK-${DateTime.now().millisecondsSinceEpoch}',
      requestedAt: DateTime.now(),
      reason: reason,
      supportingRemarks: _remarksController.text.trim().isNotEmpty ? _remarksController.text.trim() : null,
      status: 'Pending Admin Review',
    );

    widget.onSubmitted(req);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final currentBank = widget.currentProfile.paymentAccount;

    return OrbitWindowModal(
      title: 'REQUEST REGISTERED BANK ACCOUNT CHANGE (STEP 1 OF 2)',
      subtitle: '${widget.currentProfile.displayNameWithTitle} · Finance Remuneration Governance',
      normalMaxWidth: 680,
      footer: Padding(
        padding: const EdgeInsets.all(OrbitSpacing.md),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: _handleSubmit,
              icon: const Icon(Icons.send_rounded, size: 16),
              label: const Text('Submit Change Request'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD97706),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Notice Banner
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.shield_outlined, color: Color(0xFFD97706), size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Governed Two-Step Bank Account Change Lifecycle',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF92400E)),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Under OUM financial compliance, active bank account details are securely locked. Submitting this request alerts the OUMGC Administrator to review and authorise a one-time unlock. Replacement banking details are entered only after administrative authorisation is granted.',
                          style: TextStyle(fontSize: 11.5, color: Color(0xFFB45309), height: 1.35),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: OrbitSpacing.lg),

            // Current Locked Account Summary
            const Text(
              'Current Registered Account (Locked)',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: OrbitSpacing.borderRadiusSm,
                border: Border.all(color: OrbitColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.account_balance, size: 20, color: Color(0xFF64748B)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          currentBank?.bankName ?? 'Registered Account',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        Text(
                          'Account: ${currentBank?.maskedAccountNumber ?? "Locked"} · Holder: ${currentBank?.accountHolderName ?? widget.currentProfile.fullName}',
                          style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  OrbitBadge(
                    label: currentBank?.status.label ?? 'Locked',
                    variant: OrbitBadgeVariant.success,
                  ),
                ],
              ),
            ),
            const SizedBox(height: OrbitSpacing.lg),

            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: OrbitColors.criticalLight,
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  border: Border.all(color: OrbitColors.criticalBorder),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: OrbitColors.critical, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(_errorMessage!, style: const TextStyle(color: OrbitColors.critical, fontSize: 12)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: OrbitSpacing.md),
            ],

            // Step 1 Form Fields: Reason only
            const Text(
              'Reason for Requesting Bank Account Change *',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _reasonController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Explain why the bank account needs to be updated (e.g., changed receiving bank, closed previous account)...',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 14),

            const Text(
              'Supporting Remarks / Notes (Optional)',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _remarksController,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Any additional details for the OUMGC / Finance reviewer...',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Step 3 Modal: Entering Replacement Bank Account Details after Admin Authorisation
class ReplacementBankAccountModal extends StatefulWidget {
  const ReplacementBankAccountModal({
    super.key,
    required this.currentProfile,
    required this.onSubmitted,
  });

  final SupervisorAcademicProfile currentProfile;
  final ValueChanged<PaymentAccountDetails> onSubmitted;

  static Future<void> show(
    BuildContext context, {
    required SupervisorAcademicProfile currentProfile,
    required ValueChanged<PaymentAccountDetails> onSubmitted,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => ReplacementBankAccountModal(
        currentProfile: currentProfile,
        onSubmitted: onSubmitted,
      ),
    );
  }

  @override
  State<ReplacementBankAccountModal> createState() => _ReplacementBankAccountModalState();
}

class _ReplacementBankAccountModalState extends State<ReplacementBankAccountModal> {
  late String _selectedBankName;
  final TextEditingController _customBankNameController = TextEditingController();
  final TextEditingController _accountHolderController = TextEditingController();
  final TextEditingController _accountNumberController = TextEditingController();
  final TextEditingController _taxIdController = TextEditingController();
  final TextEditingController _swiftCodeController = TextEditingController();
  final TextEditingController _bankCountryController = TextEditingController();
  final TextEditingController _bankAddressController = TextEditingController();

  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedBankName = MalaysianBankRegistry.majorBanks.first;
    _accountHolderController.text = widget.currentProfile.fullName;
    _taxIdController.text = widget.currentProfile.paymentAccount?.taxIdentificationNumber ?? '';
  }

  @override
  void dispose() {
    _customBankNameController.dispose();
    _accountHolderController.dispose();
    _accountNumberController.dispose();
    _taxIdController.dispose();
    _swiftCodeController.dispose();
    _bankCountryController.dispose();
    _bankAddressController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    final accNum = _accountNumberController.text.trim();
    final holder = _accountHolderController.text.trim();

    if (accNum.isEmpty || holder.isEmpty) {
      setState(() {
        _errorMessage = 'Please provide Account Holder Name and Account Number.';
      });
      return;
    }

    final isOverseas = _selectedBankName == MalaysianBankRegistry.overseasBank;
    final isOther = _selectedBankName == MalaysianBankRegistry.otherMalaysianBank;
    final bankName = isOverseas
        ? (_customBankNameController.text.trim().isNotEmpty ? _customBankNameController.text.trim() : 'Overseas International Bank')
        : (isOther ? _customBankNameController.text.trim() : _selectedBankName);

    final replacement = PaymentAccountDetails(
      bankName: bankName,
      accountNumber: accNum,
      accountHolderName: holder,
      taxIdentificationNumber: _taxIdController.text.trim(),
      swiftCode: isOverseas ? _swiftCodeController.text.trim() : null,
      isOverseas: isOverseas,
      bankCountry: isOverseas ? _bankCountryController.text.trim() : 'Malaysia',
      bankAddress: isOverseas ? _bankAddressController.text.trim() : null,
      isLocked: true,
      status: BankVerificationStatus.underFinanceVerification,
      submittedAt: DateTime.now(),
    );

    widget.onSubmitted(replacement);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isOverseas = _selectedBankName == MalaysianBankRegistry.overseasBank;
    final isOther = _selectedBankName == MalaysianBankRegistry.otherMalaysianBank;

    return OrbitWindowModal(
      title: 'ENTER REPLACEMENT BANK ACCOUNT DETAILS (STEP 3 OF 4)',
      subtitle: '${widget.currentProfile.displayNameWithTitle} · Authorised Unlock for Update',
      normalMaxWidth: 760,
      footer: Padding(
        padding: const EdgeInsets.all(OrbitSpacing.md),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: _handleSubmit,
              icon: const Icon(Icons.check_circle_outline, size: 16),
              label: const Text('Submit for Finance Verification'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F2A4A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.lock_open_rounded, color: Color(0xFF16A34A), size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Admin Authorisation Granted. Please input your new receiving bank details below. Once submitted, the new details will be locked and routed for Finance Verification.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF166534), fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: OrbitSpacing.lg),

            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: OrbitColors.criticalLight,
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  border: Border.all(color: OrbitColors.criticalBorder),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: OrbitColors.critical, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(_errorMessage!, style: const TextStyle(color: OrbitColors.critical, fontSize: 12)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: OrbitSpacing.md),
            ],

            // Bank Name Dropdown
            const Text('Bank Institution *', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: _selectedBankName,
              decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
              items: MalaysianBankRegistry.majorBanks.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedBankName = val);
              },
            ),
            if (isOther || isOverseas) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _customBankNameController,
                decoration: InputDecoration(
                  labelText: isOverseas ? 'Overseas Bank Name *' : 'Custom Malaysian Bank Name *',
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ],
            const SizedBox(height: 12),

            // Account Holder & Number
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _accountHolderController,
                    decoration: const InputDecoration(
                      labelText: 'Account Holder Name (as per Bank) *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _accountNumberController,
                    decoration: const InputDecoration(
                      labelText: 'Account Number *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Tax ID
            TextField(
              controller: _taxIdController,
              decoration: const InputDecoration(
                labelText: 'Income Tax Identification Number (TIN / LHDN)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),

            if (isOverseas) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _swiftCodeController,
                      decoration: const InputDecoration(
                        labelText: 'SWIFT / BIC Code *',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _bankCountryController,
                      decoration: const InputDecoration(
                        labelText: 'Bank Domicile Country *',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _bankAddressController,
                decoration: const InputDecoration(
                  labelText: 'Bank Branch Address (Overseas)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
