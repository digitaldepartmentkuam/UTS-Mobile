/// Product limits shared by bounded public reads and document downloads.
abstract final class NetworkLimits {
  static const publicOperationTimeout = Duration(seconds: 30);
  static const templateMaxBytes = 25 * 1024 * 1024;
}
