import 'package:flutter/foundation.dart';

import 'user_preferences.dart';

/// Comparte el nombre recordado entre la configuración y la lista, para que
/// el saludo cambie apenas se guarda, sin reiniciar la app.
class UserNameViewModel extends ChangeNotifier {
  UserNameViewModel(this._preferences);

  final UserPreferences _preferences;

  String _name = UserPreferences.defaultName;
  bool _isLoading = true;

  String get name => _name;
  bool get isLoading => _isLoading;

  Future<void> load() async {
    try {
      _name = await _preferences.readName();
    } catch (_) {
      // Si el almacenamiento falla, la app sigue con el nombre inicial.
      _name = UserPreferences.defaultName;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Guarda el nombre sin espacios sobrantes. Devuelve false si está vacío.
  Future<bool> save(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return false;
    await _preferences.saveName(clean);
    _name = clean;
    notifyListeners();
    return true;
  }
}
