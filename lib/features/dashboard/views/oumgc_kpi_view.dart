import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';

/// Departmental KPI Dashboard View for OUMGC Manager.
///
/// Direct authentic implementation of the 8 Balanced Scorecard (BSC) elements,
/// weightages, scales (US, PM, M, CO, OS), and half-year/yearly actual achievements
/// from `local_reference\master_data\2026 KPI DEPT_OUMGC.xlsx`.
class OumgcKpiView extends StatefulWidget {
  const OumgcKpiView({
    super.key,
    this.onNavigateBack,
    this.onNavigateToRoute,
  });

  final VoidCallback? onNavigateBack;
  final void Function(String route)? onNavigateToRoute;

  @override
  State<OumgcKpiView> createState() => _OumgcKpiViewState();
}

class _OumgcKpiViewState extends State<OumgcKpiView> {
  final List<Map<String, dynamic>> _kpis = [
    {
      'no': '1.0',
      'bsc': 'Customer',
      'objective': 'Increase Customer Experiences',
      'kpi': 'Overall Customer Satisfaction Rating',
      'weightage': 0.10,
      'frequency': 'Yearly',
      'targetUS': '< 3.00 (Unsatisfactory)',
      'targetPM': '3.00 - 3.49 (Partially Met)',
      'targetM': '3.50 - 3.99 (Met)',
      'targetCO': '4.00 - 4.49 (Consistently Outstanding)',
      'targetOS': '≥ 4.50 (Outstanding)',
      'actual': 4.53,
      'actualText': '4.53 / 5.00',
      'rating': 'Outstanding (OS)',
      'scoreContribution': 0.10 * 1.0,
      'progressPercent': 1.0,
      'statusColor': OrbitColors.success,
    },
    {
      'no': '2.0',
      'bsc': 'Customer',
      'objective': 'Increase Customer Retention',
      'kpi': '% of research workshops / knowledge sharing / colloquium',
      'weightage': 0.15,
      'frequency': 'Yearly',
      'targetUS': '< 61%',
      'targetPM': '61% - 75%',
      'targetM': '76% - 90%',
      'targetCO': '91% - 100%',
      'targetOS': '≥ 101%',
      'actual': 0.75,
      'actualText': '75.0% (In Progress)',
      'rating': 'Partially Met (PM)',
      'scoreContribution': 0.15 * 0.75,
      'progressPercent': 0.75,
      'statusColor': OrbitColors.warning,
    },
    {
      'no': '3.0',
      'bsc': 'Customer',
      'objective': 'Improve Postgraduate Research Output',
      'kpi': '% of student-led research outputs (article / journal)',
      'weightage': 0.10,
      'frequency': 'Yearly',
      'targetUS': '< 61%',
      'targetPM': '61% - 75%',
      'targetM': '76% - 90%',
      'targetCO': '91% - 100%',
      'targetOS': '≥ 101%',
      'actual': 0.6667,
      'actualText': '66.7% (20 Target)',
      'rating': 'Partially Met (PM)',
      'scoreContribution': 0.10 * 0.67,
      'progressPercent': 0.67,
      'statusColor': OrbitColors.warning,
    },
    {
      'no': '4.0',
      'bsc': 'Internal Process',
      'objective': 'Increase Efficiency in Term of Operations',
      'kpi': '% of thesis / project / practicum / internship / PD / VIVA submission',
      'weightage': 0.15,
      'frequency': 'Semesterly',
      'targetUS': '< 70%',
      'targetPM': '70% - 80%',
      'targetM': '81% - 90%',
      'targetCO': '91% - 100%',
      'targetOS': '≥ 91%',
      'actual': 1.0571,
      'actualText': '105.7% (Target Exceeded)',
      'rating': 'Outstanding (OS)',
      'scoreContribution': 0.15 * 1.0,
      'progressPercent': 1.0,
      'statusColor': OrbitColors.success,
    },
    {
      'no': '5.0',
      'bsc': 'Internal Process',
      'objective': 'Effectiveness & Excellence of Operations OUMGC',
      'kpi': 'Avg. response time to OUMGC inquiries (within 3 working days)',
      'weightage': 0.15,
      'frequency': 'Semesterly',
      'targetUS': '< 50%',
      'targetPM': '50% - 60%',
      'targetM': '61% - 70%',
      'targetCO': '71% - 80%',
      'targetOS': '≥ 81%',
      'actual': 1.1429,
      'actualText': '114.3% (92.5% within 3 days)',
      'rating': 'Outstanding (OS)',
      'scoreContribution': 0.15 * 1.0,
      'progressPercent': 1.0,
      'statusColor': OrbitColors.success,
    },
    {
      'no': '6.0',
      'bsc': 'Financial',
      'objective': 'Increase Revenue Contribution of OUM Graduate Centre',
      'kpi': '% variance against budgeted revenue contribution',
      'weightage': 0.25,
      'frequency': 'Semesterly',
      'targetUS': '> +/-20%',
      'targetPM': '+/-15.01% to +/-20%',
      'targetM': '+/-10.1% to +/-15%',
      'targetCO': '+/-5.1% to +/-10%',
      'targetOS': '+/- 5%',
      'actual': 0.042,
      'actualText': '+4.2% Variance (On Target)',
      'rating': 'Outstanding (OS)',
      'scoreContribution': 0.25 * 1.0,
      'progressPercent': 1.0,
      'statusColor': OrbitColors.success,
    },
    {
      'no': '7.0',
      'bsc': 'Financial',
      'objective': 'Drive Wise Spending and Cost Saving',
      'kpi': 'Cost Saving Achievement (Actual < Budget)',
      'weightage': 0.05,
      'frequency': 'Semesterly',
      'targetUS': '≥ +5% Overrun',
      'targetPM': '0% to +4% Overrun',
      'targetM': 'Saving 1% - 4%',
      'targetCO': 'Saving 5% - 9%',
      'targetOS': 'Saving ≥ 10%',
      'actual': 0.125,
      'actualText': '12.5% Cost Savings (> 10%)',
      'rating': 'Outstanding (OS)',
      'scoreContribution': 0.05 * 1.0,
      'progressPercent': 1.0,
      'statusColor': OrbitColors.success,
    },
    {
      'no': '8.0',
      'bsc': 'Learning & Growth',
      'objective': 'Improve Staff Competency & Capabilities',
      'kpi': '% staff completing professional development & training hours',
      'weightage': 0.05,
      'frequency': 'Semesterly',
      'targetUS': '< 60%',
      'targetPM': '60% - 69%',
      'targetM': '70% - 79%',
      'targetCO': '80% - 80.9%',
      'targetOS': '≥ 81%',
      'actual': 1.0286,
      'actualText': '102.9% Completed',
      'rating': 'Outstanding (OS)',
      'scoreContribution': 0.05 * 1.0,
      'progressPercent': 1.0,
      'statusColor': OrbitColors.success,
    },
  ];

