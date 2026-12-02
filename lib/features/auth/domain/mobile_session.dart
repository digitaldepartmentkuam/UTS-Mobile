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

  factory MobileSession.fromJson(Map<String, dynamic> json) => MobileSession(
    id: (json['sessionIdEnc'] ?? json['id'] ?? json['sessionId'] ?? '')
        .toString(),
    deviceName: (json['deviceModel'] ?? json['deviceName'] ?? 'Unknown device')
        .toString(),
    clientType: (json['clientType'] ?? '').toString(),
    lastSeenAt: DateTime.tryParse(
      (json['lastSeenAt'] ?? json['lastActivityAt'] ?? json['createdAt'] ?? '')
          .toString(),
    ),
    isCurrent: json['isCurrent'] == true || json['current'] == true,
  );
}
