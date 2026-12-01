import 'package:flutter/foundation.dart';

import '../../../core/task_failure.dart';
import '../data/task_repository.dart';
import '../domain/task.dart';

class TasksViewModel extends ChangeNotifier {
  TasksViewModel(this._repository);

  final TaskRepository _repository;

  List<Task> _tasks = [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  List<Task> get tasks => List.unmodifiable(_tasks);
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  bool get isEmpty => _tasks.isEmpty;

  Future<void> loadTasks() async {
    if (_isLoading) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _tasks = await _repository.getTasks();
    } on TaskFailure catch (failure) {
      _tasks = [];
      _errorMessage = failure.message;
    } catch (error) {
      _tasks = [];
      _errorMessage = 'Ocurrió un problema inesperado.';
      debugPrint('Error al cargar tareas: $error');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Task? findTask(int? id) {
    if (id == null) return null;
    for (final task in _tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  /// Cambia el estado con un PATCH; la lista solo cambia si la API responde.
  Future<void> toggleCompleted(int id) async {
    final task = findTask(id);
    if (task == null) return;
    await updateTask(task.copyWith(isCompleted: !task.isCompleted));
  }

  /// Ejecuta una acción de guardado una sola vez: mientras espera, [isSaving]
  /// es `true` y los botones se deshabilitan para no repetir la petición.
  Future<void> _save(Future<void> Function() action) async {
    if (_isSaving) return;
    _isSaving = true;
    notifyListeners();
    try {
      await action();
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> createTask(String title, String description, String priority) {
    return _save(() async {
      final created = await _repository.createTask(
        title,
        description,
        priority,
      );
      _tasks = [..._tasks, created];
    });
  }

  Future<void> updateTask(Task task) {
    return _save(() async {
      await _repository.updateTask(task);
      _tasks = [
        for (final item in _tasks)
          if (item.id == task.id) task else item,
      ];
    });
  }

  Future<void> deleteTask(int id) {
    return _save(() async {
      await _repository.deleteTask(id);
      _tasks = _tasks.where((task) => task.id != id).toList();
    });
  }
}
