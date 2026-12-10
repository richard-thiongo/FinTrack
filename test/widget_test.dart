import 'package:carousel_slider/carousel_slider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fintrack/features/splash_screen.dart';
import 'package:fintrack/main.dart';
import 'package:fintrack/services/budget_storage.dart';
import 'package:fintrack/state/budget_controller.dart';
import 'package:fintrack/utils/formatters.dart';
import 'package:fintrack/widgets/liquid_glass_nav_bar.dart';
import 'package:fintrack/widgets/meter_number.dart';

void main() {
  group('BudgetController offline logic & rules', () {
    test('registers income, deducts expenses, adds mid-week money, edits/deletes, and persists', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      var fakeNow = DateTime(2026, 12, 4, 10, 0);
      final storage = BudgetStorage();
      final controller = BudgetController(
        storage: storage,
        clock: () => fakeNow,
      );

      await controller.init();
      expect(controller.hasActiveWeek, isFalse);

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

      final purposes = controller.currentWeek!.purposeSummaries;
      expect(purposes.map((p) => p.purpose), containsAll(['Food', 'Rent']));
      final daily = controller.currentWeek!.dailySummaries;
      expect(daily.length, 2);

      final reloaded = BudgetController(
        storage: BudgetStorage(),
        clock: () => fakeNow,
      );
      await reloaded.init();
      expect(reloaded.currentWeek!.totalReceived, 6000);
      expect(reloaded.currentWeek!.totalSpent, 2200);
      expect(reloaded.currentWeek!.remaining, 3800);

      controller.dispose();
      reloaded.dispose();
    });

    test('starting a new week archives previous week and optionally carries over leftover', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      var fakeNow = DateTime(2026, 12, 1, 9, 0);
      final controller = BudgetController(
        storage: BudgetStorage(),
        clock: () => fakeNow,
      );
      await controller.init();

      await controller.startNewWeek(initialAmount: 5000);
      await controller.addExpense(amount: 3200, purpose: 'Food');
      expect(controller.currentWeek!.remaining, 1800);

      fakeNow = DateTime(2026, 12, 8, 9, 0);
      await controller.startNewWeek(
        initialAmount: 4000,
        carryOverLeftover: true,
      );

      expect(controller.pastWeeks.length, 1);
      expect(controller.pastWeeks.first.totalReceived, 5000);
      expect(controller.pastWeeks.first.totalSpent, 3200);
      expect(controller.pastWeeks.first.remaining, 1800);
      expect(controller.currentWeek!.totalReceived, 5800);
      expect(controller.currentWeek!.totalSpent, 0);
      expect(controller.currentWeek!.remaining, 5800);

      fakeNow = DateTime(2026, 12, 15, 9, 0);
      await controller.startNewWeek(
        initialAmount: 5000,
        carryOverLeftover: false,
      );
      expect(controller.pastWeeks.length, 2);
      expect(controller.currentWeek!.totalReceived, 5000);
      expect(controller.currentWeek!.remaining, 5000);

      controller.dispose();
    });
  });

  group('SplashScreen, LiquidGlassNavBar, Home, and Charts', () {
    testWidgets('spins logo on black bg, fills primary color, types calligraphic FinTrack, and routes to shell', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final now = DateTime(2026, 12, 4, 15, 0);
      final controller = BudgetController(
        storage: BudgetStorage(),
        clock: () => now,
      );
      await controller.init();

      await tester.pumpWidget(FinTrackApp(controller: controller));
      expect(find.byType(SplashScreen), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName == 'assets/images/app_logo.png',
        ),
        findsOneWidget,
      );

      // Advance into calligraphic typing phase after spin + primary fill
      await tester.pump(const Duration(milliseconds: 3400));
      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.text('FinTrack'), findsOneWidget);

      // Finish splash and confirm navigation to Home with LiquidGlassNavBar
      await tester.pumpAndSettle();
      expect(find.byType(SplashScreen), findsNothing);
      expect(find.byType(LiquidGlassNavBar), findsOneWidget);
      expect(find.text('FINTRACK'), findsOneWidget);

      controller.dispose();
    });

    testWidgets('supports Home budget tracking and dedicated big Charts page via LiquidGlassNavBar', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final now = DateTime(2026, 12, 4, 15, 0);
      final controller = BudgetController(
        storage: BudgetStorage(),
        clock: () => now,
      );
      await controller.init();

      await tester.pumpWidget(
        FinTrackApp(controller: controller, showSplash: false),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LiquidGlassNavBar), findsOneWidget);
      expect(find.text('Week budget'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '5000');
      await tester.tap(find.text('Start week'));
      await tester.pumpAndSettle();

      expect(find.byType(MeterNumber), findsNWidgets(4));
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is MeterNumber &&
              w.boxed &&
              BudgetFormatters.money(w.value) == '5,000',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('add_expense_fab')), findsOneWidget);
      expect(find.text('Add money'), findsOneWidget);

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
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is MeterNumber &&
              !w.boxed &&
              BudgetFormatters.money(w.value) == '3,200',
        ),
        findsAtLeastNWidgets(1),
      );

      // Switch to Charts via LiquidGlassNavBar
      await tester.tap(find.text('Charts'));
      await tester.pumpAndSettle();

      expect(find.text('CHARTS'), findsOneWidget);
      expect(find.text('64%'), findsOneWidget);
      expect(find.byType(CarouselSlider), findsOneWidget);
      expect(find.byType(PieChart), findsOneWidget);

      await tester.tap(find.text('Trend'));
      await tester.pumpAndSettle();
      expect(find.text('WEEKLY TREND'), findsOneWidget);
      expect(find.byType(BarChart), findsAtLeastNWidgets(1));

      await tester.tap(find.text('Usage'));
      await tester.pumpAndSettle();
      expect(find.byType(PieChart), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('BY PURPOSE'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('BY PURPOSE'), findsOneWidget);

      // Return to Home via LiquidGlassNavBar
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add money'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '1000');
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate(
          (w) =>
              w is MeterNumber &&
              w.boxed &&
              BudgetFormatters.money(w.value) == '2,800',
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is MeterNumber &&
              !w.boxed &&
              BudgetFormatters.money(w.value) == '6,000',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('New week'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '5000');
      await tester.tap(find.text('Start new week'));
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate(
          (w) =>
              w is MeterNumber &&
              w.boxed &&
              BudgetFormatters.money(w.value) == '7,800',
        ),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('HISTORY'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('HISTORY'), findsOneWidget);

      controller.dispose();
    });
  });
}
