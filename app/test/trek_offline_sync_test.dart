import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:app/models/offline_checkin_model.dart';
import 'package:app/models/trek_plan_model.dart';
import 'package:app/models/trek_route_model.dart';
import 'package:app/providers/auth_provider.dart';
import 'package:app/providers/trek_provider.dart';
import 'package:app/screens/officer_home_screen.dart';
import 'package:app/screens/trekker_home_screen.dart';
import 'package:app/services/api_service.dart';
import 'package:app/services/offline_store_service.dart';
import 'package:app/services/qr_signature_service.dart';
import 'package:app/theme/app_theme.dart';

void main() {
  group('QrSignatureService offline verification', () {
    const testKey = 'demo-officer-qr-verification-key-2026';

    String buildValidQr() {
      final canonical = QrSignatureService.buildCanonicalPayload(
        trekId: 42,
        trekCode: 'TRK-A1B2C3',
        userId: 7,
        trekkerName: 'Rushan Bhandari',
        routeId: 2,
        startDate: '2026-12-10',
        expectedEndDate: '2026-12-22',
        emergencyContactName: 'Sita Bhandari',
        emergencyContactPhone: '9841223344',
      );
      final sig = QrSignatureService.computeSignature(canonical, testKey);
      return jsonEncode({
        'v': 1,
        'tid': 42,
        'tc': 'TRK-A1B2C3',
        'uid': 7,
        'tn': 'Rushan Bhandari',
        'rid': 2,
        'rn': 'Everest Base Camp',
        'sd': '2026-12-10',
        'ed': '2026-12-22',
        'ecn': 'Sita Bhandari',
        'ecp': '9841223344',
        'sig': sig,
      });
    }

    test('verifies valid signed QR payload offline', () {
      final raw = buildValidQr();
      final result = QrSignatureService.verifyQrString(raw, verificationKey: testKey);

      expect(result.status, QrVerificationStatus.valid);
      expect(result.isValid, isTrue);
      expect(result.trekId, 42);
      expect(result.trekCode, 'TRK-A1B2C3');
      expect(result.trekkerName, 'Rushan Bhandari');
      expect(result.emergencyContactPhone, '9841223344');
    });

    test('rejects tampered QR payload', () {
      final raw = jsonDecode(buildValidQr()) as Map<String, dynamic>;
      raw['ecp'] = '9800000000';
      final result = QrSignatureService.verifyQrString(
        jsonEncode(raw),
        verificationKey: testKey,
      );

      expect(result.status, QrVerificationStatus.tampered);
      expect(result.isValid, isFalse);
    });

    test('reports missingKey when officer has not bootstrapped', () {
      final result = QrSignatureService.verifyQrString(buildValidQr(), verificationKey: null);
      expect(result.status, QrVerificationStatus.missingKey);
      expect(result.isValid, isFalse);
    });

    test('reports invalidFormat for malformed input', () {
      final result = QrSignatureService.verifyQrString('not-json', verificationKey: testKey);
      expect(result.status, QrVerificationStatus.invalidFormat);
    });
  });

  group('TrekProvider offline queue and batch sync', () {
    test('records check-in offline and marks synced after batch upload', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/checkins/sync' && request.method == 'POST') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final list = body['checkins'] as List<dynamic>;
          final firstId = (list.first as Map<String, dynamic>)['clientRecordId'];
          return http.Response(
            jsonEncode({
              'message': 'Sync completed',
              'summary': {'total': 1, 'synced': 1, 'duplicates': 0, 'rejected': 0},
              'results': [
                {'clientRecordId': firstId, 'status': 'synced', 'checkinId': 101, 'trekId': 42}
              ],
            }),
            200,
          );
        }
        return http.Response('{"message": "Not found"}', 404);
      });

      final provider = TrekProvider(
        apiService: ApiService(baseUrl: 'http://localhost:3000', client: mockClient),
        offlineStore: OfflineStoreService(inMemoryOnly: true),
      );

      const checkpoint = TrekCheckpoint(
        checkpointId: 8,
        routeId: 2,
        checkpointName: 'Namche Bazaar',
        sequenceOrder: 2,
        altitudeMeters: 3440,
      );

      final recorded = await provider.recordOfflineCheckin(
        trekId: 42,
        trekCode: 'TRK-A1B2C3',
        trekkerName: 'Rushan Bhandari',
        routeId: 2,
        routeName: 'Everest Base Camp',
        checkpoint: checkpoint,
        officerId: 9,
        remarks: 'Arrived in good health',
        signatureVerifiedOffline: true,
      );

      expect(recorded.syncStatus, CheckinSyncStatus.pending);
      expect(provider.unsyncedCount, 1);

      final summary = await provider.syncPendingCheckins(token: 'mock-jwt');
      expect(summary, isNotNull);
      expect(summary!.synced, 1);
      expect(provider.unsyncedCount, 0);
      expect(provider.syncedCheckins.length, 1);
    });
  });

  testWidgets('TrekkerHomeScreen switches tabs and shows routes and plans', (tester) async {
    final store = OfflineStoreService(inMemoryOnly: true);
    await store.saveRoutes([
      const TrekRoute(
        routeId: 2,
        routeName: 'Everest Base Camp',
        region: 'Khumbu',
        difficulty: 'Challenging',
        estimatedDays: 12,
        checkpoints: [
          TrekCheckpoint(
            checkpointId: 7,
            routeId: 2,
            checkpointName: 'Lukla',
            sequenceOrder: 1,
            altitudeMeters: 2846,
          ),
        ],
      ),
    ]);
    await store.saveMyTrekPlans(0, [
      const TrekPlan(
        trekId: 1,
        userId: 0,
        trekkerName: 'Trekker',
        routeId: 2,
        routeName: 'Everest Base Camp',
        region: 'Khumbu',
        difficulty: 'Challenging',
        estimatedDays: 12,
        trekCode: 'TRK-999AAA',
        startDate: '2026-12-10',
        expectedEndDate: '2026-12-22',
        emergencyContactName: 'Sita',
        emergencyContactPhone: '9841223344',
        status: 'active',
        qrPayload: '{"v":1,"tid":1}',
      ),
    ]);

    final authProvider = AuthProvider();
    final trekProvider = TrekProvider(offlineStore: store);
    await trekProvider.loadOfflineCache(userId: 0);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<TrekProvider>.value(value: trekProvider),
        ],
        child: MaterialApp(
          theme: AppTheme.themeData,
          home: const TrekkerHomeScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('TRK-999AAA • 2026-12-10 → 2026-12-22'), findsOneWidget);

    await tester.tap(find.text('Routes'));
    await tester.pump();
    expect(find.text('Nepal Trekking Routes'), findsOneWidget);
    expect(find.text('Everest Base Camp'), findsOneWidget);
  });

  testWidgets('OfficerHomeScreen switches to Sync and Logs tabs', (tester) async {
    final authProvider = AuthProvider();
    final trekProvider = TrekProvider(offlineStore: OfflineStoreService(inMemoryOnly: true));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<TrekProvider>.value(value: trekProvider),
        ],
        child: MaterialApp(
          theme: AppTheme.themeData,
          home: const OfficerHomeScreen(),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Sync').last);
    await tester.pump();
    expect(find.text('0 Pending Check-ins'), findsOneWidget);

    await tester.tap(find.text('Logs'));
    await tester.pump();
    expect(find.text('Checkpoint Activity Logs (0)'), findsOneWidget);
  });
}
