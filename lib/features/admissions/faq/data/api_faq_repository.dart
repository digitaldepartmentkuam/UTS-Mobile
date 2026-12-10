import 'package:dio/dio.dart';

import '../../../../core/network/api_handler.dart';
import '../../../../core/network/network_limits.dart';
import '../../../../core/network/session_coordinator.dart';
import '../domain/faq_item.dart';

class FaqFailure implements Exception {
  const FaqFailure(this.code, {this.retryAt});
  final String code;
  final DateTime? retryAt;
}

class ApiFaqRepository {
  ApiFaqRepository(
    this.handler, {
    this.deadline = NetworkLimits.publicOperationTimeout,
  });
  final ApiHandler handler;
  final Duration deadline;

  Future<List<FaqItem>> getQuestions({CancelToken? cancelToken}) async {
    final cancel = cancelToken ?? CancelToken();
    try {
      final response = await handler
          .request<Object?>(
            '/api/admissions/public/faq',
            method: 'GET',
            options: sessionOptions(SessionRequestPolicy.public),
            cancelToken: cancel,
          )
          .timeout(
            deadline,
            onTimeout: () {
              cancel.cancel('FAQ deadline exceeded');
              throw const FaqFailure('timeout');
            },
          );
      final body = response.data;
      if (body is! Map || body['success'] != true || body['data'] is! List) {
        throw const FormatException('Invalid FAQ envelope');
      }
      final ids = <String>{};
      return (body['data'] as List)
          .map((value) {
            if (value is! Map ||
                value['id_Enc'] is! String ||
                (value['id_Enc'] as String).trim().isEmpty ||
                value['question'] is! String ||
                (value['question'] as String).trim().isEmpty ||
                value['answer'] is! String ||
                (value['answer'] as String).trim().isEmpty ||
                value['sortOrder'] is! int ||
                value['isPublished'] != true ||
                !ids.add(value['id_Enc'] as String)) {
              throw const FormatException('Invalid FAQ item');
            }
            return FaqItem(
              id: value['id_Enc'] as String,
              category: FaqCategory.admission,
              question: value['question'] as String,
              answer: value['answer'] as String,
            );
          })
          .toList(growable: false);
    } on ApiTransportException catch (error) {
      final delay = error.details.retryAfter;
      throw FaqFailure(
        error.details.code ?? 'network',
        retryAt: delay == null
            ? null
            : DateTime.now().toUtc().add(Duration(seconds: delay)),
      );
    } on FormatException {
      throw const FaqFailure('malformed');
    }
  }
}
