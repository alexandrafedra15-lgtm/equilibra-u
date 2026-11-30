class AppPhrases {
  AppPhrases._();

  static String plantTap(int level) {
    if (level <= 1) return 'Hola, creceremos paso a paso';
    const phrases = [
      'Cada pequeño avance cuenta',
      'Crecer también es descansar',
      'Un paso a la vez',
      'Sigue cuidando tu equilibrio',
    ];
    return phrases[DateTime.now().millisecondsSinceEpoch % phrases.length];
  }

  static int _daySeed([DateTime? date]) {
    final now = date ?? DateTime.now();
    return DateTime(now.year, now.month, now.day)
        .difference(DateTime(2026, 1, 1))
        .inDays;
  }

  static String _pickDaily(List<String> options,
      [int offset = 0, DateTime? date]) {
    final seed = (_daySeed(date) + offset).abs();
    return options[seed % options.length];
  }

  /// Saludo según la hora actual
  static String greeting({DateTime? time}) {
    final now = time ?? DateTime.now();
    final hour = now.hour;
    if (hour >= 5 && hour < 12) {
      return _pickDaily(const [
        'Buen día, que sea una gran jornada',
        'Listo para avanzar hoy',
        'Aprovecha la mañana con calma',
      ], 1, now);
    } else if (hour >= 12 && hour < 19) {
      return _pickDaily(const [
        'Buena tarde, mantén el ritmo',
        'Sigue adelante con tu día',
        'Avanza paso a paso esta tarde',
      ], 2, now);
    } else {
      return _pickDaily(const [
        'Buena noche, hora de descansar',
        'Cierra el día con tranquilidad',
        'Buen trabajo hoy, toca descansar',
      ], 3, now);
    }
  }

  /// Frase de progreso para agua según vasos actuales y meta
  static String waterProgress(int current, int goal, {DateTime? date}) {
    if (current <= 0) {
      return _pickDaily(const [
        'Empieza con un vaso',
        'Tu cuerpo necesita hidratarse hoy',
        'Un primer sorbo para arrancar',
      ], 10, date);
    }
    if (current >= goal) {
      return _pickDaily(const [
        'Meta cumplida, excelente hidratación',
        'Gran trabajo, meta de agua lograda',
        'Bien hecho, cuerpo hidratado',
      ], 11, date);
    }
    final ratio = current / goal;
    if (ratio >= 0.75) {
      return _pickDaily(const [
        'Casi llegas a la meta',
        'Falta poco para completarlo',
        'Solo un último esfuerzo',
      ], 12, date);
    }
    return _pickDaily(const [
      'Vas bien, sigue tomando',
      'Buen ritmo, mantente hidratado',
      'Sigue sumando vasos hoy',
    ], 13, date);
  }

  /// Frase de progreso para sueño según horas y meta
  static String sleepProgress(double hours, double goal, {DateTime? date}) {
    if (hours <= 0) {
      return _pickDaily(const [
        'Registra tus horas de anoche',
        'Cuéntanos cómo descansaste hoy',
        'El descanso es clave para rendir',
      ], 20, date);
    }
    if (hours >= goal) {
      return _pickDaily(const [
        'Gran descanso, listo para rendir',
        'Meta de sueño cumplida hoy',
        'Dormiste muy bien, a darlo todo',
      ], 21, date);
    }
    final ratio = hours / goal;
    if (ratio >= 0.75) {
      return _pickDaily(const [
        'Casi alcanzas tu descanso ideal',
        'Buen descanso, casi en la meta',
        'Cerca de tu objetivo de sueño',
      ], 22, date);
    }
    return _pickDaily(const [
      'Un poco de descanso suma',
      'Apunta a dormir mejor hoy',
      'Cuida tus horas de sueño',
    ], 23, date);
  }

  /// Frase de progreso para movimiento según minutos y meta
  static String movementProgress(int minutes, int goal, {DateTime? date}) {
    if (minutes <= 0) {
      return _pickDaily(const [
        'Actívate con unos minutos',
        'Una pausa activa te vendrá bien',
        'Empieza a moverte poco a poco',
      ], 30, date);
    }
    if (minutes >= goal) {
      return _pickDaily(const [
        'Meta activa alcanzada, excelente trabajo',
        'Gran energía, meta de movimiento lograda',
        'Bien hecho, cuerpo en movimiento',
      ], 31, date);
    }
    final ratio = minutes / goal;
    if (ratio >= 0.75) {
      return _pickDaily(const [
        'Falta poco para tu meta activa',
        'Casi lo logras, sigue activo',
        'A unos minutos del objetivo',
      ], 32, date);
    }
    return _pickDaily(const [
      'Buen ritmo, sigue sumando movimiento',
      'Vas por buen camino hoy',
      'Cada minuto cuenta para tu cuerpo',
    ], 33, date);
  }

  /// Frase al completar una tarea
  static String taskCompleted({DateTime? date}) {
    return _pickDaily(const [
      'Una menos en tu lista',
      'Excelente avance, sigue así',
      'Buen trabajo resolviendo tus pendientes',
      'Paso a paso logras tus metas',
    ], 40, date);
  }

  /// Sugerencia de foco para el día o Pomodoro
  static String focusSuggestion({DateTime? date}) {
    return _pickDaily(const [
      'Elige una tarea y concéntrate',
      'Veinticinco minutos de foco bastan',
      'Una sola cosa a la vez',
      'Respira y empieza por lo importante',
    ], 50, date);
  }
}
