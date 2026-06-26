import 'package:flutter/material.dart';
import '../services/service_api.dart';

class EcranObservanceMedecin extends StatefulWidget {
  const EcranObservanceMedecin({super.key});

  @override
  State<EcranObservanceMedecin> createState() => _EcranObservanceMedecinState();
}

class _EcranObservanceMedecinState extends State<EcranObservanceMedecin> {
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
      final res = await ServiceApi.get('/observance/rates/all');
      if (mounted) {
        setState(() {
          _patients = res['data'] as List? ?? [];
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
        title: const Text('Observance médicamenteuse'),
        backgroundColor: _couleur,
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErreur()
              : _buildListe(),
    );
  }

  Widget _buildErreur() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 60, color: Colors.red[300]),
          const SizedBox(height: 16),
          Text('Impossible de charger', style: TextStyle(color: Colors.grey[600])),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: _charger, child: const Text('Réessayer')),
        ],
      ),
    );
  }

  Widget _buildListe() {
    if (_patients.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text('Aucun patient assigné', style: TextStyle(color: Colors.grey[600], fontSize: 16)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _charger,
      child: Column(
        children: [
          _buildResume(),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _patients.length,
              itemBuilder: (context, i) => _buildCartePatient(_patients[i]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResume() {
    final avecDonnees = _patients.where((p) => p['taux'] != null).toList();
    final tauxMoyen = avecDonnees.isEmpty
        ? null
        : avecDonnees.map((p) => (p['taux'] as num).toDouble()).reduce((a, b) => a + b) /
            avecDonnees.length;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1565C0), Color(0xFF1976D2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Taux moyen', style: TextStyle(color: Colors.white70, fontSize: 13)),
                Text(
                  tauxMoyen != null ? '${tauxMoyen.round()}%' : '—',
                  style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${_patients.length} patient${_patients.length > 1 ? 's' : ''}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
              Text(
                '${avecDonnees.length} avec données',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCartePatient(Map<String, dynamic> patient) {
    final taux = patient['taux'] as int?;
    final activePlans = (patient['activePlans'] as num?)?.toInt() ?? 0;
    final nom = '${patient['firstName'] ?? ''} ${patient['lastName'] ?? ''}'.trim();

    Color couleurTaux = taux == null
        ? Colors.grey
        : taux >= 80
            ? Colors.green
            : taux >= 50
                ? Colors.orange
                : Colors.red;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 1,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: _couleur.withValues(alpha: 0.1),
          child: Text(
            nom.isNotEmpty ? nom[0].toUpperCase() : '?',
            style: TextStyle(color: _couleur, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(nom, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          '$activePlans plan${activePlans > 1 ? 's' : ''} actif${activePlans > 1 ? 's' : ''}',
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: couleurTaux.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                taux != null ? '$taux%' : '—',
                style: TextStyle(color: couleurTaux, fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, color: Colors.grey[400]),
          ],
        ),
        onTap: () => _ouvrirDetailPatient(patient),
      ),
    );
  }

  void _ouvrirDetailPatient(Map<String, dynamic> patient) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _DetailObservancePatient(patient: patient),
      ),
    ).then((_) => _charger());
  }
}

// ─── Détail observance d'un patient ────────────────────────────────────────────

class _DetailObservancePatient extends StatefulWidget {
  final Map<String, dynamic> patient;
  const _DetailObservancePatient({required this.patient});

  @override
  State<_DetailObservancePatient> createState() => _DetailObservancePatientState();
}

class _DetailObservancePatientState extends State<_DetailObservancePatient> {
  List<dynamic> _plans = [];
  bool _loading = true;

  static const Color _couleur = Color(0xFF1565C0);

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() => _loading = true);
    try {
      final res = await ServiceApi.get('/observance/plans/patient/${widget.patient['id']}');
      if (mounted) {
        setState(() {
          _plans = res['data'] as List? ?? [];
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _nomPatient =>
      '${widget.patient['firstName'] ?? ''} ${widget.patient['lastName'] ?? ''}'.trim();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_nomPatient),
        backgroundColor: _couleur,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _couleur,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nouveau plan'),
        onPressed: () => _ouvrirFormulaire(),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _plans.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.medication_liquid, size: 64, color: Colors.grey[300]),
                      const SizedBox(height: 16),
                      Text('Aucun plan de prise', style: TextStyle(color: Colors.grey[600])),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.add),
                        label: const Text('Créer un plan'),
                        onPressed: _ouvrirFormulaire,
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _charger,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _plans.length,
                    itemBuilder: (ctx, i) => _buildCartePlan(_plans[i]),
                  ),
                ),
    );
  }

  Widget _buildCartePlan(Map<String, dynamic> plan) {
    final actif = plan['isActive'] == true;
    final heures = (plan['scheduledTimes'] as List?)?.cast<String>() ?? [];
    final nbLogs = (plan['_count']?['logs'] as num?)?.toInt() ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.medication, color: _couleur, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(plan['medication'] ?? '—',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      if (plan['dosage'] != null)
                        Text(plan['dosage'], style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: (actif ? Colors.green : Colors.grey).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    actif ? 'Actif' : 'Terminé',
                    style: TextStyle(
                      color: actif ? Colors.green : Colors.grey,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(plan['frequency'] ?? '', style: TextStyle(color: Colors.grey[700], fontSize: 13)),
            if (plan['instructions'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(plan['instructions'], style: TextStyle(color: Colors.grey[600], fontSize: 12)),
              ),
            if (heures.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: heures.map((h) => Chip(
                  label: Text(h, style: const TextStyle(fontSize: 11)),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                  backgroundColor: _couleur.withValues(alpha: 0.08),
                  labelStyle: TextStyle(color: _couleur),
                )).toList(),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              '$nbLogs prise${nbLogs > 1 ? 's' : ''} enregistrée${nbLogs > 1 ? 's' : ''}',
              style: TextStyle(color: Colors.grey[500], fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  void _ouvrirFormulaire() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _FormulairePlan(
        patientId: widget.patient['id'],
        onCreated: _charger,
      ),
    );
  }
}

// ─── Formulaire création plan ───────────────────────────────────────────────

class _FormulairePlan extends StatefulWidget {
  final String patientId;
  final VoidCallback onCreated;
  const _FormulairePlan({required this.patientId, required this.onCreated});

  @override
  State<_FormulairePlan> createState() => _FormulairePlanState();
}

class _FormulairePlanState extends State<_FormulairePlan> {
  final _formKey = GlobalKey<FormState>();
  final _medicamentCtrl = TextEditingController();
  final _dosageCtrl = TextEditingController();
  final _instructionsCtrl = TextEditingController();
  String _frequence = '1 fois par jour';
  final List<String> _heures = ['08:00'];
  bool _envoi = false;

  static const Color _couleur = Color(0xFF1565C0);
  static const List<String> _frequences = [
    '1 fois par jour',
    '2 fois par jour',
    '3 fois par jour',
    'Tous les 2 jours',
    'Selon besoin',
  ];

  @override
  void dispose() {
    _medicamentCtrl.dispose();
    _dosageCtrl.dispose();
    _instructionsCtrl.dispose();
    super.dispose();
  }

  Future<void> _sauvegarder() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _envoi = true);
    try {
      await ServiceApi.post('/observance/plans', {
        'patientId': widget.patientId,
        'medication': _medicamentCtrl.text.trim(),
        'dosage': _dosageCtrl.text.trim().isEmpty ? null : _dosageCtrl.text.trim(),
        'frequency': _frequence,
        'scheduledTimes': _heures,
        'startDate': DateTime.now().toIso8601String(),
        'instructions': _instructionsCtrl.text.trim().isEmpty ? null : _instructionsCtrl.text.trim(),
      });
      if (mounted) {
        Navigator.pop(context);
        widget.onCreated();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Plan créé avec succès'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20, right: 20, top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const Text('Nouveau plan de prise',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              TextFormField(
                controller: _medicamentCtrl,
                decoration: const InputDecoration(
                  labelText: 'Médicament *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.medication),
                ),
                validator: (v) => v == null || v.isEmpty ? 'Champ requis' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _dosageCtrl,
                decoration: const InputDecoration(
                  labelText: 'Dosage (ex: 500 mg)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.science),
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _frequence,
                decoration: const InputDecoration(
                  labelText: 'Fréquence',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.repeat),
                ),
                items: _frequences
                    .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                    .toList(),
                onChanged: (v) => setState(() => _frequence = v!),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _instructionsCtrl,
                decoration: const InputDecoration(
                  labelText: 'Instructions (ex: après le repas)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.info_outline),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 14),
              const Text('Horaires de prise', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  ..._heures.map((h) => Chip(
                    label: Text(h),
                    onDeleted: _heures.length > 1 ? () => setState(() => _heures.remove(h)) : null,
                    backgroundColor: _couleur.withValues(alpha: 0.1),
                    labelStyle: TextStyle(color: _couleur),
                  )),
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 16),
                    label: const Text('Ajouter'),
                    onPressed: _ajouterHeure,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _couleur,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _envoi ? null : _sauvegarder,
                  child: _envoi
                      ? const SizedBox(
                          height: 20, width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('Créer le plan', style: TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _ajouterHeure() async {
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 12, minute: 0),
    );
    if (time != null && mounted) {
      final heure = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
      if (!_heures.contains(heure)) setState(() => _heures.add(heure));
    }
  }
}
