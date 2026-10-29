import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/mock_faq_repository.dart';
import '../data/models/faq_item.dart';

final faqRepositoryProvider = Provider<MockFaqRepository>((ref) {
  return MockFaqRepository();
});

final faqProvider = FutureProvider<List<FaqItem>>((ref) {
  return ref.watch(faqRepositoryProvider).getQuestions();
});
