// ignore_for_file: deprecated_member_use

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../design_system/orbit_colors.dart';
import '../services/window_launcher/window_launcher.dart';

/// Reusable Floating Draggable, Resizable, and Multi-Screen Pop-Out Window Scaffold.
///
/// Implements full window management:
/// - Header drag handle
/// - 2nd Screen / Multi-Screen Pop Out (`launchWebWindow`):
///   Opens an independent browser window for a second monitor, and automatically
///   dismisses the in-app modal route on the parent screen so the user can continue
///   interacting with the underlying page without barrier obstruction!
/// - Minimize to bottom-right floating dock pill
/// - Maximize / Restore full-screen toggle
/// - Interactive bottom-right corner resize handle (↘)
class OrbitFloatingWindowScaffold extends StatefulWidget {
  final String title;
  final String? subtitle;
  final Widget? headerLeading;
  final IconData? icon;
  final Color? headerColor;
  final double initialWidth;
  final double initialHeight;
  final double minWidth;
  final double minHeight;
  final bool startMaximized;
  final String popOutUrl;
  final Widget? child;
  final Widget? body;
  final Widget? bottomBar;
  final Widget? footer;
  final VoidCallback? onClose;

  const OrbitFloatingWindowScaffold({
    super.key,
    required this.title,
    this.subtitle,
    this.headerLeading,
    this.icon,
    this.headerColor,
    this.initialWidth = 1100,
    this.initialHeight = 740,
    this.minWidth = 520,
    this.minHeight = 420,
    this.startMaximized = false,
    this.popOutUrl = '',
    this.child,
    this.body,
    this.bottomBar,
    this.footer,
    this.onClose,
  });

  @override
  State<OrbitFloatingWindowScaffold> createState() => _OrbitFloatingWindowScaffoldState();
}

class _OrbitFloatingWindowScaffoldState extends State<OrbitFloatingWindowScaffold> {
  bool _isMinimised = false;
  bool _isMaximised = false;
  Offset _dragOffset = Offset.zero;
  Offset _miniDragOffset = Offset.zero;
  late double _customWidth;
  late double _customHeight;

  @override
  void initState() {
    super.initState();
    _customWidth = widget.initialWidth;
    _customHeight = widget.initialHeight;
    _isMaximised = widget.startMaximized;
  }

  void _handleClose() {
    if (widget.onClose != null) {
      widget.onClose!();
    } else {
      Navigator.of(context).pop();
    }
  }

