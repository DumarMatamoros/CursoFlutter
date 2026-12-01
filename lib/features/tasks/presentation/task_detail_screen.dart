import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/task_failure.dart';
import 'tasks_view_model.dart';

/// Muestra qué acción falló y por qué, con el mensaje de [TaskFailure].
void _showFailure(BuildContext context, String action, TaskFailure failure) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$action. ${failure.message}')));
}

class TaskDetailScreen extends StatelessWidget {
  const TaskDetailScreen({super.key, required this.taskId});

  final int? taskId;

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TasksViewModel>();
    final task = viewModel.findTask(taskId);
    final isSaving = viewModel.isSaving;

    return Scaffold(
      appBar: AppBar(title: const Text('Detalle de tarea')),
      body: task == null
          ? const Center(child: Text('No se encontró esta tarea.'))
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                // Indica que hay una petición en curso; los botones esperan.
                if (isSaving) ...[
                  const LinearProgressIndicator(),
                  const SizedBox(height: 16),
                ],
                Text(
                  task.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                Text(task.description),
                const SizedBox(height: 16),
                Text('Prioridad: ${task.priority}'),
                Text(
                  task.isCompleted ? 'Estado: completada' : 'Estado: pendiente',
                ),
                Text('Usuario: ${task.userId}'),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          try {
                            await context
                                .read<TasksViewModel>()
                                .toggleCompleted(task.id);
                          } on TaskFailure catch (failure) {
                            if (!context.mounted) return;
                            _showFailure(
                              context,
                              'No se pudo cambiar el estado',
                              failure,
                            );
                          }
                        },
                  child: Text(
                    task.isCompleted
                        ? 'Marcar como pendiente'
                        : 'Marcar como completada',
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final newTitle = await showDialog<String>(
                            context: context,
                            builder: (_) =>
                                _EditTitleDialog(initialTitle: task.title),
                          );
                          if (!context.mounted ||
                              newTitle == null ||
                              newTitle.length < 3) {
                            return;
                          }
                          try {
                            final saved = await context
                                .read<TasksViewModel>()
                                .updateTask(task.copyWith(title: newTitle));
                            if (saved && context.mounted) {
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  const SnackBar(
                                    content: Text('Tarea actualizada'),
                                  ),
                                );
                            }
                          } on TaskFailure catch (failure) {
                            if (!context.mounted) return;
                            _showFailure(
                              context,
                              'No se pudo actualizar',
                              failure,
                            );
                          }
                        },
                  child: const Text('Editar título'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (dialogContext) => AlertDialog(
                              title: const Text('Eliminar tarea'),
                              content: Text('¿Eliminar ${task.title}?'),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(dialogContext, false),
                                  child: const Text('Cancelar'),
                                ),
                                FilledButton(
                                  onPressed: () =>
                                      Navigator.pop(dialogContext, true),
                                  child: const Text('Eliminar'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed != true || !context.mounted) return;
                          try {
                            final deleted = await context
                                .read<TasksViewModel>()
                                .deleteTask(task.id);
                            if (deleted && context.mounted) context.pop();
                          } on TaskFailure catch (failure) {
                            if (!context.mounted) return;
                            _showFailure(
                              context,
                              'No se pudo eliminar la tarea',
                              failure,
                            );
                          }
                        },
                  child: const Text('Eliminar tarea'),
                ),
              ],
            ),
    );
  }
}

/// Diálogo con su propio controller: se libera en dispose(), cuando el diálogo
/// ya terminó de cerrarse, y no mientras su animación de salida lo sigue usando.
class _EditTitleDialog extends StatefulWidget {
  const _EditTitleDialog({required this.initialTitle});

  final String initialTitle;

  @override
  State<_EditTitleDialog> createState() => _EditTitleDialogState();
}

class _EditTitleDialogState extends State<_EditTitleDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialTitle,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar título'),
      content: TextField(
        controller: _controller,
        decoration: const InputDecoration(labelText: 'Título'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
