class GymPlan {
  const GymPlan({
    required this.id,
    required this.name,
    required this.durationDays,
    required this.price,
    this.description,
    this.entryLimit,
    this.active = true,
  });

  final String id;
  final String name;
  final int durationDays;
  final double price;
  final String? description;
  final int? entryLimit;
  final bool active;

  factory GymPlan.fromDoc(String id, Map<String, dynamic> data) {
    return GymPlan(
      id: id,
      name: '${data['name'] ?? 'Plan'}',
      durationDays: (data['durationDays'] as num?)?.toInt() ?? 30,
      price: (data['price'] as num?)?.toDouble() ?? 0,
      description: data['description'] as String?,
      entryLimit: (data['entryLimit'] as num?)?.toInt(),
      active: data['active'] != false,
    );
  }

  Map<String, dynamic> toCreateMap() => {
        'name': name,
        'durationDays': durationDays,
        'price': price,
        'description': description,
        'entryLimit': entryLimit,
        'active': active,
      };
}
