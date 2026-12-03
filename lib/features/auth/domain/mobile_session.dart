class MobileSession {
  const MobileSession({
    required this.id,
    required this.deviceName,
    required this.clientType,
    required this.lastSeenAt,
    required this.isCurrent,
  });

  final String id;
  final String deviceName;
  final String clientType;
  final DateTime? lastSeenAt;
  final bool isCurrent;
}
