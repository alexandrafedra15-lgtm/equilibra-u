# MODELO ENTIDAD-RELACIÓN (MER) Y COLECCIONES

## Proyecto Final: Equilibra-U (Gestión Académica y Bienestar Estudiantil)

### 1. Modelo entidad-relación conceptual

La aplicación está pensada para una cuenta estudiantil local por dispositivo. El siguiente diagrama representa las entidades de la app y sus relaciones conceptuales; no representa tablas ni claves foráneas implementadas en una base relacional. La persistencia real usa documentos JSON en `SharedPreferences` y un token aislado en `flutter_secure_storage`.

```mermaid
erDiagram
    CUENTA_LOCAL ||--|| ESTADISTICAS : "mantiene"
    CUENTA_LOCAL ||--o{ TAREA : "gestiona"
    CUENTA_LOCAL ||--o{ BLOQUE_HORARIO : "organiza"
    CUENTA_LOCAL ||--|| METRICAS_SALUD : "registra"
    CUENTA_LOCAL ||--o{ ENTRADA_HABITO : "registra"
    CUENTA_LOCAL ||--o| CONEXION_CANVAS : "puede vincular"
    CONEXION_CANVAS ||--o{ TAREA : "importa"

    CUENTA_LOCAL {
        string username PK "Identificador local (PK conceptual)"
        string studentName "Nombre de pantalla"
        string university "Institución, opcional"
        int role "invitado, local o institucional"
        string passwordHash "SHA-256:salt; no es contraseña en claro"
        boolean isCanvasConnected "Estado de conexión Canvas"
        datetime createdAt "Fecha de creación"
    }

    ESTADISTICAS {
        string studentName "Nombre de pantalla"
        string university "Institución"
        string career "Carrera"
        string currentSemester "Ciclo o semestre"
        int currentXp "XP acumulado"
        int currentLevel "Nivel serializado, derivado del XP"
        int studyStreakDays "Racha de estudio"
        string[] unlockedAchievementIds "IDs de logros desbloqueados"
    }

    TAREA {
        string id PK "ID local o recibido de Canvas"
        string title "Título"
        string description "Descripción"
        string courseName "Nombre de curso como texto, no FK"
        datetime dueDate "Fecha límite"
        int priority "Índice de TaskPriority"
        int status "Índice de TaskStatus"
        boolean isFromCanvas "Origen Canvas"
        string canvasUrl "Enlace opcional"
        int xpReward "Recompensa XP"
        boolean isHidden "Oculta"
        boolean hasSpecificTime "Tiene hora específica"
        int reminderOffset "Índice de TaskReminderOffset"
    }

    BLOQUE_HORARIO {
        string id PK "ID del bloque"
        int dayIndex "Día de semana, lunes 0 a domingo 6"
        string title "Materia o actividad"
        string location "Ubicación o enlace, opcional"
        string startTime "Hora HH:mm"
        string endTime "Hora HH:mm"
        int type "Índice de ScheduleType"
        int color "Valor ARGB"
    }

    METRICAS_SALUD {
        int waterGlassesCurrent "Vasos actuales"
        int waterGlassesTarget "Meta de vasos"
        double sleepHoursLastNight "Horas registradas"
        double sleepHoursTarget "Meta de sueño"
        int exerciseMinutesCurrent "Minutos actuales"
        int exerciseMinutesTarget "Meta de ejercicio"
        int healthStreakDays "Racha de salud"
    }

    ENTRADA_HABITO {
        string id PK "ID de registro"
        string type "water o exercise"
        int amount "Cantidad registrada"
        int xpAwarded "XP asociado"
        datetime timestamp "Fecha y hora ISO 8601"
    }

    CONEXION_CANVAS {
        string baseUrl "Servidor Canvas"
        boolean isDemo "Modo de demostración"
        datetime lastSync "Última sincronización"
    }

    PREFERENCIAS {
        boolean onboardingDone "eq_onboarding_done"
        boolean usageTourDone "eq_tour_done"
        boolean soundEnabled "upad_sound_enabled"
        boolean canvasRemindersEnabled "eq_canvas_reminders_enabled"
        boolean nameEditedByUser "eq_name_edited_by_user"
    }
```

