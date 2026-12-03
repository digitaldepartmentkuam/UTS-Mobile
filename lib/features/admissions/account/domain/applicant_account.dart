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

class ApplicantRegisterException implements Exception {
  const ApplicantRegisterException(this.message);
  final String message;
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

String applicantRegisterMessage(String? message) {
  final text = message?.trim() ?? '';
  final lower = text.toLowerCase();
  if (lower.contains('already exists')) {
    return 'Аккаунт с этим номером телефона уже есть.';
  }
  if (lower.contains('password')) {
    return 'Пароль должен быть не короче 6 символов.';
  }
  if (lower.contains('phone')) {
    return 'Укажите номер телефона — не меньше 10 цифр.';
  }
  if (lower.contains('first') && lower.contains('last')) {
    return 'Укажите имя и фамилию.';
  }
  if (lower.contains('could not create')) {
    return 'Не удалось создать учётную запись. Повторите позже.';
  }
  if (text.isNotEmpty && _looksRussian(text)) return text;
  return 'Не удалось создать учётную запись.';
}

bool _looksRussian(String text) => RegExp(r'[А-Яа-яЁё]').hasMatch(text);
