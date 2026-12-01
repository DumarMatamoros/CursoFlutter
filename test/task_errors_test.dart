import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:taskflow/app/taskflow_app.dart';
import 'package:taskflow/core/task_failure.dart';
import 'package:taskflow/features/tasks/data/remote_task_repository.dart';
import 'package:taskflow/features/tasks/data/task_api_service.dart';
import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/features/tasks/domain/task.dart';
import 'package:taskflow/features/tasks/presentation/tasks_view_model.dart';

/// Service falso que lanza siempre el error indicado, en todas las peticiones.
class ThrowingApiService extends TaskApiService {
  ThrowingApiService(this.error);

  final Object error;

  @override
  Future<List<Task>> getTasks() async => throw error;

  @override
  Future<Task> createTask(String title) async => throw error;

  @override
  Future<void> updateTask(Task task) async => throw error;

  @override
  Future<void> deleteTask(int id) async => throw error;
}

DioException dioError(DioExceptionType type, {int? statusCode}) {
  final options = RequestOptions(path: '/todos');
  return DioException(
    requestOptions: options,
    type: type,
    response: statusCode == null
        ? null
        : Response(requestOptions: options, statusCode: statusCode),
  );
}

Future<String> loadFailure(Object error) async {
  final repository = RemoteTaskRepository(ThrowingApiService(error));
  try {
    await repository.getTasks();
  } on TaskFailure catch (failure) {
    return failure.message;
  }
  fail('Se esperaba un TaskFailure');
}

/// Repositorio controlable: cada POST espera a que el test lo complete con
/// [finish] o lo haga fallar con [failWith].
class ControlledRepository implements TaskRepository {
  ControlledRepository({this.loadError});

  final Object? loadError;
  Completer<void> _pending = Completer<void>();
  int createCalls = 0;
  int loadCalls = 0;

  void finish() => _pending.complete();
  void failWith(Object error) => _pending.completeError(error);

  @override
  Future<List<Task>> getTasks() async {
    loadCalls++;
    final error = loadError;
    if (error != null && loadCalls == 1) throw error;
    return [];
  }

  @override
  void save(Task task) {}

  @override
  Future<Task> createTask(
    String title,
    String description,
    String priority,
  ) async {
    createCalls++;
    _pending = Completer<void>();
    await _pending.future;
    return Task(
      id: createCalls,
      title: title,
      description: description,
      priority: priority,
      isCompleted: false,
      userId: 1,
    );
  }

  @override
  Future<void> updateTask(Task task) async {}

  @override
  Future<void> deleteTask(int id) async {}
}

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

/// Abre el formulario, escribe el título y toca Guardar sin esperar la
/// respuesta (el indicador de progreso no dejaría terminar pumpAndSettle).
Future<void> fillAndSave(WidgetTester tester, String title) async {
  await tester.tap(find.text('Nueva tarea'));
  await tester.pumpAndSettle();
  await tester.enterText(find.widgetWithText(TextFormField, 'Título'), title);
  await tester.tap(find.text('Guardar'));
  await tester.pump();
}

const networkMessage = 'Revisa tu conexión a internet.';

