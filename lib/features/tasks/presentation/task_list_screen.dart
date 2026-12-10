import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/user_name_view_model.dart';
import 'task_form_screen.dart';
import 'task_search_controls.dart';
import 'tasks_view_model.dart';

class TaskListScreen extends StatelessWidget {
  const TaskListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TasksViewModel>();
    // El saludo es opcional: sin preferencias (por ejemplo, en pruebas que
    // solo montan la lista) la pantalla funciona igual.
    final userName = context.watch<UserNameViewModel?>();

    return Scaffold(
      appBar: AppBar(
        title: userName == null || userName.isLoading
            ? const Text('Mis tareas')
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Mis tareas'),
                  Text(
                    'Hola, ${userName.name}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
        actions: [
          IconButton(
            tooltip: 'Actualizar tareas',
            icon: const Icon(Icons.refresh),
            onPressed: viewModel.isLoading
                ? null
                : () => context.read<TasksViewModel>().loadTasks(),
          ),
          IconButton(
            tooltip: 'Configuración',
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: _buildBody(context, viewModel),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Nueva tarea'),
        // Mientras se guarda otra acción, el botón queda deshabilitado.
        onPressed: viewModel.isSaving
            ? null
            : () async {
                // El formulario hace el POST y solo devuelve el borrador
                // cuando la tarea ya se creó.
                final draft = await context.push<TaskDraft>('/new');
                if (!context.mounted || draft == null) return;
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(const SnackBar(content: Text('Tarea creada')));
              },
      ),
    );
  }

  Widget _buildBody(BuildContext context, TasksViewModel viewModel) {
    if (viewModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final error = viewModel.errorMessage;
    if (error != null) {
      return _StateMessage(
        icon: Icons.cloud_off,
        message: error,
        actionLabel: 'Reintentar',
        onAction: () => context.read<TasksViewModel>().loadTasks(),
      );
    }

    if (viewModel.isEmpty) {
      return _StateMessage(
        icon: Icons.inbox_outlined,
        message: 'Todavía no hay tareas para mostrar.',
        actionLabel: 'Actualizar',
        onAction: () => context.read<TasksViewModel>().loadTasks(),
      );
    }

    final tasks = viewModel.visibleTasks;
    return Column(
      children: [
        const TaskSearchControls(),
        if (tasks.isEmpty)
          // Cero coincidencias es distinto de la lista vacía de la API: las
          // tareas siguen cargadas y basta con limpiar los filtros.
          const Expanded(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.search_off, size: 48),
                    SizedBox(height: 16),
                    Text(
                      'No hay resultados para estos filtros.',
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Prueba otro texto o toca «Limpiar filtros».',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => context.read<TasksViewModel>().loadTasks(),
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: tasks.length,
                itemBuilder: (context, index) {
                  final task = tasks[index];
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        task.isCompleted
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: task.isCompleted ? Colors.green : null,
                        // El estado no depende solo del color: el lector de
                        // pantalla lo anuncia con texto.
                        semanticLabel: task.isCompleted
                            ? 'Completada'
                            : 'Pendiente',
                      ),
                      title: Text(task.title),
                      subtitle: Text('Prioridad: ${task.priority}'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/task/${task.id}'),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _StateMessage extends StatelessWidget {
  const _StateMessage({
    required this.icon,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}
