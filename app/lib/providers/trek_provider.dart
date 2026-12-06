import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/api_exception.dart';
import '../models/offline_checkin_model.dart';
import '../models/trek_plan_model.dart';
import '../models/trek_route_model.dart';
import '../services/api_service.dart';
import '../services/offline_store_service.dart';
import '../services/qr_signature_service.dart';
import '../services/storage_service.dart';

/// Central state manager for routes, trek plans, offline QR verification, and batch check-in sync.
class TrekProvider extends ChangeNotifier {
  final ApiService _apiService;
  final OfflineStoreService _offlineStore;
  final StorageService _storageService;

  List<TrekRoute> _routes = [];
  List<TrekPlan> _myPlans = [];
  List<OfflineCheckin> _localCheckins = [];
  int? _selectedCheckpointId;
  String? _qrVerificationKey;

  bool _isLoadingRoutes = false;
  bool _isLoadingPlans = false;
  bool _isCreatingPlan = false;
  bool _isSyncing = false;
  bool _isOfflineFallback = false;
  String? _errorMessage;
  SyncBatchSummary? _lastSyncSummary;

  TrekProvider({
    ApiService? apiService,
    OfflineStoreService? offlineStore,
    StorageService? storageService,
  })  : _apiService = apiService ?? ApiService(),
        _offlineStore = offlineStore ?? OfflineStoreService(),
        _storageService = storageService ?? StorageService();

  List<TrekRoute> get routes => _routes;
  List<TrekPlan> get myPlans => _myPlans;
  List<OfflineCheckin> get localCheckins => _localCheckins;
  int? get selectedCheckpointId => _selectedCheckpointId;
  bool get hasQrVerificationKey => _qrVerificationKey != null && _qrVerificationKey!.isNotEmpty;

  bool get isLoadingRoutes => _isLoadingRoutes;
  bool get isLoadingPlans => _isLoadingPlans;
  bool get isCreatingPlan => _isCreatingPlan;
  bool get isSyncing => _isSyncing;
  bool get isOfflineFallback => _isOfflineFallback;
  String? get errorMessage => _errorMessage;
  SyncBatchSummary? get lastSyncSummary => _lastSyncSummary;

  List<OfflineCheckin> get pendingCheckins =>
      _localCheckins.where((c) => c.syncStatus != CheckinSyncStatus.synced).toList();

  List<OfflineCheckin> get syncedCheckins =>
      _localCheckins.where((c) => c.syncStatus == CheckinSyncStatus.synced).toList();

  int get unsyncedCount => pendingCheckins.length;

  TrekCheckpoint? get selectedCheckpoint {
    if (_selectedCheckpointId == null) return null;
    for (final route in _routes) {
      for (final cp in route.checkpoints) {
        if (cp.checkpointId == _selectedCheckpointId) return cp;
      }
    }
    return null;
  }

