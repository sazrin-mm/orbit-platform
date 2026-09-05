import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../models/governance_models.dart';
import '../../view_models/governance_view_model.dart';

/// Modal dialog for OUMGC Administrative Verification (Governance Gate 2)
class OumgcVerificationModal extends StatefulWidget {
  const OumgcVerificationModal({
    super.key,
    required this.governanceCase,
    required this.viewModel,
    this.onVerificationCompleted,
  });

  final GovernanceCase governanceCase;
  final GovernanceViewModel viewModel;
  final VoidCallback? onVerificationCompleted;

  static Future<void> show(
    BuildContext context, {
    required GovernanceCase governanceCase,
    required GovernanceViewModel viewModel,
    VoidCallback? onVerificationCompleted,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => OumgcVerificationModal(
        governanceCase: governanceCase,
        viewModel: viewModel,
        onVerificationCompleted: onVerificationCompleted,
      ),
    );
  }

  @override
  State<OumgcVerificationModal> createState() => _OumgcVerificationModalState();
}

class _OumgcVerificationModalState extends State<OumgcVerificationModal> {
  final _notesController = TextEditingController();
  final _verifierController = TextEditingController(text: 'Senior Governance Officer (Puan Roslina)');

  late List<OumgcVerificationItem> _items;
  final Map<String, bool> _checks = {};

  @override
  void initState() {
    super.initState();
    _items = OumgcVerificationFrameworkHelper.getVerificationItems(
      widget.governanceCase,
      configuredSupervisorCapacityLimit: widget.viewModel.configuredSupervisorCapacityLimit,
    );

    final existing = widget.governanceCase.oumgcVerification;
    if (existing != null) {
      if (existing.notes != null) _notesController.text = existing.notes!;
      if (existing.verifierName.isNotEmpty) _verifierController.text = existing.verifierName;
    }

    for (final item in _items) {
      if (existing != null && existing.checksCompleted.containsKey(item.key)) {
        _checks[item.key] = existing.checksCompleted[item.key]!;
      } else {
        _checks[item.key] = true;
      }
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    _verifierController.dispose();
    super.dispose();
  }

  void _markReady() {
    final c = widget.governanceCase;
    if (!c.isPdEndorsed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hard Gate: Program Director Endorsement must be completed before marking Ready for PGC.'),
          backgroundColor: OrbitColors.critical,
        ),
      );
      return;
    }

