import '../../../../core/network/api_handler.dart';
import '../../../../core/network/session_coordinator.dart';

import 'dart:convert';

import 'package:cryptography/cryptography.dart';

Future<String> activationAttemptKey(String number, String token) async {
  final digest = await Sha256().hash(utf8.encode(token));
  return '$number:${base64UrlEncode(digest.bytes)}';
}

class ApplicationToken {
  const ApplicationToken(this.value, this.expiresAt);
  final String value;
  final DateTime expiresAt;
  factory ApplicationToken.fromJson(dynamic data) {
    final token = data['applicationToken'] as String;
    final expiry = DateTime.parse(data['expiresAt'] as String).toUtc();
    if (!RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(token)) {
      throw const FormatException('Invalid application capability');
    }
    return ApplicationToken(token, expiry);
  }
}

class ApplicantActivation {
  const ApplicantActivation(this.login, this.accountType);
  final String login, accountType;
  factory ApplicantActivation.fromJson(dynamic data) {
    final login = data['login'] as String;
    final type = data['accountType'] as String;
    if (login.isEmpty || !{'APPLICANT', 'STUDENT'}.contains(type)) {
      throw const FormatException('Invalid activation response');
    }
    return ApplicantActivation(login, type);
  }
}

bool validActivationPassword(String password) =>
    password.length >= 6 &&
    password.length <= 128 &&
    password.trim().isNotEmpty &&
    password != 'default';

/// Capabilities are sent only in public POST bodies, never as session tokens.
class MobileAdmissionsRepository {
  MobileAdmissionsRepository(this.handler);
  final ApiHandler handler;

  Future<ApplicationToken> prepare() async =>
      (await handler.postData<ApplicationToken>(
        '/api/admissions/public/applications/mobile/prepare',
        options: sessionOptions(SessionRequestPolicy.public),
        decode: ApplicationToken.fromJson,
      )).data;

  Future<ApplicantActivation> activate({
    required String number,
    required String token,
    required String password,
  }) async {
    if (!validActivationPassword(password)) {
      throw ArgumentError('Invalid password');
    }
    return (await handler.postData<ApplicantActivation>(
      '/api/admissions/public/applications/mobile/activate',
      data: {'number': number, 'token': token, 'newPassword': password},
      options: sessionOptions(SessionRequestPolicy.public),
      decode: ApplicantActivation.fromJson,
    )).data;
  }

  Future<void> push(Map<String, dynamic> body) async {
    await handler.postData<bool>(
      '/api/admissions/public/applications/mobile/push',
      data: body,
      options: sessionOptions(SessionRequestPolicy.public),
      decode: (value) => value as bool,
    );
  }
}
