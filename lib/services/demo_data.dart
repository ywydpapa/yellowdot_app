import 'dart:convert';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/board.dart';
import '../models/group.dart';
import '../models/member.dart';
import '../models/member_history.dart';
import '../models/organization.dart';

/// G:\Github\yellowdot\init_db.py 의 초기 시드 데이터와 동일한 로컬 데모 저장소.
/// 백엔드 JSON API(/api/*) 구축 전에도 앱 골격의 모든 화면과 흐름을 즉시 테스트할 수 있습니다.
class DemoDataStore {
  static final DemoDataStore instance = DemoDataStore._();
  DemoDataStore._() {
    _reset();
  }

  late List<YdOrganization> orgs;
  late List<YdGroup> groups;
  late List<YdMember> members;
  late List<_DemoMembership> _memberships;
  late List<YdBoard> boards;
  late List<YdMemberHistory> histories;
  final Map<int, Uint8List> memberPhotoBytes = {};
  bool _photosLoaded = false;

  Future<void> loadPersistedPhotos() async {
    if (_photosLoaded) return;
    _photosLoaded = true;
    final prefs = await SharedPreferences.getInstance();
    for (int i = 0; i < members.length; i++) {
      final m = members[i];
      final b64 = prefs.getString('demo_member_photo_${m.memberNo}');
      if (b64 != null && b64.isNotEmpty) {
        try {
          memberPhotoBytes[m.memberNo] = base64Decode(b64);
          members[i] = m.copyWith(photoPath: 'local://member_${m.memberNo}');
        } catch (_) {}
      }
    }
  }

  Future<void> setMemberPhoto(int memberNo, Uint8List? bytes, {String? path}) async {
    final prefs = await SharedPreferences.getInstance();
    final idx = members.indexWhere((m) => m.memberNo == memberNo);
    if (bytes != null && bytes.isNotEmpty) {
      memberPhotoBytes[memberNo] = bytes;
      await prefs.setString('demo_member_photo_$memberNo', base64Encode(bytes));
      if (idx != -1) {
        members[idx] = members[idx].copyWith(
          photoPath: (path != null && path.isNotEmpty) ? path : 'local://member_$memberNo',
        );
      }
    } else {
      memberPhotoBytes.remove(memberNo);
      await prefs.remove('demo_member_photo_$memberNo');
      if (idx != -1) {
        members[idx] = members[idx].copyWith(clearPhoto: true);
      }
    }
  }

  Uint8List? getMemberPhotoBytes(int memberNo) => memberPhotoBytes[memberNo];

  void resetForTest() {
    memberPhotoBytes.clear();
    _photosLoaded = false;
    _reset();
  }

