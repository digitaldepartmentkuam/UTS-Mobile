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
  bool get isApplicant => userType.toUpperCase() == 'APPLICANT';
  bool get hasMobileAccess => isStudent || isApplicant;

  String get displayName {
    final serverName = fullName?.trim();
    if (serverName != null && serverName.isNotEmpty) return serverName;

    final parts = [lastName, firstName, middleName]
        .whereType<String>()
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty);
    final composed = parts.join(' ');
    return composed.isNotEmpty ? composed : (username ?? '');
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
