import 'package:flutter/material.dart';

/// Equilibra-U Design System
/// Estética editorial, minimalista y orgánica con Fraunces y DM Sans.
class AppTheme {
  // ─── Fuentes ─────────────────────────────────────────────────────────────
  static const String fontSans  = 'DMSans';
  static const String fontSerif = 'Fraunces';

  // ─── Colores Principales: Equilibrio, Calma y Foco ───────────────────────
  static const Color primary       = Color(0xFF1F6B4E); // Verde bosque profundo
  static const Color primaryLight  = Color(0xFF3F6A5B); // Salvia medio
  static const Color primaryDark   = Color(0xFF134230); // Verde bosque oscuro
  static const Color leaf          = Color(0xFF6DBE8A); // Verde hoja fresca (Horario)
  static const Color accentRose    = Color(0xFFF26B4E); // Coral cálido (Movimiento / U)
  static const Color accentSand    = Color(0xFFF2B33D); // Arena dorada viva (Logros / XP)

  // ─── Hábitos & Salud (Colores por módulo) ───────────────────────────────
  static const Color water         = Color(0xFF2FA8B8); // Turquesa mineral (Agua)
  static const Color sleep         = Color(0xFF8573E0); // Índigo lavanda (Sueño)
  static const Color movement      = accentRose;        // Coral activo (Movimiento)
  static const Color healthWater   = water;
  static const Color healthSleep   = sleep;
  static const Color healthActive  = movement;
  static const Color canvasBrand   = Color(0xFFC0392B); // Canvas LMS
  static const Color tomato        = Color(0xFFE5484D); // Rojo tomate vivo
  static const Color tomatoDark    = Color(0xFFC73539); // Rojo tomate oscuro
  static const Color sky           = Color(0xFF3B82F6); // Azul cielo

  // ─── Paleta de cursos (hash estable por courseId) ─────────────────────────
  static const List<Color> coursePalette = [
    Color(0xFFF26B4E), // coral
    Color(0xFF1E93A5), // teal
    Color(0xFF6F5BD0), // lavanda
    Color(0xFFF2B33D), // arena
    Color(0xFF3B82F6), // sky
    Color(0xFF1F6B4E), // primary
  ];

  /// Devuelve un color estable para un courseId dado.
  static Color courseColor(String courseId) {
    int hash = 0;
    for (final c in courseId.codeUnits) {
      hash = (hash * 31 + c) & 0x7FFFFFFF;
    }
    return coursePalette[hash % coursePalette.length];
  }

  // ─── Superficies & Fondos ────────────────────────────────────────────────
  static const Color bgSand        = Color(0xFFFAF4E8); // Arena suave mate
  static const Color surface       = Color(0xFFFFFFFF); // Blanco puro para tarjetas
  static const Color surfaceCard   = surface;
  static const Color surfaceSubtle = Color(0xFFF3ECE0); // Contraste sutil cálido
  static const Color borderSubtle  = Color(0xFFE5DDD0); // Línea fina y limpia
  static const Color iconInactive  = Color(0xFF8A958F); // Íconos inactivos

  // ─── Tipografía & Textos ─────────────────────────────────────────────────
  static const Color textPrimary   = Color(0xFF1E2B26); // Grafito bosque profundo
  static const Color textSecondary = Color(0xFF5E6B65); // Gris mineral suave
  static const Color textMain      = textPrimary;
  static const Color textSub       = textSecondary;
  static const Color textLight     = Color(0xFF9EA39F); // Para detalles discretos

  // ─── Espaciados y Reglas de Maquetación ─────────────────────────────────
  static const double sectionSpacing = 32.0;
  static const double screenPaddingHorizontal = 24.0;
  static const double cardRadius = 24.0;

  /// Tarjetas sin borde: fondo blanco, radio 24, sombra suave (blur 24, offset 0,8, opacidad 5%).
  static BoxDecoration get cardDecoration => BoxDecoration(
    color: surface,
    borderRadius: BorderRadius.circular(cardRadius),
    boxShadow: [
      BoxShadow(
        color: const Color(0xFF1E2B26).withOpacity(0.05),
        blurRadius: 24,
        offset: const Offset(0, 8),
      ),
    ],
  );

  /// Títulos de sección con labelSmall (12, mayúsculas, primary al 60%).
  static TextStyle get sectionTitleStyle => const TextStyle(
    fontFamily: fontSans,
    fontWeight: FontWeight.w600,
    fontSize: 12,
    letterSpacing: 1.2,
    color: Color(0x991F6B4E), // primary al 60%
  );

  // ─── Helpers ─────────────────────────────────────────────────────────────
  /// Helper tint(color) = color con opacidad 0.14 para fondos de chips, íconos y tarjetas pequeñas.
  static Color tint(Color color) => color.withOpacity(0.14);

