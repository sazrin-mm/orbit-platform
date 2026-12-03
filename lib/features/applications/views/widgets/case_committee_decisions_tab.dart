import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/application_models.dart';

/// Tab 7 of Application Case Workspace: Committee Staging, Target PGC Cycle, and M03 Governance Handoff.
class CaseCommitteeDecisionsTab extends StatelessWidget {
  const CaseCommitteeDecisionsTab({
    super.key,
    required this.application,
    this.onOpenCommitteeCentre,
  });

  final ApplicationCase application;
  final VoidCallback? onOpenCommitteeCentre;

  @override
  Widget build(BuildContext context) {
    if (application.isHistorical ||
        application.id == 'APP-2026-SAZRIN-PGR01' ||
        application.id.contains('PGR01')) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(OrbitSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OrbitCard(
              title: 'Postgraduate Committee (PGC) Historical Deliberation Record',
              subtitle: 'Supervisory appointment confirmed and approved on 18 January 2026',
              titleIcon: Icons.account_balance_outlined,
              headerAction: const OrbitBadge(
                label: 'Completed / Historical',
                variant: OrbitBadgeVariant.secondary,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _buildStagingTile(
                          'GOVERNANCE STATUS',
                          'Approved by PGC',
                          Icons.verified_outlined,
                          OrbitColors.success,
                        ),
                      ),
                      const SizedBox(width: OrbitSpacing.md),
                      Expanded(
                        child: _buildStagingTile(
                          'APPROVAL DATE',
                          application.completedDate ?? '18 January 2026',
                          Icons.event_available_outlined,
                          OrbitColors.blueHorizon,
                        ),
                      ),
                      const SizedBox(width: OrbitSpacing.md),
                      Expanded(
                        child: _buildStagingTile(
                          'APPOINTMENT REFERENCE',
                          'SVN-AHMAD-ZAIDI-SAZRIN',
                          Icons.bookmark_outline_rounded,
                          OrbitColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: OrbitSpacing.lg),
                  const Divider(height: 1, color: OrbitColors.border),
                  const SizedBox(height: OrbitSpacing.md),
                  const Text(
                    'HISTORICAL PGC COMMITTEE RESOLUTION',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: OrbitColors.textMuted,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(OrbitSpacing.md),
                    decoration: BoxDecoration(
                      color: OrbitColors.surfaceSubdued,
                      borderRadius: OrbitSpacing.borderRadiusSm,
                      border: Border.all(color: OrbitColors.border),
                    ),
                    child: Text(
                      'Postgraduate Committee formally approved the appointment of Prof. Dr. Ahmad Zaidi as Main Supervisor for Sazrin bin Mohd (CGS-2026-PROP) on 18 January 2026 under confirmation reference SVN-AHMAD-ZAIDI-SAZRIN. This governance matter is concluded and archived.',
                      style: OrbitTypography.body(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Committee Staging Card
          OrbitCard(
            title: 'Postgraduate Committee (PGC) Staging',
            subtitle: 'Formal meeting cycle assignment, committee paper preparation and decision staging',
            titleIcon: Icons.account_balance_outlined,
            headerAction: OrbitBadge(
              label: application.committeePaperStatus,
              variant: application.stage == ApplicationStage.readyForPgc
                  ? OrbitBadgeVariant.success
                  : OrbitBadgeVariant.warning,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildStagingTile(
                        'TARGET PGC MEETING CYCLE',
                        application.targetPgcCycle,
                        Icons.event_outlined,
                        OrbitColors.blueHorizon,
                      ),
                    ),
                    const SizedBox(width: OrbitSpacing.md),
                    Expanded(
                      child: _buildStagingTile(
                        'COMMITTEE PAPER STATUS',
                        application.committeePaperStatus,
                        Icons.description_outlined,
                        application.stage == ApplicationStage.readyForPgc
                            ? OrbitColors.success
                            : OrbitColors.sunset,
                      ),
                    ),
                    const SizedBox(width: OrbitSpacing.md),
                    Expanded(
                      child: _buildStagingTile(
                        'MATTER CLASSIFICATION',
                        application.applicationType.label,
                        Icons.bookmark_outline_rounded,
                        OrbitColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: OrbitSpacing.lg),
                const Divider(height: 1, color: OrbitColors.border),
                const SizedBox(height: OrbitSpacing.md),

                // Decision Staging Details
                const Text(
                  'PGC COMMITTEE DELIBERATION RECORD',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: OrbitColors.textMuted,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(OrbitSpacing.md),
                  decoration: BoxDecoration(
                    color: OrbitColors.surfaceSubdued,
                    borderRadius: OrbitSpacing.borderRadiusSm,
                    border: Border.all(color: OrbitColors.border),
                  ),
                  child: Text(
                    application.stage == ApplicationStage.readyForPgc
                        ? 'Docket is verified and staged for ${application.targetPgcCycle}. Ready for committee paper extraction and PGC deliberation.'
                        : 'Application is currently in administrative verification stage. Complete verification checklist to mark ready for PGC committee staging.',
                    style: OrbitTypography.body(),
                  ),
                ),
                const SizedBox(height: OrbitSpacing.lg),

                // M03 Handoff Button
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.blueHorizon,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: OrbitSpacing.borderRadiusSm,
                      ),
                    ),
                    icon: const Icon(Icons.open_in_new_rounded, size: 16),
                    label: const Text(
                      'Open Committee Record (M03)',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                    ),
                    onPressed: () {
                      if (application.stage != ApplicationStage.readyForPgc) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.'),
                            backgroundColor: OrbitColors.warning,
                          ),
                        );
                        return;
                      }
                      if (onOpenCommitteeCentre != null) {
                        onOpenCommitteeCentre!();
                      } else {
                        _showM03HandoffDialog(context);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStagingTile(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: OrbitColors.textMuted,
                    letterSpacing: 0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  void _showM03HandoffDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: OrbitSpacing.borderRadiusLg,
          ),
          title: Row(
            children: [
              const Icon(Icons.account_balance_outlined, color: OrbitColors.blueHorizon, size: 22),
              const SizedBox(width: OrbitSpacing.sm),
              const Text('Postgraduate Committee (PGC) Handoff (ORB-UI-M03)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'You have requested to open the committee meeting record for ${application.orbitCaseRef}.',
                  style: OrbitTypography.body(),
                ),
                const SizedBox(height: OrbitSpacing.md),
                Container(
                  padding: const EdgeInsets.all(OrbitSpacing.md),
                  decoration: BoxDecoration(
                    color: OrbitColors.infoLight,
                    borderRadius: OrbitSpacing.borderRadiusSm,
                    border: Border.all(color: OrbitColors.infoBorder),
                  ),
                  child: Text(
                    'Milestone Boundary Notice: Committee-cycle management, paper generation, deliberation/decision capture, meeting records, and subsequent Ready-for-MJPAU workflow will be implemented in ORB-UI-M03 (Governance & Committee Centre).',
                    style: TextStyle(fontSize: 12, color: OrbitColors.blueHorizon, fontWeight: FontWeight.w500, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: OrbitColors.blueHorizon,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Acknowledge'),
            ),
          ],
        );
      },
    );
  }
}
