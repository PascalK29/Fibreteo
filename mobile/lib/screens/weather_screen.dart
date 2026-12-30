import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../providers/fibreteo_provider.dart';
import '../widgets/abidjan_map_widget.dart';
import '../widgets/hourly_forecast_strip.dart';

class WeatherScreen extends StatelessWidget {
  const WeatherScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FibreteoProvider>();
    final summary = provider.weatherSummary;
    final forecast = provider.forecast;

    if (provider.isLoading && summary == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (summary == null) {
      return Center(
        child: ElevatedButton(
          onPressed: provider.loadAll,
          child: const Text('Charger la Météo Fibre'),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: provider.loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Météo Fibre',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              color: MoovColors.navy,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Qualité du réseau à Abidjan',
                style: TextStyle(fontSize: 13, color: MoovColors.muted),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: MoovColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: MoovColors.border),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.calendar_today_outlined, size: 12, color: MoovColors.muted),
                    SizedBox(width: 5),
                    Text(
                      'En direct',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: MoovColors.navy),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Carte interactive Abidjan (fidele a mobile_mockup.jpg)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  AbidjanMapWidget(
                    zones: summary.zones,
                    selectedZoneSlug: provider.selectedZoneSlug,
                    onSelectZone: (slug) => provider.selectZone(slug),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _legendItem(MoovColors.weatherGreen, 'Bonne qualité'),
                      _legendItem(MoovColors.weatherOrange, 'Débit réduit'),
                      _legendItem(MoovColors.weatherRed, 'Risque de panne'),
                    ],
                  ),
                ],
              ),
            ),
          ),

          if (forecast != null) ...[
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Prévisions par heure · ${forecast.zoneName}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: MoovColors.navy,
                  ),
                ),
                const Text(
                  'Voir 24h ›',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: MoovColors.blue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: HourlyForecastStrip(points: forecast.hourly),
              ),
            ),
            const SizedBox(height: 10),

            // 2 cartes alerte cote a cote
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.cloud_outlined, size: 17, color: MoovColors.weatherOrange),
                              SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Débit faible probable',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: MoovColors.navy,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            forecast.weakSpeedNotice,
                            style: const TextStyle(fontSize: 11, color: MoovColors.muted, height: 1.35),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.warning_rounded, size: 17, color: MoovColors.weatherRed),
                              SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Risque de panne',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: MoovColors.navy,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            forecast.outageRiskNotice,
                            style: const TextStyle(fontSize: 11, color: MoovColors.muted, height: 1.35),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Astuce telechargement (fond creme fidele a mobile_mockup.jpg)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4E5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFED7AA)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.lightbulb_rounded, size: 18, color: Color(0xFFD97706)),
                      const SizedBox(width: 7),
                      const Expanded(
                        child: Text(
                          'Astuce · Meilleur moment pour télécharger',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: MoovColors.navy,
                          ),
                        ),
                      ),
                      Text(
                        forecast.bestDownload.bestWindowLabel,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: MoovColors.weatherGreen,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    forecast.bestDownload.advice,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF334155)),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Fichier : ${provider.selectedFileSizeGb.toStringAsFixed(0)} Go',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MoovColors.navy),
                      ),
                      Text(
                        'Maintenant ~${forecast.bestDownload.estimatedMinutesNow} min | Optimal ~${forecast.bestDownload.estimatedMinutesBest} min',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: MoovColors.blue),
                      ),
                    ],
                  ),
                  Slider(
                    min: 1,
                    max: 50,
                    divisions: 49,
                    value: provider.selectedFileSizeGb,
                    activeColor: MoovColors.orange,
                    onChanged: (val) => provider.updateFileSizeGb(val),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _legendItem(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
        ),
      ],
    );
  }
}
