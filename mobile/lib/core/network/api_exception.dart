/// Categories of failure the UI and the sync engine react to differently.
enum ApiErrorType {
  network, // no connection / DNS / socket error
  timeout, // server too slow
  unauthorized, // 401 – token missing or expired
  validation, // 400 – field errors from the server
  notFound, // 404
  conflict, // 409 – stale version or duplicate email
  server, // 5xx
  invalidResponse, // body was not the JSON we expected
}

/// A single exception type for every API failure, so callers never have to
/// deal with raw `http` / `FormatException` / `TimeoutException` errors.
class ApiException implements Exception {
  ApiException(
    this.type,
    this.message, {
    this.statusCode,
    this.code,
    this.fieldErrors = const {},
    this.details,
  });

  final ApiErrorType type;
  final String message;
  final int? statusCode;
  final String? code;
  final Map<String, String> fieldErrors;
  final Map<String, dynamic>? details;

  /// True when retrying later (once back online) may succeed.
  bool get isConnectivityProblem =>
      type == ApiErrorType.network || type == ApiErrorType.timeout;

  /// A short, human-friendly message for snackbars and error panels.
  String get userMessage {
    switch (type) {
      case ApiErrorType.network:
        return 'You appear to be offline. Changes are saved on this device and will sync later.';
      case ApiErrorType.timeout:
        return 'The server took too long to respond. Please try again.';
      case ApiErrorType.server:
        return 'The server had a problem. Please try again in a moment.';
      case ApiErrorType.invalidResponse:
        return 'Received an unexpected response from the server.';
      default:
        return message;
    }
  }

  @override
  String toString() => 'ApiException($type, $statusCode, $message)';
}