void main() {
  group('Traducción de errores en el repositorio', () {
    test('Espera agotada al conectar o recibir', () async {
      expect(
        await loadFailure(dioError(DioExceptionType.connectionTimeout)),
        'El servidor tardó demasiado.',
      );
      expect(
        await loadFailure(dioError(DioExceptionType.receiveTimeout)),
        'El servidor tardó demasiado.',
      );
    });

    test('Sin respuesta del servidor es un error de conexión', () async {
      expect(
        await loadFailure(dioError(DioExceptionType.connectionError)),
        networkMessage,
      );
    });

    test('Una respuesta HTTP muestra su código', () async {
      expect(
        await loadFailure(
          dioError(DioExceptionType.badResponse, statusCode: 404),
        ),
        'El servidor respondió con error 404: no encontró el recurso.',
      );
      expect(
        await loadFailure(
          dioError(DioExceptionType.badResponse, statusCode: 503),
        ),
        'El servidor respondió con error 503: inténtalo más tarde.',
      );
      expect(
        await loadFailure(
          dioError(DioExceptionType.badResponse, statusCode: 400),
        ),
        'El servidor respondió con error 400.',
      );
    });

    test('Datos con formato inesperado', () async {
      expect(
        await loadFailure(const FormatException('json')),
        'La API devolvió datos inesperados.',
      );
    });

    test('Crear, editar y eliminar también traducen sus errores', () async {
      final repository = RemoteTaskRepository(
        ThrowingApiService(dioError(DioExceptionType.connectionError)),
      );
      const task = Task(
        id: 1,
        title: 'Tarea',
        description: '',
        priority: 'Media',
        isCompleted: false,
        userId: 2,
      );
      final network = isA<TaskFailure>().having(
        (failure) => failure.message,
        'message',
        networkMessage,
      );

      await expectLater(
        repository.createTask('Tarea', '', 'Media'),
        throwsA(network),
      );
      await expectLater(repository.updateTask(task), throwsA(network));
      await expectLater(repository.deleteTask(1), throwsA(network));
    });
  });

  group('ViewModel', () {
    test(
      'Un error desconocido al cargar muestra un mensaje genérico',
      () async {
        final viewModel = TasksViewModel(
          ControlledRepository(loadError: StateError('detalle técnico')),
        );
        await viewModel.loadTasks();

        expect(viewModel.errorMessage, 'Ocurrió un problema inesperado.');
        expect(viewModel.isLoading, isFalse);
      },
    );

    test('Un segundo guardado mientras espera no repite la petición', () async {
      final repository = ControlledRepository();
      final viewModel = TasksViewModel(repository);

      final first = viewModel.createTask('Primera', '', 'Media');
      expect(viewModel.isSaving, isTrue);
      expect(await viewModel.createTask('Repetida', '', 'Media'), isFalse);

      repository.finish();
      expect(await first, isTrue);
      expect(repository.createCalls, 1);
      expect(viewModel.isSaving, isFalse);
      expect(viewModel.tasks.map((task) => task.title), ['Primera']);
    });

    test(
      'Un fallo al guardar libera isSaving y llega como TaskFailure',
      () async {
        final repository = ControlledRepository();
        final viewModel = TasksViewModel(repository);

        final saving = viewModel.createTask('Falla', '', 'Media');
        repository.failWith(Exception('HTTP 500'));

        await expectLater(
          saving,
          throwsA(
            isA<TaskFailure>().having(
              (failure) => failure.message,
              'message',
              'Ocurrió un problema inesperado.',
            ),
          ),
        );
        expect(viewModel.isSaving, isFalse);
        expect(viewModel.tasks, isEmpty);
      },
    );
  });

  group('Pantallas', () {
    testWidgets('Error de carga → Reintentar → la app se recupera', (
      tester,
    ) async {
      final repository = ControlledRepository(
        loadError: const TaskFailure(networkMessage),
      );
      await openApp(tester, repository);

      expect(find.text(networkMessage), findsOneWidget);
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(repository.loadCalls, 2);
      expect(find.text(networkMessage), findsNothing);
      expect(find.text('Todavía no hay tareas para mostrar.'), findsOneWidget);
    });

    testWidgets('Guardar se deshabilita mientras espera la respuesta', (
      tester,
    ) async {
      final repository = ControlledRepository();
      await openApp(tester, repository);
      await fillAndSave(tester, 'Tarea lenta');

      expect(find.text('Guardando…'), findsOneWidget);
      final button = find.ancestor(
        of: find.text('Guardando…'),
        matching: find.byWidgetPredicate(
          (widget) => widget is ButtonStyleButton,
        ),
      );
      expect(tester.widget<ButtonStyleButton>(button).onPressed, isNull);

      // Tocar otra vez no envía un segundo POST.
      await tester.tap(find.text('Guardando…'), warnIfMissed: false);
      await tester.pump();
      expect(repository.createCalls, 1);

      repository.finish();
      await tester.pumpAndSettle();
      expect(find.text('Tarea creada'), findsOneWidget);
      expect(find.text('Tarea lenta'), findsOneWidget);
    });

    testWidgets(
      'Si el POST falla se conservan los datos y se puede reintentar',
      (tester) async {
        final repository = ControlledRepository();
        await openApp(tester, repository);
        await fillAndSave(tester, 'Reintentar tarea');

        repository.failWith(const TaskFailure(networkMessage));
        await tester.pumpAndSettle();

        expect(
          find.text('No se pudo crear la tarea. $networkMessage'),
          findsOneWidget,
        );
        expect(find.text('Reintentar tarea'), findsOneWidget);
        expect(find.text('Guardar'), findsOneWidget);

        await tester.tap(find.text('Guardar'));
        await tester.pump();
        repository.finish();
        await tester.pumpAndSettle();

        expect(repository.createCalls, 2);
        expect(find.text('Mis tareas'), findsOneWidget);
        expect(find.text('Tarea creada'), findsOneWidget);
      },
    );
  });
}
