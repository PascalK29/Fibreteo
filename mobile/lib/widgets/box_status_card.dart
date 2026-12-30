import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/diagnostic_result.dart';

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
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.router_rounded, color: MoovColors.navy),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Box Fibre Moov',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: MoovColors.navy,
                        ),
                      ),
                      Text(
                        '${boxState.modelName} | ${boxState.boxCode}',
                        style: const TextStyle(fontSize: 12, color: MoovColors.muted),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    boxState.connectionStatus.replaceAll('_', ' '),
                    style: TextStyle(
                      fontSize: 11,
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
              value: 'Signal ${boxState.opticalSignalDbm.toStringAsFixed(1)} dBm',
            ),
            const SizedBox(height: 10),
            _infoRow(
              icon: Icons.wifi,
              iconColor: MoovColors.weatherGreen,
              label: 'Wi-Fi 2,4 & 5 GHz',
              value: boxState.wifiDualBandActive ? 'Actif' : 'Désactivé',
            ),
            const SizedBox(height: 10),
            _infoRow(
              icon: Icons.devices_rounded,
              iconColor: MoovColors.weatherGreen,
              label: 'Appareils connectés',
              value: '${boxState.connectedDevices} appareils',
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
  }) {
    return Row(
      children: [
        Icon(icon, size: 17, color: iconColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: MoovColors.navy,
          ),
        ),
      ],
    );
  }
}
