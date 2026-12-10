import 'dart:math' as math;
import 'package:carousel_slider/carousel_slider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/budget_models.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Full-size carousel using `carousel_slider` and `fl_chart` for the Charts page:
/// 1. Large Current Week usage donut (`PieChart`)
/// 2. Large Spend Across Weeks bar chart (`BarChart`)
class BudgetChartsCarousel extends StatefulWidget {
  const BudgetChartsCarousel({
    super.key,
    required this.currentWeek,
    required this.pastWeeks,
  });

  final BudgetWeek currentWeek;
  final List<BudgetWeek> pastWeeks;

  @override
  State<BudgetChartsCarousel> createState() => _BudgetChartsCarouselState();
}

class _BudgetChartsCarouselState extends State<BudgetChartsCarousel> {
  final CarouselSliderController _carouselController =
      CarouselSliderController();
  int _activeIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CarouselSlider(
          carouselController: _carouselController,
          options: CarouselOptions(
            height: 320,
            viewportFraction: 1.0,
            enableInfiniteScroll: false,
            enlargeCenterPage: false,
            onPageChanged: (index, _) {
              setState(() => _activeIndex = index);
            },
          ),
          items: [
            _WeekUsagePieSlide(week: widget.currentWeek),
            _SpendAcrossWeeksBarSlide(
              currentWeek: widget.currentWeek,
              pastWeeks: widget.pastWeeks,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _CarouselTabDot(
              label: 'Usage',
              active: _activeIndex == 0,
              onTap: () => _carouselController.animateToPage(0),
            ),
            const SizedBox(width: 24),
            _CarouselTabDot(
              label: 'Trend',
              active: _activeIndex == 1,
              onTap: () => _carouselController.animateToPage(1),
            ),
          ],
        ),
      ],
    );
  }
}

class _CarouselTabDot extends StatelessWidget {
  const _CarouselTabDot({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: active ? 22 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: active
                    ? AppColors.secondaryBright
                    : AppColors.textMuted.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? AppColors.textPrimary : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekUsagePieSlide extends StatelessWidget {
  const _WeekUsagePieSlide({required this.week});

  final BudgetWeek week;

  @override
  Widget build(BuildContext context) {
    final double received = week.totalReceived;
    final double spent = week.totalSpent;
    final double remaining = week.remaining;
    final bool isOver = week.isOverBudget;
    final double rawPercent = week.rawUsedPercent;

    final List<PieChartSectionData> sections;
    if (received <= 0 && spent <= 0) {
      sections = [
        PieChartSectionData(
          value: 1,
          color: AppColors.primary.withValues(alpha: 0.28),
          radius: 24,
          showTitle: false,
        ),
      ];
    } else if (isOver || remaining <= 0) {
      sections = [
        PieChartSectionData(
          value: spent > 0 ? spent : 1,
          color: isOver ? AppColors.danger : AppColors.secondary,
          radius: 28,
          showTitle: false,
        ),
      ];
    } else {
      sections = [
        if (spent > 0)
          PieChartSectionData(
            value: spent,
            color: AppColors.secondaryBright,
            radius: 28,
            showTitle: false,
          ),
        PieChartSectionData(
          value: remaining,
          color: AppColors.primary,
          radius: 22,
          showTitle: false,
        ),
      ];
    }

    return SizedBox.expand(
      child: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            PieChartData(
              startDegreeOffset: -90,
              sectionsSpace: spent > 0 && remaining > 0 ? 4 : 0,
              centerSpaceRadius: 84,
              borderData: FlBorderData(show: false),
              pieTouchData: PieTouchData(enabled: false),
              sections: sections,
            ),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${rawPercent.round()}%',
                style: TextStyle(
                  fontSize: 44,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.2,
                  color: isOver ? AppColors.danger : AppColors.textPrimary,
                ),
              ),
              Text(
                isOver ? 'over' : 'used',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: isOver
                      ? AppColors.danger
                      : AppColors.secondaryBright,
                ),
              ),
              if (received > 0) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ChartLegendDot(
                      color: AppColors.secondaryBright,
                      label: BudgetFormatters.money(spent),
                    ),
                    const SizedBox(width: 14),
                    _ChartLegendDot(
                      color: AppColors.primary,
                      label: BudgetFormatters.money(remaining),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _SpendAcrossWeeksBarSlide extends StatelessWidget {
  const _SpendAcrossWeeksBarSlide({
    required this.currentWeek,
    required this.pastWeeks,
  });

  final BudgetWeek currentWeek;
  final List<BudgetWeek> pastWeeks;

  static final DateFormat _shortDate = DateFormat('MMM d');

  @override
  Widget build(BuildContext context) {
    final allChronological = <BudgetWeek>[
      ...pastWeeks.reversed,
      currentWeek,
    ];
    final visibleWeeks = allChronological.length > 6
        ? allChronological.sublist(allChronological.length - 6)
        : allChronological;

    double maxVal = 0;
    for (final w in visibleWeeks) {
      maxVal = math.max(maxVal, math.max(w.totalSpent, w.totalReceived));
    }
    final double maxY = maxVal > 0 ? maxVal * 1.18 : 100.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 8, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'WEEKLY TREND',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                  color: AppColors.textMuted,
                ),
              ),
              const Spacer(),
              _ChartLegendDot(
                color: AppColors.secondaryBright,
                label: 'Spent',
              ),
              const SizedBox(width: 12),
              _ChartLegendDot(
                color: AppColors.primary.withValues(alpha: 0.45),
                label: 'Budget',
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: BarChart(
              BarChartData(
                maxY: maxY,
                minY: 0,
                alignment: BarChartAlignment.spaceAround,
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 4,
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
                      reservedSize: 44,
                      interval: maxY / 4,
                      getTitlesWidget: (value, meta) {
                        if (value == 0) return const SizedBox.shrink();
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            _compactMoney(value),
                            style: const TextStyle(
                              fontSize: 11,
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
                      reservedSize: 26,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= visibleWeeks.length) {
                          return const SizedBox.shrink();
                        }
                        final wk = visibleWeeks[idx];
                        final isCurrent = wk.id == currentWeek.id;
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            isCurrent ? 'Now' : _shortDate.format(wk.startedAt),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: isCurrent
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isCurrent
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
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
                      final wk = visibleWeeks[group.x];
                      return BarTooltipItem(
                        '${wk.id == currentWeek.id ? 'Now' : _shortDate.format(wk.startedAt)}\n',
                        const TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                        children: [
                          TextSpan(
                            text: BudgetFormatters.money(wk.totalSpent),
                            style: TextStyle(
                              color: AppColors.secondaryBright,
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                barGroups: List.generate(visibleWeeks.length, (index) {
                  final wk = visibleWeeks[index];
                  final isCurrent = wk.id == currentWeek.id;
                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: wk.totalSpent,
                        width: visibleWeeks.length <= 2 ? 34 : 22,
                        color: isCurrent
                            ? AppColors.secondaryBright
                            : AppColors.secondary,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(8),
                        ),
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: wk.totalReceived,
                          color: AppColors.primary.withValues(alpha: 0.20),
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
        ],
      ),
    );
  }

  String _compactMoney(double val) {
    if (val >= 1000000) {
      return '${(val / 1000000).toStringAsFixed(1)}M';
    }
    if (val >= 1000) {
      final k = val / 1000;
      return k % 1 == 0 ? '${k.toInt()}k' : '${k.toStringAsFixed(1)}k';
    }
    return val.round().toString();
  }
}

class _ChartLegendDot extends StatelessWidget {
  const _ChartLegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}
