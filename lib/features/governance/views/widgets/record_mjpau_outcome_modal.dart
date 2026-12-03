import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../models/governance_models.dart';
import '../../view_models/governance_view_model.dart';
import '../../../../shared/widgets/orbit_badge.dart';

/// Modal dialog for recording official university MJPAU decision outcomes per case from signed meeting minutes.
class RecordMjpauOutcomeModal extends StatefulWidget {
  const RecordMjpauOutcomeModal({
    super.key,
    required this.viewModel,
    this.initialCycleCode,
    this.facultyFilter,
    this.onRecorded,
  });

  final GovernanceViewModel viewModel;
  final String? initialCycleCode;
  final String? facultyFilter;
  final VoidCallback? onRecorded;

  static Future<void> show(
    BuildContext context, {
    required GovernanceViewModel viewModel,
    String? initialCycleCode,
    String? facultyFilter,
    VoidCallback? onRecorded,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => RecordMjpauOutcomeModal(
        viewModel: viewModel,
        initialCycleCode: initialCycleCode,
        facultyFilter: facultyFilter,
        onRecorded: onRecorded,
      ),
    );
  }

  @override
  State<RecordMjpauOutcomeModal> createState() => _RecordMjpauOutcomeModalState();
}

class _RecordMjpauOutcomeModalState extends State<RecordMjpauOutcomeModal> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _cycleController;
  late TextEditingController _dateController;
  late TextEditingController _minutesRefController;
  late TextEditingController _dateReceivedController;
  late TextEditingController _linkController;
  late TextEditingController _recordedByController;
  late TextEditingController _verifiedByController;

  String _batchDecision = 'Diluluskan';

  final List<String> _mjpauOutcomeOptions = [
    'Diluluskan',
    'Diluluskan dengan Syarat',
    'Ditangguhkan',
    'Tidak Diluluskan / Ditolak',
  ];

  static const List<String> _returnPointOptions = [
    'Programme / Faculty',
    'OUMGC Verification',
    'PGC',
    'MJPAU',
  ];

  // Per-case decision state
  final Map<String, String> _caseOutcomes = {};
  final Map<String, String> _caseReturnPoints = {};
  final Map<String, TextEditingController> _caseRemarksControllers = {};

  @override
  void initState() {
    super.initState();
    final effectiveCycle = widget.initialCycleCode ?? widget.viewModel.activeMjpauCycleCode;
    final meetingNum = GovernanceMeetingHelper.formatMeetingNumber(effectiveCycle);
    final numClean = meetingNum.replaceAll(RegExp(r'[^0-9/]'), '');
    final numUnderscore = numClean.replaceAll('/', '_');

    _cycleController = TextEditingController(text: effectiveCycle);
    _dateController = TextEditingController(text: '15 Oktober 2026');
    _minutesRefController = TextEditingController(text: 'MIN-MJPAU-2026/${numClean.split('/').first}-ITEM-6.2');
    _dateReceivedController = TextEditingController(text: '18 Oktober 2026');
    _linkController = TextEditingController(text: 'https://orbit.oum.edu.my/minutes/mjpau_$numUnderscore.pdf');
    _recordedByController = TextEditingController(text: 'Encik Hafiz bin Yusof (Pegawai Urus Setia Pascasiswazah)');
    _verifiedByController = TextEditingController(text: 'Prof. Dato’ Dr. Mansor Fadzil (Chair, MJPAU)');

    final cases = widget.viewModel.getMjpauCasesForOutcomeModal(
      cycleCode: effectiveCycle,
      facultyFilter: widget.facultyFilter,
    );
    for (final c in cases) {
      _caseOutcomes[c.id] = 'Diluluskan';
      _caseReturnPoints[c.id] = 'Programme / Faculty';
      _caseRemarksControllers[c.id] = TextEditingController(
        text: 'Diluluskan oleh MJPAU $meetingNum mengikut syor PGC ${c.facultyShort}.',
      );
    }
  }

  @override
  void dispose() {
    _cycleController.dispose();
    _dateController.dispose();
    _minutesRefController.dispose();
    _dateReceivedController.dispose();
    _linkController.dispose();
    _recordedByController.dispose();
    _verifiedByController.dispose();
    for (final controller in _caseRemarksControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _applyBatchDecision() {
    final meetingNum = GovernanceMeetingHelper.formatMeetingNumber(_cycleController.text);
    setState(() {
      for (final key in _caseOutcomes.keys) {
        _caseOutcomes[key] = _batchDecision;
        if (_batchDecision == 'Ditangguhkan') {
          _caseReturnPoints[key] = 'Programme / Faculty';
          _caseRemarksControllers[key]?.text = 'Ditangguhkan untuk penjelasan lanjut mengenai beban penyeliaan / dokumen sokongan.';
        } else if (_batchDecision == 'Diluluskan dengan Syarat') {
          _caseRemarksControllers[key]?.text = 'Diluluskan bersyarat: Tertakluk kepada penerimaan surat pelepasan rasmi.';
        } else if (_batchDecision == 'Tidak Diluluskan / Ditolak') {
          _caseRemarksControllers[key]?.text = 'Tidak diluluskan oleh jawatankuasa.';
        } else {
          final matchCase = widget.viewModel.getMjpauCasesForOutcomeModal(
            cycleCode: _cycleController.text,
            facultyFilter: widget.facultyFilter,
          ).where((c) => c.id == key).firstOrNull;
          final facShort = matchCase?.facultyShort ?? 'FBM';
          _caseRemarksControllers[key]?.text = 'Diluluskan oleh MJPAU $meetingNum mengikut syor PGC $facShort.';
        }
      }
    });
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      final header = MjpauMinutesHeader(
        mjpauCycle: _cycleController.text.trim(),
        meetingDate: _dateController.text.trim(),
        minutesReference: _minutesRefController.text.trim(),
        dateReceived: _dateReceivedController.text.trim(),
        sourceMinutesLink: _linkController.text.trim(),
        recordedBy: _recordedByController.text.trim(),
        verifiedBy: _verifiedByController.text.trim(),
      );

      final caseDecisions = <String, MjpauCaseDecisionInput>{};
      for (final entry in _caseOutcomes.entries) {
        caseDecisions[entry.key] = MjpauCaseDecisionInput(
          caseId: entry.key,
          decisionOutcome: entry.value,
          remarksConditions: _caseRemarksControllers[entry.key]?.text.trim(),
          returnPoint: entry.value == 'Ditangguhkan'
              ? (_caseReturnPoints[entry.key] ?? 'Programme / Faculty')
              : null,
        );
      }

      final success = widget.viewModel.recordMjpauPerCaseDecisions(
        header: header,
        caseDecisions: caseDecisions,
      );

      if (success) {
        Navigator.of(context).pop();
        widget.onRecorded?.call();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Keputusan MJPAU ${_cycleController.text.trim()} berjaya direkodkan secara individu untuk ${caseDecisions.length} kes daripada minit rasmi (${_minutesRefController.text.trim()}).',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: OrbitColors.success,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mjpauCases = widget.viewModel.getMjpauCasesForOutcomeModal(
      cycleCode: _cycleController.text,
      facultyFilter: widget.facultyFilter,
    );

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusLg),
      backgroundColor: Colors.white,
      child: Container(
        width: 1020,
        height: 740,
        padding: const EdgeInsets.all(OrbitSpacing.xl),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                      borderRadius: OrbitSpacing.borderRadiusMd,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.gavel_rounded, color: OrbitColors.blueHorizon, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Record Official MJPAU Decisions (Per-Case Granular Capture)',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Record university-level committee decisions from authenticated minutes reference. Each candidate case maintains an independent governance decision record.',
                          style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  OrbitBadge(
                    label: '${mjpauCases.length} Cases in Docket',
                    variant: OrbitBadgeVariant.violet,
                  ),
                  const SizedBox(width: 10),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),

              const Divider(height: OrbitSpacing.lg, color: OrbitColors.border),

              // Scrollable content area
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // SECTION A: MEETING / MINUTES HEADER
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: OrbitSpacing.borderRadiusMd,
                          border: Border.all(color: OrbitColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.description_outlined, size: 16, color: OrbitColors.blueHorizon),
                                SizedBox(width: 6),
                                Text(
                                  'A. MEETING & OFFICIAL MINUTES METADATA',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF1E293B), letterSpacing: 0.3),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: _buildTextField(
                                    controller: _cycleController,
                                    label: 'MJPAU Meeting Cycle',
                                    hint: 'e.g. MJPAU Cycle 09/2026',
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 3,
                                  child: _buildTextField(
                                    controller: _dateController,
                                    label: 'Meeting Date',
                                    hint: 'e.g. 15 Oktober 2026',
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 4,
                                  child: _buildTextField(
                                    controller: _minutesRefController,
                                    label: 'Official Minutes Reference',
                                    hint: 'e.g. MIN-MJPAU-2026/04-ITEM-6.2',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: _buildTextField(
                                    controller: _dateReceivedController,
                                    label: 'Date Minutes Received by OUMGC',
                                    hint: 'e.g. 18 Oktober 2026',
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 4,
                                  child: _buildTextField(
                                    controller: _linkController,
                                    label: 'Source Minutes Document Link / Ref',
                                    hint: 'https://orbit.oum.edu.my/minutes/...',
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 3,
                                  child: _buildTextField(
                                    controller: _recordedByController,
                                    label: 'Recorded By (OUMGC Authority)',
                                    hint: 'Officer Name & Role',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildTextField(
                                    controller: _verifiedByController,
                                    label: 'Verified By (Chair / Approving Authority)',
                                    hint: 'Chair Name & Role',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // SECTION B: BATCH TOOLBAR & PER-CASE DECISION TABLE
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.checklist_rounded, size: 16, color: OrbitColors.blueHorizon),
                              SizedBox(width: 6),
                              Text(
                                'B. PER-CASE MJPAU DECISION DOCKET',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF1E293B), letterSpacing: 0.3),
                              ),
                            ],
                          ),
                          // Batch Convenience
                          Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text('Apply Decision to All:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF475569))),
                              const SizedBox(width: 8),
                              Container(
                                height: 32,
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                decoration: BoxDecoration(
                                  borderRadius: OrbitSpacing.borderRadiusSm,
                                  border: Border.all(color: OrbitColors.border),
                                  color: Colors.white,
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: _batchDecision,
                                    style: const TextStyle(fontSize: 11.5, color: Color(0xFF0F172A), fontWeight: FontWeight.w700),
                                    items: _mjpauOutcomeOptions.map((o) => DropdownMenuItem(value: o, child: Text(o))).toList(),
                                    onChanged: (val) {
                                      if (val != null) setState(() => _batchDecision = val);
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              ElevatedButton(
                                onPressed: _applyBatchDecision,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: OrbitColors.surfaceSubdued,
                                  foregroundColor: OrbitColors.blueHorizon,
                                  elevation: 0,
                                  side: const BorderSide(color: OrbitColors.blueHorizon),
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11),
                                ),
                                child: const Text('Apply to All Cases'),
                              ),
                            ],
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      // Cases Table
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: OrbitColors.border),
                          borderRadius: OrbitSpacing.borderRadiusMd,
                        ),
                        child: Column(
                          children: [
                            // Table Header
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: const BoxDecoration(
                                color: Color(0xFF0F172A),
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(8),
                                  topRight: Radius.circular(8),
                                ),
                              ),
                              child: const Row(
                                children: [
                                  SizedBox(width: 36, child: Text('BIL', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white))),
                                  Expanded(flex: 3, child: Text('CALON & PERMOHONAN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white))),
                                  Expanded(flex: 2, child: Text('SYOR PGC', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white))),
                                  Expanded(flex: 3, child: Text('KEPUTUSAN RASMI MJPAU', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white))),
                                  Expanded(flex: 3, child: Text('CATATAN / SYARAT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white))),
                                ],
                              ),
                            ),
                            // Table Rows
                            ...mjpauCases.asMap().entries.map((entry) {
                              final index = entry.key + 1;
                              final c = entry.value;
                              final selectedOutcome = _caseOutcomes[c.id] ?? 'Diluluskan';
                              final isEven = entry.key % 2 == 0;

                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: isEven ? Colors.white : const Color(0xFFFAFAFA),
                                  border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      width: 36,
                                      child: Text(
                                        '$index.',
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF475569)),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 3,
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            c.candidateName,
                                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${c.candidateId} • ${c.applicationType} • Intake: ${c.formattedIntake}',
                                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon),
                                          ),
                                          if (c.paper.activeTitle.isNotEmpty) ...[
                                            const SizedBox(height: 2),
                                            Text(
                                              c.paper.activeTitle,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B), fontStyle: FontStyle.italic),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          OrbitBadge(
                                            label: c.pgcOutcome.bannerText.replaceAll('KEPUTUSAN PGC: ', ''),
                                            variant: c.pgcOutcome == PgcDeliberationOutcome.diperakukan
                                                ? OrbitBadgeVariant.success
                                                : OrbitBadgeVariant.warning,
                                          ),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      flex: 3,
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            height: 36,
                                            padding: const EdgeInsets.symmetric(horizontal: 8),
                                            decoration: BoxDecoration(
                                              borderRadius: OrbitSpacing.borderRadiusSm,
                                              border: Border.all(
                                                color: selectedOutcome == 'Diluluskan'
                                                    ? const Color(0xFF16A34A)
                                                    : (selectedOutcome == 'Ditangguhkan' ? const Color(0xFFEA580C) : OrbitColors.border),
                                              ),
                                              color: selectedOutcome == 'Diluluskan'
                                                  ? const Color(0xFFF0FDF4)
                                                  : (selectedOutcome == 'Ditangguhkan' ? const Color(0xFFFFF7ED) : Colors.white),
                                            ),
                                            child: DropdownButtonHideUnderline(
                                              child: DropdownButton<String>(
                                                value: selectedOutcome,
                                                isExpanded: true,
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: selectedOutcome == 'Diluluskan'
                                                      ? const Color(0xFF166534)
                                                      : (selectedOutcome == 'Ditangguhkan' ? const Color(0xFFC2410C) : const Color(0xFF0F172A)),
                                                ),
                                                items: _mjpauOutcomeOptions.map((o) => DropdownMenuItem(value: o, child: Text(o))).toList(),
                                                onChanged: (val) {
                                                  if (val != null) setState(() => _caseOutcomes[c.id] = val);
                                                },
                                              ),
                                            ),
                                          ),
                                          if (selectedOutcome == 'Ditangguhkan') ...[
                                            const SizedBox(height: 6),
                                            Container(
                                              height: 32,
                                              padding: const EdgeInsets.symmetric(horizontal: 8),
                                              decoration: BoxDecoration(
                                                borderRadius: OrbitSpacing.borderRadiusSm,
                                                border: Border.all(color: const Color(0xFFEA580C).withValues(alpha: 0.5)),
                                                color: const Color(0xFFFFF7ED),
                                              ),
                                              child: DropdownButtonHideUnderline(
                                                child: DropdownButton<String>(
                                                  value: _caseReturnPoints[c.id] ?? 'Programme / Faculty',
                                                  isExpanded: true,
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: Color(0xFFC2410C),
                                                  ),
                                                  items: _returnPointOptions.map((rp) => DropdownMenuItem(value: rp, child: Text('Return: $rp'))).toList(),
                                                  onChanged: (val) {
                                                    if (val != null) setState(() => _caseReturnPoints[c.id] = val);
                                                  },
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      flex: 3,
                                      child: TextFormField(
                                        controller: _caseRemarksControllers[c.id],
                                        maxLines: 2,
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                        decoration: InputDecoration(
                                          hintText: 'Remarks / conditions...',
                                          hintStyle: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted),
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                          border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm, borderSide: const BorderSide(color: OrbitColors.border)),
                                          enabledBorder: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm, borderSide: const BorderSide(color: OrbitColors.border)),
                                          focusedBorder: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm, borderSide: const BorderSide(color: OrbitColors.blueHorizon, width: 1.5)),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Informational alert
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: OrbitColors.surfaceSubdued,
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.shield_outlined, size: 16, color: OrbitColors.blueHorizon),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Recording official minutes creates per-case immutable decision records and immediately unblocks corresponding operational handoffs for approved candidates.',
                        style: TextStyle(fontSize: 11, color: OrbitColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Actions
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(mjpauCases.isEmpty ? 'Close (Decisions Already Locked)' : 'Cancel'),
                  ),
                  if (mjpauCases.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      onPressed: _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OrbitColors.blueHorizon,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      ),
                      icon: const Icon(Icons.check_circle_rounded, size: 16),
                      label: const Text('Confirm & Record Official MJPAU Decisions', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
        ),
        const SizedBox(height: 3),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm, borderSide: const BorderSide(color: OrbitColors.border)),
            enabledBorder: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm, borderSide: const BorderSide(color: OrbitColors.border)),
            focusedBorder: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm, borderSide: const BorderSide(color: OrbitColors.blueHorizon, width: 1.5)),
          ),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Field required' : null,
        ),
      ],
    );
  }
}
