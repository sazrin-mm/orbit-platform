import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../models/academic_profile_models.dart';
import '../../models/supervision_capacity_policy.dart';

/// Modal for Postgraduate Committee (PGC) evaluating supervisor suitability and capacity
class PgcSupervisorSuitabilityModal extends StatefulWidget {
  const PgcSupervisorSuitabilityModal({
    super.key,
    required this.profile,
    required this.candidateName,
    required this.proposedResearchTitle,
    required this.onDecisionRecorded,
  });

  final SupervisorAcademicProfile profile;
  final String candidateName;
  final String proposedResearchTitle;
  final ValueChanged<String> onDecisionRecorded;

  static Future<void> show(
    BuildContext context, {
    required SupervisorAcademicProfile profile,
    required String candidateName,
    required String proposedResearchTitle,
    required ValueChanged<String> onDecisionRecorded,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => PgcSupervisorSuitabilityModal(
        profile: profile.toPgcSuitabilityView(),
        candidateName: candidateName,
        proposedResearchTitle: proposedResearchTitle,
        onDecisionRecorded: onDecisionRecorded,
      ),
    );
  }

  @override
  State<PgcSupervisorSuitabilityModal> createState() => _PgcSupervisorSuitabilityModalState();
}

class _PgcSupervisorSuitabilityModalState extends State<PgcSupervisorSuitabilityModal> {
  bool _qualVerified = true;
  bool _capacityVerified = true;
  bool _coiVerified = true;
  bool _expertiseAligned = true;
  final TextEditingController _remarksController = TextEditingController();

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }

  void _recordDecision(String decision) {
    widget.onDecisionRecorded(decision);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final sup = widget.profile;
    final isCapacityAvailable = sup.capacityStatus == CapacityStatus.available;

    return OrbitWindowModal(
      title: 'PGC SUPERVISORY APPOINTMENT SUITABILITY DOSSIER',
      subtitle: 'Postgraduate Committee Review for ${widget.candidateName} · ${sup.faculty}',
      normalMaxWidth: 960,
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          OutlinedButton(
            onPressed: () => _recordDecision('Returned for Clarification'),
            style: OutlinedButton.styleFrom(foregroundColor: OrbitColors.warningText),
            child: const Text('Return for Clarification'),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: () => _recordDecision('Endorsed for MJPAU Approval'),
            icon: const Icon(Icons.check_circle_outline, size: 16),
            label: const Text('Endorse for MJPAU Formal Appointment'),
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbitColors.success,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Nomination Summary Card
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: OrbitColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('NOMINATION CONTEXT & PROPOSED RESEARCH', style: OrbitTypography.tableHeader()),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Text('Candidate: ', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      Text(widget.candidateName, style: const TextStyle(fontSize: 13, color: OrbitColors.textPrimary)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Proposed Research Title: ', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      Expanded(
                        child: Text(
                          widget.proposedResearchTitle,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: OrbitColors.blueHorizon),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: OrbitSpacing.lg),

            // Supervisor Credentials & Capacity
            Text('1. Supervisor Credentials & Supervision Capacity', style: OrbitTypography.sectionTitle()),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: OrbitColors.surface,
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: OrbitColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(sup.displayNameWithTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      OrbitBadge(
                        label: '${sup.academicRank} · Max Capacity: ${sup.maxDoctoralCapacity ?? "Verification Required"}',
                        variant: OrbitBadgeVariant.primary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('${sup.currentPosition} · ${sup.department}', style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary)),
                  const SizedBox(height: 8),
                  if (sup.phdQualification != null)
                    Text('Qualification: ${sup.phdQualification!.summary}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text('Active Supervisees: ${sup.activeDoctoralLoad} / ${sup.maxDoctoralCapacity ?? "Verification Required"}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 12),
                      OrbitBadge(
                        label: isCapacityAvailable ? 'Within Official Capacity' : 'At/Exceeds Capacity',
                        variant: isCapacityAvailable ? OrbitBadgeVariant.success : OrbitBadgeVariant.critical,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: OrbitSpacing.lg),

            // PGC Evaluation Checklist
            Text('2. PGC Suitability & Compliance Verification', style: OrbitTypography.sectionTitle()),
            const SizedBox(height: 8),
            _buildCheckItem(
              'Doctoral Qualification Verified',
              'Supervisor holds a verified PhD / Doctoral degree in an aligned discipline.',
              _qualVerified,
              (val) => setState(() => _qualVerified = val ?? true),
            ),
            _buildCheckItem(
              'Supervision Capacity Clearance',
              'Active supervisee count (${sup.activeDoctoralLoad}) is strictly within official OUM limits (${sup.maxDoctoralCapacity ?? "Verification Required"}).',
              _capacityVerified,
              (val) => setState(() => _capacityVerified = val ?? true),
            ),
            _buildCheckItem(
              'Conflict of Interest Clearance',
              'Supervisor declared no conflict of interest (financial, familial, or professional).',
              _coiVerified,
              (val) => setState(() => _coiVerified = val ?? true),
            ),
            _buildCheckItem(
              'Research Expertise Alignment',
              'Supervisor research publications and expertise align directly with proposed doctoral topic.',
              _expertiseAligned,
              (val) => setState(() => _expertiseAligned = val ?? true),
            ),

            const SizedBox(height: OrbitSpacing.lg),

            // PGC Remarks
            Text('3. PGC Committee Remarks & Endorsement Notes', style: OrbitTypography.sectionTitle()),
            const SizedBox(height: 6),
            TextField(
              controller: _remarksController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Enter formal committee remarks for OUMGC & MJPAU records...',
                border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckItem(String title, String subtitle, bool value, ValueChanged<bool?> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: CheckboxListTile(
        value: value,
        onChanged: onChanged,
        activeColor: OrbitColors.blueHorizon,
        title: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle, style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
        dense: true,
        contentPadding: EdgeInsets.zero,
      ),
    );
  }
}
