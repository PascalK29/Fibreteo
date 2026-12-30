import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/hourly_prediction.dart';

class HourlyForecastStrip extends StatelessWidget {
  final List<HourlyForecastPoint> points;

  const HourlyForecastStrip({super.key, required this.points});

  IconData _weatherIcon(String status) {
    switch (status.toUpperCase()) {
      case 'RED':
        return Icons.thunderstorm_rounded;
      case 'ORANGE':
        return Icons.wb_cloudy_rounded;
      default:
        return Icons.wb_sunny_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 138,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: points.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final p = points[index];
          final barColor = MoovColors.forWeather(p.predictedWeather);
          final barHeight = ((p.predictedDownloadMbps / 900.0) * 44.0).clamp(14.0, 44.0);

          return Container(
            width: 56,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: BoxDecoration(
              color: p.isBestDownloadWindow ? const Color(0xFFECFDF5) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: p.isBestDownloadWindow
                  ? Border.all(color: MoovColors.weatherGreen.withValues(alpha: 0.5))
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  p.hourLabel,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: MoovColors.navy,
                  ),
                ),
                Icon(
                  _weatherIcon(p.predictedWeather),
                  size: 18,
                  color: barColor,
                ),
                SizedBox(
                  height: 46,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: 11,
                      height: barHeight,
                      decoration: BoxDecoration(
                        color: barColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),
                Text(
                  p.qualityLabel.split(' ').first,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: MoovColors.muted,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
