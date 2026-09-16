import 'package:flutter/material.dart';
import '../../design_system/orbit_colors.dart';
import '../../design_system/orbit_spacing.dart';
import '../../design_system/orbit_typography.dart';
import 'orbit_badge.dart';

/// Supported window display states for ORBIT modals.
enum OrbitWindowState {
  normal,
  maximised,
  minimised,
}

/// Reusable presentation-ready window modal wrapper with standard window controls:
/// - Minimise (collapses to a floating dock bar preserving draft state)
/// - Maximise / Restore (toggles between normal proportions and near-full viewport)
/// - Close (standard disposal)
/// - Open in Presentation Window (launches dedicated clean screen-share window)
class OrbitWindowModal extends StatefulWidget {
  const OrbitWindowModal({
    super.key,
    required this.title,
    this.subtitle,
    this.titleIcon,
    this.versionBadge,
    this.statusBadge,
    this.statusBadgeVariant = OrbitBadgeVariant.secondary,
    required this.body,
    this.footer,
    this.onOpenPresentationWindow,
    this.onClose,
    this.onWindowStateChanged,
    this.normalMaxWidth = 940,
    this.normalMaxHeight = 820,
    this.widthRatio,
    this.initialState = OrbitWindowState.normal,
  });

  final String title;
  final String? subtitle;
  final IconData? titleIcon;
  final String? versionBadge;
  final String? statusBadge;
  final OrbitBadgeVariant statusBadgeVariant;
  final Widget body;
  final Widget? footer;
  final VoidCallback? onOpenPresentationWindow;
  final VoidCallback? onClose;
  final ValueChanged<OrbitWindowState>? onWindowStateChanged;
  final double normalMaxWidth;
  final double normalMaxHeight;
  final double? widthRatio;
  final OrbitWindowState initialState;

  @override
  State<OrbitWindowModal> createState() => _OrbitWindowModalState();
}

class _OrbitWindowModalState extends State<OrbitWindowModal> {
  late OrbitWindowState _windowState;

  @override
  void initState() {
    super.initState();
    _windowState = widget.initialState;
  }

  void _toggleMaximise() {
    setState(() {
      if (_windowState == OrbitWindowState.maximised) {
        _windowState = OrbitWindowState.normal;
      } else {
        _windowState = OrbitWindowState.maximised;
      }
    });
    widget.onWindowStateChanged?.call(_windowState);
  }

  void _toggleMinimise() {
    setState(() {
      if (_windowState == OrbitWindowState.minimised) {
        _windowState = OrbitWindowState.normal;
      } else {
        _windowState = OrbitWindowState.minimised;
      }
    });
    widget.onWindowStateChanged?.call(_windowState);
  }

