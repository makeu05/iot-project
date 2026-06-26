// lib/ecrans/ecran_mes_ordonnances.dart
//
// Écran PATIENT — liste de ses ordonnances (UC08). Tape une carte pour le détail.
// Bouton « Expliquer » : demande à l'IA d'expliquer l'ordonnance en langage simple.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../constantes/constantes_app.dart';
import '../modeles/ordonnance.dart';
import '../services/service_ordonnances.dart';
import '../services/service_ia.dart';
import 'ecran_detail_ordonnance.dart';

class EcranMesOrdonnances extends StatefulWidget {
  const EcranMesOrdonnances({Key? key}) : super(key: key);

  @override
  State<EcranMesOrdonnances> createState() => _EcranMesOrdonnancesState();
}

class _EcranMesOrdonnancesState extends State<EcranMesOrdonnances> {
  late Future<List<Ordonnance>> _futur;

  @override
  void initState() {
    super.initState();
    _futur = ServiceOrdonnances.mesOrdonnances();
  }

  Future<void> _rafraichir() async {
    setState(() => _futur = ServiceOrdonnances.mesOrdonnances());
    await _futur;
  }

  /// Ouvre une feuille déroulante avec l'explication IA de l'ordonnance.
  void _expliquer(Ordonnance o) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _FeuilleExplication(prescriptionId: o.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes ordonnances')),
      body: RefreshIndicator(
        onRefresh: _rafraichir,
        child: FutureBuilder<List<Ordonnance>>(
          future: _futur,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return _vide('Erreur : ${snap.error}');
            }
            final liste = snap.data ?? [];
            if (liste.isEmpty) {
              return _vide('Aucune ordonnance pour le moment');
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: liste.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _carte(liste[i]),
            );
          },
        ),
      ),
    );
  }

  Widget _carte(Ordonnance o) {
    final date = DateFormat('dd MMM yyyy', 'fr').format(o.createdAt);
    return Card(
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Color(0x1A1A73E8),
          child: Icon(Icons.description, color: ConstantesApp.couleurPrimaire),
        ),
        title: Text(o.nomMedecin ?? 'Médecin',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('$date • ${o.items.length} médicament(s)'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.auto_awesome,
                  color: Color(0xFF7E57C2)),
              tooltip: 'Expliquer avec l\'IA',
              onPressed: () => _expliquer(o),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => EcranDetailOrdonnance(ordonnance: o)),
        ),
      ),
    );
  }

  Widget _vide(String msg) => ListView(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 120),
            child: Center(
              child: Text(msg,
                  style: const TextStyle(
                      color: ConstantesApp.couleurTexteClair)),
            ),
          ),
        ],
      );
}

/// Contenu de la feuille déroulante : charge et affiche l'explication IA.
class _FeuilleExplication extends StatelessWidget {
  final String prescriptionId;
  const _FeuilleExplication({required this.prescriptionId});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.5,
      minChildSize: 0.3,
      maxChildSize: 0.9,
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
                  Text('Explication de votre ordonnance',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: FutureBuilder<String>(
                  future: ServiceIa.expliquer(
                      type: 'prescription', id: prescriptionId),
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
                      return Center(
                        child: Text(
                          'Désolé, explication indisponible pour le moment.',
                          style: TextStyle(
                              color: ConstantesApp.couleurTexteClair),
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
                              color: ConstantesApp.couleurAlerte
                                  .withOpacity(0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'Ceci est une explication générée automatiquement. '
                              'Suivez toujours les indications de votre médecin et '
                              'contactez-le en cas de doute.',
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