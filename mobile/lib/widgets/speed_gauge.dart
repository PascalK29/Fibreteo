import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/theme.dart';

class SpeedGauge extends StatelessWidget {
  final double speedMbps;
  final double maxMbps;
  final String qualityLabel;
  final String weatherStatus;

  const SpeedGauge({
    super.key,
    required this.speedMbps,
    this.maxMbps = 1000.0,
    required this.qualityLabel,
    required this.weatherStatus,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (speedMbps / maxMbps).clamp(0.05, 1.0);
    final badgeColor = MoovColors.forWeather(weatherStatus);

    return SizedBox(
      height: 175,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(240, 145),
            painter: _ArcGaugePainter(progress: progress),
          ),
          Positioned(
            bottom: 12,
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      speedMbps.toStringAsFixed(0),
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        color: MoovColors.navy,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'Mb/s',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: MoovColors.muted,
                      ),
                    ),
                  ],
                ),
                const Text(
                  'Débit descendant',
                  style: TextStyle(fontSize: 12, color: MoovColors.muted),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    qualityLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: badgeColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Positioned(
            left: 24,
            bottom: 42,
            child: Text('0', style: TextStyle(fontSize: 11, color: MoovColors.muted)),
          ),
          const Positioned(
            right: 16,
            bottom: 42,
            child: Text('1 Gb/s', style: TextStyle(fontSize: 11, color: MoovColors.muted)),
          ),
        ],
      ),
    );
  }
}

class _ArcGaugePainter extends CustomPainter {
  final double progress;

  _ArcGaugePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(16, 12, size.width - 32, (size.height - 12) * 1.75);
    const startAngle = math.pi;
    const sweepTotal = math.pi;

    final trackPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 13
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, startAngle, sweepTotal, false, trackPaint);

    final gradientPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFF0062D1),
          Color(0xFF16A34A),
          Color(0xFFF59E0B),
        ],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 13
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, startAngle, sweepTotal * progress, false, gradientPaint);
  }

  @override
  bool shouldRepaint(covariant _ArcGaugePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
