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
    final progress = (speedMbps / maxMbps).clamp(0.06, 0.98);
    final badgeColor = MoovColors.forWeather(weatherStatus);

    return SizedBox(
      height: 192,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(256, 158),
            painter: _ArcGaugePainter(progress: progress),
          ),
          Positioned(
            bottom: 14,
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      speedMbps.toStringAsFixed(0),
                      style: const TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1.0,
                        color: MoovColors.navy,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'Mb/s',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: MoovColors.navy,
                      ),
                    ),
                  ],
                ),
                const Text(
                  'Débit descendant',
                  style: TextStyle(fontSize: 12.5, color: MoovColors.muted),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        weatherStatus == 'RED'
                            ? Icons.south_east_rounded
                            : Icons.north_east_rounded,
                        size: 13,
                        color: badgeColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        qualityLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: badgeColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Positioned(
            left: 24,
            bottom: 34,
            child: Text('0', style: TextStyle(fontSize: 11.5, color: MoovColors.muted, fontWeight: FontWeight.w600)),
          ),
          const Positioned(
            right: 12,
            bottom: 34,
            child: Text('1 Gb/s', style: TextStyle(fontSize: 11.5, color: MoovColors.muted, fontWeight: FontWeight.w600)),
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
    final rect = Rect.fromLTWH(20, 14, size.width - 40, (size.height - 14) * 1.78);
    const startAngle = math.pi;
    const sweepTotal = math.pi;

    // Piste de fond
    final trackPaint = Paint()
      ..color = const Color(0xFFE5EAF2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, startAngle, sweepTotal, false, trackPaint);

    // Arc degrade bleu -> vert -> jaune -> orange (fidele a mobile_mockup.jpg)
    final gradientPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFF0E63E0),
          Color(0xFF22C55E),
          Color(0xFFFACC15),
          Color(0xFFF97316),
        ],
        stops: [0.0, 0.52, 0.78, 1.0],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, startAngle, sweepTotal, false, gradientPaint);

    // Aiguille indicatrice sur le bord de l'arc
    final center = Offset(rect.center.dx, rect.center.dy);
    final radius = rect.width / 2;
    final angle = startAngle + (sweepTotal * progress);
    final innerPt = Offset(
      center.dx + (radius - 26) * math.cos(angle),
      center.dy + (radius - 26) * math.sin(angle),
    );
    final outerPt = Offset(
      center.dx + (radius + 2) * math.cos(angle),
      center.dy + (radius + 2) * math.sin(angle),
    );

    final needlePaint = Paint()
      ..color = const Color(0xFF334155)
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(innerPt, outerPt, needlePaint);
  }

  @override
  bool shouldRepaint(covariant _ArcGaugePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