`CUENTA_LOCAL` y las colecciones no contienen `user_email` ni referencias FK: el estado pertenece a la instalación local. `username` es un identificador conceptual, no una PK SQL. `PREFERENCIAS` agrupa claves de ámbito de cuenta y de dispositivo; no hay un ID de dispositivo persistido. `courseName` es texto en `TaskModel`; `CanvasCourse` y `CanvasAssignment` son modelos de respuesta en memoria, no colecciones persistidas. Los logros tienen definiciones estáticas en `UserStats.initialAchievements`; se persisten sus IDs desbloqueados dentro de `eq_user_stats`, no como registros independientes.

### 2. Persistencia y APIs

La persistencia de la app es local y basada en documentos JSON serializados como valores clave-valor en `SharedPreferences`. No se utiliza SQLite, una base relacional ni un backend propio.

#### 2.1 Colecciones persistidas en SharedPreferences

| Clave | Formato y contenido real |
|---|---|
| `eq_auth_user` | JSON de `AuthUser`: `username`, `studentName`, `university`, `role`, `passwordHash`, `isCanvasConnected`, `createdAt`. |
| `eq_user_stats` | JSON de `UserStats`: perfil, XP, nivel, racha y lista `unlockedAchievementIds`. |
| `eq_tasks` | Lista JSON de `TaskModel`, incluyendo `isFromCanvas`, `isHidden`, `status` y recordatorio. |
| `eq_schedule` | Lista JSON de `ScheduleBlock`. |
| `eq_health_metrics` | JSON de métricas de agua, sueño, ejercicio y racha de salud. |
| `eq_health_entries` | Lista JSON de entradas de hábito para historial y deshacer. |
| `eq_canvas_url` | URL base de Canvas. |
| `eq_canvas_is_demo` | Booleano del modo demo. |
| `eq_canvas_last_sync` | Fecha ISO 8601 de la última sincronización. |
| `eq_canvas_reminders_enabled` | Preferencia para recordatorios de tareas Canvas. |
| `eq_name_edited_by_user` | Evita sobrescribir con Canvas un nombre editado. |
| `eq_tour_done` | Estado de la guía de uso por cuenta. |
| `eq_onboarding_done` | Preferencia de bienvenida del dispositivo. |
| `upad_sound_enabled` | Preferencia de sonido del dispositivo. |

El nivel también se serializa, aunque puede calcularse desde el XP. El catálogo y los textos de logros no se guardan como colección; son estáticos en código. Al crear una cuenta, la app reinicia los datos de cuenta y notificaciones; conserva `eq_onboarding_done` y `upad_sound_enabled`.

#### 2.2 Token de Canvas y seguridad de almacenamiento

El token se escribe en `flutter_secure_storage` bajo `eq_canvas_token`; no se guarda como valor válido en `SharedPreferences`. En Android, el servicio se configura con `AndroidOptions(encryptedSharedPreferences: true)` y `android:allowBackup="false"`. La carga también elimina un token legado de preferencias después de migrarlo. El modelo y los logs no incluyen el valor del token.

La contraseña local se almacena como digest SHA-256 combinado con salt aleatorio de 16 bytes (`hash:salt`). La comparación de digest recorre los caracteres en tiempo constante cuando las longitudes coinciden. No se almacena la contraseña en claro.

#### 2.3 Endpoints de Canvas LMS

La app usa HTTP REST con `Authorization: Bearer`:

1. `GET /api/v1/users/self`: valida token y obtiene nombre del perfil.
2. `GET /api/v1/courses?enrollment_state=active&per_page=50`: obtiene cursos activos.
3. `GET /api/v1/courses/{course_id}/assignments?bucket=upcoming&order_by=due_at&per_page=50&include[]=submission`: obtiene asignaciones próximas; las respuestas se convierten a tareas locales.

Las solicitudes se hacen desde `CanvasService`; las páginas se siguen desde el encabezado `Link` con límite de páginas. Las tareas sincronizadas se mezclan con las locales preservando ocultamiento y estado completado. Las credenciales y la fecha de sincronización se guardan localmente; no hay servidor propio.

#### 2.4 Notificaciones locales

`flutter_local_notifications` programa recordatorios de tareas con `zonedSchedule`: una anticipación seleccionada para tareas locales y 1 día y 3 horas para tareas de Canvas (si la preferencia está activa). También muestra notificaciones locales para finalización de Pomodoro y logros. No hay Firebase Cloud Messaging ni notificaciones push remotas.
