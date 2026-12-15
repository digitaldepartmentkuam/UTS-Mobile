/// Учётная запись абитуриента. Пароль здесь не хранится.
class ApplicantAccount {
  const ApplicantAccount({
    required this.username,
    required this.firstName,
    required this.lastName,
    required this.phone,
    this.middleName,
    this.email,
    this.applicantIdEnc,
    this.authDetailsIdEnc,
  });

  final String username;
  final String firstName;
  final String lastName;
  final String? middleName;
  final String phone;
  final String? email;
  final String? applicantIdEnc;
  final String? authDetailsIdEnc;

  String get fullName => [
    lastName,
    firstName,
    middleName,
  ].where((part) => part != null && part.trim().isNotEmpty).join(' ');

  Map<String, dynamic> toJson() => {
    'username': username,
    'firstName': firstName,
    'lastName': lastName,
    'middleName': middleName,
    'phone': phone,
    'email': email,
    'applicantIdEnc': applicantIdEnc,
    'authDetailsIdEnc': authDetailsIdEnc,
  };

  factory ApplicantAccount.fromJson(Map<String, dynamic> json) {
    final username = _text(json['username']);
    final phone = _text(json['phone']) ?? username;
    if (username == null || phone == null) {
      throw const FormatException('applicant account');
    }
    return ApplicantAccount(
      username: username,
      firstName: _text(json['firstName']) ?? '',
      lastName: _text(json['lastName']) ?? '',
      middleName: _text(json['middleName']),
      phone: phone,
      email: _text(json['email']),
      applicantIdEnc: _text(json['applicantIdEnc']),
      authDetailsIdEnc: _text(json['authDetailsIdEnc']),
    );
  }
}

/// Данные формы регистрации. Пароль уходит только в запрос и сразу забывается.
class ApplicantRegistration {
  const ApplicantRegistration({
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.email,
    required this.password,
    this.middleName,
  });

  final String firstName;
  final String lastName;
  final String? middleName;
  final String phone;
  final String email;
  final String password;

  Map<String, dynamic> toJson() => {
    'firstName': firstName,
    'lastName': lastName,
    if (middleName != null && middleName!.isNotEmpty) 'middleName': middleName,
    'phone': phone,
    'email': email,
    'password': password,
  };
}

enum ApplicantRegistrationFailure {
  unavailable,
  duplicatePhone,
  invalidPassword,
  invalidPhone,
  invalidName,
  connection,
  timeout,
  tls,
  server,
  rejected,
}

class ApplicantRegisterException implements Exception {
  const ApplicantRegisterException(this.reason);

  final ApplicantRegistrationFailure reason;
}

String? _text(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

/// Те же правила, что у сервера: только цифры, ведущая 8 при 11 цифрах становится 7.
String normalizeApplicantPhone(String raw) {
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('8') && digits.length == 11) {
    return '7${digits.substring(1)}';
  }
  return digits;
}
