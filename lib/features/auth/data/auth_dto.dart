import '../domain/auth_user.dart';
import '../domain/mobile_session.dart';
import '../domain/auth_repository.dart';

AuthUser authUserFromJson(Map<String, dynamic> json) {
  final permissions = json['permissions'];
  return AuthUser(
    userType: _optionalText(json['userType']) ?? '',
    username: _optionalText(json['username']),
    fullName: _optionalText(json['name']),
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

MobileSession mobileSessionFromJson(Map<String, dynamic> json) => MobileSession(
  id: (json['sessionID_Enc'] ?? '').toString(),
  deviceName: (json['deviceModel'] ?? '').toString(),
  clientType: (json['clientType'] ?? '').toString(),
  lastSeenAt: DateTime.tryParse((json['lastActiveAt'] ?? '').toString()),
  isCurrent: json['isCurrent'] == true || json['current'] == true,
);

extension AuthProfileUpdateJson on AuthProfileUpdate {
  Map<String, String> toJson() {
    final result = <String, String>{};
    if (username case final value?) result['username'] = value;
    if (phoneNumber case final value?) result['phoneNumber'] = value;
    if (currentPassword case final value?) result['currentPassword'] = value;
    if (newPassword case final value?) result['newPassword'] = value;
    return result;
  }
}
