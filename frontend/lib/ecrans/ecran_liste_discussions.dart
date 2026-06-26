import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../fournisseurs/fournisseur_chat.dart';
import '../constantes/constantes_app.dart';
import 'ecran_detail_discussion.dart';

class EcranListeDiscussions extends StatefulWidget {
  const EcranListeDiscussions({super.key});

  @override
  State<EcranListeDiscussions> createState() => _EcranListeDiscussionsState();
}

class _EcranListeDiscussionsState extends State<EcranListeDiscussions> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<FournisseurChat>(context, listen: false).chargerConversations();
    });
  }

  @override
  Widget build(BuildContext context) {
    final body = Consumer<FournisseurChat>(
      builder: (context, chatProvider, _) {
        if (chatProvider.estEnChargement) {
          return const Center(child: CircularProgressIndicator());
        }

        final discussions = chatProvider.getApercusDiscussions();

        if (discussions.isEmpty) {
          return const Center(child: Text('Aucune discussion'));
        }

        return ListView.builder(
          itemCount: discussions.length,
          itemBuilder: (context, index) {
            final discussion = discussions[index];
            return ListTile(
              leading: CircleAvatar(
                backgroundColor: ConstantesApp.couleurSecondaire.withValues(alpha: 0.1),
                child: Text(
                  (discussion['nom'] as String)[0].toUpperCase(),
                  style: const TextStyle(
                    color: ConstantesApp.couleurSecondaire,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              title: Row(
                children: [
                  Text(
                    discussion['nom'],
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (discussion['estEnLigne'] == true) ...[
                    const SizedBox(width: 8),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
              subtitle: Text(
                discussion['dernierMessage'],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: ConstantesApp.couleurTexteClair),
              ),
              trailing: Text(
                discussion['heure'],
                style: TextStyle(
                  color: ConstantesApp.couleurTexteClair,
                  fontSize: 12,
                ),
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EcranDetailDiscussion(
                      discussionId: discussion['id'],
                      nomContact: discussion['nom'],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );

    // Si déjà dans un Scaffold (onglet patient), on retourne directement le body
    if (Scaffold.maybeOf(context) != null) {
      return SafeArea(child: body);
    }

    // Sinon (portail médecin), on ajoute notre propre Scaffold
    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
        backgroundColor: ConstantesApp.couleurPrimaire,
        foregroundColor: Colors.white,
      ),
      body: body,
    );
  }
}