  void _reset() {
    orgs = const [
      YdOrganization(orgNo: 1, orgType: 'REGION', orgName: '부산광역시', orgDesc: '부산 지역 모임 그룹', sortOrder: 1, groupCount: 1),
      YdOrganization(orgNo: 2, orgType: 'REGION', parentOrgNo: 1, parentName: '부산광역시', orgName: '해운대구', orgDesc: '부산 해운대구 지역', sortOrder: 2, groupCount: 1),
      YdOrganization(orgNo: 3, orgType: 'REGION', orgName: '서울특별시', orgDesc: '서울 지역 모임 그룹', sortOrder: 3, groupCount: 0),
      YdOrganization(orgNo: 4, orgType: 'SCHOOL', orgName: '한국고등학교', orgDesc: '한국고 동문회 연대', sortOrder: 4, groupCount: 1),
      YdOrganization(orgNo: 5, orgType: 'SCHOOL', orgName: '부산대학교', orgDesc: '부산대 동문회 연대', sortOrder: 5, groupCount: 0),
      YdOrganization(orgNo: 6, orgType: 'ORG', orgName: 'IT 전문가 네트워크', orgDesc: 'IT·소프트웨어 산업 종사자 조직', sortOrder: 6, groupCount: 1),
    ];

    groups = [
      const YdGroup(
        groupNo: 1,
        orgNo: 4,
        groupType: 'ALUMNI',
        groupName: '한국고 25회 동창회',
        groupDesc: '한국고등학교 제25회 졸업생 정기 동창 모임입니다.',
        orgName: '한국고등학교',
        orgType: 'SCHOOL',
        memberCount: 4,
        boardCount: 1,
      ),
      const YdGroup(
        groupNo: 2,
        orgNo: 2,
        groupType: 'GOLF',
        groupName: '해운대 주말 골프회',
        groupDesc: '매월 둘째 주 토요일 정기 라운딩을 진행하는 친목 골프 모임입니다.',
        orgName: '해운대구',
        parentOrgName: '부산광역시',
        orgType: 'REGION',
        memberCount: 4,
        boardCount: 1,
      ),
      const YdGroup(
        groupNo: 3,
        orgNo: 6,
        groupType: 'BUSINESS',
        groupName: 'IT 리더스 포럼',
        groupDesc: '개발·기획·대표 등 IT 업계 선후배 네트워킹 모임입니다.',
        orgName: 'IT 전문가 네트워크',
        orgType: 'ORG',
        memberCount: 3,
        boardCount: 1,
      ),
      const YdGroup(
        groupNo: 4,
        orgNo: 1,
        groupType: 'HOBBY',
        groupName: '부산 갈맷길 산악회',
        groupDesc: '부산의 아름다운 산과 해안길을 함께 걷는 건강 모임입니다.',
        orgName: '부산광역시',
        orgType: 'REGION',
        memberCount: 3,
        boardCount: 1,
      ),
    ];

    members = [
      const YdMember(
        memberNo: 1,
        loginId: 'admin',
        memberName: '김노란',
        phone: '010-1234-5678',
        email: 'yellow@yellowdot.kr',
        memberMF: 'M',
        birthDate: '1980-05-15',
        birthType: 'S',
        address: '부산시 해운대구',
        companyName: '(주)엘로닷',
        jobTitle: '대표이사',
        role: 'ADMIN',
      ),
      const YdMember(
        memberNo: 2,
        loginId: 'kim',
        memberName: '박하늘',
        phone: '010-2345-6789',
        email: 'sky@yellowdot.kr',
        memberMF: 'F',
        birthDate: '1982-08-20',
        birthType: 'L',
        address: '부산시 수영구',
        companyName: '하늘디자인',
        jobTitle: '실장',
        role: 'USER',
      ),
      const YdMember(
        memberNo: 3,
        loginId: 'lee',
        memberName: '이푸름',
        phone: '010-3456-7890',
        email: 'blue@yellowdot.kr',
        memberMF: 'M',
        birthDate: '1979-11-03',
        birthType: 'S',
        address: '서울시 강남구',
        companyName: '넥스트테크',
        jobTitle: '이사',
        role: 'USER',
      ),
      const YdMember(
        memberNo: 4,
        loginId: 'park',
        memberName: '정다정',
        phone: '010-4567-8901',
        email: 'dajung@yellowdot.kr',
        memberMF: 'F',
        birthDate: '1985-03-22',
        birthType: 'S',
        address: '부산시 해운대구',
        companyName: '해운대치과',
        jobTitle: '원장',
        role: 'USER',
      ),
      const YdMember(
        memberNo: 5,
        loginId: 'choi',
        memberName: '최성실',
        phone: '010-5678-9012',
        email: 'choi@yellowdot.kr',
        memberMF: 'M',
        birthDate: '1980-09-10',
        birthType: 'L',
        address: '부산시 동래구',
        companyName: '성실세무법인',
        jobTitle: '세무사',
        role: 'USER',
      ),
    ];

    _memberships = [
      _DemoMembership(gmId: 1, groupNo: 1, memberNo: 1, groupRole: 'ADMIN', roleTitle: '회장', isFavorite: true),
      _DemoMembership(gmId: 2, groupNo: 2, memberNo: 1, groupRole: 'STAFF', roleTitle: '총무', isFavorite: true),
      _DemoMembership(gmId: 3, groupNo: 3, memberNo: 1, groupRole: 'MEMBER', roleTitle: '정회원', isFavorite: false),
      _DemoMembership(gmId: 4, groupNo: 4, memberNo: 1, groupRole: 'MEMBER', roleTitle: '산행대장', isFavorite: true),
      _DemoMembership(gmId: 5, groupNo: 1, memberNo: 2, groupRole: 'STAFF', roleTitle: '총무', isFavorite: true),
      _DemoMembership(gmId: 6, groupNo: 2, memberNo: 2, groupRole: 'MEMBER', roleTitle: '정회원', isFavorite: true),
      _DemoMembership(gmId: 7, groupNo: 4, memberNo: 2, groupRole: 'MEMBER', roleTitle: '정회원', isFavorite: false),
      _DemoMembership(gmId: 8, groupNo: 1, memberNo: 3, groupRole: 'MEMBER', roleTitle: '정회원', isFavorite: false),
      _DemoMembership(gmId: 9, groupNo: 3, memberNo: 3, groupRole: 'ADMIN', roleTitle: '포럼의장', isFavorite: true),
      _DemoMembership(gmId: 10, groupNo: 2, memberNo: 4, groupRole: 'MEMBER', roleTitle: '정회원', isFavorite: true),
      _DemoMembership(gmId: 11, groupNo: 4, memberNo: 4, groupRole: 'STAFF', roleTitle: '재무', isFavorite: true),
      _DemoMembership(gmId: 12, groupNo: 1, memberNo: 5, groupRole: 'MEMBER', roleTitle: '감사', isFavorite: false),
      _DemoMembership(gmId: 13, groupNo: 2, memberNo: 5, groupRole: 'MEMBER', roleTitle: '정회원', isFavorite: false),
      _DemoMembership(gmId: 14, groupNo: 3, memberNo: 5, groupRole: 'MEMBER', roleTitle: '정회원', isFavorite: false),
    ];

    boards = [
      const YdBoard(
        boardNo: 1,
        groupNo: 1,
        groupName: '한국고 25회 동창회',
        boardType: 'NOTICE',
        title: '2026년 한국고 25회 정기총회 안내',
        content: '동문 여러분의 많은 참석 부탁드립니다.',
        eventDate: '2026-12-20 18:30',
        eventLocation: '부산 서면 롯데호텔',
        authorNo: 1,
        authorName: '김노란',
      ),
      const YdBoard(
        boardNo: 2,
        groupNo: 2,
        groupName: '해운대 주말 골프회',
        boardType: 'EVENT',
        title: '12월 해운대 주말 골프회 정기 라운딩',
        content: '오전 7시 30분 첫 조 티오프입니다.',
        eventDate: '2026-12-19 07:30',
        eventLocation: '양산CC (누리/가온)',
        authorNo: 1,
        authorName: '김노란',
      ),
      const YdBoard(
        boardNo: 3,
        groupNo: 3,
        groupName: 'IT 리더스 포럼',
        boardType: 'NOTICE',
        title: '연말 IT 리더스 포럼 세미나 공지',
        content: 'AI 시대의 커뮤니티 플랫폼 구축 사례 공유',
        eventDate: '2026-12-22 19:00',
        eventLocation: '센텀시티 벤처타운',
        authorNo: 3,
        authorName: '이푸름',
      ),
      const YdBoard(
        boardNo: 4,
        groupNo: 4,
        groupName: '부산 갈맷길 산악회',
        boardType: 'EVENT',
        title: '이기대~광안리 해안 트레킹 공지',
        content: '편한 운동화와 물 지참 부탁드립니다.',
        eventDate: '2026-12-26 09:00',
        eventLocation: '이기대 입구 주차장',
        authorNo: 4,
        authorName: '정다정',
      ),
    ];

    histories = [
      const YdMemberHistory(
        historyNo: 1,
        memberNo: 1,
        changeType: 'WORK',
        prevCompanyName: '옐로소프트',
        newCompanyName: '(주)엘로닷',
        prevJobTitle: '이사',
        newJobTitle: '대표이사',
        changeDate: '2026-01-15',
      ),
    ];
  }

