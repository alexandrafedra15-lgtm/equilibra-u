import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/gamification/models/user_stats.dart';
import '../../features/health/models/health_metrics.dart';
import '../../features/health/models/health_entry.dart';
import '../../features/tasks/models/task_model.dart';
import '../../features/schedule/models/schedule_block.dart';
import '../../features/auth/models/auth_user.dart';

class StorageService {
  static const String _keyUserStats = 'eq_user_stats';
  static const String _keyHealthMetrics = 'eq_health_metrics';
  static const String _keyHealthEntries = 'eq_health_entries';
  static const String _keyTasks = 'eq_tasks';
  static const String _keySchedule = 'eq_schedule';
  static const String _keyOnboardingDone = 'eq_onboarding_done';
  static const String _keyUsageTourDone = 'eq_tour_done';
  static const String _keyAuthUser = 'eq_auth_user';
  static const String _keyCanvasUrl = 'eq_canvas_url';
  static const String _keyCanvasToken = 'eq_canvas_token';
  static const String _keyCanvasIsDemo = 'eq_canvas_is_demo';
  static const String _keyCanvasLastSync = 'eq_canvas_last_sync';
  static const String _keyNameEditedByUser = 'eq_name_edited_by_user';
  static const String _keyCanvasRemindersEnabled = 'eq_canvas_reminders_enabled';

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  // ─── Autenticación & Rol ────────────────────────────────────────────────────
  Future<void> saveAuthUser(AuthUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAuthUser, jsonEncode(user.toJson()));
  }

  Future<AuthUser?> loadAuthUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyAuthUser);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return AuthUser.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearAuthUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyAuthUser);
  }

  /// Borra credenciales y tareas importadas desde Canvas.
  Future<List<TaskModel>> clearCanvasData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyCanvasUrl);
    await prefs.remove(_keyCanvasIsDemo);
    await prefs.remove(_keyCanvasLastSync);
    await prefs.remove(_keyCanvasToken);
    await _secureStorage.deleteAll();
    final tasks = await loadTasks() ?? <TaskModel>[];
    final canvasTasks = tasks.where((task) => task.isFromCanvas).toList();
    final localTasks = tasks.where((task) => !task.isFromCanvas).toList();
    await saveTasks(localTasks);
    return canvasTasks;
  }

  /// Borra datos de cuenta y conserva solo preferencias propias del dispositivo.
  Future<void> clearAllData() async {
    final prefs = await SharedPreferences.getInstance();
    final onboardingDone = prefs.getBool(_keyOnboardingDone);
    final soundEnabled = prefs.getBool('upad_sound_enabled');
    await prefs.clear();
    if (onboardingDone != null) {
      await prefs.setBool(_keyOnboardingDone, onboardingDone);
    }
    if (soundEnabled != null) {
      await prefs.setBool('upad_sound_enabled', soundEnabled);
    }
    await prefs.setString(_keyTasks, jsonEncode(<dynamic>[]));
    await prefs.setString(_keySchedule, jsonEncode(<dynamic>[]));
    await prefs.setString(_keyHealthEntries, jsonEncode(<dynamic>[]));
    await _secureStorage.deleteAll();
  }

  // ─── Onboarding ─────────────────────────────────────────────────────────────
  Future<bool> isOnboardingDone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyOnboardingDone) ?? false;
  }

  Future<void> setOnboardingDone(bool done) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboardingDone, done);
  }

  Future<bool> isUsageTourDone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyUsageTourDone) ?? false;
  }

  Future<void> setUsageTourDone(bool done) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyUsageTourDone, done);
  }

  // ─── User Stats ─────────────────────────────────────────────────────────────
  Future<void> saveUserStats(UserStats stats) async {
    final prefs = await SharedPreferences.getInstance();
    final data = {
      'studentName': stats.studentName,
      'university': stats.university,
      'career': stats.career,
      'currentSemester': stats.currentSemester,
      'currentXp': stats.currentXp,
      'currentLevel': stats.currentLevel,
      'studyStreakDays': stats.studyStreakDays,
      'unlockedAchievementIds': stats.achievements
          .where((a) => a.isUnlocked)
          .map((a) => a.id)
          .toList(),
    };
    await prefs.setString(_keyUserStats, jsonEncode(data));
  }

  Future<void> loadUserStats(UserStats stats) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyUserStats);
    if (raw == null) return;

    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      if (data['studentName'] != null) stats.studentName = data['studentName'];
      if (data['university'] != null) stats.university = data['university'];
      if (data['career'] != null) stats.career = data['career'];
      if (data['currentSemester'] != null) stats.currentSemester = data['currentSemester'];
      if (data['currentXp'] != null) stats.currentXp = data['currentXp'];
      if (data['studyStreakDays'] != null) stats.studyStreakDays = data['studyStreakDays'];

      if (data['unlockedAchievementIds'] != null) {
        final unlocked = (data['unlockedAchievementIds'] as List).cast<String>();
        for (var ach in stats.achievements) {
          if (unlocked.contains(ach.id)) {
            ach.isUnlocked = true;
          }
        }
      }
    } catch (_) {}
  }

  Future<void> saveCanvasRemindersEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyCanvasRemindersEnabled, enabled);
  }

  Future<bool> loadCanvasRemindersEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyCanvasRemindersEnabled) ?? true;
  }

  // ─── Health Metrics ─────────────────────────────────────────────────────────
  Future<void> saveHealthMetrics(HealthMetrics metrics) async {
    final prefs = await SharedPreferences.getInstance();
    final data = {
      'waterGlassesCurrent': metrics.waterGlassesCurrent,
      'waterGlassesTarget': metrics.waterGlassesTarget,
      'sleepHoursLastNight': metrics.sleepHoursLastNight,
      'sleepHoursTarget': metrics.sleepHoursTarget,
      'exerciseMinutesCurrent': metrics.exerciseMinutesCurrent,
      'exerciseMinutesTarget': metrics.exerciseMinutesTarget,
      'healthStreakDays': metrics.healthStreakDays,
    };
    await prefs.setString(_keyHealthMetrics, jsonEncode(data));
  }

  Future<void> loadHealthMetrics(HealthMetrics metrics) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyHealthMetrics);
    if (raw == null) return;

    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      if (data['waterGlassesCurrent'] != null) {
        metrics.waterGlassesCurrent = data['waterGlassesCurrent'];
      }
      if (data['waterGlassesTarget'] != null) {
        metrics.waterGlassesTarget = data['waterGlassesTarget'];
      }
      if (data['sleepHoursLastNight'] != null) {
        metrics.sleepHoursLastNight = (data['sleepHoursLastNight'] as num).toDouble();
      }
      if (data['sleepHoursTarget'] != null) {
        metrics.sleepHoursTarget = (data['sleepHoursTarget'] as num).toDouble();
      }
      if (data['exerciseMinutesCurrent'] != null) {
        metrics.exerciseMinutesCurrent = data['exerciseMinutesCurrent'];
      }
      if (data['exerciseMinutesTarget'] != null) {
        metrics.exerciseMinutesTarget = data['exerciseMinutesTarget'];
      }
      if (data['healthStreakDays'] != null) {
        metrics.healthStreakDays = data['healthStreakDays'];
      }
    } catch (_) {}
  }

  Future<void> saveHealthEntries(List<HealthEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    final list = entries.map((e) => e.toJson()).toList();
    await prefs.setString(_keyHealthEntries, jsonEncode(list));
  }

  Future<List<HealthEntry>> loadHealthEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyHealthEntries);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((item) => HealthEntry.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ─── Tasks ──────────────────────────────────────────────────────────────────
  Future<void> saveTasks(List<TaskModel> tasks) async {
    final prefs = await SharedPreferences.getInstance();
    final list = tasks.map((t) => t.toJson()).toList();
    await prefs.setString(_keyTasks, jsonEncode(list));
  }

  Future<List<TaskModel>?> loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyTasks);
    if (raw == null) return null;

    try {
      final list = jsonDecode(raw) as List;
      return list.map((item) => TaskModel.fromJson(item as Map<String, dynamic>)).toList();
    } catch (_) {
      return null;
    }
  }

  // ─── Schedule Blocks ────────────────────────────────────────────────────────
  Future<void> saveSchedule(List<ScheduleBlock> blocks) async {
    final prefs = await SharedPreferences.getInstance();
    final list = blocks.map((b) => b.toJson()).toList();
    await prefs.setString(_keySchedule, jsonEncode(list));
  }

  Future<List<ScheduleBlock>?> loadSchedule() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keySchedule);
    if (raw == null) return null;

    try {
      final list = jsonDecode(raw) as List;
      return list.map((item) => ScheduleBlock.fromJson(item as Map<String, dynamic>)).toList();
    } catch (_) {
      return null;
    }
  }

  // ─── Canvas Credentials & Sync ────────────────────────────────────────────
  Future<void> saveCanvasCredentials({
    required String url,
    String? token,
    required bool isDemo,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCanvasUrl, url);
    await prefs.setBool(_keyCanvasIsDemo, isDemo);

    // Guardar token en almacenamiento seguro (nunca en SharedPreferences)
    if (token != null && token.isNotEmpty) {
      await _secureStorage.write(key: _keyCanvasToken, value: token);
    } else {
      await _secureStorage.delete(key: _keyCanvasToken);
    }
    // Asegurar limpieza de cualquier residuo previo en SharedPreferences
    await prefs.remove(_keyCanvasToken);
  }

  Future<Map<String, dynamic>?> loadCanvasCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final url = prefs.getString(_keyCanvasUrl);
    if (url == null || url.isEmpty) return null;

    // Migración transparente: si existía en SharedPreferences, migrar a secureStorage y borrar de prefs
    String? token = await _secureStorage.read(key: _keyCanvasToken);
    if (prefs.containsKey(_keyCanvasToken)) {
      final legacyToken = prefs.getString(_keyCanvasToken);
      if (legacyToken != null && legacyToken.isNotEmpty) {
        token ??= legacyToken;
        await _secureStorage.write(key: _keyCanvasToken, value: legacyToken);
      }
      await prefs.remove(_keyCanvasToken);
    }

    return {
      'url': url,
      'token': token,
      'isDemo': prefs.getBool(_keyCanvasIsDemo) ?? false,
    };
  }

  Future<void> clearCanvasCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyCanvasUrl);
    await prefs.remove(_keyCanvasIsDemo);
    await prefs.remove(_keyCanvasLastSync);
    await prefs.remove(_keyCanvasToken);
    await _secureStorage.delete(key: _keyCanvasToken);
  }

  Future<void> saveCanvasLastSync(DateTime dt) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCanvasLastSync, dt.toIso8601String());
  }

  Future<DateTime?> loadCanvasLastSync() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyCanvasLastSync);
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> setNameEditedByUser(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyNameEditedByUser, value);
  }

  Future<bool> isNameEditedByUser() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyNameEditedByUser) ?? false;
  }
}
