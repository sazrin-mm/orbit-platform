import 'package:flutter/material.dart';
import '../../design_system/orbit_colors.dart';
import '../../design_system/orbit_spacing.dart';
import '../../design_system/orbit_typography.dart';

enum OrbitButtonVariant {
  primary,
  secondary,
  munira,
  ghost,
  destructive,
}

/// Standard button for the ORBIT platform.
class OrbitButton extends StatelessWidget {
  const OrbitButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = OrbitButtonVariant.primary,
    this.icon,
    this.trailingIcon,
    this.isCompact = false,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final OrbitButtonVariant variant;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool isCompact;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    Color border;

    switch (variant) {
      case OrbitButtonVariant.primary:
        bg = OrbitColors.blueHorizon;
        fg = Colors.white;
        border = OrbitColors.blueHorizon;
        break;
      case OrbitButtonVariant.secondary:
        bg = OrbitColors.surface;
        fg = OrbitColors.textPrimary;
        border = OrbitColors.border;
        break;
      case OrbitButtonVariant.munira:
        bg = OrbitColors.muniraViolet;
        fg = Colors.white;
        border = OrbitColors.muniraViolet;
        break;
      case OrbitButtonVariant.destructive:
        bg = OrbitColors.critical;
        fg = Colors.white;
        border = OrbitColors.critical;
        break;
      case OrbitButtonVariant.ghost:
        bg = Colors.transparent;
        fg = OrbitColors.textSecondary;
        border = Colors.transparent;
        break;
    }

    final verticalPadding = isCompact ? 6.0 : 10.0;
    final horizontalPadding = isCompact ? 10.0 : 16.0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isLoading ? null : onPressed,
        borderRadius: OrbitSpacing.borderRadiusMd,
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: verticalPadding,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: OrbitSpacing.borderRadiusMd,
            border: Border.all(color: border, width: 1),
            boxShadow: (variant == OrbitButtonVariant.primary ||
                    variant == OrbitButtonVariant.munira)
                ? [
                    BoxShadow(
                      color: bg.withValues(alpha: 0.25),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    )
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (isLoading) ...[
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(fg),
                  ),
                ),
                const SizedBox(width: OrbitSpacing.xs),
              ] else if (icon != null) ...[
                Icon(icon, size: isCompact ? 14 : 16, color: fg),
                const SizedBox(width: OrbitSpacing.xs),
              ],
              Text(
                label,
                style: OrbitTypography.button(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ).copyWith(fontSize: isCompact ? 12.5 : 13.5),
              ),
              if (trailingIcon != null && !isLoading) ...[
                const SizedBox(width: OrbitSpacing.xs),
                Icon(trailingIcon, size: isCompact ? 14 : 16, color: fg),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
