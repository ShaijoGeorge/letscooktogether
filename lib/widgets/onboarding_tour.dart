import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';

/// A single step in the interactive onboarding spotlight tour.
class OnboardingStep {
  final GlobalKey? targetKey;
  final IconData? icon;
  final String title;
  final String description;

  const OnboardingStep({
    this.targetKey,
    this.icon,
    required this.title,
    required this.description,
  });
}

/// Full-screen spotlight overlay that guides users through buttons and features.
class OnboardingTour extends StatefulWidget {
  final List<OnboardingStep> steps;
  final VoidCallback onComplete;

  const OnboardingTour({
    super.key,
    required this.steps,
    required this.onComplete,
  });

  @override
  State<OnboardingTour> createState() => _OnboardingTourState();
}

class _OnboardingTourState extends State<OnboardingTour> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  Rect? _resolveTargetRect(GlobalKey? key) {
    final renderObject = key?.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return null;
    final offset = renderObject.localToGlobal(Offset.zero);
    return offset & renderObject.size;
  }

  void _next() {
    if (_currentIndex + 1 >= widget.steps.length) {
      widget.onComplete();
      return;
    }
    setState(() {
      _currentIndex++;
    });
  }

  void _previous() {
    if (_currentIndex == 0) return;
    setState(() {
      _currentIndex--;
    });
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.steps[_currentIndex];
    final targetRect = _resolveTargetRect(step.targetKey);
    final spotlightRect = targetRect?.inflate(10.0);
    final media = MediaQuery.of(context);
    final screenSize = media.size;
    final safePadding = media.padding;
    final isLast = _currentIndex == widget.steps.length - 1;

    const double cardMaxWidth = 340.0;
    const double horizontalMargin = 20.0;
    final double cardWidth = (screenSize.width - horizontalMargin * 2).clamp(
      240.0,
      cardMaxWidth,
    );

    double? top;
    double? bottom;
    if (spotlightRect != null) {
      if (spotlightRect.center.dy < screenSize.height * 0.5) {
        top = (spotlightRect.bottom + 18.0).clamp(
          safePadding.top + 16.0,
          screenSize.height - safePadding.bottom - 240.0,
        );
      } else {
        bottom = (screenSize.height - spotlightRect.top + 18.0).clamp(
          safePadding.bottom + 16.0,
          screenSize.height - safePadding.top - 240.0,
        );
      }
    }

    final double left = spotlightRect != null
        ? (spotlightRect.center.dx - cardWidth / 2).clamp(
            horizontalMargin,
            screenSize.width - cardWidth - horizontalMargin,
          )
        : (screenSize.width - cardWidth) / 2;

    final card = Container(
      width: cardWidth,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.65),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_currentIndex + 1} / ${widget.steps.length}',
                  style: const TextStyle(
                    color: AppTheme.secondaryText,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    fontFamily: AppTheme.fontFamily,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: widget.onComplete,
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.subtleText,
                  minimumSize: const Size(
                    AppTheme.minTouchTarget,
                    AppTheme.minTouchTarget,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: const Text(
                  'Skip',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    fontFamily: AppTheme.fontFamily,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Column(
              key: ValueKey(_currentIndex),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (step.icon != null) ...[
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(
                          step.icon,
                          color: AppTheme.primaryText,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Text(
                        step.title,
                        style: const TextStyle(
                          color: AppTheme.primaryText,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          fontFamily: AppTheme.fontFamily,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  step.description,
                  style: AppTheme.guideBodyStyle,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(widget.steps.length, (index) {
                  final active = index == _currentIndex;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: active ? 18 : 6,
                    height: 6,
                    margin: const EdgeInsets.only(right: 5),
                    decoration: BoxDecoration(
                      color: active ? AppTheme.primaryText : Colors.white24,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),
              const Spacer(),
              if (_currentIndex > 0)
                TextButton(
                  onPressed: _previous,
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.secondaryText,
                    minimumSize: const Size(
                      AppTheme.minTouchTarget,
                      AppTheme.minTouchTarget,
                    ),
                  ),
                  child: const Text('Back'),
                ),
              const SizedBox(width: 6),
              FilledButton(
                onPressed: _next,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryText,
                  foregroundColor: AppTheme.background,
                  minimumSize: const Size(82, AppTheme.minTouchTarget),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: Text(
                  isLast ? 'Done' : 'Next',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontFamily: AppTheme.fontFamily,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return Positioned.fill(
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _next,
              child: CustomPaint(
                size: Size.infinite,
                painter: _SpotlightPainter(spotlightRect: spotlightRect),
              ),
            ),
            if (spotlightRect == null)
              Center(child: card)
            else
              Positioned(
                top: top,
                bottom: bottom,
                left: left,
                child: card,
              ),
          ],
        ),
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  final Rect? spotlightRect;

  const _SpotlightPainter({required this.spotlightRect});

  @override
  void paint(Canvas canvas, Size size) {
    final fullScreen = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));

    final overlayPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.86)
      ..style = PaintingStyle.fill;

    if (spotlightRect == null) {
      canvas.drawPath(fullScreen, overlayPaint);
      return;
    }

    final rrect = RRect.fromRectAndRadius(
      spotlightRect!,
      const Radius.circular(16),
    );
    final cutout = Path()..addRRect(rrect);
    final dimmed = Path.combine(PathOperation.difference, fullScreen, cutout);

    canvas.drawPath(dimmed, overlayPaint);

    final glowPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0;
    canvas.drawRRect(rrect, glowPaint);

    final borderPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRRect(rrect, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) {
    return oldDelegate.spotlightRect != spotlightRect;
  }
}
