// lib/ecrans/ecran_rapport.dart
//
// UC06 – Export rapport PDF des constantes vitales.
// Charge les statistiques et l'historique depuis l'API, puis ouvre
// le PDF généré côté serveur via url_launcher.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constantes/constantes_app.dart';
import '../modeles/mesure_vitale.dart';
import '../services/service_api.dart';
import '../services/service_vitales.dart';

class EcranRapport extends StatefulWidget {
  const EcranRapport({super.key});

  @override
  State<EcranRapport> createState() => _EcranRapportState();
}

class _EcranRapportState extends State<EcranRapport> {
  int _periode = 7; // 7 ou 30 jours
  Map<String, dynamic>? _stats;
  List<MesureVitale> _historique = [];
  bool _chargement = true;
  bool _generationPdf = false;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() => _chargement = true);
    try {
      final results = await Future.wait([
        ServiceVitales.statistiques(days: _periode),
        ServiceVitales.historique(limit: 20),
      ]);
      if (mounted) {
        setState(() {
          _stats = results[0] as Map<String, dynamic>?;
          _historique = results[1] as List<MesureVitale>;
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _telechargerPdf() async {
    setState(() => _generationPdf = true);
    try {
      // Le backend génère le PDF et retourne l'URL du fichier statique
      final resp = await ServiceApi.get('/vitals/me/report?days=$_periode');
      final url = resp['data']?['url'] as String?;
      if (url == null) {
        _toast('Rapport non disponible', erreur: true);
        return;
      }
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        _toast('Impossible d\'ouvrir le rapport', erreur: true);
      }
    } catch (e) {
      _toast('Erreur : $e', erreur: true);
    } finally {
      if (mounted) setState(() => _generationPdf = false);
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
      appBar: AppBar(
        title: const Text('Rapport de Santé'),
        elevation: 0,
        actions: [
          if (!_chargement)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _charger,
              tooltip: 'Actualiser',
            ),
        ],
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _charger,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSelecteurPeriode(),
                    const SizedBox(height: 20),
                    if (_stats == null)
                      _buildAucuneDonnee()
                    else ...[
                      _buildResumeStat(),
                      const SizedBox(height: 20),
                      _buildBoutonPdf(),
                      const SizedBox(height: 24),
                      _buildHistorique(),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSelecteurPeriode() {
    return Row(
      children: [
        const Text(
          'Période :',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(width: 12),
        _boutonPeriode(7, '7 jours'),
        const SizedBox(width: 8),
        _boutonPeriode(30, '30 jours'),
      ],
    );
  }

  Widget _boutonPeriode(int jours, String label) {
    final selectionne = _periode == jours;
    return GestureDetector(
      onTap: () {
        if (_periode != jours) {
          setState(() => _periode = jours);
          _charger();
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selectionne ? ConstantesApp.couleurPrimaire : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selectionne
                ? ConstantesApp.couleurPrimaire
                : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selectionne ? Colors.white : ConstantesApp.couleurTexteClair,
            fontWeight:
                selectionne ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildResumeStat() {
    final hr = _stats?['heartRate'] as Map?;
    final temp = _stats?['temperature'] as Map?;
    final spo2 = _stats?['spO2'] as Map?;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Résumé des constantes vitales',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _carteStatVitale(
                icon: Icons.favorite,
                couleur: const Color(0xFFE53935),
                label: 'Fréquence cardiaque',
                valeurPrincipale: hr != null
                    ? '${(hr['avg'] as num?)?.round() ?? '--'} bpm'
                    : '--',
                details: hr != null
                    ? 'Min ${(hr['min'] as num?)?.round() ?? '--'} · Max ${(hr['max'] as num?)?.round() ?? '--'}'
                    : '',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _carteStatVitale(
                icon: Icons.thermostat,
                couleur: const Color(0xFFFB8C00),
                label: 'Température',
                valeurPrincipale: temp != null
                    ? '${((temp['avg'] as num?)?.toStringAsFixed(1) ?? '--')}°C'
                    : '--',
                details: '',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _carteStatVitale(
                icon: Icons.air,
                couleur: const Color(0xFF3949AB),
                label: 'SpO2',
                valeurPrincipale: spo2 != null
                    ? '${(spo2['avg'] as num?)?.round() ?? '--'}%'
                    : '--',
                details: 'Saturation en oxygène',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _carteStatVitale(
                icon: Icons.directions_run,
                couleur: const Color(0xFF00ACC1),
                label: 'Pas totaux',
                valeurPrincipale:
                    '${(_stats?['totalSteps'] as num?)?.toInt() ?? 0}',
                details: 'Sur $_periode jours',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _carteStatVitale({
    required IconData icon,
    required Color couleur,
    required String label,
    required String valeurPrincipale,
    required String details,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: couleur.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: couleur, size: 16),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: ConstantesApp.couleurTexteClair,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            valeurPrincipale,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (details.isNotEmpty)
            Text(
              details,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade500,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBoutonPdf() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _generationPdf ? null : _telechargerPdf,
        icon: _generationPdf
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.picture_as_pdf),
        label: Text(
          _generationPdf ? 'Génération...' : 'Télécharger le rapport PDF',
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: ConstantesApp.couleurPrimaire,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _buildHistorique() {
    if (_historique.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Aucune mesure dans l\'historique.',
            style: TextStyle(color: ConstantesApp.couleurTexteClair),
          ),
        ),
      );
    }
    final fmt = DateFormat('dd/MM/yyyy HH:mm');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Dernières mesures',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _historique.length,
          separatorBuilder: (context, index) => const Divider(height: 1),
          itemBuilder: (_, i) {
            final m = _historique[i];
            return ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: ConstantesApp.couleurPrimaire.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.monitor_heart,
                  color: ConstantesApp.couleurPrimaire,
                  size: 20,
                ),
              ),
              title: Text(
                [
                  if (m.heartRate != null)
                    '${m.heartRate!.round()} bpm',
                  if (m.temperature != null)
                    '${m.temperature!.toStringAsFixed(1)}°C',
                  if (m.spO2 != null)
                    'SpO2 ${m.spO2!.round()}%',
                ].join('  ·  '),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              subtitle: Text(
                fmt.format(m.timestamp.toLocal()),
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
              ),
              trailing: _badgeSource(m.source),
            );
          },
        ),
      ],
    );
  }

  Widget _buildAucuneDonnee() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Column(
          children: [
            Icon(Icons.bar_chart,
                size: 60, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              'Aucune donnée sur les $_periode derniers jours.',
              style: TextStyle(
                  color: ConstantesApp.couleurTexteClair, fontSize: 15),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Utilisez l\'écran Données Vitales pour enregistrer des mesures.',
              style:
                  TextStyle(color: Colors.grey.shade400, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _badgeSource(String source) {
    Color c;
    String label;
    switch (source) {
      case 'camera_ppg':
        c = ConstantesApp.couleurPrimaire;
        label = 'PPG';
        break;
      case 'watch':
      case 'watch_simulated':
        c = ConstantesApp.couleurSecondaire;
        label = 'Watch';
        break;
      default:
        c = Colors.grey;
        label = 'Manuel';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 11, color: c, fontWeight: FontWeight.w600)),
    );
  }
}
