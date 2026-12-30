import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/diagnostic_result.dart';

class MoovRouterIllustration extends StatelessWidget {
  final double width;
  final double height;

  const MoovRouterIllustration({
    super.key,
    this.width = 58,
    this.height = 46,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(width, height),
      painter: _RouterPainter(),
    );
  }
}

class _RouterPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final antennaPaint = Paint()
      ..color = const Color(0xFF334155)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    // Antennes gauche et droite
    canvas.drawLine(
      Offset(size.width * 0.22, size.height * 0.62),
      Offset(size.width * 0.16, size.height * 0.12),
      antennaPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.78, size.height * 0.62),
      Offset(size.width * 0.84, size.height * 0.12),
      antennaPaint,
    );

    // Ondes Wi-Fi bleu/vert
    final waveBlue = Paint()
      ..color = const Color(0xFF0E63E0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    final waveGreen = Paint()
      ..color = const Color(0xFF22C55E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCenter(center: Offset(size.width * 0.5, size.height * 0.48), width: size.width * 0.42, height: size.height * 0.52),
      -2.35,
      1.55,
      false,
      waveBlue,
    );
    canvas.drawArc(
      Rect.fromCenter(center: Offset(size.width * 0.5, size.height * 0.48), width: size.width * 0.26, height: size.height * 0.32),
      -2.35,
      1.55,
      false,
      waveGreen,
    );

    // Boitier box
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.08, size.height * 0.60, size.width * 0.84, size.height * 0.34),
      const Radius.circular(6),
    );
    canvas.drawRRect(bodyRect, Paint()..color = const Color(0xFF0F172A));

    // LEDs vertes
    final ledPaint = Paint()..color = const Color(0xFF22C55E);
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(
        Offset(size.width * (0.24 + i * 0.13), size.height * 0.77),
        2.1,
        ledPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class BoxStatusCard extends StatelessWidget {
  final FiberBoxState boxState;

  const BoxStatusCard({super.key, required this.boxState});

  @override
  Widget build(BuildContext context) {
    final isOnline = boxState.connectionStatus == 'EN_LIGNE';
    final statusColor = isOnline ? MoovColors.weatherGreen : MoovColors.weatherOrange;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                const MoovRouterIllustration(width: 54, height: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Box Fibre Moov',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: MoovColors.navy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${boxState.modelName} · ${isOnline ? 'Connectée' : boxState.connectionStatus.replaceAll('_', ' ')}',
                            style: const TextStyle(fontSize: 12, color: MoovColors.muted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    isOnline ? 'En ligne' : boxState.connectionStatus.replaceAll('_', ' '),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 22, color: MoovColors.border),
            _infoRow(
              icon: Icons.check_circle,
              iconColor: boxState.opticalSignalDbm > -26.0 ? MoovColors.weatherGreen : MoovColors.weatherRed,
              label: 'Fibre optique',
              value: 'Signal ${boxState.opticalSignalDbm.toStringAsFixed(0)} dBm',
              valueColor: boxState.opticalSignalDbm > -26.0 ? MoovColors.weatherGreen : MoovColors.weatherRed,
            ),
            const SizedBox(height: 11),
            _infoRow(
              icon: Icons.check_circle,
              iconColor: MoovColors.weatherGreen,
              label: 'Wi-Fi 2,4 & 5 GHz',
              value: boxState.wifiDualBandActive ? 'Actif' : 'Désactivé',
            ),
            const SizedBox(height: 11),
            _infoRow(
              icon: Icons.check_circle,
              iconColor: MoovColors.weatherGreen,
              label: 'Appareils connectés',
              value: '${boxState.connectedDevices} appareils ›',
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    Color valueColor = MoovColors.navy,
  }) {
    return Row(
      children: [
        Icon(icon, size: 17, color: iconColor),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
