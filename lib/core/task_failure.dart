/// Error del proyecto con un mensaje pensado para el usuario.
/// El detalle técnico se queda en la consola, no en la pantalla.
class TaskFailure implements Exception {
  const TaskFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
