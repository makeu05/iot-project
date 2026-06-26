// lib/ecrans/ecran_mes_recommandations.dart
//
// PATIENT — recommandations reçues des médecins (Module 4). Tap = marquer lue.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../constantes/constantes_app.dart';
import '../modeles/recommandation.dart';
import '../services/service_recommandations.dart';

class EcranMesRecommandations extends StatefulWidget {
  const EcranMesRecommandations({super.key});

  @override
  State<EcranMesRecommandations> createState() =>
      _EcranMesRecommandationsState();
}

class _EcranMesRecommandationsState extends State<EcranMesRecommandations> {
  late Future<List<Recommandation>> _futur;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  void _charger() => _futur = ServiceRecommandations.mesRecommandations();

  Future<void> _rafraichir() async {
    setState(_charger);
    await _futur;
  }

  Future<void> _ouvrir(Recommandation r) async {
    if (!r.isRead) {
      await ServiceRecommandations.marquerLue(r.id);
    }
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(r.medecinNom ?? 'Recommandation'),
        content: Text(r.message),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer')),
        ],
      ),
    );
    _rafraichir();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recommandations'),
        backgroundColor: ConstantesApp.couleurPrimaire,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _rafraichir,
        child: FutureBuilder<List<Recommandation>>(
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
                  child: Center(child: Text('Aucune recommandation')),
                ),
              ]);
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: liste.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final r = liste[i];
                final date =
                    DateFormat('dd MMM yyyy, HH:mm', 'fr').format(r.createdAt);
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          ConstantesApp.couleurSecondaire.withValues(alpha: 0.15),
                      child: const Icon(Icons.medical_services,
                          color: ConstantesApp.couleurSecondaire),
                    ),
                    title: Text(r.medecinNom ?? 'Médecin',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                      r.message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: r.isRead
                        ? Text(date,
                            style: const TextStyle(
                                fontSize: 11,
                                color: ConstantesApp.couleurTexteClair))
                        : Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                                color: ConstantesApp.couleurPrimaire,
                                shape: BoxShape.circle),
                          ),
                    onTap: () => _ouvrir(r),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}