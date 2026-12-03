import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:taskflow/features/tasks/presentation/task_form_screen.dart';
import 'package:taskflow/features/tasks/presentation/task_list_screen.dart';
import 'package:taskflow/features/tasks/presentation/tasks_view_model.dart';

import 'fake_task_repository.dart';

void main() {
  testWidgets('formulario pide un título', (tester) async {
    // El formulario lee el ViewModel (isSaving), así que necesita el Provider.
    await tester.pumpWidget(
      ChangeNotifierProvider<TasksViewModel>(
        create: (_) => TasksViewModel(FakeTaskRepository([])),
        child: const MaterialApp(home: TaskFormScreen()),
      ),
    );

    await tester.tap(find.text('Guardar'));
    await tester.pump();

    expect(
      find.text(
        'El título es obligatorio: describe la tarea en pocas palabras.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('lista muestra estado vacío', (tester) async {
    final viewModel = TasksViewModel(FakeTaskRepository([]));
    await viewModel.loadTasks();

    await tester.pumpWidget(
      ChangeNotifierProvider<TasksViewModel>.value(
        value: viewModel,
        child: const MaterialApp(home: TaskListScreen()),
      ),
    );

    expect(find.text('Todavía no hay tareas para mostrar.'), findsOneWidget);
  });
}
