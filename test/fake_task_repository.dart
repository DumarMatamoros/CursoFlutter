import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/features/tasks/domain/task.dart';

/// Repositorio falso en memoria: cumple el contrato sin consultar internet.
class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository(this.tasks);

  final List<Task> tasks;

  @override
  Future<List<Task>> getTasks() async => List<Task>.of(tasks);

  @override
  void save(Task task) {
    final index = tasks.indexWhere((item) => item.id == task.id);
    if (index != -1) tasks[index] = task;
  }

  @override
  Future<Task> createTask(
    String title,
    String description,
    String priority,
  ) async {
    final task = Task(
      id: tasks.length + 1,
      title: title,
      description: description,
      priority: priority,
      isCompleted: false,
      userId: 1,
    );
    tasks.add(task);
    return task;
  }

  @override
  Future<void> updateTask(Task task) async => save(task);

  @override
  Future<void> deleteTask(int id) async {
    tasks.removeWhere((task) => task.id == id);
  }
}

/// Fake que siempre falla al cargar, para probar el camino de error.
class FailingTaskRepository extends FakeTaskRepository {
  FailingTaskRepository() : super([]);

  @override
  Future<List<Task>> getTasks() async => throw Exception('Sin conexión');
}
