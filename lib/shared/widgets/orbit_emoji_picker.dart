import 'package:flutter/material.dart';
import '../../design_system/orbit_colors.dart';
import '../../design_system/orbit_spacing.dart';
import '../../design_system/orbit_typography.dart';

/// Standard academic and professional emojis for ORBIT discussion and chat surfaces.
const List<String> kOrbitCommonEmojis = [
  '👍',
  '👏',
  '🙏',
  '✅',
  '💡',
  '📌',
  '🎓',
  '📚',
  '📝',
  '🔬',
  '🤝',
  '📊',
  '❓',
  '✍️',
  '❤️',
  '🙂',
];

/// Reusable compact emoji picker popup for chat, forums, and pre-nomination messages.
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
          width: 300,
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
                  Row(
                    children: [
                      const Icon(Icons.sentiment_satisfied_alt_outlined, size: 16, color: OrbitColors.blueHorizon),
                      const SizedBox(width: 6),
                      Text('Insert Emoji', style: OrbitTypography.tableHeader()),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 16),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Close Picker',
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
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: OrbitColors.surfaceSubdued,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: OrbitColors.border.withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        emoji,
                        style: const TextStyle(fontSize: 20),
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

  /// Helper to insert an emoji at the current cursor position of a [TextEditingController].
  static void insertAtCursor(TextEditingController controller, String emoji) {
    final text = controller.text;
    final selection = controller.selection;
    if (selection.isValid && selection.start >= 0) {
      final newText = text.replaceRange(selection.start, selection.end, emoji);
      controller.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: selection.start + emoji.length),
      );
    } else {
      final newText = '$text$emoji';
      controller.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newText.length),
      );
    }
  }
}