    final allChecked = _items.every((item) => _checks[item.key] == true);
    if (!allChecked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All applicable administrative verification checkpoints must be verified.'),
          backgroundColor: OrbitColors.warning,
        ),
      );
      return;
    }

    widget.viewModel.markReadyForPgc(
      caseId: c.id,
      verifierName: _verifierController.text.trim(),
      notes: _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null,
      checksCompleted: _checks,
    );

    Navigator.of(context).pop();
    widget.onVerificationCompleted?.call();
  }

  void _returnClarification() {
    final notes = _notesController.text.trim();
    if (notes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please specify clarification items or required documents.'),
          backgroundColor: OrbitColors.critical,
        ),
      );
      return;
    }

    widget.viewModel.returnOumgcForClarification(
      caseId: widget.governanceCase.id,
      verifierName: _verifierController.text.trim(),
      reason: notes,
    );

    Navigator.of(context).pop();
    widget.onVerificationCompleted?.call();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.governanceCase;
    final pdEndorsement = c.pdEndorsement;
    final isPdEndorsed = c.isPdEndorsed;

    return Dialog(
      backgroundColor: OrbitColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: OrbitSpacing.borderRadiusLg,
        side: const BorderSide(color: OrbitColors.border),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820, maxHeight: 780),
        child: Padding(
          padding: const EdgeInsets.all(OrbitSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.rule_folder_outlined, color: OrbitColors.primary, size: 22),
                            const SizedBox(width: 8),
                            Text(
                              'OUMGC Administrative Verification',
                              style: OrbitTypography.pageTitle(color: OrbitColors.textPrimary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Formal compliance check: form completeness, CV attachments, capacity caps, and cycle eligibility.',
                          style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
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

              const SizedBox(height: OrbitSpacing.md),
              const Divider(height: 1),
              const SizedBox(height: OrbitSpacing.md),

              // Body Content
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Upstream Gate Status Banner
                      Container(
                        padding: const EdgeInsets.all(OrbitSpacing.md),
                        decoration: BoxDecoration(
                          color: isPdEndorsed
                              ? OrbitColors.success.withValues(alpha: 0.08)
                              : OrbitColors.warning.withValues(alpha: 0.08),
                          borderRadius: OrbitSpacing.borderRadiusMd,
                          border: Border.all(
                            color: isPdEndorsed
                                ? OrbitColors.success.withValues(alpha: 0.4)
                                : OrbitColors.warning.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isPdEndorsed ? Icons.check_circle : Icons.pending_actions,
                              color: isPdEndorsed ? OrbitColors.success : OrbitColors.warning,
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isPdEndorsed
                                        ? 'Program Director Endorsement Complete ✅'
                                        : 'Awaiting Program Director Endorsement ⚠️',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: isPdEndorsed ? OrbitColors.success : OrbitColors.warning,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isPdEndorsed
                                        ? 'Endorsed by ${pdEndorsement?.endorserName ?? "PD"} (${pdEndorsement?.endorsedAt ?? ""})${pdEndorsement?.comments != null ? " • Note: ${pdEndorsement!.comments}" : ""}'
                                        : 'Hard Gate Requirement: Case cannot be staged for PGC until Program Director Endorsement is finalised.',
                                    style: const TextStyle(fontSize: 12, color: OrbitColors.textPrimary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: OrbitSpacing.md),

                      // Candidate Summary Tile
                      Container(
                        padding: const EdgeInsets.all(OrbitSpacing.md),
                        decoration: BoxDecoration(
                          color: OrbitColors.surfaceSubdued,
                          borderRadius: OrbitSpacing.borderRadiusMd,
                          border: Border.all(color: OrbitColors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Candidate', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
                                  Text(
                                    '${c.candidateName} (${c.candidateId})',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Programme & Faculty', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
                                  Text(
                                    '${c.programme} • ${c.facultyShort}',
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('Application Type', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
                                OrbitBadge(label: c.applicationType, variant: OrbitBadgeVariant.primary),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: OrbitSpacing.lg),

                      // Configurable Application-Aware OUMGC Administrative Verification Checklist
                      Text(
                        'Administrative Verification Framework (6 Categories)',
                        style: OrbitTypography.sectionTitle(color: OrbitColors.textPrimary),
                      ),
                      const SizedBox(height: 8),

                      _buildCategorizedChecklists(),

                      const SizedBox(height: OrbitSpacing.md),

                      // Verifier & Notes
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Verifying Officer', style: OrbitTypography.bodySmall(color: OrbitColors.textPrimary)),
                                const SizedBox(height: 4),
                                SizedBox(
                                  height: 36,
                                  child: TextField(
                                    controller: _verifierController,
                                    style: const TextStyle(fontSize: 12),
                                    decoration: const InputDecoration(
                                      border: OutlineInputBorder(),
                                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                      isDense: true,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: OrbitSpacing.md),

                      Text('Verification Notes / Clarification Details', style: OrbitTypography.bodySmall(color: OrbitColors.textPrimary)),
                      const SizedBox(height: 4),
                      TextField(
                        controller: _notesController,
                        maxLines: 2,
                        style: const TextStyle(fontSize: 12),
                        decoration: const InputDecoration(
                          hintText: 'Enter compliance notes, verification remarks, or required clarification instructions...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: OrbitSpacing.md),
              const Divider(height: 1),
              const SizedBox(height: OrbitSpacing.md),

              // Action Toolbar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: OrbitColors.warning,
                          side: const BorderSide(color: OrbitColors.warning),
                        ),
                        onPressed: _returnClarification,
                        icon: const Icon(Icons.help_outline, size: 16),
                        label: const Text('Return for Clarification'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: OrbitColors.success,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: isPdEndorsed ? _markReady : null,
                        icon: const Icon(Icons.verified, size: 16),
                        label: const Text('Mark Ready for PGC'),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategorizedChecklists() {
    final Map<String, List<OumgcVerificationItem>> grouped = {};
    for (final item in _items) {
      grouped.putIfAbsent(item.categoryTitle, () => []).add(item);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: grouped.entries.map((entry) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: OrbitColors.surface,
            borderRadius: OrbitSpacing.borderRadiusMd,
            border: Border.all(color: OrbitColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  entry.key,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: OrbitColors.primary),
                ),
              ),
              ...entry.value.map((item) => _buildCheckTile(
                keyName: item.key,
                title: item.title,
                description: item.description,
              )),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCheckTile({
    required String keyName,
    required String title,
    required String description,
  }) {
    final isChecked = _checks[keyName] ?? false;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isChecked ? OrbitColors.surface : OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(
          color: isChecked ? OrbitColors.success.withValues(alpha: 0.5) : OrbitColors.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: isChecked,
            activeColor: OrbitColors.success,
            onChanged: (val) {
              setState(() {
                _checks[keyName] = val ?? false;
              });
            },
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: isChecked ? OrbitColors.textPrimary : OrbitColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
