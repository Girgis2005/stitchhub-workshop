class ApiConfig {
  /// Base URL of the StitchHub API server.
  ///
  /// Override at build time without touching this file:
  ///   flutter run --dart-define=API_BASE_URL=https://your-server.example.com
  ///   flutter build apk --dart-define=API_BASE_URL=https://your-server.example.com
  ///
  /// Defaults to localhost so a fresh clone runs against a local `node server/index.js`.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000',
  );
}
