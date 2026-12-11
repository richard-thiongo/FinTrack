import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../core/router/app_router.dart';
import '../services/biometric_auth.dart';
import '../theme/app_theme.dart';

/// System fingerprint / biometric gate shown before entering the main shell.
class BiometricGateScreen extends StatefulWidget {
  const BiometricGateScreen({super.key, required this.authService});

  final BiometricAuthService authService;

  @override
  State<BiometricGateScreen> createState() => _BiometricGateScreenState();
}

class _BiometricGateScreenState extends State<BiometricGateScreen> {
  bool _authenticating = false;
  bool _unavailable = false;
  String _statusText = 'Scan fingerprint to enter';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _promptUnlock();
    });
  }

  Future<void> _promptUnlock() async {
    if (_authenticating || !mounted) return;
    setState(() {
      _authenticating = true;
      _statusText = 'Waiting for fingerprint...';
    });

    final result = await widget.authService.authenticate();
    if (!mounted) return;

    switch (result) {
      case BiometricUnlockStatus.authenticated:
        context.go(AppRoutes.home);
        return;
      case BiometricUnlockStatus.unavailable:
        setState(() {
          _authenticating = false;
          _unavailable = true;
          _statusText = 'No fingerprint or lock set on device';
        });
        return;
      case BiometricUnlockStatus.failedOrCancelled:
        setState(() {
          _authenticating = false;
          _unavailable = false;
          _statusText = 'Tap fingerprint to unlock';
        });
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Color(0xFF071A02),
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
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
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/app_logo.png',
                      width: 84,
                      height: 84,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'FinTrack',
                      style: TextStyle(
                        fontFamily: 'Calligraphic',
                        fontSize: 48,
                        height: 1.05,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 44),
                    GestureDetector(
                      key: const Key('fingerprint_unlock_button'),
                      onTap: _unavailable
                          ? () => context.go(AppRoutes.home)
                          : _promptUnlock,
                      child: Container(
                        width: 82,
                        height: 82,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primaryHueTone(
                            opacity: 0.24,
                            saturation: 0.72,
                            lightness: 0.26,
                          ),
                        ),
                        child: Icon(
                          _unavailable
                              ? Icons.lock_open_rounded
                              : Icons.fingerprint_rounded,
                          size: 46,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      _statusText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (_unavailable) ...[
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: () => context.go(AppRoutes.home),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: const Color(0xFF071A02),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 14,
                          ),
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'Continue',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
