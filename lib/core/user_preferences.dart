import 'package:shared_preferences/shared_preferences.dart';

/// Guarda preferencias pequeñas y no sensibles en el dispositivo.
///
/// Es una preferencia local, no una sesión: no guarda contraseñas ni tokens.
class UserPreferences {
  UserPreferences(this._preferences);

  final SharedPreferencesAsync _preferences;
  static const _nameKey = 'user_name';
  static const defaultName = 'Estudiante';

  /// Devuelve el nombre guardado o [defaultName] si todavía no hay ninguno.
  Future<String> readName() async {
    final name = await _preferences.getString(_nameKey);
    if (name == null || name.trim().isEmpty) return defaultName;
    return name;
  }

  Future<void> saveName(String name) async {
    await _preferences.setString(_nameKey, name.trim());
  }
}
