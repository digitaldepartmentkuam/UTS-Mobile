/// Безопасные readers для JSON силлабуса.
///
/// Сервер может присылать числа строками, пустые строки, `null` или значения
/// неожиданного типа. Readers возвращают `null`, если значение нельзя понять
/// однозначно, и никогда не подставляют значение по умолчанию.
Map<String, dynamic>? jsonMap(Object? value) {
  if (value is! Map) return null;
  return {
    for (final entry in value.entries) entry.key.toString(): entry.value,
  };
}

List<Map<String, dynamic>> jsonMapList(Object? value) {
  if (value is! List) return const [];
  return [
    for (final item in value) ?jsonMap(item),
  ];
}

/// Текст без пробелов по краям. Пустые строки и строка `'null'` считаются отсутствием значения.
String? jsonText(Object? value) {
  return switch (value) {
    String text => _nonEmpty(text),
    num() || bool() => '$value',
    _ => null,
  };
}

/// Число из числа или строки (включая запятую как разделитель). Иначе `null`.
double? jsonNumber(Object? value) {
  final number = switch (value) {
    num n => n.toDouble(),
    String text => double.tryParse(text.trim().replaceAll(',', '.')),
    _ => null,
  };
  return number != null && number.isFinite ? number : null;
}

/// Целое число. Дробные значения и нечисла дают `null`.
int? jsonInt(Object? value) {
  final number = jsonNumber(value);
  if (number == null || number != number.truncateToDouble()) return null;
  return number.toInt();
}

/// Выводит число без лишнего `.0`: `4.0` -> `4`, `2.5` -> `2.5`.
String formatSyllabusNumber(double value) =>
    value == value.truncateToDouble() ? value.toInt().toString() : value.toString();

/// Абсолютный http/https адрес или `null`. Другие схемы (`javascript:`, `intent:`, относительные пути) не открываются.
Uri? safeWebUri(String? raw) {
  final text = raw == null ? null : _nonEmpty(raw);
  if (text == null) return null;
  final uri = Uri.tryParse(text);
  if (uri == null || uri.host.isEmpty) return null;
  return uri.scheme == 'https' || uri.scheme == 'http' ? uri : null;
}

/// Дата `dd.MM.yyyy`, если значение распознано как дата; иначе исходный текст.
String? formatSyllabusDate(String? raw) {
  final text = raw == null ? null : _nonEmpty(raw);
  if (text == null) return null;
  final date = DateTime.tryParse(text);
  if (date == null) return text;
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day.$month.${date.year}';
}

String? _nonEmpty(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty || trimmed == 'null') return null;
  return trimmed;
}
