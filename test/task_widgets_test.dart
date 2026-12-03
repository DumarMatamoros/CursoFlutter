import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:taskflow/features/tasks/presentation/task_form_screen.dart';
import 'package:taskflow/features/tasks/presentation/task_list_screen.dart';
import 'package:taskflow/features/tasks/presentation/tasks_view_model.dart';

import 'fake_task_repository.dart';

const titleRequired =
    'El título es obligatorio: describe la tarea en pocas palabras.';

/// Monta el formulario solo, con un ViewModel sobre un fake.
Future<void> pumpForm(WidgetTester tester) async {
  // El formulario lee el ViewModel (isSaving), así que necesita el Provider.
  await tester.pumpWidget(
    ChangeNotifierProvider<TasksViewModel>(
      create: (_) => TasksViewModel(FakeTaskRepository([])),
      child: const MaterialApp(home: TaskFormScreen()),
    ),
  );
}

/// Monta la lista con un router propio (lista y formulario) para probar
/// el flujo completo sin depender del `appRouter` global.
Future<void> pumpList(WidgetTester tester, TasksViewModel viewModel) async {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const TaskListScreen()),
      GoRoute(path: '/new', builder: (_, _) => const TaskFormScreen()),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ChangeNotifierProvider<TasksViewModel>.value(
      value: viewModel,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

Finder titleField() => find.widgetWithText(TextFormField, 'Título');

void main() {
  group('Validación del formulario', () {
    testWidgets('formulario pide un título', (tester) async {
      await pumpForm(tester);

      await tester.tap(find.text('Guardar'));
      await tester.pump();

      expect(find.text(titleRequired), findsOneWidget);
    });

    testWidgets('solo espacios cuenta como título vacío', (tester) async {
      await pumpForm(tester);

      await tester.enterText(titleField(), '    ');
      await tester.tap(find.text('Guardar'));
      await tester.pump();

      expect(find.text(titleRequired), findsOneWidget);
    });

    testWidgets('rechaza un título muy corto', (tester) async {
      await pumpForm(tester);

      await tester.enterText(titleField(), 'ab');
      await tester.tap(find.text('Guardar'));
      await tester.pump();

      expect(
        find.text('El título es muy corto: usa al menos 3 caracteres.'),
        findsOneWidget,
      );
    });

    testWidgets('no deja escribir más de 60 caracteres', (tester) async {
      await pumpForm(tester);

      // maxLength corta el texto: el validador de "muy largo" nunca se activa.
      await tester.enterText(titleField(), 'x' * 61);
      await tester.pump();

      final field = tester.widget<EditableText>(
        find.descendant(of: titleField(), matching: find.byType(EditableText)),
      );
      expect(field.controller.text.length, 60);
      expect(find.text('60/60'), findsOneWidget);
    });

    testWidgets('un título válido se guarda y aparece en la lista', (
      tester,
    ) async {
      final repository = FakeTaskRepository([]);
      final viewModel = TasksViewModel(repository);
      await viewModel.loadTasks();
      await pumpList(tester, viewModel);

      await tester.tap(find.text('Nueva tarea'));
      await tester.pumpAndSettle();
      await tester.enterText(titleField(), 'Escribir pruebas');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(find.text(titleRequired), findsNothing);
      expect(find.text('Tarea creada'), findsOneWidget);
      expect(find.text('Escribir pruebas'), findsOneWidget);
      expect(repository.tasks.single.title, 'Escribir pruebas');
    });
  });

  group('Estados de la lista', () {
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

    testWidgets('lista muestra las tareas cargadas con su estado', (
      tester,
    ) async {
      final viewModel = TasksViewModel(FakeTaskRepository(sampleTasks()));
      await viewModel.loadTasks();
      await pumpList(tester, viewModel);

      expect(find.byType(ListTile), findsNWidgets(2));
      expect(find.text('Estudiar pruebas'), findsOneWidget);
      expect(find.text('Prioridad: Alta'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      expect(find.byIcon(Icons.radio_button_unchecked), findsOneWidget);
    });

    testWidgets('error de carga → Reintentar → la lista se recupera', (
      tester,
    ) async {
      final repository = FailingTaskRepository(
        tasks: sampleTasks(),
        failures: 1,
      );
      final viewModel = TasksViewModel(repository);
      await viewModel.loadTasks();
      await pumpList(tester, viewModel);

      expect(find.text('Ocurrió un problema inesperado.'), findsOneWidget);
      expect(find.byType(ListTile), findsNothing);

      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(find.text('Ocurrió un problema inesperado.'), findsNothing);
      expect(find.byType(ListTile), findsNWidgets(2));
      expect(repository.loadCalls, 2);
    });
  });
}
