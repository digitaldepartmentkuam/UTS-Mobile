/// Выводит число без лишнего `.0`: `4.0` -> `4`, `2.5` -> `2.5`.
String formatSyllabusNumber(double value) => value == value.truncateToDouble()
    ? value.toInt().toString()
    : value.toString();

/// Дата `dd.MM.yyyy`, если значение распознано как дата; иначе исходный текст.
String? formatSyllabusDate(String? raw) {
  final text = raw == null ? null : displaySyllabusText(raw);
  if (text == null) return null;
  final date = DateTime.tryParse(text);
  if (date == null) return text;
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day.$month.${date.year}';
}

String? displaySyllabusText(String? text) {
  final trimmed = text?.trim() ?? '';
  if (trimmed.isEmpty || trimmed == 'null') return null;
  return trimmed;
}
