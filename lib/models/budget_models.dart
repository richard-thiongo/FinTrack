import 'package:flutter/material.dart';

/// Predetermined expense purposes supported by the app.
class ExpensePurposes {
  ExpensePurposes._();

  static const List<String> all = <String>[
    'Food',
    'Transport',
    'Airtime',
    'Clothes',
    'Rent',
    'Others',
  ];

  static IconData iconFor(String purpose) {
    switch (purpose) {
      case 'Food':
        return Icons.restaurant_rounded;
      case 'Transport':
        return Icons.directions_bus_rounded;
      case 'Airtime':
        return Icons.phone_android_rounded;
      case 'Clothes':
        return Icons.checkroom_rounded;
      case 'Rent':
        return Icons.home_rounded;
      case 'Others':
      default:
        return Icons.category_rounded;
    }
  }
}

/// An income registration, mid-week top-up, or carryover entry for a week.
class IncomeEntry {
  const IncomeEntry({
    required this.id,
    required this.amount,
    required this.label,
    required this.createdAt,
    this.isInitial = false,
    this.isCarryover = false,
  });

  final String id;
  final double amount;
  final String label;
  final DateTime createdAt;
  final bool isInitial;
  final bool isCarryover;

  IncomeEntry copyWith({
    String? id,
    double? amount,
    String? label,
    DateTime? createdAt,
    bool? isInitial,
    bool? isCarryover,
  }) {
    return IncomeEntry(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      label: label ?? this.label,
      createdAt: createdAt ?? this.createdAt,
      isInitial: isInitial ?? this.isInitial,
      isCarryover: isCarryover ?? this.isCarryover,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'amount': amount,
    'label': label,
    'createdAt': createdAt.toIso8601String(),
    'isInitial': isInitial,
    'isCarryover': isCarryover,
  };

  factory IncomeEntry.fromJson(Map<String, dynamic> json) {
    return IncomeEntry(
      id: json['id'] as String,
      amount: (json['amount'] as num).toDouble(),
      label: json['label'] as String? ?? 'Income',
      createdAt: DateTime.parse(json['createdAt'] as String),
      isInitial: json['isInitial'] as bool? ?? false,
      isCarryover: json['isCarryover'] as bool? ?? false,
    );
  }
}

/// A single expense logged by the user with automatic timestamp.
class ExpenseEntry {
  const ExpenseEntry({
    required this.id,
    required this.amount,
    required this.purpose,
    required this.createdAt,
  });

  final String id;
  final double amount;
  final String purpose;
  final DateTime createdAt;

