import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _root = 'lib/features/student/';
const _wiring = {
  'academic_calendar/application/academic_calendar_repository_provider.dart',
  'dormitory/application/student_housing_providers.dart',
  'profile/application/person_card_controller.dart',
  'profile/application/profile_photo_controller.dart',
  'schedule/application/schedule_repository_providers.dart',
  'attendance/application/attendance_summary_provider.dart',
  'attendance/application/attendance_location_provider.dart',
  'syllabus/application/syllabus_providers.dart',
  'teacher_rating/application/teacher_rating_repository_provider.dart',
  'remote_courses/application/remote_courses_repository_provider.dart',
  'attestation/application/grades_providers.dart',
  'documents/application/documents_providers.dart',
};

final _directives = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

String? _localTarget(String file, String uri) {
  const package = 'package:flutter_application_1/';
  if (uri.startsWith(package)) return 'lib/${uri.substring(package.length)}';
  if (uri.contains(':')) return null;
  return Uri.parse(file).resolve(uri).path;
}

List<String> _violations(String file, String source) {
  final errors = <String>[];
  final domain = file.contains('/domain/');
  final presentation = file.contains('/presentation/');
  for (final match in _directives.allMatches(source)) {
    final uri = match[1]!;
    final target = _localTarget(file, uri);
    if (domain &&
        (uri.startsWith('package:') &&
                !uri.startsWith('package:flutter_application_1/') ||
            target != null && !target.contains('/domain/'))) {
      errors.add('$file: Domain depends on $uri');
    }
    if (presentation &&
        target != null &&
        (target.contains('/data/') || target.contains('/core/network/'))) {
      errors.add('$file: Presentation depends on $uri');
    }
    if (file.contains('/application/') &&
        target != null &&
        target.contains('/data/') &&
        !_wiring.contains(file.substring(_root.length))) {
      errors.add('$file: concrete Data import outside provider wiring: $uri');
    }
    if (file.contains('/data/') &&
        target != null &&
        (target.contains('/presentation/') ||
            target.contains('/application/'))) {
      errors.add('$file: Data depends on $uri');
    }
  }
  if (domain &&
      RegExp(r'\b(?:fromJson|tryFromJson|toJson|toRequestJson)\s*\(')
          .hasMatch(source)) {
    errors.add('$file: transport conversion in Domain');
  }
  if (presentation &&
      RegExp(r'\b(?:toRequestJson|toJson|ApiHandler|FormData)\b')
          .hasMatch(source)) {
    errors.add('$file: transport serialization in Presentation');
  }
  return errors;
}

void main() {
  test('student modules respect layer boundaries, including exports', () {
    final errors = <String>[];
    for (final file in Directory(
      _root,
    ).listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      errors.addAll(
        _violations(file.path.replaceAll('\\', '/'), file.readAsStringSync()),
      );
    }
    expect(errors, isEmpty, reason: errors.join('\n'));
  });

  test('guard detects forbidden imports, exports and JSON conversion', () {
    expect(
      _violations(
        '${_root}profile/domain/model.dart',
        "import 'package:flutter/material.dart';",
      ),
      isNotEmpty,
    );
    expect(
      _violations(
        '${_root}profile/presentation/screen.dart',
        "export '../data/repository.dart';",
      ),
      isNotEmpty,
    );
    expect(
      _violations(
        '${_root}profile/domain/model.dart',
        'factory Model.fromJson(Map<String, dynamic> json);',
      ),
      isNotEmpty,
    );
    expect(
      _violations(
        '${_root}profile/application/controller.dart',
        "import '../data/repository.dart';",
      ),
      isNotEmpty,
    );
  });

  test('student import and export graph has no cycles', () {
    final graph = <String, List<String>>{};
    for (final file in Directory(
      _root,
    ).listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      final name = file.path.replaceAll('\\', '/');
      graph[name] = [
        for (final match in _directives.allMatches(file.readAsStringSync()))
          if (_localTarget(name, match[1]!) case final target?)
            if (target.startsWith(_root)) target,
      ];
    }
    final active = <String>{};
    final visited = <String>{};
    void visit(String file) {
      if (active.contains(file)) {
        fail('Student dependency cycle: ${[...active, file].join(' -> ')}');
      }
      if (!visited.add(file)) return;
      active.add(file);
      for (final dependency in graph[file] ?? const <String>[]) {
        visit(dependency);
      }
      active.remove(file);
    }

    for (final file in graph.keys) {
      visit(file);
    }
  });
}
