import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/features/tasks/domain/task.dart';

void main() {
  group('Task.fromJson', () {
    test('convierte completed y completa campos ausentes', () {
      final task = Task.fromJson({
        'id': 7,
        'title': 'Preparar demo',
        'completed': true,
        'userId': 1,
      });

      expect(task.id, 7);
      expect(task.isCompleted, isTrue);
      // JSONPlaceholder no envía prioridad: el modelo pone un valor por defecto.
      expect(task.priority, 'Media (API)');
      expect(task.description, 'Tarea de ejemplo obtenida de la API (API)');
    });

    test('conserva los campos propios de TaskFlow cuando vienen', () {
      final task = Task.fromJson({
        'id': 3,
        'title': 'Revisar PR',
        'description': 'Antes del viernes',
        'priority': 'Alta',
        'isCompleted': false,
        'userId': 2,
      });

      expect(task.title, 'Revisar PR');
      expect(task.description, 'Antes del viernes');
      expect(task.priority, 'Alta');
      expect(task.isCompleted, isFalse);
      expect(task.userId, 2);
    });

    test('isCompleted tiene prioridad sobre completed', () {
      final task = Task.fromJson({
        'id': 1,
        'title': 'Tarea',
        'isCompleted': false,
        'completed': true,
        'userId': 1,
      });

      expect(task.isCompleted, isFalse);
    });

    test('sin estado la tarea queda pendiente', () {
      final task = Task.fromJson({'id': 1, 'title': 'Tarea', 'userId': 1});

      expect(task.isCompleted, isFalse);
    });

    test('un tipo incorrecto en un campo obligatorio falla', () {
      expect(
        () => Task.fromJson({'id': '1', 'title': 'Tarea', 'userId': 1}),
        throwsA(isA<TypeError>()),
      );
    });
  });

  test('copyWith cambia solo lo indicado', () {
    const original = Task(
      id: 5,
      title: 'Original',
      description: 'Detalle',
      priority: 'Baja',
      isCompleted: false,
      userId: 3,
    );

    final changed = original.copyWith(isCompleted: true);

    expect(changed.isCompleted, isTrue);
    expect(changed.title, 'Original');
    expect(changed.description, 'Detalle');
    expect(changed.priority, 'Baja');
    expect(changed.id, 5);
    expect(original.isCompleted, isFalse);
  });
}
