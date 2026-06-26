import 'package:flutter/material.dart';
import '../constantes/constantes_app.dart';
import '../modeles/medecin.dart';
import '../services/service_api.dart';
import '../services/service_medecins.dart';

class EcranRendezVous extends StatefulWidget {
  final Medecin? medecin;
  const EcranRendezVous({super.key, this.medecin});

  @override
  State<EcranRendezVous> createState() => _EcranRendezVousState();
}

class _EcranRendezVousState extends State<EcranRendezVous> {
  final _formKey = GlobalKey<FormState>();
  final _raisonCtrl = TextEditingController();

  List<Medecin> _medecins = [];
  Medecin? _medecinChoisi;
  DateTime? _dateChoisie;
  bool _envoi = false;
  bool _chargement = true;

  // Liste des rendez-vous existants
  List<dynamic> _mesRdv = [];

  @override
  void initState() {
    super.initState();
    _medecinChoisi = widget.medecin;
    _charger();
  }

  Future<void> _charger() async {
    setState(() => _chargement = true);
    final medecins = await ServiceMedecins.lister();
    final rdvRes = await ServiceApi.get('/appointments');
    if (mounted) {
      setState(() {
        _medecins = medecins;
        // Toujours resynchroniser _medecinChoisi avec la nouvelle liste
        // pour éviter l'assertion DropdownButton "0 or 2+ items match value"
        final currentId = _medecinChoisi?.id ?? widget.medecin?.id;
        if (currentId != null) {
          final match = medecins.where((m) => m.id == currentId);
          _medecinChoisi = match.isNotEmpty ? match.first : (medecins.isNotEmpty ? medecins.first : null);
        } else if (medecins.isNotEmpty) {
          _medecinChoisi = medecins.first;
        }
        if (rdvRes['success'] == true) {
          _mesRdv = (rdvRes['data'] as List<dynamic>?) ?? [];
        }
        _chargement = false;
      });
    }
  }

  Future<void> _choisirDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
      helpText: 'Choisir une date',
    );
    if (picked == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (time == null) return;
    setState(() {
      _dateChoisie = DateTime(picked.year, picked.month, picked.day, time.hour, time.minute);
    });
  }

  Future<void> _soumettre() async {
    if (!_formKey.currentState!.validate()) return;
    if (_medecinChoisi == null) {
      _snack('Veuillez choisir un médecin', erreur: true);
      return;
    }
    setState(() => _envoi = true);
    try {
      final body = {
        'doctorId': _medecinChoisi!.id,
        'reason': _raisonCtrl.text.trim(),
        if (_dateChoisie != null) 'date': _dateChoisie!.toIso8601String(),
      };
      final res = await ServiceApi.post('/appointments', body);
      if (res['success'] == true) {
        _snack('Rendez-vous demandé avec succès !');
        _raisonCtrl.clear();
        setState(() => _dateChoisie = null);
        _charger();
      } else {
        _snack(res['message'] ?? 'Erreur lors de la demande', erreur: true);
      }
    } catch (e) {
      _snack('Erreur réseau : $e', erreur: true);
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  void _snack(String msg, {bool erreur = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: erreur ? ConstantesApp.couleurErreur : ConstantesApp.couleurSecondaire,
    ));
  }

  String _statutLabel(String statut) {
    switch (statut) {
      case 'PENDING': return 'En attente';
      case 'CONFIRMED': return 'Confirmé';
      case 'CANCELLED': return 'Annulé';
      case 'COMPLETED': return 'Terminé';
      default: return statut;
    }
  }

  Color _statutCouleur(String statut) {
    switch (statut) {
      case 'CONFIRMED': return Colors.green;
      case 'CANCELLED': return Colors.red;
      case 'COMPLETED': return Colors.blue;
      default: return Colors.orange;
    }
  }

  @override
  void dispose() {
    _raisonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rendez-vous'),
        backgroundColor: ConstantesApp.couleurPrimaire,
        foregroundColor: Colors.white,
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Formulaire ──────────────────────────────────────────
                  Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Nouvelle demande',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 16),

                            // Choix du médecin
                            DropdownButtonFormField<Medecin>(
                              key: ValueKey(_medecinChoisi?.id),
                              initialValue: _medecinChoisi,
                              decoration: InputDecoration(
                                labelText: 'Médecin',
                                prefixIcon: const Icon(Icons.person),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              items: _medecins.map((m) => DropdownMenuItem(
                                value: m,
                                child: Text(m.nom, overflow: TextOverflow.ellipsis),
                              )).toList(),
                              onChanged: (m) => setState(() => _medecinChoisi = m),
                              validator: (v) => v == null ? 'Choisir un médecin' : null,
                            ),
                            const SizedBox(height: 16),

                            // Motif
                            TextFormField(
                              controller: _raisonCtrl,
                              maxLines: 3,
                              decoration: InputDecoration(
                                labelText: 'Motif de la consultation',
                                hintText: 'Décrivez votre problème...',
                                prefixIcon: const Icon(Icons.edit_note),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty) ? 'Motif requis' : null,
                            ),
                            const SizedBox(height: 16),

                            // Date
                            GestureDetector(
                              onTap: _choisirDate,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.calendar_today, color: Colors.grey),
                                    const SizedBox(width: 12),
                                    Text(
                                      _dateChoisie == null
                                          ? 'Choisir une date (optionnel)'
                                          : '${_dateChoisie!.day}/${_dateChoisie!.month}/${_dateChoisie!.year} à ${_dateChoisie!.hour.toString().padLeft(2, '0')}h${_dateChoisie!.minute.toString().padLeft(2, '0')}',
                                      style: TextStyle(
                                        color: _dateChoisie == null ? Colors.grey : Colors.black87,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),

                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: _envoi ? null : _soumettre,
                                icon: _envoi
                                    ? const SizedBox(
                                        width: 20, height: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                      )
                                    : const Icon(Icons.send),
                                label: const Text('Envoyer la demande'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: ConstantesApp.couleurPrimaire,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── Mes rendez-vous ────────────────────────────────────
                  const Text(
                    'Mes rendez-vous',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),

                  if (_mesRdv.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('Aucun rendez-vous pour l\'instant',
                            style: TextStyle(color: Colors.grey)),
                      ),
                    )
                  else
                    ...(_mesRdv.map((rdv) {
                      final doctor = rdv['doctor'] as Map<String, dynamic>?;
                      final nom = doctor != null
                          ? 'Dr. ${doctor['firstName'] ?? ''} ${doctor['lastName'] ?? ''}'.trim()
                          : 'Médecin';
                      final statut = (rdv['status'] as String?) ?? 'PENDING';
                      final raison = (rdv['reason'] as String?) ?? 'Consultation';
                      final dateStr = rdv['date'] as String?;
                      String dateAff = 'Date à confirmer';
                      if (dateStr != null) {
                        final d = DateTime.tryParse(dateStr);
                        if (d != null) {
                          dateAff = '${d.day}/${d.month}/${d.year}';
                        }
                      }
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFFE3F2FD),
                            child: Icon(Icons.calendar_today, color: Colors.blue),
                          ),
                          title: Text(nom, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text('$raison · $dateAff'),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _statutCouleur(statut).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _statutLabel(statut),
                              style: TextStyle(
                                color: _statutCouleur(statut),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList()),
                ],
              ),
            ),
    );
  }
}
