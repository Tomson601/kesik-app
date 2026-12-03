/// Errors raised by network data sources. UI maps them to Polish messages.
sealed class NetworkException implements Exception {
  const NetworkException([this.message]);
  final String? message;

  @override
  String toString() => '$runtimeType${message == null ? '' : ': $message'}';
}

/// No internet connection, DNS failure or timeout.
class NoConnectionException extends NetworkException {
  const NoConnectionException([super.message]);
}

/// The requested resource does not exist (e.g. unknown barcode).
class NotFoundException extends NetworkException {
  const NotFoundException([super.message]);
}

/// Unexpected status code or malformed response.
class ServerException extends NetworkException {
  const ServerException([super.message]);
}
