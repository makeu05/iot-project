import 'package:flutter/material.dart';
import '../modeles/medecin.dart';
import '../services/service_medecins.dart';
import '../widgets/medecin_card.dart';
import 'ecran_detail_medecin.dart';

class EcranListeMedecins extends StatefulWidget {
  const EcranListeMedecins({super.key});

  @override
  State<EcranListeMedecins> createState() => _EcranListeMedecinsState();
}

class _EcranListeMedecinsState extends State<EcranListeMedecins> {
  List<Medecin> _medecins = [];
  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() => _chargement = true);
    final medecins = await ServiceMedecins.lister();
    if (mounted) setState(() { _medecins = medecins; _chargement = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Médecins disponibles'),
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _charger,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${_medecins.length} médecin(s)',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 0.75,
                      ),
                      itemCount: _medecins.length,
                      itemBuilder: (context, index) {
                        final medecin = _medecins[index];
                        return MedecinCard(
                          medecin: medecin,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EcranDetailMedecin(medecin: medecin),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
