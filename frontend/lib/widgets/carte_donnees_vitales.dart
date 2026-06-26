// lib/widgets/carte_donnees_vitales.dart
//
// Affiche les constantes vitales. Désormais paramétrée : reçoit une mesure
// réelle (ou null). Si null, affiche '--' au lieu de valeurs en dur.

import 'package:flutter/material.dart';
import '../constantes/constantes_app.dart';

class CarteDonneesVitales extends StatelessWidget {
  final double? heartRate;
  final int? steps;
  final double? temperature;
  final double? spO2;
  final bool enDirect;

  const CarteDonneesVitales({
    super.key,
    this.heartRate,
    this.steps,
    this.temperature,
    this.spO2,
    this.enDirect = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Constantes Vitales',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: ConstantesApp.couleurTexteClair,
              ),
            ),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: enDirect
                        ? const Color(0xFF34A853)
                        : Colors.grey.shade400,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  enDirect ? 'En direct' : 'Hors ligne',
                  style: TextStyle(
                    fontSize: 12,
                    color: enDirect
                        ? const Color(0xFF34A853)
                        : Colors.grey.shade500,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildCarteBPM()),
            const SizedBox(width: 12),
            Expanded(child: _buildCarteNbrePas()),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildCarteTemperature()),
            const SizedBox(width: 12),
            Expanded(child: _buildCarteSpO2()),
          ],
        ),
      ],
    );
  }

  // Statut FC aligné sur les seuils backend (utils/vitals.ts : 50–120).
  ({String label, Color couleur}) _statutFc(double? fc) {
    if (fc == null) return (label: '—', couleur: Colors.grey);
    if (fc > 120) return (label: 'Élevé', couleur: const Color(0xFFE53935));
    if (fc < 50) return (label: 'Bas', couleur: const Color(0xFFFB8C00));
    return (label: 'Normal', couleur: const Color(0xFF34A853));
  }

  Widget _buildCarteBPM() {
    final statut = _statutFc(heartRate);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _carteDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _iconeVitale(Icons.favorite, const Color(0xFFE53935)),
              const SizedBox(width: 6),
              const Text('Nbre BPM',
                  style: TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                      color: ConstantesApp.couleurTexteClair)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(heartRate != null ? heartRate!.round().toString() : '--',
                  style: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              _badgeStatut(statut.label, statut.couleur),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 28,
            child: CustomPaint(
              size: const Size(double.infinity, 28),
              painter: _SparklinePainter(color: const Color(0xFFE53935)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCarteNbrePas() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _carteDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _iconeVitale(Icons.directions_run, const Color(0xFF00ACC1)),
              const SizedBox(width: 6),
              const Text('Pas journaliers',
                  style: TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                      color: ConstantesApp.couleurTexteClair)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(steps != null ? steps.toString() : '--',
                  style: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(width: 4),
              const Text('pas',
                  style: TextStyle(
                      fontSize: 16,
                      color: ConstantesApp.couleurTexteClair,
                      fontWeight: FontWeight.w500)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ((steps ?? 0) / 10000).clamp(0.0, 1.0),
              backgroundColor: const Color(0xFF00ACC1).withValues(alpha: 0.15),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(Color(0xFF00ACC1)),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _buildCarteTemperature() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _carteDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _iconeVitale(Icons.thermostat, const Color(0xFFFB8C00)),
              const SizedBox(width: 6),
              const Text('Température',
                  style: TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                      color: ConstantesApp.couleurTexteClair)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            temperature != null
                ? '${temperature!.toStringAsFixed(1)}°C'
                : '--',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildCarteSpO2() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _carteDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _iconeVitale(Icons.air, const Color(0xFF3949AB)),
              const SizedBox(width: 6),
              const Text('SpO2',
                  style: TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                      color: ConstantesApp.couleurTexteClair)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            spO2 != null ? '${spO2!.round()}%' : '--',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  // ─── Helpers ───────────────────────────────────────────────────────────────

  static BoxDecoration _carteDecoration() => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: ConstantesApp.couleurOmbre.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      );

  static Widget _iconeVitale(IconData icon, Color color,
      {double size = 16, double padding = 6}) {
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: color, size: size),
    );
  }

  static Widget _badgeStatut(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 11, color: color, fontWeight: FontWeight.w600)),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final Color color;
  const _SparklinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    const points = [0.5, 0.45, 0.55, 0.2, 0.9, 0.3, 0.6, 0.45, 0.5];
    final path = Path();
    for (int i = 0; i < points.length; i++) {
      final x = size.width * i / (points.length - 1);
      final y = size.height * (1 - points[i]);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}