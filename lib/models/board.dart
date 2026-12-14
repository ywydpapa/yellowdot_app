class YdBoard {
  final int boardNo;
  final int groupNo;
  final String groupName;
  final String boardType; // 'NOTICE', 'EVENT'
  final String title;
  final String content;
  final String eventDate;
  final String eventLocation;
  final int? authorNo;
  final String authorName;
  final String regDate;

  const YdBoard({
    required this.boardNo,
    required this.groupNo,
    this.groupName = '',
    this.boardType = 'NOTICE',
    required this.title,
    this.content = '',
    this.eventDate = '',
    this.eventLocation = '',
    this.authorNo,
    this.authorName = '',
    this.regDate = '',
  });

  bool get isEvent => boardType == 'EVENT';

  factory YdBoard.fromJson(Map<String, dynamic> json) {
    return YdBoard(
      boardNo: _toInt(json['boardNo']),
      groupNo: _toInt(json['groupNo']),
      groupName: (json['groupName'] ?? '').toString(),
      boardType: (json['boardType'] ?? 'NOTICE').toString(),
      title: (json['title'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      eventDate: (json['eventDate'] ?? '').toString(),
      eventLocation: (json['eventLocation'] ?? '').toString(),
      authorNo: json['authorNo'] != null ? _toInt(json['authorNo']) : null,
      authorName: (json['authorName'] ?? '').toString(),
      regDate: (json['regDate'] ?? '').toString(),
    );
  }
}

int _toInt(dynamic value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
