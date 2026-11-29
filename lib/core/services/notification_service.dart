import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../features/tasks/models/task_model.dart';

/// Servicio centralizado de Notificaciones Locales para Equilibra-U.
/// Cumple con el requerimiento de notificaciones para entregas, agua y pomodoro.
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;

    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _notificationsPlugin.initialize(initSettings);

      // Solicitar permisos en Android 13+
      final androidPlatform = _notificationsPlugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlatform?.requestNotificationsPermission();

      _isInitialized = true;
    } catch (_) {}
  }

  // ─── Canales y Tipos de Notificación ───────────────────────────────────────

  Future<void> showWaterReminder({int glassesRemaining = 4}) async {
    await _showNotification(
      id: 101,
      title: 'Pausa de Hidratación',
      body: 'Tu cuerpo y memoria necesitan balance. Te faltan $glassesRemaining vasos para tu meta diaria.',
    );
  }

  Future<void> showTaskDueReminder({required String taskTitle, required String courseName}) async {
    await _showNotification(
      id: 102,
      title: 'Entrega Próxima en Canvas',
      body: '$courseName: "$taskTitle" vence pronto. ¡Revisa tus pendientes!',
    );
  }

  Future<void> showPomodoroCompleted({required String courseName}) async {
    await _showNotification(
      id: 103,
      title: '¡Sesión de Estudio Completada!',
      body: 'Gran concentración en $courseName (+50 XP). Tómate 5 minutos de descanso.',
    );
  }

  Future<void> showAchievementUnlocked({required String achievementTitle}) async {
    await _showNotification(
      id: 104,
      title: '¡Nuevo Logro Desbloqueado!',
      body: 'Has alcanzado: "$achievementTitle". ¡Sigue manteniendo tu equilibrio!',
    );
  }

  Future<void> _showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    try {
      const androidDetails = AndroidNotificationDetails(
        'equilibra_u_channel',
        'Recordatorios de Bienestar & Estudio',
        channelDescription: 'Alertas de tareas, pausas activas e hidratación estudiantil',
        importance: Importance.high,
        priority: Priority.high,
      );

      const iosDetails = DarwinNotificationDetails();

      const details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _notificationsPlugin.show(id, title, body, details);
    } catch (_) {}
  }

  int taskIdToNotificationId(String taskId, [int offset = 0]) {
    return (taskId.hashCode.abs() % 100000) * 10 + offset;
  }

  Future<void> cancelTaskReminder(String taskId) async {
    try {
      await _notificationsPlugin.cancel(taskIdToNotificationId(taskId, 0));
      await _notificationsPlugin.cancel(taskIdToNotificationId(taskId, 1));
      await _notificationsPlugin.cancel(taskIdToNotificationId(taskId, 2));
    } catch (_) {}
  }

  Future<void> scheduleTaskReminder(TaskModel task) async {
    // Implementación detallada con zonedSchedule en Parte 3
  }
}
