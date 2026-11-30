import 'package:flutter/material.dart';
import '../widgets/animated_widgets.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';
import '../services/app_sound.dart';
import '../security/security_utils.dart';
import '../../features/tasks/models/task_model.dart';
import '../../features/auth/models/auth_user.dart';
import '../../features/canvas/services/canvas_service.dart';
import '../../features/health/models/health_metrics.dart';
import '../../features/health/models/health_entry.dart';
import '../../features/gamification/models/user_stats.dart';
import '../../features/schedule/models/schedule_block.dart';
import '../theme/app_theme.dart';

class AppState extends ChangeNotifier {
  final CanvasService canvasService = CanvasService();
  final StorageService storage = StorageService();
  late HealthMetrics healthMetrics;
  late UserStats userStats;
  List<HealthEntry> healthEntries = [];
  List<TaskModel> tasks = [];
  List<ScheduleBlock> scheduleBlocks = [];
  bool isSyncingCanvas = false;
  bool isInitialized = false;
  AuthUser? currentUser;
  DateTime? lastCanvasSync;
  bool nameEditedByUser = false;
  bool canvasRemindersEnabled = true;
  int _canvasGeneration = 0;

  AppState() {
    healthMetrics = HealthMetrics();
    userStats = UserStats(achievements: UserStats.initialAchievements);
    _initializeDefaultTasks();
    _initializeDefaultSchedule();
    initPersistence();
  }

  Future<void> initPersistence() async {
    try {
      currentUser = await storage.loadAuthUser();
      await storage.loadUserStats(userStats);
      nameEditedByUser = await storage.isNameEditedByUser();
      if (currentUser != null && currentUser!.studentName.isNotEmpty) {
        userStats.studentName = currentUser!.studentName;
      }
      final canvasCreds = await storage.loadCanvasCredentials();
      lastCanvasSync = await storage.loadCanvasLastSync();
      if (canvasCreds != null) {
        final url = canvasCreds['url'] as String;
        final token = canvasCreds['token'] as String?;
        final isDemo = canvasCreds['isDemo'] as bool;
        canvasService.baseUrl = url;
        canvasService.apiToken = token;
        canvasService.isDemoMode = isDemo;
        canvasService.isConnected = true;
        if (currentUser != null && !currentUser!.isCanvasConnected) {
          currentUser = currentUser!.copyWith(isCanvasConnected: true);
        }
        if (!isDemo) {
          syncCanvasData(background: true);
        }
      }
      if (canvasService.isConnected) {
        try {
          userStats.achievements.firstWhere((a) => a.id == 'canvas_sync').isUnlocked = true;
        } catch (_) {}
      }
      await storage.loadHealthMetrics(healthMetrics);
      healthEntries = await storage.loadHealthEntries();
      canvasRemindersEnabled = await storage.loadCanvasRemindersEnabled();
      NotificationService().canvasRemindersEnabled = canvasRemindersEnabled;
      final savedTasks = await storage.loadTasks();
      if (savedTasks != null) {
        tasks = savedTasks;
      }
      final savedSchedule = await storage.loadSchedule();
      if (savedSchedule != null) {
        scheduleBlocks = savedSchedule;
      }
      isInitialized = true;
      notifyListeners();
    } catch (_) {}
  }

  // ─── Autenticación & Roles Estudiantiles ─────────────────────────────────────

  /// Iniciar sesión con cuenta local (usuario + contraseña).
  Future<bool> loginWithUsername({
    required String username,
    required String password,
  }) async {
    final uname = username.trim().toLowerCase();
    final savedUser = await storage.loadAuthUser();

    if (savedUser == null || savedUser.username.toLowerCase() != uname) {
      return false;
    }
    if (savedUser.passwordHash.isEmpty) return false;

    final isValid = SecurityUtils.verifyPassword(
      plainPassword: password,
      hashedPassword: savedUser.passwordHash,
    );
    if (!isValid) return false;

    // Migrar hash antiguo (sin salt embebido) a formato nuevo
    if (!savedUser.passwordHash.contains(':')) {
      final newHash = SecurityUtils.hashPassword(password);
      currentUser = savedUser.copyWith(
        passwordHash: newHash,
        role: StudentRole.local,
        isCanvasConnected: false,
      );
      await storage.saveAuthUser(currentUser!);
    } else {
      currentUser = savedUser.copyWith(
        role: StudentRole.local,
        isCanvasConnected: false,
      );
      await storage.saveAuthUser(currentUser!);
    }

    userStats.studentName = currentUser!.studentName;
    userStats.university = currentUser!.university;
    notifyListeners();
    return true;
  }

