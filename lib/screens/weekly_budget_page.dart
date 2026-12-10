import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/budget_models.dart';
import '../state/budget_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/budget_sheets.dart';
import '../widgets/meter_number.dart';

/// Single scrollable page with clear typography hierarchy, generous spacing,
/// minimal text, zero navigation, and no boxed containers.
class WeeklyBudgetPage extends StatefulWidget {
  const WeeklyBudgetPage({super.key, required this.controller});

  final BudgetController controller;

  @override
  State<WeeklyBudgetPage> createState() => _WeeklyBudgetPageState();
}

class _WeeklyBudgetPageState extends State<WeeklyBudgetPage> {
  final TextEditingController _firstWeekController = TextEditingController();
  bool _showIncomeBreakdown = false;
  final Set<String> _expandedPastWeekIds = <String>{};
  String? _firstWeekError;

  @override
  void dispose() {
    _firstWeekController.dispose();
    super.dispose();
  }

  Future<void> _submitFirstWeek() async {
    final amount = double.tryParse(_firstWeekController.text.trim());
    if (amount == null || amount <= 0) {
      setState(() => _firstWeekError = 'Enter amount > 0');
      return;
    }
    setState(() => _firstWeekError = null);
    FocusScope.of(context).unfocus();
    await widget.controller.startNewWeek(initialAmount: amount);
    _firstWeekController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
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
                child: controller.isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      )
                    : CustomScrollView(
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(24, 12, 24, 184),
                            sliver: SliverList(
                              delegate: SliverChildListDelegate([
                                _buildHeader(context, week),
                                const SizedBox(height: 20),
                                if (week == null)
                                  _buildFirstWeekSetup(context)
                                else ...[
                                  _buildHeroBalance(context, week),
                                  const SizedBox(height: 14),
                                  _buildIncomeBreakdownToggle(context, week),
                                  const SizedBox(height: 10),
                                  _buildHairline(),
                                  const SizedBox(height: 26),
                                  _buildExpensesSection(context, week),
                                ],
                                if (pastWeeks.isNotEmpty) ...[
                                  const SizedBox(height: 34),
                                  _buildHairline(),
                                  const SizedBox(height: 30),
                                  _buildPastWeeksSection(context, pastWeeks),
                                ],
                              ]),
                            ),
                          ),
                        ],
                      ),
              ),
              if (!controller.isLoading && week != null)
                Positioned(
                  right: 22,
                  bottom: 96,
                  child: _buildFloatingAddExpenseButton(context),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, BudgetWeek? week) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Text(
                'FINTRACK',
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
          ),
        ),
        if (week != null)
          TextButton.icon(
            onPressed: () =>
                showNewWeekSheet(context, controller: widget.controller),
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: AppColors.secondary.withValues(alpha: 0.90),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: const StadiumBorder(),
            ),
            icon: const Icon(Icons.autorenew_rounded, size: 15),
            label: const Text(
              'New week',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
      ],
    );
  }

  Widget _buildFirstWeekSetup(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 32, bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Week budget',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 28),
          TextField(
            controller: _firstWeekController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            style: const TextStyle(
              fontSize: 46,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -1.4,
            ),
            cursorColor: AppColors.primary,
            decoration: InputDecoration(
              labelText: 'Amount received',
              labelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
              hintText: '5000',
              hintStyle: TextStyle(
                fontSize: 46,
                fontWeight: FontWeight.w800,
                color: AppColors.textMuted.withValues(alpha: 0.35),
              ),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.hairline, width: 1.4),
              ),
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.primary, width: 2.2),
              ),
            ),
            onSubmitted: (_) => _submitFirstWeek(),
          ),
          if (_firstWeekError != null) ...[
            const SizedBox(height: 8),
            Text(
              _firstWeekError!,
              style: const TextStyle(color: AppColors.danger, fontSize: 12.5),
            ),
          ],
          const SizedBox(height: 30),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _submitFirstWeek,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: const Color(0xFF071A02),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Start week',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBalance(BuildContext context, BudgetWeek week) {
    final bool isOver = week.isOverBudget;
    final double todaySpent = week.spentToday(widget.controller.now);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              isOver ? 'OVER' : 'LEFT',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.6,
                color: isOver ? AppColors.danger : AppColors.textMuted,
              ),
            ),
            const Spacer(),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => showIncomeSheet(
                context,
                controller: widget.controller,
                isAddingExtra: true,
              ),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_circle_outline_rounded,
                      size: 15,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Add money',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        MeterNumber(
          value: isOver ? week.remaining.abs() : week.remaining,
          boxed: true,
          tileColor: Colors.black.withValues(alpha: 0.46),
          tileHeight: 66,
          digitTileWidth: 42,
          symbolTileWidth: 20,
          tileSpacing: 5,
          tileRadius: 10,
          style: TextStyle(
            fontSize: 44,
            fontWeight: FontWeight.w800,
            color: isOver ? AppColors.danger : AppColors.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 22),
        IntrinsicHeight(
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(
                    () => _showIncomeBreakdown = !_showIncomeBreakdown,
                  ),
                  child: _MetricReadout(
                    label: 'Received',
                    value: week.totalReceived,
                    accentColor: AppColors.primary,
                    trailingIcon: _showIncomeBreakdown
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                  ),
                ),
              ),
              VerticalDivider(width: 24, thickness: 1, color: AppColors.hairline),
              Expanded(
                child: _MetricReadout(
                  label: 'Spent',
                  value: week.totalSpent,
                  accentColor: AppColors.secondaryBright,
                ),
              ),
              VerticalDivider(width: 24, thickness: 1, color: AppColors.hairline),
              Expanded(
                child: _MetricReadout(
                  label: 'Today',
                  value: todaySpent,
                  accentColor: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildIncomeBreakdownToggle(BuildContext context, BudgetWeek week) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: !_showIncomeBreakdown
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHairline(),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Text(
                      'RECEIVED',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => showIncomeSheet(
                        context,
                        controller: widget.controller,
                        isAddingExtra: true,
                      ),
                      child: const Text(
                        '+ Add',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...week.incomes.map((inc) {
                  return InkWell(
                    onTap: () => showIncomeSheet(
                      context,
                      controller: widget.controller,
                      isAddingExtra: false,
                      existing: inc,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          Icon(
                            inc.isCarryover
                                ? Icons.redo_rounded
                                : Icons.south_west_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              inc.label,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            '+${BudgetFormatters.money(inc.amount)}',
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.edit_outlined,
                            size: 14,
                            color: AppColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 10),
                _buildHairline(),
                const SizedBox(height: 12),
              ],
            ),
    );
  }

  Widget _buildExpensesSection(BuildContext context, BudgetWeek week) {
    final now = widget.controller.now;
    final todayList = week.expensesForToday(now);
    final earlierList = week.expensesEarlierThisWeek(now);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'EXPENSES',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
                color: AppColors.textMuted,
              ),
            ),
            const Spacer(),
            if (week.expenses.isNotEmpty)
              Text(
                '${week.expenses.length}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (week.expenses.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'No expenses yet',
              style: TextStyle(
                fontSize: 14.5,
                color: AppColors.textMuted.withValues(alpha: 0.85),
              ),
            ),
          )
        else ...[
          if (todayList.isNotEmpty) ...[
            _SubGroupLabel(
              title: 'Today',
              total: BudgetFormatters.money(week.spentToday(now)),
            ),
            const SizedBox(height: 4),
            ...todayList.map((e) => _buildExpenseRow(context, e)),
          ],
          if (earlierList.isNotEmpty) ...[
            if (todayList.isNotEmpty) const SizedBox(height: 18),
            _SubGroupLabel(
              title: 'Earlier',
              total: BudgetFormatters.money(
                earlierList.fold<double>(0, (s, e) => s + e.amount),
              ),
            ),
            const SizedBox(height: 4),
            ...earlierList.map((e) => _buildExpenseRow(context, e)),
          ],
        ],
      ],
    );
  }

  Widget _buildExpenseRow(BuildContext context, ExpenseEntry entry) {
    return Dismissible(
      key: ValueKey<String>(entry.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        color: AppColors.danger.withValues(alpha: 0.25),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: AppColors.danger,
        ),
      ),
      onDismissed: (_) => widget.controller.deleteExpense(entry.id),
      child: InkWell(
        onTap: () => showExpenseSheet(
          context,
          controller: widget.controller,
          existing: entry,
        ),
        splashColor: AppColors.primary.withValues(alpha: 0.14),
        highlightColor: AppColors.primary.withValues(alpha: 0.08),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  Icon(
                    ExpensePurposes.iconFor(entry.purpose),
                    size: 20,
                    color: AppColors.secondaryBright,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.purpose,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          BudgetFormatters.dateTime(
                            entry.createdAt,
                            now: widget.controller.now,
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '-${BudgetFormatters.money(entry.amount)}',
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
            _buildHairline(opacity: 0.14),
          ],
        ),
      ),
    );
  }

  Widget _buildPastWeeksSection(
    BuildContext context,
    List<BudgetWeek> pastWeeks,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'HISTORY',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
                color: AppColors.textMuted,
              ),
            ),
            const Spacer(),
            Text(
              '${pastWeeks.length}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...pastWeeks.map((wk) {
          final isExpanded = _expandedPastWeekIds.contains(wk.id);
          final leftover = wk.remaining;
          return Column(
            children: [
              InkWell(
                onTap: () {
                  setState(() {
                    if (isExpanded) {
                      _expandedPastWeekIds.remove(wk.id);
                    } else {
                      _expandedPastWeekIds.add(wk.id);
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

  Widget _buildFloatingAddExpenseButton(BuildContext context) {
    return SafeArea(
      top: false,
      child: Tooltip(
        message: 'Add expense',
        child: ElevatedButton(
          key: const Key('add_expense_fab'),
          onPressed: () =>
              showExpenseSheet(context, controller: widget.controller),
          style: ElevatedButton.styleFrom(
            shape: const CircleBorder(),
            fixedSize: const Size(60, 60),
            padding: EdgeInsets.zero,
            backgroundColor: AppColors.primaryHueTone(
              opacity: 0.94,
              saturation: 0.72,
              lightness: 0.20,
            ),
            foregroundColor: AppColors.primary,
            elevation: 10,
            shadowColor: Colors.black.withValues(alpha: 0.55),
          ),
          child: const Icon(Icons.add_rounded, size: 30),
        ),
      ),
    );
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

class _MetricReadout extends StatelessWidget {
  const _MetricReadout({
    required this.label,
    required this.value,
    required this.accentColor,
    this.trailingIcon,
  });

  final String label;
  final double value;
  final Color accentColor;
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ),
            if (trailingIcon != null) ...[
              const SizedBox(width: 2),
              Icon(trailingIcon, size: 14, color: AppColors.textMuted),
            ],
          ],
        ),
        const SizedBox(height: 4),
        MeterNumber(
          value: value,
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: accentColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _SubGroupLabel extends StatelessWidget {
  const _SubGroupLabel({required this.title, required this.total});

  final String title;
  final String total;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.secondaryBright,
            ),
          ),
          const Spacer(),
          Text(
            total,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
