// lib/services/capteur_ppg.dart
//
// Mesure RÉELLE de la fréquence cardiaque par photopléthysmographie (PPG) :
// le patient pose son doigt sur la caméra arrière, flash en torche. La
// luminosité du plan Y oscille au rythme du pouls → comptage des pics.
// Fonctionne sur le Note 9 (et la plupart des smartphones), sans dépendre
// du capteur optique Samsung verrouillé.
//
// Dépendance à ajouter dans pubspec.yaml :
//   camera: ^0.11.0
//
// Permission Android (AndroidManifest.xml) :
//   <uses-permission android:name="android.permission.CAMERA"/>
// Permission iOS (Info.plist) :
//   <key>NSCameraUsageDescription</key><string>Mesure de la fréquence cardiaque</string>

import 'dart:async';
import 'dart:math';
import 'package:camera/camera.dart';

class CapteurPpg {
  CameraController? _controller;
  final List<_Echantillon> _echantillons = [];
  bool _enMesure = false;

  static const Duration dureeMesure = Duration(seconds: 15);

  bool get estInitialise =>
      _controller != null && _controller!.value.isInitialized;

  Future<void> initialiser() async {
    final cameras = await availableCameras();
    final arriere = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );
    _controller = CameraController(
      arriere,
      ResolutionPreset.low,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );
    await _controller!.initialize();
    await _controller!.setFlashMode(FlashMode.torch);
  }

  /// Mesure PPG. [onProgression] est appelé entre 0.0 et 1.0 pour l'UI.
  /// Retourne la fréquence cardiaque estimée (bpm).
  Future<int> mesurer({void Function(double)? onProgression}) async {
    if (!estInitialise) {
      throw StateError('Caméra non initialisée — appelle initialiser() d\'abord.');
    }
    _echantillons.clear();
    _enMesure = true;

    await _controller!.startImageStream(_traiterImage);

    final debut = DateTime.now();
    while (DateTime.now().difference(debut) < dureeMesure) {
      await Future.delayed(const Duration(milliseconds: 200));
      final t = DateTime.now().difference(debut).inMilliseconds /
          dureeMesure.inMilliseconds;
      onProgression?.call(t.clamp(0.0, 1.0));
    }

    _enMesure = false;
    await _controller!.stopImageStream();
    return _estimerBpm();
  }

  void _traiterImage(CameraImage image) {
    if (!_enMesure) return;
    final planY = image.planes[0].bytes;
    int somme = 0;
    int n = 0;
    for (int i = 0; i < planY.length; i += 16) {
      somme += planY[i];
      n++;
    }
    _echantillons.add(_Echantillon(DateTime.now(), somme / n));
  }

  int _estimerBpm() {
    if (_echantillons.length < 30) {
      throw StateError(
          'Signal insuffisant — vérifie que le doigt couvre bien la caméra.');
    }
    final valeurs = _echantillons.map((e) => e.valeur).toList();
    final lisse = _moyenneMobile(valeurs, 5);
    final moyenne = lisse.reduce((a, b) => a + b) / lisse.length;
    final centre = lisse.map((v) => v - moyenne).toList();

    int battements = 0;
    for (int i = 1; i < centre.length; i++) {
      if (centre[i - 1] <= 0 && centre[i] > 0) {
        battements++;
      }
    }

    final secondes =
        _echantillons.last.t.difference(_echantillons.first.t).inMilliseconds /
            1000.0;
    if (secondes <= 0) return 0;
    final bpm = (battements / secondes) * 60.0;
    return bpm.clamp(40, 200).round();
  }

  List<double> _moyenneMobile(List<double> data, int fenetre) {
    final out = <double>[];
    for (int i = 0; i < data.length; i++) {
      final debut = max(0, i - fenetre ~/ 2);
      final finIdx = min(data.length, i + fenetre ~/ 2 + 1);
      double s = 0;
      for (int j = debut; j < finIdx; j++) {
        s += data[j];
      }
      out.add(s / (finIdx - debut));
    }
    return out;
  }

  /// Température corporelle SIMULÉE (~36.5–37.3 °C) — pas de capteur sur le Note 9.
  static double simulerTemperature() =>
      double.parse((36.5 + Random().nextDouble() * 0.8).toStringAsFixed(1));

  /// SpO2 SIMULÉE (95–99 %) — capteur optique Samsung non accessible aux apps tierces.
  static double simulerSpO2() => (95 + Random().nextInt(5)).toDouble();

  Future<void> liberer() async {
    if (_controller != null) {
      await _controller!.setFlashMode(FlashMode.off);
      await _controller!.dispose();
      _controller = null;
    }
  }
}

class _Echantillon {
  final DateTime t;
  final double valeur;
  _Echantillon(this.t, this.valeur);
}