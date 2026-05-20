class GymLead {
  const GymLead({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.stage,
    this.email,
    this.source,
    this.notes,
    this.nextFollowUpDate,
    this.assignedToName,
  });

  final String id;
  final String fullName;
  final String phone;
  final String stage;
  final String? email;
  final String? source;
  final String? notes;
  final String? nextFollowUpDate;
  final String? assignedToName;

  factory GymLead.fromDoc(String id, Map<String, dynamic> data) {
    return GymLead(
      id: id,
      fullName: '${data['fullName'] ?? 'Lead'}',
      phone: '${data['phone'] ?? ''}',
      stage: '${data['stage'] ?? 'new'}',
      email: data['email'] as String?,
      source: data['source'] as String?,
      notes: data['notes'] as String?,
      nextFollowUpDate: data['nextFollowUpDate'] as String?,
      assignedToName: data['assignedToName'] as String?,
    );
  }
}
