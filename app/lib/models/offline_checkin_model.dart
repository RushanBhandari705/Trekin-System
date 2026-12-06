/// Sync lifecycle status of a locally recorded checkpoint check-in.
enum CheckinSyncStatus {
  pending,
  synced,
  failed,
}

/// Represents a checkpoint check-in recorded on an officer's device (offline or online).
class OfflineCheckin {
  final String clientRecordId;
  final int? trekId;
  final String trekCode;
  final String trekkerName;
  final int? routeId;
  final String routeName;
  final int checkpointId;
  final String checkpointName;
  final int altitudeMeters;
  final int officerId;
  final DateTime checkinTime;
  final String? remarks;
  final bool signatureVerifiedOffline;
  final CheckinSyncStatus syncStatus;
  final String? syncError;
  final DateTime? syncedAt;

  const OfflineCheckin({
    required this.clientRecordId,
    this.trekId,
    required this.trekCode,
    required this.trekkerName,
    this.routeId,
    required this.routeName,
    required this.checkpointId,
    required this.checkpointName,
    required this.altitudeMeters,
    required this.officerId,
    required this.checkinTime,
    this.remarks,
    this.signatureVerifiedOffline = false,
    this.syncStatus = CheckinSyncStatus.pending,
    this.syncError,
    this.syncedAt,
  });

  bool get isPending => syncStatus != CheckinSyncStatus.synced;

  factory OfflineCheckin.fromJson(Map<String, dynamic> json) {
    final statusStr = json['syncStatus']?.toString() ?? 'pending';
    final status = CheckinSyncStatus.values.firstWhere(
      (e) => e.name == statusStr,
      orElse: () => CheckinSyncStatus.pending,
    );

    return OfflineCheckin(
      clientRecordId: json['clientRecordId']?.toString() ?? '',
      trekId: json['trekId'] != null ? int.tryParse(json['trekId'].toString()) : null,
      trekCode: json['trekCode']?.toString() ?? '',
      trekkerName: json['trekkerName']?.toString() ?? 'Trekker',
      routeId: json['routeId'] != null ? int.tryParse(json['routeId'].toString()) : null,
      routeName: json['routeName']?.toString() ?? '',
      checkpointId: int.tryParse(json['checkpointId']?.toString() ?? '') ?? 0,
      checkpointName: json['checkpointName']?.toString() ?? '',
      altitudeMeters: int.tryParse(json['altitudeMeters']?.toString() ?? '') ?? 0,
      officerId: int.tryParse(json['officerId']?.toString() ?? '') ?? 0,
      checkinTime: DateTime.tryParse(json['checkinTime']?.toString() ?? '') ?? DateTime.now(),
      remarks: json['remarks']?.toString(),
      signatureVerifiedOffline: json['signatureVerifiedOffline'] == true,
      syncStatus: status,
      syncError: json['syncError']?.toString(),
      syncedAt: json['syncedAt'] != null
          ? DateTime.tryParse(json['syncedAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'clientRecordId': clientRecordId,
        'trekId': trekId,
        'trekCode': trekCode,
        'trekkerName': trekkerName,
        'routeId': routeId,
        'routeName': routeName,
        'checkpointId': checkpointId,
        'checkpointName': checkpointName,
        'altitudeMeters': altitudeMeters,
        'officerId': officerId,
        'checkinTime': checkinTime.toUtc().toIso8601String(),
        'remarks': remarks,
        'signatureVerifiedOffline': signatureVerifiedOffline,
        'syncStatus': syncStatus.name,
        'syncError': syncError,
        'syncedAt': syncedAt?.toUtc().toIso8601String(),
      };

  /// Minimal payload sent to `POST /checkins/sync`.
  Map<String, dynamic> toSyncPayload() => {
        'clientRecordId': clientRecordId,
        if (trekId != null && trekId! > 0) 'trekId': trekId,
        if (trekCode.isNotEmpty) 'trekCode': trekCode,
        'checkpointId': checkpointId,
        'checkinTime': checkinTime.toUtc().toIso8601String(),
        if (remarks != null && remarks!.trim().isNotEmpty) 'remarks': remarks!.trim(),
      };

  OfflineCheckin copyWith({
    int? trekId,
    CheckinSyncStatus? syncStatus,
    String? syncError,
    bool clearSyncError = false,
    DateTime? syncedAt,
  }) {
    return OfflineCheckin(
      clientRecordId: clientRecordId,
      trekId: trekId ?? this.trekId,
      trekCode: trekCode,
      trekkerName: trekkerName,
      routeId: routeId,
      routeName: routeName,
      checkpointId: checkpointId,
      checkpointName: checkpointName,
      altitudeMeters: altitudeMeters,
      officerId: officerId,
      checkinTime: checkinTime,
      remarks: remarks,
      signatureVerifiedOffline: signatureVerifiedOffline,
      syncStatus: syncStatus ?? this.syncStatus,
      syncError: clearSyncError ? null : (syncError ?? this.syncError),
      syncedAt: syncedAt ?? this.syncedAt,
    );
  }
}

/// Summary returned after running a batch sync request.
class SyncBatchSummary {
  final int total;
  final int synced;
  final int duplicates;
  final int rejected;

  const SyncBatchSummary({
    required this.total,
    required this.synced,
    required this.duplicates,
    required this.rejected,
  });
}
