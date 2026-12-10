import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/budget_models.dart';
import '../state/budget_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Opens an overlay sheet on the same page to add or edit an expense.
Future<void> showExpenseSheet(
  BuildContext context, {
  required BudgetController controller,
  ExpenseEntry? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ExpenseSheet(controller: controller, existing: existing),
  );
}

/// Opens an overlay sheet to register initial weekly money, add extra money
/// mid-week, or edit an existing income entry.
Future<void> showIncomeSheet(
  BuildContext context, {
  required BudgetController controller,
  required bool isAddingExtra,
  IncomeEntry? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _IncomeSheet(
      controller: controller,
      isAddingExtra: isAddingExtra,
      existing: existing,
    ),
  );
}

/// Opens an overlay sheet to start a fresh week with optional carryover.
Future<void> showNewWeekSheet(
  BuildContext context, {
  required BudgetController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _NewWeekSheet(controller: controller),
  );
}

class _SheetScaffold extends StatelessWidget {
  const _SheetScaffold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Material(
      color: AppColors.sheetWash,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 14, 24, 24 + bottomInset),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.hairline,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OpenAmountField extends StatelessWidget {
  const _OpenAmountField({
    required this.controller,
    required this.label,
  });

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autofocus: true,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
      ],
      style: const TextStyle(
        fontSize: 38,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
        letterSpacing: -1.0,
      ),
      cursorColor: AppColors.primary,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textMuted,
        ),
        hintText: '0',
        hintStyle: TextStyle(
          fontSize: 38,
          fontWeight: FontWeight.w800,
          color: AppColors.textMuted.withValues(alpha: 0.40),
        ),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.hairline, width: 1.2),
        ),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
    );
  }
}

class _ExpenseSheet extends StatefulWidget {
  const _ExpenseSheet({required this.controller, this.existing});

  final BudgetController controller;
  final ExpenseEntry? existing;

  @override
  State<_ExpenseSheet> createState() => _ExpenseSheetState();
}

class _ExpenseSheetState extends State<_ExpenseSheet> {
  late final TextEditingController _amountController;
  late String _selectedPurpose;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _amountController = TextEditingController(
      text: existing != null ? _stripTrailingZeros(existing.amount) : '',
    );
    _selectedPurpose = existing?.purpose ?? ExpensePurposes.all.first;
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  String _stripTrailingZeros(double value) {
    return value % 1 == 0 ? value.toInt().toString() : value.toString();
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      setState(() => _errorText = 'Enter amount > 0');
      return;
    }

