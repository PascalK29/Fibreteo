import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/zone_weather.dart';

/// Carte stylisee des 14 communes du Grand Abidjan et de la Lagune Ebrie (fidele a mobile_mockup.jpg)
class AbidjanMapWidget extends StatelessWidget {
  final List<ZoneWeather> zones;
  final String selectedZoneSlug;
  final ValueChanged<String> onSelectZone;

  const AbidjanMapWidget({
    super.key,
    required this.zones,
    required this.selectedZoneSlug,
    required this.onSelectZone,
  });

  static const Map<String, Offset> _coords = {
    'anyama': Offset(0.50, 0.10),
    'abobo': Offset(0.49, 0.25),
    'songon': Offset(0.10, 0.42),
    'yopougon': Offset(0.24, 0.45),
    'attecoube': Offset(0.36, 0.50),
    'adjame': Offset(0.45, 0.41),
    'cocody': Offset(0.64, 0.36),
    'bingerville': Offset(0.84, 0.35),
    'plateau': Offset(0.49, 0.52),
    'treichville': Offset(0.48, 0.67),
    'marcory': Offset(0.61, 0.67),
    'koumassi': Offset(0.74, 0.69),
    'port-bouet': Offset(0.74, 0.84),
    'grand-bassam': Offset(0.90, 0.83),
  };

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 215,
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFFEAF2FA),
          border: Border.all(color: MoovColors.border),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;

            return Stack(
              children: [
                CustomPaint(
                  size: Size(w, h),
                  painter: _LagoonMapPainter(),
                ),
                // Boussole Nord en haut a droite
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      shape: BoxShape.circle,
                      boxShadow: const [
                        BoxShadow(color: Color(0x18000000), blurRadius: 4),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'N',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: MoovColors.navy,
                      ),
                    ),
                  ),
                ),
                // Etiquette Lagune Ebrie
                Positioned(
                  left: w * 0.14,
                  top: h * 0.63,
                  child: Transform.rotate(
                    angle: -0.22,
                    child: const Text(
                      'Lagune Ébrié',
                      style: TextStyle(
                        fontSize: 10,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                  ),
                ),
                // Zones cliquables
                ...zones.map((z) {
                  final pos = _coords[z.slug] ?? const Offset(0.5, 0.5);
                  final isSelected = z.slug == selectedZoneSlug;
                  final zoneColor = MoovColors.forWeather(z.currentWeather);
                  final left = (pos.dx * w - (isSelected ? 38 : 26)).clamp(4.0, w - 78.0);
                  final top = (pos.dy * h - 18).clamp(4.0, h - 34.0);

                  return Positioned(
                    left: left,
                    top: top,
                    child: GestureDetector(
                      onTap: () => onSelectZone(z.slug),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: isSelected ? 8 : 6,
                          vertical: isSelected ? 4 : 3,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? MoovColors.navy
                              : zoneColor.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white,
                            width: isSelected ? 2 : 1.2,
                          ),
                          boxShadow: const [
                            BoxShadow(color: Color(0x22000000), blurRadius: 4, offset: Offset(0, 1)),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isSelected) ...[
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF38BDF8),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              isSelected ? 'Vous · ${z.name}' : z.name,
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LagoonMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Fond terre claire
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = const Color(0xFFF1F6FB),
    );

    // Lagune Ebrie
    final lagoon = Path()
      ..moveTo(0, size.height * 0.62)
      ..quadraticBezierTo(size.width * 0.25, size.height * 0.56, size.width * 0.48, size.height * 0.61)
      ..quadraticBezierTo(size.width * 0.72, size.height * 0.54, size.width, size.height * 0.60)
      ..lineTo(size.width, size.height * 0.76)
      ..quadraticBezierTo(size.width * 0.66, size.height * 0.72, size.width * 0.40, size.height * 0.76)
      ..quadraticBezierTo(size.width * 0.18, size.height * 0.73, 0, size.height * 0.78)
      ..close();

    canvas.drawPath(lagoon, Paint()..color = const Color(0xFF93C5FD).withValues(alpha: 0.72));

    // Ocean Atlantique
    final ocean = Path()
      ..moveTo(0, size.height * 0.89)
      ..quadraticBezierTo(size.width * 0.5, size.height * 0.86, size.width, size.height * 0.90)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(ocean, Paint()..color = const Color(0xFF60A5FA).withValues(alpha: 0.62));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