  YdMember? authenticate(String loginId, String password) {
    final cleanId = loginId.trim();
    if (password != '1234' && password.isEmpty) return null;
    for (final m in members) {
      if (m.loginId == cleanId && (password == '1234' || password.isNotEmpty)) {
        return m;
      }
    }
    return null;
  }

  List<YdGroup> getMyGroups(int memberNo) {
    final myShips = _memberships.where((ms) => ms.memberNo == memberNo).toList();
    final result = <YdGroup>[];
    for (final ms in myShips) {
      final g = groups.where((item) => item.groupNo == ms.groupNo).firstOrNull;
      if (g != null) {
        final mCount = _memberships.where((x) => x.groupNo == g.groupNo).length;
        final bCount = boards.where((b) => b.groupNo == g.groupNo).length;
        result.add(g.copyWith(
          isFavorite: ms.isFavorite,
          groupRole: ms.groupRole,
          roleTitle: ms.roleTitle,
          memberCount: mCount,
          boardCount: bCount,
        ));
      }
    }
    result.sort((a, b) {
      if (a.isFavorite != b.isFavorite) return a.isFavorite ? -1 : 1;
      return a.groupNo.compareTo(b.groupNo);
    });
    return result;
  }

  bool toggleFavorite(int memberNo, int groupNo) {
    for (final ms in _memberships) {
      if (ms.memberNo == memberNo && ms.groupNo == groupNo) {
        ms.isFavorite = !ms.isFavorite;
        return ms.isFavorite;
      }
    }
    return false;
  }

