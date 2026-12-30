import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../providers/fibreteo_provider.dart';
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
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: MoovColors.navy,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Qualité du réseau à Abidjan (${summary.totalZones} communes)',
            style: const TextStyle(fontSize: 13, color: MoovColors.muted),
          ),
          const SizedBox(height: 12),

          // Legende Vert / Orange / Rouge
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _legendItem(MoovColors.weatherGreen, 'Bonne qualité (${summary.greenCount})'),
                      _legendItem(MoovColors.weatherOrange, 'Débit réduit (${summary.orangeCount})'),
                      _legendItem(MoovColors.weatherRed, 'Panne (${summary.redCount})'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: summary.zones.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 2.35,
                    ),
                    itemBuilder: (context, index) {
                      final z = summary.zones[index];
                      final isSelected = z.slug == provider.selectedZoneSlug;
                      final dotColor = MoovColors.forWeather(z.currentWeather);

                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => provider.selectZone(z.slug),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? MoovColors.blue.withValues(alpha: 0.08)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? MoovColors.blue : MoovColors.border,
                              width: isSelected ? 1.6 : 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      z.name,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: MoovColors.navy,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: dotColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${z.currentDownloadMbps.toStringAsFixed(0)} Mb/s | ${z.currentLatencyMs.toStringAsFixed(0)} ms',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: MoovColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          if (forecast != null) ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Prévisions par heure (${forecast.zoneName})',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: MoovColors.navy,
                  ),
                ),
                const Text(
                  '24h',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: MoovColors.blue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: HourlyForecastStrip(points: forecast.hourly),
              ),
            ),
            const SizedBox(height: 12),

            // Deux cartes d'alerte preventive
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
                              Icon(Icons.cloud_queue, size: 16, color: MoovColors.weatherOrange),
                              SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Débit faible',
                                  style: TextStyle(
                                    fontSize: 13,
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
                            style: const TextStyle(fontSize: 11, color: MoovColors.muted),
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
                              Icon(Icons.warning_amber_rounded, size: 16, color: MoovColors.weatherRed),
                              SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Risque de panne',
                                  style: TextStyle(
                                    fontSize: 13,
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
                            style: const TextStyle(fontSize: 11, color: MoovColors.muted),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Carte Astuce : Meilleur moment pour telecharger
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFED7AA)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Meilleur moment pour télécharger',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: MoovColors.navy,
                        ),
                      ),
                      Text(
                        forecast.bestDownload.bestWindowLabel,
                        style: const TextStyle(
                          fontSize: 12,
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
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Taille du fichier : ${provider.selectedFileSizeGb.toStringAsFixed(0)} Go',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: MoovColors.navy,
                        ),
                      ),
                      Text(
                        'Maintenant ~${forecast.bestDownload.estimatedMinutesNow} min | Optimal ~${forecast.bestDownload.estimatedMinutesBest} min',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: MoovColors.blue,
                        ),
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