    final existing = widget.existing;
    if (existing != null) {
      await widget.controller.updateExpense(
        id: existing.id,
        amount: amount,
        purpose: _selectedPurpose,
      );
    } else {
      await widget.controller.addExpense(
        amount: amount,
        purpose: _selectedPurpose,
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null) return;
    await widget.controller.deleteExpense(existing.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    return _SheetScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isEditing ? 'Edit expense' : 'Add expense',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              if (isEditing)
                TextButton.icon(
                  onPressed: _delete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: AppColors.danger,
                  ),
                  label: const Text(
                    'Delete',
                    style: TextStyle(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          if (isEditing) ...[
            const SizedBox(height: 2),
            Text(
              BudgetFormatters.dateTime(
                widget.existing!.createdAt,
                now: widget.controller.now,
              ),
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
          const SizedBox(height: 12),
          _OpenAmountField(
            controller: _amountController,
            label: 'Amount',
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorText!,
              style: const TextStyle(color: AppColors.danger, fontSize: 12.5),
            ),
          ],
          const SizedBox(height: 22),
          const Text(
            'PURPOSE',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.3,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: ExpensePurposes.all.map((purpose) {
              final selected = purpose == _selectedPurpose;
              return GestureDetector(
                onTap: () => setState(() => _selectedPurpose = purpose),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.secondary.withValues(alpha: 0.90)
                        : AppColors.primaryHueTone(opacity: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        ExpensePurposes.iconFor(purpose),
                        size: 16,
                        color: selected
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        purpose,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 26),
          FilledButton(
            onPressed: _submit,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: const Color(0xFF071A02),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: const StadiumBorder(),
            ),
            child: Text(
              isEditing ? 'Save' : 'Deduct',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _IncomeSheet extends StatefulWidget {
  const _IncomeSheet({
    required this.controller,
    required this.isAddingExtra,
    this.existing,
  });

  final BudgetController controller;
  final bool isAddingExtra;
  final IncomeEntry? existing;

  @override
  State<_IncomeSheet> createState() => _IncomeSheetState();
}

class _IncomeSheetState extends State<_IncomeSheet> {
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _amountController = TextEditingController(
      text: existing != null
          ? (existing.amount % 1 == 0
                ? existing.amount.toInt().toString()
                : existing.amount.toString())
          : '',
    );
    _noteController = TextEditingController(
      text: existing?.label ?? (widget.isAddingExtra ? 'Extra' : 'Weekly'),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      setState(() => _errorText = 'Enter amount > 0');
      return;
    }

    final existing = widget.existing;
    if (existing != null) {
      await widget.controller.updateIncome(
        id: existing.id,
        amount: amount,
        label: _noteController.text,
      );
    } else if (widget.isAddingExtra) {
      await widget.controller.addExtraIncome(
        amount: amount,
        label: _noteController.text,
      );
    } else {
      await widget.controller.startNewWeek(initialAmount: amount);
    }

    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null) return;
    await widget.controller.deleteIncome(existing.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    final title = isEditing
        ? 'Edit income'
        : widget.isAddingExtra
        ? 'Add money'
        : 'Week budget';

    return _SheetScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              if (isEditing &&
                  (widget.controller.currentWeek?.incomes.length ?? 0) > 1)
                TextButton.icon(
                  onPressed: _delete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: AppColors.danger,
                  ),
                  label: const Text(
                    'Delete',
                    style: TextStyle(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          _OpenAmountField(
            controller: _amountController,
            label: 'Amount',
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorText!,
              style: const TextStyle(color: AppColors.danger, fontSize: 12.5),
            ),
          ],
          if (widget.isAddingExtra || isEditing) ...[
            const SizedBox(height: 18),
            TextField(
              controller: _noteController,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
              cursorColor: AppColors.primary,
              decoration: InputDecoration(
                labelText: 'Note',
                labelStyle: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textMuted,
                ),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: AppColors.hairline),
                ),
                focusedBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: AppColors.primary, width: 1.8),
                ),
              ),
            ),
          ],
          const SizedBox(height: 26),
          FilledButton(
            onPressed: _submit,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: const Color(0xFF071A02),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: const StadiumBorder(),
            ),
            child: Text(
              isEditing
                  ? 'Save'
                  : widget.isAddingExtra
                  ? 'Add'
                  : 'Start',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _NewWeekSheet extends StatefulWidget {
  const _NewWeekSheet({required this.controller});

  final BudgetController controller;

  @override
  State<_NewWeekSheet> createState() => _NewWeekSheetState();
}

class _NewWeekSheetState extends State<_NewWeekSheet> {
  final TextEditingController _amountController = TextEditingController();
  bool _carryOver = true;
  String? _errorText;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount < 0) {
      setState(() => _errorText = 'Enter valid amount');
      return;
    }
    final currentRemaining = widget.controller.currentWeek?.remaining ?? 0;
    if (amount == 0 && (!_carryOver || currentRemaining <= 0)) {
      setState(() => _errorText = 'Enter starting amount');
      return;
    }

    await widget.controller.startNewWeek(
      initialAmount: amount,
      carryOverLeftover: _carryOver,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.controller.currentWeek;
    final leftover = current?.remaining ?? 0;
    final canCarryOver = leftover > 0;

    return _SheetScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'New week',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          _OpenAmountField(
            controller: _amountController,
            label: 'Budget',
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorText!,
              style: const TextStyle(color: AppColors.danger, fontSize: 12.5),
            ),
          ],
          if (canCarryOver) ...[
            const SizedBox(height: 16),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _carryOver,
              activeThumbColor: AppColors.primary,
              activeTrackColor: AppColors.primary.withValues(alpha: 0.45),
              onChanged: (val) => setState(() => _carryOver = val),
              title: Text(
                'Carry over ${BudgetFormatters.money(leftover)}',
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
          const SizedBox(height: 22),
          FilledButton(
            onPressed: _submit,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.secondary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Start new week',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
