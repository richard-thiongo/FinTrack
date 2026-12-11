import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class LiquidGlassTabItem {
  const LiquidGlassTabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

/// Floating Apple-style liquid glass pill navigation bar tinted with the
/// app's primary color hue (#3DCA10) and an animated liquid droplet indicator
/// that morphs smoothly between tabs during swipe or tap.
class LiquidGlassNavBar extends StatelessWidget {
  const LiquidGlassNavBar({
    super.key,
    required this.items,
    required this.pagePosition,
    required this.selectedIndex,
    required this.onTap,
  });

  final List<LiquidGlassTabItem> items;
  final double pagePosition;
  final int selectedIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final double clampedPos = pagePosition.clamp(
      0.0,
      math.max(0, items.length - 1).toDouble(),
    );
    final double travel = (clampedPos - clampedPos.round()).abs() * 2.0;
    final double stretch = math.sin((travel.clamp(0.0, 1.0)) * math.pi * 0.5);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(26, 0, 26, 14),
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Container(
              height: 68,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.44),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.18),
                    blurRadius: 18,
                    spreadRadius: -2,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
                  child: CustomPaint(
                    painter: _LiquidGlassRimPainter(),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.primaryHueTone(
                          opacity: 0.22,
                          saturation: 0.72,
                          lightness: 0.24,
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final double slotWidth =
                              constraints.maxWidth / items.length;
                          final double slotHeight = constraints.maxHeight;
                          final double dropletWidth =
                              slotWidth * (1.0 + 0.24 * stretch);
                          final double dropletHeight =
                              slotHeight * (1.0 - 0.14 * stretch);
                          final double t = items.length > 1
                              ? clampedPos / (items.length - 1)
                              : 0.0;
                          final double maxLeft = math.max(
                            0.0,
                            constraints.maxWidth - dropletWidth,
                          );
                          final double dropletLeft = maxLeft * t;
                          final double dropletTop =
                              (slotHeight - dropletHeight) / 2.0;

                          return Stack(
                            children: [
                              // Animated liquid primary-hue glass droplet
                              Positioned(
                                left: dropletLeft,
                                top: dropletTop,
                                width: dropletWidth,
                                height: dropletHeight,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    color: AppColors.primaryHueTone(
                                      opacity: 0.42,
                                      saturation: 0.85,
                                      lightness: 0.40,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primary.withValues(
                                          alpha: 0.34,
                                        ),
                                        blurRadius: 14,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              // Tab buttons
                              Row(
                                children: List.generate(items.length, (index) {
                                  final item = items[index];
                                  final double proximity =
                                      (1.0 - (clampedPos - index).abs())
                                          .clamp(0.0, 1.0);
                                  final bool isActive = selectedIndex == index;
                                  final Color contentColor = Color.lerp(
                                    AppColors.textSecondary.withValues(
                                      alpha: 0.75,
                                    ),
                                    Colors.white,
                                    proximity,
                                  )!;

                                  return Expanded(
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => onTap(index),
                                      child: SizedBox(
                                        height: slotHeight,
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              isActive
                                                  ? item.activeIcon
                                                  : item.icon,
                                              size: 22,
                                              color: contentColor,
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              item.label,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: isActive
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: contentColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws subtle specular rim highlights matching the liquid-glass capsule look.
class _LiquidGlassRimPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(size.height / 2),
    );

    // Soft glass refraction sheen inside upper-right curve (borderless)
    final sheenRect = Rect.fromLTWH(
      size.width * 0.52,
      2,
      size.width * 0.42,
      size.height * 0.36,
    );
    final sheenPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment.topRight,
        radius: 1.1,
        colors: [
          Colors.white.withValues(alpha: 0.24),
          Colors.transparent,
        ],
      ).createShader(sheenRect);

    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawOval(sheenRect, sheenPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
