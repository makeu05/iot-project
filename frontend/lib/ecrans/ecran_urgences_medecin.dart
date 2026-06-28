// lib/ecrans/ecran_urgences_medecin.dart
//
// Écran MÉDECIN — urgences des patients suivis (UC33). Localisation via
// l'app Maps du téléphone (url_launcher), appel direct, résolution.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constantes/constantes_app.dart';
import '../modeles/urgence.dart';
import '../services/service_urgence.dart';

class EcranUrgencesMedecin extends StatefulWidget {
  const EcranUrgencesMedecin({super.key});

  @override
  State<EcranUrgencesMedecin> createState() => _EcranUrgencesMedecinState();
}

class _EcranUrgencesMedecinState extends State<EcranUrgencesMedecin> {
  late Future<List<AlerteUrgence>> _futur;

  @override
  void initState() {
    super.initState();
    _futur = ServiceUrgence.pourMedecin();
  }

  Future<void> _rafraichir() async {
    setState(() {
      _futur = ServiceUrgence.pourMedecin();
    });
    await _futur;
  }

  Future<void> _ouvrirCarte(AlerteUrgence a) async {
    if (!a.aPosition) return;
    final url = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${a.latitude},${a.longitude}');
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  Future<void> _appeler(String phone) async {
    await launchUrl(Uri.parse('tel:$phone'));
  }

  Future<void> _resoudre(AlerteUrgence a) async {
    await ServiceUrgence.resoudre(a.id);
    _rafraichir();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Urgences'),
        backgroundColor: ConstantesApp.couleurErreur,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _rafraichir,
        child: FutureBuilder<List<AlerteUrgence>>(
          future: _futur,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final liste = snap.data ?? [];
            if (liste.isEmpty) {
              return ListView(
                children: const [
                  Padding(
                    padding: EdgeInsets.only(top: 120),
                    child: Center(
                      child: Text('Aucune urgence',
                          style: TextStyle(
                              color: ConstantesApp.couleurTexteClair)),
                    ),
                  ),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: liste.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _carte(liste[i]),
            );
          },
        ),
      ),
    );
  }

  Widget _carte(AlerteUrgence a) {
    final heure = DateFormat('dd MMM yyyy • HH:mm', 'fr').format(a.createdAt);
    final ouverte = a.estOuverte;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: ouverte ? ConstantesApp.couleurErreur : Colors.transparent,
          width: ouverte ? 1.4 : 0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.sos,
                    color: ouverte
                        ? ConstantesApp.couleurErreur
                        : ConstantesApp.couleurTexteClair),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    a.patientNom ?? 'Patient',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: ouverte
                        ? ConstantesApp.couleurErreur.withValues(alpha: 0.12)
                        : ConstantesApp.couleurSecondaire.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    ouverte ? 'OUVERTE' : 'Résolue',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: ouverte
                          ? ConstantesApp.couleurErreur
                          : ConstantesApp.couleurSecondaire,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(heure,
                style: const TextStyle(
                    color: ConstantesApp.couleurTexteClair, fontSize: 12)),
            if (a.message != null && a.message!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(a.message!),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                if (a.aPosition)
                  OutlinedButton.icon(
                    onPressed: () => _ouvrirCarte(a),
                    icon: const Icon(Icons.location_on, size: 18),
                    label: const Text('Carte'),
                  )
                else
                  const Text('Position non disponible',
                      style: TextStyle(
                          fontSize: 12,
                          color: ConstantesApp.couleurTexteClair)),
                if (a.patientPhone != null && a.patientPhone!.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () => _appeler(a.patientPhone!),
                    icon: const Icon(Icons.call, size: 18),
                    label: const Text('Appeler'),
                  ),
                if (ouverte)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ConstantesApp.couleurSecondaire,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => _resoudre(a),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Résolue'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}