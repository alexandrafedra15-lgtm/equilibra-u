import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/canvas_models.dart';
import '../../tasks/models/task_model.dart';

enum CanvasErrorType {
  invalidToken,
  unauthorized,
  notFound,
  noInternet,
  timeout,
  unexpected,
}

class CanvasException implements Exception {
  final CanvasErrorType type;
  final String message;
  final int? statusCode;

  CanvasException({
    required this.type,
    required this.message,
    this.statusCode,
  });

  @override
  String toString() => message;
}

class CanvasService {
  String baseUrl;
  String? apiToken;
  bool isConnected = false;
  bool isDemoMode = false;
  String? connectedUserName;
  final http.Client _client;

  CanvasService({
    String baseUrl = '',
    this.apiToken,
    this.isDemoMode = false,
    http.Client? client,
  })  : baseUrl = normalizeUrl(baseUrl),
        _client = client ?? http.Client();

  String? get canvasDomain => baseUrl.isNotEmpty ? Uri.tryParse(baseUrl)?.host ?? baseUrl : null;

  static String normalizeUrl(String input) {
    String clean = input.trim();
    if (clean.isEmpty) return '';
    if (!clean.startsWith('http://') && !clean.startsWith('https://')) {
      clean = 'https://$clean';
    } else if (clean.startsWith('http://')) {
      clean = clean.replaceFirst('http://', 'https://');
    }

    try {
      final uri = Uri.parse(clean);
      final host = uri.host.isNotEmpty ? uri.host : clean.replaceFirst(RegExp(r'^https?:\/\/'), '').split('/').first;
      final port = uri.hasPort ? ':${uri.port}' : '';
      return 'https://$host$port';
    } catch (_) {
      final noProto = clean.replaceFirst(RegExp(r'^https?:\/\/'), '');
      final hostOnly = noProto.split('/').first;
      return 'https://$hostOnly';
    }
  }

  static String? parseNextLink(String? linkHeader) {
    if (linkHeader == null || linkHeader.isEmpty) return null;
    final links = linkHeader.split(',');
    for (final link in links) {
      final parts = link.split(';');
      if (parts.length >= 2) {
        final urlPart = parts[0].trim();
        final relPart = parts[1].trim();
        if (relPart.contains('rel="next"') || relPart.contains("rel='next'")) {
          final match = RegExp(r'<([^>]+)>').firstMatch(urlPart);
          if (match != null) {
            return match.group(1);
          }
        }
      }
    }
    return null;
  }

  static TaskPriority calculatePriority(DateTime? dueDate) {
    if (dueDate == null) return TaskPriority.baja;
    final diff = dueDate.difference(DateTime.now());
    if (diff.inHours < 48) return TaskPriority.alta;
    if (diff.inDays < 5) return TaskPriority.media;
    return TaskPriority.baja;
  }

  Future<http.Response> _get(String url) async {
    try {
      final response = await _client.get(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $apiToken',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return response;
      } else if (response.statusCode == 401) {
        throw CanvasException(
          type: CanvasErrorType.invalidToken,
          message: 'Token de Canvas inválido o expirado. Revisa tu token en Canvas.',
          statusCode: 401,
        );
      } else if (response.statusCode == 403) {
        throw CanvasException(
          type: CanvasErrorType.unauthorized,
          message: 'No tienes permisos para acceder a estos recursos en Canvas.',
          statusCode: 403,
        );
      } else if (response.statusCode == 404) {
        throw CanvasException(
          type: CanvasErrorType.notFound,
          message: 'No se encontró la dirección de Canvas especificada. Verifica la URL.',
          statusCode: 404,
        );
      } else {
        throw CanvasException(
          type: CanvasErrorType.unexpected,
          message: 'Error al conectar con Canvas (${response.statusCode}).',
          statusCode: response.statusCode,
        );
      }
    } on SocketException {
      throw CanvasException(
        type: CanvasErrorType.noInternet,
        message: 'Sin conexión a internet. Verifica tu red.',
      );
    } on TimeoutException {
      throw CanvasException(
        type: CanvasErrorType.timeout,
        message: 'Tiempo de espera agotado al conectar con Canvas (15s).',
      );
    } on CanvasException {
      rethrow;
    } catch (_) {
      throw CanvasException(
        type: CanvasErrorType.unexpected,
        message: 'Error inesperado al conectar con Canvas.',
      );
    }
  }

