import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/session_coordinator.dart';
import '../../../../core/providers/api_providers.dart';

/// Matches ApplicantSelfApplicationDTO in UTS.MS-Admin (AdmissionApplicationDTOs.cs).
class ApplicantSelfApplication {
  const ApplicantSelfApplication({
    required this.number,
    required this.programmeName,
    required this.academicYear,
    required this.status,
    required this.submittedAt,
    required this.updatedAt,
  });
  final String number, programmeName, academicYear, status;
  final DateTime submittedAt, updatedAt;
  factory ApplicantSelfApplication.fromJson(dynamic data) =>
      ApplicantSelfApplication(
        number: data['number'] as String,
        programmeName: data['programmeName'] as String,
        academicYear: data['academicYear'] as String,
        status: data['status'] as String,
        submittedAt: DateTime.parse(data['submittedAt'] as String),
        updatedAt: DateTime.parse(data['updatedAt'] as String),
      );
}

final applicantSelfProvider =
    FutureProvider.autoDispose<List<ApplicantSelfApplication>>((ref) async {
      final cancel = CancelToken();
      ref.onDispose(cancel.cancel);
      final response = await ref
          .watch(apiHandlerProvider)
          .getData<List<ApplicantSelfApplication>>(
            '/api/admissions/applicant/me',
            options: protectedSessionOptions,
            cancelToken: cancel,
            decode: (data) => ((data as Map)['applications'] as List)
                .map(ApplicantSelfApplication.fromJson)
                .toList(),
          );
      return response.data;
    }, retry: (_, _) => null);
