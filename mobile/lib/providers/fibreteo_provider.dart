import 'package:flutter/material.dart';

import '../models/alert_item.dart';
import '../models/diagnostic_result.dart';
import '../models/hourly_prediction.dart';
import '../models/virtual_box_status.dart';
import '../models/zone_weather.dart';
import '../services/api_service.dart';

class FibreteoProvider extends ChangeNotifier {
  final ApiService _api;

  FibreteoProvider({ApiService? api}) : _api = api ?? ApiService();

  bool isLoading = false;
  bool isRunningDiagnostic = false;
  String? errorMessage;

  String selectedZoneSlug = 'cocody';
  double selectedFileSizeGb = 10.0;

  WeatherSummary? weatherSummary;
  DiagnosticResult? diagnostic;
  ZoneForecastResponse? forecast;
  List<AlertItem> alerts = [];
  VirtualBoxStatus? virtualBox;

  ZoneWeather? get selectedZone {
    final zones = weatherSummary?.zones ?? [];
    for (final z in zones) {
      if (z.slug == selectedZoneSlug) return z;
    }
    return zones.isNotEmpty ? zones.first : null;
  }

  Future<void> loadAll() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _api.fetchWeatherSummary(),
        _api.runDiagnostic(zoneSlug: selectedZoneSlug),
        _api.fetchPredictions(
          zoneSlug: selectedZoneSlug,
          fileSizeGb: selectedFileSizeGb,
        ),
        _api.fetchAlerts(),
        _api.fetchVirtualBoxStatus(zoneSlug: selectedZoneSlug),
      ]);

      weatherSummary = results[0] as WeatherSummary;
      diagnostic = results[1] as DiagnosticResult;
      forecast = results[2] as ZoneForecastResponse;
      alerts = results[3] as List<AlertItem>;
      virtualBox = results[4] as VirtualBoxStatus;
    } catch (e) {
      errorMessage = 'Impossible de joindre le serveur Moov Fibrétéo : $e';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectZone(String slug) async {
    if (selectedZoneSlug == slug) return;
    selectedZoneSlug = slug;
    await loadAll();
  }

  Future<void> runDiagnosticAgain() async {
    isRunningDiagnostic = true;
    errorMessage = null;
    notifyListeners();

    try {
      diagnostic = await _api.runDiagnostic(zoneSlug: selectedZoneSlug);
    } catch (e) {
      errorMessage = 'Échec du diagnostic FibreSense : $e';
    } finally {
      isRunningDiagnostic = false;
      notifyListeners();
    }
  }

  Future<void> updateFileSizeGb(double gb) async {
    selectedFileSizeGb = gb;
    notifyListeners();
    try {
      forecast = await _api.fetchPredictions(
        zoneSlug: selectedZoneSlug,
        fileSizeGb: selectedFileSizeGb,
      );
      notifyListeners();
    } catch (_) {}
  }

  Future<void> toggleVirtualBox(bool activate) async {
    try {
      virtualBox = await _api.toggleVirtualBox(
        zoneSlug: selectedZoneSlug,
        activate: activate,
      );
      notifyListeners();
    } catch (e) {
      errorMessage = 'Erreur lors de la bascule Box Virtuelle : $e';
      notifyListeners();
    }
  }
}
