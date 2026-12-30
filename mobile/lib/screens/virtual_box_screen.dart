import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../providers/fibreteo_provider.dart';
import '../widgets/box_status_card.dart';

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
          // En-tete Box Virtuelle + illustration routeur a droite (fidele a mobile_mockup.jpg)
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Box Virtuelle',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        color: MoovColors.navy,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Votre box toujours avec vous',
                      style: TextStyle(fontSize: 13, color: MoovColors.muted),
                    ),
                  ],
                ),
              ),
              const MoovRouterIllustration(width: 68, height: 52),
            ],
          ),
          const SizedBox(height: 14),

          // Ma box
          Card(
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Ma box',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: MoovColors.navy),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          '● ${vbox.status == 'EN_SECOURS' ? 'En secours' : 'Connectée'}',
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
                      const MoovRouterIllustration(width: 56, height: 44),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Code box', style: TextStyle(fontSize: 11, color: MoovColors.muted)),
                            Text(
                              vbox.boxCode,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: MoovColors.navy,
                              ),
                            ),
                            Text(
                              'Box Fibre Moov ${vbox.modelName}',
                              style: const TextStyle(fontSize: 11.5, color: MoovColors.muted),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Copier le code box',
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0xFFF1F5F9),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: vbox.boxCode));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Code ${vbox.boxCode} copié')),
                          );
                        },
                        icon: const Icon(Icons.copy_rounded, size: 17, color: MoovColors.navy),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Bandeau panne fibre
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: vbox.outageDetected ? const Color(0xFFFEF2F2) : const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: vbox.outageDetected ? const Color(0xFFFECACA) : const Color(0xFFA7F3D0),
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 15,
                  backgroundColor: vbox.outageDetected ? MoovColors.weatherRed : MoovColors.weatherGreen,
                  child: Icon(
                    vbox.outageDetected ? Icons.priority_high_rounded : Icons.check_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vbox.outageDetected ? 'Panne fibre détectée' : 'Ligne fibre stable',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: vbox.outageDetected ? const Color(0xFF991B1B) : MoovColors.navy,
                        ),
                      ),
                      Text(
                        vbox.outageMessage,
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                      ),
                    ],
                  ),
                ),
                if (vbox.outageDetected)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Actif',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: MoovColors.weatherRed),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Timeline verticale 3 etapes reliees (fidele a mobile_mockup.jpg)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                children: [
                  _timelineStep(
                    icon: Icons.cell_tower_rounded,
                    iconBg: MoovColors.blue,
                    title: 'Bascule automatique',
                    subtitle: 'via antenne Moov 4G+',
                    badge: vbox.autoFailoverEnabled ? '✓ Activée' : 'Pause',
                    badgeColor: MoovColors.weatherGreen,
                    showLineBelow: true,
                  ),
                  _timelineStep(
                    icon: Icons.smartphone_rounded,
                    iconBg: MoovColors.orange,
                    title: 'Votre téléphone redistribue le Wi-Fi',
                    subtitle: 'Point d\'accès mobile actif',
                    badge: vbox.hotspotActive ? 'En cours...' : 'En veille',
                    badgeColor: vbox.hotspotActive ? MoovColors.orange : MoovColors.muted,
                    showLineBelow: true,
                  ),
                  _timelineStep(
                    icon: Icons.home_rounded,
                    iconBg: MoovColors.blue,
                    title: 'Wi-Fi dans toute la maison',
                    subtitle: 'Réseau : ${vbox.wifiSsid}',
                    badge: 'Prêt',
                    badgeColor: MoovColors.blue,
                    showLineBelow: false,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Carte bleu nuit Mode Hotspot actif
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF062152), Color(0xFF0E357C)],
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
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.wifi_tethering_rounded, color: Color(0xFF38BDF8), size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            vbox.hotspotActive ? 'Mode Hotspot actif' : 'Mode Hotspot en veille',
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 3),
                          const Text(
                            'Votre téléphone partage sa connexion 4G Moov',
                            style: TextStyle(fontSize: 11.5, color: Color(0xFFBFDBFE)),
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
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'Consommation estimée : ${vbox.estimatedRateGbPerHour.toStringAsFixed(1)} Go/h',
                    style: const TextStyle(fontSize: 11, color: Color(0xFFDBEAFE)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: MoovColors.orange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => provider.toggleVirtualBox(!vbox.hotspotActive),
                  child: Text(
                    vbox.hotspotActive ? 'Gérer la bascule' : 'Activer la bascule',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: MoovColors.navy,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: MoovColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Assistance Moov Fibre : appelez le 1010.')),
                    );
                  },
                  icon: const Icon(Icons.headset_mic_outlined, size: 18),
                  label: const Text('Assistance', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Center(
            child: Text(
              'Moov Fibre · Côte d\'Ivoire',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: MoovColors.muted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _timelineStep({
    required IconData icon,
    required Color iconBg,
    required String title,
    required String subtitle,
    required String badge,
    required Color badgeColor,
    required bool showLineBelow,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: iconBg,
              child: Icon(icon, size: 17, color: Colors.white),
            ),
            if (showLineBelow)
              Container(
                width: 2,
                height: 24,
                margin: const EdgeInsets.symmetric(vertical: 3),
                color: const Color(0xFFCBD5E1),
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: MoovColors.navy),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 11.5, color: MoovColors.muted),
                ),
              ],
            ),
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
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: badgeColor),
          ),
        ),
      ],
    );
  }
}
