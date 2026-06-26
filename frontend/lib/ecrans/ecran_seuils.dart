import 'package:flutter/material.dart';
import '../constantes/constantes_app.dart';
import '../services/service_api.dart';

class EcranSeuils extends StatefulWidget {
  const EcranSeuils({super.key});

  @override
  State<EcranSeuils> createState() => _EcranSeuilsState();
}

class _EcranSeuilsState extends State<EcranSeuils> {
  bool _chargement = true;
  Map<String, dynamic>? _seuils;
  Map<String, dynamic>? _defauts;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() => _chargement = true);
    try {
      final res = await ServiceApi.get('/thresholds/me');
      if (res['success'] == true && mounted) {
        final data = res['data'] as Map<String, dynamic>;
        setState(() {
          _seuils = data['threshold'] as Map<String, dynamic>?;
          _defauts = data['defaults'] as Map<String, dynamic>?;
          _chargement = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _chargement = false);
    }
  }

  double? _val(String key) {
    if (_seuils != null && _seuils![key] != null) {
      return (_seuils![key] as num).toDouble();
    }
    if (_defauts != null && _defauts![key] != null) {
      return (_defauts![key] as num).toDouble();
    }
    return null;
  }

  bool _estPersonnalise(String key) =>
      _seuils != null && _seuils![key] != null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes seuils vitaux'),
        backgroundColor: ConstantesApp.couleurPrimaire,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _charger,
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
                    // ── Info ──────────────────────────────────────────────
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: ConstantesApp.couleurPrimaire.withAlpha(20),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: ConstantesApp.couleurPrimaire.withAlpha(60),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, color: ConstantesApp.couleurPrimaire),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Ces seuils définissent les valeurs normales de vos constantes. '
                              'Votre médecin peut les personnaliser.',
                              style: TextStyle(fontSize: 13, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ── Fréquence cardiaque ───────────────────────────────
                    _SectionSeuil(
                      titre: 'Fréquence cardiaque',
                      icone: Icons.favorite,
                      couleur: Colors.red,
                      unite: 'bpm',
                      lignes: [
                        _LigneSeuil(
                          label: 'Minimum',
                          valeur: _val('heartRateMin'),
                          personnalise: _estPersonnalise('heartRateMin'),
                        ),
                        _LigneSeuil(
                          label: 'Maximum',
                          valeur: _val('heartRateMax'),
                          personnalise: _estPersonnalise('heartRateMax'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // ── Température ───────────────────────────────────────
                    _SectionSeuil(
                      titre: 'Température',
                      icone: Icons.thermostat,
                      couleur: Colors.orange,
                      unite: '°C',
                      lignes: [
                        _LigneSeuil(
                          label: 'Maximum',
                          valeur: _val('temperatureMax'),
                          personnalise: _estPersonnalise('temperatureMax'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // ── SpO2 ─────────────────────────────────────────────
                    _SectionSeuil(
                      titre: 'Saturation en oxygène (SpO₂)',
                      icone: Icons.air,
                      couleur: Colors.blue,
                      unite: '%',
                      lignes: [
                        _LigneSeuil(
                          label: 'Minimum',
                          valeur: _val('spO2Min'),
                          personnalise: _estPersonnalise('spO2Min'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // ── Legende ───────────────────────────────────────────
                    Row(
                      children: [
                        _PuceLegende(
                          couleur: ConstantesApp.couleurSecondaire,
                          label: 'Personnalise par votre medecin',
                        ),
                        const SizedBox(width: 16),
                        _PuceLegende(
                          couleur: Colors.grey,
                          label: 'Valeur par defaut',
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // ── Message si pas de seuils personnalisés ────────────
                    if (_seuils == null)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.amber.withAlpha(30),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.amber),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.warning_amber, color: Colors.amber),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Aucun seuil personnalisé. Les valeurs affichées sont les valeurs par défaut. '
                                'Contactez votre médecin pour les adapter à votre situation.',
                                style: TextStyle(fontSize: 13, height: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _SectionSeuil extends StatelessWidget {
  final String titre;
  final IconData icone;
  final Color couleur;
  final String unite;
  final List<_LigneSeuil> lignes;

  const _SectionSeuil({
    required this.titre,
    required this.icone,
    required this.couleur,
    required this.unite,
    required this.lignes,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: couleur.withAlpha(30),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icone, color: couleur, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    titre,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            ...lignes.map((l) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(l.label, style: const TextStyle(color: Colors.grey)),
                  Row(
                    children: [
                      Text(
                        l.valeur != null ? '${l.valeur} $unite' : '—',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: l.personnalise
                              ? ConstantesApp.couleurSecondaire
                              : Colors.black87,
                        ),
                      ),
                      if (l.personnalise) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.verified, size: 16, color: ConstantesApp.couleurSecondaire),
                      ],
                    ],
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }
}

class _LigneSeuil {
  final String label;
  final double? valeur;
  final bool personnalise;
  const _LigneSeuil({required this.label, this.valeur, required this.personnalise});
}

class _PuceLegende extends StatelessWidget {
  final Color couleur;
  final String label;
  const _PuceLegende({required this.couleur, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12, height: 12,
          decoration: BoxDecoration(color: couleur, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}
