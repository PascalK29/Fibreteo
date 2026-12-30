import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/api_config.dart';
import '../models/alert_item.dart';
import '../models/diagnostic_result.dart';
import '../models/hourly_prediction.dart';
import '../models/virtual_box_status.dart';
import '../models/zone_weather.dart';

class ApiService {
  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  static const Duration _timeout = Duration(seconds: 45);

  String get _base => ApiConfig.baseUrl;

  Future<WeatherSummary> fetchWeatherSummary() async {
    final uri = Uri.parse('$_base/zones/weather');
    final res = await _client.get(uri).timeout(_timeout);
    if (res.statusCode != 200) {
      throw Exception('Erreur météo fibre (${res.statusCode})');
    }
    return WeatherSummary.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<DiagnosticResult> runDiagnostic({
    required String zoneSlug,
    int subscriberId = 1,
  }) async {
    final uri = Uri.parse('$_base/diagnostics/run');
    final res = await _client
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'zone_slug': zoneSlug,
            'subscriber_id': subscriberId,
          }),
        )
        .timeout(_timeout);
    if (res.statusCode != 200) {
      throw Exception('Erreur diagnostic FibreSense (${res.statusCode})');
    }
    return DiagnosticResult.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<ZoneForecastResponse> fetchPredictions({
    required String zoneSlug,
    double fileSizeGb = 10.0,
  }) async {
    final uri = Uri.parse('$_base/predictions/$zoneSlug?file_size_gb=$fileSizeGb');
    final res = await _client.get(uri).timeout(_timeout);
    if (res.statusCode != 200) {
      throw Exception('Erreur prévisions réseau (${res.statusCode})');
    }
    return ZoneForecastResponse.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<List<AlertItem>> fetchAlerts({String? zoneSlug}) async {
    final query = zoneSlug != null ? '?zone_slug=$zoneSlug' : '';
    final uri = Uri.parse('$_base/alerts$query');
    final res = await _client.get(uri).timeout(_timeout);
    if (res.statusCode != 200) {
      throw Exception('Erreur alertes réseau (${res.statusCode})');
    }
    final list = jsonDecode(res.body) as List<dynamic>;
    return list.map((e) => AlertItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<VirtualBoxStatus> fetchVirtualBoxStatus({
    int subscriberId = 1,
    required String zoneSlug,
  }) async {
    final uri = Uri.parse('$_base/virtual-box/status?subscriber_id=$subscriberId&zone_slug=$zoneSlug');
    final res = await _client.get(uri).timeout(_timeout);
    if (res.statusCode != 200) {
      throw Exception('Erreur Box Virtuelle (${res.statusCode})');
    }
    return VirtualBoxStatus.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<VirtualBoxStatus> toggleVirtualBox({
    int subscriberId = 1,
    required String zoneSlug,
    required bool activate,
  }) async {
    final uri = Uri.parse('$_base/virtual-box/toggle');
    final res = await _client
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'subscriber_id': subscriberId,
            'zone_slug': zoneSlug,
            'activate': activate,
          }),
        )
        .timeout(_timeout);
    if (res.statusCode != 200) {
      throw Exception('Erreur bascule Box Virtuelle (${res.statusCode})');
    }
    return VirtualBoxStatus.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }
}
