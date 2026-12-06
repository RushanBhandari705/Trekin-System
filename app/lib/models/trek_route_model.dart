/// Represents an individual checkpoint station along a trekking route.
class TrekCheckpoint {
  final int checkpointId;
  final int routeId;
  final String checkpointName;
  final int sequenceOrder;
  final int altitudeMeters;

  const TrekCheckpoint({
    required this.checkpointId,
    required this.routeId,
    required this.checkpointName,
    required this.sequenceOrder,
    required this.altitudeMeters,
  });

  factory TrekCheckpoint.fromJson(Map<String, dynamic> json) {
    return TrekCheckpoint(
      checkpointId: _toInt(json['checkpointId']),
      routeId: _toInt(json['routeId']),
      checkpointName: json['checkpointName']?.toString() ?? '',
      sequenceOrder: _toInt(json['sequenceOrder']),
      altitudeMeters: _toInt(json['altitudeMeters']),
    );
  }

  Map<String, dynamic> toJson() => {
        'checkpointId': checkpointId,
        'routeId': routeId,
        'checkpointName': checkpointName,
        'sequenceOrder': sequenceOrder,
        'altitudeMeters': altitudeMeters,
      };
}

/// Represents a Nepal trekking corridor and its ordered checkpoints.
class TrekRoute {
  final int routeId;
  final String routeName;
  final String region;
  final String difficulty;
  final int estimatedDays;
  final List<TrekCheckpoint> checkpoints;

  const TrekRoute({
    required this.routeId,
    required this.routeName,
    required this.region,
    required this.difficulty,
    required this.estimatedDays,
    required this.checkpoints,
  });

  factory TrekRoute.fromJson(Map<String, dynamic> json) {
    final rawCheckpoints = json['checkpoints'] as List<dynamic>? ?? const [];
    return TrekRoute(
      routeId: _toInt(json['routeId']),
      routeName: json['routeName']?.toString() ?? '',
      region: json['region']?.toString() ?? '',
      difficulty: json['difficulty']?.toString() ?? '',
      estimatedDays: _toInt(json['estimatedDays']),
      checkpoints: rawCheckpoints
          .whereType<Map<String, dynamic>>()
          .map(TrekCheckpoint.fromJson)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'routeId': routeId,
        'routeName': routeName,
        'region': region,
        'difficulty': difficulty,
        'estimatedDays': estimatedDays,
        'checkpoints': checkpoints.map((c) => c.toJson()).toList(),
      };
}

int _toInt(dynamic value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
