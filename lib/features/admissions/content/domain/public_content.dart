class PublicContentItem {
  const PublicContentItem({
    required this.id,
    required this.title,
    required this.body,
    required this.sortOrder,
    this.imageUrl,
  });

  final String id;
  final String title;
  final String body;
  final String? imageUrl;
  final int sortOrder;

  factory PublicContentItem.fromJson(Map<String, dynamic> json) {
    final id = json['id_Enc'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('Invalid id_Enc');
    }
    final image = json['imageUrl'];
    return PublicContentItem(
      id: id,
      title: (json['title'] as String? ?? '').trim(),
      body: (json['body'] as String? ?? '').trim(),
      imageUrl: image is String && image.trim().isNotEmpty
          ? image.trim()
          : null,
      sortOrder: json['sortOrder'] is num
          ? (json['sortOrder'] as num).toInt()
          : 0,
    );
  }

  /// Выдержка карточки: не длиннее 110 символов.
  String get excerpt {
    final text = body.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.length <= 110) return text;
    return '${text.substring(0, 109).trimRight()}…';
  }

  /// Относительный путь медиа к базе API. Порт фронтенда сюда не подставляется.
  String? imageUri(String apiBaseUrl) {
    final raw = imageUrl;
    if (raw == null) return null;
    final parsed = Uri.tryParse(raw);
    if (parsed != null && parsed.hasScheme) return raw;
    final root = apiBaseUrl.endsWith('/')
        ? apiBaseUrl.substring(0, apiBaseUrl.length - 1)
        : apiBaseUrl;
    return '$root${raw.startsWith('/') ? raw : '/$raw'}';
  }
}

abstract class PublicContentRepository {
  Future<List<PublicContentItem>> carousel({required String language});
}
