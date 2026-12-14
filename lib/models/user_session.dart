class UserSession {
  final int memberNo;
  final String loginId;
  final String memberName;
  final String role;
  final int? activeGroupNo;
  final String accessToken;
  final bool isDemoMode;

  const UserSession({
    required this.memberNo,
    required this.loginId,
    required this.memberName,
    this.role = 'USER',
    this.activeGroupNo,
    this.accessToken = '',
    this.isDemoMode = false,
  });

  UserSession copyWith({
    String? memberName,
    int? activeGroupNo,
    bool? isDemoMode,
  }) {
    return UserSession(
      memberNo: memberNo,
      loginId: loginId,
      memberName: memberName ?? this.memberName,
      role: role,
      activeGroupNo: activeGroupNo ?? this.activeGroupNo,
      accessToken: accessToken,
      isDemoMode: isDemoMode ?? this.isDemoMode,
    );
  }
}
