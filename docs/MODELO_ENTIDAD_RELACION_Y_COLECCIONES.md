# MODELO ENTIDAD-RELACIÓN (MER) Y COLECCIONES
## Proyecto Final: Equilibra-U (Gestión Académica & Bienestar Estudiantil)
**Curso:** Aplicaciones Móviles Multiplataforma  
**Entrega:** Semana 16  

---

### 1. Modelo Entidad-Relación (Relacional Conceptual)

```mermaid
erDiagram
    USUARIO_ESTUDIANTE ||--o{ TAREA_ENTREGA : "gestiona"
    USUARIO_ESTUDIANTE ||--o{ BLOQUE_HORARIO : "organiza"
    USUARIO_ESTUDIANTE ||--|| METRICAS_SALUD : "registra metas de"
    USUARIO_ESTUDIANTE ||--o{ ENTRADA_HABITO : "registra historial"
    USUARIO_ESTUDIANTE ||--o{ LOGRO_ESTUDIANTE : "desbloquea"
    USUARIO_ESTUDIANTE ||--o| CONEXION_CANVAS : "vincula LMS"
    USUARIO_ESTUDIANTE ||--|| PREFERENCIAS : "configura"
    CURSO ||--o{ TAREA_ENTREGA : "contiene"
    CURSO ||--o{ BLOQUE_HORARIO : "imparte en"

    USUARIO_ESTUDIANTE {
        string email PK "Correo del estudiante (identificador único de sesión)"
        string student_name "Nombre completo o de pantalla"
        string university "Institución / Universidad"
        string career "Carrera profesional"
        string current_semester "Semestre o ciclo actual"
        string role "Rol: invitado | institucional"
        string password_hash "Hash criptográfico SHA-256 (nunca texto plano)"
        int current_xp "Experiencia total acumulada"
        int study_streak_days "Racha de días de estudio consecutivo"
        datetime created_at "Fecha y hora de registro"
    }

    TAREA_ENTREGA {
        string id PK "Identificador único local (milisegundos) o provisto por Canvas"
        string user_email FK "Referencia al estudiante propietario"
        string course_name FK "Nombre o código de curso referenciado"
        string title "Título de la entrega o tarea"
        string description "Detalles o instrucciones de la tarea"
        datetime due_date "Fecha y hora límite de entrega (formato ISO)"
        int priority "Prioridad: 0 (baja), 1 (media), 2 (alta)"
        int status "Estado: 0 (pendiente), 1 (en progreso), 2 (completada)"
        boolean is_from_canvas "Bandera de origen sincronizado con Canvas LMS"
        string canvas_url "Enlace web directo a la entrega en Canvas (opcional)"
        int xp_reward "Recompensa en XP otorgada al completarla"
        boolean is_hidden "Bandera de oculta (no vuelve a aparecer al sincronizar Canvas)"
        boolean has_specific_time "Indica si tiene hora asignada o solo fecha"
        int reminder_offset "Anticipación de alerta (0: exacto, 1: 30m, 2: 1h, 3: 1d)"
    }

    CURSO {
        string id PK "ID provisto por Canvas o generado localmente"
        string name "Nombre formal de la materia o asignatura"
        string course_code "Código abreviado (ej: CS-201, MAT-301)"
        int color_value "Color asociado al curso (valor entero ARGB)"
    }

    BLOQUE_HORARIO {
        string id PK "Identificador único del bloque de horario"
        string user_email FK "Referencia al estudiante propietario"
        int day_index "Día de la semana (0: Lun, ..., 6: Dom)"
        string title "Materia o actividad académica"
        string location "Aula física, pabellón o enlace virtual"
        string start_time "Hora de inicio en formato 24h (HH:mm)"
        string end_time "Hora de fin en formato 24h (HH:mm)"
        int block_type "Tipo: 0 (clase), 1 (estudio), 2 (ejercicio), 3 (descanso)"
        int color_value "Código de color en formato entero ARGB"
    }

    METRICAS_SALUD {
        string user_email PK,FK "Referencia 1:1 con el estudiante"
        int water_current "Vasos de agua consumidos hoy"
        int water_target "Meta diaria de hidratación (vasos)"
        float sleep_hours "Horas dormidas registradas"
        float sleep_target "Meta diaria de descanso (horas)"
        int exercise_minutes "Minutos de actividad física hoy"
        int exercise_target "Meta diaria de ejercicio (minutos)"
        int health_streak_days "Días consecutivos cumpliendo objetivos de salud"
    }

    ENTRADA_HABITO {
        string id PK "Identificador de registro (ej: water_timestamp, exercise_timestamp)"
        string user_email FK "Referencia al estudiante"
        string type "Tipo de hábito: water | exercise"
        int amount "Cantidad registrada (1 vaso, X minutos)"
        int xp_awarded "Puntos XP otorgados por el registro (para revertir en deshacer)"
        datetime timestamp "Fecha y hora del registro"
    }

    LOGRO_ESTUDIANTE {
        string id PK "Identificador único del logro (ej: first_task, streak_3, canvas_sync)"
        string user_email FK "Referencia al estudiante"
        string title "Título del logro"
        string description "Criterio de desbloqueo"
        string icon "Nombre del recurso o ícono representativo"
        boolean is_unlocked "Estado de desbloqueo"
    }

    CONEXION_CANVAS {
        string user_email PK,FK "Referencia al estudiante vinculado"
        string base_url "URL o dominio de la instancia Canvas (ej: canvas.instructure.com)"
        boolean is_demo_mode "Indica si se encuentra en modo demostración con mocks"
        datetime last_sync "Fecha y hora de la última sincronización exitosa"
        string connected_user_name "Nombre del estudiante reportado por la API"
    }

    PREFERENCIAS {
        string user_email PK,FK "Referencia al estudiante"
        boolean onboarding_done "Indica si se completó la introducción inicial"
        boolean sound_enabled "Interruptor global de sonidos de la app"
        boolean canvas_reminders_enabled "Interruptor para recordatorios automáticos de Canvas (1d y 3h antes)"
        boolean name_edited_by_user "Bandera para no sobreescribir el nombre con Canvas"
    }
```

