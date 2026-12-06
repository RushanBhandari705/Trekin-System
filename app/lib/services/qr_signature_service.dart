import 'dart:convert';
import 'package:crypto/crypto.dart';

enum QrVerificationStatus {
  valid,
  tampered,
  missingKey,
  invalidFormat,
}

/// Parsed and cryptographically evaluated trek QR payload.
class QrVerificationResult {
  final QrVerificationStatus status;
  final int? trekId;
  final String? trekCode;
  final int? userId;
  final String? trekkerName;
  final int? routeId;
  final String? routeName;
  final String? startDate;
  final String? expectedEndDate;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final String? errorMessage;

  const QrVerificationResult({
    required this.status,
    this.trekId,
    this.trekCode,
    this.userId,
    this.trekkerName,
    this.routeId,
    this.routeName,
    this.startDate,
    this.expectedEndDate,
    this.emergencyContactName,
    this.emergencyContactPhone,
    this.errorMessage,
  });

  bool get isValid => status == QrVerificationStatus.valid;
}

/// Verifies HMAC-SHA256 signatures on trekker QR payloads 100% offline.
class QrSignatureService {
  static String buildCanonicalPayload({
    required int trekId,
    required String trekCode,
    required int userId,
    required String trekkerName,
    required int routeId,
    required String startDate,
    required String expectedEndDate,
    required String emergencyContactName,
    required String emergencyContactPhone,
  }) {
    return [
      'v1',
      trekId,
      trekCode,
      userId,
      trekkerName,
      routeId,
      startDate,
      expectedEndDate,
      emergencyContactName,
      emergencyContactPhone,
    ].join('|');
  }

  static String computeSignature(String canonicalPayload, String verificationKey) {
    final keyBytes = utf8.encode(verificationKey);
    final msgBytes = utf8.encode(canonicalPayload);
    final hmac = Hmac(sha256, keyBytes);
    return hmac.convert(msgBytes).toString();
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  /// Parse and verify a scanned/pasted QR JSON string using the cached officer key.
  static QrVerificationResult verifyQrString(
    String rawQr, {
    required String? verificationKey,
  }) {
    try {
      final decoded = jsonDecode(rawQr.trim());
      if (decoded is! Map<String, dynamic>) {
        return const QrVerificationResult(
          status: QrVerificationStatus.invalidFormat,
          errorMessage: 'QR payload is not a valid JSON object.',
        );
      }

      if (decoded['v'] != 1 || decoded['sig'] is! String) {
        return const QrVerificationResult(
          status: QrVerificationStatus.invalidFormat,
          errorMessage: 'Unsupported or incomplete Trek QR format.',
        );
      }

      final trekId = _toInt(decoded['tid']);
      final userId = _toInt(decoded['uid']);
      final routeId = _toInt(decoded['rid']);
      final trekCode = decoded['tc']?.toString() ?? '';
      final trekkerName = decoded['tn']?.toString() ?? '';
      final routeName = decoded['rn']?.toString() ?? '';
      final startDate = decoded['sd']?.toString() ?? '';
      final expectedEndDate = decoded['ed']?.toString() ?? '';
      final emergencyContactName = decoded['ecn']?.toString() ?? '';
      final emergencyContactPhone = decoded['ecp']?.toString() ?? '';
      final providedSig = decoded['sig'] as String;

      if (trekId <= 0 || trekCode.isEmpty || routeId <= 0) {
        return const QrVerificationResult(
          status: QrVerificationStatus.invalidFormat,
          errorMessage: 'QR code is missing required trek fields.',
        );
      }

      if (verificationKey == null || verificationKey.isEmpty) {
        return QrVerificationResult(
          status: QrVerificationStatus.missingKey,
          trekId: trekId,
          trekCode: trekCode,
          userId: userId,
          trekkerName: trekkerName,
          routeId: routeId,
          routeName: routeName,
          startDate: startDate,
          expectedEndDate: expectedEndDate,
          emergencyContactName: emergencyContactName,
          emergencyContactPhone: emergencyContactPhone,
          errorMessage: 'Offline verification key not cached yet. Tap Sync once while online.',
        );
      }

      final canonical = buildCanonicalPayload(
        trekId: trekId,
        trekCode: trekCode,
        userId: userId,
        trekkerName: trekkerName,
        routeId: routeId,
        startDate: startDate,
        expectedEndDate: expectedEndDate,
        emergencyContactName: emergencyContactName,
        emergencyContactPhone: emergencyContactPhone,
      );

      final expectedSig = computeSignature(canonical, verificationKey);
      if (!_constantTimeEquals(providedSig, expectedSig)) {
        return QrVerificationResult(
          status: QrVerificationStatus.tampered,
          trekId: trekId,
          trekCode: trekCode,
          userId: userId,
          trekkerName: trekkerName,
          routeId: routeId,
          routeName: routeName,
          startDate: startDate,
          expectedEndDate: expectedEndDate,
          emergencyContactName: emergencyContactName,
          emergencyContactPhone: emergencyContactPhone,
          errorMessage: 'Invalid QR signature! Payload may be forged or tampered with.',
        );
      }

      return QrVerificationResult(
        status: QrVerificationStatus.valid,
        trekId: trekId,
        trekCode: trekCode,
        userId: userId,
        trekkerName: trekkerName,
        routeId: routeId,
        routeName: routeName,
        startDate: startDate,
        expectedEndDate: expectedEndDate,
        emergencyContactName: emergencyContactName,
        emergencyContactPhone: emergencyContactPhone,
      );
    } catch (_) {
      return const QrVerificationResult(
        status: QrVerificationStatus.invalidFormat,
        errorMessage: 'Could not parse QR code data.',
      );
    }
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
