import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:taskflow/features/tasks/domain/task.dart';
import 'package:taskflow/features/tasks/presentation/task_list_screen.dart';
import 'package:taskflow/features/tasks/presentation/tasks_view_model.dart';

import 'fake_task_repository.dart';
import 'finders.dart';

const noResults = 'No hay resultados para estos filtros.';

Task task(int id, String title, {bool done = false}) => Task(
  id: id,
  title: title,
  description: '',
  priority: 'Media',
  isCompleted: done,
  userId: 1,
);

/// Tres tareas: dos sobre Flutter (una completada) y una de compras.
List<Task> searchTasks() => [
  task(1, 'Estudiar Flutter'),
  task(2, 'Repasar flutter test', done: true),
  task(3, 'Comprar pan'),
];

Future<TasksViewModel> loadedViewModel() async {
  final viewModel = TasksViewModel(FakeTaskRepository(searchTasks()));
  await viewModel.loadTasks();
  return viewModel;
}

List<String> titles(TasksViewModel viewModel) =>
    viewModel.visibleTasks.map((task) => task.title).toList();

Future<void> pumpList(WidgetTester tester, TasksViewModel viewModel) async {
  final router = GoRouter(
    routes: [GoRoute(path: '/', builder: (_, _) => const TaskListScreen())],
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

Future<void> search(WidgetTester tester, String text) async {
  await tester.enterText(
    find.widgetWithText(TextField, 'Buscar por título'),
    text,
  );
  await tester.pumpAndSettle();
}

Future<void> tapOnlyPending(WidgetTester tester) async {
  await tester.tap(find.text('Solo pendientes'));
  await tester.pumpAndSettle();
}

Future<void> tapClear(WidgetTester tester) async {
  await tester.tap(find.text('Limpiar filtros'));
  await tester.pumpAndSettle();
}

void main() {
  group('TasksViewModel búsqueda y filtro', () {
    test('sin filtros muestra todas las tareas', () async {
      final viewModel = await loadedViewModel();

      expect(viewModel.visibleTasks, hasLength(3));
      expect(viewModel.hasFilters, isFalse);
    });

    test('la búsqueda ignora mayúsculas y espacios sobrantes', () async {
      final viewModel = await loadedViewModel();

      viewModel.setQuery('  FLUTTER ');

      expect(titles(viewModel), ['Estudiar Flutter', 'Repasar flutter test']);
      expect(viewModel.hasFilters, isTrue);
    });

    test('Solo pendientes oculta las completadas', () async {
      final viewModel = await loadedViewModel();

      viewModel.setOnlyPending(true);

      expect(titles(viewModel), ['Estudiar Flutter', 'Comprar pan']);
    });

    test('texto y Solo pendientes se combinan', () async {
      final viewModel = await loadedViewModel();

      viewModel
        ..setQuery('flutter')
        ..setOnlyPending(true);

      expect(titles(viewModel), ['Estudiar Flutter']);
    });

    test('cero coincidencias no borra la lista original', () async {
      final viewModel = await loadedViewModel();

      viewModel.setQuery('no existe');

      expect(viewModel.visibleTasks, isEmpty);
      expect(viewModel.tasks, hasLength(3));
      expect(viewModel.isEmpty, isFalse);
    });

    test('clearFilters recupera la lista completa', () async {
      final viewModel = await loadedViewModel();
      viewModel
        ..setQuery('pan')
        ..setOnlyPending(true);

      viewModel.clearFilters();

      expect(viewModel.query, isEmpty);
      expect(viewModel.onlyPending, isFalse);
      expect(viewModel.visibleTasks, hasLength(3));
    });
  });

  group('Pantalla de lista con filtros', () {
    testWidgets('escribir en el buscador filtra sin distinguir mayúsculas', (
      tester,
    ) async {
      await pumpList(tester, await loadedViewModel());
      expect(taskTiles, findsNWidgets(3));

      await search(tester, 'COMPRAR');

      expect(taskTiles, findsOneWidget);
      expect(find.text('Comprar pan'), findsOneWidget);
      expect(find.text('Estudiar Flutter'), findsNothing);
    });

    testWidgets('búsqueda y Solo pendientes juntas', (tester) async {
      await pumpList(tester, await loadedViewModel());

      await search(tester, 'flutter');
      expect(taskTiles, findsNWidgets(2));

      await tapOnlyPending(tester);

      expect(taskTiles, findsOneWidget);
      expect(find.text('Estudiar Flutter'), findsOneWidget);
      expect(find.text('Repasar flutter test'), findsNothing);
    });

    testWidgets('cero resultados muestra su mensaje, no el de lista vacía', (
      tester,
    ) async {
      await pumpList(tester, await loadedViewModel());

      await search(tester, 'zzz');

      expect(find.text(noResults), findsOneWidget);
      expect(find.text('Todavía no hay tareas para mostrar.'), findsNothing);
      expect(taskTiles, findsNothing);
    });

    testWidgets('Limpiar filtros vacía el campo y recupera todas las tareas', (
      tester,
    ) async {
      final viewModel = await loadedViewModel();
      await pumpList(tester, viewModel);
      await search(tester, 'zzz');
      await tapOnlyPending(tester);

      await tapClear(tester);

      expect(find.text(noResults), findsNothing);
      expect(taskTiles, findsNWidgets(3));
      final field = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Buscar por título'),
      );
      expect(field.controller!.text, isEmpty);
      expect(viewModel.hasFilters, isFalse);
    });

    testWidgets('Limpiar filtros está deshabilitado sin filtros activos', (
      tester,
    ) async {
      await pumpList(tester, await loadedViewModel());

      final button = find.ancestor(
        of: find.text('Limpiar filtros'),
        matching: find.byWidgetPredicate(
          (widget) => widget is ButtonStyleButton,
        ),
      );
      expect(tester.widget<ButtonStyleButton>(button).enabled, isFalse);

      await search(tester, 'pan');

      expect(tester.widget<ButtonStyleButton>(button).enabled, isTrue);
    });

    testWidgets('el estado y los botones de icono tienen etiqueta accesible', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpList(tester, await loadedViewModel());

      // El ListTile une sus etiquetas en un solo nodo: el lector anuncia el
      // estado junto al título, sin depender del color del ícono.
      String labelOf(String title) =>
          tester.getSemantics(find.text(title)).label;
      expect(labelOf('Estudiar Flutter'), contains('Pendiente'));
      expect(labelOf('Comprar pan'), contains('Pendiente'));
      expect(labelOf('Repasar flutter test'), contains('Completada'));
      expect(find.byTooltip('Actualizar tareas'), findsOneWidget);
      handle.dispose();
    });
  });
}