  void _handleClose() {
    if (widget.onClose != null) {
      widget.onClose!();
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;

    // Minimised Dock Bar Mode
    if (_windowState == OrbitWindowState.minimised) {
      return Align(
        alignment: Alignment.bottomRight,
        child: Padding(
          padding: const EdgeInsets.all(OrbitSpacing.lg),
          child: Material(
            elevation: 8,
            borderRadius: OrbitSpacing.borderRadiusMd,
            color: OrbitColors.surface,
            child: Container(
              width: 380,
              padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.md, vertical: OrbitSpacing.sm),
              decoration: BoxDecoration(
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: OrbitColors.blueHorizon, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: OrbitColors.blueHorizon.withValues(alpha: 0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(widget.titleIcon ?? Icons.description_outlined, size: 18, color: OrbitColors.blueHorizon),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.title,
                          style: OrbitTypography.bodySmall(fontWeight: FontWeight.w700),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const Text(
                          'Minimised • Draft active',
                          style: TextStyle(fontSize: 10, color: OrbitColors.success, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.open_in_full_rounded, size: 16, color: OrbitColors.blueHorizon),
                    tooltip: 'Restore Modal',
                    onPressed: _toggleMinimise,
                    visualDensity: VisualDensity.compact,
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 16, color: OrbitColors.textMuted),
                    tooltip: 'Close Modal',
                    onPressed: _handleClose,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Normal or Maximised Mode
    final isMaximised = _windowState == OrbitWindowState.maximised;
    final double targetNormalWidth = widget.widthRatio != null
        ? (screenSize.width * widget.widthRatio!).clamp(
            screenSize.width < 900 ? screenSize.width * 0.94 : 760.0,
            widget.normalMaxWidth,
          )
        : widget.normalMaxWidth;
    final dialogWidth = isMaximised ? screenSize.width * 0.96 : targetNormalWidth;
    final dialogHeight = isMaximised ? screenSize.height * 0.94 : widget.normalMaxHeight;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusLg),
      insetPadding: EdgeInsets.symmetric(
        horizontal: isMaximised ? 16 : 32,
        vertical: isMaximised ? 16 : 24,
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        width: dialogWidth,
        height: dialogHeight,
        child: Column(
          children: [
            // Modal Window Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg, vertical: OrbitSpacing.md),
              decoration: const BoxDecoration(
                color: OrbitColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Row(
                children: [
                  // Icon
                  if (widget.titleIcon != null) ...[
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                        borderRadius: OrbitSpacing.borderRadiusSm,
                      ),
                      child: Icon(widget.titleIcon, size: 20, color: OrbitColors.blueHorizon),
                    ),
                    const SizedBox(width: 10),
                  ],

                  // Title & Badges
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
                              widget.title,
                              style: OrbitTypography.sectionTitle(color: OrbitColors.textPrimary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (widget.versionBadge != null)
                              OrbitBadge(
                                label: widget.versionBadge!,
                                variant: OrbitBadgeVariant.info,
                              ),
                            if (widget.statusBadge != null)
                              OrbitBadge(
                                label: widget.statusBadge!,
                                variant: widget.statusBadgeVariant,
                              ),
                          ],
                        ),
                        if (widget.subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            widget.subtitle!,
                            style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Window Action Controls
                  const SizedBox(width: 8),

                  // Presentation Window Action Button
                  if (widget.onOpenPresentationWindow != null) ...[
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OrbitColors.blueHorizon,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                      ),
                      icon: const Icon(Icons.tv_rounded, size: 15),
                      label: const Text(
                        'Open in Presentation Window',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                      ),
                      onPressed: widget.onOpenPresentationWindow,
                    ),
                    const SizedBox(width: 8),
                  ],

                  // Window Controls: Minimise / Maximise / Close
                  Container(
                    decoration: BoxDecoration(
                      color: OrbitColors.surfaceSubdued,
                      borderRadius: OrbitSpacing.borderRadiusSm,
                      border: Border.all(color: OrbitColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_rounded, size: 16),
                          tooltip: 'Minimise to dock',
                          onPressed: _toggleMinimise,
                          visualDensity: VisualDensity.compact,
                          splashRadius: 16,
                        ),
                        IconButton(
                          icon: Icon(
                            isMaximised ? Icons.filter_none_rounded : Icons.crop_square_rounded,
                            size: 14,
                          ),
                          tooltip: isMaximised ? 'Restore window' : 'Maximise window',
                          onPressed: _toggleMaximise,
                          visualDensity: VisualDensity.compact,
                          splashRadius: 16,
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 16),
                          tooltip: 'Close window',
                          onPressed: _handleClose,
                          visualDensity: VisualDensity.compact,
                          splashRadius: 16,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1, color: OrbitColors.border),

            // Modal Body
            Expanded(
              child: SelectionArea(
                child: widget.body,
              ),
            ),

            // Modal Footer (if provided)
            if (widget.footer != null) ...[
              const Divider(height: 1, color: OrbitColors.border),
              widget.footer!,
            ],
          ],
        ),
      ),
    );
  }
}
