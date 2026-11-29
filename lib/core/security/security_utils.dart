import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

/// Utilidades de seguridad y criptografía para autenticación institucional.
/// Cumple con la especificación técnica de seguridad de no almacenar contraseñas en texto plano,
/// uso de salt criptográfico aleatorio por usuario y comparación en tiempo constante.
class SecurityUtils {
  static final Random _secureRandom = Random.secure();

  /// Genera un salt criptográfico seguro aleatorio de [length] bytes (por defecto 16 bytes = 128 bits).
  static String generateSalt([int length = 16]) {
    final values = List<int>.generate(length, (_) => _secureRandom.nextInt(256));
    return base64Url.encode(values);
  }

  /// Genera un hash criptográfico SHA-256 combinando contraseña y salt.
  /// Si no se proporciona un salt, genera uno nuevo aleatorio y devuelve "hash:salt".
  static String hashPassword(String plainPassword, {String? salt}) {
    final s = salt ?? generateSalt(16);
    final bytes = utf8.encode('$plainPassword:$s');
    final digest = sha256.convert(bytes);
    return '$digest:$s';
  }

  /// Compara dos cadenas en tiempo constante para prevenir ataques de temporización (timing attacks).
  static bool constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var result = 0;
    for (var i = 0; i < a.length; i++) {
      result |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return result == 0;
  }

  /// Verifica si una contraseña en texto plano coincide con el hash almacenado.
  /// Admite formato moderno "hash:salt" o compatibilidad con salt fijo previo.
  static bool verifyPassword({
    required String plainPassword,
    required String hashedPassword,
    String? fallbackSalt,
  }) {
    if (hashedPassword.isEmpty) return false;

    if (hashedPassword.contains(':')) {
      final parts = hashedPassword.split(':');
      if (parts.length >= 2) {
        final expectedDigest = parts[0];
        final salt = parts.sublist(1).join(':');
        final bytes = utf8.encode('$plainPassword:$salt');
        final computedDigest = sha256.convert(bytes).toString();
        return constantTimeEquals(computedDigest, expectedDigest);
      }
    }

    // Compatibilidad con hashes antiguos sin salt dinámico incorporado
    final legacySalt = fallbackSalt ?? 'equilibra_u_edu_salt';
    final bytes = utf8.encode('$plainPassword:$legacySalt');
    final computedDigest = sha256.convert(bytes).toString();
    return constantTimeEquals(computedDigest, hashedPassword);
  }
}
