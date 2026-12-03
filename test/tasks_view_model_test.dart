import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/core/task_failure.dart';
import 'package:taskflow/features/tasks/presentation/tasks_view_model.dart';

import 'fake_task_repository.dart';

void main() {
  group('Carga', () {
    test('lista vacía después de cargar cero tareas', () async {
      final viewModel = TasksViewModel(FakeTaskRepository([]));

      await viewModel.loadTasks();

      expect(viewModel.tasks.isEmpty, isTrue);
      expect(viewModel.errorMessage, isNull);
    });

    test('un fallo al cargar deja un mensaje de error', () async {
      final viewModel = TasksViewModel(FailingTaskRepository());

      await viewModel.loadTasks();

      expect(viewModel.tasks, isEmpty);
      expect(viewModel.errorMessage, 'Ocurrió un problema inesperado.');
      expect(viewModel.isLoading, isFalse);
    });

    test('un TaskFailure llega a la pantalla con su mensaje', () async {
      final viewModel = TasksViewModel(
        FailingTaskRepository(
          error: const TaskFailure('Revisa tu conexión a internet.'),
        ),
      );

      await viewModel.loadTasks();

      expect(viewModel.errorMessage, 'Revisa tu conexión a internet.');
    });

    test('isLoading se enciende y se apaga, y avisa a la vista', () async {
      final viewModel = TasksViewModel(FakeTaskRepository(sampleTasks()));
      final loadingStates = <bool>[];
      viewModel.addListener(() => loadingStates.add(viewModel.isLoading));

      final loading = viewModel.loadTasks();
      expect(viewModel.isLoading, isTrue);
      await loading;

      expect(loadingStates, [true, false]);
      expect(viewModel.tasks, hasLength(2));
      expect(viewModel.isEmpty, isFalse);
    });

    test('reintentar después de un error limpia el mensaje', () async {
      final repository = FailingTaskRepository(
        tasks: sampleTasks(),
        failures: 1,
      );
      final viewModel = TasksViewModel(repository);

      await viewModel.loadTasks();
      expect(viewModel.errorMessage, isNotNull);

      await viewModel.loadTasks();
      expect(viewModel.errorMessage, isNull);
      expect(viewModel.tasks, hasLength(2));
      expect(repository.loadCalls, 2);
    });
  });

  group('Escrituras', () {
    late FakeTaskRepository repository;
    late TasksViewModel viewModel;

    setUp(() async {
      repository = FakeTaskRepository(sampleTasks());
      viewModel = TasksViewModel(repository);
      await viewModel.loadTasks();
    });

    test('crear agrega la tarea al final', () async {
      expect(await viewModel.createTask('Nueva', 'Detalle', 'Media'), isTrue);

      expect(viewModel.tasks.last.title, 'Nueva');
      expect(viewModel.tasks.last.priority, 'Media');
      expect(viewModel.tasks, hasLength(3));
      expect(viewModel.isSaving, isFalse);
    });

    test('cambiar el estado invierte isCompleted', () async {
      expect(await viewModel.toggleCompleted(1), isTrue);

      expect(viewModel.findTask(1)!.isCompleted, isTrue);
      expect(repository.tasks.first.isCompleted, isTrue);
    });

    test('editar reemplaza la tarea con el mismo id', () async {
      final edited = viewModel.findTask(2)!.copyWith(title: 'Evidencia lista');

      await viewModel.updateTask(edited);

      expect(viewModel.findTask(2)!.title, 'Evidencia lista');
      expect(viewModel.tasks, hasLength(2));
    });

    test('eliminar quita la tarea', () async {
      await viewModel.deleteTask(1);

      expect(viewModel.findTask(1), isNull);
      expect(viewModel.tasks.map((task) => task.id), [2]);
    });

    test('una tarea inexistente no se modifica', () async {
      expect(await viewModel.toggleCompleted(99), isFalse);
      expect(viewModel.findTask(null), isNull);
    });
  });
}
