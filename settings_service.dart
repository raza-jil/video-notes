import 'dart:io';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';

/// Small local settings: server address + "guideline already shown" flag.
class SettingsService {
  static const _urlKey = 'backend_url';

  static Future<String> getBackendUrl() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_urlKey) ?? AppConfig.defaultBackendUrl;
  }

  /// Finds a working server by itself: the saved address first, then the USB address
  /// (127.0.0.1, used with adb reverse) and the emulator address (10.0.2.2).
  /// The first address that answers is saved for next time.
  static Future<String> resolveBackendUrl() async {
    final saved = await getBackendUrl();
    final candidates = <String>[saved, 'http://127.0.0.1:8000', 'http://10.0.2.2:8000'];
    final tried = <String>{};
    for (final url in candidates) {
      if (!tried.add(url)) continue;
      try {
        final dio = Dio(BaseOptions(
            connectTimeout: const Duration(seconds: 3),
            receiveTimeout: const Duration(seconds: 3)));
        final r = await dio.get('$url/health');
        if (r.statusCode == 200) {
          if (url != saved) await setBackendUrl(url);
          return url;
        }
      } catch (_) {}
    }
    // Nothing known worked: search the Wi-Fi network for the server (the PC's address changes).
    final found = await _scanLocalNetwork();
    if (found != null) {
      await setBackendUrl(found);
      return found;
    }
    return saved;
  }

  static Future<bool> _probe(String url) async {
    try {
      final dio = Dio(BaseOptions(
          connectTimeout: const Duration(milliseconds: 700),
          receiveTimeout: const Duration(milliseconds: 1500)));
      final r = await dio.get('$url/health');
      return r.statusCode == 200 && r.data is Map && (r.data as Map)['ok'] == true;
    } catch (_) {
      return false;
    }
  }

  /// Tries port 8000 on every address of the phone's own Wi-Fi network (e.g. 192.168.1.1-254).
  static Future<String?> _scanLocalNetwork() async {
    try {
      final interfaces = await NetworkInterface.list(
          type: InternetAddressType.IPv4, includeLoopback: false);
      final prefixes = <String>{};
      for (final i in interfaces) {
        for (final a in i.addresses) {
          final parts = a.address.split('.');
          if (parts.length == 4 &&
              (a.address.startsWith('192.168.') ||
                  a.address.startsWith('10.') ||
                  a.address.startsWith('172.'))) {
            prefixes.add('${parts[0]}.${parts[1]}.${parts[2]}');
          }
        }
      }
      for (final prefix in prefixes) {
        final hosts = [for (var n = 1; n < 255; n++) '$prefix.$n'];
        for (var start = 0; start < hosts.length; start += 50) {
          final batch = hosts.skip(start).take(50).toList();
          final results = await Future.wait(batch.map((h) => _probe('http://$h:8000')));
          for (var k = 0; k < results.length; k++) {
            if (results[k]) return 'http://${batch[k]}:8000';
          }
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<void> setBackendUrl(String url) async {
    final p = await SharedPreferences.getInstance();
    var u = url.trim();
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    await p.setString(_urlKey, u);
  }

  static Future<bool> hasSeenGuideline(String uid) async {
    final p = await SharedPreferences.getInstance();
    return p.getBool('guideline_seen_$uid') ?? false;
  }

  static Future<void> markGuidelineSeen(String uid) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('guideline_seen_$uid', true);
  }
}