  /// Registrar cuenta local nueva. Devuelve false si el usuario ya existe.
  Future<bool> registerWithUsername({
    required String username,
    required String password,
  }) async {
    final uname = username.trim().toLowerCase();

    // Si ya hay un usuario local con ese nombre, rechazar
    final savedUser = await storage.loadAuthUser();
    if (savedUser != null &&
        savedUser.username.toLowerCase() == uname &&
        savedUser.passwordHash.isNotEmpty) {
      return false;
    }

    await clearAllLocalData();

    final hash = SecurityUtils.hashPassword(password);

    currentUser = AuthUser(
      username: uname,
      studentName: uname,
      university: '',
      role: StudentRole.local,
      passwordHash: hash,
      isCanvasConnected: canvasService.isConnected,
      createdAt: DateTime.now(),
    );

    userStats.studentName = uname;
    await storage.saveAuthUser(currentUser!);
    await storage.saveUserStats(userStats);
    notifyListeners();
    return true;
  }

  /// Mantener compatibilidad con código existente que llama loginWithCredentials.
  Future<bool> loginWithCredentials({
    required String email,
    required String password,
    String? name,
    String? university,
  }) async {
    return loginWithUsername(username: email, password: password);
  }

  Future<void> loginAsGuest() async {
    currentUser = AuthUser.guest();
    userStats.studentName = 'Invitado';
    await storage.saveAuthUser(currentUser!);
    await storage.saveUserStats(userStats);
    notifyListeners();
  }

  Future<void> logout() async {
    final accountUser = await storage.loadAuthUser();
    final hadCanvasName = canvasService.isConnected ||
        (currentUser?.isCanvasConnected ?? false);
    _canvasGeneration++;
    final canvasTasks = await storage.clearCanvasData();
    tasks.removeWhere((task) => task.isFromCanvas);
    await NotificationService().cancelCanvasReminders(canvasTasks);
    canvasService.disconnect();
    lastCanvasSync = null;
    if (accountUser != null && accountUser.passwordHash.isNotEmpty) {
      final accountName = hadCanvasName && !nameEditedByUser
          ? accountUser.username
          : accountUser.studentName;
      if (hadCanvasName && !nameEditedByUser) {
        userStats.studentName = accountName;
      }
      await storage.saveAuthUser(accountUser.copyWith(
        studentName: accountName,
        role: StudentRole.invitado,
        isCanvasConnected: false,
      ));
    }
    if (hadCanvasName && !nameEditedByUser) {
      await storage.saveUserStats(userStats);
    }
    _resetCanvasAchievement();
    currentUser = AuthUser.guest();
    notifyListeners();
  }

  Future<void> clearCanvasData() async {
    _canvasGeneration++;
    final canvasTasks = await storage.clearCanvasData();
    tasks.removeWhere((task) => task.isFromCanvas);
    await NotificationService().cancelCanvasReminders(canvasTasks);
    canvasService.disconnect();
    lastCanvasSync = null;
    _resetCanvasAchievement();
    notifyListeners();
  }

  void _resetCanvasAchievement() {
    for (final achievement in userStats.achievements) {
      if (achievement.id == 'canvas_sync') achievement.isUnlocked = false;
    }
  }

  /// Borra todos los datos de cuenta local, incluida la sesión de Canvas.
  Future<void> clearAllLocalData() async {
    _canvasGeneration++;
    await NotificationService().cancelAll();
    await storage.clearAllData();
    canvasService.disconnect();
    currentUser = null;
    _resetToEmptyAccountState();
    await storage.saveHealthMetrics(healthMetrics);
    await storage.saveUserStats(userStats);
    notifyListeners();
  }

