import 'package:flutter/material.dart';
import '../../design_system/orbit_colors.dart';
import '../../design_system/orbit_spacing.dart';
import '../../design_system/orbit_typography.dart';
import 'orbit_badge.dart';

/// Interactive tile for the Attention Required section.
class OrbitAttentionTile extends StatefulWidget {
  const OrbitAttentionTile({
    super.key,
    required this.title,
    required this.count,
    required this.badgeVariant,
    this.badgeText,
    this.icon,
    this.onTap,
  });

  final String title;
  final int count;
  final OrbitBadgeVariant badgeVariant;
  final String? badgeText;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  State<OrbitAttentionTile> createState() => _OrbitAttentionTileState();
}

class _OrbitAttentionTileState extends State<OrbitAttentionTile> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    Color indicatorColor;
    switch (widget.badgeVariant) {
      case OrbitBadgeVariant.critical:
        indicatorColor = OrbitColors.critical;
        break;
      case OrbitBadgeVariant.warning:
        indicatorColor = OrbitColors.warning;
        break;
      case OrbitBadgeVariant.primary:
      case OrbitBadgeVariant.info:
        indicatorColor = OrbitColors.blueHorizon;
        break;
      default:
        indicatorColor = OrbitColors.textMuted;
        break;
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(
            horizontal: OrbitSpacing.md,
            vertical: OrbitSpacing.md - 2,
          ),
          decoration: BoxDecoration(
            color: _isHovered ? OrbitColors.surfaceHover : OrbitColors.surface,
            borderRadius: OrbitSpacing.borderRadiusMd,
            border: Border.all(
              color: _isHovered
                  ? indicatorColor.withValues(alpha: 0.5)
                  : OrbitColors.border,
              width: 1,
            ),
            boxShadow: _isHovered ? OrbitSpacing.elevatedShadow : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Left severity indicator bar
              Container(
                width: 3.5,
                height: 28,
                decoration: BoxDecoration(
                  color: indicatorColor,
                  borderRadius: OrbitSpacing.borderRadiusFull,
                ),
              ),
              const SizedBox(width: OrbitSpacing.sm),
              // Optional Icon
              if (widget.icon != null) ...[
                Icon(
                  widget.icon,
                  size: 18,
                  color: indicatorColor,
                ),
                const SizedBox(width: OrbitSpacing.xs + 2),
              ],
              // Title
              Expanded(
                child: Text(
                  widget.title,
                  style: OrbitTypography.body(
                    color: OrbitColors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ).copyWith(fontSize: 13),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: OrbitSpacing.xs),
              // Count pill
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: indicatorColor.withValues(alpha: 0.1),
                  borderRadius: OrbitSpacing.borderRadiusFull,
                  border: Border.all(
                    color: indicatorColor.withValues(alpha: 0.25),
                    width: 1,
                  ),
                ),
                child: Text(
                  '${widget.count}',
                  style: OrbitTypography.badge(
                    color: indicatorColor,
                    fontWeight: FontWeight.w700,
                  ).copyWith(fontSize: 12),
                ),
              ),
              const SizedBox(width: OrbitSpacing.xs),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: _isHovered ? indicatorColor : OrbitColors.textDisabled,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
