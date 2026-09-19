import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';

/// Standard research/professional emojis for ORBIT V1
const List<String> kOrbitCommonEmojis = [
  '👍',
  '❤️',
  '👏',
  '🙏',
  '✅',
  '🙂',
  '💡',
  '📌',
];

/// Compact Popover / Dialog Emoji Picker
class OrbitEmojiPicker {
  static void show({
    required BuildContext context,
    required ValueChanged<String> onEmojiSelected,
  }) {
    showDialog(
      context: context,
      barrierColor: Colors.black12,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          width: 280,
          padding: const EdgeInsets.all(OrbitSpacing.md),
          decoration: BoxDecoration(
            color: OrbitColors.surface,
            borderRadius: OrbitSpacing.borderRadiusMd,
            border: Border.all(color: OrbitColors.border),
            boxShadow: OrbitSpacing.popoverShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Select Emoji', style: OrbitTypography.tableHeader()),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 16),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const Divider(height: OrbitSpacing.sm),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kOrbitCommonEmojis.map((emoji) {
                  return InkWell(
                    onTap: () {
                      Navigator.of(context).pop();
                      onEmojiSelected(emoji);
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: OrbitColors.surfaceSubdued,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: OrbitColors.border.withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        emoji,
                        style: const TextStyle(fontSize: 22),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// WhatsApp-style Quoted Context Box for Reply Rendering
class OrbitReplyQuotedBox extends StatelessWidget {
  const OrbitReplyQuotedBox({
    super.key,
    required this.authorName,
    required this.content,
    this.onDismiss,
    this.isComposerPreview = false,
  });

  final String authorName;
  final String content;
  final VoidCallback? onDismiss;
  final bool isComposerPreview;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: isComposerPreview ? OrbitSpacing.sm : 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: OrbitColors.blueHorizon.withValues(alpha: 0.08),
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: const Border(
          left: BorderSide(color: OrbitColors.blueHorizon, width: 3.5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Icon(Icons.reply_rounded, size: 13, color: OrbitColors.blueHorizon),
                    const SizedBox(width: 4),
                    Text(
                      authorName,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: OrbitColors.blueHorizon,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  content,
                  maxLines: isComposerPreview ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: OrbitColors.textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
          if (onDismiss != null)
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 14, color: OrbitColors.textMuted),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: onDismiss,
              tooltip: 'Cancel reply target',
            ),
        ],
      ),
    );
  }
}

/// Interactive Reaction Chips and [😀 / Reaction] button
class OrbitReactionRow extends StatelessWidget {
  const OrbitReactionRow({
    super.key,
    required this.reactions,
    required this.onReactionToggled,
    this.onReplyClicked,
    this.showReplyButton = true,
  });

  final Map<String, int> reactions;
  final ValueChanged<String> onReactionToggled;
  final VoidCallback? onReplyClicked;
  final bool showReplyButton;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // Existing Reaction Chips
        ...reactions.entries.where((e) => e.value > 0).map((e) {
          return InkWell(
            onTap: () => onReactionToggled(e.key),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: OrbitColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.3)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(e.key, style: const TextStyle(fontSize: 12.5)),
                  const SizedBox(width: 4),
                  Text(
                    '${e.value}',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon),
                  ),
                ],
              ),
            ),
          );
        }),

        // Add Reaction Button
        InkWell(
          onTap: () {
            OrbitEmojiPicker.show(
              context: context,
              onEmojiSelected: (emoji) => onReactionToggled(emoji),
            );
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: OrbitColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: OrbitColors.border),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_reaction_outlined, size: 14, color: OrbitColors.textSecondary),
                SizedBox(width: 4),
                Text('React', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: OrbitColors.textSecondary)),
              ],
            ),
          ),
        ),

        if (showReplyButton && onReplyClicked != null)
          InkWell(
            onTap: onReplyClicked,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: OrbitColors.blueHorizon.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.4)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.reply_rounded, size: 14, color: OrbitColors.blueHorizon),
                  SizedBox(width: 4),
                  Text('Reply', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Horizontal row of quick reaction emoji pills for composers
class OrbitQuickReactionPills extends StatelessWidget {
  const OrbitQuickReactionPills({
    super.key,
    required this.onEmojiSelected,
    this.emojis = const ['👍', '❤️', '👏', '🙏', '✅', '💡', '📌'],
  });

  final ValueChanged<String> onEmojiSelected;
  final List<String> emojis;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: emojis.map((emoji) {
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: InkWell(
              onTap: () => onEmojiSelected(emoji),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: OrbitColors.surfaceSubdued,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Text(emoji, style: const TextStyle(fontSize: 14)),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
