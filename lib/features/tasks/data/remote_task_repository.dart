import 'package:dio/dio.dart';

import '../../../core/task_failure.dart';
import '../domain/task.dart';
import 'task_api_service.dart';
import 'task_repository.dart';

class RemoteTaskRepository implements TaskRepository {
  RemoteTaskRepository(this._service);

  final TaskApiService _service;
  List<Task> _cache = [];

  /// Ejecuta una petición y traduce sus errores técnicos a [TaskFailure],
  /// para que la vista nunca muestre el texto de una excepción de Dio.
  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      throw _translate(error);
    } on FormatException {
      throw const TaskFailure('La API devolvió datos inesperados.');
    }
  }

  TaskFailure _translate(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const TaskFailure('El servidor tardó demasiado.');
      default:
        // Hubo respuesta HTTP: el problema está en la petición o el servidor.
        final statusCode = error.response?.statusCode;
        if (statusCode != null) {
          return TaskFailure(_messageForStatus(statusCode));
        }
        // Sin respuesta: la petición no llegó al servidor.
        return const TaskFailure('Revisa tu conexión a internet.');
    }
  }

  String _messageForStatus(int statusCode) {
    if (statusCode == 404) {
      return 'El servidor respondió con error 404: no encontró el recurso.';
    }
    if (statusCode >= 500) {
      return 'El servidor respondió con error $statusCode: '
          'inténtalo más tarde.';
    }
    return 'El servidor respondió con error $statusCode.';
  }

  @override
  Future<List<Task>> getTasks() {
    return _guard(() async {
      _cache = await _service.getTasks();
      return List.unmodifiable(_cache);
    });
  }

  @override
  void save(Task task) {
    // JSONPlaceholder no guarda cambios: solo actualizamos la copia en memoria.
    final index = _cache.indexWhere((item) => item.id == task.id);
    if (index == -1) return;
    _cache[index] = task;
  }

  @override
  Future<Task> createTask(String title, String description, String priority) {
    return _guard(() async {
      final response = await _service.createTask(title);
      // JSONPlaceholder responde siempre id 201: si ya existe, se usa el
      // siguiente libre para que cada tarea creada tenga un id único.
      final maxId = _cache.fold(
        0,
        (max, item) => item.id > max ? item.id : max,
      );
      final task = Task(
        id: response.id > maxId ? response.id : maxId + 1,
        title: title,
        description: description,
        priority: priority,
        isCompleted: false,
        userId: response.userId,
      );
      _cache = [..._cache, task];
      return task;
    });
  }

  @override
  Future<void> updateTask(Task task) {
    return _guard(() async {
      await _service.updateTask(task);
      save(task);
    });
  }

  @override
  Future<void> deleteTask(int id) {
    return _guard(() async {
      await _service.deleteTask(id);
      _cache = _cache.where((task) => task.id != id).toList();
    });
  }
}
