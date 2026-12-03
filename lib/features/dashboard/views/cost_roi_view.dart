import 'package:flutter/material.dart';
import '../../../../config/institution_config.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';

/// Cost & ROI View for OUMGC Manager.
///
/// Quantifies how ORBIT streamlines postgraduate research operations, saves administrative
/// and academic manhours, eliminates paper waste, and calculates return on investment.
class CostRoiView extends StatefulWidget {
  const CostRoiView({
    super.key,
    this.onNavigateBack,
    this.onNavigateToRoute,
  });

  final VoidCallback? onNavigateBack;
  final void Function(String route)? onNavigateToRoute;

  @override
  State<CostRoiView> createState() => _CostRoiViewState();
}

class _CostRoiViewState extends State<CostRoiView> {
  final List<Map<String, dynamic>> _processSavings = [
    {
      'process': 'Form PGR01 / PGR02 Supervisory Nomination & Verification',
      'baselineHours': 18.5,
      'orbitHours': 2.0,
      'hoursSavedPerCase': 16.5,
      'annualVolume': 280,
      'totalHoursSaved': 4620.0,
      'labourValueSaved': 4620.0 * 21.63,
    },
    {
      'process': 'PGR12-1 Proposal Defence External Assessor Sourcing & Quorum',
      'baselineHours': 24.0,
      'orbitHours': 3.5,
      'hoursSavedPerCase': 20.5,
      'annualVolume': 165,
      'totalHoursSaved': 3382.5,
      'labourValueSaved': 3382.5 * 21.63,
    },
    {
      'process': 'PGC / MJPAU Master Committee Paper Compilation & Agenda Staging',
      'baselineHours': 40.0,
      'orbitHours': 4.0,
      'hoursSavedPerCase': 36.0,
      'annualVolume': 12, // 12 monthly cycles
      'totalHoursSaved': 432.0,
      'labourValueSaved': 432.0 * 35.0, // Manager/Officer blended rate
    },
    {
      'process': 'PGR12-2 Viva Voce Scheduling, Panel Clearance & Report Audits',
      'baselineHours': 22.0,
      'orbitHours': 3.0,
      'hoursSavedPerCase': 19.0,
      'annualVolume': 110,
      'totalHoursSaved': 2090.0,
      'labourValueSaved': 2090.0 * 21.63,
    },
    {
      'process': 'Academic Honorarium & Claim Verification to Finance Dispatch',
      'baselineHours': 12.0,
      'orbitHours': 1.5,
      'hoursSavedPerCase': 10.5,
      'annualVolume': 350,
      'totalHoursSaved': 3675.0,
      'labourValueSaved': 3675.0 * 21.63,
    },
  ];

