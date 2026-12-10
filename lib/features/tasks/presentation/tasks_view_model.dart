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

  // Búsqueda y filtro: solo cambian qué se muestra, nunca modifican _tasks.
  String query = '';
  bool onlyPending = false;

  List<Task> get visibleTasks => tasks.where((task) {
    final matchesText = task.title.toLowerCase().contains(
      query.trim().toLowerCase(),
    );
    final matchesState = !onlyPending || !task.isCompleted;
    return matchesText && matchesState;
  }).toList();

  /// `true` si hay texto de búsqueda o está activo «Solo pendientes».
  bool get hasFilters => query.trim().isNotEmpty || onlyPending;

  void setQuery(String value) {
    query = value;
    notifyListeners();
  }

  void setOnlyPending(bool value) {
    onlyPending = value;
    notifyListeners();
  }

  void clearFilters() {
    query = '';
    onlyPending = false;
    notifyListeners();
  }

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
  Future<bool> toggleCompleted(int id) async {
    final task = findTask(id);
    if (task == null) return false;
    return updateTask(task.copyWith(isCompleted: !task.isCompleted));
  }

  /// Ejecuta una acción de guardado una sola vez: mientras espera, [isSaving]
  /// es `true` y los botones se deshabilitan para no repetir la petición.
  ///
  /// Devuelve `false` si ya había otro guardado en curso (no se hizo nada).
  /// Si la acción falla lanza siempre un [TaskFailure] con un mensaje útil.
  Future<bool> _save(Future<void> Function() action) async {
    if (_isSaving) return false;
    _isSaving = true;
    notifyListeners();
    try {
      await action();
      return true;
    } on TaskFailure {
      rethrow;
    } catch (error) {
      debugPrint('Error al guardar: $error');
      throw const TaskFailure('Ocurrió un problema inesperado.');
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> createTask(String title, String description, String priority) {
    return _save(() async {
      final created = await _repository.createTask(
        title,
        description,
        priority,
      );
      _tasks = [..._tasks, created];
    });
  }

  Future<bool> updateTask(Task task) {
    return _save(() async {
      await _repository.updateTask(task);
      _tasks = [
        for (final item in _tasks)
          if (item.id == task.id) task else item,
      ];
    });
  }

  Future<bool> deleteTask(int id) {
    return _save(() async {
      await _repository.deleteTask(id);
      _tasks = _tasks.where((task) => task.id != id).toList();
    });
  }
}
