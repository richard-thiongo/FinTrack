import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'core/router/app_router.dart';
import 'state/budget_controller.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0A1F05),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const FinTrackApp());
}

/// Root widget for FinTrack using `GoRouter` with `SplashScreen` (`/`)
/// and the floating liquid-glass `Home` / `Charts` shell.
class FinTrackApp extends StatefulWidget {
  const FinTrackApp({super.key, this.controller, this.showSplash = true});

  final BudgetController? controller;
  final bool showSplash;

  @override
  State<FinTrackApp> createState() => _FinTrackAppState();
}

class _FinTrackAppState extends State<FinTrackApp> {
  late final BudgetController _controller;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? BudgetController();
    if (!widget.showSplash && _controller.isLoading) {
      _controller.init();
    }
    _router = createAppRouter(
      _controller,
      initialLocation: widget.showSplash ? AppRoutes.splash : AppRoutes.home,
    );
  }

  @override
  void dispose() {
    _router.dispose();
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'FinTrack',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: _router,
    );
  }
}
