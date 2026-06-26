// lib/ecrans/ecran_assistant_ia.dart
//
// Assistant santé conversationnel (côté patient), propulsé par Gemini via le backend.

import 'package:flutter/material.dart';
import '../constantes/constantes_app.dart';
import '../services/service_ia.dart';

class EcranAssistantIa extends StatefulWidget {
  const EcranAssistantIa({super.key});

  @override
  State<EcranAssistantIa> createState() => _EcranAssistantIaState();
}

class _EcranAssistantIaState extends State<EcranAssistantIa> {
  final TextEditingController _controleur = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<TourIa> _messages = [];
  bool _enChargement = false;

  @override
  void initState() {
    super.initState();
    _messages.add(const TourIa(
      role: 'model',
      text:
          "Bonjour 👋 Je suis votre assistant santé. Je peux vous donner des informations "
          "générales et expliquer vos ordonnances. Je ne remplace pas votre médecin : "
          "pour tout symptôme grave, contactez-le ou appelez les urgences.",
    ));
  }

  @override
  void dispose() {
    _controleur.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _envoyer() async {
    final texte = _controleur.text.trim();
    if (texte.isEmpty || _enChargement) return;

    setState(() {
      _messages.add(TourIa(role: 'user', text: texte));
      _enChargement = true;
      _controleur.clear();
    });
    _defilerEnBas();

    try {
      // On transmet l'historique (sans le tout dernier message déjà envoyé séparément).
      final historique = _messages.sublist(0, _messages.length - 1);
      final reponse =
          await ServiceIa.assistant(message: texte, historique: historique);
      setState(() => _messages.add(TourIa(role: 'model', text: reponse)));
    } catch (e) {
      setState(() => _messages.add(TourIa(
            role: 'model',
            text: "Désolé, une erreur est survenue. Réessayez plus tard.",
          )));
    } finally {
      setState(() => _enChargement = false);
      _defilerEnBas();
    }
  }

  void _defilerEnBas() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ConstantesApp.couleurFond,
      appBar: AppBar(
        backgroundColor: ConstantesApp.couleurPrimaire,
        foregroundColor: Colors.white,
        title: const Text('Assistant santé'),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length + (_enChargement ? 1 : 0),
              itemBuilder: (context, index) {
                if (_enChargement && index == _messages.length) {
                  return const _BulleChargement();
                }
                final m = _messages[index];
                return _Bulle(estUtilisateur: m.role == 'user', texte: m.text);
              },
            ),
          ),
          _zoneSaisie(),
        ],
      ),
    );
  }

  Widget _zoneSaisie() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 6),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controleur,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _envoyer(),
                decoration: InputDecoration(
                  hintText: 'Posez une question…',
                  filled: true,
                  fillColor: ConstantesApp.couleurFond,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              backgroundColor: ConstantesApp.couleurPrimaire,
              child: IconButton(
                icon: const Icon(Icons.send, color: Colors.white),
                onPressed: _enChargement ? null : _envoyer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bulle extends StatelessWidget {
  final bool estUtilisateur;
  final String texte;
  const _Bulle({required this.estUtilisateur, required this.texte});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: estUtilisateur ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        decoration: BoxDecoration(
          color: estUtilisateur ? ConstantesApp.couleurPrimaire : Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          texte,
          style: TextStyle(
            color: estUtilisateur ? Colors.white : ConstantesApp.couleurTexteFonce,
            height: 1.35,
          ),
        ),
      ),
    );
  }
}

class _BulleChargement extends StatelessWidget {
  const _BulleChargement();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}
