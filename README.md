# TaskFlow · Curso Flutter

## TaskFlow

**Problema:** un estudiante necesita organizar sus actividades académicas y
saber cuáles le faltan.

**Usuario objetivo:** estudiante que planifica sus entregas semanales.

TaskFlow es una app Flutter para Android. Lista las tareas que entrega una API
de práctica. Permite abrir el detalle de cada tarea, crear, editar, completar y
eliminar tareas, buscar y filtrar la lista, y recordar el nombre del usuario.

**Entrega final:** [presentación escrita](docs/entrega-final.md) con capturas,
arquitectura, API, pruebas y limitaciones.

## Requisitos

- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.50 o superior
  (canal stable; probado con 3.50.1), que incluye Dart.
- Android SDK, por ejemplo instalado con Android Studio.
- Un emulador Android o un teléfono con la depuración USB activada.
- Conexión a internet: las tareas se descargan de JSONPlaceholder.

Para comprobar que el entorno está listo:

```bash
flutter doctor
flutter devices
```

## Instalación

```bash
git clone https://github.com/DumarMatamoros/CursoFlutter.git
cd CursoFlutter
flutter pub get
flutter run
```

Si hay más de un dispositivo conectado, elige uno con `flutter run -d <id>`.
El id aparece en la salida de `flutter devices`. No hace falta configurar
claves ni archivos privados, porque la API es pública.

### APK de Android

