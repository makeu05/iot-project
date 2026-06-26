// lib/ecrans/ecran_alertes.dart
//
// Liste des alertes (Module 4).
//  - Patient : ses alertes, tap pour marquer comme lue.
//  - Médecin : alertes de ses patients, avec bouton "Recommander" → envoie
//    une recommandation au patient concerné.
//
// Ouverture :
//   patient  → EcranAlertes()
//   médecin  → EcranAlertes(estMedecin: true)

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../constantes/constantes_app.dart';
import '../modeles/alerte.dart';
import '../services/service_alertes.dart';
import '../services/service_recommandations.dart';
import '../services/service_ia.dart';

class EcranAlertes extends StatefulWidget {
  final bool estMedecin;
  const EcranAlertes({super.key, this.estMedecin = false});

  @override
  State<EcranAlertes> createState() => _EcranAlertesState();
}

class _EcranAlertesState extends State<EcranAlertes> {
  late Future<List<Alerte>> _futur;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  void _charger() => _futur = ServiceAlertes.mesAlertes();

  Future<void> _rafraichir() async {
    setState(_charger);
    await _futur;
  }

  Future<void> _marquerLue(Alerte a) async {
    if (a.isRead) return;
    await ServiceAlertes.marquerLue(a.id);
    _rafraichir();
  }

  Future<void> _recommander(Alerte a) async {
    final ctrl = TextEditingController(
      text: 'Suite à votre alerte (${_libelleType(a.type)}), je vous recommande de ',
    );
    bool chargementIA = false;
    final envoye = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Envoyer une recommandation'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: ctrl,
                maxLines: 5,
                autofocus: true,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Votre recommandation au patient…',
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  icon: chargementIA
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome, color: Color(0xFF7E57C2)),
                  label: Text(chargementIA ? 'Génération…' : 'Brouillon IA'),
                  onPressed: chargementIA
                      ? null
                      : () async {
                          setDialog(() => chargementIA = true);
                          try {
                            final brouillon =
                                await ServiceIa.brouillonRecommandation(
                              patientId: a.patientId,
                              alertId: a.id,
                            );
                            ctrl.text = brouillon;
                          } catch (_) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Brouillon IA indisponible')),
                              );
                            }
                          } finally {
                            setDialog(() => chargementIA = false);
                          }
                        },
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Annuler')),
            ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Envoyer')),
          ],
        ),
      ),
    );

    if (envoye == true) {
      try {
        await ServiceRecommandations.creer(
          patientId: a.patientId,
          alertId: a.id,
          message: ctrl.text.trim(),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Recommandation envoyée au patient')),
          );
        }
        // on marque l'alerte traitée
        await ServiceAlertes.marquerLue(a.id);
        _rafraichir();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('$e'),
            backgroundColor: ConstantesApp.couleurErreur,
          ));
        }
      }
    }
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alertes'),
        backgroundColor: ConstantesApp.couleurPrimaire,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _rafraichir,
        child: FutureBuilder<List<Alerte>>(
          future: _futur,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final liste = snap.data ?? [];
            if (liste.isEmpty) {
              return ListView(children: const [
                Padding(
                  padding: EdgeInsets.only(top: 120),
                  child: Center(child: Text('Aucune alerte')),
                ),
              ]);
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: liste.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _carte(liste[i]),
            );
          },
        ),
      ),
    );
  }

  Widget _carte(Alerte a) {
    final couleur = _couleurSeverite(a.severity);
    final date = DateFormat('dd MMM yyyy, HH:mm', 'fr').format(a.createdAt);
    return Opacity(
      opacity: a.isRead ? 0.6 : 1,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border(left: BorderSide(color: couleur, width: 5)),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 6,
                offset: const Offset(0, 2)),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(_iconeType(a.type), color: couleur, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.estMedecin && a.patientNom != null
                          ? a.patientNom!
                          : _libelleType(a.type),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  _badge(a.severity, couleur),
                ],
              ),
              const SizedBox(height: 8),
              Text(a.message),
              const SizedBox(height: 6),
              Text(date,
                  style: const TextStyle(
                      fontSize: 12,
                      color: ConstantesApp.couleurTexteClair)),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: widget.estMedecin
                    ? TextButton.icon(
                        onPressed: () => _recommander(a),
                        icon: const Icon(Icons.medical_services, size: 18),
                        label: const Text('Recommander'),
                      )
                    : (a.isRead
                        ? const Text('Lue',
                            style: TextStyle(
                                fontSize: 12,
                                color: ConstantesApp.couleurTexteClair))
                        : TextButton(
                            onPressed: () => _marquerLue(a),
                            child: const Text('Marquer comme lue'),
                          )),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge(String severity, Color couleur) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: couleur.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(_libelleSeverite(severity),
            style: TextStyle(
                color: couleur, fontSize: 11, fontWeight: FontWeight.w600)),
      );

  Color _couleurSeverite(String s) {
    switch (s) {
      case 'CRITICAL':
        return const Color(0xFFC62828);
      case 'HIGH':
        return const Color(0xFFEA4335);
      case 'MEDIUM':
        return const Color(0xFFFB8C00);
      default:
        return const Color(0xFF5F6368);
    }
  }

  String _libelleSeverite(String s) {
    switch (s) {
      case 'CRITICAL':
        return 'Critique';
      case 'HIGH':
        return 'Élevée';
      case 'MEDIUM':
        return 'Moyenne';
      default:
        return 'Faible';
    }
  }

  IconData _iconeType(String t) {
    switch (t) {
      case 'HIGH_TEMPERATURE':
        return Icons.thermostat;
      case 'LOW_SPO2':
        return Icons.air;
      case 'ABNORMAL_HEART_RATE':
        return Icons.favorite;
      default:
        return Icons.notifications;
    }
  }

  String _libelleType(String t) {
    switch (t) {
      case 'HIGH_TEMPERATURE':
        return 'Température élevée';
      case 'LOW_SPO2':
        return 'Saturation basse';
      case 'ABNORMAL_HEART_RATE':
        return 'Rythme cardiaque anormal';
      default:
        return 'Alerte';
    }
  }
}