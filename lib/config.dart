/// Build-time configuration. The API base URL comes from a --dart-define so nothing
/// credential-shaped is committed.
class Config {
  /// How long a dock reservation is held before it expires.
  static const int holdMinutes = 15;

  /// How many docks the list screen asks for at a time.
  static const int pageSize = 25;

  /// Valid range for the requested hold duration, in minutes.
  static const int holdMin = 5;
  static const int holdMax = 120;

  static const String apiBaseUrl = String.fromEnvironment(
    'BIKESHARE_API_BASE_URL',
    defaultValue: 'https://api.example.invalid',
  );
}
