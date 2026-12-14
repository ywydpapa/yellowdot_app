const Map<String, String> kGroupTypeLabels = {
  'GENERAL': '일반 모임',
  'ALUMNI': '동문회 / 동창회',
  'REGION': '지역 / 향우회',
  'GOLF': '골프 / 스포츠',
  'HOBBY': '취미 / 동호회',
  'BUSINESS': '비즈니스 / 포럼',
};

class YdGroup {
  final int groupNo;
  final int? orgNo;
  final String groupType;
  final String groupName;
  final String groupDesc;
  final String isPublic;
  final String? orgName;
  final String? orgType;
  final String? parentOrgName;
  final int? gmId;
  final String groupRole;
  final String roleTitle;
  final bool isFavorite;
  final int memberCount;
  final int boardCount;

  const YdGroup({
    required this.groupNo,
    this.orgNo,
    required this.groupType,
    required this.groupName,
    this.groupDesc = '',
    this.isPublic = 'Y',
    this.orgName,
    this.orgType,
    this.parentOrgName,
    this.gmId,
    this.groupRole = 'MEMBER',
    this.roleTitle = '정회원',
    this.isFavorite = false,
    this.memberCount = 0,
    this.boardCount = 0,
  });

  String get groupTypeLabel => kGroupTypeLabels[groupType] ?? groupType;

  YdGroup copyWith({
    bool? isFavorite,
    int? memberCount,
    int? boardCount,
    String? groupRole,
    String? roleTitle,
  }) {
    return YdGroup(
      groupNo: groupNo,
      orgNo: orgNo,
      groupType: groupType,
      groupName: groupName,
      groupDesc: groupDesc,
      isPublic: isPublic,
      orgName: orgName,
      orgType: orgType,
      parentOrgName: parentOrgName,
      gmId: gmId,
      groupRole: groupRole ?? this.groupRole,
      roleTitle: roleTitle ?? this.roleTitle,
      isFavorite: isFavorite ?? this.isFavorite,
      memberCount: memberCount ?? this.memberCount,
      boardCount: boardCount ?? this.boardCount,
    );
  }

  factory YdGroup.fromJson(Map<String, dynamic> json) {
    final favRaw = json['isFavorite'];
    final fav = favRaw == true || favRaw?.toString().toUpperCase() == 'Y';
    return YdGroup(
      groupNo: _toInt(json['groupNo']),
      orgNo: json['orgNo'] != null ? _toInt(json['orgNo']) : null,
      groupType: (json['groupType'] ?? 'GENERAL').toString(),
      groupName: (json['groupName'] ?? '').toString(),
      groupDesc: (json['groupDesc'] ?? '').toString(),
      isPublic: (json['isPublic'] ?? 'Y').toString(),
      orgName: json['orgName']?.toString(),
      orgType: json['orgType']?.toString(),
      parentOrgName: json['parentOrgName']?.toString(),
      gmId: json['gmId'] != null ? _toInt(json['gmId']) : null,
      groupRole: (json['groupRole'] ?? 'MEMBER').toString(),
      roleTitle: (json['roleTitle'] ?? '정회원').toString(),
      isFavorite: fav,
      memberCount: _toInt(json['memberCount']),
      boardCount: _toInt(json['boardCount']),
    );
  }
}

int _toInt(dynamic value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
