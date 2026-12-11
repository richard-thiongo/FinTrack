import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/budget_models.dart';
import '../services/odometer_audio.dart';
import '../state/budget_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/budget_sheets.dart';
import '../widgets/meter_number.dart';

/// Home page: hero rolling meter-board balance with privacy blur toggle,
/// metrics strip, expandable income entries, swipe-to-reveal delete expense
/// rows, and side circular `+` add-expense button.
class WeeklyBudgetPage extends StatefulWidget {
  const WeeklyBudgetPage({super.key, required this.controller});

  final BudgetController controller;

  @override
  State<WeeklyBudgetPage> createState() => _WeeklyBudgetPageState();
}

class _WeeklyBudgetPageState extends State<WeeklyBudgetPage> {
  final TextEditingController _firstWeekController = TextEditingController();
  bool _showIncomeBreakdown = false;
  String? _firstWeekError;
  String? _openSwipeExpenseId;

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
        IconButton(
          key: const Key('toggle_audio_mute'),
          tooltip: OdometerAudioPlayer.instance.isMuted
              ? 'Unmute meter sound'
              : 'Mute meter sound',
          visualDensity: VisualDensity.compact,
          onPressed: () {
            setState(() => OdometerAudioPlayer.instance.toggleMuted());
          },
          icon: Icon(
            OdometerAudioPlayer.instance.isMuted
                ? Icons.volume_off_outlined
                : Icons.volume_up_outlined,
            size: 18,
            color: AppColors.textMuted,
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
    final bool isHidden = widget.controller.hideRemainingBalance;
    final double todaySpent = week.spentToday(widget.controller.now);

    final Widget meterWidget = MeterNumber(
      value: isOver ? week.remaining.abs() : week.remaining,
      boxed: true,
      playAudio: true,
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
    );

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
            const SizedBox(width: 8),
            GestureDetector(
              key: const Key('toggle_remaining_blur'),
              behavior: HitTestBehavior.opaque,
              onTap: widget.controller.toggleRemainingVisibility,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  isHidden
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 17,
                  color: AppColors.textSecondary,
                ),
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
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: isHidden ? widget.controller.toggleRemainingVisibility : null,
          child: ClipRect(
            child: ImageFiltered(
              enabled: isHidden,
              imageFilter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: meterWidget,
            ),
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
    final bool isOpen = _openSwipeExpenseId == entry.id;
    return _SwipeableExpenseRow(
      key: ValueKey<String>(entry.id),
      entry: entry,
      now: widget.controller.now,
      isOpen: isOpen,
      onOpenChanged: (open) {
        setState(() {
          _openSwipeExpenseId = open ? entry.id : null;
        });
      },
      onTapRow: () {
        if (isOpen) {
          setState(() => _openSwipeExpenseId = null);
          return;
        }
        showExpenseSheet(
          context,
          controller: widget.controller,
          existing: entry,
        );
      },
      onTapDelete: () {
        setState(() => _openSwipeExpenseId = null);
        widget.controller.deleteExpense(entry.id);
      },
      divider: _buildHairline(opacity: 0.14),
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

/// Swipe-left reveals a Delete icon button; the expense is only deleted when
/// the user explicitly taps the revealed Delete icon.
class _SwipeableExpenseRow extends StatefulWidget {
  const _SwipeableExpenseRow({
    super.key,
    required this.entry,
    required this.now,
    required this.isOpen,
    required this.onOpenChanged,
    required this.onTapRow,
    required this.onTapDelete,
    required this.divider,
  });

  final ExpenseEntry entry;
  final DateTime now;
  final bool isOpen;
  final ValueChanged<bool> onOpenChanged;
  final VoidCallback onTapRow;
  final VoidCallback onTapDelete;
  final Widget divider;

  @override
  State<_SwipeableExpenseRow> createState() => _SwipeableExpenseRowState();
}

class _SwipeableExpenseRowState extends State<_SwipeableExpenseRow> {
  static const double _actionWidth = 68.0;
  double _dragOffset = 0.0;
  bool _dragging = false;

  @override
  void didUpdateWidget(covariant _SwipeableExpenseRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_dragging && oldWidget.isOpen != widget.isOpen) {
      _dragOffset = widget.isOpen ? -_actionWidth : 0.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final double currentOffset = _dragging
        ? _dragOffset
        : (widget.isOpen ? -_actionWidth : 0.0);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (_) {
        _dragging = true;
        _dragOffset = widget.isOpen ? -_actionWidth : 0.0;
      },
      onHorizontalDragUpdate: (details) {
        setState(() {
          _dragOffset = (_dragOffset + details.delta.dx).clamp(
            -_actionWidth,
            0.0,
          );
        });
      },
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0.0;
        final shouldOpen = velocity < -200 || _dragOffset < -_actionWidth * 0.42;
        setState(() {
          _dragging = false;
          _dragOffset = shouldOpen ? -_actionWidth : 0.0;
        });
        widget.onOpenChanged(shouldOpen);
      },
      child: Column(
        children: [
          Stack(
            alignment: Alignment.centerRight,
            children: [
              // Revealed Delete icon on the right side (only visible & tappable when swiped)
              Positioned.fill(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: IgnorePointer(
                    ignoring: !widget.isOpen,
                    child: Opacity(
                      opacity: (-currentOffset / _actionWidth).clamp(0.0, 1.0),
                      child: SizedBox(
                        width: _actionWidth,
                        child: Center(
                          child: IconButton(
                            key: Key('delete_expense_${widget.entry.id}'),
                            tooltip: 'Delete expense',
                            onPressed: widget.onTapDelete,
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.danger,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Foreground expense row sliding smoothly
              AnimatedContainer(
                duration: _dragging
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                transform: Matrix4.translationValues(currentOffset, 0, 0),
                color: Colors.transparent,
                child: InkWell(
                  onTap: widget.onTapRow,
                  splashColor: AppColors.primary.withValues(alpha: 0.14),
                  highlightColor: AppColors.primary.withValues(alpha: 0.08),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Row(
                      children: [
                        Icon(
                          ExpensePurposes.iconFor(widget.entry.purpose),
                          size: 20,
                          color: AppColors.secondaryBright,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.entry.purpose,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                BudgetFormatters.dateTime(
                                  widget.entry.createdAt,
                                  now: widget.now,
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
                          '-${BudgetFormatters.money(widget.entry.amount)}',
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
                ),
              ),
            ],
          ),
          widget.divider,
        ],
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
