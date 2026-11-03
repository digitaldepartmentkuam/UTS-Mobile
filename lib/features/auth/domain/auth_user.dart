/// Подтверждённый сервером профиль пользователя текущей сессии.
///
/// После входа источником полного объекта служит `/api/auth/me`, а не
/// сокращённый login DTO.
class AuthUser {
  const AuthUser({
    required this.userType,
    this.username,
    this.fullName,
    this.firstName,
    this.lastName,
    this.middleName,
    this.photoUrl,
    this.phoneNumber,
    this.permissions = const [],
  });

  final String userType;
  final String? username;
  final String? fullName;
  final String? firstName;
  final String? lastName;
  final String? middleName;
  final String? photoUrl;
  final String? phoneNumber;
  final List<String> permissions;

  bool get isStudent => userType.toUpperCase() == 'STUDENT';

  String get displayName {
    final serverName = fullName?.trim();
    if (serverName != null && serverName.isNotEmpty) return serverName;

    final parts = [lastName, firstName, middleName]
        .whereType<String>()
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty);
    final composed = parts.join(' ');
    return composed.isNotEmpty ? composed : (username ?? 'Студент');
  }

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final permissions = json['permissions'];
    return AuthUser(
      userType: json['userType'] as String? ?? '',
      username: json['username'] as String?,
      fullName: json['fullName'] as String?,
      firstName: json['firstName'] as String?,
      lastName: json['lastName'] as String?,
      middleName: json['middleName'] as String?,
      photoUrl: json['photoUrl'] as String?,
      phoneNumber: json['phoneNumber'] as String?,
      permissions: permissions is List
          ? permissions.whereType<String>().toList(growable: false)
          : const [],
    );
  }

  AuthUser copyWith({List<String>? permissions}) => AuthUser(
    userType: userType,
    username: username,
    fullName: fullName,
    firstName: firstName,
    lastName: lastName,
    middleName: middleName,
    photoUrl: photoUrl,
    phoneNumber: phoneNumber,
    permissions: permissions ?? this.permissions,
  );
}