  List<YdMember> getGroupMembers(int groupNo, {String query = ''}) {
    final ships = _memberships.where((ms) => ms.groupNo == groupNo).toList();
    final kw = query.trim().toLowerCase();
    final list = <YdMember>[];
    for (final ms in ships) {
      final m = members.where((item) => item.memberNo == ms.memberNo).firstOrNull;
      if (m == null) continue;
      final joined = m.copyWith(
        groupRole: ms.groupRole,
        roleTitle: ms.roleTitle,
      );
      if (kw.isEmpty ||
          joined.memberName.toLowerCase().contains(kw) ||
          joined.phone.toLowerCase().contains(kw) ||
          joined.companyName.toLowerCase().contains(kw) ||
          joined.roleTitle.toLowerCase().contains(kw)) {
        list.add(joined);
      }
    }
    int roleRank(String r) => r == 'ADMIN' ? 0 : (r == 'STAFF' ? 1 : 2);
    list.sort((a, b) {
      final cmp = roleRank(a.groupRole).compareTo(roleRank(b.groupRole));
      return cmp != 0 ? cmp : a.memberName.compareTo(b.memberName);
    });
    return list;
  }

  List<YdMember> searchAllMembers(String query) {
    final kw = query.trim().toLowerCase();
    if (kw.isEmpty) return [];
    return members.where((m) {
      return m.memberName.toLowerCase().contains(kw) ||
          m.phone.toLowerCase().contains(kw) ||
          m.companyName.toLowerCase().contains(kw) ||
          m.address.toLowerCase().contains(kw);
    }).toList();
  }

  void joinGroup(int memberNo, int groupNo) {
    final exists = _memberships.any((ms) => ms.memberNo == memberNo && ms.groupNo == groupNo);
    if (!exists) {
      final nextGm = _memberships.fold<int>(0, (p, m) => m.gmId > p ? m.gmId : p) + 1;
      _memberships.add(_DemoMembership(
        gmId: nextGm,
        groupNo: groupNo,
        memberNo: memberNo,
        groupRole: 'MEMBER',
        roleTitle: '정회원',
        isFavorite: false,
      ));
    }
  }

  void leaveGroup(int memberNo, int groupNo) {
    _memberships.removeWhere((ms) => ms.memberNo == memberNo && ms.groupNo == groupNo);
  }

  int createGroup({
    required int creatorMemberNo,
    required String groupName,
    required String groupType,
    int? orgNo,
    String groupDesc = '',
    String roleTitle = '모임장',
  }) {
    final nextG = groups.fold<int>(0, (p, g) => g.groupNo > p ? g.groupNo : p) + 1;
    final org = orgNo != null ? orgs.where((o) => o.orgNo == orgNo).firstOrNull : null;
    groups.add(YdGroup(
      groupNo: nextG,
      orgNo: orgNo,
      groupType: groupType,
      groupName: groupName.trim(),
      groupDesc: groupDesc.trim(),
      orgName: org?.orgName,
      orgType: org?.orgType,
      parentOrgName: org?.parentName,
      memberCount: 1,
      boardCount: 0,
    ));
    final nextGm = _memberships.fold<int>(0, (p, m) => m.gmId > p ? m.gmId : p) + 1;
    _memberships.add(_DemoMembership(
      gmId: nextGm,
      groupNo: nextG,
      memberNo: creatorMemberNo,
      groupRole: 'ADMIN',
      roleTitle: roleTitle.trim().isEmpty ? '모임장' : roleTitle.trim(),
      isFavorite: true,
    ));
    return nextG;
  }
}

class _DemoMembership {
  final int gmId;
  final int groupNo;
  final int memberNo;
  final String groupRole;
  final String roleTitle;
  bool isFavorite;

  _DemoMembership({
    required this.gmId,
    required this.groupNo,
    required this.memberNo,
    required this.groupRole,
    required this.roleTitle,
    required this.isFavorite,
  });
}
