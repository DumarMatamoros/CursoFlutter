import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/taskflow_app.dart';
import 'core/user_name_view_model.dart';
import 'core/user_preferences.dart';
import 'features/tasks/data/remote_task_repository.dart';
import 'features/tasks/data/task_api_service.dart';
import 'features/tasks/data/task_repository.dart';
import 'features/tasks/presentation/tasks_view_model.dart';

void main() {
  final TaskRepository repository = RemoteTaskRepository(TaskApiService());

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<TasksViewModel>(
          create: (_) => TasksViewModel(repository)..loadTasks(),
        ),
        ChangeNotifierProvider<UserNameViewModel>(
          create: (_) =>
              UserNameViewModel(UserPreferences(SharedPreferencesAsync()))
                ..load(),
        ),
      ],
      child: const TaskFlowApp(),
    ),
  );
}
