import 'dart:convert';
import 'package:crypto/crypto.dart';

/// Utilidades de seguridad y criptografía para autenticación institucional.
/// Cumple con la especificación técnica de seguridad de no almacenar contraseñas en texto plano.
class SecurityUtils {
  /// Genera un hash criptográfico SHA-256 con salt para proteger la contraseña.
  static String hashPassword(String plainPassword, {String salt = 'equilibra_u_edu_salt'}) {
    final bytes = utf8.encode('$plainPassword:$salt');
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Verifica si una contraseña en texto plano coincide con el hash almacenado.
  static bool verifyPassword({
    required String plainPassword,
    required String hashedPassword,
    String salt = 'equilibra_u_edu_salt',
  }) {
    final computed = hashPassword(plainPassword, salt: salt);
    return computed == hashedPassword;
  }
}
