import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Secure storage service using encrypted Android Keystore / iOS Keychain
class StorageService {
  final FlutterSecureStorage _storage;

  static const String _keyToken = 'auth_token';
  static const String _keyRole = 'user_role';
  static const String _keyName = 'user_name';
  static const String _keyUserId = 'user_id';
  static const String _keyMustChangePassword = 'must_change_password';
  static const String _keyQrVerificationKey = 'qr_verification_key';

  StorageService({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(
                encryptedSharedPreferences: true,
              ),
            );

  /// Securely save active user session
  Future<void> saveSession({
    required String token,
    required String role,
    required String name,
    required int id,
    required bool mustChangePassword,
  }) async {
    await _storage.write(key: _keyToken, value: token);
    await _storage.write(key: _keyRole, value: role);
    await _storage.write(key: _keyName, value: name);
    await _storage.write(key: _keyUserId, value: id.toString());
    await _storage.write(
      key: _keyMustChangePassword,
      value: mustChangePassword ? 'true' : 'false',
    );
  }

  /// Retrieve stored JWT token
  Future<String?> getToken() async {
    return await _storage.read(key: _keyToken);
  }

  /// Retrieve stored user role
  Future<String?> getRole() async {
    return await _storage.read(key: _keyRole);
  }

  /// Retrieve stored user full name
  Future<String?> getName() async {
    return await _storage.read(key: _keyName);
  }

  /// Retrieve stored user ID
  Future<int?> getUserId() async {
    final value = await _storage.read(key: _keyUserId);
    return value != null ? int.tryParse(value) : null;
  }

  /// Retrieve flag indicating if user must update initial password
  Future<bool> getMustChangePassword() async {
    final value = await _storage.read(key: _keyMustChangePassword);
    return value == 'true';
  }

  /// Securely store the officer QR verification key (fetched during officer bootstrap)
  Future<void> saveQrVerificationKey(String key) async {
    await _storage.write(key: _keyQrVerificationKey, value: key);
  }

  /// Retrieve stored officer QR verification key
  Future<String?> getQrVerificationKey() async {
    return await _storage.read(key: _keyQrVerificationKey);
  }

  /// Clear session credentials upon logout or expiry.
  /// NOTE: Only deletes authentication credentials. Never deletes local trek/check-in records!
  Future<void> clearSession() async {
    await _storage.delete(key: _keyToken);
    await _storage.delete(key: _keyRole);
    await _storage.delete(key: _keyName);
    await _storage.delete(key: _keyUserId);
    await _storage.delete(key: _keyMustChangePassword);
    await _storage.delete(key: _keyQrVerificationKey);
  }
}
