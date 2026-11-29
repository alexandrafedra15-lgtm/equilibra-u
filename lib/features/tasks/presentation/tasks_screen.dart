import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/state/app_state.dart';
import '../models/task_model.dart';
import '../../canvas/presentation/canvas_connect_dialog.dart';
import '../../../core/widgets/animated_widgets.dart';
import '../../../core/widgets/app_button.dart';

class TasksScreen extends StatefulWidget {
  final AppState appState;

  const TasksScreen({super.key, required this.appState});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen>
    with SingleTickerProviderStateMixin {
  String _selectedFilter = 'Todas';
  final Set<String> _completingTaskIds = {};
  Timer? _undoTimer;
  TaskModel? _lastCompletedTask;
  bool _showUndoBar = false;

  late final AnimationController _syncSpinController;

  @override
  void initState() {
    super.initState();
    _syncSpinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void dispose() {
    _syncSpinController.dispose();
    _undoTimer?.cancel();
    super.dispose();
  }

  String _formatTimeAgo(DateTime? time) {
    if (time == null) return 'No sincronizado';
    final diff = DateTime.now().difference(time);
    if (diff.inSeconds < 60) return 'Actualizado hace un momento';
    if (diff.inMinutes < 60) return 'Actualizado hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Actualizado hace ${diff.inHours} h';
    return 'Actualizado hace ${diff.inDays} d';
  }

  Future<void> _performSync() async {
    if (!widget.appState.canvasService.isConnected) {
      showDialog(
        context: context,
        builder: (context) => CanvasConnectDialog(appState: widget.appState),
      );
      return;
    }

    try {
      await widget.appState.syncCanvasData();
    } catch (e) {
      if (mounted) {
        final isAuth = e.toString().toLowerCase().contains('token') ||
            e.toString().toLowerCase().contains('401') ||
            e.toString().toLowerCase().contains('unauthorized');
        final msg = isAuth
            ? 'Token de Canvas expirado. Reconecta tu cuenta.'
            : 'No se pudo sincronizar Canvas. Revisa tu conexión.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _completeTask(TaskModel task) {
    widget.appState.completeTask(task);
    _undoTimer?.cancel();
    setState(() {
      _lastCompletedTask = task;
      _showUndoBar = true;
    });
    _undoTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        setState(() {
          _showUndoBar = false;
          _lastCompletedTask = null;
        });
      }
    });
  }

  void _undoComplete() {
    final task = _lastCompletedTask;
    if (task != null) {
      widget.appState.undoCompleteTask(task);
      _undoTimer?.cancel();
      setState(() {
        _showUndoBar = false;
        _lastCompletedTask = null;
      });
    }
  }

  void _handleToggle(TaskModel task) {
    if (task.status == TaskStatus.completada) {
      widget.appState.toggleTaskStatus(task);
    } else {
      if (_selectedFilter == 'Pendientes') {
        setState(() => _completingTaskIds.add(task.id));
        Future.delayed(const Duration(milliseconds: 350), () {
          if (mounted) {
            _completeTask(task);
            setState(() => _completingTaskIds.remove(task.id));
          }
        });
      } else {
        _completeTask(task);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    List<TaskModel> filteredTasks =
        widget.appState.tasks.where((t) => !t.isHidden).toList();

    if (_selectedFilter == 'Pendientes') {
      filteredTasks =
          filteredTasks.where((t) => t.status != TaskStatus.completada).toList();
    } else if (_selectedFilter == 'Canvas') {
      filteredTasks = filteredTasks.where((t) => t.isFromCanvas).toList();
    } else if (_selectedFilter == 'Completadas') {
      filteredTasks =
          filteredTasks.where((t) => t.status == TaskStatus.completada).toList();
    }

    final isSyncing = widget.appState.isSyncingCanvas;
    if (isSyncing) {
      if (!_syncSpinController.isAnimating) {
        _syncSpinController.repeat();
      }
    } else {
      if (_syncSpinController.isAnimating) {
        _syncSpinController.stop();
        _syncSpinController.reset();
      }
    }

    return Scaffold(
      backgroundColor: AppTheme.bgSand,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Entregas y Tareas'),
            if (widget.appState.canvasService.isConnected)
              Text(
                _formatTimeAgo(widget.appState.lastCanvasSync),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.normal,
                    ),
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Sincronizar Canvas',
            icon: isSyncing
                ? RotationTransition(
                    turns: _syncSpinController,
                    child: const Icon(
                      Icons.sync_rounded,
                      color: AppTheme.primary,
                      size: 20,
                    ),
                  )
                : const Icon(
                    Icons.sync_rounded,
                    color: AppTheme.primary,
                    size: 20,
                  ),
            onPressed: () => _performSync(),
          ),
        ],
      ),
      floatingActionButton: BounceTap(
        onTap: () => _showAddTaskDialog(context),
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppTheme.primary,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withOpacity(0.35),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(Icons.add, color: Colors.white, size: 26),
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Filter chips — filled when selected, no border
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Row(
                  children: [
                    _buildFilterChip('Todas'),
                    _buildFilterChip('Pendientes'),
                    _buildFilterChip('Canvas'),
                    _buildFilterChip('Completadas'),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    if (widget.appState.canvasService.isConnected) {
                      await _performSync();
                    }
                  },
                  child: filteredTasks.isEmpty
                      ? ListView(
                          children: [
                            SizedBox(
                              height: MediaQuery.of(context).size.height * 0.4,
                              child: Center(
                                child: Text(
                                  'No hay tareas por aquí.',
                                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: AppTheme.textSecondary,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.screenPaddingHorizontal,
                          vertical: 8,
                        ),
                        itemCount: filteredTasks.length,
                        itemBuilder: (context, index) {
                          return FadeSlideIn(
                            index: index,
                            child: _buildTaskCard(filteredTasks[index]),
                          );
                        },
                      ),
                ),
              ),
            ],
          ),

          // Undo pill bar: "Hecho · Deshacer" por 5 s
          if (_showUndoBar && _lastCompletedTask != null)
            Positioned(
              bottom: 24,
              left: 0,
              right: 0,
              child: Center(
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  builder: (context, val, child) {
                    return Opacity(
                      opacity: val,
                      child: Transform.translate(
                        offset: Offset(0, 10 * (1 - val)),
                        child: child,
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Hecho',
                          style: TextStyle(
                            fontFamily: AppTheme.fontSans,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            '·',
                            style: TextStyle(
                              color: Colors.white60,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        BounceTap(
                          onTap: _undoComplete,
                          child: const Text(
                            'Deshacer',
                            style: TextStyle(
                              fontFamily: AppTheme.fontSans,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFF2B33D),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _selectedFilter == label;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: BounceTap(
        onTap: () => setState(() => _selectedFilter = label),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primary : AppTheme.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: isSelected ? Colors.white : AppTheme.textSecondary,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  /// Chip de días con color por urgencia.
  Widget _buildDaysChip(TaskModel task) {
    final isDone = task.status == TaskStatus.completada;
    if (isDone) {
      return AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: AppTheme.tint(AppTheme.primary),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          'Listo',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.primary),
        ),
      );
    }
    if (task.isOverdue) {
      return AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: AppTheme.tomato,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          'Vencida',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
        ),
      );
    }
    final days = task.daysRemaining;
    final String label;
    final Color bg;
    final Color fg;
    if (days <= 0) {
      label = 'Hoy';
      bg = AppTheme.tomato;
      fg = Colors.white;
    } else if (days == 1) {
      label = '1d';
      bg = AppTheme.tint(AppTheme.tomato);
      fg = AppTheme.tomato;
    } else if (days <= 3) {
      label = '${days}d';
      bg = AppTheme.tint(AppTheme.accentSand);
      fg = AppTheme.accentSand;
    } else {
      label = '${days}d';
      bg = AppTheme.tint(AppTheme.leaf);
      fg = AppTheme.leaf;
    }
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }

  Widget _buildTaskCard(TaskModel task) {
    final isDone = task.status == TaskStatus.completada;
    final isCollapsing = _completingTaskIds.contains(task.id);

    return AnimatedSize(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      child: isCollapsing
          ? const SizedBox(width: double.infinity, height: 0)
          : Dismissible(
              key: ValueKey(task.id),
              background: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                ),
                alignment: Alignment.centerLeft,
                child: const Icon(Icons.check_circle_rounded, color: Colors.white, size: 26),
              ),
              secondaryBackground: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: AppTheme.tomato,
                  borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                ),
                alignment: Alignment.centerRight,
                child: Icon(
                  task.isFromCanvas
                      ? Icons.visibility_off_rounded
                      : Icons.delete_sweep_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              onUpdate: (details) {
                if (details.reached && !details.previousReached) {
                  try {
                    HapticFeedback.lightImpact();
                  } catch (_) {}
                }
              },
              confirmDismiss: (direction) async {
                if (direction == DismissDirection.startToEnd) {
                  _handleToggle(task);
                  return false;
                } else {
                  AppHaptics.light();
                  final confirmed = await _showDeleteConfirmDialog(context, task);
                  if (confirmed == true) {
                    if (task.isFromCanvas) {
                      widget.appState.hideCanvasTask(task.id);
                    } else {
                      widget.appState.deleteTask(task.id);
                    }
                    return true;
                  }
                  return false;
                }
              },
              child: BounceTap(
                onTap: () => _handleToggle(task),
                onLongPress: () => _showTaskDetails(context, task),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: AppTheme.cardDecoration,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (task.isFromCanvas) ...[
                            Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.only(right: 6),
                              decoration: BoxDecoration(
                                color: AppTheme.courseColor(task.displayCourseName),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                          Expanded(
                            child: Text(
                              task.displayCourseName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: task.isFromCanvas
                                    ? AppTheme.courseColor(task.displayCourseName)
                                    : AppTheme.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (task.hasSpecificTime || task.isFromCanvas) ...[
                            Text(
                              'Vence ${task.displayDueTime}',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontSize: 11,
                                    color: AppTheme.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          _buildDaysChip(task),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _handleToggle(task),
                            child: Padding(
                              padding: const EdgeInsets.only(right: 10, top: 2, bottom: 2),
                              child: AnimatedCheckmark(
                                isDone: isDone,
                                color: AppTheme.primary,
                                size: 22,
                              ),
                            ),
                          ),
                          Expanded(
                            child: AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 300),
                              style: TextStyle(
                                fontFamily: AppTheme.fontSans,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: isDone ? AppTheme.textSecondary : AppTheme.textPrimary,
                                decoration: isDone ? TextDecoration.lineThrough : null,
                              ),
                              child: Text(task.displayTitle),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Future<bool?> _showDeleteConfirmDialog(BuildContext context, TaskModel task) {
    final title = task.isFromCanvas ? '¿Ocultar esta tarea?' : '¿Eliminar esta tarea?';
    final subtitle = task.isFromCanvas
        ? 'No volverá a aparecer al sincronizar con Canvas.'
        : 'Esta acción no se puede deshacer.';

    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: AppTheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          insetPadding: const EdgeInsets.symmetric(horizontal: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: Theme.of(dialogContext).textTheme.headlineSmall?.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Botón circular rojo: X (cancelar)
                    BounceTap(
                      onTap: () {
                        AppHaptics.light();
                        Navigator.of(dialogContext).pop(false);
                      },
                      child: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: AppTheme.tomato,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.tomato.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                    // Botón circular verde: check (confirmar)
                    BounceTap(
                      onTap: () {
                        AppHaptics.medium();
                        Navigator.of(dialogContext).pop(true);
                      },
                      child: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: AppTheme.leaf,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.leaf.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showTaskDetails(BuildContext context, TaskModel task) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (task.isFromCanvas) ...[
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.only(right: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.courseColor(task.displayCourseName),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                  Expanded(
                    child: Text(
                      task.displayCourseName,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: task.isFromCanvas
                            ? AppTheme.courseColor(task.displayCourseName)
                            : AppTheme.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                task.title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              if (task.description.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  task.description,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.event_outlined, size: 16, color: AppTheme.textSecondary),
                  const SizedBox(width: 6),
                  Text(
                    'Vence: ${task.dueDate.day}/${task.dueDate.month}/${task.dueDate.year}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '+${task.xpReward} XP',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.accentSand,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAddTaskDialog(BuildContext context) {
    final titleController = TextEditingController();
    final courseController = TextEditingController();
    DateTime? pickedDate;
    TimeOfDay? pickedTime;
    TaskReminderOffset selectedReminder = TaskReminderOffset.oneDay;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final textSub =
              Theme.of(ctx).textTheme.bodySmall?.copyWith(color: AppTheme.textSecondary);
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              left: AppTheme.screenPaddingHorizontal,
              right: AppTheme.screenPaddingHorizontal,
              top: 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nueva Entrega',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Título'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: courseController,
                  decoration:
                      const InputDecoration(labelText: 'Materia / Curso'),
                ),
                const SizedBox(height: 14),
                // ── Fecha ────────────────────────────────────────────
                BounceTap(
                  onTap: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: DateTime.now().add(const Duration(days: 1)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (d != null) {
                      setLocal(() {
                        pickedDate = d;
                        if (pickedTime == null) {
                          selectedReminder = TaskReminderOffset.oneDay;
                        }
                      });
                    }
                  },
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        pickedDate == null
                            ? 'Seleccionar fecha'
                            : '${pickedDate!.day}/${pickedDate!.month}/${pickedDate!.year}',
                        style: textSub,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                // ── Hora (opcional) ──────────────────────────────────
                BounceTap(
                  onTap: () async {
                    final t = await showTimePicker(
                      context: ctx,
                      initialTime: const TimeOfDay(hour: 23, minute: 59),
                    );
                    if (t != null) {
                      setLocal(() {
                        pickedTime = t;
                        selectedReminder = TaskReminderOffset.oneHour;
                      });
                    }
                  },
                  child: Row(
                    children: [
                      const Icon(Icons.access_time_outlined, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        pickedTime == null
                            ? 'Agregar hora (opcional)'
                            : pickedTime!.format(ctx),
                        style: textSub,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                // ── Recordatorio ─────────────────────────────────────
                Text('Recordarme:', style: textSub),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: TaskReminderOffset.values.map((r) {
                    return ChoiceChip(
                      label: Text(r.label),
                      selected: selectedReminder == r,
                      onSelected: (_) => setLocal(() => selectedReminder = r),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                AppButton(
                  text: 'Guardar',
                  width: double.infinity,
                  onTap: () {
                    if (titleController.text.trim().isNotEmpty &&
                        pickedDate != null) {
                      final due = pickedTime == null
                          ? DateTime(
                              pickedDate!.year,
                              pickedDate!.month,
                              pickedDate!.day,
                              23,
                              59,
                            )
                          : DateTime(
                              pickedDate!.year,
                              pickedDate!.month,
                              pickedDate!.day,
                              pickedTime!.hour,
                              pickedTime!.minute,
                            );
                      widget.appState.addTask(
                        TaskModel(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          title: titleController.text.trim(),
                          courseName: courseController.text.trim().isEmpty
                              ? 'General'
                              : courseController.text.trim(),
                          dueDate: due,
                          hasSpecificTime: pickedTime != null,
                          reminderOffset: selectedReminder,
                          priority: TaskPriority.media,
                        ),
                      );
                      Navigator.of(ctx).pop();
                    }
                  },
                ),
                const SizedBox(height: 4),
              ],
            ),
          );
        },
      ),
    );
  }
}