El APK de la entrega está adjunto a la versión
[v1.0.0](https://github.com/DumarMatamoros/CursoFlutter/releases/tag/v1.0.0).
Para generarlo e instalarlo desde el código:

```bash
flutter build apk --release
flutter install --release
```

El archivo queda en `build/app/outputs/flutter-apk/app-release.apk`. Está
firmado con la clave de depuración: sirve para probar la app, no para
publicarla en Google Play.

## Arquitectura

Sigue el patrón MVVM, con Provider para el estado y go_router para la
navegación:

```text
View → ViewModel → Repository → TaskApiService → API
```

| Capa | Archivo | Responsabilidad |
|------|---------|-----------------|
| Entrada | `lib/main.dart` | Crea el repositorio remoto y registra `TasksViewModel` y `UserNameViewModel` con `MultiProvider`. |
| App y rutas | `lib/app/taskflow_app.dart` | `MaterialApp.router` y el `GoRouter` con las rutas. |
| View | `lib/features/tasks/presentation/*_screen.dart` | Pantallas de lista, detalle y formulario. Solo muestran estado y llaman al ViewModel. |
| ViewModel | `lib/features/tasks/presentation/tasks_view_model.dart` | Lista de tareas, carga, error, guardado y filtros. Avisa a la vista con `notifyListeners`. |
| Repository | `lib/features/tasks/data/task_repository.dart` | Contrato. `RemoteTaskRepository` lo implementa contra la API; `LocalTaskRepository` usa datos en memoria y sirve para las pruebas. |
| Servicio | `lib/features/tasks/data/task_api_service.dart` | Peticiones HTTP con Dio. |
| Modelo | `lib/features/tasks/domain/task.dart` | `Task`, con `fromJson` y `copyWith`. |
| Núcleo | `lib/core/` | Tema, errores (`TaskFailure`), preferencias del usuario y pantalla de configuración. |

### Rutas

| Ruta | Pantalla | Cómo se llega |
|------|----------|---------------|
| `/` | `TaskListScreen` | Al abrir la app. |
| `/task/:id` | `TaskDetailScreen` | Tocando una tarea de la lista. |
| `/new` | `TaskFormScreen` | Botón **Nueva tarea**. |
| `/settings` | `SettingsScreen` | Botón ⚙️ **Configuración**. |

**Por dónde empezar a leer:** `lib/main.dart`, después
`lib/features/tasks/presentation/task_list_screen.dart` y por último
`tasks_view_model.dart`.

## API y limitaciones

- **URL base:** `https://jsonplaceholder.typicode.com`. TaskFlow usa el usuario
  de prueba `2`, que tiene 20 tareas.

| Método | Endpoint | Uso |
|--------|----------|-----|
| `GET` | `/todos?userId=2` | Cargar la lista |
| `POST` | `/todos` | Crear una tarea |
| `PATCH` | `/todos/:id` | Editar el título o cambiar el estado |
| `DELETE` | `/todos/:id` | Eliminar una tarea |

- **Campos JSON:** `userId` (`int`), `id` (`int`), `title` (`String`) y
  `completed` (`bool`).

**Limitaciones conocidas:**

- **Los cambios son simulados.** JSONPlaceholder responde a `POST`, `PATCH` y
  `DELETE` como si guardara, pero no conserva nada. Al tocar **Actualizar** o
  reiniciar la app vuelven las 20 tareas originales.
- La API no tiene descripción ni prioridad. TaskFlow las rellena con valores de
  ejemplo, y las que escribe el usuario viven solo en memoria.
- La fecha límite del formulario no se guarda.
- En el detalle solo se pueden editar el título y el estado.
- No hay inicio de sesión. El nombre del usuario es una preferencia local.

Los detalles de cada parte están en [API de tareas](#api-de-tareas),
[Crear, editar y eliminar tareas](#crear-editar-y-eliminar-tareas) y
[Manejo de errores](#manejo-de-errores).

## Pruebas

```bash
dart format lib test
flutter analyze
flutter test
```

- `flutter analyze` no muestra errores ni advertencias. Sí muestra 17 avisos
  `info` porque `package:flutter/material.dart` está marcado como obsoleto en
  Flutter 3.50.
- `flutter test` ejecuta 76 pruebas sin internet, con repositorios falsos.
  Detalle en [Pruebas automatizadas](#pruebas-automatizadas).

### Evidencia de las comprobaciones (sesión 15)

```text
$ dart format lib test
Formatted 29 files (0 changed) in 0.07 seconds.

$ flutter analyze
17 issues found. (ran in 1.5s)      # 17 info, 0 warning, 0 error

$ flutter test
00:03 +76: All tests passed!
```

### Lista de verificación antes de entregar

- [x] `dart format`, `flutter analyze` y `flutter test` terminan bien.
- [x] La app inicia y consulta la API.
- [x] Lista y detalle muestran la tarea correcta.
- [x] Crear, editar y eliminar muestran éxito o error.
- [x] **Reintentar** recupera una carga fallida.
- [x] Filtros y preferencias funcionan.
- [ ] Otra persona instaló y ejecutó la app siguiendo solo este README.

## Capturas

Capturas en `docs/capturas/sesion-15/`:

| Lista | Detalle | Formulario | Error |
|-------|---------|------------|-------|
| ![Lista de tareas](docs/capturas/sesion-15/lista.png) | ![Detalle de una tarea](docs/capturas/sesion-15/detalle.png) | ![Formulario de nueva tarea](docs/capturas/sesion-15/formulario.png) | ![Error de conexión con Reintentar](docs/capturas/sesion-15/error.png) |

Hay más capturas en las secciones de cada funcionalidad.

---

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
| `userId`      | `int`    | Propietario: `2` en la API, `1` en los datos locales |

### Datos locales de prueba

La app usa la API. Estas cinco tareas son de `LocalTaskRepository`
(`lib/features/tasks/data/local_task_repository.dart`), y solo las usan
algunas pruebas automatizadas que no deben depender de internet:

| id | Tarea                            | Prioridad | Estado     |
|----|----------------------------------|-----------|------------|
| 1  | Crear la pantalla de bienvenida  | Baja      | Completada |
| 2  | Configurar el entorno Flutter    | Alta      | Completada |
| 3  | Agregar estado de tareas         | Media     | Completada |
| 4  | Mostrar listado local de tareas  | Media     | Completada |
| 5  | Navegar al detalle de la tarea   | Alta      | Pendiente  |

### Pantallas

- **Lista (`/`):** saludo, buscador y filtro, tarjetas de tareas y el botón
  **Nueva tarea**.
- **Detalle (`/task/:id`):** información completa y acciones para cambiar el
  estado, editar el título y eliminar.
- **Formulario (`/new`):** campos de título, descripción, prioridad y una
  fecha límite opcional.
- **Configuración (`/settings`):** nombre mostrado del usuario.

### Requisitos no funcionales

- La navegación debe tener textos comprensibles.
- Un id inexistente debe mostrar un mensaje en vez de cerrar la app. El detalle
  muestra "No se encontró esta tarea.".

### Del contrato inicial a la API real

Al planificar se definió un contrato genérico (`/tasks`). La API elegida,
JSONPlaceholder, usa `/todos`:

| Contrato inicial    | API real            | Estado |
|---------------------|---------------------|--------|
| `GET /tasks`        | `GET /todos?userId=2` | Implementado |
| `GET /tasks/:id`    | —                   | No hace falta: el detalle usa la tarea ya cargada en memoria |
| `POST /tasks`       | `POST /todos`       | Implementado (simulado por la API) |
| `PATCH /tasks/:id`  | `PATCH /todos/:id`  | Implementado (simulado por la API) |
| `DELETE /tasks/:id` | `DELETE /todos/:id` | Implementado (simulado por la API) |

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
  caracteres, formulario válido, fecha opcional, volver sin guardar y que el
  mensaje de error pueda ocupar varias líneas.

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

## Pruebas automatizadas

Desde la sesión 12 el flujo esencial de tareas tiene pruebas repetibles que
**no consultan internet**: en vez del `RemoteTaskRepository` usan
`test/fake_task_repository.dart`, un repositorio en memoria que cumple el
mismo contrato `TaskRepository`. `FailingTaskRepository` falla las primeras
cargas para simular un error y después responde normalmente.

| Riesgo que cubre            | Archivo                           | Qué comprueba |
|-----------------------------|-----------------------------------|---------------|
| JSON de la API              | `test/task_model_test.dart`       | `completed` se convierte a `isCompleted`, los campos ausentes reciben valores por defecto, se conservan los campos propios, `isCompleted` manda sobre `completed`, un tipo incorrecto falla y `copyWith` solo cambia lo indicado. |
| Estado del ViewModel        | `test/tasks_view_model_test.dart` | Lista vacía sin error, mensaje genérico o el de `TaskFailure` cuando la carga falla, `isLoading` pasa a `true` y vuelve a `false` avisando a la vista, reintentar limpia el error, y crear, cambiar estado, editar y eliminar actualizan la lista. |
| Validación del formulario   | `test/task_widgets_test.dart`     | Título vacío o solo con espacios, título muy corto, límite de 60 caracteres y que un título válido se guarde y aparezca en la lista. |
| Carga o error de la lista   | `test/task_widgets_test.dart`     | Estado vacío, tareas cargadas con prioridad e ícono de estado, y error → **Reintentar** → recuperación. |

Las pruebas de sesiones anteriores (`widget_test.dart`, `task_form_test.dart`,
`task_list_states_test.dart`, `task_crud_test.dart` y `task_errors_test.dart`)
siguen pasando.

```bash
flutter test
```

### Evidencia

Salida de `flutter test` con las pruebas de la sesión 12
(`-r expanded`, rutas acortadas):

```text
00:00 +0: test/task_model_test.dart: Task.fromJson convierte completed y completa campos ausentes
00:00 +1: test/task_model_test.dart: Task.fromJson conserva los campos propios de TaskFlow cuando vienen
00:00 +2: test/task_model_test.dart: Task.fromJson isCompleted tiene prioridad sobre completed
00:00 +3: test/task_model_test.dart: Task.fromJson sin estado la tarea queda pendiente
00:00 +4: test/task_model_test.dart: Task.fromJson un tipo incorrecto en un campo obligatorio falla
00:00 +5: test/task_model_test.dart: copyWith cambia solo lo indicado
00:00 +6: test/tasks_view_model_test.dart: Carga lista vacía después de cargar cero tareas
00:00 +7: test/tasks_view_model_test.dart: Carga un fallo al cargar deja un mensaje de error
00:00 +8: test/tasks_view_model_test.dart: Carga un TaskFailure llega a la pantalla con su mensaje
00:00 +9: test/tasks_view_model_test.dart: Carga isLoading se enciende y se apaga, y avisa a la vista
00:00 +10: test/tasks_view_model_test.dart: Carga reintentar después de un error limpia el mensaje
00:00 +11: test/tasks_view_model_test.dart: Escrituras crear agrega la tarea al final
00:00 +12: test/tasks_view_model_test.dart: Escrituras cambiar el estado invierte isCompleted
00:00 +13: test/tasks_view_model_test.dart: Escrituras editar reemplaza la tarea con el mismo id
00:00 +14: test/tasks_view_model_test.dart: Escrituras eliminar quita la tarea
00:00 +15: test/tasks_view_model_test.dart: Escrituras una tarea inexistente no se modifica
00:00 +16: test/task_widgets_test.dart: Validación del formulario formulario pide un título
00:01 +17: test/task_widgets_test.dart: Validación del formulario solo espacios cuenta como título vacío
00:01 +18: test/task_widgets_test.dart: Validación del formulario rechaza un título muy corto
00:01 +19: test/task_widgets_test.dart: Validación del formulario no deja escribir más de 60 caracteres
00:01 +20: test/task_widgets_test.dart: Validación del formulario un título válido se guarda y aparece en la lista
00:01 +21: test/task_widgets_test.dart: Estados de la lista lista muestra estado vacío
00:01 +22: test/task_widgets_test.dart: Estados de la lista lista muestra las tareas cargadas con su estado
00:01 +23: test/task_widgets_test.dart: Estados de la lista error de carga → Reintentar → la lista se recupera
00:01 +24: All tests passed!
```

Suite completa: `flutter test` → `+55: All tests passed!`

## Preferencias del usuario

Desde la sesión 13, TaskFlow recuerda el **nombre mostrado** después de
cerrar y volver a abrir la app. Se abre desde el botón ⚙️ (**Configuración**)
de la lista.

- **Qué se guarda:** solo el nombre, como texto, con la clave `user_name` del
  paquete `shared_preferences` (`SharedPreferencesAsync`). Si no hay nada
  guardado, se usa **Estudiante**.
- **Preferencia local, no sesión autenticada:** el nombre vive solo en este
  dispositivo, no se envía a la API y no identifica a nadie. La API de
  práctica no pide inicio de sesión, así que no hay token. Si una API real lo
  pidiera, el token iría en almacenamiento seguro, nunca en preferencias
  simples (tampoco contraseñas).
- **Dónde se ve:** en **Configuración** el campo **Tu nombre** se llena con lo
  guardado y abajo aparece "Nombre recordado: …". La lista saluda con
  "Hola, …" debajo de **Mis tareas**.
- **Cómo se comparte:** `UserPreferences` (`lib/core/user_preferences.dart`)
  lee y escribe; `UserNameViewModel` (`lib/core/user_name_view_model.dart`)
  guarda el nombre en memoria y avisa a la lista y a la configuración, así el
  saludo cambia apenas se guarda. Si la lectura falla, la app sigue con el
  nombre inicial.
- **Validación:** un nombre vacío o solo con espacios no se guarda y el campo
  muestra "Escribe un nombre para guardarlo."; los espacios sobrantes se
  quitan.
- **Pruebas:** `test/user_preferences_test.dart` usa un almacenamiento en
  memoria (`InMemorySharedPreferencesAsync`) y comprueba el nombre inicial,
  guardar y recuperar al "reabrir", el nombre vacío, y que guardar en
  configuración actualice el saludo de la lista.

### Cómo comprobar la persistencia

1. `flutter run` y tocar ⚙️: el campo muestra **Estudiante**.
2. Escribir un nombre y tocar **Guardar** (aparece "Nombre guardado").
3. Cerrar la app por completo (Hot Reload no sirve) y abrirla otra vez: la
   lista dice "Hola, …" y el campo conserva el nombre.

### Evidencia

Capturas en `docs/capturas/sesion-13/`:

| Antes de reiniciar (nombre guardado) | Después de reiniciar (nombre recuperado) |
|--------------------------------------|------------------------------------------|
| ![Configuración con el nombre recién guardado](docs/capturas/sesion-13/antes-reinicio.png) | ![Lista que saluda con el nombre tras reabrir la app](docs/capturas/sesion-13/despues-reinicio.png) |

## Buscar y filtrar tareas

La lista tiene arriba un buscador y un filtro de estado. Filtrar **no borra ni
vuelve a pedir** tareas: `TasksViewModel` conserva la lista original y calcula
`visibleTasks` a partir de ella.

- **Buscar por título:** compara el texto sin distinguir mayúsculas y sin los
  espacios sobrantes ("  FLUTTER " encuentra "Estudiar Flutter").
- **Solo pendientes:** oculta las tareas completadas; se combina con la
  búsqueda.
- **Sin resultados:** si nada coincide aparece "No hay resultados para estos
  filtros." con una pista para limpiarlos. Es distinto del estado "Todavía no
  hay tareas para mostrar.", que significa que la API no devolvió tareas.
- **Limpiar filtros:** vacía el campo de búsqueda, apaga "Solo pendientes" y
  recupera la lista completa. Queda deshabilitado si no hay filtros activos.
- **Dónde está:** `TaskSearchControls`
  (`lib/features/tasks/presentation/task_search_controls.dart`) guarda el texto
  en un `TextEditingController` (se libera en `dispose`), y
  `TasksViewModel` expone `query`, `onlyPending`, `visibleTasks`, `hasFilters`,
  `setQuery`, `setOnlyPending` y `clearFilters`.

### Accesibilidad

- Los botones con solo ícono tienen `tooltip` ("Actualizar tareas",
  "Configuración"), que también leen los lectores de pantalla.
- El estado de cada tarea no depende solo del color verde: el ícono tiene
  etiqueta semántica "Pendiente" o "Completada", y el lector la anuncia junto
  al título.
- **Revisado con texto grande en Android** (sesión 15): en el emulador Pixel
  con el tamaño de fuente al máximo (`font_scale` 2.0) se comprobaron la
  lista, el detalle, el formulario, el diálogo de editar, la configuración,
  la búsqueda sin resultados y el error de conexión. Los textos largos pasan a
  varias líneas, la lista se desplaza dentro de un `Expanded` y no hubo
  avisos de desbordamiento.
- **Corregido en esa revisión:** el mensaje de error del título se cortaba con
  «…» («El título es obligatorio: desc…»), porque Flutter muestra los errores
  de los campos en una sola línea. El tema (`lib/core/app_theme.dart`) ahora
  permite hasta 3 líneas (`errorMaxLines`) en todos los campos.

### Pruebas

`test/task_search_test.dart` cubre la búsqueda sin distinguir mayúsculas, el
filtro "Solo pendientes", ambos juntos, cero resultados (sin tocar la lista
original), el botón "Limpiar filtros" (también que vacíe el campo) y las
etiquetas accesibles.

### Evidencia

Capturas en `docs/capturas/sesion-14/`:

| Filtros activos | Después de limpiar |
|-----------------|--------------------|
| ![Lista filtrada por texto y Solo pendientes](docs/capturas/sesion-14/filtros-activos.png) | ![Lista completa después de Limpiar filtros](docs/capturas/sesion-14/filtros-limpios.png) |
