import 'package:shared_preferences/shared_preferences.dart';

class ApiConfig {
  static String baseUrl = 'http://192.168.1.8:5000/api/v1';
  static String deviceId = 'AG-002';
  static const Duration timeout = Duration(seconds: 15);

  static const _kServerUrl = 'server_url';
  static const _kDeviceId = 'device_id';

  // App khulte hi saved value wapas lao
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(_kServerUrl);
    final savedDevice = prefs.getString(_kDeviceId);
    if (savedUrl != null && savedUrl.isNotEmpty) {
      baseUrl = _normalizeUrl(savedUrl);
    }
    if (savedDevice != null && savedDevice.isNotEmpty) {
      deviceId = savedDevice;
    }
  }

  static Future<void> save({required String serverUrl, required String deviceId}) async {
    baseUrl = _normalizeUrl(serverUrl);
    ApiConfig.deviceId = deviceId.trim();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kServerUrl, baseUrl);
    await prefs.setString(_kDeviceId, ApiConfig.deviceId);
  }

  static String _normalizeUrl(String url) {
    var u = url.trim();
    if (!u.startsWith('http')) u = 'http://$u';
    // Aakhri ke saare / hatao - yehi wali line pehle galat thi
    u = u.replaceAll(RegExp(r'/+$'), '');
    if (!u.endsWith('/api/v1')) u = '$u/api/v1';
    return u;
  }
}