  void _resetToEmptyAccountState() {
    healthMetrics = HealthMetrics.empty();
    healthEntries = [];
    userStats = UserStats.empty();
    tasks = [];
    scheduleBlocks = [];
    lastCanvasSync = null;
    nameEditedByUser = false;
    canvasRemindersEnabled = true;
    NotificationService().canvasRemindersEnabled = true;
    isSyncingCanvas = false;
  }

  void _initializeDefaultSchedule() {
    scheduleBlocks = [
      ScheduleBlock(
        id: '1',
        dayIndex: 0, // Lunes
        title: 'CS-201: Algoritmos y Estructuras',
        location: 'Aula 402 • Pabellón de Sistemas',
        startTime: '08:00',
        endTime: '10:00',
        type: ScheduleType.clase,
        color: AppTheme.primary,
      ),
      ScheduleBlock(
        id: '2',
        dayIndex: 0, // Lunes
        title: 'Bloque de Estudio Focalizado',
        location: 'Biblioteca Central (3er piso)',
        startTime: '10:30',
        endTime: '12:30',
        type: ScheduleType.estudio,
        color: AppTheme.primaryDark,
      ),
      ScheduleBlock(
        id: '3',
        dayIndex: 0, // Lunes
        title: 'MAT-301: Cálculo Multivariable',
        location: 'Pabellón B • Aula 204',
        startTime: '14:00',
        endTime: '16:00',
        type: ScheduleType.clase,
        color: const Color(0xFF6AAF92),
      ),
      ScheduleBlock(
        id: '4',
        dayIndex: 1, // Martes
        title: 'FIS-102: Laboratorio de Física',
        location: 'Lab de Física General',
        startTime: '09:00',
        endTime: '11:00',
        type: ScheduleType.clase,
        color: AppTheme.primary,
      ),
    ];
  }

  void _initializeDefaultTasks() {
    final now = DateTime.now();
    tasks = [
      TaskModel(
        id: '1',
        title: 'Estudiar para Control de Lectura',
        description: 'Capítulos 3 y 4 del libro de Marketing Digital.',
        courseName: 'MKT-101',
        dueDate: now.add(const Duration(days: 1)),
        priority: TaskPriority.alta,
        status: TaskStatus.pendiente,
        xpReward: 60,
      ),
      TaskModel(
        id: '2',
        title: 'Reunión de Grupo Proyecto Final',
        description: 'Definir wireframes y arquitectura del sistema.',
        courseName: 'Ingeniería de Software',
        dueDate: now.add(const Duration(days: 3)),
        priority: TaskPriority.media,
        status: TaskStatus.enProgreso,
        xpReward: 40,
      ),
    ];
  }

  // Canvas Actions
  Future<void> connectAndSyncCanvas(String domain, String token, {bool demo = false}) async {
    if (!demo && !canvasService.isConnected &&
        (currentUser == null || currentUser!.isGuest)) {
      await clearAllLocalData();
    }
    isSyncingCanvas = true;
    notifyListeners();

    try {
      await canvasService.connect(domain: domain, token: token, demo: demo);
      _canvasGeneration++;
      await storage.saveCanvasCredentials(
        url: canvasService.baseUrl,
        token: token,
        isDemo: demo,
      );

      await syncCanvasData();

      // Sonido de éxito al conectar Canvas
      AppSound().playSuccess();

      // Bonus XP
      awardXp(150, reason: 'Conexión exitosa con Canvas');

      // Si no fue editado a mano por el usuario y es real, sincronizar studentName
      if (!nameEditedByUser && !demo) {
        final canvasName = canvasService.connectedUserName;
        if (canvasName != null && canvasName.trim().isNotEmpty) {
          userStats.studentName = canvasName.trim();
          await storage.saveUserStats(userStats);
        }
      }

      // Desbloquea logro solo si fue sincronización real (no demo)
      if (!demo) {
        try {
          final canvasAch = userStats.achievements.firstWhere((a) => a.id == 'canvas_sync');
          if (!canvasAch.isUnlocked) {
            canvasAch.isUnlocked = true;
            AppSound().playLevelUp();
            NotificationService().showAchievementUnlocked(achievementTitle: canvasAch.title);
          }
        } catch (_) {}
      }

      if (currentUser != null) {
        currentUser = currentUser!.copyWith(
          isCanvasConnected: true,
          role: demo ? StudentRole.invitado : StudentRole.institucional,
          studentName: (!nameEditedByUser && !demo && canvasService.connectedUserName != null)
              ? canvasService.connectedUserName!.trim()
              : currentUser!.studentName,
        );
        await storage.saveAuthUser(currentUser!);
      }
    } finally {
      isSyncingCanvas = false;
      notifyListeners();
    }
  }

