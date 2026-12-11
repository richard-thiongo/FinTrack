import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../features/biometric_gate_screen.dart';
import '../../features/splash_screen.dart';
import '../../screens/charts_page.dart';
import '../../screens/history_page.dart';
import '../../screens/weekly_budget_page.dart';
import '../../services/biometric_auth.dart';
import '../../state/budget_controller.dart';
import '../../widgets/liquid_glass_nav_bar.dart';

/// Route paths for Splash, Biometric Gate, and the 3-tab shell.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String lock = '/lock';
  static const String home = '/home';
  static const String charts = '/charts';
  static const String history = '/history';
}

/// Builds the app router with [SplashScreen] (`/`) -> [BiometricGateScreen]
/// (`/lock`) -> 3-page `Home` / `Charts` / `History` floating liquid-glass shell.
GoRouter createAppRouter(
  BudgetController controller, {
  BiometricAuthService? authService,
  bool requireBiometric = true,
  String initialLocation = AppRoutes.splash,
}) {
  final effectiveAuth = authService ?? BiometricAuthService();
  final postSplashRoute = requireBiometric ? AppRoutes.lock : AppRoutes.home;

  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        pageBuilder: (context, state) => CustomTransitionPage<void>(
          key: state.pageKey,
          child: SplashScreen(
            controller: controller,
            nextRoute: postSplashRoute,
          ),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      GoRoute(
        path: AppRoutes.lock,
        pageBuilder: (context, state) => CustomTransitionPage<void>(
          key: state.pageKey,
          child: BiometricGateScreen(authService: effectiveAuth),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      StatefulShellRoute(
        branches: [
          StatefulShellBranch(
            preload: true,
            routes: [
              GoRoute(
                path: AppRoutes.home,
                pageBuilder: (context, state) => NoTransitionPage<void>(
                  child: WeeklyBudgetPage(controller: controller),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            preload: false,
            routes: [
              GoRoute(
                path: AppRoutes.charts,
                pageBuilder: (context, state) => NoTransitionPage<void>(
                  child: ChartsPage(controller: controller),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            preload: false,
            routes: [
              GoRoute(
                path: AppRoutes.history,
                pageBuilder: (context, state) => NoTransitionPage<void>(
                  child: HistoryPage(controller: controller),
                ),
              ),
            ],
          ),
        ],
        builder: (context, state, navigationShell) => navigationShell,
        navigatorContainerBuilder: (context, navigationShell, children) =>
            _ShellScaffold(
          navigationShell: navigationShell,
          children: children,
        ),
      ),
    ],
  );
}

class _ShellScaffold extends StatefulWidget {
  const _ShellScaffold({
    required this.navigationShell,
    required this.children,
  });

  final StatefulNavigationShell navigationShell;
  final List<Widget> children;

  @override
  State<_ShellScaffold> createState() => _ShellScaffoldState();
}

class _ShellScaffoldState extends State<_ShellScaffold> {
  late final PageController _pageController = PageController(
    initialPage: widget.navigationShell.currentIndex,
  );
  late final List<int> _tabHistory = [widget.navigationShell.currentIndex];
  double _pagePosition = 0.0;

  static const List<LiquidGlassTabItem> _tabs = [
    LiquidGlassTabItem(
      label: 'Home',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
    ),
    LiquidGlassTabItem(
      label: 'Charts',
      icon: Icons.pie_chart_outline_rounded,
      activeIcon: Icons.pie_chart_rounded,
    ),
    LiquidGlassTabItem(
      label: 'History',
      icon: Icons.history_outlined,
      activeIcon: Icons.history_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pagePosition = widget.navigationShell.currentIndex.toDouble();
    _pageController.addListener(_handlePageScroll);
  }

  void _handlePageScroll() {
    if (!_pageController.hasClients) return;
    final p = _pageController.page;
    if (p != null && (p - _pagePosition).abs() > 0.001) {
      setState(() => _pagePosition = p);
    }
  }

  @override
  void didUpdateWidget(covariant _ShellScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    final targetPage = widget.navigationShell.currentIndex;
    if (_tabHistory.isEmpty || _tabHistory.last != targetPage) {
      _tabHistory.add(targetPage);
    }
    if (_pageController.hasClients &&
        _pageController.page?.round() != targetPage) {
      _pageController.animateToPage(
        targetPage,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _pageController.removeListener(_handlePageScroll);
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    if (_tabHistory.isEmpty || _tabHistory.last != index) {
      _tabHistory.add(index);
    }
    HapticFeedback.lightImpact();
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  void _onNavDestinationSelected(int index) {
    if (_tabHistory.isEmpty || _tabHistory.last != index) {
      _tabHistory.add(index);
    }
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    }
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  void _handleBackNavigation() {
    if (_tabHistory.length <= 1) return;
    _tabHistory.removeLast();
    final previousIndex = _tabHistory.last;
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        previousIndex,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    }
    widget.navigationShell.goBranch(
      previousIndex,
      initialLocation: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeIndex = widget.navigationShell.currentIndex;

    return PopScope(
      canPop: _tabHistory.length <= 1,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBackNavigation();
        }
      },
      child: Scaffold(
        extendBody: true,
        body: Stack(
          fit: StackFit.expand,
          children: [
            PageView(
              controller: _pageController,
              onPageChanged: _onPageChanged,
              physics: const ClampingScrollPhysics(),
              children: widget.children,
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: LiquidGlassNavBar(
                items: _tabs,
                pagePosition: _pagePosition,
                selectedIndex: activeIndex,
                onTap: _onNavDestinationSelected,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