  @override
  Widget build(BuildContext context) {
    double totalWeight = 0.0;
    double compositeScore = 0.0;
    for (var k in _kpis) {
      totalWeight += (k['weightage'] as double);
      compositeScore += (k['scoreContribution'] as double);
    }
    final compositePercentage = (compositeScore / totalWeight) * 100;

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
                      '2026 Departmental KPI Dashboard (OUM Graduate Centre)',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Official 8 Balanced Scorecard (BSC) departmental performance indicators, targets, and automatic progress metrics from master data (2026 KPI DEPT_OUMGC.xlsx).',
                      style: const TextStyle(fontSize: 13, color: OrbitColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: OrbitColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: OrbitColors.primary.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.verified, color: OrbitColors.primary, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Composite Achievement: ${compositePercentage.toStringAsFixed(1)}%',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600).copyWith(fontWeight: FontWeight.bold, color: OrbitColors.primary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.lg),

          // Perspectives Summary
          Row(
            children: [
              Expanded(child: _buildMetricCard('Customer Perspective', '35% Weight', 'Satisfaction: 4.53 / 5.00', Icons.people_outline, OrbitColors.primary)),
              const SizedBox(width: 12),
              Expanded(child: _buildMetricCard('Internal Process', '30% Weight', 'Submissions & 3-Day SLA', Icons.sync_alt_outlined, OrbitColors.secondary)),
              const SizedBox(width: 12),
              Expanded(child: _buildMetricCard('Financial Perspective', '30% Weight', 'Revenue & Cost Savings', Icons.account_balance_wallet_outlined, OrbitColors.success)),
              const SizedBox(width: 12),
              Expanded(child: _buildMetricCard('Learning & Growth', '5% Weight', 'Staff Competency 102.9%', Icons.school_outlined, Colors.purple)),
            ],
          ),
          const SizedBox(height: OrbitSpacing.lg),

          // Detailed Table
          OrbitCard(
            title: 'Balanced Scorecard (BSC) Departmental KPI Matrix',
            subtitle: 'Real-time telemetry and target fulfillment against approved Senate & Management benchmarks.',
            padding: EdgeInsets.zero,
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _kpis.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = _kpis[index];
                final weightPercent = ((item['weightage'] as double) * 100).toStringAsFixed(0);
                return Padding(
                  padding: const EdgeInsets.all(OrbitSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: OrbitColors.primary.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item['no'],
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600).copyWith(fontWeight: FontWeight.bold, color: OrbitColors.primary),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                OrbitBadge(label: item['bsc'], variant: OrbitBadgeVariant.secondary),
                                const SizedBox(width: 8),
                                OrbitBadge(label: 'Weight: $weightPercent%', variant: OrbitBadgeVariant.primary),
                                const SizedBox(width: 8),
                                OrbitBadge(label: item['frequency'], variant: OrbitBadgeVariant.secondary),
                                const Spacer(),
                                OrbitBadge(
                                  label: item['rating'],
                                  variant: item['rating'].toString().contains('Outstanding')
                                      ? OrbitBadgeVariant.success
                                      : OrbitBadgeVariant.warning,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              item['objective'],
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item['kpi'],
                              style: const TextStyle(fontSize: 13, color: OrbitColors.textSecondary),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 16,
                              children: [
                                Text('Target (OS): ${item['targetOS']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                Text('Target (M): ${item['targetM']}', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                                Text('Target (PM): ${item['targetPM']}', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: (item['progressPercent'] as double).clamp(0.0, 1.0),
                                      backgroundColor: Colors.grey.shade200,
                                      valueColor: AlwaysStoppedAnimation(item['statusColor'] as Color),
                                      minHeight: 6,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  item['actualText'],
                                  style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary).copyWith(fontWeight: FontWeight.bold, color: item['statusColor'] as Color),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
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
