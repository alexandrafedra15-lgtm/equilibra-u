import 'package:flutter/material.dart';

class CanvasCourse {
  final String id;
  final String name;
  final String courseCode;
  final Color color;

  CanvasCourse({
    required this.id,
    required this.name,
    required this.courseCode,
    this.color = const Color(0xFF6C5CE7),
  });

  factory CanvasCourse.fromJson(Map<String, dynamic> json) {
    return CanvasCourse(
      id: json['id'].toString(),
      name: json['name'] as String? ?? 'Curso sin nombre',
      courseCode: json['course_code'] as String? ?? '',
    );
  }
}

class CanvasAssignment {
  final String id;
  final String courseId;
  final String title;
  final String description;
  final DateTime? dueAt;
  final double pointsPossible;
  final bool hasSubmitted;
  final String htmlUrl;

  CanvasAssignment({
    required this.id,
    required this.courseId,
    required this.title,
    this.description = '',
    this.dueAt,
    this.pointsPossible = 20.0,
    this.hasSubmitted = false,
    required this.htmlUrl,
  });

  factory CanvasAssignment.fromJson(Map<String, dynamic> json, {String courseId = ''}) {
    final submission = json['submission'] as Map<String, dynamic>?;
    final state = submission?['workflow_state'] as String?;
    final hasSubmitted = state == 'submitted' || state == 'graded';

    DateTime? dueDate;
    if (json['due_at'] != null) {
      dueDate = DateTime.tryParse(json['due_at'].toString())?.toLocal();
    }

    return CanvasAssignment(
      id: json['id'].toString(),
      courseId: (json['course_id']?.toString()) ?? courseId,
      title: json['name'] as String? ?? 'Sin título',
      description: json['description'] as String? ?? '',
      dueAt: dueDate,
      pointsPossible: (json['points_possible'] as num?)?.toDouble() ?? 20.0,
      hasSubmitted: hasSubmitted,
      htmlUrl: json['html_url'] as String? ?? '',
    );
  }
}
