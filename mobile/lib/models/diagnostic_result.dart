class FiberBoxState {
  final String boxCode;
  final String virtualBoxCode;
  final String modelName;
  final String wifiSsid;
  final bool wifiDualBandActive;
  final int connectedDevices;
  final double opticalSignalDbm;
  final String connectionStatus;

  const FiberBoxState({
    required this.boxCode,
    required this.virtualBoxCode,
    required this.modelName,
    required this.wifiSsid,
    required this.wifiDualBandActive,
    required this.connectedDevices,
    required this.opticalSignalDbm,
    required this.connectionStatus,
  });

  factory FiberBoxState.fromJson(Map<String, dynamic> json) {
    return FiberBoxState(
      boxCode: json['box_code'] as String,
      virtualBoxCode: json['virtual_box_code'] as String,
      modelName: json['model_name'] as String,
      wifiSsid: json['wifi_ssid'] as String,
      wifiDualBandActive: json['wifi_dual_band_active'] as bool,
      connectedDevices: json['connected_devices'] as int,
      opticalSignalDbm: (json['optical_signal_dbm'] as num).toDouble(),
      connectionStatus: json['connection_status'] as String,
    );
  }
}

class DiagnosticResult {
  final int id;
  final String zoneSlug;
  final String zoneName;
  final String subscriberName;
  final double downloadMbps;
  final double uploadMbps;
  final double latencyMs;
  final double packetLossPct;
  final double opticalSignalDbm;
  final String qualityLabel;
  final String rootCauseCode;
  final String probableCause;
  final String recommendation;
  final double confidencePct;
  final String zoneWeather;
  final FiberBoxState? boxState;

  const DiagnosticResult({
    required this.id,
    required this.zoneSlug,
    required this.zoneName,
    required this.subscriberName,
    required this.downloadMbps,
    required this.uploadMbps,
    required this.latencyMs,
    required this.packetLossPct,
    required this.opticalSignalDbm,
    required this.qualityLabel,
    required this.rootCauseCode,
    required this.probableCause,
    required this.recommendation,
    required this.confidencePct,
    required this.zoneWeather,
    required this.boxState,
  });

  factory DiagnosticResult.fromJson(Map<String, dynamic> json) {
    return DiagnosticResult(
      id: json['id'] as int,
      zoneSlug: json['zone_slug'] as String,
      zoneName: json['zone_name'] as String,
      subscriberName: (json['subscriber_name'] as String?) ?? 'Abonné Moov',
      downloadMbps: (json['download_mbps'] as num).toDouble(),
      uploadMbps: (json['upload_mbps'] as num).toDouble(),
      latencyMs: (json['latency_ms'] as num).toDouble(),
      packetLossPct: (json['packet_loss_pct'] as num).toDouble(),
      opticalSignalDbm: (json['optical_signal_dbm'] as num).toDouble(),
      qualityLabel: json['quality_label'] as String,
      rootCauseCode: json['root_cause_code'] as String,
      probableCause: json['probable_cause'] as String,
      recommendation: json['recommendation'] as String,
      confidencePct: (json['confidence_pct'] as num).toDouble(),
      zoneWeather: json['zone_weather'] as String,
      boxState: json['box_state'] != null
          ? FiberBoxState.fromJson(json['box_state'] as Map<String, dynamic>)
          : null,
    );
  }
}
