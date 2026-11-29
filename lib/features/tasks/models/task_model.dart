enum TaskPriority { baja, media, alta }
enum TaskStatus { pendiente, enProgreso, completada }

class TaskModel {
  final String id;
  final String title;
  final String description;
  final String courseName;
  final DateTime dueDate;
  final TaskPriority priority;
  TaskStatus status;
  final bool isFromCanvas;
  final String? canvasUrl;
  final int xpReward;
  final bool isHidden;

  TaskModel({
    required this.id,
    required this.title,
    this.description = '',
    required this.courseName,
    required this.dueDate,
    this.priority = TaskPriority.media,
    this.status = TaskStatus.pendiente,
    this.isFromCanvas = false,
    this.canvasUrl,
    this.xpReward = 50,
    this.isHidden = false,
  });

  bool get isOverdue =>
      DateTime.now().isAfter(dueDate) && status != TaskStatus.completada;

  int get daysRemaining {
    final now = DateTime.now();
    final difference = dueDate.difference(now);
    return difference.inDays;
  }

  static String cleanCourseName(String name) {
    final cleaned = name.replaceAll(RegExp(r'\s*-\s*C\d{2}\b.*$'), '').trim();
    return cleaned.isNotEmpty ? cleaned : name;
  }

  static String cleanTaskTitle(String rawTitle) {
    final cleaned = rawTitle
        .replaceAll(RegExp(r'^_?[A-Z]{3,5}-S\d{1,2}-[A-Z]+-\d{4}(?:-\d{1,2})?-?\s*'), '')
        .trim();
    return cleaned.isNotEmpty ? cleaned : rawTitle;
  }

  String get displayCourseName => cleanCourseName(courseName);
  String get displayTitle => cleanTaskTitle(title);

  TaskModel copyWith({
    String? id,
    String? title,
    String? description,
    String? courseName,
    DateTime? dueDate,
    TaskPriority? priority,
    TaskStatus? status,
    bool? isFromCanvas,
    String? canvasUrl,
    int? xpReward,
    bool? isHidden,
  }) {
    return TaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      courseName: courseName ?? this.courseName,
      dueDate: dueDate ?? this.dueDate,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      isFromCanvas: isFromCanvas ?? this.isFromCanvas,
      canvasUrl: canvasUrl ?? this.canvasUrl,
      xpReward: xpReward ?? this.xpReward,
      isHidden: isHidden ?? this.isHidden,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'courseName': courseName,
      'dueDate': dueDate.toIso8601String(),
      'priority': priority.index,
      'status': status.index,
      'isFromCanvas': isFromCanvas,
      'canvasUrl': canvasUrl,
      'xpReward': xpReward,
      'isHidden': isHidden,
    };
  }

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      courseName: json['courseName'] as String,
      dueDate: DateTime.parse(json['dueDate'] as String),
      priority: TaskPriority.values[json['priority'] as int? ?? 1],
      status: TaskStatus.values[json['status'] as int? ?? 0],
      isFromCanvas: json['isFromCanvas'] as bool? ?? false,
      canvasUrl: json['canvasUrl'] as String?,
      xpReward: json['xpReward'] as int? ?? 50,
      isHidden: json['isHidden'] as bool? ?? false,
    );
  }
}
