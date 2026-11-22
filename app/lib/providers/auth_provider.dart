import 'package:flutter/foundation.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import '../models/api_exception.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';

/// Authentication state representing session readiness
enum AuthStatus {
  unknown,
  loggedOut,
  loggedIn,
}

/// Central state manager for user authentication, offline session persistence, and role switching
class AuthProvider extends ChangeNotifier {
  final ApiService _apiService;
  final StorageService _storageService;

  AuthStatus _status = AuthStatus.unknown;
  String? _token;
  String? _role;
  String? _name;
  int? _userId;
  bool _mustChangePassword = false;

  bool _isLoading = false;
  String? _errorMessage;
  Map<String, String>? _fieldErrors;
  bool _sessionExpiredNotice = false;

  AuthProvider({
    ApiService? apiService,
    StorageService? storageService,
  })  : _apiService = apiService ?? ApiService(),
        _storageService = storageService ?? StorageService() {
    // Connect unauthorized callback to force local session reset
    _apiService.onUnauthorized = () {
      logout(silent: true);
      _sessionExpiredNotice = true;
      notifyListeners();
    };
  }

  // Getters
  AuthStatus get status => _status;
  bool get isAuthenticated => _status == AuthStatus.loggedIn;
  String? get token => _token;
  String? get role => _role;
  String? get name => _name;
  int? get userId => _userId;
  bool get mustChangePassword => _mustChangePassword;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Map<String, String>? get fieldErrors => _fieldErrors;
  bool get sessionExpiredNotice => _sessionExpiredNotice;

  /// Clear transient error messages
  void clearErrors() {
    _errorMessage = null;
    _fieldErrors = null;
    notifyListeners();
  }

  /// Dismiss session expired notice banner
  void dismissSessionExpiredNotice() {
    _sessionExpiredNotice = false;
    notifyListeners();
  }

  /// Load and evaluate saved session on app launch (WORKS OFFLINE)
  /// 
  /// 1. Reads encrypted JWT token from local storage.
  /// 2. Decodes token directly ON DEVICE with JwtDecoder (no network required).
  /// 3. If valid -> instantly unlocks role-based home screen.
  /// 4. If network is available, refreshes sliding 7-day token in background;
  ///    if network fails, stays logged in offline.
  Future<void> loadSavedSession() async {
    try {
      final token = await _storageService.getToken();

      if (token == null || token.isEmpty) {
        _status = AuthStatus.loggedOut;
        notifyListeners();
        return;
      }

      // Check if JWT token has expired on the device clock
      final bool isExpired = JwtDecoder.isExpired(token);

      if (isExpired) {
        // Token has expired -> clear and prompt for re-login
        await _storageService.clearSession();
        _sessionExpiredNotice = true;
        _status = AuthStatus.loggedOut;
        notifyListeners();
        return;
      }

      // Token is valid! Restore session from secure storage immediately
      final role = await _storageService.getRole();
      final name = await _storageService.getName();
      final userId = await _storageService.getUserId();
      final mustChange = await _storageService.getMustChangePassword();

      _token = token;
      _role = role ?? 'trekker';
      _name = name ?? 'Trekker';
      _userId = userId;
      _mustChangePassword = mustChange;
      _status = AuthStatus.loggedIn;
      notifyListeners();

      // In the background, refresh sliding 7-day session if internet is available.
      // Ignores network failure so user stays logged in offline.
      _refreshSessionInBackground();
    } catch (e) {
      // In case of parsing error, fallback to logged out
      _status = AuthStatus.loggedOut;
      notifyListeners();
    }
  }

