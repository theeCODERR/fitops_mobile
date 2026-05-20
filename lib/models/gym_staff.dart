class GymStaff {
  const GymStaff({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.active,
    this.phone,
    this.allowedPages = const [],
    this.hasLocalPhoto = false,
  });

  final String id;
  final String fullName;
  final String email;
  final String role;
  final bool active;
  final String? phone;
  final List<String> allowedPages;
  final bool hasLocalPhoto;

  factory GymStaff.fromDoc(String id, Map<String, dynamic> data) {
    final pages = data['allowedPages'];
    return GymStaff(
      id: id,
      fullName: '${data['fullName'] ?? 'Staff'}',
      email: '${data['email'] ?? ''}',
      role: '${data['role'] ?? 'front_desk'}',
      active: data['active'] == true,
      phone: data['phone'] as String?,
      allowedPages: pages is List ? pages.map((e) => '$e').toList() : const [],
      hasLocalPhoto: data['hasLocalPhoto'] == true,
    );
  }
}
