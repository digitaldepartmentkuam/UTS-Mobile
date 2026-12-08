import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../data/api_faq_repository.dart';
import '../domain/faq_item.dart';

final faqRepositoryProvider = Provider(
  (ref) => ApiFaqRepository(ref.watch(apiHandlerProvider)),
);
final faqProvider = FutureProvider.autoDispose<List<FaqItem>>((ref) {
  final cancel = CancelToken();
  ref.onDispose(() => cancel.cancel('FAQ request superseded'));
  return ref.watch(faqRepositoryProvider).getQuestions(cancelToken: cancel);
}, retry: (_, _) => null);
