class ZoneWeather {
  final int id;
  final String slug;
  final String name;
  final String profileType;
  final double latitude;
  final double longitude;
  final int nominalCapacityMbps;
  final int totalNodes;
  final int onlineNodes;
  final int subscriberCount;
  final String currentWeather;
  final double currentDownloadMbps;
  final double currentUploadMbps;
  final double currentLatencyMs;
  final double currentPacketLossPct;
  final double currentSaturationPct;
  final double availability7dPct;

  const ZoneWeather({
    required this.id,
    required this.slug,
    required this.name,
    required this.profileType,
    required this.latitude,
    required this.longitude,
    required this.nominalCapacityMbps,
    required this.totalNodes,
    required this.onlineNodes,
    required this.subscriberCount,
    required this.currentWeather,
    required this.currentDownloadMbps,
    required this.currentUploadMbps,
    required this.currentLatencyMs,
    required this.currentPacketLossPct,
    required this.currentSaturationPct,
    required this.availability7dPct,
  });

  factory ZoneWeather.fromJson(Map<String, dynamic> json) {
    return ZoneWeather(
      id: json['id'] as int,
      slug: json['slug'] as String,
      name: json['name'] as String,
      profileType: json['profile_type'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      nominalCapacityMbps: json['nominal_capacity_mbps'] as int,
      totalNodes: json['total_nodes'] as int,
      onlineNodes: json['online_nodes'] as int,
      subscriberCount: json['subscriber_count'] as int,
      currentWeather: json['current_weather'] as String,
      currentDownloadMbps: (json['current_download_mbps'] as num).toDouble(),
      currentUploadMbps: (json['current_upload_mbps'] as num).toDouble(),
      currentLatencyMs: (json['current_latency_ms'] as num).toDouble(),
      currentPacketLossPct: (json['current_packet_loss_pct'] as num).toDouble(),
      currentSaturationPct: (json['current_saturation_pct'] as num).toDouble(),
      availability7dPct: (json['availability_7d_pct'] as num).toDouble(),
    );
  }
}

class WeatherSummary {
  final String regionName;
  final int totalZones;
  final int greenCount;
  final int orangeCount;
  final int redCount;
  final int totalNodes;
  final int onlineNodes;
  final double onlineRatioPct;
  final List<ZoneWeather> zones;

  const WeatherSummary({
    required this.regionName,
    required this.totalZones,
    required this.greenCount,
    required this.orangeCount,
    required this.redCount,
    required this.totalNodes,
    required this.onlineNodes,
    required this.onlineRatioPct,
    required this.zones,
  });

  factory WeatherSummary.fromJson(Map<String, dynamic> json) {
    return WeatherSummary(
      regionName: json['region_name'] as String,
      totalZones: json['total_zones'] as int,
      greenCount: json['green_count'] as int,
      orangeCount: json['orange_count'] as int,
      redCount: json['red_count'] as int,
      totalNodes: json['total_nodes'] as int,
      onlineNodes: json['online_nodes'] as int,
      onlineRatioPct: (json['online_ratio_pct'] as num).toDouble(),
      zones: (json['zones'] as List<dynamic>)
          .map((e) => ZoneWeather.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
