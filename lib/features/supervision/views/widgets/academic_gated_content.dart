import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';

/// Reusable Gated Content Placeholder for confidential academic workspaces.
///
/// Prompts the user to accept their appointment offer in "Appointments & Letters"
/// before unlocking manuscripts, evaluation rubrics, or defence scheduling.
class AcademicGatedContent extends StatelessWidget {
  const AcademicGatedContent({
    super.key,
    this.title = 'WORKSPACE CONTENT LOCKED',
    this.message =
        'Under university guidelines, complete assessment rubrics, candidate manuscripts, virtual defense links, and qualitative templates are strictly confidential.',
    this.actionHint =
        'Please go to the Appointments & Letters tab and accept the nomination invitation first to unlock this section.',
    this.onGoToAppointments,
    this.onAcceptOffer,
  });

  final String title;
  final String message;
  final String actionHint;
  final VoidCallback? onGoToAppointments;
  final VoidCallback? onAcceptOffer;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.xl, vertical: 48),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusLg,
        border: Border.all(
          color: OrbitColors.border,
          style: BorderStyle.solid,
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Lock Icon Badge
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: OrbitColors.warning.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.lock_outline_rounded,
                  size: 32,
                  color: OrbitColors.warning,
                ),
              ),

              const SizedBox(height: 20),

              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: OrbitColors.textPrimary,
                  letterSpacing: 0.5,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 10),

              Text(
                message,
                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 20),

              // Action Hint Box
              Container(
                padding: const EdgeInsets.all(OrbitSpacing.md),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB), // Amber tint
                  borderRadius: OrbitSpacing.borderRadiusMd,
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.thumb_up_alt_outlined, color: Color(0xFFD97706), size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        actionHint,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (onAcceptOffer != null || onGoToAppointments != null) ...[
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: onAcceptOffer ?? onGoToAppointments,
                  icon: const Icon(Icons.assignment_turned_in_outlined, size: 16),
                  label: Text(onAcceptOffer != null ? 'Review & Accept Offer' : 'Go to Appointments & Letters'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF091E42),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
