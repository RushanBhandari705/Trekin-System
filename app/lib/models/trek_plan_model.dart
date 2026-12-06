/// Represents a synced checkpoint visit on a trekker's trek plan.
class TrekCheckinEntry {
  final int checkinId;
  final int checkpointId;
  final String checkpointName;
  final int sequenceOrder;
  final int altitudeMeters;
  final DateTime? checkinTime;
  final String? remarks;

  const TrekCheckinEntry({
    required this.checkinId,
    required this.checkpointId,
    required this.checkpointName,
    required this.sequenceOrder,
    required this.altitudeMeters,
    this.checkinTime,
    this.remarks,
  });

  factory TrekCheckinEntry.fromJson(Map<String, dynamic> json) {
    return TrekCheckinEntry(
      checkinId: _toInt(json['checkinId']),
      checkpointId: _toInt(json['checkpointId']),
      checkpointName: json['checkpointName']?.toString() ?? '',
      sequenceOrder: _toInt(json['sequenceOrder']),
      altitudeMeters: _toInt(json['altitudeMeters']),
      checkinTime: json['checkinTime'] != null
          ? DateTime.tryParse(json['checkinTime'].toString())
          : null,
      remarks: json['remarks']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'checkinId': checkinId,
        'checkpointId': checkpointId,
        'checkpointName': checkpointName,
        'sequenceOrder': sequenceOrder,
        'altitudeMeters': altitudeMeters,
        'checkinTime': checkinTime?.toIso8601String(),
        'remarks': remarks,
      };
}

/// Represents a trekker's registered trek plan and its offline-verifiable QR payload.
class TrekPlan {
  final int trekId;
  final int userId;
  final String trekkerName;
  final int routeId;
  final String routeName;
  final String region;
  final String difficulty;
  final int estimatedDays;
  final String trekCode;
  final String startDate;
  final String expectedEndDate;
  final String emergencyContactName;
  final String emergencyContactPhone;
  final String status;
  final String qrPayload;
  final List<TrekCheckinEntry> checkins;

  const TrekPlan({
    required this.trekId,
    required this.userId,
    required this.trekkerName,
    required this.routeId,
    required this.routeName,
    required this.region,
    required this.difficulty,
    required this.estimatedDays,
    required this.trekCode,
    required this.startDate,
    required this.expectedEndDate,
    required this.emergencyContactName,
    required this.emergencyContactPhone,
    required this.status,
    required this.qrPayload,
    this.checkins = const [],
  });

  bool get isActive => status == 'active';

  factory TrekPlan.fromJson(Map<String, dynamic> json) {
    final rawCheckins = json['checkins'] as List<dynamic>? ?? const [];
    return TrekPlan(
      trekId: _toInt(json['trekId']),
      userId: _toInt(json['userId']),
      trekkerName: json['trekkerName']?.toString() ?? '',
      routeId: _toInt(json['routeId']),
      routeName: json['routeName']?.toString() ?? '',
      region: json['region']?.toString() ?? '',
      difficulty: json['difficulty']?.toString() ?? '',
      estimatedDays: _toInt(json['estimatedDays']),
      trekCode: json['trekCode']?.toString() ?? '',
      startDate: json['startDate']?.toString() ?? '',
      expectedEndDate: json['expectedEndDate']?.toString() ?? '',
      emergencyContactName: json['emergencyContactName']?.toString() ?? '',
      emergencyContactPhone: json['emergencyContactPhone']?.toString() ?? '',
      status: json['status']?.toString() ?? 'active',
      qrPayload: json['qrPayload']?.toString() ?? '',
      checkins: rawCheckins
          .whereType<Map<String, dynamic>>()
          .map(TrekCheckinEntry.fromJson)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'trekId': trekId,
        'userId': userId,
        'trekkerName': trekkerName,
        'routeId': routeId,
        'routeName': routeName,
        'region': region,
        'difficulty': difficulty,
        'estimatedDays': estimatedDays,
        'trekCode': trekCode,
        'startDate': startDate,
        'expectedEndDate': expectedEndDate,
        'emergencyContactName': emergencyContactName,
        'emergencyContactPhone': emergencyContactPhone,
        'status': status,
        'qrPayload': qrPayload,
        'checkins': checkins.map((c) => c.toJson()).toList(),
      };

  TrekPlan copyWith({String? status}) {
    return TrekPlan(
      trekId: trekId,
      userId: userId,
      trekkerName: trekkerName,
      routeId: routeId,
      routeName: routeName,
      region: region,
      difficulty: difficulty,
      estimatedDays: estimatedDays,
      trekCode: trekCode,
      startDate: startDate,
      expectedEndDate: expectedEndDate,
      emergencyContactName: emergencyContactName,
      emergencyContactPhone: emergencyContactPhone,
      status: status ?? this.status,
      qrPayload: qrPayload,
      checkins: checkins,
    );
  }
}

int _toInt(dynamic value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
