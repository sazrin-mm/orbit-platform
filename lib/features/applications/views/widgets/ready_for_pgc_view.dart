import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/application_models.dart';

/// Dedicated staging view for applications verified and cleared for PGC / MJPAU committee paper inclusion.
class ReadyForPgcView extends StatelessWidget {
  const ReadyForPgcView({
    super.key,
    required this.readyApplications,
    required this.onOpenCase,
    this.onOpenCommitteeCentre,
  });

  final List<ApplicationCase> readyApplications;
  final ValueChanged<ApplicationCase> onOpenCase;
  final VoidCallback? onOpenCommitteeCentre;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Banner / Staging Summary
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 750;

            final bannerContent = Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: OrbitColors.success.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.verified_rounded,
                    color: OrbitColors.success,
                    size: 24,
                  ),
                ),
                const SizedBox(width: OrbitSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: OrbitSpacing.sm,
                        runSpacing: OrbitSpacing.xs,
                        children: [
                          Text(
                            '${readyApplications.length} Applications Cleared for PGC Staging',
                            style: OrbitTypography.sectionTitle(
                              color: OrbitColors.success,
                            ),
                          ),
                          const OrbitBadge(
                            label: 'Target Cycle: 09/2026',
                            variant: OrbitBadgeVariant.success,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'All application-specific administrative, supervisory, academic and governance verification checkpoints have been completed. Cases are staged for committee paper extraction.',
                        style: OrbitTypography.bodySmall(
                          color: OrbitColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );

            final button = ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: OrbitColors.blueHorizon,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: OrbitSpacing.lg,
                  vertical: OrbitSpacing.sm + 2,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: OrbitSpacing.borderRadiusSm,
                ),
              ),
              icon: const Icon(Icons.account_balance_outlined, size: 16),
              label: const Text(
                'Open Committee Record (M03)',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              onPressed: () {
                if (onOpenCommitteeCentre != null) {
                  onOpenCommitteeCentre!();
                } else {
                  _showM03HandoffModal(context);
                }
              },
            );

            return Container(
              decoration: BoxDecoration(
                color: OrbitColors.successLight,
                border: Border.all(color: OrbitColors.successBorder),
                borderRadius: OrbitSpacing.borderRadiusMd,
              ),
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              child: isWide
                  ? Row(
                      children: [
                        Expanded(child: bannerContent),
                        const SizedBox(width: OrbitSpacing.md),
                        button,
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        bannerContent,
                        const SizedBox(height: OrbitSpacing.md),
                        button,
                      ],
                    ),
            );
          },
        ),

        const SizedBox(height: OrbitSpacing.lg),

        // Docket Staging Table Card
        OrbitCard(
          title: 'PGC Docket & Committee Paper Staging Deck',
          subtitle:
              'Cross-faculty items formatted for the Postgraduate Committee (PGC) staging docket',
          titleIcon: Icons.table_chart_outlined,
          padding: EdgeInsets.zero,
          headerAction: OrbitBadge(
            label: '${readyApplications.length} Ready Cases',
            variant: OrbitBadgeVariant.success,
          ),
          child: readyApplications.isEmpty
              ? Container(
                  padding: const EdgeInsets.all(OrbitSpacing.xl),
                  alignment: Alignment.center,
                  child: Text(
                    'No applications currently marked Ready for PGC.',
                    style: OrbitTypography.body(color: OrbitColors.textMuted),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    const minTableWidth = 1000.0;
                    final tableWidth = constraints.maxWidth > minTableWidth
                        ? constraints.maxWidth
                        : minTableWidth;

                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: tableWidth,
                        child: Column(
                          children: [
                            // Header
                            Container(
                              color: OrbitColors.surfaceSubdued,
                              padding: const EdgeInsets.symmetric(
                                horizontal: OrbitSpacing.lg,
                                vertical: OrbitSpacing.sm,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 22,
                                    child: Text(
                                      'CANDIDATE & ID',
                                      style: OrbitTypography.tableHeader(),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 18,
                                    child: Text(
                                      'FACULTY',
                                      style: OrbitTypography.tableHeader(),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 16,
                                    child: Text(
                                      'APPLICATION / CODE',
                                      style: OrbitTypography.tableHeader(),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 14,
                                    child: Text(
                                      'OUMGC VERIFICATION',
                                      style: OrbitTypography.tableHeader(),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 14,
                                    child: Text(
                                      'PROPOSED CYCLE',
                                      style: OrbitTypography.tableHeader(),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 16,
                                    child: Text(
                                      'PAPER STATUS',
                                      style: OrbitTypography.tableHeader(),
                                    ),
                                  ),
                                  const SizedBox(
                                    width: 100,
                                    child: Text(
                                      'ACTION',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: OrbitColors.textMuted,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(height: 1, color: OrbitColors.border),

                            // Rows
                            ...readyApplications.map((app) {
                              return Container(
                                decoration: const BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: OrbitColors.border,
                                      width: 1,
                                    ),
                                  ),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: OrbitSpacing.lg,
                                  vertical: OrbitSpacing.md - 2,
                                ),
                                child: Row(
                                  children: [
                                    // Candidate & ID
                                    Expanded(
                                      flex: 22,
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            app.candidateName,
                                            style: OrbitTypography.tableCell(
                                              isBold: true,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${app.candidateId} · ${app.orbitCaseRef}',
                                            style: OrbitTypography.identifierTag(),
                                          ),
                                        ],
                                      ),
                                    ),

                                    // Faculty
                                    Expanded(
                                      flex: 18,
                                      child: Text(
                                        app.faculty,
                                        style: OrbitTypography.tableCell(),
                                      ),
                                    ),

                                    // Application Type & Form Code
                                    Expanded(
                                      flex: 16,
                                      child: Row(
                                        children: [
                                          OrbitBadge(
                                            label: app.formCode,
                                            variant: app.applicationType.badgeVariant,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              app.applicationType.shortLabel,
                                              style: OrbitTypography.tableCell(),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    // OUMGC Verification
                                    const Expanded(
                                      flex: 14,
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: OrbitBadge(
                                          label: '8/8 Verified',
                                          variant: OrbitBadgeVariant.success,
                                          showDot: true,
                                        ),
                                      ),
                                    ),

                                    // Proposed PGC Cycle
                                    Expanded(
                                      flex: 14,
                                      child: Text(
                                        app.targetPgcCycle,
                                        style: OrbitTypography.tableCell(
                                          color: OrbitColors.blueHorizon,
                                          isBold: true,
                                        ),
                                      ),
                                    ),

                                    // Paper Readiness Status
                                    const Expanded(
                                      flex: 16,
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: OrbitBadge(
                                          label: 'Ready for Committee Paper',
                                          variant: OrbitBadgeVariant.success,
                                        ),
                                      ),
                                    ),

                                    // Action
                                    SizedBox(
                                      width: 100,
                                      child: OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: OrbitColors.blueHorizon,
                                          side: const BorderSide(
                                            color: OrbitColors.blueHorizon,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                OrbitSpacing.borderRadiusSm,
                                          ),
                                        ),
                                        onPressed: () => onOpenCase(app),
                                        child: const Text(
                                          'Review Docket',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _showM03HandoffModal(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: OrbitSpacing.borderRadiusLg,
          ),
          title: Row(
            children: [
              const Icon(
                Icons.account_balance_outlined,
                color: OrbitColors.blueHorizon,
                size: 22,
              ),
              const SizedBox(width: OrbitSpacing.sm),
              const Text(
                'Postgraduate Committee (PGC) Handoff (ORB-UI-M03)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(OrbitSpacing.md),
                  decoration: BoxDecoration(
                    color: OrbitColors.infoLight,
                    borderRadius: OrbitSpacing.borderRadiusMd,
                    border: Border.all(color: OrbitColors.infoBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        color: OrbitColors.blueHorizon,
                        size: 20,
                      ),
                      const SizedBox(width: OrbitSpacing.sm),
                      Expanded(
                        child: Text(
                          'ORB-UI-M03 Governance & Committee Centre Handoff Point',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: OrbitColors.blueHorizon,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: OrbitSpacing.md),
                Text(
                  'In milestone ORB-UI-M03, this affordance will automatically package these ${readyApplications.length} cleared cases into the official PGC Master Agenda & Committee Paper bundle for formal meeting deliberation.',
                  style: OrbitTypography.bodySmall(),
                ),
                const SizedBox(height: OrbitSpacing.sm),
                Text(
                  'Deliberate prototype milestone boundary: Committee-cycle management, paper generation, deliberation/decision capture, meeting records, and subsequent Ready-for-MJPAU workflow will be implemented in Milestone 03.',
                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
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
              child: const Text('Understood'),
            ),
          ],
        );
      },
    );
  }
}
