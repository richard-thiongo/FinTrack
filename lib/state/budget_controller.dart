import 'package:flutter/foundation.dart';
import '../models/budget_models.dart';
import '../services/budget_storage.dart';

/// Manages the single-page weekly budget state and persists every change offline.
class BudgetController extends ChangeNotifier {
  BudgetController({BudgetStorage? storage, DateTime Function()? clock})
    : _storage = storage ?? BudgetStorage(),
      _clock = clock ?? DateTime.now;

  final BudgetStorage _storage;
  final DateTime Function() _clock;

  BudgetState _state = const BudgetState();
  bool _isLoading = true;
  int _idCounter = 0;

  BudgetState get state => _state;
  BudgetWeek? get currentWeek => _state.currentWeek;
  List<BudgetWeek> get pastWeeks => _state.pastWeeks;
  bool get hideRemainingBalance => _state.hideRemainingBalance;
  bool get isLoading => _isLoading;
  bool get hasActiveWeek => _state.currentWeek != null;
  DateTime get now => _clock();

  /// Returns all distinct years across archived and active weeks, newest first.
  List<int> get availableYears {
    final Set<int> years = <int>{_clock().year};
    if (_state.currentWeek != null) {
      years.add(_state.currentWeek!.startedAt.year);
    }
    for (final wk in _state.pastWeeks) {
      years.add(wk.startedAt.year);
    }
    final sorted = years.toList()..sort((a, b) => b.compareTo(a));
    return sorted;
  }

  /// Returns all weeks (past + current) belonging to [year], chronological
  /// (oldest first) for charting across all 12 months.
  List<BudgetWeek> weeksForYear(int year) {
    final list = <BudgetWeek>[
      ..._state.pastWeeks.where((w) => w.startedAt.year == year),
      if (_state.currentWeek != null &&
          _state.currentWeek!.startedAt.year == year)
        _state.currentWeek!,
    ];
    list.sort((a, b) => a.startedAt.compareTo(b.startedAt));
    return list;
  }

  Future<void> toggleRemainingVisibility() async {
    await _commit(
      _state.copyWith(hideRemainingBalance: !_state.hideRemainingBalance),
    );
  }

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();
    _state = await _storage.load();
    _isLoading = false;
    notifyListeners();
  }

  String _nextId(String prefix) {
    _idCounter += 1;
    return '${prefix}_${_clock().microsecondsSinceEpoch}_$_idCounter';
  }

  Future<void> _commit(BudgetState next) async {
    _state = next;
    notifyListeners();
    await _storage.save(_state);
  }

  /// Starts a fresh week with an initial income registration, optionally
  /// carrying over any positive leftover from the active week without deleting
  /// the previous week from [pastWeeks].
  Future<void> startNewWeek({
    required double initialAmount,
    bool carryOverLeftover = false,
  }) async {
    final timestamp = _clock();
    final previous = _state.currentWeek;
    final List<BudgetWeek> updatedPast = List<BudgetWeek>.from(
      _state.pastWeeks,
    );

    double carryover = 0;
    if (previous != null) {
      if (carryOverLeftover && previous.remaining > 0) {
        carryover = previous.remaining;
      }
      final archived = previous.copyWith(endedAt: timestamp);
      updatedPast.insert(0, archived);
    }

    final incomes = <IncomeEntry>[
      IncomeEntry(
        id: _nextId('inc'),
        amount: initialAmount,
        label: 'Weekly',
        createdAt: timestamp,
        isInitial: true,
      ),
      if (carryover > 0)
        IncomeEntry(
          id: _nextId('inc'),
          amount: carryover,
          label: 'Carryover',
          createdAt: timestamp,
          isCarryover: true,
        ),
    ];

    final freshWeek = BudgetWeek(
      id: _nextId('wk'),
      startedAt: timestamp,
      incomes: incomes,
    );

    await _commit(_state.copyWith(currentWeek: freshWeek, pastWeeks: updatedPast));
  }

  /// Adds extra money received mid-week to the active week.
  Future<void> addExtraIncome({
    required double amount,
    String label = 'Extra',
  }) async {
    final week = _state.currentWeek;
    if (week == null) {
      await startNewWeek(initialAmount: amount);
      return;
    }

    final trimmed = label.trim();
    final entry = IncomeEntry(
      id: _nextId('inc'),
      amount: amount,
      label: trimmed.isEmpty ? 'Extra' : trimmed,
      createdAt: _clock(),
    );

    final updatedWeek = week.copyWith(
      incomes: <IncomeEntry>[...week.incomes, entry],
    );
    await _commit(_state.copyWith(currentWeek: updatedWeek));
  }

  /// Updates an existing income entry in the active week and recalculates.
  Future<void> updateIncome({
    required String id,
    required double amount,
    required String label,
  }) async {
    final week = _state.currentWeek;
    if (week == null) return;

    final updatedIncomes = week.incomes.map((inc) {
      if (inc.id != id) return inc;
      return inc.copyWith(
        amount: amount,
        label: label.trim().isEmpty ? inc.label : label.trim(),
      );
    }).toList();

    await _commit(
      _state.copyWith(currentWeek: week.copyWith(incomes: updatedIncomes)),
    );
  }

  /// Deletes an income entry (keeping at least one or allowing deletion if
  /// multiple exist; if last one is deleted, resets amount to 0 or removes it).
  Future<void> deleteIncome(String id) async {
    final week = _state.currentWeek;
    if (week == null) return;

    final updatedIncomes = week.incomes.where((inc) => inc.id != id).toList();
    await _commit(
      _state.copyWith(currentWeek: week.copyWith(incomes: updatedIncomes)),
    );
  }

  /// Logs an expense with an automatic timestamp.
  Future<void> addExpense({
    required double amount,
    required String purpose,
  }) async {
    final week = _state.currentWeek;
    if (week == null) return;

    final entry = ExpenseEntry(
      id: _nextId('exp'),
      amount: amount,
      purpose: purpose,
      createdAt: _clock(),
    );

    final updatedWeek = week.copyWith(
      expenses: <ExpenseEntry>[...week.expenses, entry],
    );
    await _commit(_state.copyWith(currentWeek: updatedWeek));
  }

  /// Edits a wrong expense entry and automatically recalculates balance.
  Future<void> updateExpense({
    required String id,
    required double amount,
    required String purpose,
  }) async {
    final week = _state.currentWeek;
    if (week == null) return;

    final updatedExpenses = week.expenses.map((exp) {
      if (exp.id != id) return exp;
      return exp.copyWith(amount: amount, purpose: purpose);
    }).toList();

    await _commit(
      _state.copyWith(currentWeek: week.copyWith(expenses: updatedExpenses)),
    );
  }

  /// Deletes a wrong expense entry and automatically recalculates balance.
  Future<void> deleteExpense(String id) async {
    final week = _state.currentWeek;
    if (week == null) return;

    final updatedExpenses = week.expenses.where((e) => e.id != id).toList();
    await _commit(
      _state.copyWith(currentWeek: week.copyWith(expenses: updatedExpenses)),
    );
  }
}
