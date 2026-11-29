class HealthEntry {
  final String id;
  final String type; // 'water' or 'exercise'
  final int amount;
  final int xpAwarded;
  final DateTime timestamp;

  HealthEntry({
    required this.id,
    required this.type,
    required this.amount,
    required this.xpAwarded,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'amount': amount,
        'xpAwarded': xpAwarded,
        'timestamp': timestamp.toIso8601String(),
      };

  factory HealthEntry.fromJson(Map<String, dynamic> json) => HealthEntry(
        id: json['id'] as String,
        type: json['type'] as String,
        amount: (json['amount'] as num).toInt(),
        xpAwarded: (json['xpAwarded'] as num).toInt(),
        timestamp: DateTime.parse(json['timestamp'] as String),
      );
}
