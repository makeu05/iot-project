// lib/ecrans/ecran_profil_patient.dart
//
// Dossier patient — VUE MÉDECIN. Charge les vraies données (/patients/:id),
// les dernières constantes, les antécédents et les ordonnances du patient.
// Permet de créer une ordonnance (UC16).

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../constantes/constantes_app.dart';
import '../modeles/patient_api.dart';
import '../modeles/ordonnance.dart';
import '../services/service_medecin.dart';
import '../services/service_ordonnances.dart';
import 'ecran_creer_ordonnance.dart';
import 'ecran_detail_ordonnance.dart';
import '../services/service_ia.dart';
import '../services/service_seuils.dart';
import '../services/service_observance.dart';

class EcranProfilPatient extends StatefulWidget {
  final String patientId;
  final String nomComplet;

  const EcranProfilPatient({
    super.key,
    required this.patientId,
    required this.nomComplet,
  });

  @override
  State<EcranProfilPatient> createState() => _EcranProfilPatientState();
}

class _EcranProfilPatientState extends State<EcranProfilPatient> {
  PatientApi? _patient;
  List<Ordonnance> _ordonnances = [];
  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() => _chargement = true);
    try {
      final results = await Future.wait([
        ServiceMedecin.detailPatient(widget.patientId),
        ServiceOrdonnances.ordonnancesPatient(widget.patientId),
      ]);
      if (mounted) {
        setState(() {
          _patient = results[0] as PatientApi?;
          _ordonnances = results[1] as List<Ordonnance>;
        });
      }
    } catch (_) {
      // affichera l'état vide
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _creerOrdonnance() async {
    final cree = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EcranCreerOrdonnance(
          patientId: widget.patientId,
          patientNom: _patient?.nomComplet ?? widget.nomComplet,
        ),
      ),
    );
    if (cree == true) _charger();
  }

  Future<void> _modifierSeuils() async {
    final maj = await showDialog<bool>(
      context: context,
      builder: (_) => _DialogueSeuils(patientId: widget.patientId),
    );
    if (maj == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seuils mis à jour')),
      );
    }
  }

  void _syntheseIA() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _FeuilleSynthese(patientId: widget.patientId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _patient;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dossier patient'),
        backgroundColor: ConstantesApp.couleurPrimaire,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: "Seuils d'alerte",
            onPressed: _chargement ? null : _modifierSeuils,
          ),
          IconButton(
            icon: const Icon(Icons.auto_awesome),
            tooltip: 'Synthèse IA',
            onPressed: _chargement ? null : _syntheseIA,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _chargement ? null : _creerOrdonnance,
        backgroundColor: ConstantesApp.couleurPrimaire,
        icon: const Icon(Icons.note_add, color: Colors.white),
        label: const Text('Nouvelle ordonnance',
            style: TextStyle(color: Colors.white)),
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _charger,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 90),
                children: [
                  _entete(p),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _titre('Dernières constantes'),
                        const SizedBox(height: 12),
                        _constantes(p),
                        const SizedBox(height: 24),
                        _titre('Informations'),
                        const SizedBox(height: 12),
                        _infos(p),
                        const SizedBox(height: 24),
                        _titre('Antécédents médicaux'),
                        const SizedBox(height: 12),
                        _antecedents(p?.historique),
                        const SizedBox(height: 24),
                        _titre('Observance médicamenteuse'),
                        const SizedBox(height: 12),
                        _observance(),
                        const SizedBox(height: 24),
                        _titre('Ordonnances (${_ordonnances.length})'),
                        const SizedBox(height: 8),
                        _listeOrdonnances(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _entete(PatientApi? p) {
    final nom = p?.nomComplet ?? widget.nomComplet;
    final sous = [
      if (p?.age != null) '${p!.age} ans',
      if (p?.gender != null) p!.gender,
    ].whereType<String>().join(' • ');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28),
      decoration: const BoxDecoration(
        color: ConstantesApp.couleurPrimaire,
        borderRadius:
            BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 46,
            backgroundColor: Colors.white,
            child: Text(
              nom.isNotEmpty ? nom[0].toUpperCase() : '?',
              style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: ConstantesApp.couleurPrimaire),
            ),
          ),
          const SizedBox(height: 14),
          Text(nom,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
          if (sous.isNotEmpty)
            Text(sous,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.85))),
        ],
      ),
    );
  }

  Widget _constantes(PatientApi? p) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _vital(Icons.favorite, p?.heartRate?.round().toString() ?? '--', 'BPM',
            const Color(0xFFE53935)),
        _vital(Icons.thermostat,
            p?.temperature != null ? p!.temperature!.toStringAsFixed(1) : '--',
            '°C', const Color(0xFFFB8C00)),
        _vital(Icons.air, p?.spO2?.round().toString() ?? '--', 'SpO2',
            const Color(0xFF3949AB)),
      ],
    );
  }

  Widget _infos(PatientApi? p) {
    return _carte(Column(
      children: [
        _ligne(Icons.bloodtype, 'Groupe sanguin', p?.bloodGroup ?? '—',
            Colors.red),
        const Divider(height: 22),
        Row(children: [
          Expanded(
              child: _ligne(Icons.height, 'Taille',
                  p?.height != null ? '${p!.height!.round()} cm' : '—',
                  Colors.purple)),
          Expanded(
              child: _ligne(Icons.monitor_weight, 'Poids',
                  p?.weight != null ? '${p!.weight!.round()} kg' : '—',
                  Colors.brown)),
        ]),
        const Divider(height: 22),
        _ligne(Icons.phone, 'Téléphone', p?.phone ?? '—', Colors.green),
      ],
    ));
  }

  Widget _antecedents(HistoriqueMedical? h) {
    if (h == null) {
      return _carte(const Text('Aucun antécédent renseigné',
          style: TextStyle(color: ConstantesApp.couleurTexteClair)));
    }
    final lignes = <Widget>[
      _ligne(Icons.warning, 'Allergies', h.allergies ?? '—', Colors.orange),
      _ligne(Icons.healing, 'Maladies chroniques',
          h.maladiesChroniques ?? '—', Colors.redAccent),
      _ligne(Icons.medication, 'Médicaments', h.medicaments ?? '—',
          Colors.teal),
    ];
    return _carte(Column(
      children: [
        for (int i = 0; i < lignes.length; i++) ...[
          if (i > 0) const Divider(height: 22),
          lignes[i],
        ],
      ],
    ));
  }

  Widget _listeOrdonnances() {
    if (_ordonnances.isEmpty) {
      return _carte(const Text('Aucune ordonnance',
          style: TextStyle(color: ConstantesApp.couleurTexteClair)));
    }
    return Column(
      children: _ordonnances.map((o) {
        final date = DateFormat('dd MMM yyyy', 'fr').format(o.createdAt);
        return Card(
          child: ListTile(
            leading: const Icon(Icons.description,
                color: ConstantesApp.couleurPrimaire),
            title: Text('$date • ${o.items.length} médicament(s)'),
            subtitle: o.diagnosis != null ? Text(o.diagnosis!) : null,
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => EcranDetailOrdonnance(ordonnance: o)),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ─── Helpers UI ─────────────────────────────────────────────────────────

  Widget _observance() {
    return _carte(
      FutureBuilder<int?>(
        future: ServiceObservance.adherencePatient(widget.patientId),
        builder: (_, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Text('Calcul en cours…',
                style: TextStyle(color: ConstantesApp.couleurTexteClair));
          }
          final v = snap.data;
          if (v == null) {
            return const Text('Pas encore de données de prise',
                style: TextStyle(color: ConstantesApp.couleurTexteClair));
          }
          final couleur = v >= 80
              ? ConstantesApp.couleurSecondaire
              : v >= 50
                  ? ConstantesApp.couleurAlerte
                  : ConstantesApp.couleurErreur;
          return Row(
            children: [
              Icon(Icons.medication_liquid, color: couleur),
              const SizedBox(width: 10),
              Text('$v %',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: couleur)),
              const SizedBox(width: 8),
              const Text('de doses prises',
                  style: TextStyle(color: ConstantesApp.couleurTexteClair)),
            ],
          );
        },
      ),
    );
  }

  Widget _titre(String t) => Text(t,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold));

  Widget _carte(Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2)),
          ],
        ),
        child: child,
      );

  Widget _vital(IconData icon, String valeur, String unite, Color couleur) {
    return Container(
      width: 100,
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: couleur.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: couleur, size: 26),
          const SizedBox(height: 8),
          Text(valeur,
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text(unite,
              style: const TextStyle(
                  fontSize: 12, color: ConstantesApp.couleurTexteClair)),
        ],
      ),
    );
  }

  Widget _ligne(IconData icon, String label, String valeur, Color couleur) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: couleur.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: couleur, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                      fontSize: 12,
                      color: ConstantesApp.couleurTexteClair)),
              Text(valeur,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }
}
/// Feuille déroulante affichant la synthèse clinique générée par l'IA.
class _FeuilleSynthese extends StatelessWidget {
  final String patientId;
  const _FeuilleSynthese({required this.patientId});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.3,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: const [
                  Icon(Icons.auto_awesome, color: Color(0xFF7E57C2)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text('Synthèse clinique (IA)',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: FutureBuilder<String>(
                  future: ServiceIa.synthesePatient(patientId),
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }
                    if (snap.hasError) {
                      final msg = snap.error
                          .toString()
                          .replaceFirst('Exception: ', '');
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            'Synthèse indisponible.\n\n$msg',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: ConstantesApp.couleurTexteClair),
                          ),
                        ),
                      );
                    }
                    return SingleChildScrollView(
                      controller: scrollController,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            snap.data ?? '',
                            style: const TextStyle(height: 1.4, fontSize: 14),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color:
                                  ConstantesApp.couleurAlerte.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'Aide à la décision générée automatiquement. '
                              'La responsabilité clinique reste celle du médecin.',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: ConstantesApp.couleurTexteFonce),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Dialogue médecin pour régler les seuils d'alerte personnalisés (UC28).
