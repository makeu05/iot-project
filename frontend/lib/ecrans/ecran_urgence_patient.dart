// lib/ecrans/ecran_urgence_patient.dart
//
// Écran PATIENT — bouton SOS (UC32) + gestion des contacts d'urgence.

import 'package:flutter/material.dart';
import '../constantes/constantes_app.dart';
import '../modeles/urgence.dart';
import '../services/service_urgence.dart';

class EcranUrgencePatient extends StatefulWidget {
  const EcranUrgencePatient({super.key});

  @override
  State<EcranUrgencePatient> createState() => _EcranUrgencePatientState();
}

class _EcranUrgencePatientState extends State<EcranUrgencePatient> {
  bool _envoiEnCours = false;
  late Future<List<ContactUrgence>> _contacts;

  @override
  void initState() {
    super.initState();
    _contacts = ServiceUrgence.contacts();
  }

  void _rechargerContacts() {
    setState(() {
      _contacts = ServiceUrgence.contacts();
    });
  }

  Future<void> _confirmerSos() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Déclencher une urgence ?'),
        content: const Text(
          'Votre médecin référent sera alerté immédiatement, avec votre '
          'position si elle est disponible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: ConstantesApp.couleurErreur,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Envoyer le SOS'),
          ),
        ],
      ),
    );
    if (ok == true) _envoyerSos();
  }

  Future<void> _envoyerSos() async {
    setState(() => _envoiEnCours = true);
    try {
      final res = await ServiceUrgence.declencherSos();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: ConstantesApp.couleurSecondaire,
            content: Text(res.avecPosition
                ? 'SOS envoyé avec votre position. Votre médecin est alerté.'
                : 'SOS envoyé (sans position : localisation indisponible).'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: ConstantesApp.couleurErreur,
            content: Text('$e'.replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _envoiEnCours = false);
    }
  }

  Future<void> _ajouterContact() async {
    final nom = TextEditingController();
    final tel = TextEditingController();
    final rel = TextEditingController();
    final ajoute = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nouveau contact d\'urgence'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nom,
              decoration: const InputDecoration(labelText: 'Nom'),
            ),
            TextField(
              controller: tel,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Téléphone'),
            ),
            TextField(
              controller: rel,
              decoration:
                  const InputDecoration(labelText: 'Lien (ex : conjoint)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
    if (ajoute == true) {
      try {
        await ServiceUrgence.ajouterContact(
          name: nom.text.trim(),
          phone: tel.text.trim(),
          relation: rel.text.trim(),
        );
        _rechargerContacts();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$e'.replaceFirst('Exception: ', ''))),
          );
        }
      }
    }
    nom.dispose();
    tel.dispose();
    rel.dispose();
  }

  Future<void> _supprimerContact(ContactUrgence c) async {
    await ServiceUrgence.supprimerContact(c.id);
    _rechargerContacts();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ConstantesApp.couleurFond,
      appBar: AppBar(
        title: const Text('Urgence'),
        backgroundColor: ConstantesApp.couleurErreur,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              Center(child: _boutonSos()),
              const SizedBox(height: 12),
              const Center(
                child: Text(
                  'Appuyez en cas d\'urgence médicale',
                  style: TextStyle(color: ConstantesApp.couleurTexteClair),
                ),
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Contacts d\'urgence',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  TextButton.icon(
                    onPressed: _ajouterContact,
                    icon: const Icon(Icons.add),
                    label: const Text('Ajouter'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _listeContacts(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _boutonSos() {
    return GestureDetector(
      onTap: _envoiEnCours ? null : _confirmerSos,
      child: Container(
        width: 200,
        height: 200,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: ConstantesApp.couleurErreur,
          boxShadow: [
            BoxShadow(
              color: ConstantesApp.couleurErreur.withValues(alpha: 0.4),
              blurRadius: 24,
              spreadRadius: 4,
            ),
          ],
        ),
        child: Center(
          child: _envoiEnCours
              ? const CircularProgressIndicator(color: Colors.white)
              : const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.sos, color: Colors.white, size: 64),
                    SizedBox(height: 4),
                    Text(
                      'SOS',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _listeContacts() {
    return FutureBuilder<List<ContactUrgence>>(
      future: _contacts,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final liste = snap.data ?? [];
        if (liste.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Aucun contact d\'urgence. Ajoutez-en un pour qu\'il soit '
                'prévenu en cas de SOS.',
                style: TextStyle(color: ConstantesApp.couleurTexteClair),
              ),
            ),
          );
        }
        return Column(
          children: liste
              .map(
                (c) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.contact_phone,
                        color: ConstantesApp.couleurPrimaire),
                    title: Text(c.name),
                    subtitle: Text(
                      [c.phone, if (c.relation != null) c.relation]
                          .whereType<String>()
                          .join(' • '),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline,
                          color: ConstantesApp.couleurErreur),
                      onPressed: () => _supprimerContact(c),
                    ),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }
}