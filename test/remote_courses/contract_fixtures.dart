import 'dart:convert';
import 'dart:io';

Map<String, Object?> fixture(String id) {
  final match = RegExp(
    '^### $id [^\\r\\n]*\\r?\\n\\r?\\n[^\\r\\n]*\\r?\\n\\r?\\n'
    r'\x60{3}json\r?\n([\s\S]*?)\r?\n\x60{3}',
    multiLine: true,
  ).firstMatch(_contract);
  if (match == null) throw StateError('Missing T.D36 fixture $id');
  return Map<String, Object?>.from(jsonDecode(match[1]!) as Map);
}

Object? payload(String id) => fixture(id)['data'];

final _contract = File('docs/api/REMOTE_COURSES_API_CONTRACT.md')
    .readAsStringSync();