  ExpenseEntry copyWith({
    String? id,
    double? amount,
    String? purpose,
    DateTime? createdAt,
  }) {
    return ExpenseEntry(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      purpose: purpose ?? this.purpose,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'amount': amount,
    'purpose': purpose,
    'createdAt': createdAt.toIso8601String(),
  };

  factory ExpenseEntry.fromJson(Map<String, dynamic> json) {
    return ExpenseEntry(
      id: json['id'] as String,
      amount: (json['amount'] as num).toDouble(),
      purpose: json['purpose'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

/// Aggregated spending for a single calendar day.
class DailySpendSummary {
  const DailySpendSummary({
    required this.day,
    required this.total,
    required this.count,
  });

  final DateTime day;
  final double total;
  final int count;
}

/// Aggregated spending for a single purpose.
class PurposeSpendSummary {
  const PurposeSpendSummary({
    required this.purpose,
    required this.total,
    required this.ratioOfSpent,
  });

  final String purpose;
  final double total;
  final double ratioOfSpent;
}

/// One budget week containing income entries and logged expenses.
class BudgetWeek {
  const BudgetWeek({
    required this.id,
    required this.startedAt,
    this.endedAt,
    this.incomes = const <IncomeEntry>[],
    this.expenses = const <ExpenseEntry>[],
  });

  final String id;
  final DateTime startedAt;
  final DateTime? endedAt;
  final List<IncomeEntry> incomes;
  final List<ExpenseEntry> expenses;

  double get totalReceived =>
      incomes.fold<double>(0, (sum, item) => sum + item.amount);

  double get totalSpent =>
      expenses.fold<double>(0, (sum, item) => sum + item.amount);

  double get remaining => totalReceived - totalSpent;

  bool get isOverBudget => remaining < 0;

  double get usedFraction {
    if (totalReceived <= 0) {
      return totalSpent > 0 ? 1.0 : 0.0;
    }
    return (totalSpent / totalReceived).clamp(0.0, 1.0);
  }

  double get rawUsedPercent {
    if (totalReceived <= 0) {
      return totalSpent > 0 ? 100.0 : 0.0;
    }
    return (totalSpent / totalReceived) * 100.0;
  }

  List<ExpenseEntry> get expensesNewestFirst {
    final copy = List<ExpenseEntry>.from(expenses);
    copy.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return copy;
  }

  List<ExpenseEntry> expensesForToday(DateTime now) {
    return expensesNewestFirst.where((e) {
      return e.createdAt.year == now.year &&
          e.createdAt.month == now.month &&
          e.createdAt.day == now.day;
    }).toList();
  }

  List<ExpenseEntry> expensesEarlierThisWeek(DateTime now) {
    return expensesNewestFirst.where((e) {
      return !(e.createdAt.year == now.year &&
          e.createdAt.month == now.month &&
          e.createdAt.day == now.day);
    }).toList();
  }

  double spentToday(DateTime now) {
    return expensesForToday(now).fold<double>(0, (s, e) => s + e.amount);
  }

  List<DailySpendSummary> get dailySummaries {
    final Map<DateTime, List<ExpenseEntry>> grouped =
        <DateTime, List<ExpenseEntry>>{};
    for (final e in expenses) {
      final key = DateTime(e.createdAt.year, e.createdAt.month, e.createdAt.day);
      grouped.putIfAbsent(key, () => <ExpenseEntry>[]).add(e);
    }
    final days = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    return days.map((day) {
      final list = grouped[day]!;
      final sum = list.fold<double>(0, (s, e) => s + e.amount);
      return DailySpendSummary(day: day, total: sum, count: list.length);
    }).toList();
  }

  List<PurposeSpendSummary> get purposeSummaries {
    final Map<String, double> totals = <String, double>{};
    for (final p in ExpensePurposes.all) {
      totals[p] = 0;
    }
    for (final e in expenses) {
      totals[e.purpose] = (totals[e.purpose] ?? 0) + e.amount;
    }
    final spent = totalSpent;
    final entries = totals.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries
        .map(
          (e) => PurposeSpendSummary(
            purpose: e.key,
            total: e.value,
            ratioOfSpent: spent > 0 ? (e.value / spent).clamp(0.0, 1.0) : 0.0,
          ),
        )
        .toList();
  }

  BudgetWeek copyWith({
    String? id,
    DateTime? startedAt,
    DateTime? endedAt,
    bool clearEndedAt = false,
    List<IncomeEntry>? incomes,
    List<ExpenseEntry>? expenses,
  }) {
    return BudgetWeek(
      id: id ?? this.id,
      startedAt: startedAt ?? this.startedAt,
      endedAt: clearEndedAt ? null : (endedAt ?? this.endedAt),
      incomes: incomes ?? this.incomes,
      expenses: expenses ?? this.expenses,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'startedAt': startedAt.toIso8601String(),
    'endedAt': endedAt?.toIso8601String(),
    'incomes': incomes.map((i) => i.toJson()).toList(),
    'expenses': expenses.map((e) => e.toJson()).toList(),
  };

  factory BudgetWeek.fromJson(Map<String, dynamic> json) {
    final rawIncomes = json['incomes'] as List<dynamic>? ?? <dynamic>[];
    final rawExpenses = json['expenses'] as List<dynamic>? ?? <dynamic>[];
    return BudgetWeek(
      id: json['id'] as String,
      startedAt: DateTime.parse(json['startedAt'] as String),
      endedAt: json['endedAt'] != null
          ? DateTime.parse(json['endedAt'] as String)
          : null,
      incomes: rawIncomes
          .map((item) => IncomeEntry.fromJson(item as Map<String, dynamic>))
          .toList(),
      expenses: rawExpenses
          .map((item) => ExpenseEntry.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// Top-level persisted app state holding the active week and archived history.
class BudgetState {
  const BudgetState({
    this.currentWeek,
    this.pastWeeks = const <BudgetWeek>[],
    this.hideRemainingBalance = false,
  });

  final BudgetWeek? currentWeek;
  final List<BudgetWeek> pastWeeks;
  final bool hideRemainingBalance;

  BudgetState copyWith({
    BudgetWeek? currentWeek,
    bool clearCurrentWeek = false,
    List<BudgetWeek>? pastWeeks,
    bool? hideRemainingBalance,
  }) {
    return BudgetState(
      currentWeek: clearCurrentWeek ? null : (currentWeek ?? this.currentWeek),
      pastWeeks: pastWeeks ?? this.pastWeeks,
      hideRemainingBalance: hideRemainingBalance ?? this.hideRemainingBalance,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'currentWeek': currentWeek?.toJson(),
    'pastWeeks': pastWeeks.map((w) => w.toJson()).toList(),
    'hideRemainingBalance': hideRemainingBalance,
  };

  factory BudgetState.fromJson(Map<String, dynamic> json) {
    final rawPast = json['pastWeeks'] as List<dynamic>? ?? <dynamic>[];
    return BudgetState(
      currentWeek: json['currentWeek'] != null
          ? BudgetWeek.fromJson(json['currentWeek'] as Map<String, dynamic>)
          : null,
      pastWeeks: rawPast
          .map((item) => BudgetWeek.fromJson(item as Map<String, dynamic>))
          .toList(),
      hideRemainingBalance: json['hideRemainingBalance'] as bool? ?? false,
    );
  }
}
