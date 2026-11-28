import 'package:flutter/material.dart';

/// Efecto de brillo diagonal sutil (Shimmer / Shine)
class Shine extends StatefulWidget {
  final Widget child;
  final Duration period;
  final double intensity;
  final bool once;

  const Shine({
    super.key,
    required this.child,
    this.period = const Duration(seconds: 4),
    this.intensity = 0.25,
    this.once = false,
  });

  @override
  State<Shine> createState() => _ShineState();
}

class _ShineState extends State<Shine> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.period);

    // El destello dura 800 ms dentro del período total
    final totalMs = widget.period.inMilliseconds;
    final flashFraction = totalMs > 800 ? (800.0 / totalMs).clamp(0.05, 1.0) : 1.0;

    _anim = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: Interval(0.0, flashFraction, curve: Curves.easeInOut),
      ),
    );

    if (widget.once) {
      _ctrl.forward();
    } else {
      _ctrl.repeat();
    }
  }

  @override
  void didUpdateWidget(Shine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.once && !oldWidget.once) {
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) return widget.child;

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _anim,
        builder: (context, child) {
          final p = _anim.value;
          // Si está fuera del rango del destello (espera el resto del periodo)
          if (p < -0.8 || p > 1.8) {
            return child!;
          }

          return ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) {
              return LinearGradient(
                begin: const Alignment(-1.5, -1.5),
                end: const Alignment(1.5, 1.5),
                stops: [
                  (p - 0.25).clamp(0.0, 1.0),
                  p.clamp(0.0, 1.0),
                  (p + 0.25).clamp(0.0, 1.0),
                ],
                colors: [
                  Colors.transparent,
                  Colors.white.withOpacity(widget.intensity),
                  Colors.transparent,
                ],
              ).createShader(bounds);
            },
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}

/// Esqueleto con destello para estados de carga (#EFE8D8)
class ShimmerSkeleton extends StatelessWidget {
  final double? width;
  final double height;
  final double borderRadius;

  const ShimmerSkeleton({
    super.key,
    this.width,
    this.height = 18.0,
    this.borderRadius = 12.0,
  });

  @override
  Widget build(BuildContext context) {
    return Shine(
      period: const Duration(milliseconds: 1400),
      intensity: 0.35,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFFEFE8D8),
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}
