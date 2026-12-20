/// Build-time defaults. Override with:
///   flutter build apk --dart-define=BACKEND1_URL=http://192.168.1.20:5000
///                     --dart-define=BACKEND2_URL=http://20.1.2.3:8000
/// Both can also be changed at runtime in the Settings sheet (gear icon).
class AppConfig {
  static const backend1Default = String.fromEnvironment(
    'BACKEND1_URL',
    defaultValue: 'http://192.168.137.1:5000',
  );
  static const backend2Default = String.fromEnvironment(
    'BACKEND2_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  static const chatTimeout = Duration(seconds: 60);
  static const imageTimeout = Duration(seconds: 180);
  static const cloudTimeout = Duration(seconds: 30);
  static const healthTimeout = Duration(seconds: 5);
}
