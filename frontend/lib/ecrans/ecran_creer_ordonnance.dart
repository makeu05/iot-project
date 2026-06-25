// lib/ecrans/ecran_creer_ordonnance.dart
//
// Écran MÉDECIN — création d'une ordonnance numérique (UC16).
// À ouvrir depuis le dossier d'un patient :
//   Navigator.push(context, MaterialPageRoute(
//     builder: (_) => EcranCreerOrdonnance(
//       patientId: patient.id, patientNom: '${patient.prenom} ${patient.nom}')));

import 'package:flutter/material.dart';
import '../constantes/constantes_app.dart';
import '../modeles/ordonnance.dart';
import '../services/service_ordonnances.dart';

class EcranCreerOrdonnance extends StatefulWidget {
  final String patientId;
  final String patientNom;

  const EcranCreerOrdonnance({
    Key? key,
    required this.patientId,
    required this.patientNom,
  }) : super(key: key);

  @override
  State<EcranCreerOrdonnance> createState() => _EcranCreerOrdonnanceState();
}

class _LigneMedicament {
  final medication = TextEditingController();
  final dosage = TextEditingController();
  final frequency = TextEditingController();
  final duration = TextEditingController();

  void dispose() {
    medication.dispose();
    dosage.dispose();
    frequency.dispose();
    duration.dispose();
  }
}

class _EcranCreerOrdonnanceState extends State<EcranCreerOrdonnance> {
  final _diagnostic = TextEditingController();
  final _notes = TextEditingController();
  final List<_LigneMedicament> _lignes = [_LigneMedicament()];
  bool _envoi = false;

  @override
  void dispose() {
    _diagnostic.dispose();
    _notes.dispose();
    for (final l in _lignes) {
      l.dispose();
    }
    super.dispose();
  }

  void _ajouterLigne() => setState(() => _lignes.add(_LigneMedicament()));

  void _retirerLigne(int i) {
    if (_lignes.length == 1) return;
    setState(() {
      _lignes[i].dispose();
      _lignes.removeAt(i);
    });
  }

  Future<void> _enregistrer() async {
    final items = _lignes
        .where((l) => l.medication.text.trim().isNotEmpty)
        .map((l) => Medicament(
              medication: l.medication.text.trim(),
              dosage: l.dosage.text.trim(),
              frequency: l.frequency.text.trim(),
              duration: l.duration.text.trim(),
            ))
        .toList();

    if (items.isEmpty) {
      _toast('Ajoute au moins un médicament', erreur: true);
      return;
    }

    setState(() => _envoi = true);
    try {
      final ord = await ServiceOrdonnances.creer(
        patientId: widget.patientId,
        diagnosis: _diagnostic.text.trim(),
        notes: _notes.text.trim(),
        items: items,
      );
      if (ord != null && mounted) {
        _toast('Ordonnance créée et envoyée au patient');
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      _toast('$e', erreur: true);
    } finally {
      if (mounted) setState(() => _envoi = false);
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
    return Scaffold(
      appBar: AppBar(title: const Text('Nouvelle ordonnance')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Patient : ${widget.patientNom}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 16),
            TextField(
              controller: _diagnostic,
              decoration: const InputDecoration(
                labelText: 'Diagnostic',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Médicaments',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            ...List.generate(_lignes.length, (i) => _carteMedicament(i)),
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: _ajouterLigne,
              icon: const Icon(Icons.add),
              label: const Text('Ajouter un médicament'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notes,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notes (optionnel)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _envoi ? null : _enregistrer,
                style: ElevatedButton.styleFrom(
                  backgroundColor: ConstantesApp.couleurPrimaire,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: _envoi
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Text('Créer et envoyer'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _carteMedicament(int i) {
    final l = _lignes[i];
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: l.medication,
                    decoration: const InputDecoration(
                      labelText: 'Médicament *',
                      isDense: true,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _retirerLigne(i),
                  icon: const Icon(Icons.delete_outline,
                      color: ConstantesApp.couleurErreur),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: l.dosage,
                    decoration: const InputDecoration(
                        labelText: 'Posologie', isDense: true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: l.frequency,
                    decoration: const InputDecoration(
                        labelText: 'Fréquence', isDense: true),
                  ),
                ),
              ],
            ),
            TextField(
              controller: l.duration,
              decoration:
                  const InputDecoration(labelText: 'Durée', isDense: true),
            ),
          ],
        ),
      ),
    );
  }
}