  Future<List<dynamic>> _getPaginated(String initialPath) async {
    final List<dynamic> allResults = [];
    String? nextUrl = initialPath.startsWith('http') ? initialPath : '$baseUrl$initialPath';
    int pages = 0;

    while (nextUrl != null && pages < 5) {
      pages++;
      final response = await _get(nextUrl);
      final decoded = jsonDecode(response.body);
      if (decoded is List) {
        allResults.addAll(decoded);
      } else {
        break;
      }
      nextUrl = parseNextLink(response.headers['link']);
    }
    return allResults;
  }

  Future<String> validateToken() async {
    if (isDemoMode) {
      connectedUserName = 'Estudiante Demo';
      return connectedUserName!;
    }

    if (baseUrl.isEmpty) {
      throw CanvasException(
        type: CanvasErrorType.notFound,
        message: 'Ingresa una URL válida de Canvas.',
      );
    }

    if (apiToken == null || apiToken!.trim().isEmpty) {
      throw CanvasException(
        type: CanvasErrorType.invalidToken,
        message: 'Ingresa un token de acceso de Canvas.',
      );
    }

    final response = await _get('$baseUrl/api/v1/users/self');
    final data = jsonDecode(response.body);
    if (data is Map<String, dynamic>) {
      final name = data['name'] ?? data['short_name'];
      if (name != null && name.toString().trim().isNotEmpty) {
        connectedUserName = name.toString().trim();
        return connectedUserName!;
      }
    }
    connectedUserName = 'Estudiante';
    return connectedUserName!;
  }

  Future<bool> connect({
    required String domain,
    required String token,
    bool demo = false,
  }) async {
    isDemoMode = demo;
    if (demo) {
      baseUrl = 'https://canvas.demo.instructure.com';
      apiToken = null;
      isConnected = true;
      connectedUserName = 'Estudiante Demo';
      return true;
    }

    baseUrl = normalizeUrl(domain);
    apiToken = token.trim();
    final name = await validateToken();
    connectedUserName = name;
    isConnected = true;
    return true;
  }

  void disconnect() {
    baseUrl = '';
    apiToken = null;
    isConnected = false;
    isDemoMode = false;
    connectedUserName = null;
  }

  Future<List<CanvasCourse>> fetchCourses() async {
    if (isDemoMode || !isConnected) {
      return _mockCourses;
    }

    final rawList = await _getPaginated('/api/v1/courses?enrollment_state=active&per_page=50');
    final List<CanvasCourse> courses = [];
    final colors = [
      const Color(0xFF1F6B4E),
      const Color(0xFF2FA8B8),
      const Color(0xFF8573E0),
      const Color(0xFFF2B33D),
      const Color(0xFFF26B4E),
    ];

    for (var i = 0; i < rawList.length; i++) {
      final item = rawList[i];
      if (item is Map<String, dynamic>) {
        if (item['name'] == null || item['name'].toString().trim().isEmpty) continue;
        if (item['access_restricted_by_date'] == true) continue;
        final course = CanvasCourse.fromJson(item);
        courses.add(CanvasCourse(
          id: course.id,
          name: course.name,
          courseCode: course.courseCode,
          color: colors[courses.length % colors.length],
        ));
      }
    }
    return courses;
  }

  Future<List<CanvasCourse>> fetchActiveCourses() => fetchCourses();

