import 'package:flutter/material.dart';
import '../services/service_api.dart';

/// Écran pour signaler des symptômes

class EcranSymptomes extends StatefulWidget {
  const EcranSymptomes({super.key});

  @override
  State<EcranSymptomes> createState() => _EcranSympromesState();
}

class _EcranSympromesState extends State<EcranSymptomes> {
  final TextEditingController _controllerDescription = TextEditingController();
  final List<String> _symptomesSelectionnes = [];
  bool _envoi = false;

  Future<void> _envoyerSymptomes() async {
    if (_symptomesSelectionnes.isEmpty && _controllerDescription.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner au moins un symptôme')),
      );
      return;
    }
    setState(() => _envoi = true);
    try {
      final desc = _controllerDescription.text.trim();
      final liste = _symptomesSelectionnes.join(', ');
      final message = [
        if (liste.isNotEmpty) 'Symptômes : $liste',
        if (desc.isNotEmpty) 'Description : $desc',
      ].join(' — ');
      final res = await ServiceApi.post('/alerts', {
        'type': 'GENERAL',
        'message': message,
        'severity': 'MEDIUM',
      });
      if (!mounted) return;
      if (res['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Symptômes envoyés. Votre médecin a été notifié.'),
            backgroundColor: Colors.green,
          ),
        );
        setState(() {
          _symptomesSelectionnes.clear();
          _controllerDescription.clear();
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message'] ?? 'Erreur')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur réseau : $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  void dispose() {
    _controllerDescription.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Signaler des Symptômes'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Sélectionnez vos symptômes',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              _construireCheckboxSymptome('Mal de tête'),
              _construireCheckboxSymptome('Fièvre'),
              _construireCheckboxSymptome('Toux'),
              _construireCheckboxSymptome('Fatigue'),
              _construireCheckboxSymptome('Nausée'),
              const SizedBox(height: 20),
              const Text(
                'Description additionnelle',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _controllerDescription,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Décrivez vos symptômes...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _envoi ? null : _envoyerSymptomes,
                  child: _envoi
                      ? const SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Envoyer'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _construireCheckboxSymptome(String symptome) {
    return CheckboxListTile(
      title: Text(symptome),
      value: _symptomesSelectionnes.contains(symptome),
      onChanged: (value) {
        setState(() {
          if (value == true) {
            _symptomesSelectionnes.add(symptome);
          } else {
            _symptomesSelectionnes.remove(symptome);
          }
        });
      },
    );
  }
}
