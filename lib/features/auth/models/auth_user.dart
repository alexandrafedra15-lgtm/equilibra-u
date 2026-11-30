enum StudentRole {
  invitado,      // Sin cuenta — datos demo
  local,         // Cuenta local con usuario + hash/salt
  institucional, // Conectado con Canvas
}

class AuthUser {
  final String username; // identificador local (antes: email)
  final String studentName;
  final String university;
  final StudentRole role;
  final String passwordHash;
  final bool isCanvasConnected;
  final DateTime createdAt;

  AuthUser({
    required this.username,
    required this.studentName,
    required this.university,
    required this.role,
    required this.passwordHash,
    this.isCanvasConnected = false,
    required this.createdAt,
  });

  /// Compatibilidad: algunos lugares del código usan .email
  String get email => username;

  bool get isVerified => role == StudentRole.institucional;
  bool get isGuest => role == StudentRole.invitado;
  bool get isLocal => role == StudentRole.local;

  String get roleLabel {
    switch (role) {
      case StudentRole.invitado:
        return 'Invitado (datos demo)';
      case StudentRole.local:
        return 'Cuenta local';
      case StudentRole.institucional:
        return 'Institucional (Canvas)';
    }
  }

  Map<String, dynamic> toJson() => {
        'username': username,
        'studentName': studentName,
        'university': university,
        'role': role.index,
        'passwordHash': passwordHash,
        'isCanvasConnected': isCanvasConnected,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    // Compatibilidad hacia atrás: si no hay 'username', usar 'email'
    final uname = (json['username'] as String?)?.isNotEmpty == true
        ? json['username'] as String
        : (json['email'] as String? ?? 'usuario');

    // Rol: versiones antiguas tenían solo 0 (invitado) y 1 (institucional).
    // Ahora: 0=invitado, 1=local, 2=institucional.
    // Si era 1 (institucional antiguo sin Canvas), lo marcamos local.
    int roleIdx = json['role'] as int? ?? 0;
    if (roleIdx >= StudentRole.values.length) {
      roleIdx = StudentRole.local.index;
    }

    return AuthUser(
      username: uname,
      studentName: json['studentName'] as String? ?? uname,
      university: json['university'] as String? ?? '',
      role: StudentRole.values[roleIdx],
      passwordHash: json['passwordHash'] as String? ?? '',
      isCanvasConnected: json['isCanvasConnected'] as bool? ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
    );
  }

  static AuthUser guest() => AuthUser(
        username: 'invitado',
        studentName: 'Invitado',
        university: '',
        role: StudentRole.invitado,
        passwordHash: '',
        isCanvasConnected: false,
        createdAt: DateTime.now(),
      );

  AuthUser copyWith({
    String? username,
    String? studentName,
    String? university,
    StudentRole? role,
    String? passwordHash,
    bool? isCanvasConnected,
    DateTime? createdAt,
  }) =>
      AuthUser(
        username: username ?? this.username,
        studentName: studentName ?? this.studentName,
        university: university ?? this.university,
        role: role ?? this.role,
        passwordHash: passwordHash ?? this.passwordHash,
        isCanvasConnected: isCanvasConnected ?? this.isCanvasConnected,
        createdAt: createdAt ?? this.createdAt,
      );
}
