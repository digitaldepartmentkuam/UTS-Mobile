import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/locale_provider.dart';
import '../data/api_person_card_repository.dart';
import '../domain/person_card.dart';

/// Код языка для подписей справочников.
String cardLanguageCode(BuildContext context, WidgetRef ref) =>
    ref.watch(localeProvider)?.languageCode ??
    Localizations.localeOf(context).languageCode;

/// Текст отказа сервера для пользователя.
String cardFailureText(PersonCardFailure failure) => switch (failure.type) {
  PersonCardFailureType.locked =>
    'Эти данные уже проверены учебным отделом и не меняются. Сообщите об ошибке на экране.',
  PersonCardFailureType.iinInvalid => 'ИИН не настоящий: проверьте цифры.',
  PersonCardFailureType.iinMismatch =>
    'ИИН не сходится с ${failure.differs.map((f) => f == 'sex' ? 'полом' : 'датой рождения').join(' и ')}. Проверьте дату рождения и пол.',
  PersonCardFailureType.iinTaken =>
    'Этот ИИН уже указан в другой проверенной анкете.',
  PersonCardFailureType.invalid =>
    failure.fields.isEmpty
        ? 'Проверьте заполнение полей.'
        : 'Проверьте поля: ${failure.fields.keys.map((key) => cardFieldLabels[key.split(RegExp(r'[\[.]')).first] ?? key).toSet().join(', ')}.',
  PersonCardFailureType.tooManyNotes =>
    'Уже отправлено три обращения. Дождитесь ответа учебного отдела.',
  PersonCardFailureType.dataKeyUnavailable =>
    'Личные данные сейчас нельзя сохранить: на сервере не настроен ключ данных.',
  PersonCardFailureType.forbidden => 'Недостаточно прав для этого действия.',
  PersonCardFailureType.unauthorized => 'Сессия истекла. Войдите снова.',
  PersonCardFailureType.timeout => 'Сервер не ответил вовремя. Попробуйте ещё раз.',
  PersonCardFailureType.connection => 'Нет соединения с сервером.',
  _ => 'Не удалось сохранить. Попробуйте ещё раз.',
};
