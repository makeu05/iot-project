// lib/ecrans/ecran_detail_ordonnance.dart
//
// Détail d'une ordonnance + ouverture/téléchargement du PDF signé.
// Dépendance : url_launcher: ^6.3.0

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constantes/constantes_app.dart';
import '../modeles/ordonnance.dart';

class EcranDetailOrdonnance extends StatelessWidget {
  final Ordonnance ordonnance;

  const EcranDetailOrdonnance({Key? key, required this.ordonnance})
      : super(key: key);

  String? get _urlPdf {
    if (ordonnance.pdfUrl == null) return null;
    // urlApi = http://host:3000/api  →  base = http://host:3000
    final base = ConstantesApp.urlApi.replaceAll('/api', '');
    return '$base${ordonnance.pdfUrl}';
  }

  Future<void> _ouvrirPdf(BuildContext context) async {
    final url = _urlPdf;
    if (url == null) return;
    final ok = await launchUrl(Uri.parse(url),
        mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d\'ouvrir le PDF')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('dd MMMM yyyy', 'fr').format(ordonnance.createdAt);
    return Scaffold(
      appBar: AppBar(title: const Text('Ordonnance')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(ordonnance.nomMedecin ?? 'Médecin',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            if (ordonnance.specialiteMedecin != null)
              Text(ordonnance.specialiteMedecin!,
                  style: const TextStyle(
                      color: ConstantesApp.couleurTexteClair)),
            Text(date,
                style:
                    const TextStyle(color: ConstantesApp.couleurTexteClair)),
            if (ordonnance.diagnosis != null &&
                ordonnance.diagnosis!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Diagnostic : ${ordonnance.diagnosis}'),
            ],
            const Divider(height: 28),
            const Text('Médicaments',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...ordonnance.items.map(_ligneMedicament),
            if (ordonnance.notes != null && ordonnance.notes!.isNotEmpty) ...[
              const Divider(height: 28),
              Text('Notes : ${ordonnance.notes}',
                  style: const TextStyle(
                      color: ConstantesApp.couleurTexteClair)),
            ],
            if (ordonnance.signature != null) ...[
              const SizedBox(height: 20),
              const Text('Signature numérique',
                  style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.bold)),
              Text(ordonnance.signature!,
                  style: const TextStyle(
                      fontSize: 10,
                      color: ConstantesApp.couleurTexteClair)),
            ],
            const SizedBox(height: 28),
            if (_urlPdf != null)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _ouvrirPdf(context),
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('Ouvrir le PDF'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ConstantesApp.couleurPrimaire,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _ligneMedicament(Medicament m) {
    final details = [
      if (m.dosage != null && m.dosage!.isNotEmpty) m.dosage,
      if (m.frequency != null && m.frequency!.isNotEmpty) m.frequency,
      if (m.duration != null && m.duration!.isNotEmpty) m.duration,
    ].whereType<String>().join('  •  ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('• ${m.medication}',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          if (details.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Text(details,
                  style: const TextStyle(
                      color: ConstantesApp.couleurTexteClair, fontSize: 13)),
            ),
        ],
      ),
    );
  }
}