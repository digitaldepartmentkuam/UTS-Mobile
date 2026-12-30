import 'package:flutter/foundation.dart';

enum DataSource { mock, api }

class DataSourceConfig {
  static const source = String.fromEnvironment(
    'DATA_SOURCE',
    defaultValue: 'mock',
  );

  static DataSource get current =>
      source == 'api' ? DataSource.api : DataSource.mock;

  /// Демо-данные только в debug-сборке и только с явным
  /// `--dart-define=DATA_SOURCE=mock`. Без параметра источник тоже `mock`,
  /// и студент увидел бы выдуманные оценки и документы.
  static bool get isExplicitDemo =>
      kDebugMode &&
      const bool.hasEnvironment('DATA_SOURCE') &&
      current == DataSource.mock;
}
