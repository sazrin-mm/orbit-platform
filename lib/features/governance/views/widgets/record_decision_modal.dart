import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../models/governance_models.dart';
import '../../view_models/governance_view_model.dart';

/// Modal for formally recording committee decisions with the Configurable Decision Catalogue.
class RecordDecisionModal extends StatefulWidget {
  const RecordDecisionModal({
    super.key,
    required this.governanceCase,
    required this.committee,
    required this.cycleCode,
    required this.viewModel,
    required this.onDecisionRecorded,
  });

  final GovernanceCase governanceCase;
  final CommitteeType committee;
  final String cycleCode;
  final GovernanceViewModel viewModel;
  final VoidCallback onDecisionRecorded;

  static void show(
    BuildContext context, {
    required GovernanceCase governanceCase,
    required CommitteeType committee,
    required String cycleCode,
    required GovernanceViewModel viewModel,
    required VoidCallback onDecisionRecorded,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => RecordDecisionModal(
        governanceCase: governanceCase,
        committee: committee,
        cycleCode: cycleCode,
        viewModel: viewModel,
        onDecisionRecorded: onDecisionRecorded,
      ),
    );
  }

  @override
  State<RecordDecisionModal> createState() => _RecordDecisionModalState();
}

class _RecordDecisionModalState extends State<RecordDecisionModal> {
  // PGC Live Deliberation Fields
  String _selectedOutcome = 'Approved';
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _conditionsController = TextEditingController();
  bool _routeToMjpau = true;
  late String _recorder;
  late String _verifier;

  // MJPAU Minutes-Based Capture Fields
  String _mjpauSelectedOutcome = 'Diluluskan';
  final TextEditingController _mjpauMeetingDateController = TextEditingController(text: '15 Oct 2026');
  late final TextEditingController _mjpauMinutesRefController;
  final TextEditingController _mjpauDateReceivedController = TextEditingController(text: '18 Oct 2026');
  final TextEditingController _mjpauRemarksConditionsController = TextEditingController();
  late final TextEditingController _mjpauEvidenceLinkController;
  final TextEditingController _mjpauRecorderController = TextEditingController(text: 'Puan Roslina binti Mansor (Senior Governance Officer)');
  final TextEditingController _mjpauVerifierController = TextEditingController(text: 'Prof. Dato’ Dr. Mansor Fadzil (Deputy Vice-Chancellor / Chair)');

