// lib/ecrans/ecran_donnees_vitales.dart
//
// Écran de collecte + visualisation des constantes vitales.
//  - Au chargement : récupère la dernière mesure (GET /vitals/me/latest).
//  - Bouton « Simuler » : POST /watch/simulate (zéro matériel).
//  - Bouton « Mesurer ma FC » : PPG caméra réel → POST /vitals/me.

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../constantes/constantes_app.dart';
import '../modeles/mesure_vitale.dart';
import '../services/service_vitales.dart';
import '../services/capteur_ppg.dart';
import '../widgets/carte_donnees_vitales.dart';
import '../widgets/carte_donnees_statiques.dart';

class EcranDonneesVitales extends StatefulWidget {
  const EcranDonneesVitales({Key? key}) : super(key: key);

  @override
  State<EcranDonneesVitales> createState() => _EcranDonneesVitalesState();
}

class _EcranDonneesVitalesState extends State<EcranDonneesVitales> {
  MesureVitale? _mesure;
  bool _chargement = true;
  bool _occupe = false;

  @override
  void initState() {
    super.initState();
    _chargerDerniere();
  }

  Future<void> _chargerDerniere() async {
    setState(() => _chargement = true);
    try {
      final m = await ServiceVitales.derniere();
      if (mounted) setState(() => _mesure = m);
    } catch (_) {
      // silencieux : la carte affichera '--'
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _simuler() async {
    setState(() => _occupe = true);
    try {
      final m = await ServiceVitales.simuler(count: 1);
      if (m != null && mounted) {
        setState(() => _mesure = m);
        _toast('Mesure simulée enregistrée');
      } else {
        _toast('Échec de la simulation', erreur: true);
      }
    } catch (e) {
      _toast('Erreur : $e', erreur: true);
    } finally {
      if (mounted) setState(() => _occupe = false);
    }
  }

  Future<void> _mesurerPpg() async {
    // 1. Permission caméra
    final statut = await Permission.camera.request();
    if (!statut.isGranted) {
      _toast('Permission caméra refusée', erreur: true);
      return;
    }

    final capteur = CapteurPpg();
    setState(() => _occupe = true);
    final progression = ValueNotifier<double>(0);

    try {
      await capteur.initialiser();

      // Dialog d'instruction + progression
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => _DialogMesure(progression: progression),
        );
      }

      final fc = await capteur.mesurer(
        onProgression: (p) => progression.value = p,
      );

      if (mounted) Navigator.of(context).pop(); // ferme le dialog

      // Construit la mesure : FC réelle + température/SpO2 simulées
      final mesure = MesureVitale(
        heartRate: fc.toDouble(),
        temperature: CapteurPpg.simulerTemperature(),
        spO2: CapteurPpg.simulerSpO2(),
        source: 'camera_ppg',
        deviceId: 'NOTE9_CAMERA',
      );

      final enregistree = await ServiceVitales.enregistrer(mesure);
      if (mounted) {
        setState(() => _mesure = enregistree ?? mesure);
        _toast('Fréquence cardiaque mesurée : $fc bpm');
      }
    } catch (e) {
      if (mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
      _toast('Mesure impossible : $e', erreur: true);
    } finally {
      await capteur.liberer();
      progression.dispose();
      if (mounted) setState(() => _occupe = false);
    }
  }

  void _toast(String msg, {bool erreur = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: erreur ? ConstantesApp.couleurErreur : null,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _chargerDerniere,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Vos données de santé',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),

              if (_chargement)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                CarteDonneesVitales(
                  heartRate: _mesure?.heartRate,
                  steps: _mesure?.steps,
                  temperature: _mesure?.temperature,
                  spO2: _mesure?.spO2,
                  enDirect: _mesure != null,
                ),

              const SizedBox(height: 20),

              // Boutons de collecte
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _occupe ? null : _simuler,
                      icon: const Icon(Icons.watch),
                      label: const Text('Simuler'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _occupe ? null : _mesurerPpg,
                      icon: const Icon(Icons.favorite),
                      label: const Text('Mesurer ma FC'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ConstantesApp.couleurPrimaire,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),
              const CarteDonneesStatiques(),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}

// Dialog affiché pendant la mesure PPG.
class _DialogMesure extends StatelessWidget {
  final ValueNotifier<double> progression;
  const _DialogMesure({required this.progression});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Mesure en cours'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Pose ton doigt sur la caméra arrière (avec le flash) '
            'et reste immobile.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ValueListenableBuilder<double>(
            valueListenable: progression,
            builder: (_, p, __) => Column(
              children: [
                LinearProgressIndicator(value: p),
                const SizedBox(height: 8),
                Text('${(p * 100).round()} %'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}