  // ─── Números de Métricas ─────────────────────────────────────────────────
  /// Números de métricas (agua, sueño, minutos, nivel, XP, racha)
  /// en Fraunces 600 tamaño 32 con FontFeature.tabularFigures().
  static const TextStyle metricNumber = TextStyle(
    fontFamily: fontSerif,
    fontWeight: FontWeight.w600,
    fontSize: 32,
    height: 1.15,
    fontFeatures: [FontFeature.tabularFigures()],
    color: textPrimary,
  );

  static TextStyle metricNumberColored(Color color) => metricNumber.copyWith(color: color);

  // Alias compatibles
  static const Color healthGreen   = primary;
  static const Color waterGreen    = water;
  static const Color sleepLavender = sleep;
  static const Color exerciseAmber = movement;
  static const Color xpHoney       = accentSand;
  static const Color streakFire    = accentRose;
  static const Color canvasRose    = canvasBrand;
  static const Color textDark      = textPrimary;
  static const Color textMuted     = textSecondary;
  static const Color bgLight       = bgSand;
  static const Color cardLight     = surface;
  static const Color divider       = borderSubtle;

  // ─── TextTheme Completo ──────────────────────────────────────────────────
  static const TextTheme textTheme = TextTheme(
    displayLarge: TextStyle(
      fontFamily: fontSerif,
      fontWeight: FontWeight.w600,
      fontSize: 40,
      height: 1.1,
      letterSpacing: -0.5,
      color: textPrimary,
    ),
    headlineMedium: TextStyle(
      fontFamily: fontSerif,
      fontWeight: FontWeight.w600,
      fontSize: 28,
      height: 1.2,
      letterSpacing: -0.3,
      color: textPrimary,
    ),
    titleLarge: TextStyle(
      fontFamily: fontSerif,
      fontWeight: FontWeight.w600,
      fontSize: 20,
      height: 1.25,
      color: textPrimary,
    ),
    titleMedium: TextStyle(
      fontFamily: fontSans,
      fontWeight: FontWeight.w600,
      fontSize: 16,
      height: 1.3,
      color: textPrimary,
    ),
    bodyLarge: TextStyle(
      fontFamily: fontSans,
      fontWeight: FontWeight.w400,
      fontSize: 15,
      height: 1.45,
      color: textPrimary,
    ),
    bodyMedium: TextStyle(
      fontFamily: fontSans,
      fontWeight: FontWeight.w400,
      fontSize: 14,
      height: 1.45,
      color: textSecondary,
    ),
    labelLarge: TextStyle(
      fontFamily: fontSans,
      fontWeight: FontWeight.w600,
      fontSize: 15,
      letterSpacing: 0.2,
      color: textPrimary,
    ),
    labelSmall: TextStyle(
      fontFamily: fontSans,
      fontWeight: FontWeight.w600,
      fontSize: 12,
      letterSpacing: 1.2,
      color: textSecondary,
    ),
  );

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      splashFactory: InkSparkle.splashFactory,
      fontFamily: fontSans,
      primaryColor: primary,
      scaffoldBackgroundColor: bgSand,
      textTheme: textTheme,
      colorScheme: const ColorScheme.light(
        primary: primary,
        secondary: accentRose,
        tertiary: accentSand,
        surface: surface,
        error: canvasBrand,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide.none,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: bgSand,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontSerif,
          fontWeight: FontWeight.w600,
          fontSize: 20,
          height: 1.25,
          color: textPrimary,
        ),
        iconTheme: IconThemeData(color: textPrimary),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: bgSand,
        labelStyle: textTheme.labelSmall?.copyWith(letterSpacing: 0.5),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: const BorderSide(color: borderSubtle),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: bgSand,
        indicatorColor: primary.withOpacity(0.14),
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return textTheme.labelSmall?.copyWith(
              color: textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 11,
              letterSpacing: 0.2,
            );
          }
          return textTheme.labelSmall?.copyWith(
            color: iconInactive,
            fontWeight: FontWeight.w500,
            fontSize: 11,
            letterSpacing: 0.2,
          );
        }),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          textStyle: textTheme.labelLarge?.copyWith(color: Colors.white),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyLarge,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        labelStyle: textTheme.bodyMedium,
        hintStyle: textTheme.bodyMedium?.copyWith(color: textLight),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _FadeSlidePageTransitionsBuilder(),
          TargetPlatform.iOS: _FadeSlidePageTransitionsBuilder(),
          TargetPlatform.windows: _FadeSlidePageTransitionsBuilder(),
        },
      ),
    );
  }
}

class _FadeSlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const _FadeSlidePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) return child;

    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.04, 0.0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
