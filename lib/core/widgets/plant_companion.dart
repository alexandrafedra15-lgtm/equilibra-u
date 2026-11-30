import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../copy/phrases.dart';
import '../theme/app_theme.dart';
import 'animated_widgets.dart';

class PlantCompanion extends StatefulWidget {
  final int level;
  final double size;
  final bool animate;

  const PlantCompanion({
    super.key,
    required this.level,
    required this.size,
    this.animate = true,
  });

  @override
  State<PlantCompanion> createState() => _PlantCompanionState();
}

class _PlantCompanionState extends State<PlantCompanion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _swayController;
  late final AnimationController _growthController;
  late final Animation<double> _growthScale;
  late final Listenable _plantAnimations;
  Timer? _blinkTimer;
  Timer? _blinkEndTimer;
  Timer? _phraseTimer;
  bool _motionEnabled = false;
  bool _isBlinking = false;
  bool _showPhrase = false;
  String _phrase = '';

  @override
  void initState() {
    super.initState();
    _swayController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    _growthController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _growthScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.2)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.2, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 50,
      ),
    ]).animate(_growthController);
    _plantAnimations = Listenable.merge([_swayController, _growthController]);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateMotion(widget.animate &&
        !(MediaQuery.maybeOf(context)?.disableAnimations ?? false));
  }

  @override
  void didUpdateWidget(covariant PlantCompanion oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateMotion(widget.animate &&
        !(MediaQuery.maybeOf(context)?.disableAnimations ?? false));
    if (widget.level > oldWidget.level && _motionEnabled) {
      _growthController.forward(from: 0);
    }
  }

  void _updateMotion(bool enabled) {
    if (_motionEnabled == enabled) return;
    _motionEnabled = enabled;
    _blinkTimer?.cancel();
    _blinkEndTimer?.cancel();
    if (enabled) {
      _swayController.repeat();
      _blinkTimer = Timer.periodic(const Duration(milliseconds: 3900), (_) {
        if (!mounted) return;
        setState(() => _isBlinking = true);
        _blinkEndTimer?.cancel();
        _blinkEndTimer = Timer(const Duration(milliseconds: 140), () {
          if (mounted) setState(() => _isBlinking = false);
        });
      });
    } else {
      _swayController.stop();
      _swayController.value = 0;
      _growthController.stop();
      _growthController.value = 0;
      _isBlinking = false;
    }
  }

  void _onTap() {
    _phraseTimer?.cancel();
    setState(() {
      _phrase = AppPhrases.plantTap(widget.level);
      _showPhrase = true;
    });
    _phraseTimer = Timer(const Duration(milliseconds: 1750), () {
      if (mounted) setState(() => _showPhrase = false);
    });
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _blinkEndTimer?.cancel();
    _phraseTimer?.cancel();
    _swayController.dispose();
    _growthController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tapTargetSize = math.max(widget.size, 48).toDouble();
    final duration =
        _motionEnabled ? const Duration(milliseconds: 250) : Duration.zero;
    return BounceTap(
      scaleFactor: 0.92,
      onTap: _onTap,
      child: SizedBox(
        width: tapTargetSize,
        height: tapTargetSize,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _plantAnimations,
              builder: (_, child) {
                final angle = _motionEnabled
                    ? math.sin(_swayController.value * math.pi * 2) *
                        (1.5 * math.pi / 180)
                    : 0.0;
                return Transform.scale(
                  scale: _motionEnabled ? _growthScale.value : 1,
                  child: Transform.rotate(angle: angle, child: child),
                );
              },
              child: CustomPaint(
                size: Size.square(widget.size),
                painter: _PlantPainter(
                  level: widget.level,
                  blinking: _isBlinking,
                ),
              ),
            ),
            Positioned(
              left: -widget.size * 2.2,
              right: -widget.size * 2.2,
              top: -widget.size * 0.08,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _showPhrase ? 1 : 0,
                  duration: duration,
                  child: Center(
                    child: Container(
                      constraints: BoxConstraints(
                        maxWidth: math.max(widget.size * 2.2, 150),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceCard,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: Text(
                        _phrase,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: AppTheme.fontSans,
                          fontSize: 11,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlantPainter extends CustomPainter {
  final int level;
  final bool blinking;

  _PlantPainter({required this.level, required this.blinking});

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height);
    canvas.save();
    canvas.scale(scale, scale);

    final stage = level <= 2
        ? 0
        : level <= 5
            ? 1
            : level <= 9
                ? 2
                : 3;
    final leafPaint = Paint()..color = AppTheme.leaf;
    final darkLeafPaint = Paint()..color = AppTheme.primary;

    void stem(Offset from, Offset to, {double width = 0.035}) {
      canvas.drawLine(
        from,
        to,
        Paint()
          ..color = AppTheme.primaryDark
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }

    void leaf(Offset base, Offset tip, double width, Paint paint) {
      final direction = tip - base;
      final perpendicular = Offset(-direction.dy, direction.dx);
      final path = Path()
        ..moveTo(base.dx, base.dy)
        ..quadraticBezierTo(
          base.dx + direction.dx * 0.35 + perpendicular.dx * width,
          base.dy + direction.dy * 0.35 + perpendicular.dy * width,
          tip.dx,
          tip.dy,
        )
        ..quadraticBezierTo(
          base.dx + direction.dx * 0.65 - perpendicular.dx * width,
          base.dy + direction.dy * 0.65 - perpendicular.dy * width,
          base.dx,
          base.dy,
        )
        ..close();
      canvas.drawPath(path, paint);
    }

    if (stage == 0) {
      stem(const Offset(0.5, 0.74), const Offset(0.5, 0.49));
      leaf(const Offset(0.5, 0.59), const Offset(0.27, 0.43), 0.18, leafPaint);
      leaf(const Offset(0.5, 0.56), const Offset(0.74, 0.38), 0.18,
          darkLeafPaint);
    } else if (stage == 1) {
      stem(const Offset(0.5, 0.74), const Offset(0.5, 0.34), width: 0.04);
      leaf(const Offset(0.5, 0.61), const Offset(0.20, 0.50), 0.18, leafPaint);
      leaf(const Offset(0.5, 0.56), const Offset(0.79, 0.43), 0.18,
          darkLeafPaint);
      leaf(const Offset(0.5, 0.43), const Offset(0.29, 0.30), 0.16,
          darkLeafPaint);
      leaf(const Offset(0.5, 0.39), const Offset(0.70, 0.25), 0.16, leafPaint);
    } else if (stage == 2) {
      stem(const Offset(0.5, 0.74), const Offset(0.5, 0.23), width: 0.045);
      leaf(const Offset(0.5, 0.64), const Offset(0.13, 0.56), 0.20, leafPaint);
      leaf(const Offset(0.5, 0.60), const Offset(0.87, 0.49), 0.20,
          darkLeafPaint);
      leaf(const Offset(0.5, 0.49), const Offset(0.20, 0.39), 0.18,
          darkLeafPaint);
      leaf(const Offset(0.5, 0.44), const Offset(0.81, 0.31), 0.18, leafPaint);
      leaf(const Offset(0.5, 0.33), const Offset(0.36, 0.19), 0.16, leafPaint);
      leaf(const Offset(0.5, 0.30), const Offset(0.66, 0.14), 0.16,
          darkLeafPaint);
      _drawFlower(canvas, const Offset(0.5, 0.19));
    } else {
      stem(const Offset(0.5, 0.74), const Offset(0.5, 0.26), width: 0.055);
      stem(const Offset(0.5, 0.54), const Offset(0.25, 0.36), width: 0.035);
      stem(const Offset(0.5, 0.53), const Offset(0.75, 0.35), width: 0.035);
      leaf(const Offset(0.5, 0.34), const Offset(0.15, 0.36), 0.20, leafPaint);
      leaf(const Offset(0.5, 0.34), const Offset(0.28, 0.13), 0.19,
          darkLeafPaint);
      leaf(const Offset(0.5, 0.34), const Offset(0.50, 0.08), 0.20, leafPaint);
      leaf(const Offset(0.5, 0.34), const Offset(0.73, 0.13), 0.19,
          darkLeafPaint);
      leaf(const Offset(0.5, 0.34), const Offset(0.87, 0.36), 0.20, leafPaint);
      leaf(const Offset(0.25, 0.36), const Offset(0.11, 0.28), 0.13,
          darkLeafPaint);
      leaf(const Offset(0.75, 0.35), const Offset(0.90, 0.27), 0.13,
          darkLeafPaint);
      _drawFlower(canvas, const Offset(0.5, 0.10));
    }

    _drawPot(canvas);
    _drawFace(canvas, blinking);
    canvas.restore();
  }

  void _drawPot(Canvas canvas) {
    final potPath = Path()
      ..moveTo(0.27, 0.72)
      ..lineTo(0.73, 0.72)
      ..lineTo(0.66, 0.96)
      ..quadraticBezierTo(0.5, 1.0, 0.34, 0.96)
      ..close();
    canvas.drawPath(potPath, Paint()..color = AppTheme.accentRose);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0.24, 0.69, 0.52, 0.09),
        const Radius.circular(0.035),
      ),
      Paint()..color = AppTheme.tomato,
    );
    canvas.drawOval(
      const Rect.fromLTWH(0.28, 0.70, 0.44, 0.045),
      Paint()..color = AppTheme.primaryDark,
    );
  }

  void _drawFace(Canvas canvas, bool blink) {
    final eyePaint = Paint()..color = AppTheme.primaryDark;
    const eyeY = 0.84;
    if (blink) {
      final linePaint = Paint()
        ..color = AppTheme.primaryDark
        ..strokeWidth = 0.012
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
          const Offset(0.42, 0.84), const Offset(0.46, 0.84), linePaint);
      canvas.drawLine(
          const Offset(0.54, 0.84), const Offset(0.58, 0.84), linePaint);
    } else {
      canvas.drawCircle(const Offset(0.44, eyeY), 0.017, eyePaint);
      canvas.drawCircle(const Offset(0.56, eyeY), 0.017, eyePaint);
    }
    final smile = Path()
      ..moveTo(0.45, 0.88)
      ..quadraticBezierTo(0.5, 0.93, 0.55, 0.88);
    canvas.drawPath(
      smile,
      Paint()
        ..color = AppTheme.primaryDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.012
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawFlower(Canvas canvas, Offset center) {
    final petalColor = level.isEven ? AppTheme.tomato : AppTheme.accentSand;
    final petalPaint = Paint()..color = petalColor;
    final centerPaint = Paint()..color = AppTheme.accentSand;
    const petalRadius = 0.045;
    const orbit = 0.045;
    for (var i = 0; i < 5; i++) {
      final angle = i * math.pi * 2 / 5;
      canvas.drawCircle(
        Offset(center.dx + math.cos(angle) * orbit,
            center.dy + math.sin(angle) * orbit),
        petalRadius,
        petalPaint,
      );
    }
    canvas.drawCircle(center, 0.035, centerPaint);
  }

  @override
  bool shouldRepaint(covariant _PlantPainter oldDelegate) =>
      oldDelegate.level != level || oldDelegate.blinking != blinking;
}
