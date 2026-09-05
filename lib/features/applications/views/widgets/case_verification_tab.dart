import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/application_models.dart';

/// Tab 6 of Application Case Workspace: OUMGC Administrative Verification Checklist & Formal Governance Actions.
class CaseVerificationTab extends StatefulWidget {
  const CaseVerificationTab({
    super.key,
    required this.application,
    required this.onToggleChecklistItem,
    required this.onUpdateVerificationNotes,
    required this.onVerifyAndMarkReady,
    required this.onReturnForAction,
    required this.onMarkBlocked,
    required this.onSendFollowUp,
  });

  final ApplicationCase application;
  final Function(String itemId, bool isCompleted) onToggleChecklistItem;
  final ValueChanged<String> onUpdateVerificationNotes;
  final ValueChanged<String> onVerifyAndMarkReady;
  final Function(String reason, String responsibleParty) onReturnForAction;
  final Function(String blockerReason, String responsibleParty) onMarkBlocked;
  final Function(String recipient, String message) onSendFollowUp;

  @override
  State<CaseVerificationTab> createState() => _CaseVerificationTabState();
}

class _CaseVerificationTabState extends State<CaseVerificationTab> {
  late TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController(
      text: widget.application.verification.verificationNotes ?? '',
    );
  }

  @override
  void didUpdateWidget(covariant CaseVerificationTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.application.verification.verificationNotes !=
        widget.application.verification.verificationNotes) {
      _notesController.text =
          widget.application.verification.verificationNotes ?? '';
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.application;
    final ver = app.verification;
    final completedCount = ver.completedCount;
    final totalCount = ver.totalCount;
    final isFullyVerified = ver.isFullyVerified;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Application-Specific Verification Checklist Card
          OrbitCard(
            title: 'OUMGC Administrative & Governance Verification Checklist (${app.formCode})',
            subtitle: 'Application-specific verification checkpoints prior to formal Postgraduate Committee (PGC) staging',
            titleIcon: Icons.checklist_rtl_rounded,
            headerAction: OrbitBadge(
              label: '$completedCount / $totalCount Checkpoints Complete',
              variant: isFullyVerified ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
              showDot: true,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Progress Bar
                LinearProgressIndicator(
                  value: ver.progress,
                  backgroundColor: OrbitColors.surfaceSubdued,
                  color: isFullyVerified ? OrbitColors.success : OrbitColors.blueHorizon,
                  minHeight: 6,
                  borderRadius: OrbitSpacing.borderRadiusFull,
                ),
                const SizedBox(height: OrbitSpacing.lg),

                // Dynamic Checkpoint Items
                if (ver.items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: OrbitSpacing.md),
                    child: Text(
                      'No specific verification items configured for this application type.',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                    ),
                  )
                else
                  ...ver.items.asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;
                    return _buildChecklistItem(
                      index: index + 1,
                      item: item,
                      onChanged: (val) {
                        if (val != null) {
                          widget.onToggleChecklistItem(item.id, val);
                        }
                      },
                    );
                  }),

                const SizedBox(height: OrbitSpacing.lg),
                const Divider(height: 1, color: OrbitColors.border),
                const SizedBox(height: OrbitSpacing.md),

                // Verification Notes
                Row(
                  children: [
                    const Text(
                      'OUMGC AUDIT & VERIFICATION NOTES',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: OrbitColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        const Icon(Icons.sync_rounded, size: 12, color: OrbitColors.tealIlluminate),
                        const SizedBox(width: 4),
                        Text(
                          'Continuous autosave enabled',
                          style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 10.5),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: OrbitSpacing.xs),
                TextField(
                  controller: _notesController,
                  maxLines: 3,
                  style: OrbitTypography.body(),
                  decoration: InputDecoration(
                    hintText: 'Enter internal verification remarks, exceptions, compliance notes or handover remarks...',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: OrbitSpacing.borderRadiusSm,
                      borderSide: const BorderSide(color: OrbitColors.border),
                    ),
                  ),
                  onChanged: (text) {
                    widget.onUpdateVerificationNotes(text);
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.xl),

          // Formal Governance Actions Deck
          OrbitCard(
            title: 'Formal Governance Actions',
            subtitle: 'Authorized administrative actions per ORBIT governance workflow',
            titleIcon: Icons.admin_panel_settings_outlined,
            child: Wrap(
              spacing: OrbitSpacing.md,
              runSpacing: OrbitSpacing.md,
              children: [
                // 1. Verify & Mark Ready for PGC
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.success,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: OrbitSpacing.borderRadiusSm,
                    ),
                  ),
                  icon: const Icon(Icons.verified_rounded, size: 18),
                  label: const Text(
                    'Verify & Mark Ready for PGC',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  onPressed: () {
                    _showVerifyModal(context);
                  },
                ),

                // 2. Return for Action
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: OrbitColors.crimson,
                    side: const BorderSide(color: OrbitColors.crimson),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: OrbitSpacing.borderRadiusSm,
                    ),
                  ),
                  icon: const Icon(Icons.reply_rounded, size: 18),
                  label: const Text(
                    'Return for Action',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  onPressed: () {
                    _showReturnModal(context);
                  },
                ),

                // 3. Mark Blocked - Additional Info Required
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: OrbitColors.warning,
                    side: const BorderSide(color: OrbitColors.warning),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: OrbitSpacing.borderRadiusSm,
                    ),
                  ),
                  icon: const Icon(Icons.block_rounded, size: 18),
                  label: const Text(
                    'Mark Blocked — Info Required',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  onPressed: () {
                    _showBlockModal(context);
                  },
                ),

                // 4. Send Additional Follow-Up (Exception Reminder)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: OrbitColors.blueHorizon,
                    side: const BorderSide(color: OrbitColors.blueHorizon),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: OrbitSpacing.borderRadiusSm,
                    ),
                  ),
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: const Text(
                    'Send Additional Follow-Up',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  onPressed: () {
                    _showFollowUpModal(context);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChecklistItem({
    required int index,
    required VerificationItem item,
    required ValueChanged<bool?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: CheckboxListTile(
        value: item.isCompleted,
        onChanged: onChanged,
        activeColor: OrbitColors.success,
        dense: true,
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: Row(
          children: [
            Expanded(
              child: Text(
                '$index. ${item.label}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: item.isCompleted ? OrbitColors.textPrimary : OrbitColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: OrbitSpacing.xs),
            OrbitBadge(
              label: item.requirementType.label,
              variant: item.requirementType.badgeVariant,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            ),
            const SizedBox(width: 4),
            OrbitBadge(
              label: item.category,
              variant: _getCategoryVariant(item.category),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            item.description,
            style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
          ),
        ),
      ),
    );
  }

  OrbitBadgeVariant _getCategoryVariant(String category) {
    switch (category) {
      case 'Academic':
        return OrbitBadgeVariant.warning;
      case 'Credentials':
        return OrbitBadgeVariant.violet;
      case 'Governance':
        return OrbitBadgeVariant.primary;
      case 'Dossier':
        return OrbitBadgeVariant.info;
      default:
        return OrbitBadgeVariant.neutral;
    }
  }

  void _showVerifyModal(BuildContext context) {
    String selectedCycle = widget.application.targetPgcCycle;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: OrbitSpacing.borderRadiusLg,
              ),
              title: Row(
                children: [
                  const Icon(Icons.verified_rounded, color: OrbitColors.success, size: 22),
                  const SizedBox(width: OrbitSpacing.sm),
                  const Text('Verify & Mark Ready for PGC', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ],
              ),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Are you sure you want to mark ${widget.application.orbitCaseRef} (${widget.application.candidateName}) as verified and ready for committee staging?',
                      style: OrbitTypography.body(),
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    const Text(
                      'TARGET PGC MEETING CYCLE *',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary),
                    ),
                    const SizedBox(height: OrbitSpacing.xs),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCycle,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: OrbitColors.surfaceSubdued,
                        border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'PGC Cycle 09/2026', child: Text('PGC Cycle 09/2026 (September Meeting)')),
                        DropdownMenuItem(value: 'PGC Cycle 10/2026', child: Text('PGC Cycle 10/2026 (October Meeting)')),
                        DropdownMenuItem(value: 'PGC Cycle 11/2026', child: Text('PGC Cycle 11/2026 (November Meeting)')),
                      ],
                      onChanged: (val) {
                        if (val != null) setDialogState(() => selectedCycle = val);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.success,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    widget.onVerifyAndMarkReady(selectedCycle);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '${widget.application.orbitCaseRef} verified and marked Ready for $selectedCycle.',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  child: const Text('Confirm & Mark Ready'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showReturnModal(BuildContext context) {
    final reasonController = TextEditingController();
    String responsibleParty = widget.application.waitingWith.label;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusLg),
              title: Row(
                children: [
                  const Icon(Icons.reply_rounded, color: OrbitColors.crimson, size: 22),
                  const SizedBox(width: OrbitSpacing.sm),
                  const Text('Return Application for Action', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ],
              ),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Returning this application sets status to Returned for Action. The case history is preserved.',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    const Text('RESPONSIBLE PARTY *', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary)),
                    const SizedBox(height: OrbitSpacing.xs),
                    DropdownButtonFormField<String>(
                      initialValue: responsibleParty,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: OrbitColors.surfaceSubdued,
                        border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Candidate', child: Text('Candidate')),
                        DropdownMenuItem(value: 'Main Supervisor', child: Text('Main Supervisor')),
                        DropdownMenuItem(value: 'Faculty Dean', child: Text('Faculty Dean')),
                        DropdownMenuItem(value: 'Programme Director', child: Text('Programme Director')),
                        DropdownMenuItem(value: 'External Assessor', child: Text('External Assessor')),
                      ],
                      onChanged: (val) {
                        if (val != null) setDialogState(() => responsibleParty = val);
                      },
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    const Text('RETURN REASON & INSTRUCTIONS *', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary)),
                    const SizedBox(height: OrbitSpacing.xs),
                    TextField(
                      controller: reasonController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'State specific missing documents or actions required...',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.crimson,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    final reason = reasonController.text.trim();
                    if (reason.isEmpty) return;
                    Navigator.of(ctx).pop();
                    widget.onReturnForAction(reason, responsibleParty);
                  },
                  child: const Text('Return Application'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showBlockModal(BuildContext context) {
    final reasonController = TextEditingController();
    String responsibleParty = widget.application.waitingWith.label;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusLg),
              title: Row(
                children: [
                  const Icon(Icons.block_rounded, color: OrbitColors.warning, size: 22),
                  const SizedBox(width: OrbitSpacing.sm),
                  const Text('Mark Case Blocked — Info Required', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ],
              ),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Marking a case as blocked triggers an operational hold until required evidence is supplied.',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    const Text('RESPONSIBLE PARTY *', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary)),
                    const SizedBox(height: OrbitSpacing.xs),
                    DropdownButtonFormField<String>(
                      initialValue: responsibleParty,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: OrbitColors.surfaceSubdued,
                        border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Candidate', child: Text('Candidate')),
                        DropdownMenuItem(value: 'Main Supervisor', child: Text('Main Supervisor')),
                        DropdownMenuItem(value: 'Faculty Dean', child: Text('Faculty Dean')),
                        DropdownMenuItem(value: 'Programme Director', child: Text('Programme Director')),
                        DropdownMenuItem(value: 'External Assessor', child: Text('External Assessor')),
                      ],
                      onChanged: (val) {
                        if (val != null) setDialogState(() => responsibleParty = val);
                      },
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    const Text('BLOCKER REASON *', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary)),
                    const SizedBox(height: OrbitSpacing.xs),
                    TextField(
                      controller: reasonController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Describe the blocking condition...',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.warning,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    final reason = reasonController.text.trim();
                    if (reason.isEmpty) return;
                    Navigator.of(ctx).pop();
                    widget.onMarkBlocked(reason, responsibleParty);
                  },
                  child: const Text('Mark as Blocked'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showFollowUpModal(BuildContext context) {
    final messageController = TextEditingController();
    String recipient = widget.application.waitingWith.label;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusLg),
              title: Row(
                children: [
                  const Icon(Icons.send_rounded, color: OrbitColors.blueHorizon, size: 22),
                  const SizedBox(width: OrbitSpacing.sm),
                  const Text('Send Additional Follow-Up (Exception Reminder)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ],
              ),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dispatch an immediate notification to the responsible party outside the automatic schedule.',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    const Text('RECIPIENT *', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary)),
                    const SizedBox(height: OrbitSpacing.xs),
                    DropdownButtonFormField<String>(
                      initialValue: recipient,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: OrbitColors.surfaceSubdued,
                        border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Candidate', child: Text('Candidate')),
                        DropdownMenuItem(value: 'Main Supervisor', child: Text('Main Supervisor')),
                        DropdownMenuItem(value: 'Faculty Dean', child: Text('Faculty Dean')),
                        DropdownMenuItem(value: 'Programme Director', child: Text('Programme Director')),
                        DropdownMenuItem(value: 'External Assessor', child: Text('External Assessor')),
                      ],
                      onChanged: (val) {
                        if (val != null) setDialogState(() => recipient = val);
                      },
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    const Text('FOLLOW-UP MESSAGE *', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary)),
                    const SizedBox(height: OrbitSpacing.xs),
                    TextField(
                      controller: messageController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Enter specific follow-up instructions or urgency reason...',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.blueHorizon,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    final msg = messageController.text.trim();
                    if (msg.isEmpty) return;
                    Navigator.of(ctx).pop();
                    widget.onSendFollowUp(recipient, msg);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Additional follow-up reminder sent successfully.'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  child: const Text('Dispatch Follow-Up'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
