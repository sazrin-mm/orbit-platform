import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../models/application_models.dart';

/// Responsive, interactive queue table for cross-faculty applications.
class ApplicationQueueTable extends StatelessWidget {
  const ApplicationQueueTable({
    super.key,
    required this.applications,
    required this.onSelectCase,
    required this.onReassignCase,
  });

  final List<ApplicationCase> applications;
  final ValueChanged<ApplicationCase> onSelectCase;
  final ValueChanged<ApplicationCase> onReassignCase;

  @override
  Widget build(BuildContext context) {
    if (applications.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(OrbitSpacing.xxl),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.inbox_outlined,
              size: 48,
              color: OrbitColors.textMuted,
            ),
            const SizedBox(height: OrbitSpacing.md),
            Text(
              'No applications match your selected filters',
              style: OrbitTypography.sectionTitle(color: OrbitColors.textSecondary),
            ),
            const SizedBox(height: OrbitSpacing.xs),
            Text(
              'Try clearing filters or switching tabs to view other active cases.',
              style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const minTableWidth = 1180.0;
        final tableWidth = constraints.maxWidth > minTableWidth
            ? constraints.maxWidth
            : minTableWidth;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: tableWidth,
            child: Column(
              children: [
                // Table Header
                _buildTableHeader(),
                const Divider(height: 1, color: OrbitColors.border),

                // Table Rows
                ...applications.map((app) {
                  return _ApplicationTableRow(
                    application: app,
                    onTap: () => onSelectCase(app),
                    onReassign: () => onReassignCase(app),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTableHeader() {
    return Container(
      color: OrbitColors.surfaceSubdued,
      padding: const EdgeInsets.symmetric(
        horizontal: OrbitSpacing.lg,
        vertical: OrbitSpacing.sm + 2,
      ),
      child: Row(
        children: [
          Expanded(
            flex: 18,
            child: Text(
              'CANDIDATE & ID',
              style: OrbitTypography.tableHeader(),
            ),
          ),
          const SizedBox(width: OrbitSpacing.xs),
          Expanded(
            flex: 16,
            child: Text(
              'FACULTY / PROGRAMME',
              style: OrbitTypography.tableHeader(),
            ),
          ),
          const SizedBox(width: OrbitSpacing.xs),
          Expanded(
            flex: 14,
            child: Text(
              'APPLICATION',
              style: OrbitTypography.tableHeader(),
            ),
          ),
          const SizedBox(width: OrbitSpacing.xs),
          Expanded(
            flex: 10,
            child: Text(
              'SUBMITTED',
              style: OrbitTypography.tableHeader(),
            ),
          ),
          const SizedBox(width: OrbitSpacing.xs),
          Expanded(
            flex: 16,
            child: Text(
              'CURRENT STAGE',
              style: OrbitTypography.tableHeader(),
            ),
          ),
          const SizedBox(width: OrbitSpacing.xs),
          Expanded(
            flex: 12,
            child: Text(
              'CURRENT OWNER',
              style: OrbitTypography.tableHeader(),
            ),
          ),
          const SizedBox(width: OrbitSpacing.xs),
          Expanded(
            flex: 12,
            child: Text(
              'WAITING WITH',
              style: OrbitTypography.tableHeader(),
            ),
          ),
          const SizedBox(width: OrbitSpacing.xs),
          Expanded(
            flex: 9,
            child: Text(
              'AGE / DUE',
              style: OrbitTypography.tableHeader(),
            ),
          ),
          const SizedBox(width: OrbitSpacing.xs),
          Expanded(
            flex: 14,
            child: Text(
              'READINESS',
              style: OrbitTypography.tableHeader(),
            ),
          ),
          const SizedBox(width: OrbitSpacing.xs),
          Expanded(
            flex: 16,
            child: Text(
              'NEXT ACTION',
              style: OrbitTypography.tableHeader(),
            ),
          ),
          const SizedBox(width: OrbitSpacing.xs),
          const SizedBox(
            width: 80,
            child: Text(
              'ACTION',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: OrbitColors.textMuted,
                letterSpacing: 0.5,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class _ApplicationTableRow extends StatefulWidget {
  const _ApplicationTableRow({
    required this.application,
    required this.onTap,
    required this.onReassign,
  });

  final ApplicationCase application;
  final VoidCallback onTap;
  final VoidCallback onReassign;

  @override
  State<_ApplicationTableRow> createState() => _ApplicationTableRowState();
}

class _ApplicationTableRowState extends State<_ApplicationTableRow> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final app = widget.application;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: InkWell(
        onTap: widget.onTap,
        child: Container(
          decoration: BoxDecoration(
            color: _isHovered ? OrbitColors.surfaceHover : Colors.transparent,
            border: const Border(
              bottom: BorderSide(color: OrbitColors.border, width: 1),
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
                flex: 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.candidateName,
                      style: OrbitTypography.tableCell(isBold: true),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${app.candidateId} · ${app.orbitCaseRef}',
                      style: OrbitTypography.bodySmall(
                        color: OrbitColors.textMuted,
                      ).copyWith(fontSize: 10.5),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: OrbitSpacing.xs),

              // Faculty / Programme
              Expanded(
                flex: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.programme,
                      style: OrbitTypography.tableCell(isBold: true).copyWith(fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      app.faculty,
                      style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary)
                          .copyWith(fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: OrbitSpacing.xs),

              // Application Type
              Expanded(
                flex: 14,
                child: Row(
                  children: [
                    Flexible(
                      child: OrbitBadge(
                        label: app.isHistorical
                            ? 'PGR01'
                            : (app.id == 'APP-2026-SAZRIN-PGR12-1' ? 'PGR12-1' : app.formCode),
                        variant: app.isHistorical
                            ? OrbitBadgeVariant.secondary
                            : app.applicationType.badgeVariant,
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        app.isHistorical
                            ? 'PGR01 — Supervisor Nomination · Completed / Historical'
                            : (app.id == 'APP-2026-SAZRIN-PGR12-1'
                                ? 'PGR12-1 — Proposal Defence Application · Ready for PGC'
                                : app.applicationType.shortLabel),
                        style: OrbitTypography.tableCell(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: OrbitSpacing.xs),

              // Submitted Date
              Expanded(
                flex: 10,
                child: Text(
                  app.submittedDate,
                  style: OrbitTypography.tableCell(),
                ),
              ),
              const SizedBox(width: OrbitSpacing.xs),

              // Current Stage
              Expanded(
                flex: 16,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: OrbitBadge(
                    label: app.isHistorical
                        ? 'Completed / Historical'
                        : app.stage.label,
                    variant: app.isHistorical
                        ? OrbitBadgeVariant.neutral
                        : app.stage.badgeVariant,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                  ),
                ),
              ),
              const SizedBox(width: OrbitSpacing.xs),

              // Current Owner (4-tier)
              Expanded(
                flex: 12,
                child: Row(
                  children: [
                    Icon(
                      app.isHistorical || app.ownership.isUnassigned
                          ? Icons.person_outline
                          : Icons.account_circle_outlined,
                      size: 14,
                      color: app.isHistorical
                          ? OrbitColors.textMuted
                          : (app.ownership.isUnassigned
                              ? OrbitColors.crimson
                              : OrbitColors.blueHorizon),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        app.isHistorical
                            ? '—'
                            : (app.ownership.primaryOwner.isEmpty
                                ? 'Unassigned'
                                : app.ownership.primaryOwner),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: (app.isHistorical || !app.ownership.isUnassigned)
                              ? FontWeight.w500
                              : FontWeight.w700,
                          color: app.isHistorical
                              ? OrbitColors.textMuted
                              : (app.ownership.isUnassigned
                                  ? OrbitColors.crimson
                                  : OrbitColors.textPrimary),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: OrbitSpacing.xs),

              // Waiting With
              Expanded(
                flex: 12,
                child: Text(
                  app.isHistorical || app.waitingWith == WaitingWithParty.none
                      ? '—'
                      : app.waitingWith.label,
                  style: OrbitTypography.tableCell().copyWith(
                    fontSize: 11.5,
                    color: (app.isHistorical || app.waitingWith == WaitingWithParty.none)
                        ? OrbitColors.textMuted
                        : OrbitColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: OrbitSpacing.xs),

              // Age / Due
              Expanded(
                flex: 9,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      app.isHistorical ? 'Completed' : '${app.ageDays}d old',
                      style: OrbitTypography.tableCell(isBold: !app.isHistorical).copyWith(
                        fontSize: 11.5,
                        color: app.isHistorical ? OrbitColors.textSecondary : null,
                      ),
                    ),
                    Text(
                      app.isHistorical
                          ? (app.completedDate ?? '18 Jan 2026')
                          : (app.isOverdue
                              ? 'Overdue'
                              : (app.dueDays == 0 ? 'Due today' : '${app.dueDays}d left')),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: app.isHistorical
                            ? OrbitColors.textMuted
                            : (app.isOverdue
                                ? OrbitColors.crimson
                                : (app.dueDays <= 1 ? OrbitColors.sunset : OrbitColors.textMuted)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: OrbitSpacing.xs),

              // Readiness
              Expanded(
                flex: 14,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: OrbitBadge(
                    label: app.isHistorical
                        ? 'Completed / Historical'
                        : app.readiness.label,
                    variant: app.isHistorical
                        ? OrbitBadgeVariant.neutral
                        : app.readiness.badgeVariant,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                  ),
                ),
              ),
              const SizedBox(width: OrbitSpacing.xs),

              // Next Action
              Expanded(
                flex: 16,
                child: Text(
                  app.nextAction,
                  style: OrbitTypography.tableCell(color: OrbitColors.textSecondary)
                      .copyWith(fontSize: 11.5),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: OrbitSpacing.xs),

              // Action Button
              SizedBox(
                width: 80,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: OrbitColors.blueHorizon,
                        side: const BorderSide(color: OrbitColors.blueHorizon),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        minimumSize: const Size(60, 28),
                        shape: RoundedRectangleBorder(
                          borderRadius: OrbitSpacing.borderRadiusSm,
                        ),
                      ),
                      onPressed: widget.onTap,
                      child: const Text(
                        'Open',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
