import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../view_models/workload_view_model.dart';

/// Tab 4: Configurable Labour Costing, Process Efficiency & ROI Bridge
class CostingEfficiencyTab extends StatefulWidget {
  const CostingEfficiencyTab({
    super.key,
    required this.viewModel,
  });

  final WorkloadViewModel viewModel;

  @override
  State<CostingEfficiencyTab> createState() => _CostingEfficiencyTabState();
}

class _CostingEfficiencyTabState extends State<CostingEfficiencyTab> {
  late TextEditingController _salaryController;
  late TextEditingController _daysController;
  late TextEditingController _hoursController;
  late TextEditingController _devCostController;
  late TextEditingController _maintenanceController;

  @override
  void initState() {
    super.initState();
    _salaryController = TextEditingController(
      text: widget.viewModel.monthlySalaryAndBenefits.toStringAsFixed(0),
    );
    _daysController = TextEditingController(
      text: widget.viewModel.workingDaysPerMonth.toString(),
    );
    _hoursController = TextEditingController(
      text: widget.viewModel.workingHoursPerDay.toString(),
    );
    _devCostController = TextEditingController(
      text: widget.viewModel.developmentCost.toStringAsFixed(0),
    );
    _maintenanceController = TextEditingController(
      text: widget.viewModel.annualMaintenanceCost.toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _salaryController.dispose();
    _daysController.dispose();
    _hoursController.dispose();
    _devCostController.dispose();
    _maintenanceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final hourlyRate = vm.calculatedHourlyLabourRate;
    final comparisons = vm.processComparisons;

    final paybackMonths = vm.calculatedPaybackPeriodMonths;
    final paybackText = paybackMonths != null
        ? '${paybackMonths.toStringAsFixed(1)} mos (~${(paybackMonths / 12).toStringAsFixed(1)} yrs)'
        : 'N/A (Costs exceed value)';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Salary Disclaimer Banner
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: const Color(0xFFFDE68A), width: 1),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.shield_outlined,
                  size: 20,
                  color: OrbitColors.sunset,
                ),
                const SizedBox(width: OrbitSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Illustrative Prototype Data — Not Actual OUM Salary Information',
                        style: OrbitTypography.bodySmall(
                          color: const Color(0xFF92400E),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'All remuneration and operating figures are illustrative parameters for economic simulation. Actual institutional salary parameters are restricted to authorised management and are never exposed across general administrative roles.',
                        style: OrbitTypography.bodySmall(
                          color: const Color(0xFF92400E),
                        ).copyWith(fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // Financial Categorisation Guidance
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: OrbitColors.border, width: 1),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 18,
                  color: OrbitColors.blueHorizon,
                ),
                const SizedBox(width: OrbitSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Management Value Categorisation Framework',
                        style: OrbitTypography.bodySmall(
                          color: OrbitColors.blueHorizon,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: OrbitSpacing.lg,
                        runSpacing: OrbitSpacing.xs,
                        children: [
                          _buildValueBadge('Capacity Value Released',
                              'Staff time liberated for research advisory and supervisory support.'),
                          _buildValueBadge('Avoided Cost',
                              'Future administrative headcount or overtime costs avoided.'),
                          _buildValueBadge('Cash Savings',
                              'Direct institutional budget reductions, only where validated.'),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.xl),

          // Labour Cost Model Formula Card (Configurable)
          OrbitCard(
            title: 'Labour Cost Model Formula & Employment Parameters',
            subtitle:
                'Formula: Hourly Rate = (Monthly Salary + Benefits) ÷ Working Days (26) ÷ Working Hours (8)',
            titleIcon: Icons.calculate_outlined,
            headerAction: const OrbitBadge(
              label: 'Manager Configurable',
              variant: OrbitBadgeVariant.secondary,
            ),
            padding: const EdgeInsets.all(OrbitSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Configurable Inputs Row
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth > 700;
                    final flexCount = isWide ? 4 : 2;

                    return Wrap(
                      spacing: OrbitSpacing.md,
                      runSpacing: OrbitSpacing.md,
                      children: [
                        // Input 1: Monthly Salary + Benefits
                        SizedBox(
                          width: (constraints.maxWidth -
                                  (OrbitSpacing.md * (flexCount - 1))) /
                              flexCount,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('MONTHLY SALARY + BENEFITS',
                                  style: OrbitTypography.tableHeader()),
                              const SizedBox(height: OrbitSpacing.xs),
                              TextField(
                                controller: _salaryController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  prefixText: 'RM ',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: OrbitSpacing.sm,
                                    vertical: OrbitSpacing.sm,
                                  ),
                                ),
                                onChanged: (v) {
                                  final val = double.tryParse(v);
                                  if (val != null) {
                                    vm.updateCostingParameters(
                                      monthlySalaryAndBenefits: val,
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ),

                        // Input 2: Working Days / Month
                        SizedBox(
                          width: (constraints.maxWidth -
                                  (OrbitSpacing.md * (flexCount - 1))) /
                              flexCount,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('WORKING DAYS / MO',
                                  style: OrbitTypography.tableHeader()),
                              const SizedBox(height: OrbitSpacing.xs),
                              TextField(
                                controller: _daysController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  suffixText: 'days',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: OrbitSpacing.sm,
                                    vertical: OrbitSpacing.sm,
                                  ),
                                ),
                                onChanged: (v) {
                                  final val = int.tryParse(v);
                                  if (val != null) {
                                    vm.updateCostingParameters(
                                      workingDaysPerMonth: val,
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ),

                        // Input 3: Working Hours / Day
                        SizedBox(
                          width: (constraints.maxWidth -
                                  (OrbitSpacing.md * (flexCount - 1))) /
                              flexCount,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('WORKING HOURS / DAY',
                                  style: OrbitTypography.tableHeader()),
                              const SizedBox(height: OrbitSpacing.xs),
                              TextField(
                                controller: _hoursController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  suffixText: 'hrs',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: OrbitSpacing.sm,
                                    vertical: OrbitSpacing.sm,
                                  ),
                                ),
                                onChanged: (v) {
                                  final val = int.tryParse(v);
                                  if (val != null) {
                                    vm.updateCostingParameters(
                                      workingHoursPerDay: val,
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ),

                        // Calculated Hourly Rate Box
                        SizedBox(
                          width: (constraints.maxWidth -
                                  (OrbitSpacing.md * (flexCount - 1))) /
                              flexCount,
                          child: Container(
                            padding: const EdgeInsets.all(OrbitSpacing.sm),
                            decoration: BoxDecoration(
                              color: OrbitColors.blueHorizon
                                  .withValues(alpha: 0.08),
                              borderRadius: OrbitSpacing.borderRadiusMd,
                              border: Border.all(
                                color: OrbitColors.blueHorizon
                                    .withValues(alpha: 0.2),
                                width: 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'DERIVED HOURLY RATE',
                                  style: TextStyle(
                                    color: OrbitColors.blueHorizon,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'RM ${hourlyRate.toStringAsFixed(2)} / hr',
                                  style: OrbitTypography.kpiValue(
                                    fontSize: 18,
                                    color: OrbitColors.blueHorizon,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.xl),

          // Process Before vs After ORBIT Comparison Table
          OrbitCard(
            title: 'Process Effort Transformation & Labour Value Released',
            subtitle:
                'Comparative productivity before and after ORBIT implementation across academic workflows',
            titleIcon: Icons.compare_arrows_rounded,
            padding: EdgeInsets.zero,
            child: LayoutBuilder(
              builder: (context, constraints) {
                const minTableWidth = 980.0;
                final tableWidth = constraints.maxWidth > minTableWidth
                    ? constraints.maxWidth
                    : minTableWidth;

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: tableWidth,
                    child: Column(
                      children: [
                        // Header
                        Container(
                          color: OrbitColors.surfaceSubdued,
                          padding: const EdgeInsets.symmetric(
                            horizontal: OrbitSpacing.lg,
                            vertical: OrbitSpacing.sm,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 28,
                                child: Text('ACADEMIC WORKFLOW',
                                    style: OrbitTypography.tableHeader()),
                              ),
                              Expanded(
                                flex: 12,
                                child: Text('BEFORE ORBIT',
                                    style: OrbitTypography.tableHeader()),
                              ),
                              Expanded(
                                flex: 12,
                                child: Text('AFTER ORBIT',
                                    style: OrbitTypography.tableHeader()),
                              ),
                              Expanded(
                                flex: 12,
                                child: Text('SYSTEM-ASSISTED',
                                    style: OrbitTypography.tableHeader()),
                              ),
                              Expanded(
                                flex: 12,
                                child: Text('RELEASED / CASE',
                                    style: OrbitTypography.tableHeader()),
                              ),
                              Expanded(
                                flex: 10,
                                child: Text('ANNUAL VOL',
                                    style: OrbitTypography.tableHeader()),
                              ),
                              Expanded(
                                flex: 14,
                                child: Text('ANNUAL CAPACITY VALUE',
                                    style: OrbitTypography.tableHeader()),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1, color: OrbitColors.border),

                        // Data Rows
                        ...comparisons.map((item) {
                          final totalReleasedHours =
                              item.releasedHoursPerCase * item.annualCaseVolume;
                          final totalReleasedValue =
                              totalReleasedHours * hourlyRate;

                          return Container(
                            decoration: const BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: OrbitColors.border,
                                  width: 1,
                                ),
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: OrbitSpacing.lg,
                              vertical: OrbitSpacing.md - 2,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 28,
                                  child: Text(
                                    item.workflowName,
                                    style: OrbitTypography.tableCell(
                                        isBold: true),
                                  ),
                                ),
                                Expanded(
                                  flex: 12,
                                  child: Text(
                                    '${item.beforeOrbitStaffHours}h',
                                    style: OrbitTypography.tableCell(),
                                  ),
                                ),
                                Expanded(
                                  flex: 12,
                                  child: Text(
                                    '${item.afterOrbitStaffHours}h',
                                    style: OrbitTypography.tableCell(
                                      color: OrbitColors.tealIlluminate,
                                      isBold: true,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 12,
                                  child: Text(
                                    '${item.systemAssistedHours}h',
                                    style: TextStyle(
                                      color: OrbitColors.muniraViolet,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 12,
                                  child: OrbitBadge(
                                    label: '-${item.releasedHoursPerCase}h / case',
                                    variant: OrbitBadgeVariant.success,
                                    maxLines: 1,
                                    softWrap: true,
                                  ),
                                ),
                                Expanded(
                                  flex: 10,
                                  child: Text(
                                    '${item.annualCaseVolume}',
                                    style: OrbitTypography.tableCell(),
                                  ),
                                ),
                                Expanded(
                                  flex: 14,
                                  child: Text(
                                    'RM ${totalReleasedValue.toStringAsFixed(0)}',
                                    style: OrbitTypography.tableCell(
                                      color: OrbitColors.blueHorizon,
                                      isBold: true,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: OrbitSpacing.xl),

          // ROI Link & Economic Aggregation Bridge Card (Mathematically Reconciled)
          OrbitCard(
            title: 'Intelligence & ROI Bridge — Investment Assumptions',
            subtitle:
                'Bridge to Intelligence → Cost & ROI with unified financial reconciliation engine',
            titleIcon: Icons.trending_up_rounded,
            headerAction: const OrbitBadge(
              label: 'Illustrative Prototype Assumptions',
              variant: OrbitBadgeVariant.neutral,
            ),
            padding: const EdgeInsets.all(OrbitSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 4 Top Metrics
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth > 800;
                    final count = isWide ? 4 : 2;

                    return GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: count,
                      crossAxisSpacing: OrbitSpacing.md,
                      mainAxisSpacing: OrbitSpacing.md,
                      childAspectRatio: 2.2,
                      children: [
                        _buildRoiCard(
                          title: 'Annual Capacity Value Released',
                          value:
                              'RM ${vm.annualCapacityValueReleased.toStringAsFixed(0)}',
                          subtitle:
                              '${vm.totalHoursReleasedPerYear.toStringAsFixed(0)} hrs unlocked / yr',
                          badgeLabel: 'Capacity Value',
                          variant: OrbitBadgeVariant.secondary,
                          accentColor: OrbitColors.tealIlluminate,
                        ),
                        _buildRoiCard(
                          title: 'Net Annual Operational Value',
                          value:
                              'RM ${vm.netAnnualCapacityValue.toStringAsFixed(0)}',
                          subtitle:
                              'After RM ${vm.annualMaintenanceCost.toStringAsFixed(0)}/yr ops cost',
                          badgeLabel: vm.netAnnualCapacityValue >= 0
                              ? 'Net Positive'
                              : 'Net Deficit',
                          variant: vm.netAnnualCapacityValue >= 0
                              ? OrbitBadgeVariant.success
                              : OrbitBadgeVariant.critical,
                          accentColor: vm.netAnnualCapacityValue >= 0
                              ? OrbitColors.lime
                              : OrbitColors.critical,
                        ),
                        _buildRoiCard(
                          title: 'Estimated Payback Period',
                          value: paybackText,
                          subtitle:
                              'Recovering RM ${vm.developmentCost.toStringAsFixed(0)} dev cost',
                          badgeLabel: 'Capital Recovery',
                          variant: OrbitBadgeVariant.primary,
                          accentColor: OrbitColors.blueHorizon,
                        ),
                        _buildRoiCard(
                          title: '3-Year Benefit-Cost Ratio',
                          value:
                              '${vm.calculatedRoiMultiplier.toStringAsFixed(2)}x',
                          subtitle:
                              '3-Yr Net Value: RM ${vm.threeYearNetValue.toStringAsFixed(0)}',
                          badgeLabel:
                              '${vm.calculatedRoiPercentage >= 0 ? '+' : ''}${vm.calculatedRoiPercentage.toStringAsFixed(0)}% ROI',
                          variant: vm.calculatedRoiPercentage >= 0
                              ? OrbitBadgeVariant.success
                              : OrbitBadgeVariant.critical,
                          accentColor: vm.calculatedRoiPercentage >= 0
                              ? OrbitColors.lime
                              : OrbitColors.critical,
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: OrbitSpacing.lg),

                // Transparent Financial Assumptions Summary
                Container(
                  padding: const EdgeInsets.all(OrbitSpacing.md),
                  decoration: BoxDecoration(
                    color: OrbitColors.surfaceSubdued,
                    borderRadius: OrbitSpacing.borderRadiusMd,
                    border: Border.all(color: OrbitColors.border, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: OrbitSpacing.md,
                        runSpacing: OrbitSpacing.xs,
                        children: [
                          Text(
                            'TRANSPARENT RECONCILIATION SUMMARY (3-YEAR HORIZON)',
                            style: OrbitTypography.tableHeader(),
                          ),
                          Text(
                            'Illustrative Prototype Assumptions — Not Approved OUM Financial Figures',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: OrbitColors.textMuted,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: OrbitSpacing.sm),
                      Wrap(
                        spacing: OrbitSpacing.xl,
                        runSpacing: OrbitSpacing.xs,
                        children: [
                          _buildSummaryItem(
                              'One-Time Dev Investment',
                              'RM ${vm.developmentCost.toStringAsFixed(0)}'),
                          _buildSummaryItem(
                              'Annual Operating & Cloud Cost',
                              'RM ${vm.annualMaintenanceCost.toStringAsFixed(0)} / yr'),
                          _buildSummaryItem(
                              '3-Year Total Cost of Ownership',
                              'RM ${vm.threeYearTotalCost.toStringAsFixed(0)}'),
                          _buildSummaryItem(
                              '3-Year Total Capacity Value',
                              'RM ${vm.threeYearTotalCapacityValue.toStringAsFixed(0)}'),
                          _buildSummaryItem(
                              '3-Year Net Operational Benefit',
                              'RM ${vm.threeYearNetValue.toStringAsFixed(0)}'),
                        ],
                      ),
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

  Widget _buildValueBadge(String label, String desc) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 5),
            width: 5,
            height: 5,
            decoration: const BoxDecoration(
              color: OrbitColors.blueHorizon,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: RichText(
              text: TextSpan(
                text: '$label: ',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: OrbitColors.textPrimary,
                ),
                children: [
                  TextSpan(
                    text: desc,
                    style: const TextStyle(
                      fontWeight: FontWeight.normal,
                      color: OrbitColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: OrbitColors.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            color: OrbitColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildRoiCard({
    required String title,
    required String value,
    required String subtitle,
    required String badgeLabel,
    required OrbitBadgeVariant variant,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: OrbitTypography.bodySmall(
                    color: OrbitColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              OrbitBadge(label: badgeLabel, variant: variant),
            ],
          ),
          Text(
            value,
            style: OrbitTypography.kpiValue(
              fontSize: 20,
              color: OrbitColors.textPrimary,
            ),
          ),
          Text(
            subtitle,
            style: OrbitTypography.bodySmall(
              color: OrbitColors.textMuted,
            ).copyWith(fontSize: 11),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
