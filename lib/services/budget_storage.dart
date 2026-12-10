import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/budget_models.dart';

/// Persists and loads [BudgetState] completely offline on the device.
class BudgetStorage {
  BudgetStorage([this._prefs]);

  static const String _storageKey = 'fintrack_weekly_budget_state_v1';

  SharedPreferences? _prefs;

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<BudgetState> load() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) {
      return const BudgetState();
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return BudgetState.fromJson(decoded);
    } catch (_) {
      return const BudgetState();
    }
  }

  Future<void> save(BudgetState state) async {
    final prefs = await _getPrefs();
    final encoded = jsonEncode(state.toJson());
    await prefs.setString(_storageKey, encoded);
  }
}
