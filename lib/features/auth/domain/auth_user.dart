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
    this.email,
    this.photoUrl,
    this.phoneNumber,
    this.courseName,
    this.courseLanguageTrack,
    this.groupName,
    this.subgroupName,
    this.year,
    this.enrollmentTypeName,
    this.hasScholarship,
    this.scholarshipTypeName,
    this.permissions = const [],
  });

  final String userType;
  final String? username;
  final String? fullName;
  final String? firstName;
  final String? lastName;
  final String? middleName;
  final String? email;
  final String? photoUrl;
  final String? phoneNumber;
  final String? courseName;
  final String? courseLanguageTrack;
  final String? groupName;
  final String? subgroupName;
  final String? year;
  final String? enrollmentTypeName;
  final bool? hasScholarship;
  final String? scholarshipTypeName;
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
      userType: _optionalText(json['userType']) ?? '',
      username: _optionalText(json['username']),
      fullName: _optionalText(json['fullName']),
      firstName: _optionalText(json['firstName']),
      lastName: _optionalText(json['lastName']),
      middleName: _optionalText(json['middleName']),
      email: _optionalText(json['email']),
      photoUrl: _optionalText(json['photoUrl']),
      phoneNumber: _optionalText(json['phoneNumber']),
      courseName: _optionalText(json['courseName']),
      courseLanguageTrack: _optionalText(json['courseLanguageTrack']),
      groupName: _optionalText(json['groupName']),
      subgroupName: _optionalText(json['subgroupName']),
      year: _optionalText(json['year']),
      enrollmentTypeName: _optionalText(json['enrollmentTypeName']),
      hasScholarship: _optionalBool(json['hasScholarship']),
      scholarshipTypeName: _optionalText(json['scholarshipTypeName']),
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
    email: email,
    photoUrl: photoUrl,
    phoneNumber: phoneNumber,
    courseName: courseName,
    courseLanguageTrack: courseLanguageTrack,
    groupName: groupName,
    subgroupName: subgroupName,
    year: year,
    enrollmentTypeName: enrollmentTypeName,
    hasScholarship: hasScholarship,
    scholarshipTypeName: scholarshipTypeName,
    permissions: permissions ?? this.permissions,
  );
}

/// Строка из JSON: сама строка или число. Неизвестный тип не роняет весь профиль.
String? _optionalText(Object? value) {
  if (value is String) return value;
  if (value is num) return value.toString();
  return null;
}

/// Флаг из JSON: bool, 0/1 или строки `true`/`false`. Иначе `null`, вход не падает.
bool? _optionalBool(Object? value) {
  if (value is bool) return value;
  if (value is num) {
    if (value == 0) return false;
    if (value == 1) return true;
    return null;
  }
  if (value is String) {
    switch (value.trim().toLowerCase()) {
      case 'true':
      case '1':
        return true;
      case 'false':
      case '0':
        return false;
    }
  }
  return null;
}
