import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:upad/features/canvas/services/canvas_service.dart';
import 'package:upad/features/canvas/models/canvas_models.dart';
import 'package:upad/features/tasks/models/task_model.dart';

void main() {
  group('CanvasService - normalizeUrl', () {
    test('agrega https:// si no tiene protocolo', () {
      expect(
        CanvasService.normalizeUrl('canvas.instructure.com'),
        'https://canvas.instructure.com',
      );
    });

    test('conserva https:// si ya lo tiene', () {
      expect(
        CanvasService.normalizeUrl('https://canvas.instructure.com'),
        'https://canvas.instructure.com',
      );
    });

    test('reemplaza http:// por https://', () {
      expect(
        CanvasService.normalizeUrl('http://canvas.instructure.com'),
        'https://canvas.instructure.com',
      );
    });

    test('elimina subrutas como /login o /api/v1', () {
      expect(
        CanvasService.normalizeUrl('canvas.instructure.com/login'),
        'https://canvas.instructure.com',
      );
      expect(
        CanvasService.normalizeUrl('https://canvas.instructure.com/api/v1'),
        'https://canvas.instructure.com',
      );
    });

    test('elimina espacios en blanco y trailing slash', () {
      expect(
        CanvasService.normalizeUrl('   canvas.instructure.com/   '),
        'https://canvas.instructure.com',
      );
    });
  });

  group('CanvasService - Paginación Link Header', () {
    test('extrae la URL rel="next" correctamente', () {
      const header =
          '<https://canvas.instructure.com/api/v1/courses?page=2&per_page=50>; rel="next", '
          '<https://canvas.instructure.com/api/v1/courses?page=1&per_page=50>; rel="current"';

      final nextUrl = CanvasService.parseNextLink(header);
      expect(
        nextUrl,
        'https://canvas.instructure.com/api/v1/courses?page=2&per_page=50',
      );
    });

    test('retorna null si no hay rel="next"', () {
      const header =
          '<https://canvas.instructure.com/api/v1/courses?page=1&per_page=50>; rel="first"';
      expect(CanvasService.parseNextLink(header), isNull);
    });

    test('retorna null si el header es nulo o vacío', () {
      expect(CanvasService.parseNextLink(null), isNull);
      expect(CanvasService.parseNextLink(''), isNull);
    });
  });

  group('CanvasService - Manejo de errores HTTP', () {
    test('simula 401 y lanza CanvasException con invalidToken', () async {
      final mockClient = MockClient((request) async {
        return http.Response('{"errors": [{"message": "Invalid access token"}]}', 401);
      });

      final service = CanvasService(
        baseUrl: 'https://canvas.instructure.com',
        apiToken: 'fake_test_token',
        client: mockClient,
      );

      expect(
        () async => await service.validateToken(),
        throwsA(isA<CanvasException>().having(
          (CanvasException e) => e.type,
          'type',
          CanvasErrorType.invalidToken,
        )),
      );
    });

    test('simula 403 y lanza CanvasException con unauthorized', () async {
      final mockClient = MockClient((request) async {
        return http.Response('{"errors": [{"message": "Forbidden"}]}', 403);
      });

      final service = CanvasService(
        baseUrl: 'https://canvas.instructure.com',
        apiToken: 'fake_test_token',
        client: mockClient,
      );

      expect(
        () async => await service.validateToken(),
        throwsA(isA<CanvasException>().having(
          (CanvasException e) => e.type,
          'type',
          CanvasErrorType.unauthorized,
        )),
      );
    });
  });

  group('Mapeo de Canvas a TaskModel y Cursos', () {
    test('mapea JSON de CanvasCourse correctamente', () {
      final json = {
        'id': 202,
        'name': 'Física Moderna',
        'course_code': 'FIS-201',
      };
      final course = CanvasCourse.fromJson(json);
      expect(course.id, '202');
      expect(course.name, 'Física Moderna');
      expect(course.courseCode, 'FIS-201');
    });

    test('mapea JSON de CanvasAssignment a TaskModel correctamente', () {
      final json = {
        'id': 101,
        'course_id': 505,
        'name': 'Proyecto Final Algoritmos',
        'description': 'Subir código y reporte',
        'due_at': '2026-12-05T23:59:00Z',
        'points_possible': 20.0,
        'html_url': 'https://canvas.instructure.com/courses/505/assignments/101',
        'submission': {
          'workflow_state': 'submitted',
        },
      };

      final assignment = CanvasAssignment.fromJson(json);

      expect(assignment.id, '101');
      expect(assignment.title, 'Proyecto Final Algoritmos');
      expect(assignment.hasSubmitted, isTrue);

      final task = TaskModel(
        id: 'canvas_${assignment.id}',
        title: assignment.title,
        description: assignment.description,
        courseName: 'CS-201: Algoritmos',
        dueDate: assignment.dueAt!,
        priority: CanvasService.calculatePriority(assignment.dueAt),
        status: assignment.hasSubmitted ? TaskStatus.completada : TaskStatus.pendiente,
        isFromCanvas: true,
        canvasUrl: assignment.htmlUrl,
        xpReward: 100,
      );

      expect(task.id, 'canvas_101');
      expect(task.title, 'Proyecto Final Algoritmos');
      expect(task.isFromCanvas, isTrue);
      expect(task.status, TaskStatus.completada);
    });

    test('limpia sufijo de sección de curso con regex', () {
      expect(
        TaskModel.cleanCourseName('Programación en Móviles Avanzado - C24 5to C-A - A'),
        'Programación en Móviles Avanzado',
      );
    });

    test('limpia prefijo de código de tarea con regex', () {
      expect(
        TaskModel.cleanTaskTitle('GLAB-S16-YURBIOLA-2026-02-INFORME: Trabajo Final Escrito PMD'),
        'INFORME: Trabajo Final Escrito PMD',
      );
    });
  });
}
