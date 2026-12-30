import 'package:flutter/foundation.dart';

class ApiConfig {
  /// Remplacez cette URL par l'adresse de votre serveur Render apres deploiement,
  /// ex: 'https://moov-fibreteo-api.onrender.com/api/v1'
  static const String onlineServerUrl = 'https://moov-fibreteo-api.onrender.com/api/v1';

  /// Surcharge possible au lancement :
  /// flutter run --dart-define=API_BASE_URL=https://moov-fibreteo-api.onrender.com/api/v1
  static String get baseUrl {
    const defined = String.fromEnvironment('API_BASE_URL');
    if (defined.isNotEmpty) {
      return defined;
    }
    if (onlineServerUrl.isNotEmpty) {
      return onlineServerUrl;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/v1';
    }
    return 'http://127.0.0.1:8000/api/v1';
  }
}
