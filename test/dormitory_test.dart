import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/admissions/dormitory/application/dormitory_providers.dart';
import 'package:flutter_application_1/features/admissions/dormitory/data/api_dormitory_repository.dart';
import 'package:flutter_application_1/features/admissions/dormitory/domain/dormitory_building.dart';
import 'package:flutter_application_1/features/admissions/dormitory/presentation/dormitory_screen.dart';

import 'helpers/localized_app.dart';

Map<String, Object?> _building(
  String name,
  List<(String, int, int)> categories,
) => {
  'name': name,
  'address': 'ул. Тестовая, 1',
  'totalPlaces': categories.fold<int>(0, (s, c) => s + c.$2),
  'freePlaces': categories.fold<int>(0, (s, c) => s + c.$3),
  'categories': [
    for (final c in categories)
      {'category': c.$1, 'totalPlaces': c.$2, 'freePlaces': c.$3},
  ],
};

void main() {
  group('decodeDormitoryBuilding', () {
    test('reads the summary of one building', () {
      final b = decodeDormitoryBuilding(
        _building('Корпус №1', [('Men', 40, 12), ('Women', 20, 5)]),
      );
      expect(b.name, 'Корпус №1');
      expect(b.totalPlaces, 60);
      expect(b.freePlaces, 17);
      expect(b.freeIn(DormitoryCategory.men), 12);
      expect(b.freeIn(DormitoryCategory.women), 5);
      expect(b.has(DormitoryCategory.international), isFalse);
    });

    test('skips an unknown category but keeps the totals', () {
      final json = _building('A', [('Men', 10, 3)])
        ..['totalPlaces'] = 14
        ..['freePlaces'] = 4;
      (json['categories'] as List).add({
        'category': 'Family',
        'totalPlaces': 4,
        'freePlaces': 1,
      });
      final b = decodeDormitoryBuilding(json);
      expect(b.categories, hasLength(1));
      expect(b.freePlaces, 4);
    });

    test('refuses more free places than places', () {
      expect(
        () => decodeDormitoryBuilding(_building('A', [('Men', 2, 3)])),
        throwsFormatException,
      );
    });

    test('refuses a negative or missing count', () {
      final json = _building('A', [('Men', 2, 1)])..remove('freePlaces');
      expect(() => decodeDormitoryBuilding(json), throwsFormatException);
    });
  });

  testWidgets('shows free men/women places and active buildings', (
    tester,
  ) async {
    final buildings = [
      decodeDormitoryBuilding(_building('Корпус №1', [('Men', 40, 12)])),
      decodeDormitoryBuilding(
        _building('Корпус №2', [('Women', 30, 7), ('Men', 10, 3)]),
      ),
    ];
    final container = ProviderContainer(
      overrides: [
        dormitoryBuildingsProvider.overrideWith((ref) async => buildings),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      localizedTestApp(
        container: container,
        locale: const Locale('ru'),
        home: const DormitoryScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const Key('dormitory-free-men')),
        matching: find.text('15'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('dormitory-free-women')),
        matching: find.text('7'),
      ),
      findsOneWidget,
    );
    expect(find.text('Корпус №1'), findsOneWidget);
    expect(find.text('Корпус №2'), findsOneWidget);
    expect(find.textContaining('Мужской корпус'), findsOneWidget);
  });

  testWidgets('a failed load offers a retry', (tester) async {
    final container = ProviderContainer(
      overrides: [
        dormitoryBuildingsProvider.overrideWith(
          (ref) async => throw const DormitoryFailure('network'),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      localizedTestApp(
        container: container,
        locale: const Locale('ru'),
        home: const DormitoryScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Не удалось загрузить данные'), findsOneWidget);
  });
}
