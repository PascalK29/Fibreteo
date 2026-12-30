class HourlyForecastPoint {
  final String hourLabel;
  final double predictedDownloadMbps;
  final double predictedSaturationPct;
  final String predictedWeather;
  final String qualityLabel;
  final double outageRiskPct;
  final bool isBestDownloadWindow;

  const HourlyForecastPoint({
    required this.hourLabel,
    required this.predictedDownloadMbps,
    required this.predictedSaturationPct,
    required this.predictedWeather,
    required this.qualityLabel,
    required this.outageRiskPct,
    required this.isBestDownloadWindow,
  });

  factory HourlyForecastPoint.fromJson(Map<String, dynamic> json) {
    return HourlyForecastPoint(
      hourLabel: json['hour_label'] as String,
      predictedDownloadMbps: (json['predicted_download_mbps'] as num).toDouble(),
      predictedSaturationPct: (json['predicted_saturation_pct'] as num).toDouble(),
      predictedWeather: json['predicted_weather'] as String,
      qualityLabel: json['quality_label'] as String,
      outageRiskPct: (json['outage_risk_pct'] as num).toDouble(),
      isBestDownloadWindow: json['is_best_download_window'] as bool,
    );
  }
}

class BestDownloadWindow {
  final String bestWindowLabel;
  final String peakHourLabel;
  final double expectedDownloadMbps;
  final double currentDownloadMbps;
  final double fileSizeGb;
  final int estimatedMinutesNow;
  final int estimatedMinutesBest;
  final String advice;

  const BestDownloadWindow({
    required this.bestWindowLabel,
    required this.peakHourLabel,
    required this.expectedDownloadMbps,
    required this.currentDownloadMbps,
    required this.fileSizeGb,
    required this.estimatedMinutesNow,
    required this.estimatedMinutesBest,
    required this.advice,
  });

  factory BestDownloadWindow.fromJson(Map<String, dynamic> json) {
    return BestDownloadWindow(
      bestWindowLabel: json['best_window_label'] as String,
      peakHourLabel: json['peak_hour_label'] as String,
      expectedDownloadMbps: (json['expected_download_mbps'] as num).toDouble(),
      currentDownloadMbps: (json['current_download_mbps'] as num).toDouble(),
      fileSizeGb: (json['file_size_gb'] as num).toDouble(),
      estimatedMinutesNow: json['estimated_minutes_now'] as int,
      estimatedMinutesBest: json['estimated_minutes_best'] as int,
      advice: json['advice'] as String,
    );
  }
}

class ZoneForecastResponse {
  final String zoneSlug;
  final String zoneName;
  final String currentWeather;
  final List<HourlyForecastPoint> hourly;
  final BestDownloadWindow bestDownload;
  final String weakSpeedNotice;
  final String outageRiskNotice;

  const ZoneForecastResponse({
    required this.zoneSlug,
    required this.zoneName,
    required this.currentWeather,
    required this.hourly,
    required this.bestDownload,
    required this.weakSpeedNotice,
    required this.outageRiskNotice,
  });

  factory ZoneForecastResponse.fromJson(Map<String, dynamic> json) {
    return ZoneForecastResponse(
      zoneSlug: json['zone_slug'] as String,
      zoneName: json['zone_name'] as String,
      currentWeather: json['current_weather'] as String,
      hourly: (json['hourly'] as List<dynamic>)
          .map((e) => HourlyForecastPoint.fromJson(e as Map<String, dynamic>))
          .toList(),
      bestDownload: BestDownloadWindow.fromJson(json['best_download'] as Map<String, dynamic>),
      weakSpeedNotice: json['weak_speed_notice'] as String,
      outageRiskNotice: json['outage_risk_notice'] as String,
    );
  }
}
