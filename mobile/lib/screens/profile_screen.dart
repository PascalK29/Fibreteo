import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../providers/fibreteo_provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FibreteoProvider>();
    final alerts = provider.alerts;
    final zones = provider.weatherSummary?.zones ?? [];

    return RefreshIndicator(
      onRefresh: provider.loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Alertes & Profil',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: MoovColors.navy,
            ),
          ),
          const SizedBox(height: 12),

          // Selecteur de commune
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ma commune de résidence (Abidjan et environs)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: MoovColors.navy,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: zones.any((z) => z.slug == provider.selectedZoneSlug)
                        ? provider.selectedZoneSlug
                        : null,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: zones
                        .map(
                          (z) => DropdownMenuItem<String>(
                            value: z.slug,
                            child: Text('${z.name} (${MoovColors.labelForWeather(z.currentWeather)})'),
                          ),
                        )
                        .toList(),
                    onChanged: (slug) {
                      if (slug != null) provider.selectZone(slug);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          const Text(
            'Alertes préventives en cours',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: MoovColors.navy,
            ),
          ),
          const SizedBox(height: 8),

          if (alerts.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Aucune alerte active sur le réseau Grand Abidjan.'),
              ),
            )
          else
            ...alerts.map((alert) {
              final sevColor = alert.severity == 'CRITIQUE'
                  ? MoovColors.weatherRed
                  : (alert.severity == 'HAUTE' ? MoovColors.weatherOrange : MoovColors.blue);

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: sevColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${alert.priorityCode} | ${alert.severity}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: sevColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${alert.zoneName} (${alert.nodeCode})',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: MoovColors.navy,
                              ),
                            ),
                          ),
                          Text(
                            'Risque ${alert.failureProbabilityPct.toStringAsFixed(0)}%',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: sevColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        alert.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: MoovColors.navy,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        alert.description,
                        style: const TextStyle(fontSize: 12, color: MoovColors.muted),
                      ),
                      if (alert.assignedTechnicianName != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Technicien mobilisé : ${alert.assignedTechnicianName}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: MoovColors.weatherGreen,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
