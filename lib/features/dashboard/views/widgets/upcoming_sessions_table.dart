import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../candidate/views/admin_candidate_360_view.dart';
import '../../models/dashboard_data.dart';

/// Management table for upcoming Proposal Defence & Viva Voce sessions with operational ownership.
class UpcomingSessionsTable extends StatelessWidget {
  const UpcomingSessionsTable({
    super.key,
    required this.sessions,
    required this.activeFilter,
    required this.onFilterChanged,
    this.onOpenCalendar,
    this.onLaunchSessionWorkspace,
  });

  final List<UpcomingSession> sessions;
  final String activeFilter;
  final ValueChanged<String> onFilterChanged;
  final VoidCallback? onOpenCalendar;
  final ValueChanged<UpcomingSession>? onLaunchSessionWorkspace;

  static const List<String> filterOptions = [
    'All',
    'Proposal Defence',
    'Viva Voce',
    'Action Required',
  ];

  @override
  Widget build(BuildContext context) {
    final candidateSessions = sessions
        .where((s) => s.isCandidateExamination)
        .toList();

    return OrbitCard(
      title: 'Upcoming PD & Viva Voce Sessions',
      subtitle: 'Scheduled defence and examination panels awaiting governance execution & panel readiness',
      titleIcon: Icons.calendar_month_outlined,
      padding: EdgeInsets.zero,
      headerAction: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          OrbitBadge(
            label: '${candidateSessions.length} Cases',
            variant: OrbitBadgeVariant.primary,
          ),
          if (onOpenCalendar != null) ...[
            const SizedBox(width: OrbitSpacing.xs),
            OutlinedButton.icon(
              onPressed: onOpenCalendar,
              icon: const Icon(Icons.calendar_today_rounded, size: 13),
              label: const Text('Calendar View', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
              style: OutlinedButton.styleFrom(
                foregroundColor: OrbitColors.blueHorizon,
                side: const BorderSide(color: OrbitColors.border),
                padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.sm, vertical: 0),
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusSm),
              ),
            ),
          ],
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter Chips Toolbar
          Padding(
            padding: const EdgeInsets.fromLTRB(
              OrbitSpacing.lg,
              OrbitSpacing.sm,
              OrbitSpacing.lg,
              OrbitSpacing.sm,
            ),
            child: Wrap(
              spacing: OrbitSpacing.xs,
              children: filterOptions.map((filter) {
                final isSelected = activeFilter == filter;
                return ChoiceChip(
                  label: Text(
                    filter,
                    style: OrbitTypography.badge(
                      color: isSelected ? Colors.white : OrbitColors.textSecondary,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: OrbitColors.blueHorizon,
                  backgroundColor: OrbitColors.surfaceSubdued,
                  shape: RoundedRectangleBorder(
                    borderRadius: OrbitSpacing.borderRadiusFull,
                    side: BorderSide(
                      color: isSelected ? OrbitColors.blueHorizon : OrbitColors.border,
                      width: 1,
                    ),
                  ),
                  onSelected: (_) => onFilterChanged(filter),
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                );
              }).toList(),
            ),
          ),
          const Divider(height: 1, color: OrbitColors.border),

          // Custom Responsive Enterprise Table
          LayoutBuilder(
            builder: (context, constraints) {
              const minTableWidth = 720.0;
              final tableWidth = constraints.maxWidth > minTableWidth
                  ? constraints.maxWidth
                  : minTableWidth;

              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: tableWidth,
                  child: Column(
                    children: [
                      // Header Row
                      _buildTableHeader(),
                      const Divider(height: 1, color: OrbitColors.border),

                      // Data Rows
                      if (candidateSessions.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(OrbitSpacing.xl),
                          child: Center(
                            child: Text(
                              'No sessions found matching "$activeFilter"',
                              style: OrbitTypography.body(color: OrbitColors.textMuted),
                            ),
                          ),
                        )
                      else
                        ...candidateSessions.map(
                          (session) => _TableRow(
                            session: session,
                            onLaunchWorkspace: () {
                              if (onLaunchSessionWorkspace != null) {
                                onLaunchSessionWorkspace!(session);
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Session workspace opened for ${session.candidateName}'),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTableHeader() {
    return Container(
      color: OrbitColors.surfaceSubdued,
      padding: const EdgeInsets.symmetric(
        horizontal: OrbitSpacing.md,
        vertical: OrbitSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            flex: 16,
            child: Text(
              'CANDIDATE & ID',
              style: OrbitTypography.tableHeader().copyWith(fontSize: 10.5),
            ),
          ),
          const SizedBox(width: OrbitSpacing.xs),
          Expanded(
            flex: 12,
            child: Text(
              'PROGRAMME',
              style: OrbitTypography.tableHeader().copyWith(fontSize: 10.5),
            ),
          ),
          const SizedBox(width: OrbitSpacing.xs),
          Expanded(
            flex: 8,
            child: Text(
              'TYPE',
              style: OrbitTypography.tableHeader().copyWith(fontSize: 10.5),
            ),
          ),
          const SizedBox(width: OrbitSpacing.xs),
          Expanded(
            flex: 11,
            child: Text(
              'DATE & TIME',
              style: OrbitTypography.tableHeader().copyWith(fontSize: 10.5),
            ),
          ),
          const SizedBox(width: OrbitSpacing.xs),
          Expanded(
            flex: 11,
            child: Text(
              'OWNER / CHAIR',
              style: OrbitTypography.tableHeader().copyWith(fontSize: 10.5),
            ),
          ),
          const SizedBox(width: OrbitSpacing.xs),
          Expanded(
            flex: 13,
            child: Text(
              'PANEL STATUS',
              style: OrbitTypography.tableHeader().copyWith(fontSize: 10.5),
            ),
          ),
          const SizedBox(width: OrbitSpacing.xs),
          Expanded(
            flex: 14,
            child: Text(
              'READINESS',
              style: OrbitTypography.tableHeader().copyWith(fontSize: 10.5),
            ),
          ),
          const SizedBox(width: 32),
        ],
      ),
    );
  }
}

class _TableRow extends StatefulWidget {
  const _TableRow({
    required this.session,
    required this.onLaunchWorkspace,
  });

  final UpcomingSession session;
  final VoidCallback onLaunchWorkspace;

  @override
  State<_TableRow> createState() => _TableRowState();
}

class _TableRowState extends State<_TableRow> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final session = widget.session;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Container(
        decoration: BoxDecoration(
          color: _isHovered ? OrbitColors.surfaceHover : Colors.transparent,
          border: const Border(
            bottom: BorderSide(color: OrbitColors.border, width: 1),
          ),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: OrbitSpacing.md,
          vertical: OrbitSpacing.sm + 1,
        ),
        child: Row(
          children: [
            // Candidate & ID
            Expanded(
              flex: 16,
              child: InkWell(
                onTap: () {
                  AdminCandidate360Modal.show(
                    context,
                    candidateId: session.candidateId,
                    candidateName: session.candidateName,
                    programme: session.programme,
                  );
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      session.candidateName,
                      style: OrbitTypography.tableCell(isBold: true).copyWith(fontSize: 12, color: OrbitColors.blueHorizon),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      session.candidateId,
                      style: OrbitTypography.identifierTag(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: OrbitSpacing.xs),

            // Programme
            Expanded(
              flex: 12,
              child: Text(
                session.programme,
                style: OrbitTypography.tableCell().copyWith(fontSize: 11),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: OrbitSpacing.xs),

            // Type Badge
            Expanded(
              flex: 8,
              child: Align(
                alignment: Alignment.centerLeft,
                child: OrbitBadge(
                  label: session.sessionType == 'Proposal Defence' ? 'PD' : 'Viva',
                  variant: session.sessionType == 'Viva Voce'
                      ? OrbitBadgeVariant.violet
                      : OrbitBadgeVariant.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                ),
              ),
            ),
            const SizedBox(width: OrbitSpacing.xs),

            // Date & Time
            Expanded(
              flex: 11,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    session.date,
                    style: OrbitTypography.tableCell(isBold: true).copyWith(fontSize: 11.5),
                  ),
                  Text(
                    session.time,
                    style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 10.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: OrbitSpacing.xs),

            // Owner / Chair
            Expanded(
              flex: 11,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: session.primaryOwner == 'Unassigned'
                          ? OrbitColors.warning.withValues(alpha: 0.15)
                          : OrbitColors.surfaceSubdued,
                      borderRadius: OrbitSpacing.borderRadiusSm,
                      border: Border.all(
                        color: session.primaryOwner == 'Unassigned'
                            ? OrbitColors.warning.withValues(alpha: 0.4)
                            : OrbitColors.border,
                      ),
                    ),
                    child: Text(
                      session.primaryOwner == 'Unassigned' ? 'Unassigned' : 'Owner: ${session.primaryOwner}',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: session.primaryOwner == 'Unassigned'
                            ? OrbitColors.warning
                            : OrbitColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'Chair: ${session.chairperson}',
                    style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: OrbitSpacing.xs),

            // Panel Status
            Expanded(
              flex: 13,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  OrbitBadge(
                    label: session.panelReportStatus,
                    variant: session.panelReportVariant,
                    showDot: true,
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    session.panelConfirmationLabel,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: session.panelConfirmationVariant == OrbitBadgeVariant.success
                          ? OrbitColors.success
                          : (session.panelConfirmationVariant == OrbitBadgeVariant.warning
                              ? OrbitColors.warning
                              : OrbitColors.critical),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: OrbitSpacing.xs),

            // Readiness Badge
            Expanded(
              flex: 14,
              child: Align(
                alignment: Alignment.centerLeft,
                child: OrbitBadge(
                  label: session.readinessStatus,
                  variant: session.readinessVariant,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                ),
              ),
            ),

            // Action Button
            SizedBox(
              width: 32,
              child: IconButton(
                icon: const Icon(Icons.arrow_forward_rounded, size: 15, color: OrbitColors.blueHorizon),
                tooltip: 'Launch session workspace',
                splashRadius: 14,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: widget.onLaunchWorkspace,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