  @override
  void initState() {
    super.initState();
    final mjpauNum = widget.governanceCase.mjpauMeetingRef ??
        GovernanceMeetingHelper.formatMeetingNumber(widget.cycleCode);
    final numClean = mjpauNum.replaceAll(RegExp(r'[^0-9/]'), '');
    _mjpauMinutesRefController = TextEditingController(text: 'MJPAU/$mjpauNum/MIN.12.4');
    _mjpauEvidenceLinkController = TextEditingController(
      text: 'https://orbit.oum.edu.my/minutes/mjpau_${numClean.replaceAll('/', '_')}.pdf',
    );

    if (widget.committee == CommitteeType.pgc) {
      final snap = widget.governanceCase.pgcDecisionSnapshot;
      _recorder = snap?.recordedBy ?? 'Encik Hafiz bin Yusof (PGC Secretariat Officer)';
      _verifier = snap?.verifiedBy ?? 'Prof. Dr. Ahmad Zakaria (Dean, Faculty of Education)';
      _notesController.text = snap?.decisionNotes ?? 'PGC formally deliberated and endorsed application as presented by faculty.';
      if (snap?.conditions != null && snap!.conditions!.isNotEmpty) {
        _conditionsController.text = snap.conditions!;
      }
      if (snap?.decision != null && snap!.decision.isNotEmpty) {
        _selectedOutcome = snap.decision;
      }
    } else {
      final snap = widget.governanceCase.mjpauDecisionSnapshot;
      _recorder = snap?.recordedBy ?? 'Puan Roslina binti Mansor (Senior Governance Officer)';
      _verifier = snap?.verifiedBy ?? 'Prof. Dato’ Dr. Mansor Fadzil (Deputy Vice-Chancellor / Chair)';
      _mjpauRemarksConditionsController.text = snap?.decisionNotes ?? 'Minit Mesyuarat MJPAU $mjpauNum meluluskan permohonan seperti yang diperakukan oleh PGC.';
      if (snap?.decision != null && snap!.decision.isNotEmpty) {
        _mjpauSelectedOutcome = snap.decision;
      }
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    _conditionsController.dispose();
    _mjpauMeetingDateController.dispose();
    _mjpauMinutesRefController.dispose();
    _mjpauDateReceivedController.dispose();
    _mjpauRemarksConditionsController.dispose();
    _mjpauEvidenceLinkController.dispose();
    _mjpauRecorderController.dispose();
    _mjpauVerifierController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.governanceCase;
    final isPgc = widget.committee == CommitteeType.pgc;
    final isAlreadyDecided = isPgc
        ? (c.pgcOutcome != PgcDeliberationOutcome.pending)
        : (c.mjpauDecisionSnapshot != null);

    return OrbitWindowModal(
      title: isPgc
          ? (isAlreadyDecided ? 'View PGC Decision: ${c.candidateName}' : 'Record PGC Decision: ${c.candidateName}')
          : (isAlreadyDecided ? 'View Official MJPAU Decision: ${c.candidateName}' : 'Record Official MJPAU Decision: ${c.candidateName}'),
      subtitle: isPgc
          ? '${widget.cycleCode} • Matric: ${c.candidateId} • ${c.applicationType}${isAlreadyDecided ? " • Formally Recorded" : ""}'
          : 'Official Decision Capture from University Minutes received by OUMGC • ${widget.cycleCode}',
      titleIcon: isPgc ? Icons.how_to_reg_rounded : Icons.article_outlined,
      normalMaxWidth: 860,
      normalMaxHeight: 780,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        child: isPgc ? _buildPgcDecisionForm(c) : _buildMjpauMinutesForm(c),
      ),
      footer: Container(
        padding: const EdgeInsets.all(OrbitSpacing.md),
        decoration: const BoxDecoration(
          color: OrbitColors.surfaceSubdued,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                isPgc
                    ? 'Formal decision will be permanently logged into Timeline & Audit trail (DEC-403).'
                    : 'Recorded from official University minutes. Creates immutable DEC-403 record and triggers operational handoffs.',
                style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted, fontStyle: FontStyle.italic),
              ),
            ),
            const SizedBox(width: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: OrbitSpacing.sm),
                ElevatedButton.icon(
                  onPressed: () {
                    if (isPgc) {
                      widget.viewModel.recordDecision(
                        caseId: c.id,
                        committee: widget.committee,
                        cycleCode: widget.cycleCode,
                        decisionOutcome: _selectedOutcome,
                        decisionNotes: _notesController.text,
                        conditions: _conditionsController.text.isNotEmpty ? _conditionsController.text : null,
                        recordedBy: _recorder,
                        verifiedBy: _verifier,
                      );
                    } else {
                      widget.viewModel.recordMjpauMinutesDecision(
                        caseId: c.id,
                        cycleCode: widget.cycleCode,
                        meetingDate: _mjpauMeetingDateController.text.trim(),
                        minutesReference: _mjpauMinutesRefController.text.trim(),
                        dateReceived: _mjpauDateReceivedController.text.trim(),
                        officialDecision: _mjpauSelectedOutcome,
                        remarksConditions: _mjpauRemarksConditionsController.text.trim().isNotEmpty
                            ? _mjpauRemarksConditionsController.text.trim()
                            : null,
                        sourceMinutesLink: _mjpauEvidenceLinkController.text.trim().isNotEmpty
                            ? _mjpauEvidenceLinkController.text.trim()
                            : null,
                        recordedBy: _mjpauRecorderController.text.trim(),
                        verifiedBy: _mjpauVerifierController.text.trim(),
                      );
                    }
                    Navigator.of(context).pop();
                    widget.onDecisionRecorded();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isPgc ? OrbitColors.blueHorizon : OrbitColors.muniraViolet,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 14),
                  label: Text(
                    isPgc ? 'Confirm PGC Decision' : 'Confirm MJPAU Minutes Decision',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPgcDecisionForm(GovernanceCase c) {
    final options = widget.viewModel.decisionCatalogue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Decision Catalogue Disclaimer Banner
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: OrbitColors.blueHorizon.withValues(alpha: 0.08),
            borderRadius: OrbitSpacing.borderRadiusSm,
            border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.2)),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 16, color: OrbitColors.blueHorizon),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Prototype Decision Options — Official wording configurable. Secretariat records formal outcome; Chairperson verifies final minutes.',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: OrbitColors.blueHorizon,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: OrbitSpacing.md),

        // Decision Outcomes Catalogue Radio Options
        const Text('Select Formal Decision Outcome', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),

        Column(
          children: options.map((opt) {
            final isSelected = _selectedOutcome == opt.label;

            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                color: isSelected ? OrbitColors.blueHorizon.withValues(alpha: 0.08) : OrbitColors.surface,
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(
                  color: isSelected ? OrbitColors.blueHorizon : OrbitColors.border,
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: InkWell(
                onTap: () {
                  setState(() => _selectedOutcome = opt.label);
                },
                borderRadius: OrbitSpacing.borderRadiusMd,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      Icon(
                        isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                        size: 18,
                        color: isSelected ? OrbitColors.blueHorizon : OrbitColors.textMuted,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                Text(
                                  opt.label,
                                  style: TextStyle(fontSize: 12, fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600),
                                ),
                                OrbitBadge(label: opt.badgeVariant.name, variant: opt.badgeVariant),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(opt.description, style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: OrbitSpacing.md),

        // Decision Notes
        const Text('Official Decision Notes / Minutes Excerpt', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        TextField(
          controller: _notesController,
          maxLines: 3,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'Enter formal committee notes, endorsements, or instructions...',
          ),
          style: const TextStyle(fontSize: 12),
        ),

        const SizedBox(height: OrbitSpacing.md),

        // Conditional Conditions input if selected
        if (_selectedOutcome.contains('Conditions')) ...[
          const Text('Specify Minor Conditions / Compliance Requirements', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: OrbitColors.warning)),
          const SizedBox(height: 4),
          TextField(
            controller: _conditionsController,
            maxLines: 2,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'e.g. 1. Amend proposal title word count; 2. Submit revised Turnitin certificate within 14 days.',
            ),
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: OrbitSpacing.md),
        ],

        // Downstream Routing & Authority
        if (_selectedOutcome.contains('Approved')) ...[
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusSm,
              border: Border.all(color: OrbitColors.border),
            ),
            child: Row(
              children: [
                Checkbox(
                  value: _routeToMjpau,
                  onChanged: (v) => setState(() => _routeToMjpau = v ?? true),
                ),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Route to Ready for MJPAU (University Endorsement)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      Text(
                        'Automatically creates a locked PGC Decision Snapshot that will attach to the MJPAU paper without retyping.',
                        style: TextStyle(fontSize: 10.5, color: OrbitColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: OrbitSpacing.md),
        ],

        // Authority & Role Separation
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Authorised Secretariat Recorder', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(_recorder, style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary)),
                ],
              ),
            ),
            const SizedBox(width: OrbitSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Confirming Committee Chairperson', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(_verifier, style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMjpauMinutesForm(GovernanceCase c) {
    final mjpauOptions = [
      {'outcome': 'Diluluskan', 'label': 'Diluluskan (Approved)', 'desc': 'Permohonan diluluskan sepenuhnya tanpa syarat.', 'variant': OrbitBadgeVariant.success},
      {'outcome': 'Diluluskan dengan Syarat', 'label': 'Diluluskan dengan Syarat (Approved with Conditions)', 'desc': 'Permohonan diluluskan tertakluk kepada pematuhan syarat minit.', 'variant': OrbitBadgeVariant.info},
      {'outcome': 'Ditangguhkan', 'label': 'Ditangguhkan (Deferred)', 'desc': 'Keputusan ditangguhkan untuk semakan atau penjelasan tambahan fakulti.', 'variant': OrbitBadgeVariant.warning},
      {'outcome': 'Tidak Diluluskan / Ditolak', 'label': 'Tidak Diluluskan / Ditolak (Rejected)', 'desc': 'Permohonan tidak diluluskan oleh pihak universiti.', 'variant': OrbitBadgeVariant.critical},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Governance Clarification Banner
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: OrbitColors.muniraViolet.withValues(alpha: 0.08),
            borderRadius: OrbitSpacing.borderRadiusMd,
            border: Border.all(color: OrbitColors.muniraViolet.withValues(alpha: 0.25)),
          ),
          child: const Row(
            children: [
              Icon(Icons.assignment_turned_in_outlined, size: 18, color: OrbitColors.muniraViolet),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Official Minutes-Based Decision Capture (OUMGC Governance Process)',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: OrbitColors.muniraViolet),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'MJPAU outcomes are recorded post-meeting from official university minutes received by OUMGC. Recording creates an immutable DEC-403 audit snapshot and automatically provisions operational handoffs.',
                      style: TextStyle(fontSize: 11, color: OrbitColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: OrbitSpacing.lg),

        // Meeting Reference Metadata Grid
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Tarikh Mesyuarat MJPAU (Meeting Date)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: _mjpauMeetingDateController,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      prefixIcon: Icon(Icons.event, size: 16),
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: OrbitSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Rujukan Minit Mesyuarat (Minutes Ref)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: _mjpauMinutesRefController,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      prefixIcon: Icon(Icons.tag, size: 16),
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: OrbitSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Tarikh Minit Diterima oleh OUMGC', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: _mjpauDateReceivedController,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      prefixIcon: Icon(Icons.inbox_outlined, size: 16),
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: OrbitSpacing.lg),

        // Official MJPAU Decision Outcomes
        const Text('Keputusan Rasmi MJPAU (Official MJPAU Decision)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),

        Column(
          children: mjpauOptions.map((opt) {
            final outcomeKey = opt['outcome'] as String;
            final isSelected = _mjpauSelectedOutcome == outcomeKey;
            final variant = opt['variant'] as OrbitBadgeVariant;

            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                color: isSelected ? OrbitColors.muniraViolet.withValues(alpha: 0.08) : OrbitColors.surface,
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(
                  color: isSelected ? OrbitColors.muniraViolet : OrbitColors.border,
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: InkWell(
                onTap: () {
                  setState(() => _mjpauSelectedOutcome = outcomeKey);
                },
                borderRadius: OrbitSpacing.borderRadiusMd,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      Icon(
                        isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                        size: 18,
                        color: isSelected ? OrbitColors.muniraViolet : OrbitColors.textMuted,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                Text(
                                  opt['label'] as String,
                                  style: TextStyle(fontSize: 12, fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600),
                                ),
                                OrbitBadge(label: outcomeKey, variant: variant),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(opt['desc'] as String, style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: OrbitSpacing.md),

        // Catatan / Syarat Minit
        const Text('Catatan / Syarat Minit (Remarks / Conditions from Minutes)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        TextField(
          controller: _mjpauRemarksConditionsController,
          maxLines: 3,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'Petikan minit mesyuarat rasmi atau syarat ketetapan...',
          ),
          style: const TextStyle(fontSize: 12),
        ),

        const SizedBox(height: OrbitSpacing.md),

        // Source Minutes Link / Document Evidence
        const Text('Pautan / Fail Dokumen Minit Mesyuarat (Evidence Document)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        TextField(
          controller: _mjpauEvidenceLinkController,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            prefixIcon: Icon(Icons.link, size: 16),
          ),
          style: const TextStyle(fontSize: 12),
        ),

        const SizedBox(height: OrbitSpacing.md),

        // Authority Metadata
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Pegawai Perekod OUMGC (Recording Officer)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  TextField(
                    controller: _mjpauRecorderController,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
              ),
            ),
            const SizedBox(width: OrbitSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Pegawai Pengesah (Verifying Officer)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  TextField(
                    controller: _mjpauVerifierController,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
