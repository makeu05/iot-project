import 'specialisation.dart';

class Medecin {
  final String id;       // doctor.id (pour rendez-vous)
  final String userId;   // user.id (pour messagerie)
  final String nom;
  final String specialisationId;
  final String? specialisationNom; // depuis l'API
  final String? photoUrl;
  final String? email;
  final String telephone;
  final String adresse;
  final double note;
  final int experience;
  final String description;

  Medecin({
    required this.id,
    this.userId = '',
    required this.nom,
    required this.specialisationId,
    this.specialisationNom,
    this.photoUrl,
    this.email,
    required this.telephone,
    required this.adresse,
    required this.note,
    required this.experience,
    required this.description,
  });

  factory Medecin.fromJson(Map<String, dynamic> json) {
    final firstName = (json['firstName'] as String?) ?? '';
    final lastName = (json['lastName'] as String?) ?? '';
    final nom = 'Dr. $firstName $lastName'.trim();
    final userMap = json['user'] as Map<String, dynamic>?;
    final userId = (json['userId'] as String?) ?? (userMap?['id'] as String?) ?? '';
    final specialisation = (json['specialization'] as String?) ?? '';
    return Medecin(
      id: json['id'] as String,
      userId: userId,
      nom: nom,
      specialisationId: specialisation,
      specialisationNom: specialisation.isNotEmpty ? specialisation : null,
      photoUrl: json['photoUrl'] as String?,
      email: userMap?['email'] as String?,
      telephone: (json['phone'] as String?) ?? '',
      adresse: (json['address'] as String?) ?? '',
      note: (json['rating'] as num?)?.toDouble() ?? 0.0,
      experience: (json['yearsExperience'] as num?)?.toInt() ?? 0,
      description: (json['description'] as String?) ?? '',
    );
  }

  Specialisation? get specialisation {
    final fromMock = Specialisation.specialisationsMock
        .where((s) => s.id == specialisationId)
        .firstOrNull;
    if (fromMock != null) return fromMock;
    if (specialisationNom != null && specialisationNom!.isNotEmpty) {
      return Specialisation(id: specialisationId, nom: specialisationNom!, nombreMedecins: 0);
    }
    return null;
  }

  static List<Medecin> medecinsMock = [
    Medecin(
      id: '1',
      nom: 'Dr. MBETSI',
      specialisationId: '1',
      photoUrl: 'assets/doc1.jpg',
      email: 'lin@gmail.com',
      telephone: '690555555',
      adresse: 'Yaounde Etoudi',
      note: 4.8,
      experience: 12,
      description: 'Médecin dentiste expérimenté avec plus de 10 ans de pratique.',
    ),
    Medecin(
      id: '2',
      nom: 'Dr. Martin TSAFACK',
      specialisationId: '1',
      photoUrl: 'assets/doc1.jpg',
      email: 'martin@gmail.com',
      telephone: '689553333',
      adresse: 'Bonapriso, Douala',
      note: 4.6,
      experience: 8,
      description: 'Dentiste passionnée par l\'esthétique dentaire.',
    ),
    Medecin(
      id: '3',
      nom: 'Dr. Adamou Didier',
      specialisationId: '2',
      photoUrl: 'assets/doc1.jpg',
      email: 'leroy@gmail.com',
      telephone: '690555555',
      adresse: 'Etam Bafia, Yaoundé',
      note: 4.9,
      experience: 15,
      description: 'Spécialiste en pneumologie avec expertise en maladies respiratoires.',
    ),
    Medecin(
      id: '4',
      nom: 'Dr. Imala',
      specialisationId: '3',
      photoUrl: 'assets/doc1.jpg',
      email: 'imala@gmail.com',
      telephone: '629555555',
      adresse: 'Mokolo, Douala',
      note: 4.7,
      experience: 10,
      description: 'Gastroentérologue spécialisé en endoscopie digestive.',
    ),
    Medecin(
      id: '5',
      nom: 'Dr. MVONGO',
      specialisationId: '4',
      photoUrl: 'assets/doc1.jpg',
      email: 'medjo@gmail.com',
      telephone: '655533333',
      adresse: 'eseka, Cameroun',
      note: 4.8,
      experience: 18,
      description: 'Cardiologue interventionnel avec plus de 15 ans d\'expérience.',
    ),
    Medecin(
      id: '6',
      nom: 'Dr. Petit papa',
      specialisationId: '4',
      photoUrl: 'assets/doc1.jpg',
      email: 'petit@gmail.com',
      telephone: '677532426',
      adresse: 'briquetterie, Douala',
      note: 4.5,
      experience: 9,
      description: 'Cardiologue spécialisé en électrophysiologie.',
    ),
    Medecin(
      id: '7',
      nom: 'Dr. Kamdem',
      specialisationId: '5',
      photoUrl: 'assets/doc1.jpg',
      email: 'kamdem@gmail.com',
      telephone: '699555555',
      adresse: 'Pharmacie Emia, Yaoundé',
      note: 4.6,
      experience: 11,
      description: 'Pharmacien titulaire avec expertise en pharmacie clinique.',
    ),
  ];

  static List<Medecin> getMedecinsBySpecialisation(String specialisationId) {
    return medecinsMock.where((m) => m.specialisationId == specialisationId).toList();
  }
}
