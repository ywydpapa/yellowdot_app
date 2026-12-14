const Map<String, String> kOrgTypeLabels = {
  'REGION': '지역 / 주소',
  'SCHOOL': '학교 / 동문',
  'ORG': '직장 / 기타조직',
  'GENERAL': '일반 / 자유',
};

class YdOrganization {
  final int orgNo;
  final String orgType;
  final int? parentOrgNo;
  final String? parentName;
  final String orgName;
  final String orgDesc;
  final int sortOrder;
  final int groupCount;

  const YdOrganization({
    required this.orgNo,
    required this.orgType,
    this.parentOrgNo,
    this.parentName,
    required this.orgName,
    this.orgDesc = '',
    this.sortOrder = 1,
    this.groupCount = 0,
  });

  String get orgTypeLabel => kOrgTypeLabels[orgType] ?? orgType;

  factory YdOrganization.fromJson(Map<String, dynamic> json) {
    return YdOrganization(
      orgNo: _toInt(json['orgNo']),
      orgType: (json['orgType'] ?? 'REGION').toString(),
      parentOrgNo: json['parentOrgNo'] != null ? _toInt(json['parentOrgNo']) : null,
      parentName: json['parentName']?.toString(),
      orgName: (json['orgName'] ?? '').toString(),
      orgDesc: (json['orgDesc'] ?? '').toString(),
      sortOrder: _toInt(json['sortOrder'], defaultValue: 1),
      groupCount: _toInt(json['groupCount']),
    );
  }

  Map<String, dynamic> toJson() => {
        'orgNo': orgNo,
        'orgType': orgType,
        'parentOrgNo': parentOrgNo,
        'parentName': parentName,
        'orgName': orgName,
        'orgDesc': orgDesc,
        'sortOrder': sortOrder,
        'groupCount': groupCount,
      };
}

int _toInt(dynamic value, {int defaultValue = 0}) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? defaultValue;
}
