enum StudentRole {
  invitado, // Estudiante en modo local / offline
  institucional, // Estudiante verificado con correo universitario y Canvas
}

class AuthUser {
  final String email;
  final String studentName;
  final String university;
  final StudentRole role;
  final String passwordHash;
  final bool isCanvasConnected;
  final DateTime createdAt;

  AuthUser({
    required this.email,
    required this.studentName,
    required this.university,
    required this.role,
    required this.passwordHash,
    this.isCanvasConnected = false,
    required this.createdAt,
  });

  bool get isVerified => role == StudentRole.institucional;
  bool get isGuest => role == StudentRole.invitado;

  String get roleLabel {
    switch (role) {
      case StudentRole.invitado:
        return 'Estudiante Invitado (Local)';
      case StudentRole.institucional:
        return 'Estudiante Institucional Verificado';
    }
  }

  Map<String, dynamic> toJson() => {
        'email': email,
        'studentName': studentName,
        'university': university,
        'role': role.index,
        'passwordHash': passwordHash,
        'isCanvasConnected': isCanvasConnected,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        email: json['email'] as String,
        studentName: json['studentName'] as String,
        university: json['university'] as String? ?? 'Universidad',
        role: StudentRole.values[json['role'] as int? ?? 0],
        passwordHash: json['passwordHash'] as String? ?? '',
        isCanvasConnected: json['isCanvasConnected'] as bool? ?? false,
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'] as String)
            : DateTime.now(),
      );

  static AuthUser guest() => AuthUser(
        email: 'invitado@equilibra-u.local',
        studentName: 'Estudiante Invitado',
        university: 'Modo Local',
        role: StudentRole.invitado,
        passwordHash: '',
        isCanvasConnected: false,
        createdAt: DateTime.now(),
      );

  AuthUser copyWith({
    String? email,
    String? studentName,
    String? university,
    StudentRole? role,
    String? passwordHash,
    bool? isCanvasConnected,
    DateTime? createdAt,
  }) =>
      AuthUser(
        email: email ?? this.email,
        studentName: studentName ?? this.studentName,
        university: university ?? this.university,
        role: role ?? this.role,
        passwordHash: passwordHash ?? this.passwordHash,
        isCanvasConnected: isCanvasConnected ?? this.isCanvasConnected,
        createdAt: createdAt ?? this.createdAt,
      );
}
