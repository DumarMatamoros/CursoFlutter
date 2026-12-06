import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'user_name_view_model.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _controller = TextEditingController();
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final viewModel = context.read<UserNameViewModel>();
    // Vuelve a leer del almacenamiento: así se ve lo que quedó guardado.
    await viewModel.load();
    // mounted: la pantalla puede haberse cerrado mientras se leía.
    if (!mounted) return;
    setState(() {
      _controller.text = viewModel.name;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final saved = await context.read<UserNameViewModel>().save(
      _controller.text,
    );
    if (!mounted) return;
    setState(() => _error = saved ? null : 'Escribe un nombre para guardarlo.');
    if (!saved) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Nombre guardado')));
  }

  @override
  Widget build(BuildContext context) {
    final rememberedName = context.watch<UserNameViewModel>().name;

    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _controller,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: 'Tu nombre',
                      errorText: _error,
                    ),
                    onSubmitted: (_) => _save(),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: _save, child: const Text('Guardar')),
                  const SizedBox(height: 24),
                  Text(
                    'Nombre recordado: $rememberedName',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Se guarda solo en este dispositivo. Es una preferencia '
                    'local, no una sesión ni una cuenta.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
    );
  }
}
