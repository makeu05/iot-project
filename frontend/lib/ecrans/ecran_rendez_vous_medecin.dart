import 'package:flutter/material.dart';
import '../constantes/constantes_app.dart';
import '../services/service_api.dart';

class EcranRendezVousMedecin extends StatefulWidget {
  const EcranRendezVousMedecin({super.key});

  @override
  State<EcranRendezVousMedecin> createState() => _EcranRendezVousMedecinState();
}

class _EcranRendezVousMedecinState extends State<EcranRendezVousMedecin> {
  bool _chargement = true;
  List<dynamic> _rdv = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() => _chargement = true);
    try {
      final res = await ServiceApi.get('/appointments');
      if (mounted && res['success'] == true) {
        setState(() => _rdv = (res['data'] as List<dynamic>?) ?? []);
      }
    } catch (_) {}
    if (mounted) setState(() => _chargement = false);
  }

  Future<void> _changerStatut(String id, String statut, {String? notes}) async {
    try {
      final body = <String, dynamic>{'status': statut};
      if (notes != null) body['notes'] = notes;
      final res = await ServiceApi.patch('/appointments/$id/status', body);
      if (!mounted) return;
      if (res['success'] == true) {
        _snack(statut == 'CONFIRMED' ? 'Rendez-vous confirmé' : 'Rendez-vous annulé',
            erreur: false);
        _charger();
      } else {
        _snack(res['message'] ?? 'Erreur', erreur: true);
      }
    } catch (e) {
      if (mounted) _snack('Erreur réseau', erreur: true);
    }
  }

  Future<void> _confirmerAvecDialog(String id, String action) async {
    final label = action == 'CONFIRMED' ? 'confirmer' : 'annuler';
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('${label[0].toUpperCase()}${label.substring(1)} ?'),
        content: Text('Voulez-vous $label ce rendez-vous ?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Non')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: action == 'CONFIRMED' ? Colors.green : Colors.red,
            ),
            child: Text(label[0].toUpperCase() + label.substring(1),
                style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok == true) _changerStatut(id, action);
  }

  void _snack(String msg, {required bool erreur}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: erreur ? Colors.red : Colors.green,
    ));
  }

  String _statutLabel(String s) {
    switch (s) {
      case 'PENDING': return 'En attente';
      case 'CONFIRMED': return 'Confirmé';
      case 'CANCELLED': return 'Annulé';
      case 'COMPLETED': return 'Terminé';
      default: return s;
    }
  }

  Color _statutCouleur(String s) {
    switch (s) {
      case 'CONFIRMED': return Colors.green;
      case 'CANCELLED': return Colors.red;
      case 'COMPLETED': return Colors.blue;
      default: return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = _rdv.where((r) => r['status'] == 'PENDING').toList();
    final autres = _rdv.where((r) => r['status'] != 'PENDING').toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rendez-vous'),
        backgroundColor: ConstantesApp.couleurPrimaire,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _charger),
        ],
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _charger,
              child: _rdv.isEmpty
                  ? const Center(
                      child: Text('Aucun rendez-vous',
                          style: TextStyle(color: Colors.grey)))
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        if (pending.isNotEmpty) ...[
                          Row(
                            children: [
                              const Text('En attente',
                                  style: TextStyle(
                                      fontSize: 17, fontWeight: FontWeight.bold)),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.orange,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text('${pending.length}',
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 12)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ...pending.map((r) => _carteRdv(r, avecActions: true)),
                          const SizedBox(height: 20),
                        ],
                        if (autres.isNotEmpty) ...[
                          const Text('Historique',
                              style: TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 10),
                          ...autres.map((r) => _carteRdv(r, avecActions: false)),
                        ],
                      ],
                    ),
            ),
    );
  }

  Widget _carteRdv(dynamic rdv, {required bool avecActions}) {
    final patient = rdv['patient'] as Map<String, dynamic>?;
    final user = patient?['user'] as Map<String, dynamic>?;
    final nom = user != null
        ? '${user['firstName'] ?? ''} ${user['lastName'] ?? ''}'.trim()
        : 'Patient';
    final statut = (rdv['status'] as String?) ?? 'PENDING';
    final raison = (rdv['reason'] as String?) ?? 'Consultation';
    final dateStr = rdv['date'] as String?;
    String dateAff = 'Date à confirmer';
    if (dateStr != null) {
      final d = DateTime.tryParse(dateStr);
      if (d != null) {
        dateAff =
            '${d.day}/${d.month}/${d.year} à ${d.hour.toString().padLeft(2, '0')}h${d.minute.toString().padLeft(2, '0')}';
      }
    }
    final id = rdv['id'] as String;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFE3F2FD),
                  child: Icon(Icons.person, color: Colors.blue),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nom,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                      Text(dateAff,
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _statutCouleur(statut).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(_statutLabel(statut),
                      style: TextStyle(
                          color: _statutCouleur(statut),
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(raison, style: const TextStyle(fontSize: 14)),
            if (avecActions) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _confirmerAvecDialog(id, 'CANCELLED'),
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Annuler'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _confirmerAvecDialog(id, 'CONFIRMED'),
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('Confirmer'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