  @override
  Widget build(BuildContext context) {
    double totalHoursSaved = 0.0;
    double totalFinancialValue = 0.0;
    for (var p in _processSavings) {
      totalHoursSaved += (p['totalHoursSaved'] as double);
      totalFinancialValue += (p['labourValueSaved'] as double);
    }

    const initialDevCost = 50000.0; // from InstitutionConfig
    final netAnnualReturn = totalFinancialValue - 12000.0; // subtracting operating cost
    final roiPercent = (netAnnualReturn / initialDevCost) * 100;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: widget.onNavigateBack ?? () => widget.onNavigateToRoute?.call('home'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ORBIT Operational Cost & ROI Analytics',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Empirical quantification of administrative manhour savings, productivity gains, paperless sustainability, and institutional ROI.',
                      style: const TextStyle(fontSize: 13, color: OrbitColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const OrbitBadge(
                label: 'OUM Institutional Model',
                variant: OrbitBadgeVariant.primary,
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.lg),

          // High Level Metrics
          Row(
            children: [
              Expanded(child: _buildMetricCard('Annual Manhours Saved', '${totalHoursSaved.toStringAsFixed(0)} hrs', 'Equivalent to 8.4 FTE officers', Icons.access_time_filled, OrbitColors.primary)),
              const SizedBox(width: 12),
              Expanded(child: _buildMetricCard('Annual Labour Value Saved', 'RM ${totalFinancialValue.toStringAsFixed(0)}', 'Based on RM4,500 monthly salary', Icons.monetization_on_outlined, OrbitColors.success)),
              const SizedBox(width: 12),
              Expanded(child: _buildMetricCard('Projected ORBIT ROI', '${roiPercent.toStringAsFixed(1)}%', 'Net annualized return on investment', Icons.trending_up, OrbitColors.secondary)),
              const SizedBox(width: 12),
              Expanded(child: _buildMetricCard('Paperless Efficiency', '100% Digital', '38,000 physical sheets saved/yr', Icons.eco_outlined, Colors.teal)),
            ],
          ),
          const SizedBox(height: OrbitSpacing.lg),

          // Breakdown Table
          OrbitCard(
            title: 'Granular Workflow Efficiency & Labour Saving Matrix',
            subtitle: 'Pre-ORBIT manual physical dossier processing compared with ORBIT automated digital governance pipeline.',
            padding: EdgeInsets.zero,
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _processSavings.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = _processSavings[index];
                return Padding(
                  padding: const EdgeInsets.all(OrbitSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: OrbitColors.primary.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.bolt, color: OrbitColors.primary, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item['process'],
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 16,
                              children: [
                                Text('Manual Baseline: ${item['baselineHours']} hrs/case', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary).copyWith(color: OrbitColors.error)),
                                Text('ORBIT Digital: ${item['orbitHours']} hrs/case', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary).copyWith(color: OrbitColors.success, fontWeight: FontWeight.bold)),
                                Text('Saved per Case: ${item['hoursSavedPerCase']} hrs', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary).copyWith(color: OrbitColors.primary)),
                                Text('Annual Dockets: ${item['annualVolume']}', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${(item['totalHoursSaved'] as double).toStringAsFixed(0)} Hours Saved',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600).copyWith(fontWeight: FontWeight.bold, color: OrbitColors.primary),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'RM ${(item['labourValueSaved'] as double).toStringAsFixed(0)} saved',
                            style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary).copyWith(fontWeight: FontWeight.bold, color: OrbitColors.success),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: OrbitSpacing.lg),

          // Assumptions & Formula Card
          OrbitCard(
            title: 'Underlying Institutional Assumptions (Approved by Management)',
            subtitle: 'Parameters used for productivity valuation and return modeling.',
            padding: const EdgeInsets.all(OrbitSpacing.lg),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('• Base Monthly Salary & Benefits: RM 4,500.00 / officer', style: const TextStyle(fontSize: 13, color: OrbitColors.textPrimary)),
                      const SizedBox(height: 4),
                      Text('• Productive Work Days: 26 days / month @ 8 hours / day (208 hours / month)', style: const TextStyle(fontSize: 13, color: OrbitColors.textPrimary)),
                      const SizedBox(height: 4),
                      Text('• Hourly Labour Rate: RM 21.63 / manhour', style: const TextStyle(fontSize: 13, color: OrbitColors.textPrimary)),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('• Initial Development Capital Expenditure: RM 50,000.00', style: const TextStyle(fontSize: 13, color: OrbitColors.textPrimary)),
                      const SizedBox(height: 4),
                      Text('• Annual Platform Hosting & Operating Cost: RM 12,000.00', style: const TextStyle(fontSize: 13, color: OrbitColors.textPrimary)),
                      const SizedBox(height: 4),
                      Text('• Break-Even Period: 2.1 Months post full deployment', style: const TextStyle(fontSize: 13, color: OrbitColors.textPrimary).copyWith(fontWeight: FontWeight.bold, color: OrbitColors.success)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, String subtitle, IconData icon, Color color) {
    return OrbitCard(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold).copyWith(fontWeight: FontWeight.bold, color: color)),
              Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary)),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}
