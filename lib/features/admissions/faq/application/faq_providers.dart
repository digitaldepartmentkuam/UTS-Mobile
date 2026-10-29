import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/features/admissions/faq/data/mock_faq_repository.dart';
import 'package:flutter_application_1/features/admissions/faq/domain/faq_item.dart';

final faqRepositoryProvider = Provider<MockFaqRepository>((ref) {
  return MockFaqRepository();
});

final faqProvider = FutureProvider<List<FaqItem>>((ref) {
  return ref.watch(faqRepositoryProvider).getQuestions();
});
