import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'core/router/app_router.dart';
import 'services/biometric_auth.dart';
import 'services/odometer_audio.dart';
import 'state/budget_controller.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(OdometerAudioPlayer.instance.prepare());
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

/// Root widget for FinTrack using `GoRouter` with `SplashScreen` (`/`),
/// system fingerprint gate (`/lock`), and the 3-tab `Home` / `Charts` /
/// `History` floating liquid-glass shell.
class FinTrackApp extends StatefulWidget {
  const FinTrackApp({
    super.key,
    this.controller,
    this.authService,
    this.showSplash = true,
    this.requireBiometric = true,
  });

  final BudgetController? controller;
  final BiometricAuthService? authService;
  final bool showSplash;
  final bool requireBiometric;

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
    final String initialLoc = widget.showSplash
        ? AppRoutes.splash
        : (widget.requireBiometric ? AppRoutes.lock : AppRoutes.home);

    _router = createAppRouter(
      _controller,
      authService: widget.authService,
      requireBiometric: widget.requireBiometric,
      initialLocation: initialLoc,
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
