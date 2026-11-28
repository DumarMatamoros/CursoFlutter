import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:taskflow/app/taskflow_app.dart';
import 'package:taskflow/features/tasks/data/local_task_repository.dart';
import 'package:taskflow/features/tasks/data/remote_task_repository.dart';
import 'package:taskflow/features/tasks/data/task_api_service.dart';
import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/features/tasks/domain/task.dart';
import 'package:taskflow/features/tasks/presentation/tasks_view_model.dart';

/// Repositorio que carga las tareas locales pero falla en toda escritura,
/// como si la API respondiera con error.
class FailingWritesRepository extends LocalTaskRepository {
  @override
  Future<Task> createTask(String title, String description, String priority) =>
      throw Exception('HTTP 500');

  @override
  Future<void> updateTask(Task task) => throw Exception('HTTP 500');

  @override
  Future<void> deleteTask(int id) => throw Exception('HTTP 500');
}

/// Service falso que imita a JSONPlaceholder: todo POST responde id 201.
class FakeApiService extends TaskApiService {
  @override
  Future<List<Task>> getTasks() async => [];

  @override
  Future<Task> createTask(String title) async => Task(
    id: 201,
    title: title,
    description: '',
    priority: '',
    isCompleted: false,
    userId: TaskApiService.userId,
  );
}

const pendingTitle = 'Navegar al detalle de la tarea';

Future<void> openApp(WidgetTester tester, TaskRepository repository) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<TasksViewModel>(
      create: (_) => TasksViewModel(repository)..loadTasks(),
      child: const TaskFlowApp(),
    ),
  );
  // appRouter es global: se vuelve a '/' para que cada test empiece limpio.
  appRouter.go('/');
  await tester.pumpAndSettle();
}

Future<void> openDetail(WidgetTester tester, String title) async {
  await tester.tap(find.text(title));
  await tester.pumpAndSettle();
}

Future<void> tapButton(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> createFromForm(WidgetTester tester, String title) async {
  await tester.tap(find.text('Nueva tarea'));
  await tester.pumpAndSettle();
  await tester.enterText(find.widgetWithText(TextFormField, 'Título'), title);
  await tester.tap(find.text('Guardar'));
  await tester.pumpAndSettle();
}

Future<void> editTitle(WidgetTester tester, String newTitle) async {
  await tapButton(tester, 'Editar título');
  await tester.enterText(find.byType(TextField).last, newTitle);
  await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
  await tester.pumpAndSettle();
}

void main() {
  group('Crear', () {
    testWidgets('POST correcto agrega la tarea a la lista', (tester) async {
      await openApp(tester, LocalTaskRepository());
      expect(find.byType(ListTile), findsNWidgets(5));

      await createFromForm(tester, 'Repasar CRUD');

      expect(find.text('Tarea creada'), findsOneWidget);
      expect(find.byType(ListTile), findsNWidgets(6));
      expect(find.text('Repasar CRUD'), findsOneWidget);
    });

    testWidgets('Un fallo no anuncia éxito ni agrega la tarea', (tester) async {
      await openApp(tester, FailingWritesRepository());
      await createFromForm(tester, 'Tarea que falla');

      expect(find.text('No se pudo crear la tarea'), findsOneWidget);
      expect(find.text('Tarea creada'), findsNothing);
      expect(find.byType(ListTile), findsNWidgets(5));
    });

    test('Dos POST con id 201 producen ids distintos', () async {
      final repository = RemoteTaskRepository(FakeApiService());
      final first = await repository.createTask('Primera', '', 'Media');
      final second = await repository.createTask('Segunda', '', 'Media');

      expect(first.id, 201);
      expect(second.id, 202);
    });
  });

  group('Editar', () {
    testWidgets('Guardar un título nuevo actualiza detalle y lista', (
      tester,
    ) async {
      await openApp(tester, LocalTaskRepository());
      await openDetail(tester, pendingTitle);
      await editTitle(tester, 'Detalle con go_router');

      expect(find.text('Tarea actualizada'), findsOneWidget);
      expect(find.text('Detalle con go_router'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Detalle con go_router'), findsOneWidget);
      expect(find.text(pendingTitle), findsNothing);
    });

    testWidgets('Un título de menos de 3 caracteres no se guarda', (
      tester,
    ) async {
      await openApp(tester, LocalTaskRepository());
      await openDetail(tester, pendingTitle);
      await editTitle(tester, 'ab');

      expect(find.text('Tarea actualizada'), findsNothing);
      expect(find.text(pendingTitle), findsOneWidget);
    });

    testWidgets('Un fallo muestra error y conserva el título', (tester) async {
      await openApp(tester, FailingWritesRepository());
      await openDetail(tester, pendingTitle);
      await editTitle(tester, 'Título que falla');

      expect(find.text('No se pudo actualizar'), findsOneWidget);
      expect(find.text('Tarea actualizada'), findsNothing);
      expect(find.text(pendingTitle), findsOneWidget);
    });

    testWidgets('Un fallo al cambiar el estado lo deja como estaba', (
      tester,
    ) async {
      await openApp(tester, FailingWritesRepository());
      await openDetail(tester, pendingTitle);
      await tapButton(tester, 'Marcar como completada');

      expect(find.text('No se pudo cambiar el estado'), findsOneWidget);
      expect(find.text('Estado: pendiente'), findsOneWidget);
    });
  });

  group('Eliminar', () {
    testWidgets('Cancelar la confirmación conserva la tarea', (tester) async {
      await openApp(tester, LocalTaskRepository());
      await openDetail(tester, pendingTitle);
      await tapButton(tester, 'Eliminar tarea');
      expect(find.text('¿Eliminar $pendingTitle?'), findsOneWidget);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(find.text('Detalle de tarea'), findsOneWidget);
      expect(find.text(pendingTitle), findsOneWidget);
    });

    testWidgets('Confirmar elimina la tarea y vuelve a la lista', (
      tester,
    ) async {
      await openApp(tester, LocalTaskRepository());
      await openDetail(tester, pendingTitle);
      await tapButton(tester, 'Eliminar tarea');
      await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
      await tester.pumpAndSettle();

      expect(find.text('Mis tareas'), findsOneWidget);
      expect(find.byType(ListTile), findsNWidgets(4));
      expect(find.text(pendingTitle), findsNothing);
    });

    testWidgets('Un fallo muestra error y no borra la tarea', (tester) async {
      await openApp(tester, FailingWritesRepository());
      await openDetail(tester, pendingTitle);
      await tapButton(tester, 'Eliminar tarea');
      await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
      await tester.pumpAndSettle();

      expect(find.text('No se pudo eliminar la tarea'), findsOneWidget);
      expect(find.text('Detalle de tarea'), findsOneWidget);
    });
  });
}
