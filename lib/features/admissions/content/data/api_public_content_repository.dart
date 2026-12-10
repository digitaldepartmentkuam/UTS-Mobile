import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/features/admissions/content/domain/public_content.dart';

class ApiPublicContentRepository implements PublicContentRepository {
  ApiPublicContentRepository(this._handler);

  final ApiHandler _handler;

  @override
  Future<List<PublicContentItem>> carousel({required String language}) async {
    final envelope = await _handler.getData<List<PublicContentItem>>(
      '/api/admissions/public/content',
      queryParameters: {
        'kind': 'carousel',
        'language': language,
        'pageNumber': 1,
        'pageSize': 20,
      },
      decode: (data) {
        if (data is! Map) {
          throw const FormatException('Expected content page');
        }
        final raw = data['items'];
        if (raw is! List) throw const FormatException('Expected items list');
        final items = [
          for (final item in raw)
            if (item is Map)
              PublicContentItem.fromJson(Map<String, dynamic>.from(item))
            else
              throw const FormatException('Expected content object'),
        ]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        return items;
      },
    );
    return envelope.data;
  }
}
