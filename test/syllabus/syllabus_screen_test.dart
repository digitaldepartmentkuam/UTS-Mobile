import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_references_controller.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/syllabus/application/syllabus_providers.dart';
import 'package:flutter_application_1/features/student/syllabus/domain/syllabus_models.dart';
import 'package:flutter_application_1/features/student/syllabus/presentation/syllabus_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/localized_app.dart';

class _References extends ScheduleReferencesController {
  @override
  Future<ScheduleReferences> build() async => const ScheduleReferences();
}

void main() {
  testWidgets('every subject of the student can be reached', (tester) async {
    final container = ProviderContainer(
      overrides: [
        scheduleReferencesProvider.overrideWith(_References.new),
        syllabusListProvider.overrideWith(
          (ref) async => [
            for (var i = 1; i <= 8; i++)
              SyllabusListItem(
                subjectIdEnc: '$i',
                subjectName: 'Subject $i',
                lineSemester: null,
                credits: null,
                authorNames: const [],
                syllabi: const [],
              ),
          ],
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      localizedTestApp(
        container: container,
        locale: const Locale('ru'),
        home: const SyllabusScreen(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Subject 8'), 200);
    expect(find.text('Subject 8'), findsOneWidget);
  });
}
