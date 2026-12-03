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
    this.normalMaxWidth = 1180,
    this.normalMaxHeight = 860,
    this.widthRatio,
    this.initialState = OrbitWindowState.normal,
    this.enableSelectionArea = true,
    this.keyPrefix,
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
  final bool enableSelectionArea;
  final String? keyPrefix;

  @override
  State<OrbitWindowModal> createState() => _OrbitWindowModalState();
}

class _OrbitWindowModalState extends State<OrbitWindowModal> {
  late OrbitWindowState _windowState;
  double? _customWidth;
  double? _customHeight;
  bool _isDragging = false;
  Offset _dragOffset = Offset.zero;

  @override
  void initState() {
    super.initState();
    _windowState = widget.initialState;
  }

  void _toggleMaximise() {
    setState(() {
      _dragOffset = Offset.zero;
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

  void _applyResizeDelta(double deltaW, double deltaH, Size screenSize, double defaultW, double defaultH) {
    final double minW = 400.0;
    final double maxW = (screenSize.width * 0.98).clamp(minW, screenSize.width);
    final double minH = 320.0;
    final double maxH = (screenSize.height * 0.96).clamp(minH, screenSize.height);

    final currentW = _customWidth ?? defaultW;
    final currentH = _customHeight ?? defaultH;

    setState(() {
      _customWidth = (currentW + deltaW).clamp(minW, maxW);
      _customHeight = (currentH + deltaH).clamp(minH, maxH);
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;

    // Minimised Dock Bar Mode (non-blocking bottom-right floating restore bar)
    if (_windowState == OrbitWindowState.minimised) {
      return Align(
        alignment: Alignment.bottomRight,
        child: Padding(
          padding: const EdgeInsets.all(OrbitSpacing.lg),
          child: Material(
            elevation: 10,
            borderRadius: OrbitSpacing.borderRadiusMd,
            color: const Color(0xFF0F2A4A),
            child: Container(
              width: 390,
              padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.md, vertical: OrbitSpacing.sm),
              decoration: BoxDecoration(
                color: const Color(0xFF0F2A4A),
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: const Color(0xFF38BDF8), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(widget.titleIcon ?? Icons.web_asset_rounded, size: 18, color: const Color(0xFF38BDF8)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: InkWell(
                      onTap: _toggleMinimise,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.title,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Text(
                            'Minimised • Click to Restore Window',
                            style: TextStyle(fontSize: 10, color: Color(0xFF7DD3FC), fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    key: Key('${widget.keyPrefix ?? "orbit_window"}_restore_button'),
                    icon: const Icon(Icons.open_in_full_rounded, size: 16, color: Colors.white),
                    tooltip: 'Restore window',
                    onPressed: _toggleMinimise,
                    visualDensity: VisualDensity.compact,
                  ),
                  IconButton(
                    key: Key('${widget.keyPrefix ?? "orbit_window"}_close_button'),
                    icon: const Icon(Icons.close_rounded, size: 16, color: Color(0xFFFCA5A5)),
                    tooltip: 'Close window',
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
    final double defaultNormalWidth = widget.widthRatio != null
        ? (screenSize.width * widget.widthRatio!).clamp(
            screenSize.width < 900 ? screenSize.width * 0.94 : 760.0,
            widget.normalMaxWidth,
          )
        : widget.normalMaxWidth;
    final double defaultNormalHeight = widget.normalMaxHeight;

    final double dialogWidth = isMaximised
        ? screenSize.width * 0.96
        : (_customWidth ?? defaultNormalWidth).clamp(400.0, screenSize.width * 0.98);
    final double maxNonMaximisedHeight = (screenSize.height - (screenSize.height < 700 ? 24.0 : 48.0)).clamp(300.0, screenSize.height);
    final double dialogHeight = isMaximised
        ? screenSize.height * 0.94
        : (_customHeight ?? defaultNormalHeight).clamp(320.0, maxNonMaximisedHeight);

    final modalContent = Column(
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
              // Draggable Title Area (also supports double-tap to maximise/restore)
              Expanded(
                child: GestureDetector(
                  onDoubleTap: _toggleMaximise,
                  onPanStart: (_) {
                    if (!isMaximised) setState(() => _isDragging = true);
                  },
                  onPanUpdate: (d) {
                    if (!isMaximised) {
                      final maxDx = (screenSize.width - dialogWidth).abs() / 2 + 160;
                      final maxDy = (screenSize.height - dialogHeight).abs() / 2 + 160;
                      setState(() {
                        _dragOffset = Offset(
                          (_dragOffset.dx + d.delta.dx).clamp(-maxDx, maxDx),
                          (_dragOffset.dy + d.delta.dy).clamp(-maxDy, maxDy),
                        );
                      });
                    }
                  },
                  onPanEnd: (_) {
                    if (!isMaximised) setState(() => _isDragging = false);
                  },
                  onPanCancel: () {
                    if (!isMaximised) setState(() => _isDragging = false);
                  },
                  behavior: HitTestBehavior.opaque,
                  child: MouseRegion(
                    cursor: isMaximised ? SystemMouseCursors.basic : SystemMouseCursors.move,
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
            ],
          ),
        ),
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
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 3,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      key: Key('${widget.keyPrefix ?? "orbit_window"}_minimize_button'),
                      icon: const Icon(Icons.remove_rounded, size: 18, color: Color(0xFF1E293B)),
                      tooltip: 'Minimise to dock',
                      onPressed: _toggleMinimise,
                      visualDensity: VisualDensity.compact,
                      splashRadius: 18,
                    ),
                    IconButton(
                      key: Key(isMaximised
                          ? '${widget.keyPrefix ?? "orbit_window"}_restore_button'
                          : '${widget.keyPrefix ?? "orbit_window"}_maximize_button'),
                      icon: Icon(
                        isMaximised ? Icons.filter_none_rounded : Icons.crop_square_rounded,
                        size: 15,
                        color: const Color(0xFF1E293B),
                      ),
                      tooltip: isMaximised ? 'Restore window' : 'Maximise window',
                      onPressed: _toggleMaximise,
                      visualDensity: VisualDensity.compact,
                      splashRadius: 18,
                    ),
                    IconButton(
                      key: Key('${widget.keyPrefix ?? "orbit_window"}_close_button'),
                      icon: const Icon(Icons.close_rounded, size: 18, color: Color(0xFFDC2626)),
                      tooltip: 'Close window',
                      onPressed: _handleClose,
                      visualDensity: VisualDensity.compact,
                      splashRadius: 18,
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
          child: widget.enableSelectionArea
              ? SelectionArea(
                  child: widget.body,
                )
              : widget.body,
        ),

        // Modal Footer (if provided)
        if (widget.footer != null) ...[
          const Divider(height: 1, color: OrbitColors.border),
          widget.footer!,
        ],
      ],
    );

    final double modalLeft = isMaximised
        ? (screenSize.width - dialogWidth) / 2
        : ((screenSize.width - dialogWidth) / 2 + _dragOffset.dx)
            .clamp(12.0, (screenSize.width - 120.0).clamp(12.0, screenSize.width));
    final double modalTop = isMaximised
        ? (screenSize.height - dialogHeight) / 2
        : ((screenSize.height - dialogHeight) / 2 + _dragOffset.dy)
            .clamp(12.0, (screenSize.height - 80.0).clamp(12.0, screenSize.height));

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.none,
      insetPadding: EdgeInsets.zero,
      child: SizedBox(
        width: screenSize.width,
        height: screenSize.height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: modalLeft,
              top: modalTop,
              width: dialogWidth,
              height: dialogHeight,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: OrbitSpacing.borderRadiusLg,
                  border: Border.all(
                    color: _isDragging ? OrbitColors.blueHorizon : Colors.transparent,
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.24),
                      blurRadius: 28,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: OrbitSpacing.borderRadiusLg,
                  child: Stack(
                    children: [
                      Positioned.fill(child: modalContent),

                      // Non-overlapping Resize Handles when not maximised
                      // (Leaves the entire top header bar & top-right window buttons 100% unobstructed)
                      if (!isMaximised) ...[
                        // Top Edge (strictly away from right-side window control buttons)
                        Positioned(
                          top: 0,
                          left: 28,
                          right: 180,
                          height: 6,
                          child: MouseRegion(
                            cursor: SystemMouseCursors.resizeUpDown,
                            opaque: true,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onPanStart: (_) => setState(() => _isDragging = true),
                              onPanEnd: (_) => setState(() => _isDragging = false),
                              onPanCancel: () => setState(() => _isDragging = false),
                              onPanUpdate: (d) => _applyResizeDelta(
                                0,
                                -d.delta.dy * 2,
                                screenSize,
                                defaultNormalWidth,
                                defaultNormalHeight,
                              ),
                              child: Container(color: Colors.transparent),
                            ),
                          ),
                        ),
                        // Bottom Edge
                        Positioned(
                          bottom: 0,
                          left: 28,
                          right: 28,
                          height: 10,
                          child: MouseRegion(
                            cursor: SystemMouseCursors.resizeUpDown,
                            opaque: true,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onPanStart: (_) => setState(() => _isDragging = true),
                              onPanEnd: (_) => setState(() => _isDragging = false),
                              onPanCancel: () => setState(() => _isDragging = false),
                              onPanUpdate: (d) => _applyResizeDelta(
                                0,
                                d.delta.dy * 2,
                                screenSize,
                                defaultNormalWidth,
                                defaultNormalHeight,
                              ),
                              child: Container(color: Colors.transparent),
                            ),
                          ),
                        ),
                        // Left Edge (starts below header bar)
                        Positioned(
                          left: 0,
                          top: 68,
                          bottom: 28,
                          width: 10,
                          child: MouseRegion(
                            cursor: SystemMouseCursors.resizeLeftRight,
                            opaque: true,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onPanStart: (_) => setState(() => _isDragging = true),
                              onPanEnd: (_) => setState(() => _isDragging = false),
                              onPanCancel: () => setState(() => _isDragging = false),
                              onPanUpdate: (d) => _applyResizeDelta(
                                -d.delta.dx * 2,
                                0,
                                screenSize,
                                defaultNormalWidth,
                                defaultNormalHeight,
                              ),
                              child: Container(color: Colors.transparent),
                            ),
                          ),
                        ),
                        // Right Edge (starts below header bar so Minimize/Maximize/Close buttons are never blocked)
                        Positioned(
                          right: 0,
                          top: 68,
                          bottom: 28,
                          width: 10,
                          child: MouseRegion(
                            cursor: SystemMouseCursors.resizeLeftRight,
                            opaque: true,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onPanStart: (_) => setState(() => _isDragging = true),
                              onPanEnd: (_) => setState(() => _isDragging = false),
                              onPanCancel: () => setState(() => _isDragging = false),
                              onPanUpdate: (d) => _applyResizeDelta(
                                d.delta.dx * 2,
                                0,
                                screenSize,
                                defaultNormalWidth,
                                defaultNormalHeight,
                              ),
                              child: Container(color: Colors.transparent),
                            ),
                          ),
                        ),
                        // Bottom-Left Corner
                        Positioned(
                          bottom: 0,
                          left: 0,
                          width: 24,
                          height: 24,
                          child: MouseRegion(
                            cursor: SystemMouseCursors.resizeUpRightDownLeft,
                            opaque: true,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onPanStart: (_) => setState(() => _isDragging = true),
                              onPanEnd: (_) => setState(() => _isDragging = false),
                              onPanCancel: () => setState(() => _isDragging = false),
                              onPanUpdate: (d) => _applyResizeDelta(
                                -d.delta.dx * 2,
                                d.delta.dy * 2,
                                screenSize,
                                defaultNormalWidth,
                                defaultNormalHeight,
                              ),
                              child: Container(color: Colors.transparent),
                            ),
                          ),
                        ),
                        // Bottom-Right Corner (with clear resize grip icon)
                        Positioned(
                          bottom: 0,
                          right: 0,
                          width: 26,
                          height: 26,
                          child: MouseRegion(
                            cursor: SystemMouseCursors.resizeUpLeftDownRight,
                            opaque: true,
                            child: GestureDetector(
                              key: Key('${widget.keyPrefix ?? "orbit_window"}_resize_handle'),
                              behavior: HitTestBehavior.opaque,
                              onPanStart: (_) => setState(() => _isDragging = true),
                              onPanEnd: (_) => setState(() => _isDragging = false),
                              onPanCancel: () => setState(() => _isDragging = false),
                              onPanUpdate: (d) => _applyResizeDelta(
                                d.delta.dx * 2,
                                d.delta.dy * 2,
                                screenSize,
                                defaultNormalWidth,
                                defaultNormalHeight,
                              ),
                              child: Tooltip(
                                message: 'Drag corner to resize window',
                                child: Container(
                                  color: Colors.transparent,
                                  alignment: Alignment.bottomRight,
                                  padding: const EdgeInsets.all(3),
                                  child: const Icon(Icons.south_east_rounded, size: 14, color: OrbitColors.textMuted),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
            ],
            ),
          ),
        ),
      ),
    ],
  ),
),
);
  }
}
