import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constantes/constantes_app.dart';
import '../modeles/ordonnance.dart';

class EcranDetailOrdonnance extends StatelessWidget {
  final Ordonnance ordonnance;
  const EcranDetailOrdonnance({super.key, required this.ordonnance});

  String? get _urlPdf {
    if (ordonnance.pdfUrl == null) return null;
    final base = ConstantesApp.urlApi.replaceAll('/api', '');
    return '$base${ordonnance.pdfUrl}';
  }

  Future<void> _ouvrirPdf(BuildContext context) async {
    final url = _urlPdf;
    if (url == null) return;
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d\'ouvrir le PDF')),
      );
    }
  }

  Future<void> _copierLien(BuildContext context) async {
    final url = _urlPdf;
    if (url == null) return;
    await Clipboard.setData(ClipboardData(text: url));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lien PDF copié dans le presse-papiers'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('dd MMMM yyyy', 'fr').format(ordonnance.createdAt);
    final hasPdf = _urlPdf != null;
    final hasSig = ordonnance.signature != null && ordonnance.signature!.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ordonnance'),
        backgroundColor: ConstantesApp.couleurPrimaire,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── En-tête médecin ─────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ConstantesApp.couleurPrimaire.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: ConstantesApp.couleurPrimaire.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor:
                        ConstantesApp.couleurPrimaire.withValues(alpha: 0.1),
                    child: Icon(Icons.person,
                        color: ConstantesApp.couleurPrimaire),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ordonnance.nomMedecin ?? 'Médecin',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16)),
                        if (ordonnance.specialiteMedecin != null)
                          Text(ordonnance.specialiteMedecin!,
                              style: TextStyle(
                                  color: Colors.grey[600], fontSize: 13)),
                        Text(date,
                            style: TextStyle(
                                color: Colors.grey[500], fontSize: 12)),
                      ],
                    ),
                  ),
                  // Badge signature
                  if (hasSig)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: Colors.green.withValues(alpha: 0.4)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified, color: Colors.green, size: 14),
                          SizedBox(width: 4),
                          Text('Signée',
                              style: TextStyle(
                                  color: Colors.green,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            // ── Diagnostic ──────────────────────────────────────────────
            if (ordonnance.diagnosis != null &&
                ordonnance.diagnosis!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.medical_information,
                        color: Colors.orange, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('Diagnostic : ${ordonnance.diagnosis}',
                          style: const TextStyle(fontSize: 14)),
                    ),
                  ],
                ),
              ),
            ],

            // ── Médicaments ─────────────────────────────────────────────
            const SizedBox(height: 20),
            Row(
              children: [
                const Icon(Icons.medication,
                    color: ConstantesApp.couleurPrimaire, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Médicaments (${ordonnance.items.length})',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...ordonnance.items.asMap().entries.map((e) =>
                _ligneMedicament(e.value, e.key + 1)),

            // ── Durée prescription ───────────────────────────────────────
            if (ordonnance.durationDays != null) ...[
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.calendar_today,
                        size: 15, color: Colors.grey[600]),
                    const SizedBox(width: 6),
                    Text('Durée : ${ordonnance.durationDays} jours',
                        style:
                            TextStyle(color: Colors.grey[700], fontSize: 13)),
                  ],
                ),
              ),
            ],

            // ── Notes ────────────────────────────────────────────────────
            if (ordonnance.notes != null && ordonnance.notes!.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text('Notes du médecin',
                  style: TextStyle(
                      fontWeight: FontWeight.w600, color: Colors.grey[700])),
              const SizedBox(height: 6),
              Text(ordonnance.notes!,
                  style: TextStyle(color: Colors.grey[600], fontSize: 13)),
            ],

            const SizedBox(height: 28),
            const Divider(),
            const SizedBox(height: 16),

            // ── Boutons PDF ───────────────────────────────────────────────
            if (hasPdf) ...[
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _ouvrirPdf(context),
                      icon: const Icon(Icons.picture_as_pdf),
                      label: const Text('Ouvrir PDF'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ConstantesApp.couleurPrimaire,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: () => _copierLien(context),
                    icon: const Icon(Icons.copy, size: 18),
                    label: const Text('Copier lien'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ConstantesApp.couleurPrimaire,
                      side: BorderSide(
                          color: ConstantesApp.couleurPrimaire.withValues(alpha: 0.5)),
                      padding: const EdgeInsets.symmetric(
                          vertical: 14, horizontal: 16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.hourglass_top,
                        color: Colors.grey, size: 20),
                    SizedBox(width: 10),
                    Text('PDF en cours de génération...',
                        style: TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
            ],

            // ── Signature (compacte) ──────────────────────────────────────
            if (hasSig) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.lock, size: 12, color: Colors.grey),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Signature HMAC : ${ordonnance.signature!.substring(0, ordonnance.signature!.length.clamp(0, 20))}…',
                      style: const TextStyle(
                          fontSize: 10, color: Colors.grey),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _ligneMedicament(Medicament m, int numero) {
    final details = [
      if (m.dosage != null && m.dosage!.isNotEmpty) m.dosage,
      if (m.frequency != null && m.frequency!.isNotEmpty) m.frequency,
      if (m.duration != null && m.duration!.isNotEmpty) m.duration,
    ].whereType<String>().join('  •  ');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor:
                ConstantesApp.couleurPrimaire.withValues(alpha: 0.1),
            child: Text('$numero',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: ConstantesApp.couleurPrimaire)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.medication,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(details,
                      style: TextStyle(
                          color: Colors.grey[600], fontSize: 12)),
                ],
                if (m.instructions != null &&
                    m.instructions!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text('ℹ ${m.instructions}',
                      style: TextStyle(
                          color: Colors.blue[600],
                          fontSize: 12,
                          fontStyle: FontStyle.italic)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}