  /// Background token refresh (sliding session)
  Future<void> _refreshSessionInBackground() async {
    if (_token == null) return;
    try {
      final data = await _apiService.getMe(_token!);
      if (data['token'] != null) {
        final newToken = data['token'] as String;
        final user = data['user'] as Map<String, dynamic>?;
        final newRole = user != null ? user['role'] as String : _role!;
        final newName = user != null ? user['name'] as String : _name!;
        final newId = user != null
            ? (user['id'] is int ? user['id'] as int : int.parse(user['id'].toString()))
            : (_userId ?? 0);
        final mustChange = data['mustChangePassword'] == true;

        _token = newToken;
        _role = newRole;
        _name = newName;
        _userId = newId;
        _mustChangePassword = mustChange;

        await _storageService.saveSession(
          token: newToken,
          role: newRole,
          name: newName,
          id: newId,
          mustChangePassword: mustChange,
        );
        notifyListeners();
      }
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        // User account was deactivated or revoked
        await logout(silent: true);
        _sessionExpiredNotice = true;
        notifyListeners();
      }
      // Non-401 network errors are ignored so the app works offline
    } catch (_) {
      // Network unavailable: ignore offline
    }
  }

  /// Login with email and password
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _fieldErrors = null;
    notifyListeners();

    try {
      final data = await _apiService.login(
        email: email.trim().toLowerCase(),
        password: password,
      );

      final token = data['token'] as String;
      final user = data['user'] as Map<String, dynamic>;
      final role = user['role'] as String;
      final name = user['name'] as String;
      final id = user['id'] is int ? user['id'] as int : int.parse(user['id'].toString());
      final mustChange = data['mustChangePassword'] == true;

      // Save encrypted session
      await _storageService.saveSession(
        token: token,
        role: role,
        name: name,
        id: id,
        mustChangePassword: mustChange,
      );

      _token = token;
      _role = role;
      _name = name;
      _userId = id;
      _mustChangePassword = mustChange;
      _status = AuthStatus.loggedIn;
      _sessionExpiredNotice = false;
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _isLoading = false;
      _errorMessage = e.message;
      _fieldErrors = e.fieldErrors;
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'An unexpected error occurred during login.';
      notifyListeners();
      return false;
    }
  }

  /// Register a new user account with role selection
  Future<bool> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String confirmPassword,
    required String nationality,
    String? passportNo,
    String? role,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _fieldErrors = null;
    notifyListeners();

    try {
      await _apiService.register(
        fullName: fullName.trim(),
        email: email.trim().toLowerCase(),
        phone: phone.trim(),
        password: password,
        confirmPassword: confirmPassword,
        nationality: nationality.trim(),
        passportNo: passportNo?.trim(),
        role: role ?? 'trekker',
      );

      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _isLoading = false;
      _errorMessage = e.message;
      _fieldErrors = e.fieldErrors;
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'An unexpected error occurred during registration.';
      notifyListeners();
      return false;
    }
  }

  /// Placeholder function to check unsynced offline records before logging out.
  /// NOTE: Returns 0 for Sprint 1. The offline check-in database module will implement this in a later sprint.
  int getUnsyncedCheckinCount() {
    return 0;
  }

  /// Change / Update user password
  Future<bool> changePassword({
    String? oldPassword,
    required String newPassword,
    required String confirmNewPassword,
  }) async {
    if (_token == null) {
      _errorMessage = 'Authentication required.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    _fieldErrors = null;
    notifyListeners();

    try {
      final data = await _apiService.changePassword(
        oldPassword: oldPassword,
        newPassword: newPassword,
        confirmNewPassword: confirmNewPassword,
        token: _token!,
      );

      // If server returned a fresh token, update it
      if (data['token'] != null) {
        _token = data['token'] as String;
      }

      _mustChangePassword = false;

      // Update stored session
      if (_token != null && _role != null && _name != null) {
        await _storageService.saveSession(
          token: _token!,
          role: _role!,
          name: _name!,
          id: _userId ?? 0,
          mustChangePassword: false,
        );
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _isLoading = false;
      _errorMessage = e.message;
      _fieldErrors = e.fieldErrors;
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'An unexpected error occurred while updating password.';
      notifyListeners();
      return false;
    }
  }

  /// Log out user: securely deletes session keys only. Never deletes local check-in records!
  Future<void> logout({bool silent = false}) async {
    await _storageService.clearSession();
    _token = null;
    _role = null;
    _name = null;
    _userId = null;
    _mustChangePassword = false;
    _status = AuthStatus.loggedOut;

    if (!silent) {
      notifyListeners();
    }
  }
}
