class Device {
  final String id;
  final String name;
  final String rustdeskId;
  final String status;
  final String accessPermission;
  final String? ownerEmail;
  final String? os;
  final String? hostname;
  final DateTime lastSeen;

  Device({
    required this.id,
    required this.name,
    required this.rustdeskId,
    required this.status,
    required this.accessPermission,
    this.ownerEmail,
    this.os,
    this.hostname,
    required this.lastSeen,
  });

  factory Device.fromJson(Map<String, dynamic> json) {
    return Device(
      id: json['id'] ?? '',
      name: json['name'] ?? 'Unknown',
      rustdeskId: json['rustdeskId'] ?? '',
      status: json['status'] ?? 'offline',
      accessPermission: json['accessPermission'] ?? 'view',
      ownerEmail: json['ownerEmail'],
      os: json['os'],
      hostname: json['hostname'],
      lastSeen: DateTime.tryParse(json['lastSeen'] ?? '') ?? DateTime.now(),
    );
  }

  bool get canConnect => accessPermission == 'connect';
  bool get isOnline => status == 'online';
}