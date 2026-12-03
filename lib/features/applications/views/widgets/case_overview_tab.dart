import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/application_models.dart';

/// Tab 1 of Application Case Workspace: Overview, Candidate Profile, Title Control (16-word rule), and 4-tier Ownership.
class CaseOverviewTab extends StatefulWidget {
  const CaseOverviewTab({
    super.key,
    required this.application,
    required this.onUpdateProposedTitle,
    required this.onReassignCase,
  });

  final ApplicationCase application;
  final ValueChanged<String> onUpdateProposedTitle;
  final VoidCallback onReassignCase;

  @override
  State<CaseOverviewTab> createState() => _CaseOverviewTabState();
}

class _CaseOverviewTabState extends State<CaseOverviewTab> {
  late TextEditingController _titleController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.application.titleControl.proposedTitle ?? '',
    );
  }

  @override
  void didUpdateWidget(covariant CaseOverviewTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.application.titleControl.proposedTitle !=
        widget.application.titleControl.proposedTitle) {
      _titleController.text = widget.application.titleControl.proposedTitle ?? '';
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.application;
    final titleControl = app.titleControl;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Candidate Snapshot & 4-Tier Ownership Grid
          LayoutBuilder(
            builder: (context, constraints) {
              final isDesktop = constraints.maxWidth >= 900;

              if (isDesktop) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 55, child: _buildCandidateProfileCard(app)),
                    const SizedBox(width: OrbitSpacing.lg),
                    Expanded(flex: 45, child: _buildOwnershipCard(app)),
                  ],
                );
              }

              return Column(
                children: [
                  _buildCandidateProfileCard(app),
                  const SizedBox(height: OrbitSpacing.lg),
                  _buildOwnershipCard(app),
                ],
              );
            },
          ),

          const SizedBox(height: OrbitSpacing.xl),

          // Row 2: Title Control (DEC-403: 16-Counted-Word Rule)
          _buildTitleControlCard(titleControl),

          const SizedBox(height: OrbitSpacing.xl),

          // Row 3: Governance & Special Flag Indicators
          _buildGovernanceFlagsCard(app),
        ],
      ),
    );
  }

  Widget _buildCandidateProfileCard(ApplicationCase app) {
    return OrbitCard(
      title: 'Candidate Profile & Candidature Details',
      subtitle: 'Official academic record registered in OUM Graduate Centre registry',
      titleIcon: Icons.badge_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                child: Text(
                  app.candidateName.substring(0, 1),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: OrbitColors.blueHorizon,
                  ),
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.candidateName,
                      style: OrbitTypography.sectionTitle(),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${app.candidateId}${app.candidateEmail != null ? " · ${app.candidateEmail}" : ""}',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                    ),
                  ],
                ),
              ),
              OrbitBadge(
                label: 'Active Candidature',
                variant: OrbitBadgeVariant.success,
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.lg),
          const Divider(height: 1, color: OrbitColors.border),
          const SizedBox(height: OrbitSpacing.md),

          // 4-item detail matrix
          Row(
            children: [
              Expanded(
                child: _buildDetailItem(
                  'FACULTY',
                  app.faculty,
                  Icons.domain_outlined,
                ),
              ),
              Expanded(
                child: _buildDetailItem(
                  'PROGRAMME',
                  app.programme,
                  Icons.school_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.md),
          Row(
            children: [
              Expanded(
                child: _buildDetailItem(
                  'SUBMITTED DATE',
                  app.submittedDate,
                  Icons.calendar_today_outlined,
                ),
              ),
              Expanded(
                child: _buildDetailItem(
                  'TARGET PGC CYCLE',
                  app.targetPgcCycle,
                  Icons.event_available_outlined,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOwnershipCard(ApplicationCase app) {
    final ownership = app.ownership;

    return OrbitCard(
      title: '4-Tier Task Ownership Model',
      subtitle: 'Operational assignment feeding My Tasks, Team Workload and Applications Queue',
      titleIcon: Icons.shield_outlined,
      headerAction: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: OrbitColors.blueHorizon,
          side: const BorderSide(color: OrbitColors.blueHorizon),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          minimumSize: const Size(0, 30),
          shape: RoundedRectangleBorder(
            borderRadius: OrbitSpacing.borderRadiusSm,
          ),
        ),
        icon: const Icon(Icons.swap_horiz_rounded, size: 14),
        label: const Text('Reassign', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
        onPressed: widget.onReassignCase,
      ),
      child: Column(
        children: [
          _buildOwnershipRow('1. TEAM OWNERSHIP', ownership.team, Icons.groups_outlined, OrbitColors.blueHorizon),
          const SizedBox(height: OrbitSpacing.sm),
          _buildOwnershipRow(
            '2. PRIMARY OWNER',
            ownership.primaryOwner,
            Icons.person_pin_outlined,
            ownership.isUnassigned ? OrbitColors.crimson : OrbitColors.tealIlluminate,
          ),
          const SizedBox(height: OrbitSpacing.sm),
          _buildOwnershipRow('3. BACKUP OWNER', ownership.backupOwner, Icons.person_add_alt_outlined, OrbitColors.textSecondary),
          const SizedBox(height: OrbitSpacing.sm),
          _buildOwnershipRow('4. MANAGER OVERSIGHT', ownership.managerOversight, Icons.admin_panel_settings_outlined, OrbitColors.muniraViolet),
        ],
      ),
    );
  }

  Widget _buildOwnershipRow(String tier, String name, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.md, vertical: OrbitSpacing.sm),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: OrbitSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tier,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: OrbitColors.textMuted,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  name,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitleControlCard(TitleControlData titleControl) {
    final wordCount = titleControl.wordCount;
    final isWithinLimit = titleControl.isWithinLimit;
    final hasAmendment = titleControl.hasTitleAmendment;

    return OrbitCard(
      title: 'Research Title Control & 16-Counted-Word Rule',
      subtitle: 'Strict title governance distinguishing Approved Title from Proposed Amendments',
      titleIcon: Icons.title_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Approved Title (Read-Only)
          Container(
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
                    const Icon(Icons.lock_outline_rounded, size: 14, color: OrbitColors.textMuted),
                    const SizedBox(width: 4),
                    const Text(
                      'CURRENT APPROVED TITLE (OFFICIAL & REGISTERED)',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: OrbitColors.textMuted,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const Spacer(),
                    const OrbitBadge(
                      label: 'Official & Active',
                      variant: OrbitBadgeVariant.success,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  titleControl.approvedTitle,
                  style: OrbitTypography.body(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Conditional Proposed Title section (only when amendment requested)
          if (hasAmendment) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'PROPOSED TITLE FOR COMMITTEE APPROVAL',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: OrbitColors.textSecondary,
                    letterSpacing: 0.5,
                  ),
                ),
                OrbitBadge(
                  label: '$wordCount / 16 Words ${isWithinLimit ? "(Compliant)" : "(Exceeds Limit)"}',
                  variant: isWithinLimit ? OrbitBadgeVariant.success : OrbitBadgeVariant.critical,
                  showDot: true,
                ),
              ],
            ),
            const SizedBox(height: OrbitSpacing.xs),
            TextField(
              controller: _titleController,
              maxLines: 2,
              style: OrbitTypography.body(),
              decoration: InputDecoration(
                hintText: 'Enter proposed research title for PGC approval...',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  borderSide: BorderSide(
                    color: isWithinLimit ? OrbitColors.border : OrbitColors.crimson,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  borderSide: BorderSide(
                    color: isWithinLimit ? OrbitColors.blueHorizon : OrbitColors.crimson,
                    width: 1.5,
                  ),
                ),
              ),
              onChanged: widget.onUpdateProposedTitle,
            ),
            const SizedBox(height: OrbitSpacing.xs),
            Row(
              children: [
                const Icon(Icons.sync_rounded, size: 13, color: OrbitColors.tealIlluminate),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Continuous autosave enabled (DEC-403). Proposed title will not overwrite the official approved title until PGC approval.',
                    style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 11),
                  ),
                ),
              ],
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: OrbitSpacing.md,
                vertical: OrbitSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: OrbitSpacing.borderRadiusSm,
                border: Border.all(color: OrbitColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 14, color: OrbitColors.textMuted),
                  const SizedBox(width: OrbitSpacing.xs),
                  Expanded(
                    child: Text(
                      'No title amendment requested for this application. Current approved title remains active and official.',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGovernanceFlagsCard(ApplicationCase app) {
    return OrbitCard(
      title: 'Governance & Special Routing Indicators',
      subtitle: 'Automated policy rule evaluation across cross-faculty submission dockets',
      titleIcon: Icons.rule_folder_outlined,
      child: Column(
        children: [
          _buildFlagTile(
            title: 'Staff Candidate Special Panel Rule',
            status: app.isStaffCandidate
                ? 'Rule Triggered: PD Assessors and Viva Examiners must be external where configured governance applies'
                : 'Not Applicable (Standard Candidate)',
            isAlert: app.isStaffCandidate,
            icon: Icons.badge_outlined,
          ),
          const Divider(height: 1, color: OrbitColors.border),
          _buildFlagTile(
            title: 'Conflict of Interest & Supervisory Routing',
            status: app.hasConflictRouting
                ? 'Governance Conflict: Main Supervisor is Programme Director. Verification routed to Faculty Dean.'
                : 'Standard Routing Cleared (No self-review conflict detected)',
            isAlert: app.hasConflictRouting,
            icon: Icons.alt_route_rounded,
          ),
          const Divider(height: 1, color: OrbitColors.border),
          _buildFlagTile(
            title: 'Resubmission & Version Continuity',
            status: app.isReturnedResubmission
                ? 'Version 02 Resubmission (Original historical case record preserved)'
                : 'Initial Application Submission (v1.0)',
            isAlert: app.isReturnedResubmission,
            icon: Icons.history_edu_outlined,
          ),
        ],
      ),
    );
  }

  Widget _buildFlagTile({
    required String title,
    required String status,
    required bool isAlert,
    required IconData icon,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: OrbitSpacing.sm),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: isAlert ? OrbitColors.sunset : OrbitColors.textMuted,
          ),
          const SizedBox(width: OrbitSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: OrbitTypography.tableCell(isBold: true),
                ),
                Text(
                  status,
                  style: TextStyle(
                    fontSize: 12,
                    color: isAlert ? OrbitColors.warning : OrbitColors.textSecondary,
                    fontWeight: isAlert ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
          OrbitBadge(
            label: isAlert ? 'Active Rule' : 'Standard',
            variant: isAlert ? OrbitBadgeVariant.warning : OrbitBadgeVariant.neutral,
          ),
        ],
      ),
    );
  }

  Widget _buildDetailItem(String label, String value, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 12, color: OrbitColors.textMuted),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: OrbitColors.textMuted,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: OrbitTypography.bodySmall(fontWeight: FontWeight.w600),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
