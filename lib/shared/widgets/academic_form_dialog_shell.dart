import 'dart:math';
import 'package:flutter/material.dart';

/// Reusable responsive, resizable, and maximizable dialog shell for academic forms.
///
/// Designed to host complex academic forms (such as PGR12-2 and the Thesis Formatting Checklist)
/// with the following capabilities:
/// - Sticky/fixed header with academic gradient/dark navy styling
/// - Title, subtitle, badge slot, custom header actions
/// - Fixed/sticky footer slot that never scrolls away
/// - Maximize / Restore controls with viewport occupation (~calc(100vw - 24px), ~calc(100vh - 24px))
/// - Smooth restoration of previous custom/normal dimensions
/// - Manual 8-direction edge & corner drag resizing for desktop web
/// - Viewport bounding constraints to prevent overflow beyond visible browser window
/// - Fluid reflow through [bodyBuilder] with modal-width [BoxConstraints]
/// - Preservation of form state, text controllers, and selections across maximize/restore/resize
class AcademicFormDialogShell extends StatefulWidget {
  const AcademicFormDialogShell({
    super.key,
    this.badge,
    this.title,
    this.titleWidget,
    this.subtitle,
    this.headerDecoration,
    this.headerActions,
    this.onClose,
    this.onMaximizeChanged,
    this.onMinimizeChanged,
    this.initialMaximized = false,
    this.initialMinimized = false,
    this.minWidth = 760.0,
    this.minHeight = 600.0,
    this.defaultWidthFactor = 0.82,
    this.defaultHeightFactor = 0.85,
    this.enableResize = true,
    this.body,
    this.bodyBuilder,
    this.footer,
    this.header,
  }) : assert(body != null || bodyBuilder != null, 'Either body or bodyBuilder must be provided');

  /// Optional badge widget displayed before the title (e.g. 'FORM PGR12-2').
  final Widget? badge;

  /// Primary form title string.
  final String? title;

  /// Custom title widget if more complex styling is required.
  final Widget? titleWidget;

  /// Subtitle describing the form scope or status.
  final String? subtitle;

  /// Custom decoration for the sticky header.
  final Decoration? headerDecoration;

  /// Optional actions placed in the header before window controls.
  final List<Widget>? headerActions;

  /// Callback when Close is clicked. Defaults to [Navigator.pop].
  final VoidCallback? onClose;

  /// Callback notifying listeners when maximize state toggles.
  final ValueChanged<bool>? onMaximizeChanged;

  /// Callback notifying listeners when minimize state toggles.
  final ValueChanged<bool>? onMinimizeChanged;

  /// Whether the shell should initialize in maximized mode.
  final bool initialMaximized;

  /// Whether the shell should initialize in minimized mode.
  final bool initialMinimized;

  /// Minimum width constraint during desktop resizing.
  final double minWidth;

  /// Minimum height constraint during desktop resizing.
  final double minHeight;

  /// Fraction of viewport width in normal state (e.g. 0.82 for 82vw).
  final double defaultWidthFactor;

  /// Fraction of viewport height in normal state (e.g. 0.85 for 85vh).
  final double defaultHeightFactor;

  /// Whether manual drag resizing is enabled on desktop.
  final bool enableResize;

  /// Static body widget if [bodyBuilder] is not used.
  final Widget? body;

  /// Builder providing the modal's internal [BoxConstraints] for fluid reflow.
  final Widget Function(BuildContext context, BoxConstraints constraints)? bodyBuilder;

  /// Sticky footer widget pinned to the bottom of the modal.
  final Widget? footer;

  /// Complete custom header widget overriding the standard header.
  final Widget? header;

  @override
  State<AcademicFormDialogShell> createState() => AcademicFormDialogShellState();
}