  TrekRoute? get selectedCheckpointRoute {
    final cp = selectedCheckpoint;
    if (cp == null) return null;
    for (final route in _routes) {
      if (route.routeId == cp.routeId) return route;
    }
    return null;
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Load cached routes, plans, station selection, and offline check-in queue immediately.
  Future<void> loadOfflineCache({int? userId}) async {
    _routes = await _offlineStore.loadRoutes();
    _localCheckins = await _offlineStore.loadOfficerCheckins();
    _selectedCheckpointId = await _offlineStore.loadSelectedCheckpointId();
    if (!_offlineStore.inMemoryOnly) {
      try {
        _qrVerificationKey = await _storageService.getQrVerificationKey();
      } catch (_) {
        // Ignore secure storage error in headless widget tests
      }
    }
    if (userId != null) {
      _myPlans = await _offlineStore.loadMyTrekPlans(userId);
    }
    notifyListeners();
  }

  /// Fetch routes from API and cache locally; falls back cleanly to local cache when offline.
  Future<void> fetchRoutes({required String? token}) async {
    _isLoadingRoutes = true;
    notifyListeners();

    try {
      if (token != null && token.isNotEmpty) {
        final data = await _apiService.getRoutes(token);
        final rawRoutes = data['routes'] as List<dynamic>? ?? const [];
        _routes = rawRoutes
            .whereType<Map<String, dynamic>>()
            .map(TrekRoute.fromJson)
            .toList();
        await _offlineStore.saveRoutes(_routes);
        _isOfflineFallback = false;
      }
    } on ApiException {
      _routes = await _offlineStore.loadRoutes();
      _isOfflineFallback = true;
    } catch (_) {
      _routes = await _offlineStore.loadRoutes();
      _isOfflineFallback = true;
    } finally {
      _isLoadingRoutes = false;
      notifyListeners();
    }
  }

  /// Fetch trekker's own plans from API and cache locally for offline QR display.
  Future<void> fetchMyTrekPlans({required String? token, required int? userId}) async {
    _isLoadingPlans = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (token != null && token.isNotEmpty) {
        final data = await _apiService.getMyTrekPlans(token);
        final rawTreks = data['treks'] as List<dynamic>? ?? const [];
        _myPlans = rawTreks
            .whereType<Map<String, dynamic>>()
            .map(TrekPlan.fromJson)
            .toList();
        if (userId != null) {
          await _offlineStore.saveMyTrekPlans(userId, _myPlans);
        }
        _isOfflineFallback = false;
      }
    } on ApiException catch (e) {
      if (userId != null) {
        _myPlans = await _offlineStore.loadMyTrekPlans(userId);
      }
      _isOfflineFallback = true;
      if (e.statusCode != null) {
        _errorMessage = e.message;
      }
    } catch (_) {
      if (userId != null) {
        _myPlans = await _offlineStore.loadMyTrekPlans(userId);
      }
      _isOfflineFallback = true;
    } finally {
      _isLoadingPlans = false;
      notifyListeners();
    }
  }

