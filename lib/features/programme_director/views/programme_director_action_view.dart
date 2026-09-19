import 'package:flutter/material.dart';
import '../../../config/institution_config.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../applications/models/application_models.dart';
import '../../applications/view_models/applications_view_model.dart';
import 'widgets/pd_review_modal.dart';

/// Authoritative Programme Director Action Centre for ORBIT V1 (Wave 1).
///
/// Route: `programme_director`
///
/// Features:
/// - Strictly programme-filtered queue (PD only sees applications in their assigned programmes)
/// - Application-aware academic review for PGR01, PGR02, PGR12-1, PGR12-2
/// - Direct decision actioning: Endorse, Return for Clarification, Not Approve
/// - Liquid Frame responsive layout adhering to ORBIT Design System
class ProgrammeDirectorActionView extends StatefulWidget {
  const ProgrammeDirectorActionView({
    super.key,
    required this.viewModel,
    this.programmeDirectorName,
    this.assignedProgrammes,
    this.faculty = 'Faculty of Education',
    this.onNavigateToRoute,
  });

  final ApplicationsViewModel viewModel;
  final String? programmeDirectorName;
  final List<String>? assignedProgrammes;
  final String faculty;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<ProgrammeDirectorActionView> createState() =>
      _ProgrammeDirectorActionViewState();
}

