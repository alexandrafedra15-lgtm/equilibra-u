import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/shine.dart';
import '../models/user_stats.dart';
import 'edit_profile_screen.dart';
import '../../auth/presentation/login_screen.dart';
import '../../../core/widgets/animated_widgets.dart';
import '../../../core/services/app_sound.dart';
import '../../../core/widgets/plant_companion.dart';
import '../../../core/copy/phrases.dart';
import '../../onboarding/presentation/usage_tour_overlay.dart';

class ProfileScreen extends StatelessWidget {
  final AppState appState;

  const ProfileScreen({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final stats = appState.userStats;
    final isGuest = appState.currentUser?.isGuest ?? true;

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
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.screenPaddingHorizontal,
          vertical: 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header: avatar + nombre + carrera en fila ──────────────
            FadeSlideIn(
              index: 0,
              child: Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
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
                        fontSize: 28,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stats.studentName,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          stats.career,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (appState.canvasService.isConnected && !appState.canvasService.isDemoMode)
                          Text(
                            'Conectado a Canvas',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontSize: 11,
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          )
                        else if (isGuest)
                          Text(
                            'Invitado',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontSize: 11,
                              color: AppTheme.iconInactive,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppTheme.sectionSpacing),

            // ── Nivel + XP ───────────────────────────────────────────
            Text('PROGRESO', style: AppTheme.sectionTitleStyle),
            const SizedBox(height: 12),
            FadeSlideIn(
              index: 1,
              child: AnimatedBuilder(
                animation: appState,
                builder: (context, _) {
                  final currentStats = appState.userStats;
                  return Container(
                    padding: const EdgeInsets.all(20),
                    decoration: AppTheme.cardDecoration,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        PlantCompanion(
                          level: currentStats.currentLevel,
                          size: 110,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Nivel ${currentStats.currentLevel}',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontFamily: AppTheme.fontSerif,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 14),
                        Shine(
                          period: const Duration(milliseconds: 900),
                          intensity: 0.35,
                          once: true,
                          child: AnimatedProgressBar(
                            value: currentStats.levelProgress,
                            color: AppTheme.accentSand,
                            height: 8,
                            duration: const Duration(milliseconds: 1200),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${currentStats.xpToNextLevel - currentStats.xpInCurrentLevel} XP para crecer',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        if (currentStats.currentXp == 0) ...[
                          const SizedBox(height: 8),
                          Text(
                            AppPhrases.focusSuggestion(),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppTheme.textSecondary,
                                ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: AppTheme.sectionSpacing),

            // ── Rachas en una sola tarjeta ───────────────────────────
            Text('RACHAS', style: AppTheme.sectionTitleStyle),
            const SizedBox(height: 12),
            FadeSlideIn(
              index: 2,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: AppTheme.cardDecoration,
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildStreakColumn(
                          context,
                          'Estudio',
                          stats.studyStreakDays,
                          'Tareas completadas',
                          AppTheme.accentRose,
                        ),
                      ),
                      VerticalDivider(
                        color: AppTheme.borderSubtle,
                        width: 32,
                        thickness: 1,
                      ),
                      Expanded(
                        child: _buildStreakColumn(
                          context,
                          'Salud',
                          appState.healthMetrics.healthStreakDays,
                          'Agua, sueño y ejercicio',
                          AppTheme.leaf,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: AppTheme.sectionSpacing),

            // ── Logros compactos ─────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('LOGROS', style: AppTheme.sectionTitleStyle),
                AppButton.text(
                  text: 'Ver todos',
                  height: 36,
                  onTap: () => _showAllAchievements(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              index: 3,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: AppTheme.cardDecoration,
                child: Column(
                  children: stats.achievements
                      .take(3)
                      .map((ach) => _buildCompactAchievement(context, ach))
                      .toList(),
                ),
              ),
            ),

            const SizedBox(height: AppTheme.sectionSpacing),

            // ── Estado de Canvas LMS ──────────────────────────────────
            if (appState.canvasService.isConnected) ...[
              Text('INTEGRACIÓN INSTITUCIONAL', style: AppTheme.sectionTitleStyle),
              const SizedBox(height: 12),
              FadeSlideIn(
                index: 4,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppTheme.cardDecoration,
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppTheme.tint(AppTheme.canvasBrand),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.school_rounded,
                          color: AppTheme.canvasBrand,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Canvas conectado',
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            Text(
                              appState.canvasService.isDemoMode
                                  ? 'Modo demo activo'
                                  : (appState.canvasService.canvasDomain ?? 'Institucional'),
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AppButton.text(
                        text: 'Desconectar',
                        height: 36,
                        onTap: () => _confirmDisconnectCanvas(context, appState),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.sectionSpacing),
            ],

            // ── Sonidos ───────────────────────────────────────────────
            FadeSlideIn(
              index: 5,
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.volume_up_rounded,
                        color: AppTheme.textSecondary, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text('Sonidos',
                          style: Theme.of(context).textTheme.bodyMedium),
                    ),
                    StatefulBuilder(
                      builder: (context, setLocal) => Switch(
                        value: AppSound().isEnabled,
                        activeColor: AppTheme.primary,
                        onChanged: (val) {
                          AppSound().setEnabled(val);
                          setLocal(() {});
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Recordatorios de Canvas ──────────────────────────────
            FadeSlideIn(
              index: 5,
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.notifications_active_outlined,
                        color: AppTheme.textSecondary, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text('Recordatorios de Canvas',
                          style: Theme.of(context).textTheme.bodyMedium),
                    ),
                    Switch(
                      value: appState.canvasRemindersEnabled,
                      activeColor: AppTheme.primary,
                      onChanged: (val) {
                        appState.toggleCanvasReminders(val);
                      },
                    ),
                  ],
                ),
              ),
            ),

            FadeSlideIn(
              index: 6,
              child: BounceTap(
                onTap: () => _showUsageTour(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: AppTheme.tint(AppTheme.primary),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.menu_book_outlined,
                          size: 18, color: AppTheme.primary),
                      const SizedBox(width: 8),
                      Text(
                        'Ver guía de uso',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: AppTheme.primary,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ── Exportar ficha ────────────────────────────────────────
            FadeSlideIn(
              index: 7,
              child: BounceTap(
                onTap: () => _showExportDialog(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: AppTheme.tint(AppTheme.primary),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.file_download_outlined,
                          size: 18, color: AppTheme.primary),
                      const SizedBox(width: 8),
                      Text(
                        'Exportar Ficha de Balance',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ── Cerrar sesión ─────────────────────────────────────────
            FadeSlideIn(
              index: 8,
              child: BounceTap(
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
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.logout_rounded,
                          size: 16, color: AppTheme.textSecondary),
                      const SizedBox(width: 8),
                      Text(
                        'Cambiar Cuenta / Cerrar Sesión',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildStreakColumn(
    BuildContext context,
    String title,
    int days,
    String desc,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: color,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            AnimatedCounter(
              value: days,
              style: AppTheme.metricNumberColored(color).copyWith(fontSize: 28),
            ),
            const SizedBox(width: 4),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                'días',
                style: TextStyle(
                  fontFamily: AppTheme.fontSans,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color.withOpacity(0.7),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          desc,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 10),
        ),
      ],
    );
  }

  Widget _buildCompactAchievement(BuildContext context, UserAchievement ach) {
    final isUnlocked = ach.isUnlocked;
    final achColor = _achColor(ach.id, ach.title);
    final achIcon = _achIcon(ach.id, ach.title);

    return BounceTap(
      onTap: () => _showAllAchievements(context),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            isUnlocked
                ? Shine(
                    period: const Duration(milliseconds: 900),
                    intensity: 0.35,
                    once: true,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.tint(achColor),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        achIcon,
                        color: achColor,
                        size: 20,
                      ),
                    ),
                  )
                : Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppTheme.surfaceSubtle,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock_outline_rounded,
                      color: AppTheme.iconInactive,
                      size: 20,
                    ),
                  ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                ach.title,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: isUnlocked ? AppTheme.textPrimary : AppTheme.textSecondary,
                  fontSize: 13,
                ),
              ),
            ),
            if (isUnlocked)
              Icon(Icons.check_circle_rounded,
                  size: 16, color: achColor),
          ],
        ),
      ),
    );
  }

  IconData _achIcon(String id, String title) {
    final lower = '$id $title'.toLowerCase();
    if (lower.contains('racha') || lower.contains('fuego') || lower.contains('streak')) {
      return Icons.local_fire_department_rounded;
    }
    if (lower.contains('agua') || lower.contains('hydrat')) {
      return Icons.water_drop_rounded;
    }
    if (lower.contains('sueño') || lower.contains('sleep')) {
      return Icons.nights_stay_rounded;
    }
    if (lower.contains('canvas') || lower.contains('sync')) {
      return Icons.school_rounded;
    }
    return Icons.star_rounded;
  }

  Color _achColor(String id, String title) {
    final lower = '$id $title'.toLowerCase();
    if (lower.contains('racha') || lower.contains('fuego') || lower.contains('streak')) {
      return AppTheme.accentRose;
    }
    if (lower.contains('agua') || lower.contains('hydrat')) {
      return AppTheme.water;
    }
    if (lower.contains('sueño') || lower.contains('sleep')) {
      return AppTheme.sleep;
    }
    return AppTheme.accentSand;
  }

  void _showAllAchievements(BuildContext context) {
    final stats = appState.userStats;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        expand: false,
        builder: (_, scrollCtrl) => Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.borderSubtle,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'Todos los Logros',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                controller: scrollCtrl,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                itemCount: stats.achievements.length,
                itemBuilder: (_, i) {
                  final ach = stats.achievements[i];
                  final isUnlocked = ach.isUnlocked;
                  final achColor = _achColor(ach.id, ach.title);
                  final achIcon = _achIcon(ach.id, ach.title);
                  return BounceTap(
                    onTap: () {},
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isUnlocked
                            ? AppTheme.tint(achColor)
                            : AppTheme.surfaceCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isUnlocked
                              ? achColor.withOpacity(0.3)
                              : AppTheme.borderSubtle,
                        ),
                      ),
                      child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: isUnlocked
                                ? AppTheme.tint(achColor)
                                : AppTheme.surfaceSubtle,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            isUnlocked ? achIcon : Icons.lock_outline_rounded,
                            color: isUnlocked ? achColor : AppTheme.iconInactive,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ach.title,
                                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                  color: isUnlocked
                                      ? AppTheme.textPrimary
                                      : AppTheme.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                ach.description,
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          isUnlocked
                              ? Icons.verified_rounded
                              : Icons.lock_rounded,
                          color: isUnlocked ? achColor : AppTheme.iconInactive,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showUsageTour(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog.fullscreen(
        child: UsageTourOverlay(
          onFinish: () async {
            await appState.storage.setUsageTourDone(true);
            if (dialogContext.mounted) Navigator.of(dialogContext).pop();
          },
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.description_outlined, color: AppTheme.primary),
            const SizedBox(width: 8),
            Text('Ficha de Rendimiento',
                style: Theme.of(context).textTheme.titleMedium),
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
                style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    color: AppTheme.textPrimary),
              ),
            ),
          ),
        ),
        actions: [
          AppButton.text(
            text: 'Cerrar',
            height: 44,
            onTap: () => Navigator.of(ctx).pop(),
          ),
          AppButton(
            text: 'Copiar Reporte',
            height: 44,
            icon: const Icon(Icons.copy, size: 16, color: Colors.white),
            onTap: () {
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

  void _confirmDisconnectCanvas(BuildContext context, AppState appState) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppTheme.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        ),
        title: Text(
          '¿Desconectar Canvas?',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        content: const Text(
          'Se eliminarán las credenciales de Canvas guardadas. Tus tareas locales existentes se mantendrán.',
        ),
        actions: [
          AppButton.text(
            text: 'Cancelar',
            onTap: () => Navigator.of(dialogCtx).pop(),
          ),
          AppButton.text(
            text: 'Desconectar',
            onTap: () async {
              Navigator.of(dialogCtx).pop();
              await appState.disconnectCanvas();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Canvas desconectado.'),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}
