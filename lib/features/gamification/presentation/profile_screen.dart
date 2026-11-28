import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/state/app_state.dart';
import 'edit_profile_screen.dart';
import '../../auth/presentation/login_screen.dart';
import '../../../core/widgets/animated_widgets.dart';

class ProfileScreen extends StatelessWidget {
  final AppState appState;

  const ProfileScreen({Key? key, required this.appState}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final stats = appState.userStats;

    return Scaffold(
      backgroundColor: AppTheme.bgSand,
      appBar: AppBar(
        title: const Text('Mi Perfil'),
        actions: [
          IconButton(
            tooltip: 'Editar Perfil y Metas',
            icon: const Icon(Icons.edit_outlined, color: AppTheme.primary),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => EditProfileScreen(appState: appState),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Avatar and University Info
            FadeSlideIn(
              delay: const Duration(milliseconds: 0),
              child: Center(
                child: Column(
                  children: [
                    Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppTheme.primary, AppTheme.leaf],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primary.withOpacity(0.25),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        stats.studentName.trim().isNotEmpty
                            ? stats.studentName.trim()[0].toUpperCase()
                            : 'U',
                        style: const TextStyle(
                          fontFamily: AppTheme.fontSerif,
                          fontSize: 36,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      stats.studentName,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      stats.career,
                      style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '${stats.university} • ${stats.currentSemester}',
                      style: const TextStyle(
                          fontSize: 12, color: AppTheme.textMuted),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.xpHoney.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '${stats.levelTitle} · Nv. ${stats.currentLevel}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryDark,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: (appState.currentUser?.isVerified ?? false)
                            ? AppTheme.primary.withOpacity(0.1)
                            : AppTheme.borderSubtle.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            (appState.currentUser?.isVerified ?? false)
                                ? Icons.verified_user
                                : Icons.person_outline,
                            size: 13,
                            color: (appState.currentUser?.isVerified ?? false)
                                ? AppTheme.primary
                                : AppTheme.textSub,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            appState.currentUser?.roleLabel ??
                                'Estudiante Institucional Verificado',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: (appState.currentUser?.isVerified ?? false)
                                  ? AppTheme.primary
                                  : AppTheme.textSub,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // XP Progress Card
            FadeSlideIn(
              delay: const Duration(milliseconds: 100),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Nivel ${stats.currentLevel}',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14)),
                        Text(
                          '${stats.xpInCurrentLevel} / ${stats.xpToNextLevel} XP',
                          style: const TextStyle(
                              color: AppTheme.xpHoney,
                              fontWeight: FontWeight.bold,
                              fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    AnimatedProgressBar(
                      value: stats.levelProgress,
                      color: AppTheme.xpHoney,
                      height: 10,
                      duration: const Duration(milliseconds: 1200),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Faltan ${stats.xpToNextLevel - stats.xpInCurrentLevel} XP para Nivel ${stats.currentLevel + 1}',
                      style: const TextStyle(
                          fontSize: 12, color: AppTheme.textMuted),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Streaks Row
            FadeSlideIn(
              delay: const Duration(milliseconds: 180),
              child: Row(
                children: [
                  Expanded(
                    child: _buildStreakTile(
                      'Racha de Estudio',
                      '${stats.studyStreakDays}',
                      'días',
                      'Tareas completadas a tiempo',
                      AppTheme.accentRose,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStreakTile(
                      'Racha de Salud',
                      '${appState.healthMetrics.healthStreakDays}',
                      'días',
                      'Agua, sueño y ejercicio',
                      AppTheme.healthGreen,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Achievements Header
            FadeSlideIn(
              delay: const Duration(milliseconds: 240),
              child: const Align(
                alignment: Alignment.centerLeft,
                child: Text('Medallas & Logros',
                    style: TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 12),

            // Achievement Cards
            ...stats.achievements.asMap().entries.map((entry) {
              final i = entry.key;
              final ach = entry.value;
              return FadeSlideIn(
                delay: Duration(milliseconds: 280 + i * 60),
                child: _AchievementCard(ach: ach),
              );
            }).toList(),
            const SizedBox(height: 24),

            // Export Data Button (Rúbrica Opcional)
            BounceTap(
              onTap: () => _showExportDialog(context),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.primary.withOpacity(0.2)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.file_download_outlined, size: 18, color: AppTheme.primary),
                    SizedBox(width: 8),
                    Text(
                      'Exportar Ficha de Balance y Entregas',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Session & Account Button
            BounceTap(
              onTap: () async {
                await appState.logout();
                if (context.mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (_) => LoginScreen(appState: appState),
                    ),
                    (route) => false,
                  );
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.logout, size: 16, color: AppTheme.textSub),
                    SizedBox(width: 8),
                    Text(
                      'Cambiar Cuenta / Cerrar Sesión',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSub,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showExportDialog(BuildContext context) {
    final stats = appState.userStats;
    final health = appState.healthMetrics;

    final buffer = StringBuffer();
    buffer.writeln('========================================');
    buffer.writeln('EQUILIBRA-U • FICHA DE RENDIMIENTO');
    buffer.writeln('========================================');
    buffer.writeln('Estudiante: ${stats.studentName}');
    buffer.writeln('Universidad: ${stats.university}');
    buffer.writeln('Carrera: ${stats.career} (${stats.currentSemester})');
    buffer.writeln('Rol de Acceso: ${appState.currentUser?.roleLabel ?? "Estudiante Institucional"}');
    buffer.writeln('Nivel Actual: ${stats.currentLevel} (${stats.levelTitle})');
    buffer.writeln('Puntaje XP: ${stats.currentXp} XP');
    buffer.writeln('Racha de Estudio: ${stats.studyStreakDays} días');
    buffer.writeln('Racha de Salud: ${health.healthStreakDays} días');
    buffer.writeln('----------------------------------------');
    buffer.writeln('MÉTRICAS DIARIAS DE BALANCE:');
    buffer.writeln('• Hidratación: ${health.waterGlassesCurrent} de ${health.waterGlassesTarget} vasos');
    buffer.writeln('• Sueño: ${health.sleepHoursLastNight}h (Meta: ${health.sleepHoursTarget}h)');
    buffer.writeln('• Ejercicio: ${health.exerciseMinutesCurrent} min (Meta: ${health.exerciseMinutesTarget} min)');
    buffer.writeln('----------------------------------------');
    buffer.writeln('ENTREGAS ACTIVAS (CANVAS / LOCAL):');
    for (var t in appState.tasks) {
      final mark = t.status.index == 2 ? '[COMPLETADA]' : '[PENDIENTE]';
      buffer.writeln('• $mark ${t.courseName}: ${t.title} (${t.daysRemaining}d restantes)');
    }
    buffer.writeln('========================================');

    final exportText = buffer.toString();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.description_outlined, color: AppTheme.primary),
            SizedBox(width: 8),
            Text('Ficha de Rendimiento', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.bgSand,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: Text(
                exportText,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: AppTheme.textMain),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cerrar'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Copiar Reporte'),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: exportText));
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Reporte copiado al portapapeles.'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStreakTile(
      String title, String value, String unit, String desc, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AnimatedCounter(
                value: int.tryParse(value) ?? 0,
                style: AppTheme.metricNumberColored(color).copyWith(fontSize: 28),
              ),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(unit,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: color.withOpacity(0.7))),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(desc,
              style:
                  const TextStyle(fontSize: 10, color: AppTheme.textMuted)),
        ],
      ),
    );
  }
}

class _AchievementCard extends StatefulWidget {
  final dynamic ach;
  const _AchievementCard({required this.ach});

  @override
  State<_AchievementCard> createState() => _AchievementCardState();
}

class _AchievementCardState extends State<_AchievementCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late Animation<double> _opacity;
  bool _prevUnlocked = false;

  @override
  void initState() {
    super.initState();
    _prevUnlocked = widget.ach.isUnlocked;
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.18), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.18, end: 0.96), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.96, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
    _opacity = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void didUpdateWidget(_AchievementCard old) {
    super.didUpdateWidget(old);
    if (!_prevUnlocked && widget.ach.isUnlocked) {
      _ctrl.forward(from: 0);
      _prevUnlocked = true;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  (IconData, Color) _getAchievementVisual(String id, String title) {
    final lower = '$id $title'.toLowerCase();
    if (lower.contains('streak') || lower.contains('racha') || lower.contains('fuego')) {
      return (Icons.local_fire_department_rounded, AppTheme.accentRose);
    }
    if (lower.contains('hydrat') || lower.contains('agua') || lower.contains('cerebro')) {
      return (Icons.water_drop_rounded, AppTheme.water);
    }
    if (lower.contains('sleep') || lower.contains('sueño') || lower.contains('descanso')) {
      return (Icons.nights_stay_rounded, AppTheme.sleep);
    }
    if (lower.contains('profile') || lower.contains('identidad') || lower.contains('estudio') || lower.contains('carrera')) {
      return (Icons.school_rounded, AppTheme.primary);
    }
    return (Icons.star_rounded, AppTheme.accentSand);
  }

  @override
  Widget build(BuildContext context) {
    final ach = widget.ach;
    final isUnlocked = ach.isUnlocked;
    final (iconData, achColor) = _getAchievementVisual(ach.id, ach.title);

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) => Transform.scale(
        scale: _ctrl.isAnimating ? _scale.value : 1.0,
        child: child,
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isUnlocked
              ? AppTheme.tint(achColor)
              : AppTheme.surfaceCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isUnlocked
                ? achColor.withOpacity(0.35)
                : AppTheme.borderSubtle,
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isUnlocked
                    ? AppTheme.tint(achColor)
                    : AppTheme.surfaceSubtle,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Icon(
                    isUnlocked ? iconData : Icons.lock_outline_rounded,
                    key: ValueKey('${ach.id}_$isUnlocked'),
                    color: isUnlocked
                        ? achColor
                        : AppTheme.iconInactive,
                    size: 22,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ach.title,
                    style: TextStyle(
                      fontFamily: AppTheme.fontSans,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: isUnlocked ? AppTheme.textPrimary : AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    ach.description,
                    style: TextStyle(
                      fontFamily: AppTheme.fontSans,
                      fontSize: 12,
                      color: isUnlocked
                          ? AppTheme.textSecondary
                          : AppTheme.iconInactive,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Icon(
                isUnlocked ? Icons.verified_rounded : Icons.lock_rounded,
                key: ValueKey(isUnlocked),
                color: isUnlocked
                    ? achColor
                    : AppTheme.iconInactive,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
