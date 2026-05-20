class GymMember {
  const GymMember({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.status,
    required this.memberCode,
    this.email,
    this.gender,
    this.joiningDate,
    this.address,
    this.pendingDues = 0,
    this.lastPaymentAmount,
    this.currentPlanId,
    this.currentPlanName,
    this.membershipEndDate,
    this.notes,
    this.authUid,
    this.alternatePhone,
    this.age,
    this.hasLocalPhoto = false,
  });

  final String id;
  final String fullName;
  final String phone;
  final String status;
  final String memberCode;
  final String? email;
  final String? gender;
  final String? joiningDate;
  final String? address;
  final double pendingDues;
  final double? lastPaymentAmount;
  final String? currentPlanId;
  final String? currentPlanName;
  final String? membershipEndDate;
  final String? notes;
  final String? authUid;
  final String? alternatePhone;
  final int? age;
  final bool hasLocalPhoto;

  factory GymMember.fromDoc(String id, Map<String, dynamic> data) {
    return GymMember(
      id: id,
      fullName: '${data['fullName'] ?? 'Member'}',
      phone: '${data['phone'] ?? ''}',
      status: '${data['status'] ?? 'pending'}',
      memberCode: '${data['memberCode'] ?? ''}',
      email: data['email'] as String?,
      gender: data['gender'] as String?,
      joiningDate: data['joiningDate'] as String?,
      address: data['address'] as String?,
      notes: data['notes'] as String?,
      pendingDues: (data['pendingDues'] as num?)?.toDouble() ?? 0,
      lastPaymentAmount: (data['lastPaymentAmount'] as num?)?.toDouble(),
      currentPlanId: data['currentPlanId'] as String?,
      currentPlanName: data['currentPlanName'] as String?,
      membershipEndDate: data['membershipEndDate'] as String?,
      authUid: data['authUid'] as String?,
      alternatePhone: data['alternatePhone'] as String?,
      age: (data['age'] as num?)?.toInt(),
      hasLocalPhoto: data['hasLocalPhoto'] == true,
    );
  }

  bool get hasPortalLogin => authUid != null && authUid!.isNotEmpty;

  Map<String, dynamic> toMap() => {
        'fullName': fullName,
        'phone': phone,
        'status': status,
        'email': email,
        'gender': gender,
        'joiningDate': joiningDate,
        'address': address,
        'currentPlanId': currentPlanId,
        'currentPlanName': currentPlanName,
        'membershipEndDate': membershipEndDate,
        'notes': notes,
        'pendingDues': pendingDues,
        if (lastPaymentAmount != null) 'lastPaymentAmount': lastPaymentAmount,
      };
}