  /// Create a new trek plan online and persist it into the local offline cache.
  Future<TrekPlan?> createTrekPlan({
    required String? token,
    required int? userId,
    required int routeId,
    required String startDate,
    required String expectedEndDate,
    required String emergencyContactName,
    required String emergencyContactPhone,
  }) async {
    if (token == null || token.isEmpty) {
      _errorMessage = 'Please log in online to register a new trek plan.';
      notifyListeners();
      return null;
    }

    _isCreatingPlan = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await _apiService.createTrekPlan(
        token: token,
        routeId: routeId,
        startDate: startDate,
        expectedEndDate: expectedEndDate,
        emergencyContactName: emergencyContactName,
        emergencyContactPhone: emergencyContactPhone,
      );
      final trek = TrekPlan.fromJson(data['trek'] as Map<String, dynamic>);
      _myPlans = [trek, ..._myPlans];
      if (userId != null) {
        await _offlineStore.saveMyTrekPlans(userId, _myPlans);
      }
      _isCreatingPlan = false;
      notifyListeners();
      return trek;
    } on ApiException catch (e) {
      _errorMessage = e.fieldErrors?.values.firstOrNull ?? e.message;
      _isCreatingPlan = false;
      notifyListeners();
      return null;
    } catch (_) {
      _errorMessage = 'Could not create trek plan. Check your network connection.';
      _isCreatingPlan = false;
      notifyListeners();
      return null;
    }
  }

  /// Cancel an active trek plan.
  Future<bool> cancelTrekPlan({
    required String? token,
    required int? userId,
    required int trekId,
  }) async {
    if (token == null || token.isEmpty) return false;
    try {
      await _apiService.cancelTrekPlan(token, trekId);
      _myPlans = _myPlans
          .map((p) => p.trekId == trekId ? p.copyWith(status: 'cancelled') : p)
          .toList();
      if (userId != null) {
        await _offlineStore.saveMyTrekPlans(userId, _myPlans);
      }
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Cannot cancel trek plan while offline.';
      notifyListeners();
      return false;
    }
  }

  /// Officer bootstrap: fetches routes, QR verification key, and recent server logs.
  Future<void> bootstrapOfficer({required String? token}) async {
    await loadOfflineCache();
    if (token == null || token.isEmpty) return;

    _isLoadingRoutes = true;
    notifyListeners();

    try {
      final data = await _apiService.getOfficerBootstrap(token);
      final key = data['qrVerificationKey']?.toString();
      if (key != null && key.isNotEmpty) {
        _qrVerificationKey = key;
        await _storageService.saveQrVerificationKey(key);
      }

      final rawRoutes = data['routes'] as List<dynamic>? ?? const [];
      _routes = rawRoutes
          .whereType<Map<String, dynamic>>()
          .map(TrekRoute.fromJson)
          .toList();
      await _offlineStore.saveRoutes(_routes);

      // Merge recent server logs with local pending queue without losing unsynced items
      final rawRecent = data['recentCheckins'] as List<dynamic>? ?? const [];
      final serverLogs = rawRecent.whereType<Map<String, dynamic>>().map((item) {
        return OfflineCheckin(
          clientRecordId: item['clientRecordId']?.toString() ?? '',
          trekId: int.tryParse(item['trekId']?.toString() ?? ''),
          trekCode: item['trekCode']?.toString() ?? '',
          trekkerName: item['trekkerName']?.toString() ?? 'Trekker',
          routeName: item['routeName']?.toString() ?? '',
          checkpointId: int.tryParse(item['checkpointId']?.toString() ?? '') ?? 0,
          checkpointName: item['checkpointName']?.toString() ?? '',
          altitudeMeters: int.tryParse(item['altitudeMeters']?.toString() ?? '') ?? 0,
          officerId: int.tryParse(item['officerId']?.toString() ?? '') ?? 0,
          checkinTime: DateTime.tryParse(item['checkinTime']?.toString() ?? '') ?? DateTime.now(),
          remarks: item['remarks']?.toString(),
          signatureVerifiedOffline: true,
          syncStatus: CheckinSyncStatus.synced,
          syncedAt: item['syncedAt'] != null
              ? DateTime.tryParse(item['syncedAt'].toString())
              : null,
        );
      }).toList();

      final pendingOnly = _localCheckins
          .where((c) => c.syncStatus != CheckinSyncStatus.synced)
          .toList();
      final pendingIds = pendingOnly.map((e) => e.clientRecordId).toSet();
      final merged = [
        ...pendingOnly,
        ...serverLogs.where((s) => !pendingIds.contains(s.clientRecordId)),
      ];
      _localCheckins = merged;
      await _offlineStore.saveOfficerCheckins(_localCheckins);
      _isOfflineFallback = false;
    } catch (_) {
      _isOfflineFallback = true;
    } finally {
      _isLoadingRoutes = false;
      notifyListeners();
    }
  }

  /// Persist the officer's selected active checkpoint station.
  Future<void> selectCheckpoint(int checkpointId) async {
    _selectedCheckpointId = checkpointId;
    await _offlineStore.saveSelectedCheckpointId(checkpointId);
    notifyListeners();
  }

  /// Verify a scanned/pasted trek QR payload locally using the cached HMAC key.
  QrVerificationResult verifyQrOffline(String rawQr) {
    return QrSignatureService.verifyQrString(
      rawQr,
      verificationKey: _qrVerificationKey,
    );
  }

  /// Online fallback lookup by manual trek code when QR cannot be scanned.
  Future<TrekPlan?> lookupTrekOnline({
    required String? token,
    required String trekCode,
  }) async {
    if (token == null || token.isEmpty) return null;
    try {
      final data = await _apiService.lookupTrekByCode(token, trekCode);
      if (data['trek'] is Map<String, dynamic>) {
        return TrekPlan.fromJson(data['trek'] as Map<String, dynamic>);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Record a check-in locally into the offline queue (works 100% offline).
  Future<OfflineCheckin> recordOfflineCheckin({
    required int? trekId,
    required String trekCode,
    required String trekkerName,
    required int? routeId,
    required String routeName,
    required TrekCheckpoint checkpoint,
    required int officerId,
    String? remarks,
    bool signatureVerifiedOffline = false,
  }) async {
    final entry = OfflineCheckin(
      clientRecordId: _generateClientRecordId(),
      trekId: trekId,
      trekCode: trekCode.trim().toUpperCase(),
      trekkerName: trekkerName,
      routeId: routeId,
      routeName: routeName,
      checkpointId: checkpoint.checkpointId,
      checkpointName: checkpoint.checkpointName,
      altitudeMeters: checkpoint.altitudeMeters,
      officerId: officerId,
      checkinTime: DateTime.now().toUtc(),
      remarks: remarks?.trim().isEmpty == true ? null : remarks?.trim(),
      signatureVerifiedOffline: signatureVerifiedOffline,
      syncStatus: CheckinSyncStatus.pending,
    );

    _localCheckins = [entry, ..._localCheckins];
    await _offlineStore.saveOfficerCheckins(_localCheckins);
    notifyListeners();
    return entry;
  }

  /// Batch sync all pending/failed check-in records to `POST /checkins/sync`.
  Future<SyncBatchSummary?> syncPendingCheckins({required String? token}) async {
    final toSync = pendingCheckins;
    if (toSync.isEmpty) {
      return const SyncBatchSummary(total: 0, synced: 0, duplicates: 0, rejected: 0);
    }

    if (token == null || token.isEmpty) {
      _errorMessage = 'Authentication token missing. Please log in again.';
      notifyListeners();
      return null;
    }

    _isSyncing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final payload = toSync.map((c) => c.toSyncPayload()).toList();
      final data = await _apiService.syncCheckins(token: token, checkins: payload);

      final summaryMap = data['summary'] as Map<String, dynamic>? ?? const {};
      final resultsList = data['results'] as List<dynamic>? ?? const [];

      final resultById = <String, Map<String, dynamic>>{};
      for (final r in resultsList) {
        if (r is Map<String, dynamic> && r['clientRecordId'] != null) {
          resultById[r['clientRecordId'].toString()] = r;
        }
      }

      _localCheckins = _localCheckins.map((item) {
        final res = resultById[item.clientRecordId];
        if (res == null) return item;
        final status = res['status']?.toString();
        if (status == 'synced' || status == 'duplicate') {
          return item.copyWith(
            trekId: res['trekId'] != null ? int.tryParse(res['trekId'].toString()) : item.trekId,
            syncStatus: CheckinSyncStatus.synced,
            clearSyncError: true,
            syncedAt: DateTime.now().toUtc(),
          );
        } else {
          return item.copyWith(
            syncStatus: CheckinSyncStatus.failed,
            syncError: res['reason']?.toString() ?? 'Rejected by server',
          );
        }
      }).toList();

      await _offlineStore.saveOfficerCheckins(_localCheckins);

      final summary = SyncBatchSummary(
        total: _toInt(summaryMap['total']),
        synced: _toInt(summaryMap['synced']),
        duplicates: _toInt(summaryMap['duplicates']),
        rejected: _toInt(summaryMap['rejected']),
      );
      _lastSyncSummary = summary;
      _isOfflineFallback = false;
      _isSyncing = false;
      notifyListeners();
      return summary;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isOfflineFallback = true;
      _isSyncing = false;
      notifyListeners();
      return null;
    } catch (_) {
      _errorMessage = 'Still offline. Records remain safely stored on this device.';
      _isOfflineFallback = true;
      _isSyncing = false;
      notifyListeners();
      return null;
    }
  }

  String _generateClientRecordId() {
    final rng = Random.secure();
    final bytes = List<int>.generate(12, (_) => rng.nextInt(256));
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return 'chk-${DateTime.now().millisecondsSinceEpoch}-$hex';
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
