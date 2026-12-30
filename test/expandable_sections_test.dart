import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/student/academic_calendar/presentation/widgets/calendar_section.dart';
import 'package:flutter_application_1/features/student/schedule/data/schedule_dto.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/schedule_week_list.dart';
import 'package:flutter_application_1/shared/widgets/fold_groups.dart';

import 'helpers/localized_app.dart';

/// Sections open and close whether or not the phone has its animations turned off.
void main() {
  final day = DateTime(2026, 12, 14);
  final sections = <String, Widget>{
    'calendar': const CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: CalendarSection(
            icon: Icons.event,
            title: 'Section',
            children: [SizedBox(height: 80)],
          ),
        ),
      ],
    ),
    'schedule': CustomScrollView(
      slivers: [
        ScheduleWeekListSliver(
          groups: [
            ScheduleDayGroup(
              date: day,
              sessions: [
                TimetableSessionDto.tryFromJson({
                  'date': '2026-12-14',
                  'subjectName': 'Algebra',
                })!,
              ],
            ),
          ],
          references: const AsyncValue.loading(),
          onLessonTap: (_) {},
        ),
      ],
    ),
  };

  for (final MapEntry(key: name, value: view) in sections.entries) {
    for (final still in [true, false]) {
      testWidgets('$name, animations ${still ? 'off' : 'on'}', (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: still);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        final container = ProviderContainer();
        addTearDown(container.dispose);
        await tester.pumpWidget(
          localizedTestApp(
            container: container,
            locale: const Locale('ru'),
            home: Scaffold(body: view),
          ),
        );
        await tester.pumpAndSettle();
        double height() => tester
            .getSize(
              find
                  .ancestor(
                    of: find.byType(InkWell).first,
                    matching: find.byType(Column),
                  )
                  .first,
            )
            .height;
        final closed = height();

        await tester.tap(find.byType(InkWell).first);
        await tester.pump();
        // With animations off it is open at once.
        expect(height(), still ? greaterThan(closed) : closed);
        await tester.pumpAndSettle();
        expect(height(), greaterThan(closed));

        await tester.tap(find.byType(InkWell).first);
        await tester.pumpAndSettle();
        expect(height(), closed);
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final still in [true, false]) {
    testWidgets('groups, animations ${still ? 'off' : 'on'}', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: still);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(
        localizedTestApp(
          container: container,
          locale: const Locale('ru'),
          home: Scaffold(
            body: SingleChildScrollView(
              child: FoldGroups(
                groups: [
                  for (final name in ['One', 'Two'])
                    FoldGroup(
                      id: name,
                      title: name,
                      icon: Icons.today_outlined,
                      children: [SizedBox(height: 80, child: Text('in $name'))],
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      double height(String name) =>
          tester.getSize(find.byKey(ValueKey('fold-group-$name'))).height;
      // The first is open; opening the second closes it.
      final open = height('One'), closed = height('Two');
      expect(open, greaterThan(closed));
      await tester.tap(find.text('Two'));
      await tester.pump();
      // With animations off it is done at once.
      if (still) expect((height('One'), height('Two')), (closed, open));
      await tester.pumpAndSettle();
      expect((height('One'), height('Two')), (closed, open));
      await tester.tap(find.text('Two'));
      await tester.pumpAndSettle();
      expect((height('One'), height('Two')), (closed, closed));
      expect(tester.takeException(), isNull);
    });
  }
}