  Future<List<CanvasAssignment>> fetchUpcomingAssignments(int courseId) async {
    if (isDemoMode || !isConnected) {
      return [];
    }

    final rawList = await _getPaginated(
      '/api/v1/courses/$courseId/assignments?bucket=upcoming&order_by=due_at&per_page=50&include[]=submission',
    );

    final List<CanvasAssignment> assignments = [];
    for (final item in rawList) {
      if (item is Map<String, dynamic>) {
        assignments.add(CanvasAssignment.fromJson(item, courseId: courseId.toString()));
      }
    }
    return assignments;
  }

  Future<List<TaskModel>> fetchAssignmentsAsTasks() async {
    if (isDemoMode || !isConnected) {
      final now = DateTime.now();
      return [
        TaskModel(
          id: 'canvas_1',
          title: 'Laboratorio 4: Grafos y Árboles AVL',
          description: 'Implementar el algoritmo de Dijkstra en C++ y subir informe en PDF.',
          courseName: 'CS-201: Algoritmos',
          dueDate: now.add(const Duration(days: 2, hours: 4)),
          priority: TaskPriority.alta,
          status: TaskStatus.pendiente,
          isFromCanvas: true,
          canvasUrl: '$baseUrl/courses/101/assignments/1',
          xpReward: 120,
        ),
        TaskModel(
          id: 'canvas_2',
          title: 'Problem Set 5: Integrales Dobles',
          description: 'Resolver los ejercicios pares de la guía 3.',
          courseName: 'MAT-301: Cálculo',
          dueDate: now.add(const Duration(days: 4)),
          priority: TaskPriority.media,
          status: TaskStatus.enProgreso,
          isFromCanvas: true,
          canvasUrl: '$baseUrl/courses/102/assignments/2',
          xpReward: 80,
        ),
        TaskModel(
          id: 'canvas_3',
          title: 'Quiz 3: Ley de Gauss',
          description: 'Evaluación online de 20 minutos con preguntas teóricas y numéricas.',
          courseName: 'FIS-102: Física II',
          dueDate: now.add(const Duration(days: 1, hours: 2)),
          priority: TaskPriority.alta,
          status: TaskStatus.pendiente,
          isFromCanvas: true,
          canvasUrl: '$baseUrl/courses/103/assignments/3',
          xpReward: 100,
        ),
      ];
    }

    final courses = await fetchCourses();
    final List<TaskModel> tasks = [];

    for (final course in courses) {
      final courseIdInt = int.tryParse(course.id);
      if (courseIdInt == null) continue;

      try {
        final assignments = await fetchUpcomingAssignments(courseIdInt);
        for (final assignment in assignments) {
          tasks.add(TaskModel(
            id: 'canvas_${assignment.id}',
            title: assignment.title,
            description: assignment.description,
            courseName: course.name,
            dueDate: assignment.dueAt ?? DateTime.now().add(const Duration(days: 7)),
            priority: calculatePriority(assignment.dueAt),
            status: assignment.hasSubmitted ? TaskStatus.completada : TaskStatus.pendiente,
            isFromCanvas: true,
            canvasUrl: assignment.htmlUrl,
            xpReward: (assignment.pointsPossible * 5).round().clamp(50, 200),
          ));
        }
      } catch (_) {
        // Continuar con los demás cursos si uno falla
      }
    }

    return tasks;
  }

  final List<CanvasCourse> _mockCourses = [
    CanvasCourse(
      id: '101',
      name: 'Estructuras de Datos y Algoritmos',
      courseCode: 'CS-201',
      color: const Color(0xFF1F6B4E),
    ),
    CanvasCourse(
      id: '102',
      name: 'Cálculo Multivariable',
      courseCode: 'MAT-301',
      color: const Color(0xFF2FA8B8),
    ),
    CanvasCourse(
      id: '103',
      name: 'Física Universitaria II',
      courseCode: 'FIS-102',
      color: const Color(0xFF8573E0),
    ),
  ];
}
