import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/hourly_prediction.dart';

class HourlyForecastStrip extends StatelessWidget {
  final List<HourlyForecastPoint> points;

  const HourlyForecastStrip({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 126,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: points.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final p = points[index];
          final barColor = MoovColors.forWeather(p.predictedWeather);
          final barHeight = ((p.predictedDownloadMbps / 900.0) * 52.0).clamp(12.0, 52.0);

          return Container(
            width: 58,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: BoxDecoration(
              color: p.isBestDownloadWindow ? const Color(0xFFECFDF5) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: p.isBestDownloadWindow ? MoovColors.weatherGreen : MoovColors.border,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  p.hourLabel,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: MoovColors.navy,
                  ),
                ),
                SizedBox(
                  height: 54,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: 12,
                      height: barHeight,
                      decoration: BoxDecoration(
                        color: barColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),
                Text(
                  '${p.predictedDownloadMbps.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: MoovColors.muted,
                  ),
                ),
                Text(
                  p.qualityLabel.split(' ').first,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: barColor,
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
