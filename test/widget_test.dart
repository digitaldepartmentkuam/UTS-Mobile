import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_application_1/app/app.dart';
import 'package:flutter_application_1/core/providers/locale_provider.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_providers.dart';
import 'app_lock/lock_fixture.dart';

class _RussianLocaleNotifier extends LocaleNotifier {
  @override
  Locale? build() => const Locale('ru');
}

Widget _testApp() => ProviderScope(
  overrides: [
    localeProvider.overrideWith(_RussianLocaleNotifier.new),
    appLockRepositoryProvider.overrideWithValue(FakeLockRepository()),
  ],
  child: const UtsApp(),
);

void main() {
  testWidgets('UTS Mobile displays welcome screen', (
    WidgetTester tester,
  ) async {
    // Запускаем приложение в тестовом окружении.
    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();

    // Проверяем название приложения.
    expect(find.text('UTS Mobile'), findsOneWidget);

    // Проверяем наличие двух режимов.
    expect(find.text('Абитуриент'), findsOneWidget);
    expect(find.text('Студент'), findsOneWidget);
  });

  testWidgets('Applicant navigation works', (WidgetTester tester) async {
    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();

    // Нажимаем на карточку абитуриента.
    await tester.tap(find.text('Абитуриент'));

    // Дожидаемся завершения анимации перехода.
    await tester.pumpAndSettle();

    // Проверяем открывшийся экран.
    expect(find.text('Образовательные программы'), findsOneWidget);
    expect(find.text('Подача документов'), findsOneWidget);
    expect(find.text('Документы'), findsNothing);

    await tester.ensureVisible(find.text('Подача документов'));
    await tester.tap(find.text('Подача документов'));
    await tester.pumpAndSettle();

    expect(find.text('Предварительная проверка документов'), findsOneWidget);
  });
}
