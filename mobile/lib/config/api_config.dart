class ApiConfig {
  static String baseUrl = 'http://192.168.1.8:5000/api/v1';
  static String deviceId = 'AG-002';
  static const Duration timeout = Duration(seconds: 15);

  static Future<void> load() async {}
  static Future<void> save({required String serverUrl, required String deviceId}) async {
    String url = serverUrl.trim();
    if (!url.startsWith('http')) url = 'http://' + url;
    if (!url.endsWith('/api/v1')) {
      url = url.replaceAll(RegExp(r'/\$'), '');
      if (!url.endsWith('/api/v1')) url = url + '/api/v1';
    }
    baseUrl = url;
    ApiConfig.deviceId = deviceId.trim();
  }
}
