import 'package:flutter/material.dart';
import '../../design_system/orbit_colors.dart';
import '../../design_system/orbit_spacing.dart';
import '../../design_system/orbit_typography.dart';

enum OrbitBadgeVariant {
  primary,
  secondary,
  critical,
  warning,
  success,
  info,
  violet,
  neutral,
}

/// A compact, semantic status badge / pill component.
class OrbitBadge extends StatelessWidget {
  const OrbitBadge({
    super.key,
    required this.label,
    this.variant = OrbitBadgeVariant.neutral,
    this.showDot = false,
    this.icon,
    this.customBgColor,
    this.customTextColor,
    this.customBorderColor,
    this.padding,
    this.maxLines = 1,
    this.overflow = TextOverflow.ellipsis,
    this.softWrap = true,
  });

  final String label;
  final OrbitBadgeVariant variant;
  final bool showDot;
  final IconData? icon;
  final Color? customBgColor;
  final Color? customTextColor;
  final Color? customBorderColor;
  final EdgeInsetsGeometry? padding;
  final int maxLines;
  final TextOverflow overflow;
  final bool softWrap;

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color text;
    Color border;

    switch (variant) {
      case OrbitBadgeVariant.critical:
        bg = OrbitColors.criticalLight;
        text = OrbitColors.critical;
        border = OrbitColors.criticalBorder;
        break;
      case OrbitBadgeVariant.warning:
        bg = OrbitColors.warningLight;
        text = OrbitColors.warning;
        border = OrbitColors.warningBorder;
        break;
      case OrbitBadgeVariant.success:
        bg = OrbitColors.successLight;
        text = OrbitColors.success;
        border = OrbitColors.successBorder;
        break;
      case OrbitBadgeVariant.primary:
        bg = OrbitColors.infoLight;
        text = OrbitColors.blueHorizon;
        border = OrbitColors.infoBorder;
        break;
      case OrbitBadgeVariant.secondary:
        bg = const Color(0xFFE6F9FB);
        text = const Color(0xFF02848F);
        border = const Color(0xFFA5E9EF);
        break;
      case OrbitBadgeVariant.violet:
        bg = OrbitColors.aiLight;
        text = OrbitColors.muniraViolet;
        border = OrbitColors.aiBorder;
        break;
      case OrbitBadgeVariant.info:
        bg = OrbitColors.infoLight;
        text = OrbitColors.blueHorizon;
        border = OrbitColors.infoBorder;
        break;
      case OrbitBadgeVariant.neutral:
        bg = OrbitColors.surfaceSubdued;
        text = OrbitColors.textSecondary;
        border = OrbitColors.border;
        break;
    }

    bg = customBgColor ?? bg;
    text = customTextColor ?? text;
    border = customBorderColor ?? border;

    return Container(
      padding: padding ??
          const EdgeInsets.symmetric(
            horizontal: OrbitSpacing.xs + 2,
            vertical: 3,
          ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: OrbitSpacing.borderRadiusFull,
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: text,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: OrbitSpacing.xxs + 2),
          ],
          if (icon != null) ...[
            Icon(icon, size: 12, color: text),
            const SizedBox(width: OrbitSpacing.xxs + 2),
          ],
          Flexible(
            child: Text(
              label,
              style: OrbitTypography.badge(color: text),
              maxLines: maxLines,
              overflow: overflow,
              softWrap: softWrap,
            ),
          ),
        ],
      ),
    );
  }
}
