import 'package:flutter/material.dart';
import '../../design_system/orbit_colors.dart';
import '../../design_system/orbit_spacing.dart';
import '../../design_system/orbit_typography.dart';
import 'orbit_badge.dart';

/// Top-level executive KPI card for ORBIT Command Centre.
class OrbitKpiCard extends StatefulWidget {
  const OrbitKpiCard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    this.icon,
    this.badgeLabel,
    this.badgeVariant = OrbitBadgeVariant.neutral,
    this.accentColor = OrbitColors.blueHorizon,
    this.highlightTop = false,
    this.onTap,
  });

  final String title;
  final String value;
  final String? subtitle;
  final IconData? icon;
  final String? badgeLabel;
  final OrbitBadgeVariant badgeVariant;
  final Color accentColor;
  final bool highlightTop;
  final VoidCallback? onTap;

  @override
  State<OrbitKpiCard> createState() => _OrbitKpiCardState();
}

class _OrbitKpiCardState extends State<OrbitKpiCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: OrbitColors.surface,
            borderRadius: OrbitSpacing.borderRadiusLg,
            border: Border.all(
              color: _isHovered && widget.onTap != null
                  ? widget.accentColor.withValues(alpha: 0.5)
                  : OrbitColors.border,
              width: 1,
            ),
            boxShadow: _isHovered && widget.onTap != null
                ? OrbitSpacing.elevatedShadow
                : OrbitSpacing.cardShadow,
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              if (widget.highlightTop)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 3.5,
                  child: Container(color: widget.accentColor),
                ),
              Padding(
                padding: const EdgeInsets.all(OrbitSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header row: Title + Icon
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            widget.title,
                            style: OrbitTypography.bodySmall(
                              color: OrbitColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (widget.icon != null) ...[
                          const SizedBox(width: OrbitSpacing.xs),
                          Container(
                            padding: const EdgeInsets.all(OrbitSpacing.xs),
                            decoration: BoxDecoration(
                              color: widget.accentColor.withValues(alpha: 0.08),
                              borderRadius: OrbitSpacing.borderRadiusMd,
                            ),
                            child: Icon(
                              widget.icon,
                              size: 18,
                              color: widget.accentColor,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const Spacer(),
                    // Main Value
                    Text(
                      widget.value,
                      style: OrbitTypography.kpiValue(
                        fontSize: 26,
                        color: OrbitColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    // Bottom Metadata Row: Subtitle + Badge
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (widget.subtitle != null)
                          Expanded(
                            child: Text(
                              widget.subtitle!,
                              style: OrbitTypography.bodySmall(
                                color: OrbitColors.textMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          )
                        else
                          const Spacer(),
                        if (widget.badgeLabel != null) ...[
                          const SizedBox(width: OrbitSpacing.xs),
                          OrbitBadge(
                            label: widget.badgeLabel!,
                            variant: widget.badgeVariant,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
