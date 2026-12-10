import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/budget_models.dart';
import '../state/budget_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/budget_charts_carousel.dart';

/// Dedicated Charts page displaying large, clear `fl_chart` visualizations:
/// - Carousel with big Week Usage (`PieChart`) & Spend Across Weeks (`BarChart`)
/// - Big Spending by Purpose (`BarChart`) + daily totals breakdown
class ChartsPage extends StatelessWidget {
  const ChartsPage({super.key, required this.controller});

  final BudgetController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final week = controller.currentWeek;
        final pastWeeks = controller.pastWeeks;

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/images/main_bg.jpg',
                fit: BoxFit.cover,
                alignment: Alignment.center,
              ),
              ColoredBox(color: AppColors.bgOverlay),
              SafeArea(
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(24, 14, 24, 112),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          _buildHeader(week),
                          const SizedBox(height: 20),
                          if (week == null)
                            Padding(
                              padding: const EdgeInsets.only(top: 64),
                              child: Text(
                                'Start a week on Home to view charts',
                                style: TextStyle(
                                  fontSize: 15,
                                  color: AppColors.textMuted.withValues(
                                    alpha: 0.9,
                                  ),
                                ),
                              ),
                            )
                          else ...[
                            BudgetChartsCarousel(
                              currentWeek: week,
                              pastWeeks: pastWeeks,
                            ),
                            const SizedBox(height: 24),
                            _buildHairline(),
                            const SizedBox(height: 28),
                            _buildPurposeBarChart(week),
                            const SizedBox(height: 32),
                            _buildDailyBarList(week),
                          ],
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(BudgetWeek? week) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        const Text(
          'CHARTS',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.8,
            color: AppColors.primary,
          ),
        ),
        if (week != null) ...[
          const SizedBox(width: 10),
          Text(
            BudgetFormatters.weekRange(week.startedAt, week.endedAt),
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPurposeBarChart(BudgetWeek week) {
    final summaries = week.purposeSummaries;
    if (summaries.isEmpty) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'BY PURPOSE',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
              color: AppColors.textMuted,
            ),
          ),
          SizedBox(height: 12),
          Text(
            'No expenses yet',
            style: TextStyle(fontSize: 14, color: AppColors.textMuted),
          ),
        ],
      );
    }

    final maxSpent = summaries.fold<double>(
      0,
      (m, s) => math.max(m, s.total),
    );
    final maxY = maxSpent > 0 ? maxSpent * 1.18 : 100.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'BY PURPOSE',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 220,
          child: BarChart(
            BarChartData(
              maxY: maxY,
              minY: 0,
              alignment: BarChartAlignment.spaceAround,
              borderData: FlBorderData(show: false),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: maxY / 3,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: AppColors.hairline.withValues(alpha: 0.16),
                  strokeWidth: 1,
                ),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 42,
                    interval: maxY / 3,
                    getTitlesWidget: (value, meta) {
                      if (value == 0) return const SizedBox.shrink();
                      return SideTitleWidget(
                        meta: meta,
                        child: Text(
                          _compact(value),
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= summaries.length) {
                        return const SizedBox.shrink();
                      }
                      return SideTitleWidget(
                        meta: meta,
                        child: Text(
                          summaries[idx].purpose,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              barTouchData: BarTouchData(
                enabled: true,
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => AppColors.primaryHueTone(
                    opacity: 0.94,
                    saturation: 0.56,
                    lightness: 0.08,
                  ),
                  tooltipBorderRadius: BorderRadius.circular(10),
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final item = summaries[group.x];
                    return BarTooltipItem(
                      '${item.purpose}\n',
                      const TextStyle(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                      children: [
                        TextSpan(
                          text: BudgetFormatters.money(item.total),
                          style: TextStyle(
                            color: AppColors.secondaryBright,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              barGroups: List.generate(summaries.length, (i) {
                return BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: summaries[i].total,
                      width: summaries.length <= 3 ? 30 : 20,
                      color: i.isEven
                          ? AppColors.secondaryBright
                          : AppColors.primary,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(8),
                      ),
                    ),
                  ],
                );
              }),
            ),
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
          ),
        ),
        const SizedBox(height: 18),
        ...summaries.map((item) {
          final pct = (item.ratioOfSpent * 100).round();
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Icon(
                  ExpensePurposes.iconFor(item.purpose),
                  size: 16,
                  color: AppColors.secondaryBright,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.purpose,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  '${BudgetFormatters.money(item.total)} · $pct%',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondaryBright,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildDailyBarList(BudgetWeek week) {
    final days = week.dailySummaries;
    if (days.isEmpty) return const SizedBox.shrink();

    final maxDaily = days.fold<double>(
      0,
      (m, d) => d.total > m ? d.total : m,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'BY DAY',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 14),
        ...days.map((daySummary) {
          final ratio = maxDaily > 0
              ? (daySummary.total / maxDaily).clamp(0.0, 1.0)
              : 0.0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        BudgetFormatters.dayLabel(
                          daySummary.day,
                          now: controller.now,
                        ),
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      BudgetFormatters.money(daySummary.total),
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 5,
                    backgroundColor: AppColors.primaryHueTone(opacity: 0.18),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  String _compact(double val) {
    if (val >= 1000000) return '${(val / 1000000).toStringAsFixed(1)}M';
    if (val >= 1000) {
      final k = val / 1000;
      return k % 1 == 0 ? '${k.toInt()}k' : '${k.toStringAsFixed(1)}k';
    }
    return val.round().toString();
  }

  Widget _buildHairline() {
    return Divider(
      height: 1,
      thickness: 1,
      color: AppColors.primaryHueTone(
        opacity: 0.22,
        saturation: 0.60,
        lightness: 0.65,
      ),
    );
  }
}
