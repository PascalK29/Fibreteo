import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'providers/fibreteo_provider.dart';
import 'screens/diagnostic_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/virtual_box_screen.dart';
import 'screens/weather_screen.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => FibreteoProvider()..loadAll(),
      child: const MoovFibreteoApp(),
    ),
  );
}

class MoovFibreteoApp extends StatelessWidget {
  const MoovFibreteoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Moov Fibrétéo',
      debugShowCheckedModeBanner: false,
      theme: buildMoovTheme(),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    DiagnosticScreen(),
    WeatherScreen(),
    VirtualBoxScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FibreteoProvider>();
    final currentZoneName = provider.selectedZone?.name ?? 'Cocody';
    final alertCount = provider.alerts.length;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: MoovColors.orange,
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: const Text(
                'M',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Moov',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: MoovColors.navy,
                    height: 1.0,
                  ),
                ),
                Text(
                  'FIBRE',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: MoovColors.orange,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => setState(() => _currentIndex = 3),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_on, size: 14, color: MoovColors.navy),
                  const SizedBox(width: 4),
                  Text(
                    'Abidjan, $currentZoneName',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: MoovColors.navy,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: () => setState(() => _currentIndex = 3),
            icon: Badge(
              isLabelVisible: alertCount > 0,
              label: Text('$alertCount'),
              backgroundColor: MoovColors.orange,
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
        ],
      ),
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        backgroundColor: MoovColors.surface,
        indicatorColor: MoovColors.blue.withValues(alpha: 0.12),
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.speed_outlined),
            selectedIcon: Icon(Icons.speed_rounded, color: MoovColors.blue),
            label: 'Diagnostic',
          ),
          NavigationDestination(
            icon: Icon(Icons.cloud_outlined),
            selectedIcon: Icon(Icons.cloud_rounded, color: MoovColors.blue),
            label: 'Météo Fibre',
          ),
          NavigationDestination(
            icon: Icon(Icons.router_outlined),
            selectedIcon: Icon(Icons.router_rounded, color: MoovColors.blue),
            label: 'Box',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded, color: MoovColors.blue),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
