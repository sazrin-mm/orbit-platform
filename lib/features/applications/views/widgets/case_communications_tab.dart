import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/application_models.dart';

/// Tab 8 of Application Case Workspace: Threaded Communications, Reminders and Exception Follow-Up.
class CaseCommunicationsTab extends StatelessWidget {
  const CaseCommunicationsTab({
    super.key,
    required this.application,
    required this.onSendFollowUp,
  });

  final ApplicationCase application;
  final Function(String recipient, String message) onSendFollowUp;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Follow-up reminder policy card
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            decoration: BoxDecoration(
              color: OrbitColors.infoLight,
              border: Border.all(color: OrbitColors.infoBorder),
              borderRadius: OrbitSpacing.borderRadiusMd,
            ),
            child: Row(
              children: [
                const Icon(Icons.mark_email_read_outlined, color: OrbitColors.blueHorizon, size: 20),
                const SizedBox(width: OrbitSpacing.sm),
                Expanded(
                  child: Text(
                    'ORBIT Reminder Standard: Routine SLA reminders to Candidate, Supervisor and Faculty are automatically dispatched by the background scheduler. OUMGC staff intervene primarily for exceptions using "Send Additional Follow-Up".',
                    style: TextStyle(fontSize: 12, color: OrbitColors.blueHorizon, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // Communications Card
          OrbitCard(
            title: 'Case Communication History & Automated Reminders',
            subtitle: 'Chronological message thread with Candidate, Academic Supervisors and Faculty',
            titleIcon: Icons.forum_outlined,
            headerAction: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: OrbitColors.blueHorizon,
                side: const BorderSide(color: OrbitColors.blueHorizon),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                minimumSize: const Size(0, 30),
              ),
              icon: const Icon(Icons.send_rounded, size: 14),
              label: const Text('Send Follow-Up', style: TextStyle(fontSize: 11.5)),
              onPressed: () => _showQuickSendModal(context),
            ),
            child: application.communications.isEmpty
                ? Container(
                    padding: const EdgeInsets.all(OrbitSpacing.xl),
                    alignment: Alignment.center,
                    child: Text(
                      'No communications logged for this case.',
                      style: OrbitTypography.body(color: OrbitColors.textMuted),
                    ),
                  )
                : Column(
                    children: [
                      ...application.communications.map((msg) => _buildMessageRow(msg)),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageRow(CommunicationMessage msg) {
    return Container(
      margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: msg.isAutomaticReminder ? OrbitColors.surfaceSubdued : Colors.white,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(
          color: msg.isAutomaticReminder ? OrbitColors.borderSubtle : OrbitColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                msg.isAutomaticReminder ? Icons.smart_toy_outlined : Icons.mail_outline_rounded,
                size: 16,
                color: msg.isAutomaticReminder ? OrbitColors.muniraViolet : OrbitColors.blueHorizon,
              ),
              const SizedBox(width: OrbitSpacing.sm),
              Expanded(
                child: Text(
                  '${msg.sender} (${msg.senderRole}) → ${msg.recipient}',
                  style: OrbitTypography.tableCell(isBold: true),
                ),
              ),
              Text(
                msg.timestamp,
                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
              ),
              const SizedBox(width: OrbitSpacing.sm),
              OrbitBadge(
                label: msg.isAutomaticReminder ? 'Automated' : 'Manual Notice',
                variant: msg.isAutomaticReminder ? OrbitBadgeVariant.secondary : OrbitBadgeVariant.primary,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.sm),
          Text(
            msg.subject,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary),
          ),
          const SizedBox(height: 2),
          Text(
            msg.body,
            style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
          ),
        ],
      ),
    );
  }

  void _showQuickSendModal(BuildContext context) {
    final msgCtrl = TextEditingController();
    String recipient = application.waitingWith.label;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: OrbitSpacing.borderRadiusLg,
          ),
          title: Row(
            children: [
              const Icon(Icons.send_rounded, color: OrbitColors.blueHorizon, size: 20),
              const SizedBox(width: OrbitSpacing.sm),
              const Text('Send Additional Follow-Up Notice', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Recipient: $recipient', style: OrbitTypography.body(fontWeight: FontWeight.w600)),
                const SizedBox(height: OrbitSpacing.md),
                const Text('MESSAGE *', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                TextField(
                  controller: msgCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Enter follow-up instructions or request details...',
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
                if (msgCtrl.text.trim().isEmpty) return;
                Navigator.of(ctx).pop();
                onSendFollowUp(recipient, msgCtrl.text.trim());
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Notice dispatched to $recipient.'),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              child: const Text('Send Message'),
            ),
          ],
        );
      },
    );
  }
}
