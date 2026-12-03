import 'package:flutter/material.dart';
import '../../config/institution_config.dart';
import '../../design_system/orbit_colors.dart';
import '../../design_system/orbit_spacing.dart';
import '../../design_system/orbit_typography.dart';
import '../services/notifications/orbit_notification_service.dart';
import '../../features/candidate/data/academic_directory_repository.dart';
import '../../features/candidate/views/widgets/supervisor_discovery_modal.dart';
import 'orbit_badge.dart';

/// Popover dialog panel displaying notifications scoped to the active persona.
class OrbitNotificationPanel extends StatelessWidget {
  const OrbitNotificationPanel({
    super.key,
    required this.activeProfile,
    this.onNavigateToRoute,
  });

  final OrbitUserProfile activeProfile;
  final ValueChanged<String>? onNavigateToRoute;

  static Future<void> show(
    BuildContext context, {
    required OrbitUserProfile activeProfile,
    ValueChanged<String>? onNavigateToRoute,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black26,
      builder: (context) => Dialog(
        alignment: Alignment.topRight,
        insetPadding: const EdgeInsets.only(top: 60, right: 24, bottom: 24, left: 24),
        shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusMd),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 400,
          height: 580,
          child: OrbitNotificationPanel(
            activeProfile: activeProfile,
            onNavigateToRoute: onNavigateToRoute,
          ),
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime dt) {
    final year = dt.year;
    final month = _monthName(dt.month);
    final day = dt.day;
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$day $month $year, $hour:$minute $period';
  }

  String _monthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    if (month >= 1 && month <= 12) return months[month - 1];
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final service = OrbitNotificationService.instance;

    return AnimatedBuilder(
      animation: service,
      builder: (context, _) {
        final notifications = service.getNotifications(activeProfile.id);
        final unreadCount = service.getUnreadCount(activeProfile.id);

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.md, vertical: 10),
              decoration: const BoxDecoration(
                color: Color(0xFF0F2A4A),
                border: Border(bottom: BorderSide(color: OrbitColors.border)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.notifications_active_outlined, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  const Flexible(
                    child: Text(
                      'Notifications',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (unreadCount > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: OrbitColors.critical,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$unreadCount new',
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (unreadCount > 0)
                    TextButton(
                      onPressed: () => service.markAllAsRead(activeProfile.id),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white70,
                        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('Mark all read'),
                    ),
                  const SizedBox(width: 4),
                  IconButton(
                    key: const Key('notification_panel_close_button'),
                    icon: const Icon(Icons.close, color: Colors.white, size: 18),
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Close',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  ),
                ],
              ),
            ),

            // Persona Identification Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.md, vertical: 8),
              color: OrbitColors.surfaceSubdued,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.person_outline, size: 14, color: OrbitColors.textMuted),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Account: ${activeProfile.displayName}',
                          style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  OrbitBadge(
                    label: activeProfile.roleTitle,
                    variant: OrbitBadgeVariant.secondary,
                  ),
                ],
              ),
            ),

            // Body
            Flexible(
              child: notifications.isEmpty
                  ? Container(
                      padding: const EdgeInsets.all(32),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.notifications_none_outlined, size: 44, color: OrbitColors.textMuted.withValues(alpha: 0.5)),
                          const SizedBox(height: 12),
                          const Text(
                            'No new notifications.',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: OrbitColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Notifications for ${activeProfile.displayName} will appear here.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 12, color: OrbitColors.textMuted),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shrinkWrap: true,
                      itemCount: notifications.length,
                      separatorBuilder: (context, index) => const Divider(height: 1, color: OrbitColors.border),
                      itemBuilder: (context, index) {
                        final notif = notifications[index];
                        final displayAction = notif.effectiveDestination ?? notif.routeOrAction;
                        return InkWell(
                          onTap: () {
                            service.markAsRead(activeProfile.id, notif.id);
                            final isAuthorized = service.isAuthorizedForProfile(activeProfile, notif);
                            final targetDestination = notif.effectiveDestination;

                            if (!isAuthorized || targetDestination == null) {
                              Navigator.of(context).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Details unavailable: The requested task or dossier is unavailable or restricted for your active identity.'),
                                  backgroundColor: Color(0xFF1E293B),
                                  duration: Duration(seconds: 3),
                                ),
                              );
                              return;
                            }

                            final rootNavContext = Navigator.of(context).context;
                            Navigator.of(context).pop();
                            if (onNavigateToRoute != null) {
                              onNavigateToRoute!(targetDestination);
                            }
                            if (activeProfile.isCandidate &&
                                (notif.subTab == 'pre_nomination_contact' || notif.id.contains('PNM-REPLY'))) {
                              final academic = AcademicDirectoryRepository.getProfileByCanonicalId('ACAD-HAMZAH-IBRAHIM') ??
                                  AcademicDirectoryRepository.staffProfiles.firstWhere((p) => p.canonicalAcademicId == 'ACAD-HAMZAH-IBRAHIM');
                              PreNominationContactDialog.show(rootNavContext, profile: academic);
                            }
                          },
                          child: Container(
                            color: notif.isRead ? Colors.transparent : const Color(0xFFEFF6FF),
                            padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.md, vertical: 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  margin: const EdgeInsets.only(top: 5, right: 10),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: notif.isRead ? Colors.transparent : OrbitColors.blueHorizon,
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              notif.title,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: notif.isRead ? FontWeight.w600 : FontWeight.bold,
                                                color: OrbitColors.textPrimary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            _formatTimestamp(notif.timestamp),
                                            style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        notif.message,
                                        style: const TextStyle(fontSize: 12, height: 1.35, color: OrbitColors.textSecondary),
                                      ),
                                      if (displayAction != null) ...[
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                'Action Route: $displayAction',
                                                style: const TextStyle(fontSize: 11, color: OrbitColors.blueHorizon, fontWeight: FontWeight.w600),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            const Icon(Icons.arrow_forward, size: 12, color: OrbitColors.blueHorizon),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
