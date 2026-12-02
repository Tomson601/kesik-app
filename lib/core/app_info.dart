/// App metadata used outside the widget tree (e.g. HTTP User-Agent).
///
/// Keep [appVersion] in sync with `version:` in pubspec.yaml.
abstract final class AppInfo {
  static const appVersion = '0.1.0';
  static const userAgent = 'Kesik/$appVersion (github.com/Tomson601)';
}
