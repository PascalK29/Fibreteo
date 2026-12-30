class VirtualBoxStatus {
  final int subscriberId;
  final String subscriberName;
  final String zoneSlug;
  final String zoneName;
  final String boxCode;
  final String virtualBoxCode;
  final String modelName;
  final String wifiSsid;
  final bool outageDetected;
  final String outageMessage;
  final bool eligible;
  final bool autoFailoverEnabled;
  final bool hotspotActive;
  final String status;
  final double backupQuotaGb;
  final double consumedGb;
  final double estimatedRateGbPerHour;

  const VirtualBoxStatus({
    required this.subscriberId,
    required this.subscriberName,
    required this.zoneSlug,
    required this.zoneName,
    required this.boxCode,
    required this.virtualBoxCode,
    required this.modelName,
    required this.wifiSsid,
    required this.outageDetected,
    required this.outageMessage,
    required this.eligible,
    required this.autoFailoverEnabled,
    required this.hotspotActive,
    required this.status,
    required this.backupQuotaGb,
    required this.consumedGb,
    required this.estimatedRateGbPerHour,
  });

  factory VirtualBoxStatus.fromJson(Map<String, dynamic> json) {
    return VirtualBoxStatus(
      subscriberId: json['subscriber_id'] as int,
      subscriberName: json['subscriber_name'] as String,
      zoneSlug: json['zone_slug'] as String,
      zoneName: json['zone_name'] as String,
      boxCode: json['box_code'] as String,
      virtualBoxCode: json['virtual_box_code'] as String,
      modelName: json['model_name'] as String,
      wifiSsid: json['wifi_ssid'] as String,
      outageDetected: json['outage_detected'] as bool,
      outageMessage: json['outage_message'] as String,
      eligible: json['eligible'] as bool,
      autoFailoverEnabled: json['auto_failover_enabled'] as bool,
      hotspotActive: json['hotspot_active'] as bool,
      status: json['status'] as String,
      backupQuotaGb: (json['backup_quota_gb'] as num).toDouble(),
      consumedGb: (json['consumed_gb'] as num).toDouble(),
      estimatedRateGbPerHour: (json['estimated_rate_gb_per_hour'] as num).toDouble(),
    );
  }
}
