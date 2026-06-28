// lib/services/capteur_ppg.dart
//
// Mesure PPG simulée — le plugin camera a été retiré pour alléger le build.
// Les méthodes de simulation restent fonctionnelles pour la démo.

import 'dart:async';
import 'dart:math';

class CapteurPpg {
  static const Duration dureeMesure = Duration(seconds: 15);

  bool get estInitialise => true;

  Future<void> initialiser() async {
    await Future.delayed(const Duration(milliseconds: 200));
  }

  /// Simule une mesure PPG avec progression.
  Future<int> mesurer({void Function(double)? onProgression}) async {
    final debut = DateTime.now();
    while (DateTime.now().difference(debut) < dureeMesure) {
      await Future.delayed(const Duration(milliseconds: 200));
      final t = DateTime.now().difference(debut).inMilliseconds /
          dureeMesure.inMilliseconds;
      onProgression?.call(t.clamp(0.0, 1.0));
    }
    return simulerBpm();
  }

  /// Fréquence cardiaque simulée (60–100 bpm)
  static int simulerBpm() => 60 + Random().nextInt(40);

  /// Température corporelle simulée (~36.5–37.3 °C)
  static double simulerTemperature() =>
      double.parse((36.5 + Random().nextDouble() * 0.8).toStringAsFixed(1));

  /// SpO2 simulée (95–99 %)
  static double simulerSpO2() => (95 + Random().nextInt(5)).toDouble();

  Future<void> liberer() async {}
}
