class YdMember {
  final int memberNo;
  final String loginId;
  final String memberName;
  final String phone;
  final String email;
  final String memberMF;
  final String birthDate;
  final String birthType; // 'S' 양력, 'L' 음력
  final String address;
  final String companyName;
  final String jobTitle;
  final String? photoPath;
  final String? cardPath;
  final String role; // 'USER', 'ADMIN'

  // 모임 소속 정보 (모임 주소록 조회 시 포함)
  final int? gmId;
  final String groupRole; // 'ADMIN', 'STAFF', 'MEMBER'
  final String roleTitle;
  final String memo;
  final String? groupName;
  final int? groupNo;

  const YdMember({
    required this.memberNo,
    this.loginId = '',
    required this.memberName,
    this.phone = '',
    this.email = '',
    this.memberMF = 'M',
    this.birthDate = '',
    this.birthType = 'S',
    this.address = '',
    this.companyName = '',
    this.jobTitle = '',
    this.photoPath,
    this.cardPath,
    this.role = 'USER',
    this.gmId,
    this.groupRole = 'MEMBER',
    this.roleTitle = '정회원',
    this.memo = '',
    this.groupName,
    this.groupNo,
  });

  String get birthLabel {
    if (birthDate.isEmpty) return '-';
    return '$birthDate (${birthType == 'L' ? '음력' : '양력'})';
  }

  String get companyAndTitle {
    if (companyName.isEmpty && jobTitle.isEmpty) return '-';
    if (companyName.isNotEmpty && jobTitle.isNotEmpty) {
      return '$companyName ($jobTitle)';
    }
    return companyName.isNotEmpty ? companyName : jobTitle;
  }

  YdMember copyWith({
    String? memberName,
    String? phone,
    String? email,
    String? memberMF,
    String? birthDate,
    String? birthType,
    String? address,
    String? companyName,
    String? jobTitle,
    String? photoPath,
    bool clearPhoto = false,
    String? cardPath,
    bool clearCard = false,
    String? groupRole,
    String? roleTitle,
    String? memo,
  }) {
    return YdMember(
      memberNo: memberNo,
      loginId: loginId,
      memberName: memberName ?? this.memberName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      memberMF: memberMF ?? this.memberMF,
      birthDate: birthDate ?? this.birthDate,
      birthType: birthType ?? this.birthType,
      address: address ?? this.address,
      companyName: companyName ?? this.companyName,
      jobTitle: jobTitle ?? this.jobTitle,
      photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
      cardPath: clearCard ? null : (cardPath ?? this.cardPath),
      role: role,
      gmId: gmId,
      groupRole: groupRole ?? this.groupRole,
      roleTitle: roleTitle ?? this.roleTitle,
      memo: memo ?? this.memo,
      groupName: groupName,
      groupNo: groupNo,
    );
  }

  factory YdMember.fromJson(Map<String, dynamic> json) {
    return YdMember(
      memberNo: _toInt(json['memberNo']),
      loginId: (json['loginId'] ?? '').toString(),
      memberName: (json['memberName'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      memberMF: (json['memberMF'] ?? 'M').toString(),
      birthDate: (json['birthDate'] ?? '').toString(),
      birthType: (json['birthType'] ?? 'S').toString(),
      address: (json['address'] ?? '').toString(),
      companyName: (json['companyName'] ?? '').toString(),
      jobTitle: (json['jobTitle'] ?? '').toString(),
      photoPath: json['photoPath']?.toString(),
      cardPath: json['cardPath']?.toString(),
      role: (json['role'] ?? 'USER').toString(),
      gmId: json['gmId'] != null ? _toInt(json['gmId']) : null,
      groupRole: (json['groupRole'] ?? 'MEMBER').toString(),
      roleTitle: (json['roleTitle'] ?? '정회원').toString(),
      memo: (json['memo'] ?? '').toString(),
      groupName: json['groupName']?.toString(),
      groupNo: json['groupNo'] != null ? _toInt(json['groupNo']) : null,
    );
  }
}

int _toInt(dynamic value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
