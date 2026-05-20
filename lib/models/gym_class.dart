class GymClass {
  const GymClass({
    required this.id,
    required this.name,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.capacity,
    this.description,
    this.trainerName,
    this.startDate,
    this.endDate,
    this.booked = 0,
  });

  final String id;
  final String name;
  final int dayOfWeek;
  final String startTime;
  final String endTime;
  final int capacity;
  final String? description;
  final String? trainerName;
  final String? startDate;
  final String? endDate;
  final int booked;

  factory GymClass.fromDoc(String id, Map<String, dynamic> data) {
    return GymClass(
      id: id,
      name: '${data['name'] ?? 'Class'}',
      dayOfWeek: (data['dayOfWeek'] as num?)?.toInt() ?? 1,
      startTime: '${data['startTime'] ?? '09:00'}',
      endTime: '${data['endTime'] ?? '10:00'}',
      capacity: (data['capacity'] as num?)?.toInt() ?? 20,
      description: data['description'] as String?,
      trainerName: data['trainerName'] as String?,
      startDate: data['startDate'] as String?,
      endDate: data['endDate'] as String?,
      booked: (data['booked'] as num?)?.toInt() ?? 0,
    );
  }
}