  Future<void> syncCanvasData({bool background = false}) async {
    if (!canvasService.isConnected) return;
    final generation = _canvasGeneration;
    if (!background) {
      isSyncingCanvas = true;
      notifyListeners();
    }

    try {
      final canvasTasks = await canvasService.fetchAssignmentsAsTasks();
      if (generation != _canvasGeneration || !canvasService.isConnected) return;
      final now = DateTime.now();

      // Merge canvas tasks preserving local completion status
      for (var cTask in canvasTasks) {
        final existingIndex = tasks.indexWhere((t) => t.id == cTask.id);
        if (existingIndex >= 0) {
          final existing = tasks[existingIndex];
          if (existing.isHidden) {
            continue;
          }
          final preservedStatus = existing.status == TaskStatus.completada
              ? TaskStatus.completada
              : cTask.status;

          tasks[existingIndex] = TaskModel(
            id: cTask.id,
            title: cTask.title,
            description: cTask.description,
            courseName: cTask.courseName,
            dueDate: cTask.dueDate,
            priority: cTask.priority,
            status: preservedStatus,
            isFromCanvas: true,
            canvasUrl: cTask.canvasUrl,
            xpReward: cTask.xpReward,
            isHidden: false,
          );
        } else {
          tasks.insert(0, cTask);
        }

        if (cTask.status != TaskStatus.completada && !cTask.isHidden) {
          NotificationService().scheduleTaskReminder(cTask);
        }

        // Notificación si faltan < 24h para la entrega pendiente
        if (cTask.status != TaskStatus.completada && cTask.dueDate.isAfter(now)) {
          final diff = cTask.dueDate.difference(now);
          if (diff.inHours <= 24) {
            NotificationService().showTaskDueReminder(
              taskTitle: cTask.displayTitle,
              courseName: cTask.displayCourseName,
            );
          }
        }
      }

      lastCanvasSync = DateTime.now();
      await storage.saveCanvasLastSync(lastCanvasSync!);
      await storage.saveTasks(tasks);
    } catch (_) {
      if (!background) rethrow;
    } finally {
      if (!background) {
        isSyncingCanvas = false;
        notifyListeners();
      }
    }
  }

  Future<void> disconnectCanvas() async {
    await clearCanvasData();
    if (currentUser != null) {
      currentUser = currentUser!.copyWith(
        isCanvasConnected: false,
        role: currentUser!.passwordHash.isNotEmpty
            ? StudentRole.local
            : StudentRole.invitado,
      );
      await storage.saveAuthUser(currentUser!);
    }
    notifyListeners();
  }

  // Task Actions
  void addTask(TaskModel task) {
    tasks.insert(0, task);
    if (task.status != TaskStatus.completada && !task.isHidden) {
      NotificationService().scheduleTaskReminder(task);
    }
    storage.saveTasks(tasks);
    notifyListeners();
  }

  void updateTask(TaskModel task) {
    final idx = tasks.indexWhere((t) => t.id == task.id);
    if (idx != -1) {
      tasks[idx] = task;
      NotificationService().cancelTaskReminder(task.id);
      if (task.status != TaskStatus.completada && !task.isHidden) {
        NotificationService().scheduleTaskReminder(task);
      }
      storage.saveTasks(tasks);
      notifyListeners();
    }
  }