class _ProgrammeDirectorActionViewState
    extends State<ProgrammeDirectorActionView> {
  String _activeTab = 'pending';
  String _searchQuery = '';
  String _typeFilter = 'All Types';

  String get _pdName =>
      widget.programmeDirectorName ?? InstitutionConfig.activeProfile.displayName;

  List<String> get _pdProgrammes {
    if (widget.assignedProgrammes != null && widget.assignedProgrammes!.isNotEmpty) {
      return widget.assignedProgrammes!;
    }
    if (InstitutionConfig.activeProfile.assignedProgrammes.isNotEmpty) {
      return InstitutionConfig.activeProfile.assignedProgrammes;
    }
    return const [
      'Doctor of Philosophy (Education)',
      'PhD in Education',
      'Doctor of Education (EdD)',
    ];
  }

  void _openReviewModal(ApplicationCase app) {
    PdReviewModal.show(
      context,
      viewModel: widget.viewModel,
      applicationCase: app,
      programmeDirectorName: _pdName,
      programmeDirectorProgramme: app.programme,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.viewModel,
      builder: (context, _) {
        final allProgrammeApps =
            widget.viewModel.getApplicationsForProgrammeDirector(_pdProgrammes);
        final pendingActionApps =
            widget.viewModel.getPendingPdActions(_pdProgrammes);

        // Filter based on active tab and search
        final displayedApps = allProgrammeApps.where((app) {
          // 1. Tab filter
          if (_activeTab == 'pending') {
            final isPending = app.stage == ApplicationStage.facultyReview ||
                app.waitingWith == WaitingWithParty.programmeDirector;
            if (!isPending) return false;
          } else if (_activeTab == 'pgr01') {
            if (app.applicationType != ApplicationType.pgr01Nomination) return false;
          } else if (_activeTab == 'pgr02') {
            if (app.applicationType != ApplicationType.pgr02Change) return false;
          } else if (_activeTab == 'pgr12_1') {
            if (app.applicationType != ApplicationType.pgr12_1ProposalDefence) return false;
          } else if (_activeTab == 'pgr12_2') {
            if (app.applicationType != ApplicationType.pgr12_2VivaVoce) return false;
          }

          // 2. Type filter dropdown
          if (_typeFilter != 'All Types') {
            if (app.applicationType.formCode != _typeFilter &&
                app.applicationType.label != _typeFilter) {
              return false;
            }
          }

          // 3. Search query
          if (_searchQuery.trim().isNotEmpty) {
            final query = _searchQuery.toLowerCase().trim();
            final matchesCandidate = app.candidateName.toLowerCase().contains(query);
            final matchesId = app.candidateId.toLowerCase().contains(query);
            final matchesCaseRef = app.orbitCaseRef.toLowerCase().contains(query);
            final matchesTitle = app.titleControl.activeTitle.toLowerCase().contains(query);
            if (!matchesCandidate && !matchesId && !matchesCaseRef && !matchesTitle) {
              return false;
            }
          }

          return true;
        }).toList();

        final endorsedCount = allProgrammeApps
            .where((a) =>
                a.stage == ApplicationStage.oumgcVerification ||
                a.stage == ApplicationStage.readyForPgc ||
                a.stage == ApplicationStage.submittedToPgc ||
                a.stage == ApplicationStage.approved)
            .length;

        final returnedCount = allProgrammeApps
            .where((a) =>
                a.stage == ApplicationStage.returnedForAction ||
                a.stage == ApplicationStage.blockedAdditionalInfo)
            .length;

        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 960;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Programme Director Authority Header
                  _buildPdAuthorityHeader(
                    pendingCount: pendingActionApps.length,
                    endorsedCount: endorsedCount,
                    returnedCount: returnedCount,
                    totalProgrammeCount: allProgrammeApps.length,
                  ),

                  const SizedBox(height: OrbitSpacing.lg),

                  // 2. Action Queue Filter Tabs & Search Bar
                  _buildQueueControls(pendingActionApps.length),

                  const SizedBox(height: OrbitSpacing.md),

                  // 3. Main Applications Queue
                  if (displayedApps.isEmpty)
                    _buildEmptyQueueState()
                  else
                    ...displayedApps.map((app) => _buildApplicationActionCard(app, isWide)),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// 1. Programme Director Authority Header Card
  Widget _buildPdAuthorityHeader({
    required int pendingCount,
    required int endorsedCount,
    required int returnedCount,
    required int totalProgrammeCount,
  }) {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: OrbitColors.primaryGradient,
                  borderRadius: OrbitSpacing.borderRadiusMd,
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.school_outlined, color: Colors.white, size: 26),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _pdName,
                            style: OrbitTypography.pageTitle(color: OrbitColors.textPrimary)
                                .copyWith(fontSize: 20),
                          ),
                        ),
                        const OrbitBadge(
                          label: 'Programme Director Action Centre',
                          variant: OrbitBadgeVariant.primary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${widget.faculty} · Assigned Authority: ${_pdProgrammes.join(" · ")}',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: OrbitSpacing.md),
            child: Divider(color: OrbitColors.border),
          ),

          // Operational Metric Cards
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              _buildMetricTile(
                label: 'Pending My Decision',
                value: '$pendingCount',
                icon: Icons.pending_actions_rounded,
                color: pendingCount > 0 ? OrbitColors.critical : OrbitColors.textPrimary,
                badgeVariant: pendingCount > 0 ? OrbitBadgeVariant.critical : OrbitBadgeVariant.neutral,
                badgeText: pendingCount > 0 ? 'Action Required' : 'Cleared',
              ),
              _buildMetricTile(
                label: 'Endorsed & Staged',
                value: '$endorsedCount',
                icon: Icons.verified_outlined,
                color: OrbitColors.blueHorizon,
                badgeVariant: OrbitBadgeVariant.info,
                badgeText: 'In OUMGC / PGC',
              ),
              _buildMetricTile(
                label: 'Returned / Clarification',
                value: '$returnedCount',
                icon: Icons.undo_rounded,
                color: OrbitColors.warning,
                badgeVariant: OrbitBadgeVariant.warning,
                badgeText: 'Awaiting Amendment',
              ),
              _buildMetricTile(
                label: 'Total Programme Cases',
                value: '$totalProgrammeCount',
                icon: Icons.folder_shared_outlined,
                color: OrbitColors.textSecondary,
                badgeVariant: OrbitBadgeVariant.neutral,
                badgeText: 'Doctoral Scope',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required OrbitBadgeVariant badgeVariant,
    required String badgeText,
  }) {
    return Container(
      constraints: const BoxConstraints(minWidth: 190),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: OrbitColors.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              const SizedBox(width: 8),
              OrbitBadge(label: badgeText, variant: badgeVariant),
            ],
          ),
        ],
      ),
    );
  }

  /// 2. Queue Filter Tabs & Search Controls
  Widget _buildQueueControls(int pendingCount) {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildTabButton('pending', 'Pending Decision ($pendingCount)'),
                      _buildTabButton('all', 'All Programme Cases'),
                      _buildTabButton('pgr01', 'PGR01 Nomination'),
                      _buildTabButton('pgr02', 'PGR02 Change'),
                      _buildTabButton('pgr12_1', 'PGR12-1 Proposal'),
                      _buildTabButton('pgr12_2', 'PGR12-2 Viva'),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.md),
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search candidate name, student ID, case ref, or research title...',
                    prefixIcon: Icon(Icons.search, size: 18, color: OrbitColors.textMuted),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              DropdownButton<String>(
                value: _typeFilter,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: 'All Types', child: Text('All Application Types')),
                  DropdownMenuItem(value: 'PGR01', child: Text('PGR01 · Supervisor Nomination')),
                  DropdownMenuItem(value: 'PGR02', child: Text('PGR02 · Supervisor Change')),
                  DropdownMenuItem(value: 'PGR12-1', child: Text('PGR12-1 · Proposal Defence')),
                  DropdownMenuItem(value: 'PGR12-2', child: Text('PGR12-2 · Viva Voce')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _typeFilter = val);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(String tabKey, String label) {
    final isActive = _activeTab == tabKey;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isActive,
        onSelected: (selected) {
          if (selected) setState(() => _activeTab = tabKey);
        },
        selectedColor: OrbitColors.blueHorizon.withValues(alpha: 0.15),
        labelStyle: TextStyle(
          color: isActive ? OrbitColors.blueHorizon : OrbitColors.textSecondary,
          fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
          fontSize: 12.5,
        ),
      ),
    );
  }

  /// 3. Individual Application Action Card
  Widget _buildApplicationActionCard(ApplicationCase app, bool isWide) {
    final isActionRequired = app.stage == ApplicationStage.facultyReview ||
        app.waitingWith == WaitingWithParty.programmeDirector;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: OrbitCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Code, Form Type, Stage Badge, Waiting
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                    borderRadius: OrbitSpacing.borderRadiusSm,
                  ),
                  child: Icon(app.applicationType.icon, size: 18, color: OrbitColors.blueHorizon),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '${app.applicationType.formCode} — ${app.applicationType.label}',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '· ${app.orbitCaseRef}',
                            style: const TextStyle(fontSize: 12, color: OrbitColors.textMuted, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      Text(
                        '${app.candidateName} (${app.candidateId}) · ${app.programme}',
                        style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                OrbitBadge(label: app.stage.label, variant: app.stage.badgeVariant),
              ],
            ),

            const SizedBox(height: OrbitSpacing.sm),

            // Research / Thesis Title Box
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.sm),
              decoration: BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: OrbitSpacing.borderRadiusSm,
              ),
              child: Row(
                children: [
                  const Icon(Icons.menu_book_outlined, size: 16, color: OrbitColors.blueHorizon),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      app.titleControl.activeTitle,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: OrbitSpacing.sm),

            // Metadata Row & Action Button
            Row(
              children: [
                if (app.supervisors.isNotEmpty)
                  Expanded(
                    child: Text(
                      'Supervisor: ${app.supervisors.first.name} (${app.supervisors.first.role})',
                      style: const TextStyle(fontSize: 11.5, color: OrbitColors.textMuted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  )
                else
                  const Expanded(
                    child: Text('Candidate Direct Nomination', style: TextStyle(fontSize: 11.5, color: OrbitColors.textMuted)),
                  ),
                const SizedBox(width: 8),
                Text('Submitted: ${app.submittedDate}', style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: () => _openReviewModal(app),
                  icon: Icon(
                    isActionRequired ? Icons.rate_review_outlined : Icons.visibility_outlined,
                    size: 16,
                  ),
                  label: Text(isActionRequired ? 'Academic Review & Action' : 'View Dossier'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isActionRequired ? OrbitColors.blueHorizon : OrbitColors.surfaceSubdued,
                    foregroundColor: isActionRequired ? Colors.white : OrbitColors.textPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyQueueState() {
    return Container(
      padding: const EdgeInsets.all(36),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusLg,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        children: const [
          Icon(Icons.check_circle_outline, color: OrbitColors.success, size: 48),
          SizedBox(height: 12),
          Text(
            'Programme Director Queue Cleared',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 6),
          Text(
            'No pending applications requiring Programme Director review in your assigned doctoral programmes.',
            style: TextStyle(fontSize: 12.5, color: OrbitColors.textMuted),
          ),
        ],
      ),
    );
  }
}
