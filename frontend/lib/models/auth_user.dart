class AuthUser {
  const AuthUser({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] as num).toInt(),
      username: json['username']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      role: json['role']?.toString() ?? 'staff',
    );
  }

  final int id;
  final String username;
  final String fullName;
  final String role;

  bool get isAdmin => role == 'admin';
  bool get isStaff => role == 'staff';

  String get roleLabel => isAdmin ? 'Quản trị viên' : 'Nhân viên kho';
}
