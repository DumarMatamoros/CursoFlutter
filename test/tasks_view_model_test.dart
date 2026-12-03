import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/features/tasks/presentation/tasks_view_model.dart';

import 'fake_task_repository.dart';

void main() {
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
    expect(viewModel.errorMessage, isNotNull);
    expect(viewModel.isLoading, isFalse);
  });
}
