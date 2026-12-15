/// Thrown by a repository when it can't reach the service. Screens show it
/// as "couldn't load, try again"; nothing has changed on the server.
final class OfflineException implements Exception {
  const OfflineException([this.message = 'The service could not be reached']);

  final String message;

  @override
  String toString() => 'OfflineException: $message';
}