  Future<void> toggleCanvasReminders(bool enabled) async {
    canvasRemindersEnabled = enabled;
    NotificationService().canvasRemindersEnabled = enabled;
    await storage.saveCanvasRemindersEnabled(enabled);
    if (!enabled) {
      for (final t in tasks.where((t) => t.isFromCanvas)) {
        await NotificationService().cancelTaskReminder(t.id);
      }
    } else {
      for (final t in tasks.where((t) =>
          t.isFromCanvas &&
          t.status != TaskStatus.completada &&
          !t.isHidden)) {
        await NotificationService().scheduleTaskReminder(t);
      }
    }
    notifyListeners();
  }

  void deleteTask(String id) {
    final idx = tasks.indexWhere((t) => t.id == id);
    if (idx != -1) {
      if (tasks[idx].isFromCanvas) {
        tasks[idx] = tasks[idx].copyWith(isHidden: true);
      } else {
        tasks.removeAt(idx);
      }
      NotificationService().cancelTaskReminder(id);
      AppHaptics.light();
      storage.saveTasks(tasks);
      notifyListeners();
    }
  }

  void hideCanvasTask(String id) {
    final idx = tasks.indexWhere((t) => t.id == id);
    if (idx != -1) {
      tasks[idx] = tasks[idx].copyWith(isHidden: true);
      NotificationService().cancelTaskReminder(id);
      AppHaptics.light();
      storage.saveTasks(tasks);
      notifyListeners();
    }
  }

  void completeTask(TaskModel task) {
    if (task.status != TaskStatus.completada) {
      task.status = TaskStatus.completada;
      AppHaptics.medium();
      AppSound().playSuccess();
      awardXp(task.xpReward, reason: 'Tarea completada: ${task.title}');
      NotificationService().cancelTaskReminder(task.id);
      storage.saveTasks(tasks);
      notifyListeners();
    }
  }

  void undoCompleteTask(TaskModel task) {
    if (task.status == TaskStatus.completada) {
      task.status = TaskStatus.pendiente;
      AppHaptics.light();
      revertXp(task.xpReward);
      NotificationService().scheduleTaskReminder(task);
      storage.saveTasks(tasks);
      notifyListeners();
    }
  }

  void toggleTaskStatus(TaskModel task) {
    if (task.status == TaskStatus.completada) {
      task.status = TaskStatus.pendiente;
      AppHaptics.light();
      NotificationService().scheduleTaskReminder(task);
    } else {
      task.status = TaskStatus.completada;
      AppHaptics.medium();
      AppSound().playSuccess();
      awardXp(task.xpReward, reason: 'Tarea completada: ${task.title}');
      NotificationService().cancelTaskReminder(task.id);
    }
    storage.saveTasks(tasks);
    notifyListeners();
  }

  // Schedule Actions
  void addScheduleBlock(ScheduleBlock block) {
    scheduleBlocks.add(block);
    // Sort by start time
    scheduleBlocks.sort((a, b) => a.startTime.compareTo(b.startTime));
    AppHaptics.medium();
    awardXp(25, reason: 'Nuevo bloque en el horario');
    storage.saveSchedule(scheduleBlocks);
    notifyListeners();
  }

  void deleteScheduleBlock(String id) {
    scheduleBlocks.removeWhere((b) => b.id == id);
    AppHaptics.light();
    storage.saveSchedule(scheduleBlocks);
    notifyListeners();
  }

  // Health Actions
  List<HealthEntry> get todayExerciseEntries {
    final now = DateTime.now();
    return healthEntries.where((e) {
      return e.type == 'exercise' &&
          e.timestamp.year == now.year &&
          e.timestamp.month == now.month &&
          e.timestamp.day == now.day;
    }).toList();
  }

  HealthEntry? addWaterGlass() {
    if (healthMetrics.waterGlassesCurrent < 15) {
      healthMetrics.waterGlassesCurrent += 1;
      AppHaptics.light();
      AppSound().playWater();
      const xp = 15;
      awardXp(xp, reason: 'Hidratación');
      final entry = HealthEntry(
        id: 'water_${DateTime.now().millisecondsSinceEpoch}',
        type: 'water',
        amount: 1,
        xpAwarded: xp,
        timestamp: DateTime.now(),
      );
      healthEntries.add(entry);
      storage.saveHealthMetrics(healthMetrics);
      storage.saveHealthEntries(healthEntries);
      notifyListeners();
      return entry;
    }
    return null;
  }

