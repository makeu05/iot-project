// lib/ecrans/ecran_mes_ordonnances.dart
//
// Écran PATIENT — liste de ses ordonnances (UC08). Tape une carte pour le détail.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../constantes/constantes_app.dart';
import '../modeles/ordonnance.dart';
import '../services/service_ordonnances.dart';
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
        subtitle: Text(
            '$date • ${o.items.length} médicament(s)'),
        trailing: const Icon(Icons.chevron_right),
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