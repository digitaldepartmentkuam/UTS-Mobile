
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/app/app.dart';

void main() {
  testWidgets(
    'UTS Mobile displays welcome screen',
    (WidgetTester tester) async {
      // Запускаем приложение в тестовом окружении.
      await tester.pumpWidget(const UtsApp());

      // Проверяем название приложения.
      expect(find.text('UTS Mobile'), findsOneWidget);

      // Проверяем наличие двух режимов.
      expect(find.text('Абитуриент'), findsOneWidget);
      expect(find.text('Студент'), findsOneWidget);
    },
  );

  testWidgets(
    'Applicant navigation works',
    (WidgetTester tester) async {
      await tester.pumpWidget(const UtsApp());

      // Нажимаем на карточку абитуриента.
      await tester.tap(find.text('Абитуриент'));

      // Дожидаемся завершения анимации перехода.
      await tester.pumpAndSettle();

      // Проверяем открывшийся экран.
      expect(
        find.text('Образовательные программы'),
        findsOneWidget,
      );
    },
  );
}
