import 'package:flutter/material.dart';
import '../../../../config/institution_config.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/application_models.dart';
import '../../view_models/applications_view_model.dart';
import 'admin_formatting_checklist_dialog.dart';

/// Tab 6 of Application Case Workspace: OUMGC Administrative Verification Checklist & Formal Governance Actions.
class CaseVerificationTab extends StatefulWidget {
  const CaseVerificationTab({
    super.key,
    required this.application,
    this.viewModel,
    required this.onToggleChecklistItem,
    required this.onUpdateVerificationNotes,
    required this.onVerifyAndMarkReady,
    required this.onReturnForAction,
    required this.onMarkBlocked,
    required this.onSendFollowUp,
  });

  final ApplicationCase application;
  final ApplicationsViewModel? viewModel;
  final Function(String itemId, bool isCompleted) onToggleChecklistItem;
  final ValueChanged<String> onUpdateVerificationNotes;
  final ValueChanged<String> onVerifyAndMarkReady;
  final Function(String reason, String responsibleParty) onReturnForAction;
  final Function(String blockerReason, String responsibleParty) onMarkBlocked;
  final Function(String recipient, String message) onSendFollowUp;

  @override
  State<CaseVerificationTab> createState() => _CaseVerificationTabState();
}

class _CaseVerificationTabState extends State<CaseVerificationTab> {
  late TextEditingController _notesController;
  final Set<String> _expandedItemIds = {};

