class YdMemberHistory {
  final int historyNo;
  final int memberNo;
  final String changeType; // 'WORK', 'HOME'
  final String prevCompanyName;
  final String newCompanyName;
  final String prevJobTitle;
  final String newJobTitle;
  final String prevAddress;
  final String newAddress;
  final String changeDate;

  const YdMemberHistory({
    required this.historyNo,
    required this.memberNo,
    required this.changeType,
    this.prevCompanyName = '',
    this.newCompanyName = '',
    this.prevJobTitle = '',
    this.newJobTitle = '',
    this.prevAddress = '',
    this.newAddress = '',
    this.changeDate = '',
  });

  bool get isWorkChange => changeType == 'WORK';

  factory YdMemberHistory.fromJson(Map<String, dynamic> json) {
    return YdMemberHistory(
      historyNo: _toInt(json['historyNo']),
      memberNo: _toInt(json['memberNo']),
      changeType: (json['changeType'] ?? 'WORK').toString(),
      prevCompanyName: (json['prevCompanyName'] ?? '').toString(),
      newCompanyName: (json['newCompanyName'] ?? '').toString(),
      prevJobTitle: (json['prevJobTitle'] ?? '').toString(),
      newJobTitle: (json['newJobTitle'] ?? '').toString(),
      prevAddress: (json['prevAddress'] ?? '').toString(),
      newAddress: (json['newAddress'] ?? '').toString(),
      changeDate: (json['changeDate'] ?? '').toString(),
    );
  }
}

int _toInt(dynamic value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
