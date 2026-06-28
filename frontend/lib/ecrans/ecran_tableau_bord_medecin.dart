import 'package:flutter/material.dart';
import '../services/service_api.dart';
import 'ecran_profil_patient.dart';

class EcranTableauBordMedecin extends StatefulWidget {
  const EcranTableauBordMedecin({super.key});

  @override
  State<EcranTableauBordMedecin> createState() => _EcranTableauBordMedecinState();
}

class _EcranTableauBordMedecinState extends State<EcranTableauBordMedecin> {
  Map<String, dynamic>? _stats;
  List<dynamic> _patients = [];
  bool _loading = true;
  String? _error;

  static const Color _couleur = Color(0xFF1565C0);

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() { _loading = true; _error = null; });
    try {
      final res = await ServiceApi.get('/doctors/me/dashboard');
      if (mounted) {
        setState(() {
          _stats   = res['data']?['stats'] as Map<String, dynamic>?;
          _patients = res['data']?['patients'] as List? ?? [];
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tableau de bord'),
        backgroundColor: _couleur,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _charger),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErreur()
              : RefreshIndicator(
                  onRefresh: _charger,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildStatCards(),
                        const SizedBox(height: 24),
                        _buildLegendRisque(),
                        const SizedBox(height: 12),
                        _buildListePatients(),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildErreur() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 60, color: Colors.red[300]),
          const SizedBox(height: 16),
          Text('Impossible de charger le tableau de bord',
              style: TextStyle(color: Colors.grey[600])),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: _charger, child: const Text('Réessayer')),
        ],
      ),
    );
  }

  Widget _buildStatCards() {
    final total    = (_stats?['totalPatients'] as num?)?.toInt() ?? 0;
    final critiques = (_stats?['alertesCritiques'] as num?)?.toInt() ?? 0;
    final rdv      = (_stats?['rdvEnAttente'] as num?)?.toInt() ?? 0;
    final mesures  = (_stats?['mesures24h'] as num?)?.toInt() ?? 0;

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.6,
      children: [
        _statCard('Patients', '$total', Icons.people, _couleur),
        _statCard('Alertes critiques', '$critiques', Icons.warning_amber,
            critiques > 0 ? Colors.red : Colors.green),
        _statCard('RDV en attente', '$rdv', Icons.calendar_today, Colors.orange),
        _statCard('Mesures (24h)', '$mesures', Icons.monitor_heart, Colors.teal),
      ],
    );
  }

  Widget _statCard(String label, String valeur, IconData icone, Color couleur) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: couleur.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icone, color: couleur, size: 22),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(valeur,
                  style: TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold, color: couleur)),
              Text(label,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600])),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendRisque() {
    return Row(
      children: [
        const Text('Patients par risque :',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        const Spacer(),
        _badge('CRITIQUE', Colors.red),
        const SizedBox(width: 6),
        _badge('ÉLEVÉ', Colors.orange),
        const SizedBox(width: 6),
        _badge('MODÉRÉ', Colors.amber[700]!),
        const SizedBox(width: 6),
        _badge('NORMAL', Colors.green),
      ],
    );
  }

  Widget _badge(String label, Color couleur) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 9, color: couleur, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildListePatients() {
    if (_patients.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              Icon(Icons.people_outline, size: 48, color: Colors.grey[300]),
              const SizedBox(height: 12),
              Text('Aucun patient assigné',
                  style: TextStyle(color: Colors.grey[600])),
            ],
          ),
        ),
      );
    }

    return Column(
      children: _patients.map<Widget>((p) => _buildCartePatient(p)).toList(),
    );
  }

  Widget _buildCartePatient(Map<String, dynamic> p) {
    final risque = p['niveauRisque'] as String? ?? 'NORMAL';
    final alertes = (p['alertesNonLues'] as num?)?.toInt() ?? 0;
    final nom = '${p['firstName'] ?? ''} ${p['lastName'] ?? ''}'.trim();
    final mesure = p['derniereMesure'] as Map<String, dynamic>?;
    final mesureRecente = p['measuredRecently'] == true;

    final (couleurRisque, iconRisque) = switch (risque) {
      'CRITIQUE' => (Colors.red,    Icons.warning),
      'ELEVE'    => (Colors.orange, Icons.warning_amber),
      'MODERE'   => (Colors.amber[700]!, Icons.info_outline),
      _          => (Colors.green,  Icons.check_circle_outline),
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: couleurRisque.withValues(alpha: 0.3)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EcranProfilPatient(patientId: p['id'], nomComplet: nom),
          ),
        ).then((_) => _charger()),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // Avatar + indicateur risque
              Stack(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: _couleur.withValues(alpha: 0.1),
                    child: Text(
                      nom.isNotEmpty ? nom[0].toUpperCase() : '?',
                      style: TextStyle(
                          color: _couleur, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: couleurRisque,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              // Infos patient
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nom,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14)),
                    const SizedBox(height: 2),
                    if (mesure != null) ...[
                      Text(
                        _formatMesure(mesure),
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ] else
                      Text('Aucune mesure récente',
                          style: TextStyle(
                              fontSize: 12,
                              color: mesureRecente ? Colors.grey[600] : Colors.orange[700])),
                  ],
                ),
              ),
              // Badges droite
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(iconRisque, color: couleurRisque, size: 16),
                      const SizedBox(width: 4),
                      Text(risque,
                          style: TextStyle(
                              color: couleurRisque,
                              fontSize: 11,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                  if (alertes > 0) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$alertes alerte${alertes > 1 ? 's' : ''}',
                        style: const TextStyle(
                            color: Colors.red, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right, color: Colors.grey[400], size: 18),
            ],
          ),
        ),
      ),
    );
  }

  String _formatMesure(Map<String, dynamic> m) {
    final parts = <String>[];
    if (m['heartRate'] != null) parts.add('♥ ${m['heartRate']} bpm');
    if (m['spO2'] != null) parts.add('O₂ ${m['spO2']}%');
    if (m['temperature'] != null) parts.add('🌡 ${m['temperature']}°C');
    return parts.join(' · ');
  }
}
