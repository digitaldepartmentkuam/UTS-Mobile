enum DataSource { mock, api }

class DataSourceConfig {
  static const source = String.fromEnvironment(
    'DATA_SOURCE',
    defaultValue: 'mock',
  );

  static DataSource get current =>
      source == 'api' ? DataSource.api : DataSource.mock;
}
