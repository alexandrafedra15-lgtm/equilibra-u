import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/animated_widgets.dart';
import '../../../core/widgets/app_button.dart';

class HealthScreen extends StatefulWidget {
  final AppState appState;

  const HealthScreen({super.key, required this.appState});

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _pulseAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.3), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.3, end: 0.95), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.95, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _onWaterTap() {
    widget.appState.addWaterGlass();
    _pulseCtrl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final metrics = widget.appState.healthMetrics;

    return Scaffold(
      backgroundColor: AppTheme.bgSand,
      appBar: AppBar(
        backgroundColor: AppTheme.bgSand,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: null,
        toolbarHeight: 0,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: AppTheme.screenPaddingHorizontal,
          vertical: 20,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Encabezado simple con racha ─────────────────────────────
            FadeSlideIn(
              delay: const Duration(milliseconds: 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('EQUILIBRIO', style: AppTheme.sectionTitleStyle),
                  const SizedBox(height: 4),
                  Text(
                    '${metrics.healthStreakDays} días en equilibrio',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppTheme.sectionSpacing),

            // ── AGUA ─────────────────────────────────────────────────────
            FadeSlideIn(
              delay: const Duration(milliseconds: 60),
              child: Text('AGUA', style: AppTheme.sectionTitleStyle),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              delay: const Duration(milliseconds: 100),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: AppTheme.cardDecoration,
                child: Column(
                  children: [
                    // Drops row (interactive with 350ms bottom-up fill animation)
                    AnimatedBuilder(
                      animation: _pulseAnim,
                      builder: (context, _) {
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: List.generate(metrics.waterGlassesTarget, (i) {
                            final filled = i < metrics.waterGlassesCurrent;
                            final isJustFilled = i == metrics.waterGlassesCurrent - 1;
                            final scale = (isJustFilled && _pulseCtrl.isAnimating)
                                ? _pulseAnim.value
                                : 1.0;
                            return GestureDetector(
                              onTap: filled ? null : _onWaterTap,
                              child: Transform.scale(
                                scale: scale,
                                child: TweenAnimationBuilder<double>(
                                  tween: Tween<double>(begin: 0.0, end: filled ? 1.0 : 0.0),
                                  duration: const Duration(milliseconds: 350),
                                  curve: Curves.easeOutCubic,
                                  builder: (context, fillProgress, _) {
                                    return Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        const Icon(
                                          Icons.water_drop_outlined,
                                          size: 28,
                                          color: AppTheme.borderSubtle,
                                        ),
                                        if (fillProgress > 0)
                                          ClipRect(
                                            clipper: _WaterDropClipper(fillProgress),
                                            child: const Icon(
                                              Icons.water_drop_rounded,
                                              size: 28,
                                              color: AppTheme.water,
                                            ),
                                          ),
                                      ],
                                    );
                                  },
                                ),
                              ),
                            );
                          }),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    // Add water button
                    AppButton(
                      text: '+ Vaso de agua',
                      variant: AppButtonVariant.secondary,
                      width: double.infinity,
                      height: 48,
                      onTap: _onWaterTap,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppTheme.sectionSpacing),

            // ── SUEÑO ─────────────────────────────────────────────────────
            FadeSlideIn(
              delay: const Duration(milliseconds: 160),
              child: Text('SUEÑO', style: AppTheme.sectionTitleStyle),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              delay: const Duration(milliseconds: 200),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: AppTheme.cardDecoration,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Big value
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      transitionBuilder: (child, anim) =>
                          FadeTransition(opacity: anim, child: child),
                      child: Text(
                        '${metrics.sleepHoursLastNight} h',
                        key: ValueKey(metrics.sleepHoursLastNight),
                        style: AppTheme.metricNumberColored(AppTheme.sleep),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Meta: ${metrics.sleepHoursTarget} h',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 14),
                    Slider(
                      value: metrics.sleepHoursLastNight,
                      min: 3.0,
                      max: 12.0,
                      divisions: 18,
                      activeColor: AppTheme.sleep,
                      label: '${metrics.sleepHoursLastNight}h',
                      onChanged: (val) => widget.appState
                          .updateSleep(double.parse(val.toStringAsFixed(1))),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppTheme.sectionSpacing),

            // ── MOVIMIENTO ───────────────────────────────────────────────
            FadeSlideIn(
              delay: const Duration(milliseconds: 260),
              child: Text('MOVIMIENTO', style: AppTheme.sectionTitleStyle),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              delay: const Duration(milliseconds: 300),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: AppTheme.cardDecoration,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Value display
                    Text(
                      '${metrics.exerciseMinutesCurrent} / ${metrics.exerciseMinutesTarget} min',
                      style: AppTheme.metricNumberColored(AppTheme.movement),
                    ),
                    const SizedBox(height: 14),
                    // Single progress bar
                    AnimatedProgressBar(
                      value: metrics.exerciseProgress,
                      color: AppTheme.movement,
                      height: 7,
                      duration: const Duration(milliseconds: 1100),
                    ),
                    const SizedBox(height: 16),
                    // Activity chips
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildExerciseChip('15m Caminata', 15),
                        _buildExerciseChip('30m Ejercicio', 30),
                        _buildExerciseChip('20m Yoga', 20),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildExerciseChip(String label, int minutes) {
    return BounceTap(
      onTap: () => widget.appState.logExercise(minutes),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.tint(AppTheme.movement),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: AppTheme.movement,
            fontSize: 11,
          ),
        ),
      ),
    );
  }
}

class _WaterDropClipper extends CustomClipper<Rect> {
  final double progress;
  const _WaterDropClipper(this.progress);

  @override
  Rect getClip(Size size) {
    final top = size.height * (1.0 - progress.clamp(0.0, 1.0));
    return Rect.fromLTRB(0, top, size.width, size.height);
  }

  @override
  bool shouldReclip(_WaterDropClipper oldClipper) => oldClipper.progress != progress;
}