  List<String> _getRequirementsCovered(ApplicationCase app, String itemId) {
    final prog = app.programme.isNotEmpty ? app.programme : 'Postgraduate Degree';
    final isViva = app.applicationType == ApplicationType.pgr12_2VivaVoce;

    if (isViva) {
      switch (itemId) {
        case 'pgr12_2_candidature':
          return [
            'Requirement 1: Complete PGR12-2 application data, active candidature standing, and coursework completion confirmed.',
          ];
        case 'pgr12_2_sup_verif':
          return [
            'Requirement 2: Supervisory committee formal endorsement of thesis readiness for viva voce examination.',
          ];
        case 'pgr12_2_thesis_ver':
          return [
            'Requirement 3: Candidate actual word count meets doctoral threshold for $prog (Body of Thesis, Chapters 1 to 5).',
            'Requirement 4: Authentic full thesis PDF manuscript attachment deposited and validated.',
          ];
        case 'pgr12_2_ext_examiner':
          return [
            'Requirement 5: Minimum two qualified external examiner nominees appointed for $prog.',
          ];
        case 'pgr12_2_examiner_cv':
          return [
            'Requirement 6: Examiner academic credentials verified (terminal doctorate, relevant domain publications, recent structured CV attached).',
          ];
        case 'pgr12_2_faculty_rev':
          return [
            'Requirement 7: Programme Director approval and endorsement docket completed.',
            'Requirement 8: Faculty/programme recommendation and committee evaluation sign-off recorded.',
          ];
        case 'pgr12_2_coi':
          return [
            'Requirement 9: Conflict-of-interest (COI) clearance completed and compliance with institutional examiner independence verified.',
          ];
        case 'pgr12_2_admin_routing':
          return [
            'Requirement 10: OUMGC administrative verification checkpoints and final operational routing sign-off for Viva Voce staging completed.',
          ];
        default:
          return const [];
      }
    }

    // Default: PGR12-1 Proposal Defence
    switch (itemId) {
      case 'pgr12_1_candidature':
        return [
          'Requirement 1: Complete PGR12-1 application data, valid candidature standing, and confirmed research methodology enrolment.',
        ];
      case 'pgr12_1_sup_verif':
        return [
          'Requirement 2: Supervisor 13-item formatting & readiness checklist completed with formal supervisor endorsement.',
        ];
      case 'pgr12_1_proposal_ver':
        return [
          'Requirement 3: Candidate actual word count meets doctoral threshold for $prog (Body of Proposal, Chapters 1 to 3).',
          'Requirement 4: Authentic PDF proposal manuscript attachment deposited with candidate & programme identity validation.',
        ];
      case 'pgr12_1_ext_assessor':
        return [
          'Requirement 5: Minimum two qualified external assessor nominees appointed for $prog.',
        ];
      case 'pgr12_1_assessor_cv':
        return [
          'Requirement 6: Assessor qualifications verified (terminal doctoral degree, domain expertise) and structured academic CV evidence attached.',
        ];
      case 'pgr12_1_faculty_rev':
        return [
          'Requirement 7: Programme Director approval and endorsement docket completed.',
          'Requirement 8: Faculty/programme recommendation and committee evaluation sign-off recorded.',
        ];
      case 'pgr12_1_coi':
        return [
          'Requirement 9: Conflict-of-interest (COI) clearance completed and compliance with institutional assessor independence criteria verified.',
        ];
      case 'pgr12_1_admin_routing':
        return [
          'Requirement 10: OUMGC administrative verification checkpoints and final operational routing sign-off for PGC staging completed.',
        ];
      default:
        return const [];
    }
  }

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController(
      text: widget.application.verification.verificationNotes ?? '',
    );
    // Expand all requirement checklists by default so audit traceability is immediately readable
    _expandedItemIds.addAll(widget.application.verification.items.map((i) => i.id));
  }

  @override
  void didUpdateWidget(covariant CaseVerificationTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.application.verification.verificationNotes !=
        widget.application.verification.verificationNotes) {
      _notesController.text =
          widget.application.verification.verificationNotes ?? '';
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.application;
    if (app.isHistorical || app.id == 'APP-2026-SAZRIN-PGR01' || app.id.contains('PGR01')) {
      return Container(
        padding: const EdgeInsets.all(OrbitSpacing.xl),
        child: Container(
          padding: const EdgeInsets.all(OrbitSpacing.lg),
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
                  const Icon(Icons.history_rounded, color: OrbitColors.textSecondary, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Historical Application Record — Administrative Verification Closed',
                      style: OrbitTypography.body(color: OrbitColors.textPrimary).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'This application (${app.id}) was formally completed and approved on ${app.completedDate ?? "18 January 2026"}. All administrative checkpoints and verification procedures are archived as part of the official candidate audit trail.',
                style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    final ver = app.verification;
    final completedCount = ver.completedCount;
    final totalCount = ver.totalCount;
    final isFullyVerified = ver.isFullyVerified;

    final activeProfile = InstitutionConfig.activeProfile;
    final primaryOwner = app.ownership.primaryOwner;
    final isAssignedOfficer = activeProfile.displayName == primaryOwner ||
        primaryOwner.contains(activeProfile.displayName) ||
        (activeProfile.id == 'officer_c' && primaryOwner.contains('Officer C')) ||
        (activeProfile.id == 'officer_b' && primaryOwner.contains('Officer B')) ||
        (activeProfile.id == 'officer_a' && primaryOwner.contains('Officer A')) ||
        (activeProfile.id == 'officer_d' && primaryOwner.contains('Officer D'));

    final canProcess = !app.isHistorical && (activeProfile.isManager || isAssignedOfficer);
    final pgr12Validation = widget.viewModel != null && app.applicationType == ApplicationType.pgr12_1ProposalDefence
        ? widget.viewModel!.validatePgr12StagingPrerequisites(app)
        : null;
    final isStagingAllowed = canProcess &&
        ver.isMandatoryComplete &&
        (pgr12Validation == null || pgr12Validation.isValid);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Team Visibility Notice if active user is not assigned to process or historical
          if (!canProcess)
            Container(
              margin: const EdgeInsets.only(bottom: OrbitSpacing.lg),
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: OrbitSpacing.borderRadiusSm,
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: OrbitColors.textMuted, size: 20),
                  const SizedBox(width: OrbitSpacing.md),
                  Expanded(
                    child: Text(
                      app.isHistorical
                          ? 'This is a completed historical application preserved in read-only mode for audit history. Mutations are locked.'
                          : 'Team visibility only: This case is assigned to ${app.ownership.primaryOwner}. Explicit assignment is required to process this case.',
                      style: const TextStyle(
                        color: OrbitColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Application-Specific Verification Checklist Card
          OrbitCard(
            title: 'OUMGC Administrative & Governance Verification Checklist (${app.formCode})',
            subtitle: 'Application-specific verification checkpoints prior to formal Postgraduate Committee (PGC) staging',
            titleIcon: Icons.checklist_rtl_rounded,
            headerAction: OrbitBadge(
              label: '$completedCount / $totalCount Checkpoints Complete',
              variant: isFullyVerified ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
              showDot: true,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Progress Bar
                LinearProgressIndicator(
                  value: ver.progress,
                  backgroundColor: OrbitColors.surfaceSubdued,
                  color: isFullyVerified ? OrbitColors.success : OrbitColors.blueHorizon,
                  minHeight: 6,
                  borderRadius: OrbitSpacing.borderRadiusFull,
                ),
                const SizedBox(height: OrbitSpacing.lg),

                // Governance Requirements Traceability Header & Toggle
                if (app.applicationType == ApplicationType.pgr12_1ProposalDefence && ver.items.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: OrbitSpacing.sm),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Icon(Icons.account_tree_outlined, size: 16, color: OrbitColors.primary),
                              const SizedBox(width: 6),
                              const Expanded(
                                child: Text(
                                  'Governance Requirements Traceability (10 Prerequisites across 8 Checkpoints)',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: OrbitColors.textPrimary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () {
                            setState(() {
                              if (_expandedItemIds.length == ver.items.length) {
                                _expandedItemIds.clear();
                              } else {
                                _expandedItemIds.addAll(ver.items.map((i) => i.id));
                              }
                            });
                          },
                          icon: Icon(
                            _expandedItemIds.length == ver.items.length
                                ? Icons.unfold_less_rounded
                                : Icons.unfold_more_rounded,
                            size: 15,
                            color: OrbitColors.primary,
                          ),
                          label: Text(
                            _expandedItemIds.length == ver.items.length
                                ? 'Collapse All Requirements'
                                : 'Expand All Requirements',
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: OrbitColors.primary),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Dynamic Checkpoint Items
                if ((app.applicationType == ApplicationType.pgr12_1ProposalDefence ||
                        app.applicationType == ApplicationType.pgr12_2VivaVoce) &&
                    ver.items.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: OrbitSpacing.sm, bottom: OrbitSpacing.md),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.rule_rounded, color: Color(0xFF16A34A), size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                app.applicationType == ApplicationType.pgr12_2VivaVoce
                                    ? 'OUMGC Admin Viva Voce Thesis Formatting & AI Word Count Verification'
                                    : 'OUMGC Admin Proposal Formatting & AI Word Count Verification',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF166534)),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                app.applicationType == ApplicationType.pgr12_2VivaVoce
                                    ? 'Mirror supervisor formatting checklist: AI Thesis Body word count (Chapters 1–5), 13-item compliance review, and direct amendment routing.'
                                    : 'Mirror supervisor formatting checklist: AI Proposal Body word count (Chapters 1–3), 13-item compliance review, and direct amendment routing.',
                                style: const TextStyle(fontSize: 11.5, color: Color(0xFF15803D)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF16A34A),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                          ),
                          icon: const Icon(Icons.auto_awesome_rounded, size: 15),
                          label: const Text('Admin Formatting Checklist', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          onPressed: () {
                            AdminFormattingChecklistDialog.show(
                              context,
                              app: app,
                              viewModel: widget.viewModel,
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                if (ver.items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: OrbitSpacing.md),
                    child: Text(
                      'No specific verification items configured for this application type.',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                    ),
                  )
                else
                  ...ver.items.asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;
                    return _buildChecklistItem(
                      index: index + 1,
                      item: item,
                      onChanged: canProcess
                          ? (val) {
                              if (val != null) {
                                widget.onToggleChecklistItem(item.id, val);
                              }
                            }
                          : (_) {},
                    );
                  }),

                const SizedBox(height: OrbitSpacing.lg),
                const Divider(height: 1, color: OrbitColors.border),
                const SizedBox(height: OrbitSpacing.md),

                // Verification Notes
                Row(
                  children: [
                    const Text(
                      'OUMGC AUDIT & VERIFICATION NOTES',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: OrbitColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        const Icon(Icons.sync_rounded, size: 12, color: OrbitColors.tealIlluminate),
                        const SizedBox(width: 4),
                        Text(
                          'Continuous autosave enabled',
                          style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 10.5),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: OrbitSpacing.xs),
                TextField(
                  controller: _notesController,
                  maxLines: 3,
                  readOnly: !canProcess,
                  style: OrbitTypography.body(),
                  decoration: InputDecoration(
                    hintText: canProcess
                        ? 'Enter internal verification remarks, exceptions, compliance notes or handover remarks...'
                        : 'Read-only: case assigned to ${app.ownership.primaryOwner}',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: OrbitSpacing.borderRadiusSm,
                      borderSide: const BorderSide(color: OrbitColors.border),
                    ),
                  ),
                  onChanged: (text) {
                    if (canProcess) {
                      widget.onUpdateVerificationNotes(text);
                    }
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.xl),

          // Validation Summary Card when PGC Staging Preconditions are Incomplete
          if (pgr12Validation != null && !pgr12Validation.isValid)
            Container(
              margin: const EdgeInsets.only(bottom: OrbitSpacing.lg),
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: Color(0xFFD97706), size: 20),
                      SizedBox(width: 8),
                      Text(
                        'OUMGC Verification Gate — PGC Staging Preconditions Incomplete',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: Color(0xFF92400E),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'This case cannot be staged for PGC until all mandatory criteria and governance verification checkpoints are completed:',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF78350F)),
                  ),
                  const SizedBox(height: 8),
                  ...pgr12Validation.errors.map(
                    (err) => Padding(
                      padding: const EdgeInsets.only(bottom: 4, left: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• ', style: TextStyle(color: Color(0xFFD97706), fontWeight: FontWeight.bold)),
                          Expanded(
                            child: Text(
                              err,
                              style: const TextStyle(fontSize: 12, color: Color(0xFF92400E), height: 1.3),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Formal Governance Actions Deck
          OrbitCard(
            title: 'Formal Governance Actions',
            subtitle: 'Authorized administrative actions per ORBIT governance workflow',
            titleIcon: Icons.admin_panel_settings_outlined,
            child: Wrap(
              spacing: OrbitSpacing.md,
              runSpacing: OrbitSpacing.md,
              children: [
                // 1. Verify & Mark Ready for PGC
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.success,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFFCBD5E1),
                    disabledForegroundColor: const Color(0xFF64748B),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: OrbitSpacing.borderRadiusSm,
                    ),
                  ),
                  icon: const Icon(Icons.verified_rounded, size: 18),
                  label: const Text(
                    'Verify & Mark Ready for PGC',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  onPressed: isStagingAllowed
                      ? () {
                          _showVerifyModal(context);
                        }
                      : null,
                ),

                // 2. Return for Action
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: OrbitColors.crimson,
                    side: const BorderSide(color: OrbitColors.crimson),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: OrbitSpacing.borderRadiusSm,
                    ),
                  ),
                  icon: const Icon(Icons.reply_rounded, size: 18),
                  label: const Text(
                    'Return for Action',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  onPressed: canProcess
                      ? () {
                          _showReturnModal(context);
                        }
                      : null,
                ),

                // 3. Mark Blocked - Additional Info Required
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: OrbitColors.warning,
                    side: const BorderSide(color: OrbitColors.warning),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: OrbitSpacing.borderRadiusSm,
                    ),
                  ),
                  icon: const Icon(Icons.block_rounded, size: 18),
                  label: const Text(
                    'Mark Blocked — Info Required',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  onPressed: canProcess
                      ? () {
                          _showBlockModal(context);
                        }
                      : null,
                ),

                // 4. Send Additional Follow-Up (Exception Reminder)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: OrbitColors.blueHorizon,
                    side: const BorderSide(color: OrbitColors.blueHorizon),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: OrbitSpacing.borderRadiusSm,
                    ),
                  ),
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: const Text(
                    'Send Additional Follow-Up',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  onPressed: canProcess
                      ? () {
                          _showFollowUpModal(context);
                        }
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChecklistItem({
    required int index,
    required VerificationItem item,
    required ValueChanged<bool?> onChanged,
  }) {
    final coveredReqs = _getRequirementsCovered(widget.application, item.id);
    final isExpanded = _expandedItemIds.contains(item.id);
    final isFormattingCheckpoint = item.id == 'pgr12_1_proposal_ver' ||
        item.id == 'pgr12_1_sup_verif' ||
        item.id == 'pgr12_2_thesis_ver' ||
        item.id == 'pgr12_2_sup_verif';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CheckboxListTile(
            value: item.isCompleted,
            onChanged: onChanged,
            activeColor: OrbitColors.success,
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    '$index. ${item.label}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: item.isCompleted ? OrbitColors.textPrimary : OrbitColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: OrbitSpacing.xs),
                OrbitBadge(
                  label: item.requirementType.label,
                  variant: item.requirementType.badgeVariant,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                ),
                const SizedBox(width: 4),
                OrbitBadge(
                  label: item.category,
                  variant: _getCategoryVariant(item.category),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                ),
              ],
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.description,
                    style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                  ),
                  if (isFormattingCheckpoint)
                    Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: 2),
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF16A34A),
                          side: const BorderSide(color: Color(0xFF16A34A)),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          minimumSize: const Size(0, 28),
                        ),
                        icon: const Icon(Icons.auto_awesome, size: 13),
                        label: const Text('Open Admin Formatting Checklist (AI Body Word Count)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                        onPressed: () {
                          AdminFormattingChecklistDialog.show(
                            context,
                            app: widget.application,
                            viewModel: widget.viewModel,
                          );
                        },
                      ),
                    ),
                  if (coveredReqs.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: () {
                        setState(() {
                          if (_expandedItemIds.contains(item.id)) {
                            _expandedItemIds.remove(item.id);
                          } else {
                            _expandedItemIds.add(item.id);
                          }
                        });
                      },
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                              size: 16,
                              color: OrbitColors.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Requirements Covered (${coveredReqs.length})',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: OrbitColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (isExpanded)
                      Container(
                        margin: const EdgeInsets.only(top: 6, bottom: 4),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: coveredReqs.map((req) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2.5),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.only(top: 3, right: 6),
                                    child: Icon(
                                      Icons.check_circle_outline_rounded,
                                      size: 14,
                                      color: OrbitColors.tealIlluminate,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      req,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: OrbitColors.textPrimary,
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

  OrbitBadgeVariant _getCategoryVariant(String category) {
    switch (category) {
      case 'Academic':
        return OrbitBadgeVariant.warning;
      case 'Credentials':
        return OrbitBadgeVariant.violet;
      case 'Governance':
        return OrbitBadgeVariant.primary;
      case 'Dossier':
        return OrbitBadgeVariant.info;
      default:
        return OrbitBadgeVariant.neutral;
    }
  }

  void _showVerifyModal(BuildContext context) {
    String selectedCycle = widget.application.targetPgcCycle;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: OrbitSpacing.borderRadiusLg,
              ),
              title: Row(
                children: [
                  const Icon(Icons.verified_rounded, color: OrbitColors.success, size: 22),
                  const SizedBox(width: OrbitSpacing.sm),
                  const Text('Verify & Mark Ready for PGC', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ],
              ),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Are you sure you want to mark ${widget.application.orbitCaseRef} (${widget.application.candidateName}) as verified and ready for committee staging?',
                      style: OrbitTypography.body(),
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    const Text(
                      'TARGET PGC MEETING CYCLE *',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary),
                    ),
                    const SizedBox(height: OrbitSpacing.xs),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCycle,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: OrbitColors.surfaceSubdued,
                        border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'PGC Cycle 09/2026', child: Text('PGC Cycle 09/2026 (September Meeting)')),
                        DropdownMenuItem(value: 'PGC Cycle 10/2026', child: Text('PGC Cycle 10/2026 (October Meeting)')),
                        DropdownMenuItem(value: 'PGC Cycle 11/2026', child: Text('PGC Cycle 11/2026 (November Meeting)')),
                      ],
                      onChanged: (val) {
                        if (val != null) setDialogState(() => selectedCycle = val);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.success,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    final success = widget.viewModel?.verifyAndMarkReadyForPgc(
                      widget.application.id,
                      pgcCycle: selectedCycle,
                    ) ?? false;
                    if (success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '${widget.application.orbitCaseRef} verified and marked Ready for $selectedCycle.',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.',
                          ),
                          backgroundColor: OrbitColors.warning,
                        ),
                      );
                    }
                  },
                  child: const Text('Confirm & Mark Ready'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showReturnModal(BuildContext context) {
    final reasonController = TextEditingController();
    String responsibleParty = widget.application.waitingWith.label;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusLg),
              title: Row(
                children: [
                  const Icon(Icons.reply_rounded, color: OrbitColors.crimson, size: 22),
                  const SizedBox(width: OrbitSpacing.sm),
                  const Text('Return Application for Action', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ],
              ),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Returning this application sets status to Returned for Action. The case history is preserved.',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    const Text('RESPONSIBLE PARTY *', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary)),
                    const SizedBox(height: OrbitSpacing.xs),
                    DropdownButtonFormField<String>(
                      initialValue: responsibleParty,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: OrbitColors.surfaceSubdued,
                        border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Candidate', child: Text('Candidate')),
                        DropdownMenuItem(value: 'Main Supervisor', child: Text('Main Supervisor')),
                        DropdownMenuItem(value: 'Faculty Dean', child: Text('Faculty Dean')),
                        DropdownMenuItem(value: 'Programme Director', child: Text('Programme Director')),
                        DropdownMenuItem(value: 'External Assessor', child: Text('External Assessor')),
                      ],
                      onChanged: (val) {
                        if (val != null) setDialogState(() => responsibleParty = val);
                      },
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    const Text('RETURN REASON & INSTRUCTIONS *', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary)),
                    const SizedBox(height: OrbitSpacing.xs),
                    TextField(
                      controller: reasonController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'State specific missing documents or actions required...',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.crimson,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    final reason = reasonController.text.trim();
                    if (reason.isEmpty) return;
                    Navigator.of(ctx).pop();
                    widget.onReturnForAction(reason, responsibleParty);
                  },
                  child: const Text('Return Application'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showBlockModal(BuildContext context) {
    final reasonController = TextEditingController();
    String responsibleParty = widget.application.waitingWith.label;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusLg),
              title: Row(
                children: [
                  const Icon(Icons.block_rounded, color: OrbitColors.warning, size: 22),
                  const SizedBox(width: OrbitSpacing.sm),
                  const Text('Mark Case Blocked — Info Required', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ],
              ),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Marking a case as blocked triggers an operational hold until required evidence is supplied.',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    const Text('RESPONSIBLE PARTY *', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary)),
                    const SizedBox(height: OrbitSpacing.xs),
                    DropdownButtonFormField<String>(
                      initialValue: responsibleParty,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: OrbitColors.surfaceSubdued,
                        border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Candidate', child: Text('Candidate')),
                        DropdownMenuItem(value: 'Main Supervisor', child: Text('Main Supervisor')),
                        DropdownMenuItem(value: 'Faculty Dean', child: Text('Faculty Dean')),
                        DropdownMenuItem(value: 'Programme Director', child: Text('Programme Director')),
                        DropdownMenuItem(value: 'External Assessor', child: Text('External Assessor')),
                      ],
                      onChanged: (val) {
                        if (val != null) setDialogState(() => responsibleParty = val);
                      },
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    const Text('BLOCKER REASON *', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary)),
                    const SizedBox(height: OrbitSpacing.xs),
                    TextField(
                      controller: reasonController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Describe the blocking condition...',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.warning,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    final reason = reasonController.text.trim();
                    if (reason.isEmpty) return;
                    Navigator.of(ctx).pop();
                    widget.onMarkBlocked(reason, responsibleParty);
                  },
                  child: const Text('Mark as Blocked'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showFollowUpModal(BuildContext context) {
    final messageController = TextEditingController();
    String recipient = widget.application.waitingWith.label;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusLg),
              title: Row(
                children: [
                  const Icon(Icons.send_rounded, color: OrbitColors.blueHorizon, size: 22),
                  const SizedBox(width: OrbitSpacing.sm),
                  const Text('Send Additional Follow-Up (Exception Reminder)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ],
              ),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dispatch an immediate notification to the responsible party outside the automatic schedule.',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    const Text('RECIPIENT *', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary)),
                    const SizedBox(height: OrbitSpacing.xs),
                    DropdownButtonFormField<String>(
                      initialValue: recipient,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: OrbitColors.surfaceSubdued,
                        border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Candidate', child: Text('Candidate')),
                        DropdownMenuItem(value: 'Main Supervisor', child: Text('Main Supervisor')),
                        DropdownMenuItem(value: 'Faculty Dean', child: Text('Faculty Dean')),
                        DropdownMenuItem(value: 'Programme Director', child: Text('Programme Director')),
                        DropdownMenuItem(value: 'External Assessor', child: Text('External Assessor')),
                      ],
                      onChanged: (val) {
                        if (val != null) setDialogState(() => recipient = val);
                      },
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    const Text('FOLLOW-UP MESSAGE *', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary)),
                    const SizedBox(height: OrbitSpacing.xs),
                    TextField(
                      controller: messageController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Enter specific follow-up instructions or urgency reason...',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.blueHorizon,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    final msg = messageController.text.trim();
                    if (msg.isEmpty) return;
                    Navigator.of(ctx).pop();
                    widget.onSendFollowUp(recipient, msg);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Additional follow-up reminder sent successfully.'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  child: const Text('Dispatch Follow-Up'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
