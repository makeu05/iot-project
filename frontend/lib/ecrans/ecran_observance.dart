// lib/ecrans/ecran_observance.dart
//
// Écran PATIENT — mon traitement du jour (Module 8). Coche « Pris » / « Sauté »
// pour chaque médicament actif ; affiche le taux d'observance.

import 'package:flutter/material.dart';
import '../constantes/constantes_app.dart';
import '../modeles/observance.dart';
import '../services/service_observance.dart';

class EcranObservance extends StatefulWidget {
  const EcranObservance({super.key});

  @override
  State<EcranObservance> createState() => _EcranObservanceState();
}

class _EcranObservanceState extends State<EcranObservance> {
  List<MedicamentJour> _meds = [];
  int? _adherence;
  bool _chargement = true;
  final Set<String> _enCours = {}; // items en cours d'enregistrement

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() => _chargement = true);
    try {
      final meds = await ServiceObservance.aujourdhui();
      final adh = await ServiceObservance.monAdherence();
      if (!mounted) return;
      setState(() {
        _meds = meds;
        _adherence = adh;
      });
    } catch (_) {
      // liste vide en cas d'erreur
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _marquer(MedicamentJour m, String status) async {
    setState(() => _enCours.add(m.prescriptionItemId));
    try {
      final ok = await ServiceObservance.marquer(
        prescriptionItemId: m.prescriptionItemId,
        status: status,
      );
      if (ok && mounted) {
        setState(() {
          final i = _meds.indexWhere(
              (x) => x.prescriptionItemId == m.prescriptionItemId);
          if (i != -1) _meds[i] = _meds[i].copierAvecStatut(status);
        });
        // rafraîchit le taux après enregistrement
        final adh = await ServiceObservance.monAdherence();
        if (mounted) setState(() => _adherence = adh);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Échec de l\'enregistrement')),
        );
      }
    } finally {
      if (mounted) setState(() => _enCours.remove(m.prescriptionItemId));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ConstantesApp.couleurFond,
      appBar: AppBar(
        title: const Text('Mon traitement'),
        backgroundColor: ConstantesApp.couleurPrimaire,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _charger,
        child: _chargement
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _enteteAdherence(),
                  const SizedBox(height: 16),
                  const Text(
                    'Médicaments du jour',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (_meds.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Aucun médicament actif. Vos traitements en cours '
                          'apparaîtront ici.',
                          style: TextStyle(
                              color: ConstantesApp.couleurTexteClair),
                        ),
                      ),
                    )
                  else
                    ..._meds.map(_carteMed),
                ],
              ),
      ),
    );
  }

  Widget _enteteAdherence() {
    final pct = _adherence;
    final couleur = pct == null
        ? ConstantesApp.couleurTexteClair
        : pct >= 80
            ? ConstantesApp.couleurSecondaire
            : pct >= 50
                ? ConstantesApp.couleurAlerte
                : ConstantesApp.couleurErreur;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.medication_liquid, color: couleur, size: 36),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Taux d\'observance',
                    style: TextStyle(
                        color: ConstantesApp.couleurTexteClair, fontSize: 13)),
                const SizedBox(height: 2),
                Text(
                  pct == null ? '—' : '$pct %',
                  style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: couleur),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _carteMed(MedicamentJour m) {
    final enCours = _enCours.contains(m.prescriptionItemId);
    final sous = [
      if (m.dosage != null) m.dosage,
      if (m.frequency != null) m.frequency,
    ].whereType<String>().join(' • ');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(m.medication,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16)),
            if (sous.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(sous,
                  style: const TextStyle(
                      color: ConstantesApp.couleurTexteClair, fontSize: 13)),
            ],
            if (m.instructions != null && m.instructions!.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(m.instructions!,
                  style: const TextStyle(
                      fontStyle: FontStyle.italic, fontSize: 12)),
            ],
            const SizedBox(height: 10),
            if (enCours)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: _boutonStatut(
                      libelle: 'Pris',
                      icone: Icons.check_circle,
                      actif: m.estPris,
                      couleur: ConstantesApp.couleurSecondaire,
                      onTap: () => _marquer(m, 'TAKEN'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _boutonStatut(
                      libelle: 'Sauté',
                      icone: Icons.cancel,
                      actif: m.estSaute,
                      couleur: ConstantesApp.couleurErreur,
                      onTap: () => _marquer(m, 'SKIPPED'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _boutonStatut({
    required String libelle,
    required IconData icone,
    required bool actif,
    required Color couleur,
    required VoidCallback onTap,
  }) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icone, size: 18, color: actif ? Colors.white : couleur),
      label: Text(libelle,
          style: TextStyle(color: actif ? Colors.white : couleur)),
      style: OutlinedButton.styleFrom(
        backgroundColor: actif ? couleur : Colors.transparent,
        side: BorderSide(color: couleur),
        padding: const EdgeInsets.symmetric(vertical: 10),
      ),
    );
  }
}
