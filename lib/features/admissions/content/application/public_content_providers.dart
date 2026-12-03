import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/admissions/content/data/api_public_content_repository.dart';
import 'package:flutter_application_1/features/admissions/content/domain/public_content.dart';

final publicContentRepositoryProvider = Provider<PublicContentRepository>((
  ref,
) {
  return ApiPublicContentRepository(ref.watch(apiHandlerProvider));
});

final admissionCarouselProvider = FutureProvider.autoDispose
    .family<List<PublicContentItem>, String>((ref, language) {
      return ref
          .watch(publicContentRepositoryProvider)
          .carousel(language: language);
    });
