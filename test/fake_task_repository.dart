import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/features/tasks/domain/task.dart';

/// Repositorio falso en memoria: cumple el contrato sin consultar internet.
class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository(this.tasks);

  final List<Task> tasks;
  int loadCalls = 0;

  @override
  Future<List<Task>> getTasks() async {
    loadCalls++;
    return List<Task>.of(tasks);
  }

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

/// Fake que falla las primeras [failures] cargas con [error] y después
/// responde normalmente; sirve para probar error → Reintentar → recuperación.
class FailingTaskRepository extends FakeTaskRepository {
  FailingTaskRepository({
    List<Task>? tasks,
    this.failures = 1 << 30,
    this.error = const _NoConnection(),
  }) : super(tasks ?? []);

  final int failures;
  final Object error;

  @override
  Future<List<Task>> getTasks() async {
    loadCalls++;
    if (loadCalls <= failures) throw error;
    return List<Task>.of(tasks);
  }
}

class _NoConnection implements Exception {
  const _NoConnection();
}

/// Tareas de ejemplo compartidas por las pruebas.
List<Task> sampleTasks() => [
  const Task(
    id: 1,
    title: 'Estudiar pruebas',
    description: 'Unitarias y de widgets',
    priority: 'Alta',
    isCompleted: false,
    userId: 1,
  ),
  const Task(
    id: 2,
    title: 'Subir evidencia',
    description: '',
    priority: 'Baja',
    isCompleted: true,
    userId: 1,
  ),
];
