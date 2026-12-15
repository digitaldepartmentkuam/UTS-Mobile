import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/features/admissions/account/domain/applicant_account.dart';

abstract interface class ApplicantAccountRepository {
  Future<ApplicantAccount?> read();
  Future<void> save(ApplicantAccount account);
  Future<ApplicantAccount> register(ApplicantRegistration registration);
}

class ApiApplicantAccountRepository implements ApplicantAccountRepository {
  ApiApplicantAccountRepository(this._handler);

  static const storageKey = 'applicant.account.v1';

  final ApiHandler _handler;

  @override
  Future<ApplicantAccount?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return ApplicantAccount.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(ApplicantAccount account) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, jsonEncode(account.toJson()));
  }

  @override
  Future<ApplicantAccount> register(ApplicantRegistration registration) async {
    try {
      final envelope = await _handler.postData<Map<String, dynamic>>(
        '/api/auth/applicant/register',
        data: registration.toJson(),
        options: sessionOptions(SessionRequestPolicy.public),
        decode: (data) {
          if (data is Map<String, dynamic>) return data;
          if (data is Map) return Map<String, dynamic>.from(data);
          throw const ApiTransportException(
            kind: ApiTransportFailureKind.invalidResponse,
          );
        },
      );
      return _account(registration, envelope.data);
    } on ApiEnvelopeException catch (error) {
      throw ApplicantRegisterException(_registrationFailure(error.message));
    } on ApiTransportException catch (error) {
      throw ApplicantRegisterException(_transportFailure(error));
    }
  }

  ApplicantAccount _account(
    ApplicantRegistration registration,
    Map<String, dynamic> data,
  ) {
    final username =
        _text(data['username']) ?? normalizeApplicantPhone(registration.phone);
    return ApplicantAccount(
      username: username,
      firstName: registration.firstName,
      lastName: registration.lastName,
      middleName: registration.middleName,
      phone: username,
      email: registration.email,
      applicantIdEnc: _text(data['applicantID_Enc']),
      authDetailsIdEnc: _text(data['authDetailsID_Enc']),
    );
  }

  ApplicantRegistrationFailure _transportFailure(ApiTransportException error) {
    if (error.message?.trim().isNotEmpty ?? false) {
      return _registrationFailure(error.message);
    }
    return switch (error.kind) {
      ApiTransportFailureKind.connection =>
        ApplicantRegistrationFailure.connection,
      ApiTransportFailureKind.timeout => ApplicantRegistrationFailure.timeout,
      ApiTransportFailureKind.tls => ApplicantRegistrationFailure.tls,
      _ => ApplicantRegistrationFailure.rejected,
    };
  }
}

String? _text(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

ApplicantRegistrationFailure _registrationFailure(String? message) {
  final text = message?.trim().toLowerCase() ?? '';
  if (text.contains('already exists')) {
    return ApplicantRegistrationFailure.duplicatePhone;
  }
  if (text.contains('password')) {
    return ApplicantRegistrationFailure.invalidPassword;
  }
  if (text.contains('phone')) return ApplicantRegistrationFailure.invalidPhone;
  if (text.contains('first') && text.contains('last')) {
    return ApplicantRegistrationFailure.invalidName;
  }
  if (text.contains('could not create')) {
    return ApplicantRegistrationFailure.server;
  }
  return ApplicantRegistrationFailure.rejected;
}