---

### 2. Persistencia y APIs

> **Aclaración de Arquitectura y Seguridad:**  
> La persistencia de datos en Equilibra-U es **completamente local basada en documentos JSON** serializados en almacenamiento clave-valor (`SharedPreferences`). **No se utiliza SQLite ni bases relacionales SQL tradicionales en el cliente.** Cada colección o entidad principal se almacena como una estructura serializada (objeto o lista) bajo una clave específica.  
> **Excepción de Seguridad Crítica:** El token de acceso de Canvas **NO se almacena en SharedPreferences**; se almacena de forma aislada y cifrada en el **almacenamiento seguro del sistema (`flutter_secure_storage` con Android KeyStore / EncryptedSharedPreferences)**. Además, el `AndroidManifest.xml` tiene configurado `android:allowBackup="false"` para evitar que el token sea extraído mediante copias de respaldo del sistema operativo.

#### 2.1 Claves de Almacenamiento y Mapeo de Colecciones

##### A. Almacenamiento Seguro Cifrado (`flutter_secure_storage` - Android KeyStore)
| Clave | Tipo | Entidad | Descripción de Seguridad |
|---|---|---|---|
| `eq_canvas_token` | String (Cifrado) | `Conexión Canvas` | Token de acceso OAuth/Bearer Canvas. Cifrado con AES/RSA respaldado por hardware en Android KeyStore. Nunca se guarda en texto plano ni en SharedPreferences. |

