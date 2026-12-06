import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config.dart';
import '../models/api_exception.dart';

/// Service responsible for HTTP communication with backend API
class ApiService {
  final String baseUrl;
  final http.Client _client;

  /// Callback invoked when a protected endpoint returns 401 Unauthorized
  void Function()? onUnauthorized;

  ApiService({
    String? baseUrl,
    http.Client? client,
    this.onUnauthorized,
  })  : baseUrl = baseUrl ?? AppConfig.baseUrl,
        _client = client ?? http.Client();

  /// Generic request handler with timeout and error handling
  Future<dynamic> _sendRequest(
    String method,
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final uri = Uri.parse('$baseUrl$endpoint');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    try {
      http.Response response;
      const timeoutDuration = Duration(seconds: 15);

      switch (method.toUpperCase()) {
        case 'POST':
          response = await _client
              .post(uri, headers: headers, body: body != null ? jsonEncode(body) : null)
              .timeout(timeoutDuration);
          break;
        case 'PATCH':
          response = await _client
              .patch(uri, headers: headers, body: body != null ? jsonEncode(body) : null)
              .timeout(timeoutDuration);
          break;
        case 'GET':
          response = await _client.get(uri, headers: headers).timeout(timeoutDuration);
          break;
        default:
          throw ApiException(message: 'Unsupported HTTP method: $method');
      }

      final responseBody = response.body.isNotEmpty ? jsonDecode(response.body) : {};

      // Successful HTTP status code
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return responseBody;
      }

      // Handle 401 Unauthorized on protected request
      if (response.statusCode == 401 && token != null) {
        onUnauthorized?.call();
      }

      // Extract error message and field-specific errors
      String errorMessage = 'Request failed';
      Map<String, String>? fieldErrors;

      if (responseBody is Map<String, dynamic>) {
        if (responseBody.containsKey('message') && responseBody['message'] is String) {
          errorMessage = responseBody['message'];
        }

        if (responseBody.containsKey('errors') && responseBody['errors'] is Map) {
          fieldErrors = (responseBody['errors'] as Map).map(
            (key, value) => MapEntry(key.toString(), value.toString()),
          );
        }
      }

      throw ApiException(
        statusCode: response.statusCode,
        message: errorMessage,
        fieldErrors: fieldErrors,
      );
    } on SocketException {
      throw ApiException(message: 'Cannot connect to server. Please ensure the backend is running.');
    } on TimeoutException {
      throw ApiException(message: 'Connection timed out. Please try again.');
    } on http.ClientException {
      throw ApiException(message: 'Connection error. Please check your network and server.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'An unexpected error occurred: ${e.toString()}');
    }
  }

  /// Register a new user account with role selection
  Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String confirmPassword,
    required String nationality,
    String? passportNo,
    String? role,
  }) async {
    final response = await _sendRequest('POST', '/auth/register', body: {
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'password': password,
      'confirmPassword': confirmPassword,
      'nationality': nationality,
      'passportNo': passportNo ?? '',
      'role': role ?? 'trekker',
    });
    return response as Map<String, dynamic>;
  }

  /// Login with email and password
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await _sendRequest('POST', '/auth/login', body: {
      'email': email,
      'password': password,
    });
    return response as Map<String, dynamic>;
  }

  /// Fetch authenticated user profile & sliding refresh token
  Future<Map<String, dynamic>> getMe(String token) async {
    final response = await _sendRequest('GET', '/auth/me', token: token);
    return response as Map<String, dynamic>;
  }

  /// Change / Update authenticated user password
  Future<Map<String, dynamic>> changePassword({
    String? oldPassword,
    required String newPassword,
    required String confirmNewPassword,
    required String token,
  }) async {
    final response = await _sendRequest(
      'POST',
      '/auth/change-password',
      token: token,
      body: {
        if (oldPassword != null && oldPassword.isNotEmpty) 'oldPassword': oldPassword,
        'newPassword': newPassword,
        'confirmNewPassword': confirmNewPassword,
      },
    );
    return response as Map<String, dynamic>;
  }

  /// Fetch all trekking routes and ordered checkpoints
  Future<Map<String, dynamic>> getRoutes(String token) async {
    final response = await _sendRequest('GET', '/routes', token: token);
    return response as Map<String, dynamic>;
  }

  /// Create a new trek plan and obtain its signed offline QR payload
  Future<Map<String, dynamic>> createTrekPlan({
    required String token,
    required int routeId,
    required String startDate,
    required String expectedEndDate,
    required String emergencyContactName,
    required String emergencyContactPhone,
  }) async {
    final response = await _sendRequest(
      'POST',
      '/treks',
      token: token,
      body: {
        'routeId': routeId,
        'startDate': startDate,
        'expectedEndDate': expectedEndDate,
        'emergencyContactName': emergencyContactName,
        'emergencyContactPhone': emergencyContactPhone,
      },
    );
    return response as Map<String, dynamic>;
  }

  /// Fetch authenticated trekker's trek plans & check-in progress
  Future<Map<String, dynamic>> getMyTrekPlans(String token) async {
    final response = await _sendRequest('GET', '/treks/mine', token: token);
    return response as Map<String, dynamic>;
  }

  /// Cancel an active trek plan
  Future<Map<String, dynamic>> cancelTrekPlan(String token, int trekId) async {
    final response = await _sendRequest('PATCH', '/treks/$trekId/cancel', token: token);
    return response as Map<String, dynamic>;
  }

  /// Officer online lookup by trek code
  Future<Map<String, dynamic>> lookupTrekByCode(String token, String trekCode) async {
    final encoded = Uri.encodeComponent(trekCode.trim().toUpperCase());
    final response = await _sendRequest('GET', '/treks/lookup/$encoded', token: token);
    return response as Map<String, dynamic>;
  }

  /// Officer offline bootstrap (routes, recent logs, and QR verification key)
  Future<Map<String, dynamic>> getOfficerBootstrap(String token) async {
    final response = await _sendRequest('GET', '/checkins/bootstrap', token: token);
    return response as Map<String, dynamic>;
  }

  /// Batch sync offline-recorded check-ins (deduplicated via clientRecordId)
  Future<Map<String, dynamic>> syncCheckins({
    required String token,
    required List<Map<String, dynamic>> checkins,
  }) async {
    final response = await _sendRequest(
      'POST',
      '/checkins/sync',
      token: token,
      body: {'checkins': checkins},
    );
    return response as Map<String, dynamic>;
  }

  /// Fetch synced check-in logs for a checkpoint
  Future<Map<String, dynamic>> getCheckpointLogs(String token, int checkpointId) async {
    final response = await _sendRequest('GET', '/checkins/checkpoint/$checkpointId', token: token);
    return response as Map<String, dynamic>;
  }
}
