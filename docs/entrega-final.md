# Presentación escrita de TaskFlow

## 1. Proyecto

- Repositorio: https://github.com/DumarMatamoros/CursoFlutter
- APK: `app-release.apk`, adjunto a la versión
  [v1.0.0 en GitHub Releases](https://github.com/DumarMatamoros/CursoFlutter/releases/tag/v1.0.0).
  También se puede generar desde el código con `flutter build apk --release`.
- Problema que resuelve: un estudiante tiene varias actividades académicas a la
  vez y le cuesta saber cuáles le faltan. TaskFlow reúne sus tareas en una
  lista, distingue las pendientes de las completadas y permite buscarlas y
  filtrarlas.
- Usuario objetivo: estudiante que planifica sus entregas semanales desde el
  teléfono.
- Historial: el repositorio muestra al menos 16 commits del curso, uno o más
  por sesión.

## 2. Resultado de la aplicación

Las cuatro capturas se tomaron con el APK release instalado en un emulador
Android (Pixel, Android 17).

![Listado remoto de tareas](capturas/01-lista.png)

Al abrir la app se descargan las tareas de la API y se muestran en una lista,
con su estado (círculo vacío o marca verde), su prioridad y los filtros arriba.

![Detalle de una tarea](capturas/02-detalle.png)

Al tocar una tarea se abre su detalle, desde donde se puede marcar como
completada, editar el título o eliminarla.

![Formulario y validación](capturas/03-formulario.png)

Al pulsar **Guardar** con el título vacío, el formulario no envía nada y
explica en rojo qué falta.

![Error recuperable y Reintentar](capturas/04-error.png)

Sin conexión, la lista muestra un mensaje comprensible y el botón
**Reintentar**, que vuelve a cargar las tareas cuando regresa la red.

## 3. Cómo funciona

- Arquitectura: View → ViewModel → Repository → TaskApiService → API. Las
  pantallas solo muestran el estado del ViewModel (Provider) y la navegación
  usa go_router. El repositorio aísla a la app de la API, así que las pruebas
  lo sustituyen por uno falso.
- API y endpoint utilizado: JSONPlaceholder con Dio, base
  `https://jsonplaceholder.typicode.com`.

  | Método | Endpoint | Uso |
  |--------|----------|-----|
  | `GET` | `/todos?userId=2` | Cargar la lista |
  | `POST` | `/todos` | Crear una tarea |
  | `PATCH` | `/todos/:id` | Editar el título o cambiar el estado |
  | `DELETE` | `/todos/:id` | Eliminar una tarea |

- Flujo comprobado con el APK release: listar (`GET`, respuesta HTTP 200),
  abrir el detalle, marcar como completada (`PATCH`), validar el formulario,
  provocar el error de conexión y recuperarse con **Reintentar**.
- Pruebas: `dart format lib test` sin cambios; `flutter analyze` sin errores ni
  advertencias (17 avisos `info` por una API marcada como obsoleta en
  Flutter 3.50); `flutter test` pasa las 76 pruebas.
- Limitaciones conocidas:
  - JSONPlaceholder simula las escrituras. Responde a `POST`, `PATCH` y
    `DELETE` como si guardara, pero no conserva nada, y al recargar vuelven las
    20 tareas originales.
  - La API no tiene descripción ni prioridad, así que TaskFlow muestra valores
    de ejemplo.
  - El APK está firmado con la clave de depuración. Sirve para instalarlo y
    probarlo, pero no para publicarlo en Google Play.

Más detalles de instalación, arquitectura y pruebas en el
[README](../README.md).
