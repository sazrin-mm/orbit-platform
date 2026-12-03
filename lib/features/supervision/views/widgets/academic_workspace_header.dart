import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';

/// Reusable authoritative Navy Academic Workspace Hero Header for ORBIT.
///
/// Implements the AI Studio prototype aesthetic:
/// - Deep Navy Blue gradient container
/// - Role / Portal mode badge
/// - Dynamic action buttons (Notifications, My Profile, Print)
/// - Metric chips / status badges
class AcademicWorkspaceHeader extends StatelessWidget {
  const AcademicWorkspaceHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.portalModeBadge = 'Prof. Dr. Hamzah Ibrahim (Main Supervisor)',
    this.unreadNotificationsCount = 3,
    this.onNotificationsPressed,
    this.onProfilePressed,
    this.onPrintPressed,
    this.printButtonLabel = 'Print Dashboard',
    this.statusMetrics = const [],
    this.actions,
    this.trailingWidget,
  });

  final String title;
  final String subtitle;
  final String portalModeBadge;
  final int unreadNotificationsCount;
  final VoidCallback? onNotificationsPressed;
  final VoidCallback? onProfilePressed;
  final VoidCallback? onPrintPressed;
  final String printButtonLabel;
  final List<HeaderMetricItem> statusMetrics;
  final List<Widget>? actions;
  final Widget? trailingWidget;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF091E42), // Deep ORBIT Navy
            Color(0xFF0D2D5E), // Midnight Blue
            Color(0xFF13427C), // Slate Ocean
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: OrbitSpacing.borderRadiusLg,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF091E42).withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Portal Mode Badge + Right Actions
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Portal Mode Tag
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00C7B5), // Teal Accent
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'CURRENT PORTAL MODE',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF091E42),
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          portalModeBadge,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 12),

              // Right Action Buttons
              Flexible(
                child: Align(
                  alignment: Alignment.topRight,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.end,
                    children: [
                      if (onNotificationsPressed != null || unreadNotificationsCount > 0)
                        ElevatedButton.icon(
                          onPressed: onNotificationsPressed,
                          icon: const Icon(Icons.notifications_active_outlined, size: 16),
                          label: Text('Notifications ($unreadNotificationsCount)'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: OrbitColors.critical,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                      if (onPrintPressed != null)
                        OutlinedButton.icon(
                          onPressed: onPrintPressed,
                          icon: const Icon(Icons.print_outlined, size: 15),
                          label: Text(printButtonLabel),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ...?actions,
                      ?trailingWidget,
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Title & Subtitle
          Text(
            title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.8),
              fontWeight: FontWeight.w400,
            ),
          ),

          // Status Metrics Bar
          if (statusMetrics.isNotEmpty) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.25),
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: Wrap(
                spacing: 24,
                runSpacing: 12,
                children: statusMetrics.map((m) => _buildMetricItem(m)).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetricItem(HeaderMetricItem metric) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          metric.label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.white.withValues(alpha: 0.75),
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 3),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (metric.dotColor != null) ...[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: metric.dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              metric.value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: metric.valueColor ?? Colors.white,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class HeaderMetricItem {
  const HeaderMetricItem({
    required this.label,
    required this.value,
    this.valueColor,
    this.dotColor,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final Color? dotColor;
}
