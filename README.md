# taskflow

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
# CursoFlutter

## Alcance de TaskFlow

**Problema:** necesito organizar mis actividades académicas y saber cuáles faltan.

**Usuario objetivo:** estudiante que planifica sus entregas semanales.

### Historias de usuario y criterios de aceptación

1. Como estudiante, quiero listar mis tareas para ver qué debo hacer.
   - Criterio: la lista muestra el título, la prioridad y el estado de cada tarea.
2. Como estudiante, quiero abrir una tarea para leer su descripción.
   - Criterio: al tocar una tarjeta aparece el detalle de la tarea elegida.
3. Como estudiante, quiero crear una tarea para registrar un pendiente.
   - Criterio: el formulario guarda una tarea válida y la lista la muestra.
4. Como estudiante, quiero editar una tarea para corregir sus datos.
   - Criterio: los cambios guardados aparecen en la lista y en el detalle.
5. Como estudiante, quiero eliminar una tarea terminada para limpiar la lista.
   - Criterio: después de confirmar, la tarea desaparece de la lista.

Las cinco historias están implementadas: la 1 y la 2 desde las sesiones 7 y 8,
y la 3, 4 y 5 desde la sesión 10 (ver [Crear, editar y eliminar tareas](#crear-editar-y-eliminar-tareas)).
La historia 4 permite editar el título y el estado; la descripción y la
prioridad todavía no se pueden editar.

### Modelo de datos

`Task` (definido en `lib/features/tasks/domain/task.dart`):

| Campo         | Tipo     | Descripción                                   |
|---------------|----------|-----------------------------------------------|
| `id`          | `int`    | Identificador único de la tarea               |
| `title`       | `String` | Texto corto que se muestra en la lista        |
| `description` | `String` | Información completa para el detalle          |
| `priority`    | `String` | Alta, Media o Baja                            |
| `isCompleted` | `bool`   | `true` = completada, `false` = pendiente      |
| `userId`      | `int`    | Propietario (usuario de prueba `1`)           |

### Datos de prueba actuales

| id | Tarea                            | Prioridad | Estado     |
|----|----------------------------------|-----------|------------|
| 1  | Crear la pantalla de bienvenida  | Baja      | Completada |
| 2  | Configurar el entorno Flutter    | Alta      | Completada |
| 3  | Agregar estado de tareas         | Media     | Completada |
| 4  | Mostrar listado local de tareas  | Media     | Completada |
| 5  | Navegar al detalle de la tarea   | Alta      | Pendiente  |

### Pantallas previstas

- **Lista:** tarjetas de tareas y acción para crear.
- **Detalle:** información completa y acciones para cambiar el estado, editar
  el título y eliminar.
- **Formulario:** campos de título, descripción y prioridad.

### Requisitos no funcionales

- La navegación debe tener textos comprensibles.
- Un id inexistente debe mostrar un mensaje en vez de cerrar la app.

### Contrato de API que necesitaremos

| Método   | Ruta         | Operación          |
|----------|--------------|--------------------|
| `GET`    | `/tasks`     | Listar tareas      |
| `GET`    | `/tasks/:id` | Consultar detalle  |
| `POST`   | `/tasks`     | Crear tarea        |
| `PATCH`  | `/tasks/:id` | Actualizar tarea   |
| `DELETE` | `/tasks/:id` | Eliminar tarea     |

La API concreta se elegirá después. Estas rutas son requisitos, no
direcciones de un servidor ya conectado.

## API de tareas

Desde la sesión 7, TaskFlow lee sus tareas de la API pública de práctica
[JSONPlaceholder](https://jsonplaceholder.typicode.com/) usando Dio.

- **URL exacta:** `GET https://jsonplaceholder.typicode.com/todos?userId=2`
- **Parámetro `userId`:** filtra las tareas por usuario. TaskFlow usa el
  usuario `2` (constante `TaskApiService.userId`), que devuelve 20 tareas
  (ids 21 a 40).
- **Campos recibidos:** `userId` (`int`), `id` (`int`), `title` (`String`) y
  `completed` (`bool`, se convierte en `isCompleted`).
- **Valores que completa TaskFlow:** la API no envía `description` ni
  `priority`, así que `Task.fromJson` usa los valores de ejemplo
  `"Tarea de ejemplo obtenida de la API (API)"` y `"Media (API)"`.
- **Marcar como completada envía un `PATCH`** desde la sesión 10 (antes era
  solo local). Como JSONPlaceholder no guarda cambios, el estado vuelve al
  original al recargar.

Flujo: `main` → `TasksViewModel` → `RemoteTaskRepository` → `TaskApiService`
→ Dio `GET` → `Task.fromJson` → `notifyListeners` → lista y detalle.

## Estados de la lista de tareas

Desde la sesión 8, `TaskListScreen` muestra un estado explícito para cada
resultado de `TasksViewModel.loadTasks()`:

| Estado    | Qué ve el usuario                                                                 | Cómo se provocó para la evidencia                                                                 |
|-----------|-----------------------------------------------------------------------------------|---------------------------------------------------------------------------------------------------|
| Cargando  | `CircularProgressIndicator` centrado; el botón de actualizar queda deshabilitado | Red del emulador limitada (Extended controls → Cellular → Network type: GPRS) al abrir la app     |
| Datos     | Tarjetas con título y prioridad; se puede actualizar deslizando hacia abajo      | Ejecución normal con `userId = 2` (20 tareas)                                                     |
| Vacío     | "Todavía no hay tareas para mostrar." y botón **Actualizar**                      | `TaskApiService.userId` cambiado temporalmente a `9999` (la API responde `200` con `[]`), restaurado a `2` después |
| Error     | Mensaje de conexión y botón **Reintentar**                                        | Modo avión en el emulador y luego tocar el botón de actualizar de la barra                       |

- **Vacío y error son distintos:** una respuesta válida sin tareas no lanza
  excepción, así que muestra **Actualizar**; solo un fallo de red, servidor o
  formato muestra **Reintentar**.
- **Recuperación sin reiniciar:** con el error visible se desactiva el modo
  avión y se toca **Reintentar**; la lista vuelve a aparecer.
- **Sin peticiones repetidas:** `loadTasks()` no hace nada si ya hay una carga
  en curso.
- **Pruebas:** `test/task_list_states_test.dart` usa un repositorio falso para
  comprobar los estados vacío, error → reintento → lista, y carga.

## Formulario de nueva tarea

Desde la sesión 9, el botón **Nueva tarea** de la lista abre `/new`
(`TaskFormScreen`). Desde la sesión 10, **Guardar** envía un `POST` y la lista
muestra "Tarea creada" (ver la sección siguiente). Desde la sesión 11 el `POST`
se hace desde el propio formulario: solo vuelve a la lista cuando la API
respondió bien, y si falla se queda abierto con los datos escritos.

| Campo           | Regla                                   | Mensaje si no se cumple                                            |
|-----------------|-----------------------------------------|--------------------------------------------------------------------|
| Título          | Obligatorio, de 3 a 60 caracteres       | "El título es obligatorio: describe la tarea en pocas palabras." / "El título es muy corto: usa al menos 3 caracteres." / "El título es muy largo: usa máximo 60 caracteres." |
| Descripción     | Opcional, máximo 200 caracteres         | "La descripción no puede superar 200 caracteres."                  |
| Prioridad       | Alta, Media o Baja (por defecto Media)  | "Elige una prioridad para la tarea."                               |
| Fecha límite    | **Opcional**, desde hoy hasta 2 años    | Ninguno: se puede guardar sin fecha y quitarla con la ✕            |

- Los errores se muestran al tocar **Guardar** y, después, mientras se escribe
  (`AutovalidateMode.onUserInteraction`).
- El título y la descripción se guardan sin espacios al inicio ni al final.
- La fecha se elige con `showDatePicker` y se muestra como `dd/mm/aaaa` en el
  formulario. **No se guarda en la tarea:** `Task` no tiene ese campo y la API
  no lo acepta.
- Volver con la flecha atrás descarta el formulario sin mostrar mensaje.
- **Pruebas:** `test/task_form_test.dart` comprueba título vacío, título de 2
  caracteres, formulario válido, fecha opcional y volver sin guardar.

## Crear, editar y eliminar tareas

Desde la sesión 10, TaskFlow completa el CRUD con JSONPlaceholder:

| Operación         | Dónde se inicia                              | Petición                 | Cuerpo JSON enviado                          | Mensaje de éxito      | Mensaje de error                 |
|-------------------|----------------------------------------------|--------------------------|----------------------------------------------|-----------------------|----------------------------------|
| Crear             | **Nueva tarea** → formulario → **Guardar**   | `POST /todos`            | `{"title", "completed": false, "userId": 2}` | "Tarea creada"        | "No se pudo crear la tarea"      |
| Editar título     | Detalle → **Editar título** → **Guardar**    | `PATCH /todos/:id`       | `{"title", "completed"}`                     | "Tarea actualizada"   | "No se pudo actualizar"          |
| Cambiar estado    | Detalle → **Marcar como completada/pendiente** | `PATCH /todos/:id`     | `{"title", "completed"}`                     | (el estado cambia)    | "No se pudo cambiar el estado"   |
| Eliminar          | Detalle → **Eliminar tarea** → confirmar     | `DELETE /todos/:id`      | —                                            | vuelve a la lista     | "No se pudo eliminar la tarea"   |

> **JSONPlaceholder simula las escrituras.** Responde a `POST`, `PATCH` y
> `DELETE` como si guardara los cambios, pero no los conserva: al tocar
> **Actualizar** o reiniciar la app vuelven las 20 tareas originales. Los
> cambios solo viven en la memoria de `RemoteTaskRepository` y del ViewModel
> hasta la siguiente recarga.

- **Éxito solo después de la respuesta:** cada SnackBar de éxito se muestra
  después del `await`. Si Dio lanza una excepción, la lista no cambia y se ve
  el mensaje de error.
- **Solo se envían los campos que la API conoce:** `title`, `completed` y
  `userId`. La descripción y la prioridad se guardan solo en la app.
- **Ids únicos:** JSONPlaceholder responde `id: 201` a todo `POST`.
  `RemoteTaskRepository.createTask` usa el siguiente id libre (202, 203…) si
  el 201 ya existe, para que dos tareas nuevas no se confundan al abrirlas o
  borrarlas.
- **Confirmación antes de borrar:** el diálogo "¿Eliminar …?" tiene
  **Cancelar** y **Eliminar**; solo con **Eliminar** se envía el `DELETE`.
- **Título editado:** se ignora si tiene menos de 3 caracteres o si se cancela
  el diálogo.
- **Pruebas:** `test/task_crud_test.dart` comprueba crear, editar y eliminar,
  que un fallo nunca muestre éxito y que dos `POST` con id 201 terminen con
  ids distintos.

### Evidencia

Capturas en `docs/capturas/sesion-10/`:

| Operación | Antes | Después |
|-----------|-------|---------|
| Crear     | ![Lista antes de crear](docs/capturas/sesion-10/crear-antes.png) | ![Lista con la tarea creada](docs/capturas/sesion-10/crear-despues.png) |
| Editar    | ![Detalle antes de editar](docs/capturas/sesion-10/editar-antes.png) | ![Detalle con el título nuevo](docs/capturas/sesion-10/editar-despues.png) |
| Eliminar  | ![Diálogo de confirmación](docs/capturas/sesion-10/eliminar-antes.png) | ![Lista sin la tarea](docs/capturas/sesion-10/eliminar-despues.png) |

## Manejo de errores

Desde la sesión 11, ningún error técnico llega a la pantalla. Cada petición
pasa por `RemoteTaskRepository._guard`, que traduce la excepción de Dio a un
`TaskFailure` (`lib/core/task_failure.dart`) con un mensaje comprensible; el
detalle técnico solo se escribe en la consola con `debugPrint`.

| Situación                       | Cómo se detecta                                   | Mensaje                                                      |
|---------------------------------|---------------------------------------------------|--------------------------------------------------------------|
| Sin internet                    | `DioException` **sin** respuesta HTTP             | "Revisa tu conexión a internet."                             |
| Espera agotada                  | `connectionTimeout`, `sendTimeout`, `receiveTimeout` (10 s) | "El servidor tardó demasiado."                     |
| Ruta inexistente                | Respuesta HTTP `404`                              | "El servidor respondió con error 404: no encontró el recurso." |
| Fallo del servidor              | Respuesta HTTP `5xx`                              | "El servidor respondió con error 5xx: inténtalo más tarde."  |
| Otra respuesta HTTP             | Respuesta HTTP `4xx`                              | "El servidor respondió con error 4xx."                       |
| JSON inesperado                 | `FormatException`                                 | "La API devolvió datos inesperados."                         |
| Cualquier otro error            | `catch` genérico del ViewModel                    | "Ocurrió un problema inesperado."                            |

- **Red vs. respuesta HTTP:** si Dio recibió un código de estado, el problema
  está en la petición o en el servidor; si no hubo respuesta, la petición no
  llegó (sin conexión). Por eso los mensajes son distintos.
- **Aplica a todo el CRUD:** cargar, crear, editar, cambiar el estado y
  eliminar usan la misma traducción. En las escrituras el SnackBar dice qué
  falló y por qué, por ejemplo "No se pudo eliminar la tarea. Revisa tu
  conexión a internet.".
- **Recuperarse al cargar:** el error se muestra con el botón **Reintentar**
  (estado de la sesión 8); al volver la conexión, la lista aparece sin
  reiniciar la app.
- **Sin envíos repetidos:** `TasksViewModel.isSaving` es `true` mientras
  espera un `POST`, `PATCH` o `DELETE`. Mientras tanto **Guardar** muestra
  "Guardando…" con un indicador y queda deshabilitado, el detalle muestra una
  barra de progreso y deshabilita sus botones, y **Nueva tarea** también se
  deshabilita. Si igual llega una segunda acción, el ViewModel la ignora.
  `isSaving` vuelve a `false` en el `finally`, así que ningún botón queda
  bloqueado después de un error.
- **Sin pérdida de datos:** si el `POST` falla, el formulario sigue abierto con
  lo escrito; se corrige la conexión y se vuelve a tocar **Guardar**. Mientras
  se guarda no se puede salir con la flecha atrás.
- **Sin carga permanente:** `isLoading` también se apaga en el `finally`, falle
  o no la petición.
- **Pruebas:** `test/task_errors_test.dart` comprueba cada traducción de
  error, el mensaje genérico, que un segundo guardado no repita la petición,
  que **Guardar** se deshabilite mientras espera, error → **Reintentar** →
  recuperación, y que un `POST` fallido conserve los datos y se pueda
  reintentar.

### Cómo se provocaron los errores para la evidencia

1. **Sin conexión:** modo avión en el emulador y tocar el botón de actualizar
   de la barra.
2. **Respuesta del servidor:** cambiar temporalmente `'/todos'` por
   `'/ruta-inexistente'` en `TaskApiService.getTasks` (responde `404`) y
   restaurarlo después.
3. **Recuperación:** desactivar el modo avión y tocar **Reintentar**.

### Evidencia

Capturas en `docs/capturas/sesion-11/`:

| Error de conexión | Error del servidor (404) | Recuperación |
|-------------------|--------------------------|--------------|
| ![Mensaje sin internet con Reintentar](docs/capturas/sesion-11/error-conexion.png) | ![Mensaje de error 404](docs/capturas/sesion-11/error-servidor.png) | ![Lista recuperada tras Reintentar](docs/capturas/sesion-11/recuperacion.png) |
