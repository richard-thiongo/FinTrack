import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/budget_models.dart';
import '../state/budget_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Dedicated History page showing a 12-month weekly spending graph for the
/// selected year and preserving all previous years without deletion.
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key, required this.controller});

  final BudgetController controller;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  int? _selectedYear;
  final Set<String> _expandedWeekIds = <String>{};

  static const List<String> _monthNames = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final years = widget.controller.availableYears;
        final int activeYear =
            (_selectedYear != null && years.contains(_selectedYear))
            ? _selectedYear!
            : years.first;
        final List<BudgetWeek> yearWeeks = widget.controller.weeksForYear(
          activeYear,
        );
        final int yearIndex = years.indexOf(activeYear);

        final double yearReceived = yearWeeks.fold<double>(
          0,
          (s, w) => s + w.totalReceived,
        );
        final double yearSpent = yearWeeks.fold<double>(
          0,
          (s, w) => s + w.totalSpent,
        );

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
                      padding: const EdgeInsets.fromLTRB(24, 14, 24, 118),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          _buildHeader(
                            activeYear: activeYear,
                            canGoNewer: yearIndex > 0,
                            canGoOlder: yearIndex < years.length - 1,
                            onSelectNewer: () => setState(
                              () => _selectedYear = years[yearIndex - 1],
                            ),
                            onSelectOlder: () => setState(
                              () => _selectedYear = years[yearIndex + 1],
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildYearSummaryStrip(
                            weekCount: yearWeeks.length,
                            received: yearReceived,
                            spent: yearSpent,
                          ),
                          const SizedBox(height: 22),
                          _buildAllMonthsChart(activeYear, yearWeeks),
                          const SizedBox(height: 28),
                          _buildHairline(),
                          const SizedBox(height: 24),
                          _buildYearWeeksList(yearWeeks),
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

  Widget _buildHeader({
    required int activeYear,
    required bool canGoNewer,
    required bool canGoOlder,
    required VoidCallback onSelectNewer,
    required VoidCallback onSelectOlder,
  }) {
    return Row(
      children: [
        const Text(
          'HISTORY',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.8,
            color: AppColors.primary,
          ),
        ),
        const Spacer(),
        IconButton(
          key: const Key('history_prev_year'),
          onPressed: canGoOlder ? onSelectOlder : null,
          icon: Icon(
            Icons.chevron_left_rounded,
            color: canGoOlder
                ? AppColors.textPrimary
                : AppColors.textMuted.withValues(alpha: 0.35),
          ),
        ),
        Text(
          '$activeYear',
          key: const Key('history_active_year'),
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        IconButton(
          key: const Key('history_next_year'),
          onPressed: canGoNewer ? onSelectNewer : null,
          icon: Icon(
            Icons.chevron_right_rounded,
            color: canGoNewer
                ? AppColors.textPrimary
                : AppColors.textMuted.withValues(alpha: 0.35),
          ),
        ),
      ],
    );
  }

  Widget _buildYearSummaryStrip({
    required int weekCount,
    required double received,
    required double spent,
  }) {
    return Row(
      children: [
        Text(
          '$weekCount ${weekCount == 1 ? 'week' : 'weeks'}',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
        const Spacer(),
        Text(
          '${BudgetFormatters.money(received)} in · ${BudgetFormatters.money(spent)} out',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.secondaryBright,
          ),
        ),
      ],
    );
  }

  Widget _buildAllMonthsChart(int year, List<BudgetWeek> yearWeeks) {
    // Group chronological weeks by month index 0..11 (Jan..Dec).
    final List<List<BudgetWeek>> byMonth = List.generate(
      12,
      (_) => <BudgetWeek>[],
    );
    for (final wk in yearWeeks) {
      byMonth[wk.startedAt.month - 1].add(wk);
    }

    double maxVal = 0;
    for (final wk in yearWeeks) {
      maxVal = math.max(maxVal, math.max(wk.totalSpent, wk.totalReceived));
    }
    final double maxY = maxVal > 0 ? maxVal * 1.18 : 100.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '$year WEEKLY SPEND (JAN–DEC)',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
                color: AppColors.textMuted,
              ),
            ),
            const Spacer(),
            _LegendDot(color: AppColors.secondaryBright, label: 'Spent'),
            const SizedBox(width: 12),
            _LegendDot(
              color: AppColors.primary.withValues(alpha: 0.45),
              label: 'Budget',
            ),
          ],
        ),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: SizedBox(
            width: 740,
            height: 240,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                minY: 0,
                alignment: BarChartAlignment.spaceBetween,
                groupsSpace: 14,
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
                      reservedSize: 44,
                      interval: maxY / 3,
                      getTitlesWidget: (value, meta) {
                        if (value == 0) return const SizedBox.shrink();
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            _compactMoney(value),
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
                      reservedSize: 26,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= 12) {
                          return const SizedBox.shrink();
                        }
                        final hasData = byMonth[idx].isNotEmpty;
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            _monthNames[idx],
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: hasData
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: hasData
                                  ? AppColors.textPrimary
                                  : AppColors.textMuted.withValues(alpha: 0.55),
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
                      final monthWeeks = byMonth[group.x];
                      if (monthWeeks.isEmpty || rodIndex >= monthWeeks.length) {
                        return null;
                      }
                      final wk = monthWeeks[rodIndex];
                      return BarTooltipItem(
                        '${BudgetFormatters.weekRange(wk.startedAt, wk.endedAt)}\n',
                        const TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                        children: [
                          TextSpan(
                            text: 'Spent ${BudgetFormatters.money(wk.totalSpent)}',
                            style: TextStyle(
                              color: AppColors.secondaryBright,
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                barGroups: List.generate(12, (monthIdx) {
                  final weeksInMonth = byMonth[monthIdx];
                  if (weeksInMonth.isEmpty) {
                    return BarChartGroupData(
                      x: monthIdx,
                      barRods: [
                        BarChartRodData(
                          toY: 0,
                          width: 12,
                          color: AppColors.hairline.withValues(alpha: 0.12),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      ],
                    );
                  }
                  return BarChartGroupData(
                    x: monthIdx,
                    barsSpace: 4,
                    barRods: weeksInMonth.map((wk) {
                      final isActive =
                          widget.controller.currentWeek?.id == wk.id;
                      return BarChartRodData(
                        toY: wk.totalSpent,
                        width: weeksInMonth.length > 3 ? 8 : 11,
                        color: isActive
                            ? AppColors.primary
                            : AppColors.secondaryBright,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(5),
                        ),
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: wk.totalReceived,
                          color: AppColors.primary.withValues(alpha: 0.18),
                        ),
                      );
                    }).toList(),
                  );
                }),
              ),
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutCubic,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildYearWeeksList(List<BudgetWeek> yearWeeks) {
    final newestFirst = yearWeeks.reversed.toList();
    if (newestFirst.isEmpty) {
      return const Text(
        'No weeks recorded for this year',
        style: TextStyle(fontSize: 14, color: AppColors.textMuted),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'WEEKS',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 12),
        ...newestFirst.map((wk) {
          final isExpanded = _expandedWeekIds.contains(wk.id);
          final isCurrent = widget.controller.currentWeek?.id == wk.id;
          final leftover = wk.remaining;

          return Column(
            children: [
              InkWell(
                onTap: () {
                  setState(() {
                    if (isExpanded) {
                      _expandedWeekIds.remove(wk.id);
                    } else {
                      _expandedWeekIds.add(wk.id);
                    }
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  BudgetFormatters.weekRange(
                                    wk.startedAt,
                                    wk.endedAt,
                                  ),
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                if (isCurrent) ...[
                                  const SizedBox(width: 8),
                                  const Text(
                                    'ACTIVE',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.0,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${BudgetFormatters.money(wk.totalReceived)} in · ${BudgetFormatters.money(wk.totalSpent)} out',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            BudgetFormatters.money(leftover),
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: leftover < 0
                                  ? AppColors.danger
                                  : AppColors.primary,
                            ),
                          ),
                          const Text(
                            'left',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        isExpanded
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: !isExpanded
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(left: 8, bottom: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (wk.purposeSummaries.isNotEmpty) ...[
                              Wrap(
                                spacing: 14,
                                runSpacing: 6,
                                children: wk.purposeSummaries.map((p) {
                                  return Text(
                                    '${p.purpose}: ${BudgetFormatters.money(p.total)}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary,
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 8),
                            ],
                            if (wk.expenses.isEmpty)
                              const Text(
                                'No expenses',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textMuted,
                                ),
                              )
                            else
                              ...wk.expensesNewestFirst.map(
                                (exp) => Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${exp.purpose} · ${BudgetFormatters.dateTime(exp.createdAt, now: widget.controller.now)}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '-${BudgetFormatters.money(exp.amount)}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
              ),
              _buildHairline(opacity: 0.14),
            ],
          );
        }),
      ],
    );
  }

  String _compactMoney(double val) {
    if (val >= 1000000) return '${(val / 1000000).toStringAsFixed(1)}M';
    if (val >= 1000) {
      final k = val / 1000;
      return k % 1 == 0 ? '${k.toInt()}k' : '${k.toStringAsFixed(1)}k';
    }
    return val.round().toString();
  }

  Widget _buildHairline({double opacity = 0.22}) {
    return Divider(
      height: 1,
      thickness: 1,
      color: AppColors.primaryHueTone(
        opacity: opacity,
        saturation: 0.60,
        lightness: 0.65,
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}
