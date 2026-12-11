import 'package:carousel_slider/carousel_slider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fintrack/features/biometric_gate_screen.dart';
import 'package:fintrack/features/splash_screen.dart';
import 'package:fintrack/main.dart';
import 'package:fintrack/services/biometric_auth.dart';
import 'package:fintrack/services/budget_storage.dart';
import 'package:fintrack/state/budget_controller.dart';
import 'package:fintrack/utils/formatters.dart';
import 'package:fintrack/widgets/liquid_glass_nav_bar.dart';
import 'package:fintrack/widgets/meter_number.dart';

class _FakeBiometricAuthService extends BiometricAuthService {
  _FakeBiometricAuthService(this.responses);

  final List<BiometricUnlockStatus> responses;
  int calls = 0;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<BiometricUnlockStatus> authenticate() async {
    final idx = calls < responses.length ? calls : responses.length - 1;
    calls += 1;
    return responses[idx];
  }
}

void main() {
  group('BudgetController offline logic & rules', () {
    test(
      'registers income, deducts expenses, adds mid-week money, edits/deletes, and persists',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        var fakeNow = DateTime(2026, 12, 4, 10, 0);
        final storage = BudgetStorage();
        final controller = BudgetController(
          storage: storage,
          clock: () => fakeNow,
        );

        await controller.init();
        expect(controller.hasActiveWeek, isFalse);
        expect(controller.hideRemainingBalance, isTrue);

        await controller.startNewWeek(initialAmount: 5000);
        expect(controller.currentWeek!.totalReceived, 5000);
        expect(controller.currentWeek!.totalSpent, 0);
        expect(controller.currentWeek!.remaining, 5000);

        fakeNow = DateTime(2026, 12, 4, 11, 30);
        await controller.addExpense(amount: 1200, purpose: 'Food');
        fakeNow = DateTime(2026, 12, 4, 14, 15);
        await controller.addExpense(amount: 800, purpose: 'Transport');
        fakeNow = DateTime(2026, 12, 3, 18, 0);
        await controller.addExpense(amount: 1200, purpose: 'Rent');

        expect(controller.currentWeek!.totalSpent, 3200);
        expect(controller.currentWeek!.remaining, 1800);

        await controller.addExtraIncome(amount: 1000, label: 'Freelance');
        expect(controller.currentWeek!.totalReceived, 6000);
        expect(controller.currentWeek!.remaining, 2800);

        final rentEntry = controller.currentWeek!.expenses.firstWhere(
          (e) => e.purpose == 'Rent',
        );
        await controller.updateExpense(
          id: rentEntry.id,
          amount: 1000,
          purpose: 'Rent',
        );
        expect(controller.currentWeek!.totalSpent, 3000);
        expect(controller.currentWeek!.remaining, 3000);

        final transportEntry = controller.currentWeek!.expenses.firstWhere(
          (e) => e.purpose == 'Transport',
        );
        await controller.deleteExpense(transportEntry.id);
        expect(controller.currentWeek!.totalSpent, 2200);
        expect(controller.currentWeek!.remaining, 3800);

        await controller.toggleRemainingVisibility();
        expect(controller.hideRemainingBalance, isFalse);

        final reloaded = BudgetController(
          storage: BudgetStorage(),
          clock: () => fakeNow,
        );
        await reloaded.init();
        expect(reloaded.currentWeek!.totalReceived, 6000);
        expect(reloaded.currentWeek!.totalSpent, 2200);
        expect(reloaded.currentWeek!.remaining, 3800);
        expect(reloaded.hideRemainingBalance, isFalse);

        controller.dispose();
        reloaded.dispose();
      },
    );

    test(
      'archives weeks across multiple years without deleting prior years',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        var fakeNow = DateTime(2025, 11, 10, 9, 0);
        final controller = BudgetController(
          storage: BudgetStorage(),
          clock: () => fakeNow,
        );
        await controller.init();

        await controller.startNewWeek(initialAmount: 5000);
        await controller.addExpense(amount: 3200, purpose: 'Food');

        // New year 2026 with carryover
        fakeNow = DateTime(2026, 1, 5, 9, 0);
        await controller.startNewWeek(
          initialAmount: 4000,
          carryOverLeftover: true,
        );
        await controller.addExpense(amount: 1500, purpose: 'Transport');

        // New year 2027 without carryover
        fakeNow = DateTime(2027, 2, 1, 9, 0);
        await controller.startNewWeek(
          initialAmount: 5000,
          carryOverLeftover: false,
        );

        expect(controller.availableYears, [2027, 2026, 2025]);
        expect(controller.weeksForYear(2025).single.totalSpent, 3200);
        expect(controller.weeksForYear(2026).single.totalSpent, 1500);
        expect(controller.weeksForYear(2027).single.totalReceived, 5000);

        controller.dispose();
      },
    );
  });

  group(
    'SplashScreen, BiometricGateScreen, LiquidGlassNavBar, Home, Charts, History',
    () {
      testWidgets(
        'plays splash then unlocks via system fingerprint gate into 3-tab shell',
        (WidgetTester tester) async {
          SharedPreferences.setMockInitialValues(<String, Object>{});
          final now = DateTime(2026, 12, 4, 15, 0);
          final controller = BudgetController(
            storage: BudgetStorage(),
            clock: () => now,
          );
          await controller.init();

          final fakeAuth = _FakeBiometricAuthService([
            BiometricUnlockStatus.failedOrCancelled,
            BiometricUnlockStatus.authenticated,
          ]);

          await tester.pumpWidget(
            FinTrackApp(controller: controller, authService: fakeAuth),
          );
          expect(find.byType(SplashScreen), findsOneWidget);

          await tester.pump(const Duration(milliseconds: 3400));
          expect(find.text('FinTrack'), findsOneWidget);

          // Splash finishes -> lands on BiometricGateScreen
          await tester.pumpAndSettle();
          expect(find.byType(BiometricGateScreen), findsOneWidget);
          expect(find.text('Tap fingerprint to unlock'), findsOneWidget);

          // Tap fingerprint unlock button -> succeeds and navigates to Home
          await tester.tap(find.byKey(const Key('fingerprint_unlock_button')));
          await tester.pumpAndSettle();

          expect(find.byType(BiometricGateScreen), findsNothing);
          expect(find.byType(LiquidGlassNavBar), findsOneWidget);
          expect(find.text('FINTRACK'), findsOneWidget);
          expect(find.text('Home'), findsOneWidget);
          expect(find.text('Charts'), findsOneWidget);
          expect(find.text('History'), findsOneWidget);

          controller.dispose();
        },
      );

      testWidgets(
        'supports blur eye toggle, swipe-left delete confirmation, Charts without green dot, and multi-year History',
        (WidgetTester tester) async {
          SharedPreferences.setMockInitialValues(<String, Object>{});
          var fakeNow = DateTime(2025, 11, 10, 15, 0);
          final controller = BudgetController(
            storage: BudgetStorage(),
            clock: () => fakeNow,
          );
          await controller.init();
          await controller.startNewWeek(initialAmount: 4000);
          await controller.addExpense(amount: 1000, purpose: 'Rent');

          fakeNow = DateTime(2026, 12, 4, 15, 0);
          await controller.startNewWeek(initialAmount: 5000);

          await tester.pumpWidget(
            FinTrackApp(
              controller: controller,
              showSplash: false,
              requireBiometric: false,
            ),
          );
          await tester.pumpAndSettle();

          // Add a 3,200 Food expense
          await tester.tap(find.byKey(const Key('add_expense_fab')));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField), '3200');
          await tester.tap(find.text('Food'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Deduct'));
          await tester.pumpAndSettle();

          expect(
            find.byWidgetPredicate(
              (w) =>
                  w is MeterNumber &&
                  w.boxed &&
                  BudgetFormatters.money(w.value) == '1,800',
            ),
            findsOneWidget,
          );

          // The remaining amount starts hidden; tapping the eye reveals it.
          expect(controller.hideRemainingBalance, isTrue);
          expect(
            find.byWidgetPredicate((w) => w is ImageFiltered && w.enabled),
            findsOneWidget,
          );
          await tester.tap(find.byKey(const Key('toggle_remaining_blur')));
          await tester.pumpAndSettle();
          expect(controller.hideRemainingBalance, isFalse);

          // Tapping again hides it.
          await tester.tap(find.byKey(const Key('toggle_remaining_blur')));
          await tester.pumpAndSettle();
          expect(controller.hideRemainingBalance, isTrue);
          expect(
            find.byWidgetPredicate((w) => w is ImageFiltered && w.enabled),
            findsOneWidget,
          );

          // Switch to Charts page & verify green remaining dot value (1,800) is NOT in chart
          await tester.tap(find.text('Charts'));
          await tester.pumpAndSettle();
          expect(find.text('CHARTS'), findsOneWidget);
          expect(find.byType(CarouselSlider), findsOneWidget);
          expect(find.byType(PieChart), findsOneWidget);
          expect(find.text('3,200'), findsOneWidget);
          expect(find.text('1,800'), findsNothing);

          // Switch to History page & verify 2026 12-month graph + 2025 year preservation
          await tester.tap(find.text('History'));
          await tester.pumpAndSettle();
          expect(find.text('HISTORY'), findsOneWidget);
          expect(find.text('2026'), findsOneWidget);
          expect(find.text('Jan'), findsOneWidget);
          expect(find.byType(BarChart), findsOneWidget);

          await tester.tap(find.byKey(const Key('history_prev_year')));
          await tester.pumpAndSettle();
          expect(find.text('2025'), findsOneWidget);
          expect(find.text('4,000 in · 1,000 out'), findsNWidgets(2));

          // Return to Home, swipe left on expense (must NOT delete until Delete icon is tapped)
          await tester.tap(find.text('Home'));
          await tester.pumpAndSettle();

          final expenseId = controller.currentWeek!.expenses.single.id;
          await tester.drag(find.text('Food'), const Offset(-140, 0));
          await tester.pumpAndSettle();

          // Still exists until delete icon is clicked
          expect(controller.currentWeek!.expenses.length, 1);
          expect(find.byKey(Key('delete_expense_$expenseId')), findsOneWidget);

          // Now tap the Delete icon -> removes expense and recalculates remaining to 5,000
          await tester.tap(find.byKey(Key('delete_expense_$expenseId')));
          await tester.pumpAndSettle();
          expect(controller.currentWeek!.expenses, isEmpty);
          expect(
            find.byWidgetPredicate(
              (w) =>
                  w is MeterNumber &&
                  w.boxed &&
                  BudgetFormatters.money(w.value) == '5,000',
            ),
            findsOneWidget,
          );

          controller.dispose();
        },
      );
    },
  );
}
