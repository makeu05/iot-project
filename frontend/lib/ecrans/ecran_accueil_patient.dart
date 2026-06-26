import 'package:camerhealth/widgets/barre_navigation_patient.dart';
import 'package:camerhealth/widgets/notification_icon.dart';
import 'package:camerhealth/widgets/carte_donnees_vitales.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constantes/constantes_app.dart';
import '../fournisseurs/fournisseur_auth.dart';
import '../modeles/mesure_vitale.dart';
import '../services/service_vitales.dart';
import 'ecran_statistiques.dart';
import 'ecran_prevention.dart';
import 'ecran_donnees_vitales.dart';
import 'ecran_rapport.dart';
import 'ecran_compte.dart';
import 'ecran_liste_discussions.dart';
import 'ecran_liste_medecins.dart';
import 'ecran_assistant_ia.dart';
import 'ecran_mes_ordonnances.dart';
import 'ecran_alertes.dart';
import 'ecran_rendez_vous.dart';
import 'ecran_seuils.dart';
import 'ecran_observance_patient.dart';
import '../services/service_api.dart';
import 'ecran_urgence_patient.dart';
import 'ecran_observance.dart';

class EcranAccueilPatient extends StatefulWidget {
  const EcranAccueilPatient({super.key});

  @override
  State<EcranAccueilPatient> createState() => _EcranAccueilPatientState();
}

class _EcranAccueilPatientState extends State<EcranAccueilPatient> {
  int _selectedIndex = 0;

  String _getPageTitle() {
    switch (_selectedIndex) {
      case 0:
        return ConstantesApp.nomApp;
      case 1:
        return 'Données Vitales';
      case 2:
        return 'Discussions';
      case 3:
        return 'Compte';
      default:
        return ConstantesApp.nomApp;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _getPageTitle(),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        leading: Container(
          margin: const EdgeInsets.only(left: 10),
          child: Image.asset('assets/logo.png', height: 40),
        ),
        actions: [const NotificationIcon()],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _AccueilBody(),
          const EcranDonneesVitales(),
          const EcranListeDiscussions(),
          const EcranCompte(),
        ],
      ),
      bottomNavigationBar: BarreNavigationPatient(
        selectedIndex: _selectedIndex,
        onItemTapped: (index) {
          setState(() => _selectedIndex = index);
        },
      ),
    );
  }
}

/// Corps de l'écran d'accueil patient
class _AccueilBody extends StatefulWidget {
  @override
  State<_AccueilBody> createState() => _AccueilBodyState();
}

class _AccueilBodyState extends State<_AccueilBody> {
  MesureVitale? _derniereMesure;

  @override
  void initState() {
    super.initState();
    _chargerVitaux();
  }

