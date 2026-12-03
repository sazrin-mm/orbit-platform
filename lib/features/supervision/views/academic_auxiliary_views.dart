import 'package:flutter/material.dart';
import '../../../config/institution_config.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../shared/services/notifications/orbit_notification_service.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../../shared/widgets/orbit_reset_password_modal.dart';

/// Full-page Notifications view for Academic personas (e.g. Prof. Hamzah).
class AcademicNotificationsView extends StatefulWidget {
  const AcademicNotificationsView({
    super.key,
    this.onNavigateBack,
    this.onNavigateToRoute,
  });

  final VoidCallback? onNavigateBack;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<AcademicNotificationsView> createState() => _AcademicNotificationsViewState();
}

class _AcademicNotificationsViewState extends State<AcademicNotificationsView> {
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final activeProfile = InstitutionConfig.activeProfile;
    final notifications = OrbitNotificationService.instance.getNotifications(activeProfile.id);
    final filtered = notifications.where((n) {
      if (_filter == 'Unread') return !n.isRead;
      return true;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (widget.onNavigateBack != null)
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: widget.onNavigateBack,
                  tooltip: 'Back',
                ),
              const Icon(Icons.notifications_active_outlined, size: 28, color: OrbitColors.blueHorizon),
              const SizedBox(width: OrbitSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Notifications & System Alerts',
                      style: OrbitTypography.pageTitle(),
                    ),
                    Text(
                      'Academic Account: ${activeProfile.displayName}',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  setState(() {
                    OrbitNotificationService.instance.markAllAsRead(activeProfile.id);
                  });
                },
                icon: const Icon(Icons.done_all, size: 16),
                label: const Text('Mark all as read'),
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.md),
          Row(
            children: [
              ChoiceChip(
                label: Text('All (${notifications.length})'),
                selected: _filter == 'All',
                onSelected: (val) => setState(() => _filter = 'All'),
              ),
              const SizedBox(width: OrbitSpacing.xs),
              ChoiceChip(
                label: Text('Unread (${notifications.where((n) => !n.isRead).length})'),
                selected: _filter == 'Unread',
                onSelected: (val) => setState(() => _filter = 'Unread'),
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.md),
          if (filtered.isEmpty)
            OrbitCard(
              child: Padding(
                padding: const EdgeInsets.all(OrbitSpacing.xl),
                child: Center(
                  child: Column(
                    children: const [
                      Icon(Icons.notifications_off_outlined, size: 48, color: OrbitColors.textMuted),
                      SizedBox(height: OrbitSpacing.sm),
                      Text(
                        'No notifications found',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'You are completely caught up on all academic assignments and alerts.',
                        style: TextStyle(color: OrbitColors.textSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              separatorBuilder: (context, index) => const SizedBox(height: OrbitSpacing.sm),
              itemBuilder: (context, index) {
                final notif = filtered[index];
                return OrbitCard(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: notif.isRead
                          ? OrbitColors.surfaceSubdued
                          : OrbitColors.blueHorizon.withValues(alpha: 0.15),
                      child: Icon(
                        notif.isRead ? Icons.notifications_none : Icons.notifications_active,
                        color: notif.isRead ? OrbitColors.textMuted : OrbitColors.blueHorizon,
                        size: 20,
                      ),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            notif.title,
                            style: TextStyle(
                              fontWeight: notif.isRead ? FontWeight.w500 : FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        if (!notif.isRead)
                          const OrbitBadge(
                            label: 'NEW',
                            variant: OrbitBadgeVariant.warning,
                          ),
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(notif.message, style: const TextStyle(fontSize: 13)),
                        const SizedBox(height: 4),
                        Text(
                          notif.timestamp.toIso8601String().substring(0, 16).replaceAll('T', ' '),
                          style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                        ),
                      ],
                    ),
                    onTap: () {
                      setState(() {
                        OrbitNotificationService.instance.markAsRead(activeProfile.id, notif.id);
                      });
                      final dest = notif.effectiveDestination;
                      if (dest != null && widget.onNavigateToRoute != null) {
                        widget.onNavigateToRoute!(dest);
                      }
                    },
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

/// Full-page Help / Account view for Academic personas (e.g. Prof. Hamzah).
class AcademicHelpAccountView extends StatelessWidget {
  const AcademicHelpAccountView({
    super.key,
    required this.profile,
    this.onNavigateBack,
    this.onNavigateToRoute,
  });

  final OrbitUserProfile profile;
  final VoidCallback? onNavigateBack;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (onNavigateBack != null)
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: onNavigateBack,
                  tooltip: 'Back',
                ),
              const Icon(Icons.help_outline_rounded, size: 28, color: OrbitColors.blueHorizon),
              const SizedBox(width: OrbitSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Help & Account Management',
                      style: OrbitTypography.pageTitle(),
                    ),
                    Text(
                      'Academic User Account: ${profile.displayName}',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.lg),
          OrbitCard(
            child: Padding(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: OrbitColors.blueHorizon,
                        child: Text(
                          profile.initials,
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: OrbitSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profile.displayName,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary),
                            ),
                            Text(
                              profile.email,
                              style: const TextStyle(fontSize: 13, color: OrbitColors.textSecondary),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Rank / Role: ${profile.roleTitle} · ${profile.faculty ?? "OUM"}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF0369A1)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 28),
                  Wrap(
                    spacing: 24,
                    runSpacing: 12,
                    children: [
                      _buildInfoItem('Staff / Academic ID', profile.academicId ?? profile.id),
                      _buildInfoItem('Faculty', profile.faculty ?? 'Faculty of Computing and Analytics'),
                      _buildInfoItem('Supervisee Capacity', 'Professor (50 capacity · 4 active supervisees)'),
                      _buildInfoItem('Assessor Eligibility', 'MQA Level 8 Accredited Post-Graduate Evaluator'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => OrbitResetPasswordModal.show(context, profile: profile),
                        icon: const Icon(Icons.lock_reset_rounded, size: 16),
                        label: const Text('Reset Account Password', style: TextStyle(fontWeight: FontWeight.w700)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F2A4A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => OrbitResetPasswordModal.showAdminResetOtherUser(context, profile: profile),
                        icon: const Icon(Icons.admin_panel_settings_outlined, size: 16),
                        label: const Text("Admin: Reset Other User's Password", style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => onNavigateToRoute?.call('login'),
                        icon: const Icon(Icons.logout_rounded, size: 16),
                        label: const Text('Sign Out / Login Page (Forgot Password)', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: OrbitSpacing.lg),
          Text('Help & Support Channels', style: OrbitTypography.sectionTitle()),
          const SizedBox(height: OrbitSpacing.sm),
          OrbitCard(
            child: Padding(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.school_outlined, color: OrbitColors.blueHorizon),
                    title: const Text('OUM Graduate Centre (OUMGC) Academic Support', style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: const Text('Contact for doctoral supervision policies, PGR forms, and appointment clarifications: cgs@oum.edu.my'),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.menu_book_outlined, color: OrbitColors.blueHorizon),
                    title: const Text('ORBIT Platform Documentation & PGR Guidelines', style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: const Text('Access the latest doctoral regulations, supervisor checklists, and rubric guidelines.'),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.support_agent_outlined, color: OrbitColors.blueHorizon),
                    title: const Text('Technical Support & System Help Desk', style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: const Text('Experiencing technical difficulties? Contact IT Services: helpdesk@oum.edu.my'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary)),
      ],
    );
  }
}
