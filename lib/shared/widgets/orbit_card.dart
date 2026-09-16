import 'package:flutter/material.dart';
import '../../design_system/orbit_colors.dart';
import '../../design_system/orbit_spacing.dart';
import '../../design_system/orbit_typography.dart';

/// Standardised enterprise container card for the ORBIT platform.
class OrbitCard extends StatefulWidget {
  const OrbitCard({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.titleIcon,
    this.headerAction,
    this.padding = const EdgeInsets.all(OrbitSpacing.lg),
    this.headerPadding,
    this.highlightTopBorder = false,
    this.highlightColor = OrbitColors.blueHorizon,
    this.onTap,
    this.elevation = 0,
    this.backgroundColor = OrbitColors.surface,
    this.width,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final IconData? titleIcon;
  final Widget? headerAction;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? headerPadding;
  final bool highlightTopBorder;
  final Color highlightColor;
  final VoidCallback? onTap;
  final double elevation;
  final Color backgroundColor;
  final double? width;

  @override
  State<OrbitCard> createState() => _OrbitCardState();
}

class _OrbitCardState extends State<OrbitCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final hasHeader = widget.title != null ||
        widget.subtitle != null ||
        widget.headerAction != null;

    final cardContent = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasHeader) ...[
          Padding(
            padding: widget.headerPadding ??
                const EdgeInsets.fromLTRB(
                  OrbitSpacing.lg,
                  OrbitSpacing.lg,
                  OrbitSpacing.lg,
                  OrbitSpacing.md,
                ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isNarrow = constraints.maxWidth < 960;

                final titleBlock = Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.title != null)
                        Text(
                          widget.title!,
                          style: OrbitTypography.sectionTitle(),
                        ),
                      if (widget.subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          widget.subtitle!,
                          style: OrbitTypography.bodySmall(),
                        ),
                      ],
                    ],
                  ),
                );

                final iconBlock = widget.titleIcon != null
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(OrbitSpacing.xs),
                            decoration: BoxDecoration(
                              color: OrbitColors.infoLight,
                              borderRadius: OrbitSpacing.borderRadiusMd,
                            ),
                            child: Icon(
                              widget.titleIcon,
                              size: 16,
                              color: OrbitColors.blueHorizon,
                            ),
                          ),
                          const SizedBox(width: OrbitSpacing.sm),
                        ],
                      )
                    : null;

                if (isNarrow && widget.headerAction != null) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          ?iconBlock,
                          titleBlock,
                        ],
                      ),
                      const SizedBox(height: OrbitSpacing.xs),
                      widget.headerAction!,
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ?iconBlock,
                    titleBlock,
                    if (widget.headerAction != null) ...[
                      const SizedBox(width: OrbitSpacing.xs),
                      widget.headerAction!,
                    ],
                  ],
                );
              },
            ),
          ),
          const Divider(height: 1, color: OrbitColors.border),
        ],
        Padding(
          padding: widget.padding,
          child: widget.child,
        ),
      ],
    );

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeInOut,
          width: widget.width,
          decoration: BoxDecoration(
            color: widget.backgroundColor,
            borderRadius: OrbitSpacing.borderRadiusLg,
            border: Border.all(
              color: _isHovered && widget.onTap != null
                  ? OrbitColors.blueHorizon.withValues(alpha: 0.4)
                  : OrbitColors.border,
              width: 1,
            ),
            boxShadow: [
              if (_isHovered && widget.onTap != null)
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                )
              else
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
            ],
          ),
          child: ClipRRect(
            borderRadius: OrbitSpacing.borderRadiusLg,
            child: widget.highlightTopBorder
                ? CustomPaint(
                    painter: _TopBorderPainter(color: widget.highlightColor),
                    child: cardContent,
                  )
                : cardContent,
          ),
        ),
      ),
    );
  }
}

class _TopBorderPainter extends CustomPainter {
  const _TopBorderPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    canvas.drawLine(Offset.zero, Offset(size.width, 0), paint);
  }

  @override
  bool shouldRepaint(covariant _TopBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}
