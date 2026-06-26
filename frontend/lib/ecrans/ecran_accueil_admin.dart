import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constantes/constantes_app.dart';
import '../fournisseurs/fournisseur_auth.dart';
import '../services/service_api.dart';

class EcranAccueilAdmin extends StatefulWidget {
  const EcranAccueilAdmin({super.key});

  @override
  State<EcranAccueilAdmin> createState() => _EcranAccueilAdminState();
}

class _EcranAccueilAdminState extends State<EcranAccueilAdmin>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Stats
  int _nbPatients = 0;
  int _nbMedecins = 0;
  int _nbAlertes = 0;
  int _nbRdv = 0;

  // Médecins en attente
  List<dynamic> _medecinEnAttente = [];

  // Tous les utilisateurs
  List<dynamic> _utilisateurs = [];

  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _charger();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    setState(() => _chargement = true);
    try {
      final results = await Future.wait([
        ServiceApi.get('/admin/stats'),
        ServiceApi.get('/admin/doctors/pending'),
        ServiceApi.get('/admin/users'),
      ]);

      if (!mounted) return;
      setState(() {
        final stats = results[0]['data'] as Map<String, dynamic>? ?? {};
        _nbPatients = (stats['totalPatients'] as int?) ?? 0;
        _nbMedecins = (stats['totalDoctors'] as int?) ?? 0;
        _nbAlertes = (stats['totalAlerts'] as int?) ?? 0;
        _nbRdv = (stats['totalAppointments'] as int?) ?? 0;

        _medecinEnAttente = (results[1]['data'] as List<dynamic>?) ?? [];
        _utilisateurs = (results[2]['data'] as List<dynamic>?) ?? [];
        _chargement = false;
      });
    } catch (_) {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _validerMedecin(String userId, String nom) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Valider le médecin'),
        content: Text('Valider le compte de $nom ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Valider', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirme != true) return;
    final res = await ServiceApi.patch('/admin/doctors/$userId/validate', {});
    if (!mounted) return;
    if (res['success'] == true) {
      _snack('$nom validé avec succès', couleur: Colors.green);
      _charger();
    } else {
      _snack(res['message'] ?? 'Erreur', erreur: true);
    }
  }

  Future<void> _rejeterMedecin(String userId, String nom) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Rejeter le médecin'),
        content: Text('Rejeter et supprimer le compte de $nom ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Rejeter', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirme != true) return;
    final res = await ServiceApi.delete('/admin/doctors/$userId/reject');
    if (!mounted) return;
    if (res['success'] == true) {
      _snack('$nom rejeté', couleur: Colors.orange);
      _charger();
    } else {
      _snack(res['message'] ?? 'Erreur', erreur: true);
    }
  }

  Future<void> _supprimerUtilisateur(String userId, String nom) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer l\'utilisateur'),
        content: Text('Supprimer définitivement le compte de $nom ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Supprimer', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirme != true) return;
    final res = await ServiceApi.delete('/admin/users/$userId');
    if (!mounted) return;
    if (res['success'] == true) {
      _snack('$nom supprimé');
      _charger();
    } else {
      _snack(res['message'] ?? 'Erreur', erreur: true);
    }
  }

  void _snack(String msg, {bool erreur = false, Color? couleur}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: couleur ?? (erreur ? ConstantesApp.couleurErreur : ConstantesApp.couleurSecondaire),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<FournisseurAuth>();
    return Scaffold(
      backgroundColor: ConstantesApp.couleurFond,
      appBar: AppBar(
        title: const Text('Administration CamerHealth'),
        backgroundColor: const Color(0xFF6A1B9A),
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _charger),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              auth.deconnexion();
              Navigator.pushReplacementNamed(context, '/connexion');
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(icon: const Icon(Icons.dashboard), text: 'Tableau de bord'),
            Tab(
              icon: Badge(
                label: Text('${_medecinEnAttente.length}'),
                isLabelVisible: _medecinEnAttente.isNotEmpty,
                child: const Icon(Icons.pending_actions),
              ),
              text: 'En attente',
            ),
            Tab(icon: const Icon(Icons.people), text: 'Utilisateurs'),
          ],
        ),
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _ongletStats(),
                _ongletEnAttente(),
                _ongletUtilisateurs(),
              ],
            ),
    );
  }

  // ── Onglet 1 : Stats ──────────────────────────────────────────────────────
  Widget _ongletStats() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Vue globale', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.4,
            children: [
              _carteStats('Patients', '$_nbPatients', Icons.person, Colors.blue),
              _carteStats('Médecins', '$_nbMedecins', Icons.medical_services, Colors.green),
              _carteStats('Alertes', '$_nbAlertes', Icons.warning, Colors.orange),
              _carteStats('Rendez-vous', '$_nbRdv', Icons.calendar_today, Colors.purple),
            ],
          ),
          const SizedBox(height: 24),
          if (_medecinEnAttente.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.orange.shade700),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${_medecinEnAttente.length} médecin(s) en attente de validation',
                      style: TextStyle(color: Colors.orange.shade800, fontWeight: FontWeight.w600),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _tabController.animateTo(1),
                    child: const Text('Voir'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _carteStats(String titre, String valeur, IconData icone, Color couleur) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: couleur.withValues(alpha: 0.1), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            backgroundColor: couleur.withValues(alpha: 0.1),
            child: Icon(icone, color: couleur),
          ),
          const SizedBox(height: 8),
          Text(valeur, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: couleur)),
          Text(titre, style: const TextStyle(fontSize: 13, color: Colors.grey)),
        ],
      ),
    );
  }

  // ── Onglet 2 : Médecins en attente ────────────────────────────────────────
  Widget _ongletEnAttente() {
    if (_medecinEnAttente.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle, size: 64, color: Colors.green),
            SizedBox(height: 16),
            Text('Aucun médecin en attente de validation',
                style: TextStyle(fontSize: 16, color: Colors.grey)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _medecinEnAttente.length,
      itemBuilder: (context, i) {
        final item = _medecinEnAttente[i] as Map<String, dynamic>;
        final doctor = item['doctor'] as Map<String, dynamic>? ?? {};
        final nom = '${doctor['firstName'] ?? ''} ${doctor['lastName'] ?? ''}'.trim();
        final spec = (doctor['specialization'] as String?) ?? 'Non spécifié';
        final email = (item['email'] as String?) ?? '';
        final userId = (item['id'] as String?) ?? '';
        final exp = (doctor['yearsExperience'] as int?) ?? 0;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.purple.shade50,
                      radius: 24,
                      child: const Icon(Icons.person, color: Colors.purple),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Dr. $nom', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          Text(spec, style: const TextStyle(color: Colors.grey)),
                          Text(email, style: const TextStyle(fontSize: 12, color: Colors.blueGrey)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Text('$exp ans d\'exp.', style: TextStyle(fontSize: 11, color: Colors.orange.shade700)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _rejeterMedecin(userId, 'Dr. $nom'),
                        icon: const Icon(Icons.close, color: Colors.red),
                        label: const Text('Rejeter', style: TextStyle(color: Colors.red)),
                        style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _validerMedecin(userId, 'Dr. $nom'),
                        icon: const Icon(Icons.check),
                        label: const Text('Valider'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Onglet 3 : Tous les utilisateurs ──────────────────────────────────────
  Widget _ongletUtilisateurs() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _utilisateurs.length,
      itemBuilder: (context, i) {
        final u = _utilisateurs[i] as Map<String, dynamic>;
        final role = (u['role'] as String?) ?? '';
        final email = (u['email'] as String?) ?? '';
        final userId = (u['id'] as String?) ?? '';
        final valide = (u['isValidated'] as bool?) ?? false;

        final patient = u['patient'] as Map<String, dynamic>?;
        final doctor = u['doctor'] as Map<String, dynamic>?;
        final admin = u['admin'] as Map<String, dynamic>?;
        final profile = patient ?? doctor ?? admin;
        final prenom = (profile?['firstName'] as String?) ?? (profile?['name'] as String?) ?? '';
        final nom2 = (profile?['lastName'] as String?) ?? '';
        final nomAff = '$prenom $nom2'.trim().isEmpty ? email : '$prenom $nom2'.trim();

        Color roleColor;
        IconData roleIcon;
        String roleLabel;
        switch (role) {
          case 'PATIENT':
            roleColor = Colors.blue;
            roleIcon = Icons.person;
            roleLabel = 'Patient';
            break;
          case 'DOCTOR':
            roleColor = Colors.green;
            roleIcon = Icons.medical_services;
            roleLabel = 'Médecin';
            break;
          case 'SUPER_ADMIN':
          case 'ADMIN':
            roleColor = Colors.purple;
            roleIcon = Icons.admin_panel_settings;
            roleLabel = 'Admin';
            break;
          default:
            roleColor = Colors.grey;
            roleIcon = Icons.person;
            roleLabel = role;
        }

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: roleColor.withValues(alpha: 0.1),
              child: Icon(roleIcon, color: roleColor, size: 20),
            ),
            title: Text(nomAff, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(email, style: const TextStyle(fontSize: 12)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: roleColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(roleLabel, style: TextStyle(fontSize: 11, color: roleColor, fontWeight: FontWeight.w600)),
                ),
                if (role == 'DOCTOR' && !valide) ...[
                  const SizedBox(width: 6),
                  const Icon(Icons.pending, color: Colors.orange, size: 16),
                ],
                if (role != 'SUPER_ADMIN' && role != 'ADMIN') ...[
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                    onPressed: () => _supprimerUtilisateur(userId, nomAff),
                    tooltip: 'Supprimer',
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
