// lib/modeles/mesure_vitale.dart
//
// Aligné sur le modèle Prisma `VitalSign` du backend :
//   heartRate, temperature, spO2, steps, source, deviceId, timestamp
// (champs anglais côté API, contrairement au reste du code Dart en français,
//  pour matcher exactement le contrat du backend).

class MesureVitale {
  final double? heartRate; // bpm
  final double? temperature; // °C
  final double? spO2; // %
  final int? steps;
  final String source; // 'manual' | 'watch' | 'watch_simulated' | 'camera_ppg'
  final String? deviceId;
  final DateTime timestamp;

  MesureVitale({
    this.heartRate,
    this.temperature,
    this.spO2,
    this.steps,
    this.source = 'manual',
    this.deviceId,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        if (heartRate != null) 'heartRate': heartRate,
        if (temperature != null) 'temperature': temperature,
        if (spO2 != null) 'spO2': spO2,
        if (steps != null) 'steps': steps,
        'source': source,
        if (deviceId != null) 'deviceId': deviceId,
        'timestamp': timestamp.toUtc().toIso8601String(),
      };

  factory MesureVitale.fromJson(Map<String, dynamic> json) => MesureVitale(
        heartRate: (json['heartRate'] as num?)?.toDouble(),
        temperature: (json['temperature'] as num?)?.toDouble(),
        spO2: (json['spO2'] as num?)?.toDouble(),
        steps: (json['steps'] as num?)?.toInt(),
        source: (json['source'] as String?) ?? 'manual',
        deviceId: json['deviceId'] as String?,
        timestamp: json['timestamp'] != null
            ? DateTime.parse(json['timestamp'] as String)
            : DateTime.now(),
      );
}