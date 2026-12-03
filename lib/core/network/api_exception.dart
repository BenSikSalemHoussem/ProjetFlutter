/// A REST call answered with an HTTP status other than 200.
class ApiException implements Exception {
  const ApiException(this.statusCode);
  final int statusCode;

  @override
  String toString() => 'ApiException($statusCode)';
}
