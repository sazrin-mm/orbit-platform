import 'package:flutter/material.dart';
import '../../../config/institution_config.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../applications/models/application_models.dart';
import '../../applications/view_models/applications_view_model.dart';
import '../../candidate/views/admin_candidate_360_view.dart';
import '../models/supervision_capacity_policy.dart';
import 'widgets/pgr12_1_supervisor_endorsement_modal.dart';
import 'widgets/pgr12_2_supervisor_endorsement_modal.dart';
import 'widgets/supervisee_detail_drawer.dart';

/// Supervisee record in supervisor docket
class SuperviseeRecord {
  const SuperviseeRecord({
    required this.name,
    required this.candidateId,
    required this.programme,
    required this.faculty,
    required this.intake,
    required this.researchTitle,
    required this.currentStage,
    required this.statusLabel,
    required this.statusVariant,
    required this.isMainSupervisor,
    this.supervisors = const [],
    this.pendingActionApplicationId,
    this.pendingApplicationType,
  });

  final String name;
  final String candidateId;
  final String programme;
  final String faculty;
  final String intake;
  final String researchTitle;
  final String currentStage;
  final String statusLabel;
  final OrbitBadgeVariant statusVariant;
  final bool isMainSupervisor;
  final List<AcademicSupervisor> supervisors;
  final String? pendingActionApplicationId;
  final ApplicationType? pendingApplicationType;
}

/// Authoritative Supervisor Workspace for ORBIT V1 (Wave 1).
///
/// Provides a dedicated workspace for Main Supervisors and Co-Supervisors:
/// 1. My Supervisees Docket (Assigned doctoral candidates)
/// 2. Pending My Action (Proposal Defence & Viva Voce readiness endorsements)
/// 3. Supervisory Profile & Workload Capacity Context
/// 4. Supervisee Detail Workspace
class SupervisorWorkspaceView extends StatefulWidget {
  const SupervisorWorkspaceView({
    super.key,
    required this.viewModel,
    this.supervisorName,
    this.onNavigateToRoute,
  });

  final ApplicationsViewModel viewModel;
  final String? supervisorName;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<SupervisorWorkspaceView> createState() => _SupervisorWorkspaceViewState();
}

class _SupervisorWorkspaceViewState extends State<SupervisorWorkspaceView> {
  String _searchQuery = '';
  String _stageFilter = 'All Stages';
  SuperviseeRecord? _selectedSupervisee;

  String get _activeSupervisorName =>
      widget.supervisorName ?? InstitutionConfig.activeProfile.displayName;

  bool get _isCoSupervisor =>
      InstitutionConfig.activeProfile.isCoSupervisor;

