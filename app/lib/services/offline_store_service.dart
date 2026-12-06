import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/offline_checkin_model.dart';
import '../models/trek_plan_model.dart';
import '../models/trek_route_model.dart';

/// Persists offline routes, trekker plans/QR passes, and the officer check-in queue on disk.
/// Keeps check-in records safely across logouts. Supports an in-memory mode for tests.
class OfflineStoreService {
  final Future<Directory> Function()? directoryProvider;
  final bool inMemoryOnly;

  // In-memory store fallback used in widget/unit tests without platform channels
  final Map<String, String> _memoryFiles = {};

  OfflineStoreService({
    this.directoryProvider,
    this.inMemoryOnly = false,
  });

  Future<String?> _readJsonFile(String filename) async {
    if (inMemoryOnly) {
      return _memoryFiles[filename];
    }
    try {
      final dir = directoryProvider != null
          ? await directoryProvider!()
          : await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$filename');
      if (!await file.exists()) return null;
      return await file.readAsString();
    } catch (_) {
      return _memoryFiles[filename];
    }
  }

  Future<void> _writeJsonFile(String filename, String content) async {
    _memoryFiles[filename] = content;
    if (inMemoryOnly) return;
    try {
      final dir = directoryProvider != null
          ? await directoryProvider!()
          : await getApplicationDocumentsDirectory();
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final file = File('${dir.path}/$filename');
      await file.writeAsString(content, flush: true);
    } catch (_) {
      // Keep in-memory fallback if platform storage is unavailable (e.g. headless tests)
    }
  }

  Future<void> saveRoutes(List<TrekRoute> routes) async {
    final encoded = jsonEncode(routes.map((r) => r.toJson()).toList());
    await _writeJsonFile('routes_cache.json', encoded);
  }

  Future<List<TrekRoute>> loadRoutes() async {
    final raw = await _readJsonFile('routes_cache.json');
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.whereType<Map<String, dynamic>>().map(TrekRoute.fromJson).toList();
  }

  Future<void> saveMyTrekPlans(int userId, List<TrekPlan> plans) async {
    final encoded = jsonEncode(plans.map((p) => p.toJson()).toList());
    await _writeJsonFile('my_treks_$userId.json', encoded);
  }

  Future<List<TrekPlan>> loadMyTrekPlans(int userId) async {
    final raw = await _readJsonFile('my_treks_$userId.json');
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.whereType<Map<String, dynamic>>().map(TrekPlan.fromJson).toList();
  }

  Future<void> saveOfficerCheckins(List<OfflineCheckin> checkins) async {
    final encoded = jsonEncode(checkins.map((c) => c.toJson()).toList());
    await _writeJsonFile('officer_checkins_queue.json', encoded);
  }

  Future<List<OfflineCheckin>> loadOfficerCheckins() async {
    final raw = await _readJsonFile('officer_checkins_queue.json');
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(OfflineCheckin.fromJson)
        .toList();
  }

  Future<void> saveSelectedCheckpointId(int? checkpointId) async {
    await _writeJsonFile(
      'officer_station.json',
      jsonEncode({'checkpointId': checkpointId}),
    );
  }

  Future<int?> loadSelectedCheckpointId() async {
    final raw = await _readJsonFile('officer_station.json');
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final id = decoded['checkpointId'];
    if (id is int) return id;
    return int.tryParse(id?.toString() ?? '');
  }
}
