import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';

/// Pure-black rotation cue showing the phone in its current orientation
/// surrounded by two opposing arrows with subtle continuous movement.
class ScreenRotationOverlay extends StatefulWidget {
  final bool toLandscape;
  final bool pureBlackBackground;
  final VoidCallback onFinished;

  const ScreenRotationOverlay({
    super.key,
    required this.toLandscape,
    this.pureBlackBackground = true,
    required this.onFinished,
  });

  @override
  State<ScreenRotationOverlay> createState() => _ScreenRotationOverlayState();
}

class _ScreenRotationOverlayState extends State<ScreenRotationOverlay>
    with SingleTickerProviderStateMixin {
  late final bool _isCurrentlyPortrait;
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _arrowSweep;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    // Lock current orientation on mount so recompositions never restart it.
    _isCurrentlyPortrait = widget.toLandscape;

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _opacity = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 0.0,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 18,
      ),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 60),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.0,
          end: 0.0,
        ).chain(CurveTween(curve: Curves.easeIn)),
        weight: 22,
      ),
    ]).animate(_controller);

    // Subtle continuous rotation of the two opposing arrows:
    // Clockwise for Portrait -> Landscape, Anticlockwise for Landscape -> Portrait.
    final sweepEnd = _isCurrentlyPortrait ? math.pi * 0.45 : -math.pi * 0.45;
    _arrowSweep = Tween<double>(
      begin: 0.0,
      end: sweepEnd,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_completed && mounted) {
        _completed = true;
        widget.onFinished();
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final phoneWidth = _isCurrentlyPortrait ? 44.0 : 76.0;
    final phoneHeight = _isCurrentlyPortrait ? 76.0 : 44.0;

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Container(
            color: widget.pureBlackBackground
                ? AppTheme.background
                : Colors.black.withValues(alpha: 0.85),
            alignment: Alignment.center,
            child: Opacity(
              opacity: _opacity.value,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 156,
                    height: 156,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: phoneWidth,
                          height: phoneHeight,
                          decoration: BoxDecoration(
                            color: AppTheme.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppTheme.primaryText,
                              width: 2.4,
                            ),
                          ),
                          child: _isCurrentlyPortrait
                              ? Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    _bar(
                                      12,
                                      2.5,
                                      AppTheme.subtleText,
                                      const EdgeInsets.only(top: 6),
                                    ),
                                    _bar(
                                      14,
                                      2.5,
                                      AppTheme.secondaryText,
                                      const EdgeInsets.only(bottom: 6),
                                    ),
                                  ],
                                )
                              : Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    _bar(
                                      2.5,
                                      12,
                                      AppTheme.subtleText,
                                      const EdgeInsets.only(left: 6),
                                    ),
                                    _bar(
                                      2.5,
                                      14,
                                      AppTheme.secondaryText,
                                      const EdgeInsets.only(right: 6),
                                    ),
                                  ],
                                ),
                        ),
                        Transform.rotate(
                          angle: _arrowSweep.value,
                          child: CustomPaint(
                            size: const Size(156, 156),
                            painter: _OpposingArrowsPainter(
                              clockwise: _isCurrentlyPortrait,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Rotate your phone',
                    style: TextStyle(
                      color: AppTheme.secondaryText,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      fontFamily: AppTheme.fontFamily,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _bar(double w, double h, Color color, EdgeInsets margin) {
    return Container(
      width: w,
      height: h,
      margin: margin,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class _OpposingArrowsPainter extends CustomPainter {
  final bool clockwise;

  const _OpposingArrowsPainter({required this.clockwise});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.42;
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.50)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final sweep = clockwise ? math.pi * 0.42 : -math.pi * 0.42;
    final start1 = clockwise ? -math.pi * 0.62 : -math.pi * 0.20;

    // Two opposite rounded arcs forming a symmetric rotation ring.
    _drawArcWithArrow(canvas, center, radius, start1, sweep, paint);
    _drawArcWithArrow(canvas, center, radius, start1 + math.pi, sweep, paint);
  }

  void _drawArcWithArrow(
    Canvas canvas,
    Offset center,
    double radius,
    double startAngle,
    double sweepAngle,
    Paint paint,
  ) {
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      paint,
    );

    final tipAngle = startAngle + sweepAngle;
    final tip = Offset(
      center.dx + radius * math.cos(tipAngle),
      center.dy + radius * math.sin(tipAngle),
    );
    final tangentAngle = tipAngle + (clockwise ? math.pi / 2 : -math.pi / 2);
    const arrowLen = 7.0;
    const wingAngle = 0.55;

    final p1 = Offset(
      tip.dx - arrowLen * math.cos(tangentAngle - wingAngle),
      tip.dy - arrowLen * math.sin(tangentAngle - wingAngle),
    );
    final p2 = Offset(
      tip.dx - arrowLen * math.cos(tangentAngle + wingAngle),
      tip.dy - arrowLen * math.sin(tangentAngle + wingAngle),
    );

    canvas.drawLine(tip, p1, paint);
    canvas.drawLine(tip, p2, paint);
  }

  @override
  bool shouldRepaint(covariant _OpposingArrowsPainter oldDelegate) =>
      oldDelegate.clockwise != clockwise;
}
