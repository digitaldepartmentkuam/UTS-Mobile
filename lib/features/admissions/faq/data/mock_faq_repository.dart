import 'package:flutter_application_1/features/admissions/faq/domain/faq_item.dart';

class MockFaqRepository {
  Future<List<FaqItem>> getQuestions() async {
    return const [
      FaqItem(
        id: 'admission_1',
        category: FaqCategory.admission,
        question: 'Как поступить в университет?',
        answer:
            'Выберите образовательную программу, изучите '
            'требования и подготовьте необходимые документы. '
            'Актуальный порядок поступления уточняйте '
            'в приёмной комиссии.',
      ),
      FaqItem(
        id: 'documents_1',
        category: FaqCategory.documents,
        question: 'Какие документы нужны для поступления?',
        answer:
            'Перечень зависит от уровня образования. '
            'Официальные PDF доступны в разделе '
            '«Подача документов».',
      ),
      FaqItem(
        id: 'documents_2',
        category: FaqCategory.documents,
        question: 'Можно ли отправить документы через приложение?',
        answer:
            'Пока доступен только демонстрационный режим '
            'предварительной проверки документов. '
            'Настоящая отправка ещё не подключена.',
      ),
      FaqItem(
        id: 'testing_1',
        category: FaqCategory.testing,
        question: 'Какой проходной балл ЕНТ?',
        answer:
            'Проходные пороги зависят от образовательной '
            'программы и действующих правил приёма. '
            'Уточняйте актуальные значения '
            'в приёмной комиссии.',
      ),
      FaqItem(
        id: 'tuition_1',
        category: FaqCategory.tuition,
        question: 'Сколько стоит обучение?',
        answer:
            'Стоимость зависит от образовательной '
            'программы и учебного года. '
            'Сейчас в приложении отображаются '
            'демонстрационные цены.',
      ),
    ];
  }
}
