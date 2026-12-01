import 'package:dio/dio.dart';

import '../../../core/task_failure.dart';
import '../domain/task.dart';
import 'task_api_service.dart';
import 'task_repository.dart';

class RemoteTaskRepository implements TaskRepository {
  RemoteTaskRepository(this._service);

  final TaskApiService _service;
  List<Task> _cache = [];

  @override
  Future<List<Task>> getTasks() async {
    try {
      _cache = await _service.getTasks();
      return List.unmodifiable(_cache);
    } on DioException catch (error) {
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        throw const TaskFailure('El servidor tardó demasiado.');
      }
      final statusCode = error.response?.statusCode;
      if (statusCode != null) {
        throw TaskFailure('El servidor respondió con error $statusCode.');
      }
      throw const TaskFailure('Revisa tu conexión a internet.');
    } on FormatException {
      throw const TaskFailure('La API devolvió datos inesperados.');
    }
  }

  @override
  void save(Task task) {
    // JSONPlaceholder no guarda cambios: solo actualizamos la copia en memoria.
    final index = _cache.indexWhere((item) => item.id == task.id);
    if (index == -1) return;
    _cache[index] = task;
  }

  @override
  Future<Task> createTask(
    String title,
    String description,
    String priority,
  ) async {
    final response = await _service.createTask(title);
    // JSONPlaceholder responde siempre id 201: si ya existe, se usa el siguiente
    // libre para que cada tarea creada tenga un id único en la lista.
    final maxId = _cache.fold(0, (max, item) => item.id > max ? item.id : max);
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
  }

  @override
  Future<void> updateTask(Task task) async {
    await _service.updateTask(task);
    save(task);
  }

  @override
  Future<void> deleteTask(int id) async {
    await _service.deleteTask(id);
    _cache = _cache.where((task) => task.id != id).toList();
  }
}
