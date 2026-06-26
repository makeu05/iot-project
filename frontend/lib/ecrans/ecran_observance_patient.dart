import 'package:flutter/material.dart';
import '../services/service_api.dart';

class EcranObservancePatient extends StatefulWidget {
  const EcranObservancePatient({super.key});

  @override
  State<EcranObservancePatient> createState() => _EcranObservancePatientState();
}

class _EcranObservancePatientState extends State<EcranObservancePatient>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<dynamic> _plans = [];
  Map<String, dynamic>? _tauxData;
  bool _loading = true;
  String? _error;

  static const Color _couleur = Color(0xFF1976D2);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _charger();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    setState(() { _loading = true; _error = null; });
    try {
      final [plansRes, tauxRes] = await Future.wait([
        ServiceApi.get('/observance/plans/mine'),
        ServiceApi.get('/observance/rate/mine'),
      ]);
      if (mounted) {
        setState(() {
          _plans = plansRes['data'] as List? ?? [];
          _tauxData = tauxRes['data'] as Map<String, dynamic>?;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _enregistrerPrise(String planId, String statut) async {
    try {
      await ServiceApi.post('/observance/logs', {
        'planId': planId,
        'scheduledAt': DateTime.now().toIso8601String(),
        'status': statut,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(statut == 'TAKEN' ? 'Prise confirmée !' : 'Prise marquée manquée'),
            backgroundColor: statut == 'TAKEN' ? Colors.green : Colors.orange,
          ),
        );
        _charger();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mon observance'),
        backgroundColor: _couleur,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.medication), text: 'Mes plans'),
            Tab(icon: Icon(Icons.bar_chart), text: 'Mon taux'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErreur()
              : TabBarView(
                  controller: _tabController,
                  children: [_buildPlans(), _buildTaux()],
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
          Text('Impossible de charger les données', style: TextStyle(color: Colors.grey[600])),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: _charger, child: const Text('Réessayer')),
        ],
      ),
    );
  }

  Widget _buildPlans() {
    if (_plans.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.medication_liquid, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'Aucun plan de prise actif',
              style: TextStyle(color: Colors.grey[600], fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              'Votre médecin n\'a pas encore créé de plan',
              style: TextStyle(color: Colors.grey[400], fontSize: 13),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _charger,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _plans.length,
        itemBuilder: (context, i) => _buildCartePlan(_plans[i]),
      ),
    );
  }

  Widget _buildCartePlan(Map<String, dynamic> plan) {
    final heures = (plan['scheduledTimes'] as List?)?.cast<String>() ?? [];
    final docteur = plan['doctor'];
    final nomDoc = docteur != null
        ? 'Dr. ${docteur['firstName'] ?? ''} ${docteur['lastName'] ?? ''}'.trim()
        : 'Médecin';

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _couleur.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.medication, color: _couleur, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan['medication'] ?? 'Médicament',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      if (plan['dosage'] != null)
                        Text(plan['dosage'], style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text('Actif', style: TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _infoLigne(Icons.repeat, 'Fréquence', plan['frequency'] ?? '—'),
            if (plan['instructions'] != null)
              _infoLigne(Icons.info_outline, 'Instructions', plan['instructions']),
            _infoLigne(Icons.person_outline, 'Prescrit par', nomDoc),
            if (heures.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Text('Horaires', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: heures.map((h) => Chip(
                  label: Text(h, style: const TextStyle(fontSize: 12)),
                  backgroundColor: _couleur.withValues(alpha: 0.1),
                  labelStyle: TextStyle(color: _couleur),
                )).toList(),
              ),
            ],
            const SizedBox(height: 14),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.close, size: 16),
                    label: const Text('Manquée'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.orange,
                      side: const BorderSide(color: Colors.orange),
                    ),
                    onPressed: () => _confirmerPrise(plan['id'], 'MISSED'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Prise !'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => _confirmerPrise(plan['id'], 'TAKEN'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _confirmerPrise(String planId, String statut) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(statut == 'TAKEN' ? 'Confirmer la prise' : 'Marquer comme manquée'),
        content: Text(
          statut == 'TAKEN'
              ? 'Avez-vous bien pris ce médicament ?'
              : 'Marquer cette prise comme manquée ?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: statut == 'TAKEN' ? Colors.green : Colors.orange,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _enregistrerPrise(planId, statut);
            },
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
  }

  Widget _buildTaux() {
    if (_tauxData == null) {
      return const Center(child: Text('Aucune donnée disponible'));
    }

    final taux = (_tauxData!['taux'] as num?)?.toInt() ?? 0;
    final total = (_tauxData!['total'] as num?)?.toInt() ?? 0;
    final taken = (_tauxData!['taken'] as num?)?.toInt() ?? 0;
    final late = (_tauxData!['late'] as num?)?.toInt() ?? 0;
    final missed = (_tauxData!['missed'] as num?)?.toInt() ?? 0;

    Color couleurTaux = taux >= 80 ? Colors.green : taux >= 50 ? Colors.orange : Colors.red;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 16),
          // Cercle de taux
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 160,
                height: 160,
                child: CircularProgressIndicator(
                  value: taux / 100,
                  strokeWidth: 14,
                  backgroundColor: Colors.grey[200],
                  valueColor: AlwaysStoppedAnimation(couleurTaux),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$taux%',
                    style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: couleurTaux),
                  ),
                  Text('observance', style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            total == 0 ? 'Aucune prise enregistrée' : '$total doses enregistrées au total',
            style: TextStyle(color: Colors.grey[600], fontSize: 13),
          ),
          const SizedBox(height: 32),
          _buildStatCard('Prises confirmées', taken, Colors.green, Icons.check_circle),
          const SizedBox(height: 12),
          _buildStatCard('Prises en retard', late, Colors.orange, Icons.access_time),
          const SizedBox(height: 12),
          _buildStatCard('Prises manquées', missed, Colors.red, Icons.cancel),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: couleurTaux.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: couleurTaux.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(
                  taux >= 80 ? Icons.thumb_up : taux >= 50 ? Icons.warning : Icons.warning_amber,
                  color: couleurTaux,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    taux >= 80
                        ? 'Excellent ! Continuez ainsi.'
                        : taux >= 50
                            ? 'Observance à améliorer. Essayez d\'activer les rappels.'
                            : 'Observance faible. Consultez votre médecin.',
                    style: TextStyle(color: couleurTaux, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, int valeur, Color couleur, IconData icone) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Icon(icone, color: couleur, size: 22),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500))),
          Text(
            '$valeur',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: couleur),
          ),
        ],
      ),
    );
  }

  Widget _infoLigne(IconData icone, String label, String valeur) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icone, size: 15, color: Colors.grey[500]),
          const SizedBox(width: 6),
          Text('$label : ', style: TextStyle(color: Colors.grey[600], fontSize: 13)),
          Expanded(
            child: Text(valeur, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}