class AcademicFormDialogShellState extends State<AcademicFormDialogShell> {
  late bool _isMaximized;
  late bool _isMinimized;
  double? _customWidth;
  double? _customHeight;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _isMaximized = widget.initialMaximized;
    _isMinimized = widget.initialMinimized;
  }

  bool get isMaximized => _isMaximized;
  bool get isMinimized => _isMinimized;

  void toggleMaximize() {
    setState(() {
      _isMaximized = !_isMaximized;
      if (_isMaximized) {
        _isMinimized = false;
      }
    });
    widget.onMaximizeChanged?.call(_isMaximized);
  }

  void toggleMinimize() {
    setState(() {
      _isMinimized = !_isMinimized;
    });
    widget.onMinimizeChanged?.call(_isMinimized);
  }

  void _applyResizeDelta(double deltaW, double deltaH, Size screenSize) {
    final double maxW = max(320.0, screenSize.width - 24);
    final double maxH = max(320.0, screenSize.height - 24);
    final double minW = min(widget.minWidth, maxW);
    final double minH = min(widget.minHeight, maxH);

    final double defaultW = (screenSize.width * widget.defaultWidthFactor).clamp(minW, maxW);
    final double defaultH = (screenSize.height * widget.defaultHeightFactor).clamp(minH, maxH);

    final double currentW = _customWidth ?? defaultW;
    final double currentH = _customHeight ?? defaultH;

    setState(() {
      _customWidth = (currentW + deltaW).clamp(minW, maxW);
      _customHeight = (currentH + deltaH).clamp(minH, maxH);
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isSmallScreen = screenSize.width < 600;

    // Viewport bounding
    final double maxAvailableW = max(320.0, screenSize.width - 24);
    final double maxAvailableH = max(320.0, screenSize.height - 24);
    final double effectiveMinW = min(widget.minWidth, maxAvailableW);
    final double effectiveMinH = min(widget.minHeight, maxAvailableH);

    final double defaultNormalW = (screenSize.width * widget.defaultWidthFactor).clamp(effectiveMinW, maxAvailableW);
    final double defaultNormalH = (screenSize.height * widget.defaultHeightFactor).clamp(effectiveMinH, maxAvailableH);

    final double dialogWidth = isSmallScreen
        ? screenSize.width
        : (_isMaximized ? maxAvailableW : (_customWidth ?? defaultNormalW).clamp(effectiveMinW, maxAvailableW));

    final double dialogHeight = isSmallScreen
        ? screenSize.height
        : (_isMaximized ? maxAvailableH : (_customHeight ?? defaultNormalH).clamp(effectiveMinH, maxAvailableH));

    final borderRadius = BorderRadius.circular(isSmallScreen ? 0 : 12);

    // Standard fixed header
    final Widget effectiveHeader = widget.header ??
        Container(
          key: const ValueKey('academic_modal_header'),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: widget.headerDecoration ??
              BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF091E42), Color(0xFF13427C)],
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(isSmallScreen ? 0 : 12)),
              ),
          child: Row(
            children: [
              if (widget.badge != null) ...[
                widget.badge!,
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.titleWidget != null)
                      widget.titleWidget!
                    else if (widget.title != null)
                      Text(
                        widget.title!,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 0.3,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    if (widget.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle!,
                        style: const TextStyle(fontSize: 11.5, color: Colors.white70),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              if (widget.headerActions != null) ...widget.headerActions!,
              if (!isSmallScreen) ...[
                IconButton(
                  key: const ValueKey('academic_modal_minimize_button'),
                  icon: const Icon(
                    Icons.remove_rounded,
                    size: 16,
                    color: Colors.white70,
                  ),
                  tooltip: 'Minimize',
                  onPressed: toggleMinimize,
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: 2),
                IconButton(
                  key: const ValueKey('academic_modal_maximize_button'),
                  icon: Icon(
                    _isMaximized ? Icons.filter_none_rounded : Icons.crop_square_rounded,
                    size: 15,
                    color: Colors.white70,
                  ),
                  tooltip: _isMaximized ? 'Restore' : 'Maximize',
                  onPressed: toggleMaximize,
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: 4),
              ],
              IconButton(
                key: const ValueKey('academic_modal_close_button'),
                icon: const Icon(Icons.close_rounded, size: 18, color: Colors.white70),
                tooltip: 'Close',
                onPressed: widget.onClose ?? () => Navigator.of(context).pop(),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        );

    // Scrollable / fluid body with inner layout constraints
    final Widget effectiveBody = LayoutBuilder(
      builder: (context, constraints) {
        if (widget.bodyBuilder != null) {
          return widget.bodyBuilder!(context, constraints);
        }
        return widget.body!;
      },
    );

    final Widget modalContent = SelectionArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          effectiveHeader,
          Expanded(child: effectiveBody),
          if (widget.footer != null)
            Container(
              key: const ValueKey('academic_modal_footer'),
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAFC),
                border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: widget.footer!,
            ),
        ],
      ),
    );

    // If minimized, collapse to a persistent floating chip docked at bottom-right
    // keeping the modal content offstage so text controllers, form state, and focus remain intact.
    if (_isMinimized) {
      return Dialog(
        alignment: Alignment.bottomRight,
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.only(right: 24, bottom: 20),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Offstage(
              offstage: true,
              child: SizedBox(
                width: 0,
                height: 0,
                child: modalContent,
              ),
            ),
            _buildMinimizedChip(context),
          ],
        ),
      );
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.all(isSmallScreen ? 0 : (_isMaximized ? 12 : 16)),
      child: Center(
        child: AnimatedContainer(
          duration: _isDragging ? Duration.zero : const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          width: dialogWidth,
          height: dialogHeight,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: borderRadius,
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 24,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: borderRadius,
            child: Stack(
              children: [
                Positioned.fill(child: modalContent),

                // 8-Direction Drag Handles when not maximized and not on small screen
                if (!_isMaximized && !isSmallScreen && widget.enableResize) ...[
                  // Top Edge (stops before header buttons)
                  Positioned(
                    top: 0,
                    left: 28,
                    right: 80,
                    height: 12,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.resizeUpDown,
                      child: GestureDetector(
                        key: const ValueKey('resize_handle_top'),
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (_) => setState(() => _isDragging = true),
                        onPanEnd: (_) => setState(() => _isDragging = false),
                        onPanCancel: () => setState(() => _isDragging = false),
                        onPanUpdate: (d) => _applyResizeDelta(0, -d.delta.dy * 2, screenSize),
                        child: Container(color: Colors.transparent),
                      ),
                    ),
                  ),
                  // Bottom Edge
                  Positioned(
                    bottom: 0,
                    left: 28,
                    right: 28,
                    height: 12,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.resizeUpDown,
                      child: GestureDetector(
                        key: const ValueKey('resize_handle_bottom'),
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (_) => setState(() => _isDragging = true),
                        onPanEnd: (_) => setState(() => _isDragging = false),
                        onPanCancel: () => setState(() => _isDragging = false),
                        onPanUpdate: (d) => _applyResizeDelta(0, d.delta.dy * 2, screenSize),
                        child: Container(color: Colors.transparent),
                      ),
                    ),
                  ),
                  // Left Edge
                  Positioned(
                    left: 0,
                    top: 28,
                    bottom: 28,
                    width: 12,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.resizeLeftRight,
                      child: GestureDetector(
                        key: const ValueKey('resize_handle_left'),
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (_) => setState(() => _isDragging = true),
                        onPanEnd: (_) => setState(() => _isDragging = false),
                        onPanCancel: () => setState(() => _isDragging = false),
                        onPanUpdate: (d) => _applyResizeDelta(-d.delta.dx * 2, 0, screenSize),
                        child: Container(color: Colors.transparent),
                      ),
                    ),
                  ),
                  // Right Edge
                  Positioned(
                    right: 0,
                    top: 28,
                    bottom: 28,
                    width: 12,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.resizeLeftRight,
                      child: GestureDetector(
                        key: const ValueKey('resize_handle_right'),
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (_) => setState(() => _isDragging = true),
                        onPanEnd: (_) => setState(() => _isDragging = false),
                        onPanCancel: () => setState(() => _isDragging = false),
                        onPanUpdate: (d) => _applyResizeDelta(d.delta.dx * 2, 0, screenSize),
                        child: Container(color: Colors.transparent),
                      ),
                    ),
                  ),
                  // Top-Left Corner
                  Positioned(
                    top: 0,
                    left: 0,
                    width: 24,
                    height: 24,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.resizeUpLeftDownRight,
                      child: GestureDetector(
                        key: const ValueKey('resize_handle_topLeft'),
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (_) => setState(() => _isDragging = true),
                        onPanEnd: (_) => setState(() => _isDragging = false),
                        onPanCancel: () => setState(() => _isDragging = false),
                        onPanUpdate: (d) => _applyResizeDelta(-d.delta.dx * 2, -d.delta.dy * 2, screenSize),
                        child: Container(color: Colors.transparent),
                      ),
                    ),
                  ),
                  // Top-Right Corner
                  Positioned(
                    top: 0,
                    right: 0,
                    width: 24,
                    height: 24,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.resizeUpRightDownLeft,
                      child: GestureDetector(
                        key: const ValueKey('resize_handle_topRight'),
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (_) => setState(() => _isDragging = true),
                        onPanEnd: (_) => setState(() => _isDragging = false),
                        onPanCancel: () => setState(() => _isDragging = false),
                        onPanUpdate: (d) => _applyResizeDelta(d.delta.dx * 2, -d.delta.dy * 2, screenSize),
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
                      child: GestureDetector(
                        key: const ValueKey('resize_handle_bottomLeft'),
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (_) => setState(() => _isDragging = true),
                        onPanEnd: (_) => setState(() => _isDragging = false),
                        onPanCancel: () => setState(() => _isDragging = false),
                        onPanUpdate: (d) => _applyResizeDelta(-d.delta.dx * 2, d.delta.dy * 2, screenSize),
                        child: Container(color: Colors.transparent),
                      ),
                    ),
                  ),
                  // Bottom-Right Corner
                  Positioned(
                    bottom: 0,
                    right: 0,
                    width: 24,
                    height: 24,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.resizeUpLeftDownRight,
                      child: GestureDetector(
                        key: const ValueKey('resize_handle_bottomRight'),
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (_) => setState(() => _isDragging = true),
                        onPanEnd: (_) => setState(() => _isDragging = false),
                        onPanCancel: () => setState(() => _isDragging = false),
                        onPanUpdate: (d) => _applyResizeDelta(d.delta.dx * 2, d.delta.dy * 2, screenSize),
                        child: Container(color: Colors.transparent),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMinimizedChip(BuildContext context) {
    return Material(
      key: const ValueKey('academic_modal_minimized_chip'),
      elevation: 8,
      borderRadius: BorderRadius.circular(24),
      color: const Color(0xFF091E42),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: toggleMinimize,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFF13427C), width: 1.5),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.assignment_outlined, size: 18, color: Colors.white70),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.title ?? 'Academic Form',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Text(
                      'Minimised • Form state active',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFF4ADE80),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                key: const ValueKey('academic_modal_restore_button'),
                icon: const Icon(Icons.open_in_full_rounded, size: 16, color: Colors.white),
                tooltip: 'Restore',
                onPressed: toggleMinimize,
                visualDensity: VisualDensity.compact,
              ),
              IconButton(
                key: const ValueKey('academic_modal_minimized_close_button'),
                icon: const Icon(Icons.close_rounded, size: 16, color: Colors.white70),
                tooltip: 'Close',
                onPressed: widget.onClose ?? () => Navigator.of(context).pop(),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