  Future<void> _chargerVitaux() async {
    try {
      final m = await ServiceVitales.derniere();
      if (mounted) setState(() => _derniereMesure = m);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<FournisseurAuth>(context);
    final prenom = authProvider.utilisateurActuel?.nomUtilisateur ?? 'Patient';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(prenom),
            const SizedBox(height: 16),
            _buildCapteurCard(),
            const SizedBox(height: 16),
            CarteDonneesVitales(
              heartRate: _derniereMesure?.heartRate,
              temperature: _derniereMesure?.temperature,
              spO2: _derniereMesure?.spO2,
              steps: _derniereMesure?.steps,
              enDirect: _derniereMesure != null,
            ),
            const SizedBox(height: 24),
            const Text(
              'Services',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: ConstantesApp.couleurTexteClair,
              ),
            ),
            const SizedBox(height: 12),
            _buildServicesGrid(context),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  // ─── Header ────────────────────────────────────────────────────────────────

  Widget _buildHeader(String prenom) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Bonjour, ',
                style: TextStyle(
                  fontSize: 14,
                  color: ConstantesApp.couleurTexteClair,
                ),
              ),
              TextSpan(
                text: prenom,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─── Carte Capteur IoT ─────────────────────────────────────────────────────

  Widget _buildCapteurCard() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Appareils connectés',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: ConstantesApp.couleurTexteClair,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            // color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: ConstantesApp.couleurPrimaire.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.bluetooth,
                  color: ConstantesApp.couleurPrimaire,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Google pixel watch 1',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Connecté et actif',
                      style: TextStyle(
                        color: Color(0xFF34A853),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.chevron_right,
                  color: ConstantesApp.couleurPrimaire,
                ),
                onPressed: () {},
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─── Helpers ───────────────────────────────────────────────────────────────

  Widget _buildServicesGrid(BuildContext context) {
    final services = [
      _ServiceItem(
  icon: Icons.medication,
  label: 'Mon traitement',
  color: const Color(0xFF26A69A),
  onTap: () => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const EcranObservance()),
  ),
),
      _ServiceItem(
  icon: Icons.sos,
  label: 'Urgence (SOS)',
  color: ConstantesApp.couleurErreur,
  onTap: () => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const EcranUrgencePatient()),
  ),
),
      _ServiceItem(
        icon: Icons.auto_awesome,
        label: 'Assistant santé',
        color: const Color(0xFF7E57C2),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const EcranAssistantIa()),
        ),
      ),
      _ServiceItem(
        icon: Icons.assignment,
        label: 'Rapports',
        color: ConstantesApp.couleurPrimaire,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const EcranRapport()),
        ),
      ),
      _ServiceItem(
        icon: Icons.bar_chart,
        label: 'Statistiques',
        color: const Color(0xFFFB8C00),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const EcranStatistiques()),
        ),
      ),
      _ServiceItem(
        icon: Icons.shield,
        label: 'Prévention',
        color: ConstantesApp.couleurSecondaire,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const EcranPrevention()),
        ),
      ),
      _ServiceItem(
        icon: Icons.medical_services,
        label: 'Médecins',
        color: const Color(0xFF00ACC1),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const EcranListeMedecins()),
        ),
      ),
      _ServiceItem(
        icon: Icons.receipt_long,
        label: 'Ordonnances',
        color: const Color(0xFF26A69A),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const EcranMesOrdonnances()),
        ),
      ),
      _ServiceItem(
        icon: Icons.notifications_active,
        label: 'Alertes',
        color: const Color(0xFFE53935),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const EcranAlertes()),
        ),
      ),
      _ServiceItem(
        icon: Icons.calendar_today,
        label: 'Rendez-vous',
        color: const Color(0xFF8E24AA),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const EcranRendezVous()),
        ),
      ),
      _ServiceItem(
        icon: Icons.tune,
        label: 'Mes seuils',
        color: const Color(0xFF00897B),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const EcranSeuils()),
        ),
      ),
      _ServiceItem(
        icon: Icons.medication_liquid,
        label: 'Observance',
        color: const Color(0xFF1976D2),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const EcranObservancePatient()),
        ),
      ),
    ];

    return Column(
      children: [
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.0,
          children: services.map(_buildCarteService).toList(),
        ),
        const SizedBox(height: 16),
        // ── Bouton SOS ──────────────────────────────────────────────────
        _BoutonSos(),
      ],
    );
  }

  Widget _buildCarteService(_ServiceItem service) {
    return Card(
      elevation: 2,
      child: GestureDetector(
        onTap: service.onTap,
        child: Container(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: service.color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(service.icon, color: service.color, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                service.label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: service.color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Modèle interne pour les services ──────────────────────────────────────

class _ServiceItem {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ServiceItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
}

// ─── Bouton SOS ────────────────────────────────────────────────────────────

class _BoutonSos extends StatefulWidget {
  @override
  State<_BoutonSos> createState() => _BoutonSosState();
}

class _BoutonSosState extends State<_BoutonSos> {
  bool _envoi = false;

  Future<String?> _obtenirPosition() async => null;

  Future<void> _declencherSos() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Alerte SOS'),
        content: const Text(
          'Voulez-vous vraiment déclencher une alerte d\'urgence ? '
          'Votre médecin sera notifié immédiatement.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmer SOS', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => _envoi = true);
    try {
      final coords = await _obtenirPosition();
      final message = coords != null
          ? 'Alerte SOS déclenchée par le patient. Position GPS : $coords'
          : 'Alerte SOS déclenchée par le patient. (Position GPS indisponible)';

      final res = await ServiceApi.post('/alerts', {
        'type': 'GENERAL',
        'message': message,
        'severity': 'CRITICAL',
        if (coords != null) 'latitude': double.parse(coords.split(',')[0]),
        if (coords != null) 'longitude': double.parse(coords.split(',')[1]),
      });
      if (!mounted) return;
      if (res['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Alerte SOS envoyée. Votre médecin a été notifié.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 4),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res['message'] ?? 'Erreur lors de l\'envoi'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur réseau : $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _envoi ? null : _declencherSos,
        icon: _envoi
            ? const SizedBox(
                width: 20, height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : const Icon(Icons.sos, size: 28),
        label: const Text('Urgence SOS', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 4,
        ),
      ),
    );
  }
}