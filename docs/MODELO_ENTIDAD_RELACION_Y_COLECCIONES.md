# MODELO ENTIDAD-RELACIÓN (MER) Y COLECCIONES
## Proyecto Final: Equilibra-U (Gestión Académica & Bienestar Estudiantil)
**Curso:** Aplicaciones Móviles Multiplataforma  
**Entrega:** Semana 16  

---

### 1. Modelo Entidad-Relación (Relacional)

```mermaid
erDiagram
    USUARIO_ESTUDIANTE ||--o{ TAREA_ENTREGA : "registra o importa"
    USUARIO_ESTUDIANTE ||--o{ BLOQUE_HORARIO : "organiza"
    USUARIO_ESTUDIANTE ||--|| METRICAS_SALUD : "monitorea diariamente"
    USUARIO_ESTUDIANTE ||--o{ LOGRO_ESTUDIANTE : "desbloquea"

    USUARIO_ESTUDIANTE {
        string id PK "Identificador único (UUID)"
        string email UK "Correo institucional universitario"
        string password_hash "Hash criptográfico SHA-256 (sin texto plano)"
        string student_name "Nombre completo del estudiante"
        string university "Institución / Universidad"
        string career "Carrera profesional"
        string current_semester "Ciclo o semestre actual"
        string role "Rol: invitado | institucional"
        int current_xp "Experiencia total acumulada (gamificación)"
        int study_streak_days "Racha de días de estudio continuo"
        datetime created_at "Fecha de registro"
    }

    TAREA_ENTREGA {
        string id PK "UUID o ID provisto por Canvas"
        string student_id FK "Referencia al estudiante propietario"
        string title "Título de la entrega o tarea"
        string description "Detalles o instrucciones"
        string course_name "Nombre de la materia o código de curso"
        datetime due_date "Fecha y hora límite de entrega"
        int priority "Prioridad: 0 (baja), 1 (media), 2 (alta)"
        int status "Estado: 0 (pendiente), 1 (en progreso), 2 (completada)"
        boolean is_from_canvas "Indicador de origen sincronizado con Canvas LMS"
        string canvas_url "Enlace directo a la tarea en Canvas (opcional)"
        int xp_reward "Recompensa en XP al completarla (ej: 50 XP)"
    }

    BLOQUE_HORARIO {
        string id PK "UUID del bloque"
        string student_id FK "Referencia al estudiante propietario"
        int day_index "Día de la semana (0: Lun, ..., 6: Dom)"
        string title "Materia o actividad académica"
        string location "Aula física, pabellón o enlace virtual"
        string start_time "Hora de inicio (formato 24h: HH:mm)"
        string end_time "Hora de fin (formato 24h: HH:mm)"
        int block_type "Tipo: 0 (clase), 1 (estudio), 2 (ejercicio), 3 (descanso)"
        int color_value "Valor numérico ARGB para código de color"
    }

    METRICAS_SALUD {
        string id PK "UUID del registro de hábitos"
        string student_id FK "Referencia al estudiante propietario"
        int water_current "Vasos de agua consumidos hoy"
        int water_target "Meta diaria de hidratación (ej: 8 vasos)"
        float sleep_hours "Horas dormidas en la última noche"
        float sleep_target "Meta de descanso (ej: 8.0 horas)"
        int exercise_minutes "Minutos de actividad física registrados"
        int exercise_target "Meta diaria de movimiento (ej: 30 min)"
        int health_streak_days "Días consecutivos cumpliendo metas de salud"
        datetime updated_at "Última fecha de actualización"
    }

    LOGRO_ESTUDIANTE {
        string id PK "Identificador único del logro"
        string student_id FK "Referencia al estudiante"
        string title "Título de la medalla"
        string description "Requisito para conseguirlo"
        string icon "Emoji o identificador de icono"
        boolean is_unlocked "Estado de desbloqueo"
        datetime unlocked_at "Fecha de desbloqueo"
    }
```

---

### 2. Esquema NoSQL (Colecciones Documentales / Firebase / Firestore)

Si la base de datos se implementa en **NoSQL / Firestore**, la estructura de colecciones se diseña de la siguiente manera:

#### Colección: `users/{userId}`
```json
{
  "_id": "usr_991823746",
  "email": "alex.rodriguez@uni.edu.pe",
  "passwordHash": "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855",
  "studentName": "Alex Rodríguez",
  "university": "Universidad Nacional de Ingeniería",
  "career": "Ingeniería de Sistemas",
  "currentSemester": "5to Ciclo / Semestre",
  "role": "institucional",
  "currentXp": 1650,
  "studyStreakDays": 7,
  "createdAt": "2026-11-04T10:30:00Z"
}
```

#### Subcolección: `users/{userId}/tasks/{taskId}`
```json
{
  "_id": "task_canvas_101",
  "title": "Laboratorio 4: Algoritmos de Grafos y Árboles",
  "description": "Implementar Dijkstra en C++ y subir informe en PDF",
  "courseName": "CS-201: Algoritmos",
  "dueDate": "2026-11-30T23:59:00Z",
  "priority": 2,
  "status": 0,
  "isFromCanvas": true,
  "canvasUrl": "https://canvas.uni.edu.pe/courses/101/assignments/401",
  "xpReward": 120
}
```

#### Subcolección: `users/{userId}/schedule/{blockId}`
```json
{
  "_id": "sch_block_01",
  "dayIndex": 0,
  "title": "CS-201: Algoritmos y Estructuras",
  "location": "Pabellón Sistemas • Aula 402",
  "startTime": "08:00",
  "endTime": "10:00",
  "type": 0,
  "color": 4280838974
}
```

#### Documento: `users/{userId}/health/daily_metrics`
```json
{
  "waterGlassesCurrent": 6,
  "waterGlassesTarget": 8,
  "sleepHoursLastNight": 7.5,
  "sleepHoursTarget": 8.0,
  "exerciseMinutesCurrent": 30,
  "exerciseMinutesTarget": 30,
  "healthStreakDays": 8,
  "updatedAt": "2026-11-27T20:00:00Z"
}
```

---

### 3. Especificaciones de Seguridad
1. **Hashing de Contraseñas:** Cumpliendo con el requerimiento del profesor, los passwords se procesan en cliente con **SHA-256 + Salt** antes del almacenamiento. Las contraseñas en texto plano jamás se guardan ni en `SharedPreferences` ni en backend.
2. **Control de Acceso basado en Roles (RBAC):**
   - **Invitado:** Acceso a base de datos local y almacenamiento volátil/offline.
   - **Institucional:** Acceso a persistencia segura, sincronización bidireccional con Canvas LMS y respaldo de estadísticas.
