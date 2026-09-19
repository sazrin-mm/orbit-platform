import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../candidate/views/admin_candidate_360_view.dart';
import '../../models/dashboard_data.dart';

/// Candidate Progression Pipeline section.
class CandidatePipelineSection extends StatelessWidget {
  const CandidatePipelineSection({
    super.key,
    required this.stages,
    required this.totalCohort,
  });

  final List<PipelineStage> stages;
  final int totalCohort;

  @override
  Widget build(BuildContext context) {
    return OrbitCard(
      title: 'Candidate Progression Pipeline',
      subtitle: 'Active candidature distribution across lifecycle milestones',
      titleIcon: Icons.account_tree_outlined,
      headerAction: OrbitBadge(
        label: 'Prototype Pipeline Sample — $totalCohort Candidates',
        variant: OrbitBadgeVariant.secondary,
      ),
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Segmented Horizontal Funnel Bar
          ClipRRect(
            borderRadius: OrbitSpacing.borderRadiusFull,
            child: SizedBox(
              height: 10,
              child: Row(
                children: stages.map((stage) {
                  return Expanded(
                    flex: stage.count,
                    child: Container(
                      color: stage.color,
                      margin: const EdgeInsets.symmetric(horizontal: 0.75),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // Stage Cards Grid
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 650;
              final isMedium = constraints.maxWidth > 380;
              final crossAxisCount = isWide ? 4 : (isMedium ? 2 : 1);

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: OrbitSpacing.md,
                  mainAxisSpacing: OrbitSpacing.sm,
                  mainAxisExtent: 122,
                ),
                itemCount: stages.length,
                itemBuilder: (context, index) {
                  final stage = stages[index];
                  return InkWell(
                    onTap: () {
                      AdminCandidate360Modal.show(
                        context,
                        candidateId: 'CGS-2023-8819',
                        candidateName: 'Ahmad Razak Bin Ismail',
                        programme: 'Doctor of Philosophy (Education)',
                        faculty: 'Faculty of Education',
                        intake: 'May 2023 (Semester 7)',
                        currentStage: stage.title,
                      );
                    },
                    borderRadius: OrbitSpacing.borderRadiusMd,
                    child: Container(
                      padding: const EdgeInsets.all(OrbitSpacing.sm),
                      decoration: BoxDecoration(
                        color: OrbitColors.surfaceSubdued,
                        borderRadius: OrbitSpacing.borderRadiusMd,
                        border: Border.all(
                          color: OrbitColors.border,
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: stage.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                            const SizedBox(width: OrbitSpacing.xs),
                            Expanded(
                              child: Text(
                                stage.title,
                                style: OrbitTypography.bodySmall(
                                  color: OrbitColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '${stage.count}',
                                style: OrbitTypography.kpiValue(
                                  fontSize: 22,
                                  color: OrbitColors.textPrimary,
                                ),
                              ),
                              const TextSpan(text: ' '),
                              TextSpan(
                                text: '(${stage.percentage.toStringAsFixed(1)}%)',
                                style: OrbitTypography.bodySmall(
                                  color: OrbitColors.textMuted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (stage.description != null)
                          Text(
                            stage.description!,
                            style: OrbitTypography.bodySmall(
                              color: OrbitColors.textMuted,
                            ).copyWith(fontSize: 11),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                );
              },
              );
            },
          ),
        ],
      ),
    );
  }
}
