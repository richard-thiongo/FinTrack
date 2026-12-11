import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../core/router/app_router.dart';
import '../state/budget_controller.dart';
import '../theme/app_theme.dart';

/// Animated launch splash modeled on The David Project Mobile's `SplashScreen`:
/// 1. Pure black backdrop with centered `app_logo.png` spinning smoothly.
/// 2. After the spin finishes, the primary color (`#3DCA10`) fills the page.
/// 3. `"FinTrack"` types out character-by-character in calligraphic script
///    with a blinking cursor before fading into the main shell.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.controller,
    this.nextRoute = AppRoutes.lock,
  });

  final BudgetController controller;
  final String nextRoute;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _spinAnim;
  late final Animation<double> _fillAnim;
  late final Animation<double> _logoSettleAnim;
  bool _hasNavigated = false;
  bool _precached = false;

  static const String _fullTitle = 'FinTrack';

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3800),
    );

    // 1. Logo spins cleanly on black background (0.04 -> 0.44).
    _spinAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.04, 0.44, curve: Curves.easeInOutCubic),
    );

    // 2. After spin, primary color (#3DCA10) fills the entire screen (0.43 -> 0.62).
    _fillAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.43, 0.62, curve: Curves.easeInOutQuart),
    );

    // Logo glides slightly upward as the calligraphic title types below it.
    _logoSettleAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.46, 0.64, curve: Curves.easeOutCubic),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _navigateToHome();
      }
    });

    _controller.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.controller.isLoading) {
        Future<void>.delayed(const Duration(milliseconds: 250), () {
          if (mounted && widget.controller.isLoading) {
            widget.controller.init();
          }
        });
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      precacheImage(const AssetImage('assets/images/app_logo.png'), context);
      precacheImage(const AssetImage('assets/images/main_bg.jpg'), context);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _navigateToHome() {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;
    _controller.stop();
    context.go(widget.nextRoute);
  }

  String _computeTypedText(double progress) {
    if (progress < 0.62) return '';
    if (progress >= 0.88) return _fullTitle;
    final t = ((progress - 0.62) / 0.26).clamp(0.0, 1.0);
    final count = (t * _fullTitle.length).round().clamp(0, _fullTitle.length);
    return _fullTitle.substring(0, count);
  }

  bool _computeShowCursor(double progress) {
    if (progress < 0.60 || progress > 0.96) return false;
    final blinkStep = (progress * 26).toInt();
    return blinkStep % 2 == 0;
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.black,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _navigateToHome,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final progress = _controller.value;
              final typedText = _computeTypedText(progress);
              final showCursor = _computeShowCursor(progress);
              final logoOffsetY = -44.0 * _logoSettleAnim.value;
              final logoScale = 1.0 - (0.28 * _logoSettleAnim.value);

              return Stack(
                fit: StackFit.expand,
                children: [
                  // Expanding primary-color (#3DCA10) page fill after spin
                  CustomPaint(
                    painter: _PrimaryFillPainter(
                      progress: _fillAnim.value,
                      color: AppColors.primary,
                    ),
                  ),
                  // Centered spinning logo that settles slightly upward after spin
                  Center(
                    child: Transform.translate(
                      offset: Offset(0, logoOffsetY),
                      child: Transform.scale(
                        scale: logoScale,
                        child: Transform.rotate(
                          angle: _spinAnim.value * 4 * math.pi,
                          child: child,
                        ),
                      ),
                    ),
                  ),
                  // Calligraphic "FinTrack" typing reveal over primary fill
                  if (progress >= 0.60)
                    Center(
                      child: Transform.translate(
                        offset: const Offset(0, 62),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              typedText,
                              style: const TextStyle(
                                fontFamily: 'Calligraphic',
                                fontSize: 62,
                                height: 1.05,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF071A02),
                                letterSpacing: 1.0,
                              ),
                            ),
                            if (showCursor) ...[
                              const SizedBox(width: 4),
                              const _BlinkingCursor(color: AppColors.secondary),
                            ],
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
            child: Image.asset(
              'assets/images/app_logo.png',
              width: 144,
              height: 144,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}

class _PrimaryFillPainter extends CustomPainter {
  const _PrimaryFillPainter({
    required this.progress,
    required this.color,
  });

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius =
        math.sqrt(size.width * size.width + size.height * size.height) * 0.58;
    final radius = maxRadius * progress;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _PrimaryFillPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}

class _BlinkingCursor extends StatelessWidget {
  const _BlinkingCursor({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 3,
      height: 36,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.45),
            blurRadius: 6,
          ),
        ],
      ),
    );
  }
}
