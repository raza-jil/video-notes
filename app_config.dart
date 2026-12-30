class AppConfig {
  /// Maximum video size accepted by the app (and by the server).
  static const int maxVideoBytes = 500 * 1024 * 1024;

  /// Default server address. 10.0.2.2 = your PC when using the Android emulator.
  /// On a real phone open the server icon in the app and type your PC's
  /// address, e.g. http://192.168.1.10:8000
  /// Or build with: flutter run --dart-define=BACKEND_URL=http://192.168.1.10:8000
  static const String defaultBackendUrl =
      String.fromEnvironment('BACKEND_URL', defaultValue: 'http://10.0.2.2:8000');
}

String formatBytes(int bytes) {
  const mb = 1024 * 1024;
  if (bytes >= 1024 * mb) return '${(bytes / (1024 * mb)).toStringAsFixed(2)} GB';
  if (bytes >= mb) return '${(bytes / mb).toStringAsFixed(1)} MB';
  return '${(bytes / 1024).toStringAsFixed(0)} KB';
}

String formatTime(num seconds) {
  final s = seconds.toInt();
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = s % 60;
  final mm = m.toString().padLeft(2, '0'), ss = sec.toString().padLeft(2, '0');
  return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
}