  List<SuperviseeRecord> _getSuperviseeDocket() {
    final supName = _activeSupervisorName;
    final isNoraini = supName.toLowerCase().contains('noraini');

    if (isNoraini) {
      // Co-Supervisor docket (Assoc. Prof. Dr. Noraini Ahmad)
      return const [
        SuperviseeRecord(
          name: 'Ahmad Razak Bin Ismail',
          candidateId: 'CGS-2023-8819',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education',
          intake: 'May 2023 (Sem 7)',
          researchTitle:
              'Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms',
          currentStage: 'Proposal Stage',
          statusLabel: 'Co-Supervising · Proposal In Progress',
          statusVariant: OrbitBadgeVariant.secondary,
          isMainSupervisor: false,
          supervisors: [
            AcademicSupervisor(
              name: 'Prof. Dr. Hamzah Ibrahim',
              role: 'Main Supervisor',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'hamzah.ibrahim@oum.edu.my',
              qualification: 'PhD in Educational Leadership',
              expertiseKeywords: ['Educational Leadership'],
              mainSupervisionCount: 3,
              coSupervisionCount: 1,
            ),
            AcademicSupervisor(
              name: 'Assoc. Prof. Dr. Noraini Ahmad',
              role: 'Co-Supervisor',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'noraini.ahmad@oum.edu.my',
              qualification: 'PhD in Curriculum & Instruction',
              expertiseKeywords: ['Curriculum Design'],
              mainSupervisionCount: 2,
              coSupervisionCount: 3,
            ),
          ],
        ),
        SuperviseeRecord(
          name: 'Kavitha a/p Rajan',
          candidateId: 'CGS-2022-9011',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education',
          intake: 'Jan 2022 (Sem 10)',
          researchTitle: 'Mobile Learning and Inquiry Pedagogies in STEM Distance Education',
          currentStage: 'Research & Data Analysis',
          statusLabel: 'Co-Supervising · Active Research',
          statusVariant: OrbitBadgeVariant.secondary,
          isMainSupervisor: false,
          supervisors: [
            AcademicSupervisor(
              name: 'Prof. Dr. Ahmad Zakaria',
              role: 'Main Supervisor',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'ahmad.zakaria@oum.edu.my',
              qualification: 'PhD in Education',
              expertiseKeywords: ['STEM Pedagogy'],
              mainSupervisionCount: 3,
              coSupervisionCount: 1,
            ),
          ],
        ),
      ];
    }

    // Default: Main Supervisor docket (Prof. Dr. Hamzah Ibrahim)
    return const [
      SuperviseeRecord(
        name: 'Ahmad Razak Bin Ismail',
        candidateId: 'CGS-2023-8819',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education',
        intake: 'May 2023 (Sem 7)',
        researchTitle:
            'Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms',
        currentStage: 'Proposal Defence Endorsement',
        statusLabel: 'Pending Proposal Endorsement (PGR12-1)',
        statusVariant: OrbitBadgeVariant.warning,
        isMainSupervisor: true,
        pendingActionApplicationId: 'APP-2026-0103',
        pendingApplicationType: ApplicationType.pgr12_1ProposalDefence,
        supervisors: [
          AcademicSupervisor(
            name: 'Prof. Dr. Hamzah Ibrahim',
            role: 'Main Supervisor',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            email: 'hamzah.ibrahim@oum.edu.my',
            qualification: 'PhD in Educational Leadership',
            expertiseKeywords: ['Educational Leadership'],
            mainSupervisionCount: 3,
            coSupervisionCount: 1,
          ),
          AcademicSupervisor(
            name: 'Assoc. Prof. Dr. Noraini Ahmad',
            role: 'Co-Supervisor',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            email: 'noraini.ahmad@oum.edu.my',
            qualification: 'PhD in Curriculum & Instruction',
            expertiseKeywords: ['Curriculum Design'],
            mainSupervisionCount: 2,
            coSupervisionCount: 3,
          ),
        ],
      ),
      SuperviseeRecord(
        name: 'Chong Mei Ling',
        candidateId: 'CAND-8821',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education',
        intake: 'Sep 2023 (Sem 6)',
        researchTitle: 'Hybrid Learning Pedagogical Models in Malaysian Higher Education',
        currentStage: 'Proposal Stage',
        statusLabel: 'Proposal Drafting',
        statusVariant: OrbitBadgeVariant.info,
        isMainSupervisor: true,
        supervisors: [
          AcademicSupervisor(
            name: 'Prof. Dr. Hamzah Ibrahim',
            role: 'Main Supervisor',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            email: 'hamzah.ibrahim@oum.edu.my',
            qualification: 'PhD in Educational Leadership',
            expertiseKeywords: ['Educational Leadership'],
            mainSupervisionCount: 3,
            coSupervisionCount: 1,
          ),
        ],
      ),
      SuperviseeRecord(
        name: 'Siti Hajar binti Osman',
        candidateId: 'CGS-2022-7712',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education',
        intake: 'May 2022 (Sem 9)',
        researchTitle: 'Digital Transformation in Distance Learning Management Systems',
        currentStage: 'Viva Voce Readiness',
        statusLabel: 'Pending Viva Endorsement (PGR12-2)',
        statusVariant: OrbitBadgeVariant.violet,
        isMainSupervisor: true,
        pendingActionApplicationId: 'APP-2026-0104',
        pendingApplicationType: ApplicationType.pgr12_2VivaVoce,
        supervisors: [
          AcademicSupervisor(
            name: 'Prof. Dr. Hamzah Ibrahim',
            role: 'Main Supervisor',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            email: 'hamzah.ibrahim@oum.edu.my',
            qualification: 'PhD in Educational Leadership',
            expertiseKeywords: ['Educational Leadership'],
            mainSupervisionCount: 3,
            coSupervisionCount: 1,
          ),
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.viewModel,
      builder: (context, _) {
        final supervisees = _getSuperviseeDocket();
        final pendingActions = widget.viewModel.getPendingSupervisorActions(_activeSupervisorName);

        final filteredSupervisees = supervisees.where((s) {
          if (_stageFilter != 'All Stages' && s.currentStage != _stageFilter) {
            return false;
          }
          if (_searchQuery.isNotEmpty) {
            final q = _searchQuery.toLowerCase();
            return s.name.toLowerCase().contains(q) ||
                s.candidateId.toLowerCase().contains(q) ||
                s.programme.toLowerCase().contains(q) ||
                s.researchTitle.toLowerCase().contains(q);
          }
          return true;
        }).toList();

        return Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Header & Supervisory Profile
                  _buildSupervisorProfileHeader(supervisees),

                  const SizedBox(height: OrbitSpacing.lg),

                  // 2. Pending My Action Section
                  _buildPendingActionsSection(pendingActions),

                  const SizedBox(height: OrbitSpacing.lg),

                  // 3. My Supervisees Docket
                  _buildSuperviseesDocketCard(filteredSupervisees),
                ],
              ),
            ),

            // Supervisee Detail Drawer
            if (_selectedSupervisee != null)
              Positioned(
                top: 0,
                right: 0,
                bottom: 0,
                child: SuperviseeDetailDrawer(
                  viewModel: widget.viewModel,
                  candidateName: _selectedSupervisee!.name,
                  candidateId: _selectedSupervisee!.candidateId,
                  programme: _selectedSupervisee!.programme,
                  faculty: _selectedSupervisee!.faculty,
                  intake: _selectedSupervisee!.intake,
                  researchTitle: _selectedSupervisee!.researchTitle,
                  currentStage: _selectedSupervisee!.currentStage,
                  supervisors: _selectedSupervisee!.supervisors,
                  supervisorName: _activeSupervisorName,
                  onClose: () => setState(() => _selectedSupervisee = null),
                ),
              ),
          ],
        );
      },
    );
  }

  /// 1. Supervisor Profile Header Card
  Widget _buildSupervisorProfileHeader(List<SuperviseeRecord> supervisees) {
    final mainCount = supervisees.where((s) => s.isMainSupervisor).length;
    final coCount = supervisees.where((s) => !s.isMainSupervisor).length;
    final totalLoad = mainCount + coCount;

    final capacityReport = SupervisionCapacityPolicy.evaluate(
      rankOrName: _activeSupervisorName,
      activeCount: totalLoad,
    );

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: OrbitColors.primaryGradient,
                  borderRadius: OrbitSpacing.borderRadiusMd,
                ),
                alignment: Alignment.center,
                child: Text(
                  _activeSupervisorName.split(' ').map((w) => w.isNotEmpty ? w[0] : '').take(2).join(),
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          _activeSupervisorName,
                          style: OrbitTypography.pageTitle(color: OrbitColors.textPrimary)
                              .copyWith(fontSize: 20),
                        ),
                        const SizedBox(width: 8),
                        OrbitBadge(
                          label: _isCoSupervisor ? 'Co-Supervisor' : 'Main Supervisor',
                          variant: _isCoSupervisor ? OrbitBadgeVariant.secondary : OrbitBadgeVariant.primary,
                        ),
                        const SizedBox(width: 8),
                        OrbitBadge(
                          label: capacityReport.status.label,
                          variant: capacityReport.status.badgeVariant,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${capacityReport.rank?.englishTitle ?? "Faculty Academic"} · Faculty of Education · Postgraduate Research Supervision',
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

          // Supervisory Load Capacity Metrics
          Wrap(
            spacing: 24,
            runSpacing: 12,
            children: [
              _buildLoadMetric(
                label: 'Active Supervisees',
                value: '$totalLoad Candidates',
                icon: Icons.groups_outlined,
              ),
              _buildLoadMetric(
                label: 'Main Supervision',
                value: '$mainCount Doctoral',
                icon: Icons.person_outline,
              ),
              _buildLoadMetric(
                label: 'Co-Supervision',
                value: '$coCount Doctoral',
                icon: Icons.people_outline,
              ),
              _buildLoadMetric(
                label: 'Supervision Load',
                value: capacityReport.maxCapacity != null
                    ? '$totalLoad / ${capacityReport.maxCapacity} Active'
                    : '$totalLoad Active',
                icon: Icons.speed_outlined,
                color: capacityReport.status == CapacityStatus.available
                    ? OrbitColors.success
                    : (capacityReport.status == CapacityStatus.atCapacity
                        ? OrbitColors.warning
                        : (capacityReport.status == CapacityStatus.exceedsCapacity
                            ? OrbitColors.critical
                            : OrbitColors.blueHorizon)),
              ),
              _buildLoadMetric(
                label: 'Available Capacity',
                value: capacityReport.availableCapacity != null
                    ? '${capacityReport.availableCapacity} Places'
                    : 'Verification Required',
                icon: Icons.event_seat_outlined,
                color: capacityReport.availableCapacity != null && capacityReport.availableCapacity! > 0
                    ? OrbitColors.success
                    : OrbitColors.warning,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLoadMetric({
    required String label,
    required String value,
    required IconData icon,
    Color? color,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: color ?? OrbitColors.blueHorizon),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted, fontWeight: FontWeight.w600)),
            Text(value, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: color ?? OrbitColors.textPrimary)),
          ],
        ),
      ],
    );
  }

  /// 2. Pending My Action Section
  Widget _buildPendingActionsSection(List<ApplicationCase> pendingActions) {
    if (pendingActions.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(OrbitSpacing.md),
        decoration: BoxDecoration(
          color: OrbitColors.surface,
          borderRadius: OrbitSpacing.borderRadiusMd,
          border: Border.all(color: OrbitColors.border),
        ),
        child: Row(
          children: const [
            Icon(Icons.check_circle_outline_rounded, color: OrbitColors.success, size: 20),
            SizedBox(width: 10),
            Text(
              'No pending readiness endorsements requiring supervisor action at this time.',
              style: TextStyle(fontSize: 12.5, color: OrbitColors.textSecondary, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      );
    }

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.pending_actions_rounded, color: OrbitColors.warning, size: 20),
              const SizedBox(width: 8),
              Text('PENDING MY ACADEMIC ACTION', style: OrbitTypography.sectionTitle(color: OrbitColors.warning)),
              const Spacer(),
              OrbitBadge(label: '${pendingActions.length} Pending Endorsements', variant: OrbitBadgeVariant.warning),
            ],
          ),
          const SizedBox(height: OrbitSpacing.md),
          ...pendingActions.map((app) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(OrbitSpacing.md),
                decoration: BoxDecoration(
                  color: OrbitColors.warning.withValues(alpha: 0.06),
                  borderRadius: OrbitSpacing.borderRadiusMd,
                  border: Border.all(color: OrbitColors.warning.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: OrbitColors.warning.withValues(alpha: 0.15),
                        borderRadius: OrbitSpacing.borderRadiusSm,
                      ),
                      child: Icon(app.applicationType.icon, size: 20, color: OrbitColors.warning),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                '${app.applicationType.formCode} — ${app.applicationType.label}',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                              const SizedBox(width: 8),
                              OrbitBadge(label: app.candidateName, variant: OrbitBadgeVariant.primary),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            app.titleControl.activeTitle,
                            style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: () {
                        if (app.applicationType == ApplicationType.pgr12_1ProposalDefence) {
                          Pgr121SupervisorEndorsementModal.show(
                            context,
                            viewModel: widget.viewModel,
                            applicationCase: app,
                            supervisorName: _activeSupervisorName,
                          );
                        } else if (app.applicationType == ApplicationType.pgr12_2VivaVoce) {
                          Pgr122SupervisorEndorsementModal.show(
                            context,
                            viewModel: widget.viewModel,
                            applicationCase: app,
                            supervisorName: _activeSupervisorName,
                          );
                        }
                      },
                      icon: const Icon(Icons.rate_review_outlined, size: 16),
                      label: const Text('Review & Endorse'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OrbitColors.blueHorizon,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  /// 3. My Supervisees Docket Table Card
  Widget _buildSuperviseesDocketCard(List<SuperviseeRecord> supervisees) {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('MY SUPERVISEES DOCKET', style: OrbitTypography.sectionTitle()),
              Row(
                children: [
                  // Search Box
                  SizedBox(
                    width: 240,
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: 'Search supervisees...',
                        prefixIcon: Icon(Icons.search, size: 18),
                        border: OutlineInputBorder(),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                      onChanged: (v) => setState(() => _searchQuery = v),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Stage Filter
                  DropdownButton<String>(
                    value: _stageFilter,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: 'All Stages', child: Text('All Stages', style: TextStyle(fontSize: 12))),
                      DropdownMenuItem(value: 'Proposal Stage', child: Text('Proposal Stage', style: TextStyle(fontSize: 12))),
                      DropdownMenuItem(value: 'Proposal Defence Endorsement', child: Text('Proposal Defence', style: TextStyle(fontSize: 12))),
                      DropdownMenuItem(value: 'Viva Voce Readiness', child: Text('Viva Voce', style: TextStyle(fontSize: 12))),
                    ],
                    onChanged: (v) => setState(() => _stageFilter = v ?? _stageFilter),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.md),
          if (supervisees.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              alignment: Alignment.center,
              child: const Text('No supervisees match the search criteria.', style: TextStyle(color: OrbitColors.textMuted)),
            )
          else
            Table(
              columnWidths: const {
                0: FlexColumnWidth(2.2),
                1: FlexColumnWidth(1.2),
                2: FlexColumnWidth(1.8),
                3: FlexColumnWidth(2.8),
                4: FlexColumnWidth(1.8),
                5: FixedColumnWidth(170),
              },
              children: [
                TableRow(
                  decoration: const BoxDecoration(
                    color: OrbitColors.surfaceSubdued,
                    border: Border(bottom: BorderSide(color: OrbitColors.border)),
                  ),
                  children: [
                    _buildTableHeaderCell('Candidate'),
                    _buildTableHeaderCell('Student ID'),
                    _buildTableHeaderCell('Programme'),
                    _buildTableHeaderCell('Research Title'),
                    _buildTableHeaderCell('Current Stage / Status'),
                    _buildTableHeaderCell('Action'),
                  ],
                ),
                ...supervisees.map((s) => TableRow(
                      decoration: const BoxDecoration(
                        border: Border(bottom: BorderSide(color: OrbitColors.borderSubtle)),
                      ),
                      children: [
                        // Candidate Name
                        Padding(
                          padding: const EdgeInsets.all(OrbitSpacing.sm + 2),
                          child: InkWell(
                            onTap: () {
                              AdminCandidate360Modal.show(
                                context,
                                candidateId: s.candidateId,
                                candidateName: s.name,
                                programme: s.programme,
                                faculty: s.faculty,
                                intake: s.intake,
                                currentStage: s.currentStage,
                                researchTitle: s.researchTitle,
                                viewModel: widget.viewModel,
                              );
                            },
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: s.isMainSupervisor ? OrbitColors.blueHorizon : OrbitColors.muniraViolet,
                                  child: Text(
                                    s.name.split(' ').map((w) => w.isNotEmpty ? w[0] : '').take(2).join(),
                                    style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w700),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.name,
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: OrbitColors.blueHorizon),
                                      ),
                                      const Text('[View 360]', style: TextStyle(fontSize: 10, color: OrbitColors.textMuted)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Student ID
                        Padding(
                          padding: const EdgeInsets.all(OrbitSpacing.sm + 2),
                          child: Text(s.candidateId, style: const TextStyle(fontSize: 12, color: OrbitColors.textMuted)),
                        ),
                        // Programme
                        Padding(
                          padding: const EdgeInsets.all(OrbitSpacing.sm + 2),
                          child: Text(s.programme, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500)),
                        ),
                        // Title
                        Padding(
                          padding: const EdgeInsets.all(OrbitSpacing.sm + 2),
                          child: Text(
                            s.researchTitle,
                            style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Stage
                        Padding(
                          padding: const EdgeInsets.all(OrbitSpacing.sm + 2),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              OrbitBadge(label: s.statusLabel, variant: s.statusVariant),
                              const SizedBox(height: 2),
                              Text(s.currentStage, style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted)),
                            ],
                          ),
                        ),
                        // Action
                        Padding(
                          padding: const EdgeInsets.all(OrbitSpacing.sm + 2),
                          child: Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              TextButton(
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: () {
                                  AdminCandidate360Modal.show(
                                    context,
                                    candidateId: s.candidateId,
                                    candidateName: s.name,
                                    programme: s.programme,
                                    faculty: s.faculty,
                                    intake: s.intake,
                                    currentStage: s.currentStage,
                                    researchTitle: s.researchTitle,
                                    viewModel: widget.viewModel,
                                  );
                                },
                                child: const Text('360 View', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: () => setState(() => _selectedSupervisee = s),
                                child: const Text('Drawer', style: TextStyle(fontSize: 11.5, color: OrbitColors.textMuted)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildTableHeaderCell(String text) {
    return Padding(
      padding: const EdgeInsets.all(OrbitSpacing.sm + 2),
      child: Text(
        text,
        style: OrbitTypography.tableHeader(),
      ),
    );
  }
}
