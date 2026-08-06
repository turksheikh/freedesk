class ConnectionRequest {
  final String id;
  final String fromUserId;
  final String? fromUserEmail;
  final String toUserId;
  final String? toUserEmail;
  final String deviceId;
  final String? deviceName;
  final String status;
  final String? sessionId;
  final DateTime createdAt;

  ConnectionRequest({
    required this.id,
    required this.fromUserId,
    this.fromUserEmail,
    required this.toUserId,
    this.toUserEmail,
    required this.deviceId,
    this.deviceName,
    required this.status,
    this.sessionId,
    required this.createdAt,
  });

  factory ConnectionRequest.fromJson(Map<String, dynamic> json) {
    return ConnectionRequest(
      id: json['id'] ?? '',
      fromUserId: json['fromUserId'] ?? '',
      fromUserEmail: json['fromUser']?['email'],
      toUserId: json['toUserId'] ?? '',
      toUserEmail: json['toUser']?['email'],
      deviceId: json['deviceId'] ?? '',
      deviceName: json['device']?['name'],
      status: json['status'] ?? 'pending',
      sessionId: json['sessionId'],
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
    );
  }
}