  HealthEntry? removeLastWaterGlass() {
    if (healthMetrics.waterGlassesCurrent > 0) {
      healthMetrics.waterGlassesCurrent -= 1;
      AppHaptics.light();
      final idx = healthEntries.lastIndexWhere((e) => e.type == 'water');
      int xpToRevert = 15;
      HealthEntry? removedEntry;
      if (idx != -1) {
        removedEntry = healthEntries.removeAt(idx);
        xpToRevert = removedEntry.xpAwarded;
      }
      revertXp(xpToRevert);
      storage.saveHealthMetrics(healthMetrics);
      storage.saveHealthEntries(healthEntries);
      notifyListeners();
      return removedEntry;
    }
    return null;
  }

  HealthEntry logExercise(int minutes) {
    healthMetrics.exerciseMinutesCurrent += minutes;
    AppHaptics.medium();
    const xp = 25;
    awardXp(xp, reason: 'Ejercicio físico');
    final entry = HealthEntry(
      id: 'exercise_${DateTime.now().millisecondsSinceEpoch}',
      type: 'exercise',
      amount: minutes,
      xpAwarded: xp,
      timestamp: DateTime.now(),
    );
    healthEntries.add(entry);
    storage.saveHealthMetrics(healthMetrics);
    storage.saveHealthEntries(healthEntries);
    notifyListeners();
    return entry;
  }

  void removeExerciseEntry(HealthEntry entry) {
    if (healthEntries.remove(entry)) {
      healthMetrics.exerciseMinutesCurrent =
          (healthMetrics.exerciseMinutesCurrent - entry.amount).clamp(0, 9999);
      AppHaptics.light();
      revertXp(entry.xpAwarded);
      storage.saveHealthMetrics(healthMetrics);
      storage.saveHealthEntries(healthEntries);
      notifyListeners();
    }
  }

  void undoHealthEntry(HealthEntry entry) {
    if (entry.type == 'water') {
      if (healthMetrics.waterGlassesCurrent > 0) {
        healthMetrics.waterGlassesCurrent =
            (healthMetrics.waterGlassesCurrent - entry.amount).clamp(0, 9999);
      }
    } else if (entry.type == 'exercise') {
      healthMetrics.exerciseMinutesCurrent =
          (healthMetrics.exerciseMinutesCurrent - entry.amount).clamp(0, 9999);
    }
    healthEntries.removeWhere((e) => e.id == entry.id);
    AppHaptics.light();
    revertXp(entry.xpAwarded);
    storage.saveHealthMetrics(healthMetrics);
    storage.saveHealthEntries(healthEntries);
    notifyListeners();
  }

  void revertXp(int amount) {
    userStats.currentXp = (userStats.currentXp - amount).clamp(0, 9999999);
    storage.saveUserStats(userStats);
    notifyListeners();
  }

  void updateSleep(double hours) {
    healthMetrics.sleepHoursLastNight = hours;
    storage.saveHealthMetrics(healthMetrics);
    notifyListeners();
  }

  // Gamification Actions
  void awardXp(int amount, {String? reason}) {
    final oldLevel = userStats.currentLevel;
    userStats.currentXp += amount;
    AppHaptics.success();
    if (userStats.currentLevel > oldLevel) {
      AppSound().playLevelUp();
    }
    storage.saveUserStats(userStats);
    notifyListeners();
  }

  // Profile and Health Targets Update
  void updateStudentProfile({
    required String name,
    required String university,
    required String career,
    required String semester,
    required int waterTarget,
    required double sleepTarget,
  }) {
    nameEditedByUser = true;
    storage.setNameEditedByUser(true);
    userStats.studentName = name;
    userStats.university = university;
    userStats.career = career;
    userStats.currentSemester = semester;
    healthMetrics.waterGlassesTarget = waterTarget;
    healthMetrics.sleepHoursTarget = sleepTarget;

    awardXp(30, reason: 'Perfil de estudiante actualizado');
    storage.saveUserStats(userStats);
    storage.saveHealthMetrics(healthMetrics);
    notifyListeners();
  }
}
