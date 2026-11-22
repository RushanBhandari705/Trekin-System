/// Standardized exception model for API errors and network failures
class ApiException implements Exception {
  final int? statusCode;
  final String message;
  final Map<String, String>? fieldErrors;

  ApiException({
    this.statusCode,
    required this.message,
    this.fieldErrors,
  });

  @override
  String toString() => message;
}