  void _popOutToMultiScreenWindow() {
    final launched = launchWebWindow(
      widget.popOutUrl.isNotEmpty ? widget.popOutUrl : 'academic_commitments',
      'orbit_popout_${DateTime.now().millisecondsSinceEpoch}',
      'width=${_customWidth.toInt()},height=${_customHeight.toInt()},left=60,top=40,resizable=yes,scrollbars=yes',
    );

    // Dismiss the in-app modal so the parent page is completely unlocked and accessible
    Navigator.of(context).pop();

    if (launched) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: OrbitColors.success,
          content: Row(
            children: const [
              Icon(Icons.open_in_new_rounded, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Popped out into a separate window for your 2nd screen. The main page is now fully accessible.',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  Widget _buildMinimisedFloatingDock() {
    return Stack(
      children: [
        Positioned(
          bottom: 24 + _miniDragOffset.dy,
          right: 24 - _miniDragOffset.dx,
          child: GestureDetector(
            onPanUpdate: (d) => setState(() => _miniDragOffset += Offset(d.delta.dx, -d.delta.dy)),
            child: Material(
              elevation: 12,
              borderRadius: BorderRadius.circular(10),
              color: const Color(0xFF0F172A),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF38BDF8), width: 1.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.picture_in_picture_alt_rounded, size: 18, color: Color(0xFF38BDF8)),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 260),
                      child: Text(
                        widget.title,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton(
                      icon: const Icon(Icons.open_in_full_rounded, size: 16, color: Color(0xFF60A5FA)),
                      tooltip: 'Restore Window',
                      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                      padding: EdgeInsets.zero,
                      onPressed: () => setState(() => _isMinimised = false),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 16, color: Color(0xFFEF4444)),
                      tooltip: 'Close',
                      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                      padding: EdgeInsets.zero,
                      onPressed: _handleClose,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isMinimised) {
      return _buildMinimisedFloatingDock();
    }

    final screenSize = MediaQuery.of(context).size;
    final activeWidth = _isMaximised ? screenSize.width * 0.98 : math.min(_customWidth, screenSize.width * 0.96);
    final activeHeight = _isMaximised ? screenSize.height * 0.96 : math.min(_customHeight, screenSize.height * 0.92);
    final effectiveContent = widget.body ?? widget.child ?? const SizedBox.shrink();
    final effectiveFooter = widget.bottomBar ??
        (widget.footer != null
            ? Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: const BoxDecoration(
                  color: Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(13)),
                  border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                ),
                child: widget.footer!,
              )
            : null);

    return Transform.translate(
      offset: _isMaximised ? Offset.zero : _dragOffset,
      child: Center(
        child: Material(
          elevation: 24,
          borderRadius: BorderRadius.circular(14),
          color: Colors.white,
          child: Container(
            width: activeWidth,
            height: activeHeight,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: Column(
              children: [
                // Draggable Header Bar
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanUpdate: _isMaximised ? null : (d) => setState(() => _dragOffset += d.delta),
                  onDoubleTap: () => setState(() {
                    _isMaximised = !_isMaximised;
                    if (_isMaximised) _dragOffset = Offset.zero;
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    decoration: BoxDecoration(
                      color: widget.headerColor ?? const Color(0xFF0F172A),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
                      border: const Border(bottom: BorderSide(color: Color(0xFF334155))),
                    ),
                    child: Row(
                      children: [
                        if (widget.headerLeading != null) ...[
                          widget.headerLeading!,
                          const SizedBox(width: 10),
                        ] else if (widget.icon != null) ...[
                          Icon(widget.icon, size: 20, color: const Color(0xFF38BDF8)),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                widget.title,
                                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: Colors.white),
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (widget.subtitle != null)
                                Text(
                                  widget.subtitle!,
                                  style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),
                        // 2nd Screen / Pop Out Button
                        OutlinedButton.icon(
                          onPressed: _popOutToMultiScreenWindow,
                          icon: const Icon(Icons.open_in_new_rounded, size: 12, color: Color(0xFF38BDF8)),
                          label: const Text(
                            '2nd Screen / Pop Out',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF38BDF8)),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFF0284C7)),
                            backgroundColor: const Color(0xFF0284C7).withValues(alpha: 0.15),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Minimize Button
                        _buildWindowIconButton(
                          icon: Icons.remove_rounded,
                          tooltip: 'Minimize Window (Continue working on back page)',
                          onPressed: () => setState(() => _isMinimised = true),
                        ),
                        const SizedBox(width: 4),
                        // Maximize / Restore Button
                        _buildWindowIconButton(
                          icon: _isMaximised ? Icons.filter_none_rounded : Icons.crop_square_rounded,
                          tooltip: _isMaximised ? 'Restore Window Size' : 'Maximize Window',
                          onPressed: () => setState(() {
                            _isMaximised = !_isMaximised;
                            if (_isMaximised) _dragOffset = Offset.zero;
                          }),
                        ),
                        const SizedBox(width: 4),
                        // Close Button
                        _buildWindowIconButton(
                          icon: Icons.close_rounded,
                          tooltip: 'Close Window',
                          color: const Color(0xFFFCA5A5),
                          hoverColor: const Color(0xFFDC2626),
                          onPressed: _handleClose,
                        ),
                      ],
                    ),
                  ),
                ),

                // Main Content Body
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: effectiveContent,
                      ),
                      // Bottom-right Interactive Resize Handle (only when not maximized)
                      if (!_isMaximised)
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onPanUpdate: (d) => setState(() {
                              _customWidth = math.max(widget.minWidth, _customWidth + d.delta.dx);
                              _customHeight = math.max(widget.minHeight, _customHeight + d.delta.dy);
                            }),
                            child: MouseRegion(
                              cursor: SystemMouseCursors.resizeDownRight,
                              child: Container(
                                width: 22,
                                height: 22,
                                alignment: Alignment.bottomRight,
                                padding: const EdgeInsets.all(2),
                                child: const Icon(Icons.south_east_rounded, size: 14, color: Color(0xFF94A3B8)),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Bottom Bar / Footer if provided
                ?effectiveFooter,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWindowIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    Color color = Colors.white70,
    Color hoverColor = const Color(0xFF334155),
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
      ),
    );
  }
}