class _DialogueSeuils extends StatefulWidget {
  final String patientId;
  const _DialogueSeuils({required this.patientId});

  @override
  State<_DialogueSeuils> createState() => _DialogueSeuilsState();
}

class _DialogueSeuilsState extends State<_DialogueSeuils> {
  final _fcMin = TextEditingController();
  final _fcMax = TextEditingController();
  final _tempMax = TextEditingController();
  final _spo2Min = TextEditingController();
  bool _chargement = true;
  bool _enregistrement = false;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    try {
      final s = await ServiceSeuils.pourPatient(widget.patientId);
      if (s != null) {
        _fcMin.text = s.heartRateMin?.toStringAsFixed(0) ?? '';
        _fcMax.text = s.heartRateMax?.toStringAsFixed(0) ?? '';
        _tempMax.text = s.temperatureMax?.toStringAsFixed(1) ?? '';
        _spo2Min.text = s.spO2Min?.toStringAsFixed(0) ?? '';
      }
    } catch (_) {
      // on laisse les champs vides (= valeurs par défaut)
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  void dispose() {
    _fcMin.dispose();
    _fcMax.dispose();
    _tempMax.dispose();
    _spo2Min.dispose();
    super.dispose();
  }

  double? _parse(TextEditingController c) {
    final t = c.text.trim().replaceAll(',', '.');
    if (t.isEmpty) return null;
    return double.tryParse(t);
  }

  Future<void> _enregistrer() async {
    setState(() => _enregistrement = true);
    try {
      await ServiceSeuils.enregistrer(
        patientId: widget.patientId,
        heartRateMin: _parse(_fcMin),
        heartRateMax: _parse(_fcMax),
        temperatureMax: _parse(_tempMax),
        spO2Min: _parse(_spo2Min),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: ConstantesApp.couleurErreur),
        );
      }
    } finally {
      if (mounted) setState(() => _enregistrement = false);
    }
  }

  Widget _champ(TextEditingController c, String label, String defaut) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          hintText: 'Défaut : $defaut',
          border: const OutlineInputBorder(),
          isDense: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Seuils d'alerte"),
      content: _chargement
          ? const SizedBox(
              height: 80, child: Center(child: CircularProgressIndicator()))
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Laissez vide pour utiliser la valeur par défaut.',
                      style: TextStyle(
                          fontSize: 12,
                          color: ConstantesApp.couleurTexteClair),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _champ(_fcMin, 'FC min (bpm)', '50'),
                  _champ(_fcMax, 'FC max (bpm)', '120'),
                  _champ(_tempMax, 'Température max (°C)', '38.5'),
                  _champ(_spo2Min, 'SpO2 min (%)', '94'),
                ],
              ),
            ),
      actions: [
        TextButton(
          onPressed:
              _enregistrement ? null : () => Navigator.pop(context, false),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: _enregistrement ? null : _enregistrer,
          child: _enregistrement
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Enregistrer'),
        ),
      ],
    );
  }
}