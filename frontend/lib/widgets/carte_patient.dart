// lib/widgets/carte_patient.dart

import 'package:flutter/material.dart';

/// Carte patient réutilisable.
class CartePatient extends StatelessWidget {
  final String id;
  final String nom;
  final String prenom;
  final int age;
  final String? photoUrl;
  final int alertes;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const CartePatient({
    Key? key,
    required this.id,
    required this.nom,
    required this.prenom,
    required this.age,
    this.photoUrl,
    this.alertes = 0,
    this.onTap,
    this.onDelete,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundImage:
                    photoUrl != null ? NetworkImage(photoUrl!) : null,
                child: photoUrl == null
                    ? const Icon(Icons.person, size: 28)
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$prenom $nom',
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(age > 0 ? 'Âge : $age ans' : 'Âge : —',
                        style: const TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
              if (alertes > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEA4335).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('$alertes alerte${alertes > 1 ? 's' : ''}',
                      style: const TextStyle(
                          color: Color(0xFFEA4335),
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                ),
              if (onDelete != null)
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: onDelete,
                ),
            ],
          ),
        ),
      ),
    );
  }
}