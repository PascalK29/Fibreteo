import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../providers/fibreteo_provider.dart';

class VirtualBoxScreen extends StatelessWidget {
  const VirtualBoxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FibreteoProvider>();
    final vbox = provider.virtualBox;

    if (provider.isLoading && vbox == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (vbox == null) {
      return Center(
        child: ElevatedButton(
          onPressed: provider.loadAll,
          child: const Text('Charger Box Virtuelle'),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: provider.loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Box Virtuelle',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: MoovColors.navy,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Votre box toujours avec vous (Phase 2)',
            style: TextStyle(fontSize: 13, color: MoovColors.muted),
          ),
          const SizedBox(height: 14),

          // Ma box
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Ma box',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: MoovColors.navy,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          vbox.status.replaceAll('_', ' '),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: MoovColors.weatherGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.router_rounded, color: MoovColors.navy, size: 28),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Code box',
                              style: TextStyle(fontSize: 11, color: MoovColors.muted),
                            ),
                            Text(
                              vbox.boxCode,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: MoovColors.navy,
                              ),
                            ),
                            Text(
                              'Box Fibre Moov ${vbox.modelName} | ${vbox.virtualBoxCode}',
                              style: const TextStyle(fontSize: 12, color: MoovColors.muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Bandeau etat fibre / panne
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: vbox.outageDetected ? const Color(0xFFFEF2F2) : const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: vbox.outageDetected ? const Color(0xFFFECACA) : const Color(0xFFA7F3D0),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  vbox.outageDetected ? Icons.error_rounded : Icons.check_circle_rounded,
                  color: vbox.outageDetected ? MoovColors.weatherRed : MoovColors.weatherGreen,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vbox.outageDetected ? 'Panne fibre détectée' : 'Ligne fibre opérationnelle',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: vbox.outageDetected ? MoovColors.weatherRed : MoovColors.navy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        vbox.outageMessage,
                        style: const TextStyle(fontSize: 12, color: Color(0xFF334155)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 3 etapes de bascule relais Wi-Fi
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _stepRow(
                    icon: Icons.cell_tower_rounded,
                    iconBg: MoovColors.blue,
                    title: 'Bascule automatique',
                    subtitle: 'via antenne Moov 4G+',
                    badge: vbox.autoFailoverEnabled ? 'Activée' : 'Inactif',
                    badgeColor: MoovColors.weatherGreen,
                  ),
                  const Divider(height: 22, color: MoovColors.border),
                  _stepRow(
                    icon: Icons.smartphone_rounded,
                    iconBg: MoovColors.orange,
                    title: 'Votre téléphone redistribue le Wi-Fi',
                    subtitle: 'Point d\'accès mobile de secours',
                    badge: vbox.hotspotActive ? 'Actif' : 'En veille',
                    badgeColor: vbox.hotspotActive ? MoovColors.orange : MoovColors.muted,
                  ),
                  const Divider(height: 22, color: MoovColors.border),
                  _stepRow(
                    icon: Icons.home_rounded,
                    iconBg: MoovColors.blue,
                    title: 'Wi-Fi dans toute la maison',
                    subtitle: 'Réseau : ${vbox.wifiSsid}',
                    badge: 'Prêt',
                    badgeColor: MoovColors.blue,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Carte bleu marine Mode Hotspot actif
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0A1E46), Color(0xFF10347A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            vbox.hotspotActive ? 'Mode Hotspot actif' : 'Mode Hotspot en veille',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Votre téléphone partage sa connexion 4G Moov avec vos appareils.',
                            style: TextStyle(fontSize: 12, color: Color(0xFFBFDBFE)),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: vbox.hotspotActive,
                      activeThumbColor: Colors.white,
                      activeTrackColor: MoovColors.orange,
                      onChanged: (value) => provider.toggleVirtualBox(value),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Forfait secours : ${vbox.consumedGb.toStringAsFixed(1)} / ${vbox.backupQuotaGb.toStringAsFixed(0)} Go',
                      style: const TextStyle(fontSize: 11, color: Color(0xFFDBEAFE)),
                    ),
                    Text(
                      'Conso : ${vbox.estimatedRateGbPerHour.toStringAsFixed(1)} Go/h',
                      style: const TextStyle(fontSize: 11, color: Color(0xFFDBEAFE)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: MoovColors.orange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => provider.toggleVirtualBox(!vbox.hotspotActive),
                  child: Text(
                    vbox.hotspotActive ? 'Arrêter le relais' : 'Gérer la bascule',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: MoovColors.navy,
                    side: const BorderSide(color: MoovColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Assistance Moov Fibre joignable au 1010 (Côte d\'Ivoire).'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.headset_mic_outlined, size: 18),
                  label: const Text('Assistance', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stepRow({
    required IconData icon,
    required Color iconBg,
    required String title,
    required String subtitle,
    required String badge,
    required Color badgeColor,
  }) {
    return Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: iconBg,
          child: Icon(icon, size: 18, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: MoovColors.navy,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: MoovColors.muted),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            badge,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: badgeColor,
            ),
          ),
        ),
      ],
    );
  }
}
