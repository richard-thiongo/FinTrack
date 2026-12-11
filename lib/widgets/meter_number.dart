import 'package:flutter/material.dart';
import '../services/odometer_audio.dart';
import '../utils/formatters.dart';

/// Displays a monetary value with a mechanical meter-board (odometer) vertical
/// scroll animation for every digit. When [boxed] is true, every character is
/// placed inside its own borderless black-opacity tile.
class MeterNumber extends StatelessWidget {
  const MeterNumber({
    super.key,
    required this.value,
    required this.style,
    this.boxed = false,
    this.tileColor,
    this.tileHeight = 68,
    this.digitTileWidth = 40,
    this.symbolTileWidth = 20,
    this.tileSpacing = 5,
    this.tileRadius = 10,
    this.duration = const Duration(milliseconds: 1400),
    this.playAudio = false,
  });

  final double value;
  final TextStyle style;
  final bool boxed;
  final Color? tileColor;
  final double tileHeight;
  final double digitTileWidth;
  final double symbolTileWidth;
  final double tileSpacing;
  final double tileRadius;
  final Duration duration;
  final bool playAudio;

  @override
  Widget build(BuildContext context) {
    final String formatted = BudgetFormatters.money(value);
    final List<String> chars = formatted.split('');
    final double fontSize = style.fontSize ?? 20;
    final double slotHeight = boxed ? tileHeight : fontSize * 1.22;

    return Semantics(
      label: formatted,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(chars.length, (index) {
            final String ch = chars[index];
            final int? digit = int.tryParse(ch);
            // Key from the right so tens/hundreds/thousands keep their own drum
            // when the number grows or shrinks in character length.
            final int rightOffset = chars.length - 1 - index;
            final Key slotKey = ValueKey<String>('slot_$rightOffset');

            final Widget charWidget = digit != null
                ? _RollingDigitDrum(
                    key: slotKey,
                    digit: digit,
                    style: style,
                    height: slotHeight,
                    duration: duration,
                    playAudio: playAudio,
                  )
                : _StaticMeterChar(
                    key: slotKey,
                    char: ch,
                    style: style,
                    height: slotHeight,
                  );

            if (!boxed) {
              return charWidget;
            }

            final double boxWidth = digit != null
                ? digitTileWidth
                : symbolTileWidth;
            return Padding(
              padding: EdgeInsets.only(
                right: index == chars.length - 1 ? 0 : tileSpacing,
              ),
              child: Container(
                width: boxWidth,
                height: tileHeight,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: tileColor ?? Colors.black.withValues(alpha: 0.46),
                  borderRadius: BorderRadius.circular(tileRadius),
                ),
                child: charWidget,
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _RollingDigitDrum extends StatefulWidget {
  const _RollingDigitDrum({
    super.key,
    required this.digit,
    required this.style,
    required this.height,
    required this.duration,
    required this.playAudio,
  });

  final int digit;
  final TextStyle style;
  final double height;
  final Duration duration;
  final bool playAudio;

  @override
  State<_RollingDigitDrum> createState() => _RollingDigitDrumState();
}

class _RollingDigitDrumState extends State<_RollingDigitDrum> {
  late double _previousDigit;
  int _lastTickedStep = 0;

  @override
  void initState() {
    super.initState();
    _previousDigit = 0.0;
    _lastTickedStep = 0;
  }

  @override
  void didUpdateWidget(covariant _RollingDigitDrum oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.digit != widget.digit) {
      _previousDigit = oldWidget.digit.toDouble();
      _lastTickedStep = oldWidget.digit;
    }
  }

  @override
  Widget build(BuildContext context) {
    final double target = widget.digit.toDouble();
    final double fontSize = widget.style.fontSize ?? 20;
    final double charWidth = fontSize * 0.62;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: _previousDigit, end: target),
      duration: widget.duration,
      curve: Curves.easeInOutCubic,
      onEnd: () {
        _previousDigit = target;
        _lastTickedStep = widget.digit;
      },
      builder: (context, animatedDigit, _) {
        final double clamped = animatedDigit.clamp(0.0, 9.0);
        final int step = clamped.round();
        if (widget.playAudio && step != _lastTickedStep) {
          _lastTickedStep = step;
          OdometerAudioPlayer.instance.playTick();
        }
        return SizedBox(
          width: charWidth,
          height: widget.height,
          child: ClipRect(
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: List.generate(10, (d) {
                final double dy = (d - clamped) * widget.height;
                // Skip rendering digits well outside the clipped window.
                if (dy.abs() > widget.height * 1.4) {
                  return const SizedBox.shrink();
                }
                return Positioned(
                  left: 0,
                  right: 0,
                  top: dy,
                  height: widget.height,
                  child: Center(
                    child: Text(
                      '$d',
                      textAlign: TextAlign.center,
                      style: widget.style.copyWith(height: 1.0),
                    ),
                  ),
                );
              }),
            ),
          ),
        );
      },
    );
  }
}

class _StaticMeterChar extends StatelessWidget {
  const _StaticMeterChar({
    super.key,
    required this.char,
    required this.style,
    required this.height,
  });

  final String char;
  final TextStyle style;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Center(
        child: Text(
          char,
          style: style.copyWith(height: 1.0),
        ),
      ),
    );
  }
}
