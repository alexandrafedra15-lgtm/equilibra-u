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

class _TasksScreenState extends State<TasksScreen> {
  String _selectedFilter = 'Todas';
  final Set<String> _completingTaskIds = {};

  void _handleToggle(TaskModel task) {
    if (task.status != TaskStatus.completada && _selectedFilter == 'Pendientes') {
      setState(() => _completingTaskIds.add(task.id));
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted) {
          widget.appState.toggleTaskStatus(task);
          setState(() => _completingTaskIds.remove(task.id));
        }
      });
    } else {
      widget.appState.toggleTaskStatus(task);
    }
  }

  @override
  Widget build(BuildContext context) {
    List<TaskModel> filteredTasks = widget.appState.tasks;

    if (_selectedFilter == 'Pendientes') {
      filteredTasks =
          filteredTasks.where((t) => t.status != TaskStatus.completada).toList();
    } else if (_selectedFilter == 'Canvas') {
      filteredTasks = filteredTasks.where((t) => t.isFromCanvas).toList();
    } else if (_selectedFilter == 'Completadas') {
      filteredTasks =
          filteredTasks.where((t) => t.status == TaskStatus.completada).toList();
    }

    return Scaffold(
      backgroundColor: AppTheme.bgSand,
      appBar: AppBar(
        title: const Text('Entregas y Tareas'),
        actions: [
          IconButton(
            tooltip: 'Sincronizar Canvas',
            icon: widget.appState.isSyncingCanvas
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_rounded, color: AppTheme.primary, size: 22),
            onPressed: () {
              if (widget.appState.canvasService.isConnected) {
                widget.appState.syncCanvasData();
              } else {
                showDialog(
                  context: context,
                  builder: (context) =>
                      CanvasConnectDialog(appState: widget.appState),
                );
              }
            },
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
      body: Column(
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
                  await widget.appState.syncCanvasData();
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
                child: const Icon(Icons.delete_sweep_rounded, color: Colors.white, size: 26),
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
                  widget.appState.deleteTask(task.id);
                  return true;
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
                          _buildDaysChip(task),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          AnimatedCheckmark(
                            isDone: isDone,
                            color: AppTheme.primary,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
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

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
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
                style: Theme.of(context).textTheme.titleLarge,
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
              const SizedBox(height: 20),
              AppButton(
                text: 'Guardar',
                width: double.infinity,
                onTap: () {
                  if (titleController.text.trim().isNotEmpty) {
                    widget.appState.addTask(
                      TaskModel(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        title: titleController.text.trim(),
                        courseName:
                            courseController.text.trim().isEmpty
                                ? 'General'
                                : courseController.text.trim(),
                        dueDate:
                            DateTime.now().add(const Duration(days: 3)),
                        priority: TaskPriority.media,
                      ),
                    );
                    Navigator.of(context).pop();
                  }
                },
              ),
              const SizedBox(height: 4),
            ],
          ),
        );
      },
    );
  }
}
