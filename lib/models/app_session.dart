enum StaffRole { owner, frontDesk, trainer }

extension StaffRoleX on StaffRole {
  String get wireValue {
    switch (this) {
      case StaffRole.owner:
        return 'owner';
      case StaffRole.frontDesk:
        return 'front_desk';
      case StaffRole.trainer:
        return 'trainer';
    }
  }

  static StaffRole? fromWire(String? raw) {
    switch (raw) {
      case 'owner':
        return StaffRole.owner;
      case 'front_desk':
        return StaffRole.frontDesk;
      case 'trainer':
        return StaffRole.trainer;
      default:
        return null;
    }
  }
}

class AppSession {
  const AppSession({
    required this.gymUid,
    required this.role,
    this.staffId,
    this.isMember = false,
    this.memberId,
  });

  final String gymUid;
  final StaffRole role;
  final String? staffId;
  final bool isMember;
  final String? memberId;

  bool get isOwner => role == StaffRole.owner && !isMember;

  Map<String, dynamic> toJson() => {
        'gymUid': gymUid,
        'role': role.wireValue,
        'staffId': staffId,
        'isMember': isMember,
        'memberId': memberId,
      };

  factory AppSession.fromJson(Map<String, dynamic> json) {
    return AppSession(
      gymUid: '${json['gymUid']}',
      role: StaffRoleX.fromWire(json['role'] as String?) ?? StaffRole.owner,
      staffId: json['staffId'] as String?,
      isMember: json['isMember'] == true,
      memberId: json['memberId'] as String?,
    );
  }
}
