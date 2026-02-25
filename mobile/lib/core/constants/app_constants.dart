import 'dart:io';

class AppConstants {
  static const String appName = 'SmartStock AI';
  static const String appVersion = '1.0.0';

  static String get baseUrl {
    try {
      if (Platform.isIOS || Platform.isAndroid) {
        return 'http://192.168.18.34:8080/api';
      }
    } catch (_) {}
    return 'http://localhost:8080/api';
  }

  static const int connectTimeout = 15000;
  static const int receiveTimeout = 30000;
  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String userDataKey = 'user_data';
  static const String financialDisclaimer =
    'SmartStock AI provides analysis for educational purposes only. '
    'NOT investment advice. Consult a SEBI-registered advisor.';
}
