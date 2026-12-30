import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../providers/fibreteo_provider.dart';
import '../widgets/box_status_card.dart';
import '../widgets/speed_gauge.dart';

class DiagnosticScreen extends StatelessWidget {
  const DiagnosticScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FibreteoProvider>();
    final diag = provider.diagnostic;

    if (provider.isLoading && diag == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (diag == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                provider.errorMessage ?? 'Aucune mesure disponible.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: provider.loadAll,
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    final firstName = diag.subscriberName.split(' ').first;
    final weatherColor = MoovColors.forWeather(diag.zoneWeather);

    return RefreshIndicator(
      onRefresh: provider.loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bonjour $firstName',
                      style: const TextStyle(fontSize: 13, color: MoovColors.muted),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Diagnostic\nde connexion',
                      style: TextStyle(
                        fontSize: 24,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        color: MoovColors.navy,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle, size: 14, color: MoovColors.weatherGreen),
                    SizedBox(width: 5),
                    Text(
                      'En temps réel',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: MoovColors.weatherGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Carte jauge FibreSense
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                children: [
                  SpeedGauge(
                    speedMbps: diag.downloadMbps,
                    qualityLabel: diag.qualityLabel,
                    weatherStatus: diag.zoneWeather,
                  ),
                  const Divider(height: 24, color: MoovColors.border),
                  Row(
                    children: [
                      _metricColumn(
                        icon: Icons.arrow_upward_rounded,
                        value: '${diag.uploadMbps.toStringAsFixed(0)} Mb/s',
                        label: 'Montant',
                      ),
                      _metricColumn(
                        icon: Icons.speed_rounded,
                        value: '${diag.latencyMs.toStringAsFixed(0)} ms',
                        label: diag.latencyMs < 20 ? 'Très bonne' : 'Latence',
                      ),
                      _metricColumn(
                        icon: Icons.wifi_tethering_rounded,
                        value: '${diag.packetLossPct.toStringAsFixed(1)}%',
                        label: 'Perte paquet',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          if (diag.boxState != null) ...[
            const Text(
              'État de la box',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: MoovColors.navy,
              ),
            ),
            const SizedBox(height: 8),
            BoxStatusCard(boxState: diag.boxState!),
            const SizedBox(height: 16),
          ],

          // Carte cause probable FibreSense + bouton test complet
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: weatherColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: weatherColor.withValues(alpha: 0.28)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.analytics_outlined, color: weatherColor, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        diag.rootCauseCode == 'RESEAU_NOMINAL'
                            ? 'Votre connexion est au top'
                            : 'Analyse FibreSense (${diag.zoneName})',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: MoovColors.navy,
                        ),
                      ),
                    ),
                    Text(
                      '${diag.confidencePct.toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: weatherColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  diag.probableCause,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: MoovColors.navy,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  diag.recommendation,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF334155)),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: MoovColors.surface,
                      foregroundColor: MoovColors.blue,
                      side: const BorderSide(color: Color(0xFFBFDBFE)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: provider.isRunningDiagnostic ? null : provider.runDiagnosticAgain,
                    child: Text(
                      provider.isRunningDiagnostic
                          ? 'Analyse FibreSense en cours...'
                          : 'Lancer un test complet',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricColumn({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: MoovColors.blue),
              const SizedBox(width: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: MoovColors.navy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: MoovColors.muted),
          ),
        ],
      ),
    );
  }
}
