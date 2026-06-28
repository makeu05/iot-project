// lib/ecrans/ecran_accueil_medecin.dart
//
// Accueil MÉDECIN. Onglet "Mes patients" branché sur /doctors/me/patients.

import 'package:flutter/material.dart';
import '../constantes/constantes_app.dart';
import '../modeles/patient_api.dart';
import '../services/service_medecin.dart';
import '../widgets/barre_navigation_medecin.dart';
import '../widgets/carte_patient.dart';
import 'ecran_alertes.dart';
import 'ecran_profil_patient.dart';
import 'ecran_rendez_vous_medecin.dart';
import 'ecran_liste_discussions.dart';
import 'ecran_compte.dart';
import 'ecran_observance_medecin.dart';
import 'ecran_tableau_bord_medecin.dart';
import 'ecran_urgences_medecin.dart';

class EcranAccueilMedecin extends StatefulWidget {
  const EcranAccueilMedecin({super.key});

  @override
  State<EcranAccueilMedecin> createState() => _EcranAccueilMedecinState();
}

class _EcranAccueilMedecinState extends State<EcranAccueilMedecin> {
  int _selectedIndex = 0;
  late Future<List<PatientApi>> _futurPatients;
  List<PatientApi> _patients = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  void _charger() {
    _futurPatients = ServiceMedecin.mesPatients().then((p) {
      _patients = p;
      return p;
    });
  }

  Future<void> _rafraichir() async {
    setState(_charger);
    await _futurPatients;
  }

  void _onItemTapped(int index) {
    if (index == 0) {
      setState(() => _selectedIndex = 0);
      return;
    }
    setState(() => _selectedIndex = index);
    final dest = switch (index) {
      1 => const EcranRendezVousMedecin(),
      2 => const EcranListeDiscussions(),
      3 => const EcranCompte(enRoute: true),
      _ => null,
    };
    if (dest != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => dest))
          .then((_) => setState(() => _selectedIndex = 0));
    }
  }

  void _ouvrirDossier(PatientApi p) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EcranProfilPatient(
          patientId: p.id,
          nomComplet: p.nomComplet,
        ),
      ),
    ).then((_) => _rafraichir());
  }

  Widget _ongletPatients() {
    return RefreshIndicator(
      onRefresh: _rafraichir,
      child: FutureBuilder<List<PatientApi>>(
        future: _futurPatients,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return _liste([
              _message('Erreur : ${snap.error}'),
            ]);
          }
          final patients = snap.data ?? [];
          return _liste([
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text('Mes patients',
                  style:
                      TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('${patients.length} patient(s) enregistré(s)',
                  style: const TextStyle(
                      color: ConstantesApp.couleurTexteClair)),
            ),
            const SizedBox(height: 8),
            if (patients.isEmpty)
              _message('Aucun patient assigné pour le moment')
            else
              ...patients.map((p) => CartePatient(
                    id: p.id,
                    nom: p.lastName,
                    prenom: p.firstName,
                    age: p.age ?? 0,
                    photoUrl: _photo(p.photoUrl),
                    alertes: p.alertesNonLues,
                    onTap: () => _ouvrirDossier(p),
                  )),
            const SizedBox(height: 20),
          ]);
        },
      ),
    );
  }

  Widget _liste(List<Widget> children) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: children,
      );

  Widget _message(String txt) => Padding(
        padding: const EdgeInsets.only(top: 100),
        child: Center(
          child: Text(txt,
              style:
                  const TextStyle(color: ConstantesApp.couleurTexteClair)),
        ),
      );

  static String? _photo(String? url) {
    if (url == null || url.isEmpty) return null;
    if (url.startsWith('http')) return url;
    final base = ConstantesApp.urlApi.replaceAll('/api', '');
    return '$base$url';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes patients'),
        backgroundColor: ConstantesApp.couleurPrimaire,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.sos),
            tooltip: 'Urgences',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const EcranUrgencesMedecin(),
              ),
            ).then((_) => _rafraichir()),
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            tooltip: 'Alertes patients',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const EcranAlertes(estMedecin: true),
              ),
            ).then((_) => _rafraichir()),
          ),
          IconButton(
            icon: const Icon(Icons.dashboard),
            tooltip: 'Tableau de bord',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const EcranTableauBordMedecin()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.medication_liquid),
            tooltip: 'Observance',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const EcranObservanceMedecin()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => showSearch(
              context: context,
              delegate: RecherchePatientDelegate(_patients, _ouvrirDossier),
            ),
          ),
        ],
      ),
      body: _ongletPatients(),
      bottomNavigationBar: BarreNavigationMedecin(
        selectedIndex: _selectedIndex,
        onItemTapped: _onItemTapped,
      ),
    );
  }
}

class RecherchePatientDelegate extends SearchDelegate<PatientApi?> {
  final List<PatientApi> patients;
  final void Function(PatientApi) onOuvrir;
  RecherchePatientDelegate(this.patients, this.onOuvrir);

  @override
  List<Widget>? buildActions(BuildContext context) =>
      [IconButton(icon: const Icon(Icons.clear), onPressed: () => query = '')];

  @override
  Widget? buildLeading(BuildContext context) => IconButton(
      icon: const Icon(Icons.arrow_back), onPressed: () => close(context, null));

  @override
  Widget buildResults(BuildContext context) => _resultats(context);

  @override
  Widget buildSuggestions(BuildContext context) => _resultats(context);

  Widget _resultats(BuildContext context) {
    final r = patients
        .where((p) => p.nomComplet.toLowerCase().contains(query.toLowerCase()))
        .toList();
    if (r.isEmpty) return const Center(child: Text('Aucun patient trouvé'));
    return Material(
      child: ListView.builder(
        itemCount: r.length,
        itemBuilder: (_, i) => ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person)),
          title: Text(r[i].nomComplet),
          subtitle: Text(r[i].age != null ? '${r[i].age} ans' : ''),
          onTap: () {
            close(context, r[i]);
            onOuvrir(r[i]);
          },
        ),
      ),
    );
  }
}