##### B. Almacenamiento Local en Documentos JSON (`SharedPreferences`)
| Clave en SharedPreferences | Tipo de Dato | Colección / Entidad Representada | Descripción |
|---|---|---|---|
| `eq_auth_user` | String (JSON) | `Usuario` (`AuthUser`) | Datos de sesión, perfil institucional, rol y hash SHA-256 de contraseña. |
| `eq_user_stats` | String (JSON) | `Estadísticas` y `Logros` (`UserStats`) | XP acumulado, racha de estudio y lista de logros (`UserAchievement`). |
| `eq_tasks` | String (JSON List) | `Tareas` (`List<TaskModel>`) | Lista completa de entregas/tareas con id de Canvas, horas y bandera `isHidden`. |
| `eq_schedule` | String (JSON List) | `Bloques de Horario` (`List<ScheduleBlock>`) | Cronograma semanal de clases, sesiones de estudio y descansos. |
| `eq_health_metrics` | String (JSON) | `Métricas de Salud` (`HealthMetrics`) | Metas y valores diarios acumulados de agua, sueño y ejercicio. |
| `eq_health_entries` | String (JSON List) | `Entradas de Hábitos` (`List<HealthEntry>`) | Historial de registros del día (id, tipo, cantidad, XP dado) para permitir deshacer. |
| `eq_canvas_url` | String | `Conexión Canvas` | URL normalizada del servidor institucional Canvas LMS. |
| `eq_canvas_is_demo` | Boolean | `Conexión Canvas` | Bandera de modo demo (activa datos simulados si es true). |
| `eq_canvas_last_sync` | String (ISO 8601) | `Conexión Canvas` | Marca de tiempo de la última sincronización ejecutada. |
| `eq_canvas_reminders_enabled` | Boolean | `Preferencias` | Activa/desactiva recordatorios a 1 día y 3 horas antes de vencer entregas Canvas. |
| `eq_name_edited_by_user` | Boolean | `Preferencias` | Evita que Canvas reemplace el nombre si el estudiante lo modificó manualmente. |
| `eq_onboarding_done` | Boolean | `Preferencias` | Flag para omitir el flujo de bienvenida en arranques posteriores. |
| `upad_sound_enabled` | Boolean | `Preferencias` | Interruptor del servicio de audio sintetizado (`AppSound`). |

> **Nota de Seguridad sobre Token Canvas:**  
> En la documentación del MER y esquemas exportados se expone únicamente la metadata de la conexión (`base_url`, `is_demo_mode`, `last_sync`); **el valor del token de Canvas nunca se expone en diagramas ni modelos de entidad ni en logs**.

---

#### 2.2 Endpoints de Canvas LMS Integrados

La aplicación consume la API REST v1 de Canvas mediante cliente HTTP con cabecera `Authorization: Bearer <token>`:

1. **Perfil de Usuario:**
   - **Endpoint:** `GET /api/v1/users/self`
   - **Propósito:** Valida el token y obtiene el nombre oficial del estudiante (`short_name` o `name`).
2. **Cursos Activos:**
   - **Endpoint:** `GET /api/v1/courses?enrollment_state=active&per_page=50`
   - **Propósito:** Lista las asignaturas matriculadas para asociar entregas y paletas de color.
3. **Entregas y Asignaciones:**
   - **Endpoint:** `GET /api/v1/courses/{course_id}/assignments?bucket=upcoming&order_by=due_at&per_page=50&include[]=submission`
   - **Propósito:** Trae entregas pendientes con fecha límite (`due_at`), descripción y enlace directo.

---

#### 2.3 Flujo de Sincronización de Canvas

```
[Usuario / App Lifecycle]
          │
          ▼
¿Conectado y pasaron > 15 min? (o manual / pull-to-refresh)
          │
          ├──► Sí: Inicia sincronización (indicador de rotación discreto en AppBar)
          │        │
          │        ├──► GET /api/v1/users/self (Valida token)
          │        │
          │        ├──► GET /api/v1/courses (Obtiene cursos activos)
          │        │
          │        ├──► GET /api/v1/courses/{id}/assignments (Trae entregas)
          │        │
          │        ├──► Merge con tareas locales:
          │        │     • Si la tarea local tiene isHidden=true ──► Se omite (no reaparece).
          │        │     • Si la tarea local ya está completada ──► Preserva estado completada.
          │        │     • Si es nueva ──► Se inserta y programa notificación zonedSchedule.
          │        │
          │        ├──► Actualiza `lastCanvasSync = DateTime.now()` en SharedPreferences.
          │        │
          │        └──► En caso de error:
          │             • Token expirado (401) ──► SnackBar breve: "Token expirado. Reconecta."
          │             • Sin red (SocketException) ──► SnackBar breve: "Sin conexión a internet."
          │             • No emite sonidos molestos ni interrumpe la UI.
          │
          └──► No: No realiza peticiones innecesarias.
```
