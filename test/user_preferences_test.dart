import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:taskflow/core/settings_screen.dart';
import 'package:taskflow/core/user_name_view_model.dart';
import 'package:taskflow/core/user_preferences.dart';
import 'package:taskflow/features/tasks/presentation/task_list_screen.dart';
import 'package:taskflow/features/tasks/presentation/tasks_view_model.dart';

import 'fake_task_repository.dart';

/// Cada llamada simula abrir la app: un objeto nuevo sobre el mismo
/// almacenamiento en memoria que reemplaza al del dispositivo.
UserPreferences openPreferences() => UserPreferences(SharedPreferencesAsync());

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  group('UserPreferences', () {
    test('sin nada guardado devuelve el nombre inicial', () async {
      expect(await openPreferences().readName(), 'Estudiante');
    });

    test('guarda el nombre sin espacios y lo recupera al reabrir', () async {
      await openPreferences().saveName('  Ana  ');

      expect(await openPreferences().readName(), 'Ana');
    });

    test('lee un nombre que ya estaba guardado', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({'user_name': 'Luis'});

      expect(await openPreferences().readName(), 'Luis');
    });
  });

  group('UserNameViewModel', () {
    test('carga el nombre guardado y apaga isLoading', () async {
      await openPreferences().saveName('Ana');
      final viewModel = UserNameViewModel(openPreferences());
      expect(viewModel.isLoading, isTrue);

      await viewModel.load();

      expect(viewModel.name, 'Ana');
      expect(viewModel.isLoading, isFalse);
    });

    test('un nombre vacío no se guarda', () async {
      final viewModel = UserNameViewModel(openPreferences());
      await viewModel.load();

      expect(await viewModel.save('   '), isFalse);
      expect(viewModel.name, 'Estudiante');
      expect(await openPreferences().readName(), 'Estudiante');
    });
  });

  group('Pantallas', () {
    late UserNameViewModel userName;

    Future<void> pumpApp(WidgetTester tester) async {
      userName = UserNameViewModel(openPreferences());
      await userName.load();
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const TaskListScreen()),
          GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => TasksViewModel(FakeTaskRepository([])),
            ),
            ChangeNotifierProvider.value(value: userName),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('la lista saluda con el nombre recordado', (tester) async {
      await openPreferences().saveName('Ana');
      await pumpApp(tester);

      expect(find.text('Hola, Ana'), findsOneWidget);
    });

    testWidgets('guardar en configuración actualiza el saludo', (tester) async {
      await pumpApp(tester);
      expect(find.text('Hola, Estudiante'), findsOneWidget);

      await tester.tap(find.byTooltip('Configuración'));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(TextField, 'Estudiante'),
        findsOneWidget,
        reason: 'el campo muestra el nombre inicial',
      );

      await tester.enterText(find.byType(TextField), 'Dumar');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(find.text('Nombre guardado'), findsOneWidget);
      expect(find.text('Nombre recordado: Dumar'), findsOneWidget);
      expect(await openPreferences().readName(), 'Dumar');

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Hola, Dumar'), findsOneWidget);
    });

    testWidgets('configuración avisa si el nombre está vacío', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byTooltip('Configuración'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '  ');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(find.text('Escribe un nombre para guardarlo.'), findsOneWidget);
      expect(find.text('Nombre guardado'), findsNothing);
      expect(userName.name, 'Estudiante');
    });
  });
}
