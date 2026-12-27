Map<String, dynamic> examRow(
  String id, {
  String date = '2026-12-11',
  bool cancelled = false,
}) => {
  'waveID_Enc': id,
  'subject': 'TEST-EXAM $id',
  'date': date,
  'start': '08:30:00',
  'end': '10:00:00',
  'status': cancelled ? 'Cancelled' : 'Published',
  'changedAt': '2026-12-01T10:00:00Z',
  'form': {'name': 'Устно', 'nameKz': 'Ауызша', 'nameEn': 'Oral'},
  'rooms': [
    {'room': '304', 'building': 'B'},
  ],
  'primaryExaminer': 'A. Ivanov',
  'additionalExaminers': ['B. Petrov'],
};
