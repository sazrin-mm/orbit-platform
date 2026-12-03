import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../services/daily_inspiration_service.dart';

/// Prominent, candidate-specific Daily Inspiration card for Candidate Home
class DailyInspirationCard extends StatelessWidget {
  const DailyInspirationCard({
    super.key,
    required this.candidateId,
    required this.candidateStage,
    this.date,
    this.isCompact = false,
  });

  final String candidateId;
  final String candidateStage;
  final DateTime? date;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final effectiveDate = date ?? DateTime.now();
    final quote = DailyInspirationService.getInspiration(
      candidateId: candidateId,
      stage: candidateStage,
      date: effectiveDate,
    );
    final formattedDate = DailyInspirationService.formatCardDate(effectiveDate);

    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusLg,
        border: Border.all(color: OrbitColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Top Section: Header + Quote + Author
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header: Compact Icon + Title
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                      borderRadius: OrbitSpacing.borderRadiusSm,
                    ),
                    child: const Icon(
                      Icons.format_quote_rounded,
                      size: 15,
                      color: OrbitColors.blueHorizon,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Flexible(
                    child: Text(
                      'DAILY INSPIRATION',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: OrbitColors.blueHorizon,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: OrbitSpacing.md),

              // Quotation Text (Primary Visual Focus)
              Text(
                '“${quote.text}”',
                style: const TextStyle(
                  fontSize: 15.0,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                  color: OrbitColors.textPrimary,
                  fontStyle: FontStyle.italic,
                  letterSpacing: -0.1,
                ),
              ),

              const SizedBox(height: OrbitSpacing.sm + 2),

              // Author Attribution
              Text(
                '— ${quote.author}',
                style: const TextStyle(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w600,
                  color: OrbitColors.textSecondary,
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 2. Bottom Section: Local Date (Anchored toward bottom)
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined, size: 12, color: OrbitColors.textMuted),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  formattedDate,
                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
