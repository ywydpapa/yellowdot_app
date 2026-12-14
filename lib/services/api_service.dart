import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../models/board.dart';
import '../models/group.dart';
import '../models/member.dart';
import '../models/member_history.dart';
import '../models/organization.dart';
import '../models/user_session.dart';
import 'demo_data.dart';

class DashboardData {
  final YdMember? me;
  final List<YdGroup> myGroups;
  final List<YdBoard> recentBoards;
  final List<YdGroup> exploreGroups;
  final bool isDemoMode;

  const DashboardData({
    this.me,
    required this.myGroups,
    required this.recentBoards,
    required this.exploreGroups,
    required this.isDemoMode,
  });
}

class GroupDetailData {
  final YdGroup group;
  final List<YdMember> members;
  final List<YdBoard> boards;
  final YdMember? myMembership;

  const GroupDetailData({
    required this.group,
    required this.members,
    required this.boards,
    this.myMembership,
  });
}

class ProfileData {
  final YdMember member;
  final List<YdMemberHistory> histories;

  const ProfileData({
    required this.member,
    required this.histories,
  });
}

/// Yellow Dot 백엔드(FastAPI) 통신 서비스.
/// - Bearer JWT 토큰 및 세션 쿠키 전송 지원
/// - 백엔드 JSON API(/api/*) 미구축 시 ApiConf.useDemoFallback 설정에 따라
///   yellowdot/init_db.py 기반 DemoDataStore로 자동 폴백합니다.
class ApiService {
  static final ApiService instance = ApiService._();
  ApiService._();

  static const _kAccessToken = 'access_token';
  static const _kSessionCookie = 'session_cookie';
  static const _kAutoLoginEnabled = 'autoLoginEnabled';
  static const _kAutoLoginId = 'autoLoginId';
  static const _kAutoLoginPw = 'autoLoginPw';
  static const _kMemberNo = 'user_No';
  static const _kMemberName = 'user_Name';
  static const _kUserRole = 'user_Role';
  static const _kActiveGroupNo = 'active_group_no';
  static const _kIsDemoMode = 'is_demo_mode';

  UserSession? currentSession;

  Future<Map<String, String>> _buildHeaders({bool jsonBody = true}) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kAccessToken) ?? '';
    final cookie = prefs.getString(_kSessionCookie) ?? '';
    return {
      if (jsonBody) 'Content-Type': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      if (cookie.isNotEmpty) 'Cookie': cookie,
    };
  }

  Future<void> _saveSessionCookie(http.Response response) async {
    final setCookie = response.headers['set-cookie'];
    if (setCookie != null && setCookie.isNotEmpty) {
      final cookiePair = setCookie.split(';').first.trim();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kSessionCookie, cookiePair);
    }
  }

  /// 앱 시작 시 자동 로그인 복원 (r15_addressbook LaunchGate 패턴)
  Future<UserSession?> tryRestoreAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_kAutoLoginEnabled) ?? false;
    final savedId = (prefs.getString(_kAutoLoginId) ?? '').trim();
    final savedPw = prefs.getString(_kAutoLoginPw) ?? '';

    if (!enabled || savedId.isEmpty || savedPw.isEmpty) {
      return null;
    }

    try {
      return await login(
        loginId: savedId,
        password: savedPw,
        saveAutoLogin: true,
      );
    } catch (_) {
      return null;
    }
  }

  Future<UserSession> login({
    required String loginId,
    required String password,
    bool saveAutoLogin = true,
  }) async {
    final cleanId = loginId.trim();
    if (cleanId.isEmpty || password.isEmpty) {
      throw Exception('아이디와 비밀번호를 모두 입력해주세요.');
    }

    final prefs = await SharedPreferences.getInstance();

    // 1. 백엔드 JSON API (/api/login) 우선 시도
    try {
      final res = await http
          .post(
            Uri.parse('${ApiConf.baseUrl}/api/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'loginId': cleanId, 'password': password}),
          )
          .timeout(const Duration(seconds: 4));

      await _saveSessionCookie(res);

      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data is Map<String, dynamic> && data['memberNo'] != null) {
          final session = UserSession(
            memberNo: _toInt(data['memberNo']),
            loginId: cleanId,
            memberName: (data['memberName'] ?? cleanId).toString(),
            role: (data['role'] ?? 'USER').toString(),
            activeGroupNo: data['active_group_no'] != null
                ? _toInt(data['active_group_no'])
                : null,
            accessToken: (data['access_token'] ?? '').toString(),
            isDemoMode: false,
            photoPath: data['photoPath']?.toString(),
          );
          await _persistSession(prefs, session, password, saveAutoLogin);
          currentSession = session;
          return session;
        }
      } else if (res.statusCode == 401) {
        final err = _extractError(res.bodyBytes, '아이디 또는 비밀번호가 올바르지 않습니다.');
        throw Exception(err);
      }
    } on FormatException {
      // HTML 응답 등 JSON이 아닐 경우 폴백으로 진행
    } catch (e) {
      if (e.toString().contains('올바르지 않습니다')) rethrow;
    }

    // 2. 데모 폴백 허용 시 yellowdot 시드 데이터로 로그인
    if (ApiConf.useDemoFallback) {
      await DemoDataStore.instance.loadPersistedPhotos();
      final demoUser = DemoDataStore.instance.authenticate(cleanId, password);
      if (demoUser == null) {
        throw Exception('아이디 또는 비밀번호가 올바르지 않습니다.');
      }
      final myGroups = DemoDataStore.instance.getMyGroups(demoUser.memberNo);
      final session = UserSession(
        memberNo: demoUser.memberNo,
        loginId: demoUser.loginId,
        memberName: demoUser.memberName,
        role: demoUser.role,
        activeGroupNo: myGroups.isNotEmpty ? myGroups.first.groupNo : null,
        accessToken: 'demo-token-${demoUser.memberNo}',
        isDemoMode: true,
        photoPath: demoUser.photoPath,
      );
      await _persistSession(prefs, session, password, saveAutoLogin);
      currentSession = session;
      return session;
    }

    throw Exception('서버에 연결할 수 없습니다. (${ApiConf.baseUrl})');
  }

  Future<void> _persistSession(
    SharedPreferences prefs,
    UserSession session,
    String password,
    bool saveAutoLogin,
  ) async {
    await prefs.setString(_kAccessToken, session.accessToken);
    await prefs.setInt(_kMemberNo, session.memberNo);
    await prefs.setString(_kMemberName, session.memberName);
    await prefs.setString(_kUserRole, session.role);
    await prefs.setBool(_kIsDemoMode, session.isDemoMode);
    if (session.activeGroupNo != null) {
      await prefs.setInt(_kActiveGroupNo, session.activeGroupNo!);
    }
    await prefs.setBool(_kAutoLoginEnabled, saveAutoLogin);
    if (saveAutoLogin) {
      await prefs.setString(_kAutoLoginId, session.loginId);
      await prefs.setString(_kAutoLoginPw, password);
    } else {
      await prefs.remove(_kAutoLoginId);
      await prefs.remove(_kAutoLoginPw);
    }
  }

  Future<void> register({
    required String loginId,
    required String password,
    required String memberName,
    String phone = '',
    String email = '',
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('${ApiConf.baseUrl}/api/register'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'loginId': loginId.trim(),
              'password': password,
              'memberName': memberName.trim(),
              'phone': phone.trim(),
              'email': email.trim(),
            }),
          )
          .timeout(const Duration(seconds: 4));

      if (res.statusCode == 200 || res.statusCode == 201) {
        return;
      }
      if (res.statusCode == 400 || res.statusCode == 409) {
        throw Exception(_extractError(res.bodyBytes, '이미 사용 중인 아이디입니다.'));
      }
    } catch (e) {
      if (!ApiConf.useDemoFallback) rethrow;
    }

    await DemoDataStore.instance.loadPersistedPhotos();
    final store = DemoDataStore.instance;
    if (store.members.any((m) => m.loginId == loginId.trim())) {
      throw Exception('이미 사용 중인 아이디입니다.');
    }
    final nextNo = store.members.fold<int>(0, (p, m) => m.memberNo > p ? m.memberNo : p) + 1;
    store.members.add(YdMember(
      memberNo: nextNo,
      loginId: loginId.trim(),
      memberName: memberName.trim(),
      phone: phone.trim(),
      email: email.trim(),
    ));
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kAccessToken);
    await prefs.remove(_kSessionCookie);
    await prefs.remove(_kMemberNo);
    await prefs.remove(_kMemberName);
    await prefs.remove(_kUserRole);
    await prefs.remove(_kActiveGroupNo);
    await prefs.setBool(_kAutoLoginEnabled, false);
    currentSession = null;
  }

  Future<void> setActiveGroup(int groupNo) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kActiveGroupNo, groupNo);
    currentSession = currentSession?.copyWith(activeGroupNo: groupNo);
  }

  Future<DashboardData> fetchDashboard() async {
    final session = currentSession;
    if (session == null) throw Exception('로그인이 필요합니다.');

    if (!session.isDemoMode) {
      try {
        final res = await http
            .get(
              Uri.parse('${ApiConf.baseUrl}/api/dashboard'),
              headers: await _buildHeaders(),
            )
            .timeout(const Duration(seconds: 5));
        if (res.statusCode == 200) {
          final data = jsonDecode(utf8.decode(res.bodyBytes));
          YdMember? me;
          if (data['me'] is Map<String, dynamic>) {
            me = YdMember.fromJson(data['me'] as Map<String, dynamic>);
          } else if (data['user'] is Map<String, dynamic>) {
            me = YdMember.fromJson(data['user'] as Map<String, dynamic>);
          } else if (data['photoPath'] != null) {
            me = YdMember(
              memberNo: session.memberNo,
              loginId: session.loginId,
              memberName: session.memberName,
              role: session.role,
              photoPath: data['photoPath']?.toString(),
            );
          }

          if (me == null) {
            try {
              final profile = await fetchMyProfile();
              me = profile.member;
            } catch (_) {
              // 프로필 조회 실패 시 대시보드 표시는 유지
            }
          }

          if (me != null) {
            currentSession = session.copyWith(
              memberName: me.memberName.isNotEmpty ? me.memberName : session.memberName,
              photoPath: me.photoPath,
              clearPhoto: (me.photoPath ?? '').trim().isEmpty,
            );
          }

          return DashboardData(
            me: me,
            myGroups: (data['my_groups'] as List? ?? [])
                .map((e) => YdGroup.fromJson(e))
                .toList(),
            recentBoards: (data['recent_boards'] as List? ?? [])
                .map((e) => YdBoard.fromJson(e))
                .toList(),
            exploreGroups: (data['explore_groups'] as List? ?? [])
                .map((e) => YdGroup.fromJson(e))
                .toList(),
            isDemoMode: false,
          );
        }
      } catch (_) {
        if (!ApiConf.useDemoFallback) rethrow;
      }
    }

    await DemoDataStore.instance.loadPersistedPhotos();
    final store = DemoDataStore.instance;
    final me = store.members
        .where((m) => m.memberNo == session.memberNo)
        .firstOrNull;
    if (me != null) {
      currentSession = session.copyWith(
        memberName: me.memberName,
        photoPath: me.photoPath,
        clearPhoto: (me.photoPath ?? '').trim().isEmpty,
      );
    }
    final myGroups = store.getMyGroups(session.memberNo);
    final myIds = myGroups.map((g) => g.groupNo).toSet();
    final recentBoards = store.boards
        .where((b) => myIds.contains(b.groupNo))
        .toList()
        .reversed
        .toList();
    final exploreGroups = store.groups
        .where((g) => g.isPublic == 'Y' && !myIds.contains(g.groupNo))
        .toList();

    return DashboardData(
      me: me,
      myGroups: myGroups,
      recentBoards: recentBoards,
      exploreGroups: exploreGroups,
      isDemoMode: true,
    );
  }

  Future<bool> toggleGroupFavorite(int groupNo) async {
    final session = currentSession;
    if (session == null) return false;

    if (!session.isDemoMode) {
      try {
        final res = await http
            .post(
              Uri.parse('${ApiConf.baseUrl}/mygroups/favorite/$groupNo'),
              headers: await _buildHeaders(),
            )
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          final data = jsonDecode(utf8.decode(res.bodyBytes));
          return data['isFavorite'] == 'Y';
        }
      } catch (_) {
        if (!ApiConf.useDemoFallback) rethrow;
      }
    }

    return DemoDataStore.instance.toggleFavorite(session.memberNo, groupNo);
  }

  Future<List<YdGroup>> fetchAllGroups({String orgType = '', String query = ''}) async {
    final session = currentSession;
    if (session != null && !session.isDemoMode) {
      try {
        final uri = Uri.parse('${ApiConf.baseUrl}/api/groups').replace(
          queryParameters: {
            if (orgType.isNotEmpty) 'orgType': orgType,
            if (query.trim().isNotEmpty) 'q': query.trim(),
          },
        );
        final res = await http
            .get(uri, headers: await _buildHeaders())
            .timeout(const Duration(seconds: 5));
        if (res.statusCode == 200) {
          final data = jsonDecode(utf8.decode(res.bodyBytes));
          return (data['groups'] as List? ?? [])
              .map((e) => YdGroup.fromJson(e))
              .toList();
        }
      } catch (_) {
        if (!ApiConf.useDemoFallback) rethrow;
      }
    }

    await DemoDataStore.instance.loadPersistedPhotos();
    final store = DemoDataStore.instance;
    final myGroups = session != null ? store.getMyGroups(session.memberNo) : <YdGroup>[];
    final myMap = {for (final g in myGroups) g.groupNo: g};
    final kw = query.trim().toLowerCase();

    return store.groups.where((g) {
      if (orgType.isNotEmpty && g.orgType != orgType) return false;
      if (kw.isNotEmpty &&
          !g.groupName.toLowerCase().contains(kw) &&
          !g.groupDesc.toLowerCase().contains(kw) &&
          !(g.orgName ?? '').toLowerCase().contains(kw)) {
        return false;
      }
      return true;
    }).map((g) => myMap[g.groupNo] ?? g).toList();
  }

  Future<GroupDetailData> fetchGroupDetail(int groupNo, {String query = ''}) async {
    final session = currentSession;
    if (session != null && !session.isDemoMode) {
      try {
        final uri = Uri.parse('${ApiConf.baseUrl}/api/group/$groupNo').replace(
          queryParameters: {if (query.trim().isNotEmpty) 'q': query.trim()},
        );
        final res = await http
            .get(uri, headers: await _buildHeaders())
            .timeout(const Duration(seconds: 5));
        if (res.statusCode == 200) {
          final data = jsonDecode(utf8.decode(res.bodyBytes));
          final members = (data['members'] as List? ?? [])
              .map((e) => YdMember.fromJson(e))
              .toList();
          final boards = (data['boards'] as List? ?? [])
              .map((e) => YdBoard.fromJson(e))
              .toList();
          final myMembership = data['my_membership'] != null
              ? YdMember.fromJson(data['my_membership'])
              : null;
          return GroupDetailData(
            group: YdGroup.fromJson(data['group']),
            members: members,
            boards: boards,
            myMembership: myMembership,
          );
        }
      } catch (_) {
        if (!ApiConf.useDemoFallback) rethrow;
      }
    }

    await DemoDataStore.instance.loadPersistedPhotos();
    final store = DemoDataStore.instance;
    final group = store.groups.firstWhere(
      (g) => g.groupNo == groupNo,
      orElse: () => store.groups.first,
    );
    final members = store.getGroupMembers(groupNo, query: query);
    final boards = store.boards
        .where((b) => b.groupNo == groupNo)
        .toList()
        .reversed
        .toList();
    final myMembership = session != null
        ? members.where((m) => m.memberNo == session.memberNo).firstOrNull
        : null;

    return GroupDetailData(
      group: group.copyWith(memberCount: members.length, boardCount: boards.length),
      members: members,
      boards: boards,
      myMembership: myMembership,
    );
  }

  Future<void> createBoard({
    required int groupNo,
    required String boardType,
    required String title,
    String content = '',
    String eventDate = '',
    String eventLocation = '',
  }) async {
    final session = currentSession;
    if (session == null) throw Exception('로그인이 필요합니다.');

    if (!session.isDemoMode) {
      try {
        final res = await http
            .post(
              Uri.parse('${ApiConf.baseUrl}/api/group/$groupNo/board/add'),
              headers: await _buildHeaders(),
              body: jsonEncode({
                'boardType': boardType,
                'title': title.trim(),
                'content': content.trim(),
                'eventDate': eventDate.trim(),
                'eventLocation': eventLocation.trim(),
              }),
            )
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200 || res.statusCode == 201) return;
      } catch (_) {
        if (!ApiConf.useDemoFallback) rethrow;
      }
    }

    await DemoDataStore.instance.loadPersistedPhotos();
    final store = DemoDataStore.instance;
    final group = store.groups.where((g) => g.groupNo == groupNo).firstOrNull;
    final nextNo = store.boards.fold<int>(0, (p, b) => b.boardNo > p ? b.boardNo : p) + 1;
    store.boards.add(YdBoard(
      boardNo: nextNo,
      groupNo: groupNo,
      groupName: group?.groupName ?? '',
      boardType: boardType,
      title: title.trim(),
      content: content.trim(),
      eventDate: eventDate.trim(),
      eventLocation: eventLocation.trim(),
      authorNo: session.memberNo,
      authorName: session.memberName,
    ));
  }

  Future<List<YdBoard>> fetchAllMyBoards({int? groupNo}) async {
    if (groupNo != null) {
      final dtl = await fetchGroupDetail(groupNo);
      return dtl.boards;
    }
    final dash = await fetchDashboard();
    return dash.recentBoards;
  }

  Future<List<YdMember>> searchMembers(String query) async {
    final session = currentSession;
    if (session != null && !session.isDemoMode) {
      try {
        final uri = Uri.parse('${ApiConf.baseUrl}/api/members/search')
            .replace(queryParameters: {'q': query.trim()});
        final res = await http
            .get(uri, headers: await _buildHeaders())
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          final data = jsonDecode(utf8.decode(res.bodyBytes));
          return (data['members'] as List? ?? [])
              .map((e) => YdMember.fromJson(e))
              .toList();
        }
      } catch (_) {
        if (!ApiConf.useDemoFallback) rethrow;
      }
    }
    await DemoDataStore.instance.loadPersistedPhotos();
    return DemoDataStore.instance.searchAllMembers(query);
  }

  Future<List<YdOrganization>> fetchOrganizations({String orgType = ''}) async {
    final session = currentSession;
    if (session != null && !session.isDemoMode) {
      try {
        final uri = Uri.parse('${ApiConf.baseUrl}/api/orgs').replace(
          queryParameters: {if (orgType.isNotEmpty) 'orgType': orgType},
        );
        final res = await http
            .get(uri, headers: await _buildHeaders())
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          final data = jsonDecode(utf8.decode(res.bodyBytes));
          return (data['orgs'] as List? ?? [])
              .map((e) => YdOrganization.fromJson(e))
              .toList();
        }
      } catch (_) {
        if (!ApiConf.useDemoFallback) rethrow;
      }
    }

    return DemoDataStore.instance.orgs
        .where((o) => orgType.isEmpty || o.orgType == orgType)
        .toList();
  }

  Future<ProfileData> fetchMyProfile() async {
    final session = currentSession;
    if (session == null) throw Exception('로그인이 필요합니다.');

    if (!session.isDemoMode) {
      try {
        final res = await http
            .get(
              Uri.parse('${ApiConf.baseUrl}/api/profile'),
              headers: await _buildHeaders(),
            )
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          final data = jsonDecode(utf8.decode(res.bodyBytes));
          final me = YdMember.fromJson(data['me']);
          currentSession = session.copyWith(
            memberName: me.memberName.isNotEmpty ? me.memberName : session.memberName,
            photoPath: me.photoPath,
            clearPhoto: (me.photoPath ?? '').trim().isEmpty,
          );
          return ProfileData(
            member: me,
            histories: (data['histories'] as List? ?? [])
                .map((e) => YdMemberHistory.fromJson(e))
                .toList(),
          );
        }
      } catch (_) {
        if (!ApiConf.useDemoFallback) rethrow;
      }
    }

    await DemoDataStore.instance.loadPersistedPhotos();
    final store = DemoDataStore.instance;
    final me = store.members.firstWhere(
      (m) => m.memberNo == session.memberNo,
      orElse: () => store.members.first,
    );
    final hist = store.histories
        .where((h) => h.memberNo == session.memberNo)
        .toList()
        .reversed
        .toList();
    return ProfileData(member: me, histories: hist);
  }

  Future<void> saveMyProfile(
    YdMember updated, {
    XFile? photoFile,
    bool removePhoto = false,
  }) async {
    final session = currentSession;
    if (session == null) throw Exception('로그인이 필요합니다.');

    if (!session.isDemoMode) {
      try {
        final uri = Uri.parse('${ApiConf.baseUrl}/api/profile/save');
        final request = http.MultipartRequest('POST', uri);
        final headers = await _buildHeaders(jsonBody: false);
        request.headers.addAll(headers);
        request.fields.addAll({
          'memberName': updated.memberName,
          'phone': updated.phone,
          'email': updated.email,
          'memberMF': updated.memberMF,
          'birthDate': updated.birthDate,
          'birthType': updated.birthType,
          'address': updated.address,
          'companyName': updated.companyName,
          'jobTitle': updated.jobTitle,
          'removePhoto': removePhoto ? '1' : '',
        });
        if (photoFile != null) {
          final bytes = await photoFile.readAsBytes();
          request.files.add(
            http.MultipartFile.fromBytes(
              'photoFile',
              bytes,
              filename: photoFile.name.isNotEmpty ? photoFile.name : 'profile.jpg',
            ),
          );
        }

        final streamed = await request.send().timeout(const Duration(seconds: 10));
        if (streamed.statusCode == 200) {
          String? updatedPhotoPath;
          try {
            final body = await streamed.stream.bytesToString();
            final decoded = jsonDecode(body);
            if (decoded is Map<String, dynamic>) {
              if (decoded['me'] is Map<String, dynamic>) {
                updatedPhotoPath = decoded['me']['photoPath']?.toString();
              } else if (decoded['photoPath'] != null) {
                updatedPhotoPath = decoded['photoPath']?.toString();
              }
            }
          } catch (_) {}
          currentSession = session.copyWith(
            memberName: updated.memberName,
            photoPath: updatedPhotoPath,
            clearPhoto: removePhoto,
          );
          return;
        }
      } catch (_) {
        if (!ApiConf.useDemoFallback) rethrow;
      }
    }

    await DemoDataStore.instance.loadPersistedPhotos();
    final store = DemoDataStore.instance;
    final idx = store.members.indexWhere((m) => m.memberNo == updated.memberNo);
    if (idx != -1) {
      final old = store.members[idx];
      if (old.companyName != updated.companyName || old.jobTitle != updated.jobTitle) {
        final nextH = store.histories.fold<int>(0, (p, h) => h.historyNo > p ? h.historyNo : p) + 1;
        store.histories.add(YdMemberHistory(
          historyNo: nextH,
          memberNo: updated.memberNo,
          changeType: 'WORK',
          prevCompanyName: old.companyName,
          newCompanyName: updated.companyName,
          prevJobTitle: old.jobTitle,
          newJobTitle: updated.jobTitle,
          changeDate: DateTime.now().toIso8601String().split('T').first,
        ));
      }
      if (old.address != updated.address) {
        final nextH = store.histories.fold<int>(0, (p, h) => h.historyNo > p ? h.historyNo : p) + 1;
        store.histories.add(YdMemberHistory(
          historyNo: nextH,
          memberNo: updated.memberNo,
          changeType: 'HOME',
          prevAddress: old.address,
          newAddress: updated.address,
          changeDate: DateTime.now().toIso8601String().split('T').first,
        ));
      }

      store.members[idx] = updated;
      if (photoFile != null) {
        final bytes = await photoFile.readAsBytes();
        await store.setMemberPhoto(updated.memberNo, bytes, path: photoFile.path);
      } else if (removePhoto) {
        await store.setMemberPhoto(updated.memberNo, null);
      }
      final saved = store.members[idx];
      currentSession = session.copyWith(
        memberName: saved.memberName,
        photoPath: saved.photoPath,
        clearPhoto: (saved.photoPath ?? '').trim().isEmpty,
      );
    }
  }

  Future<void> joinGroup(int groupNo) async {
    final session = currentSession;
    if (session == null) throw Exception('로그인이 필요합니다.');

    if (!session.isDemoMode) {
      try {
        final res = await http
            .post(
              Uri.parse('${ApiConf.baseUrl}/api/groups/join/$groupNo'),
              headers: await _buildHeaders(),
            )
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200 || res.statusCode == 201) {
          await setActiveGroup(groupNo);
          return;
        }
      } catch (_) {
        if (!ApiConf.useDemoFallback) rethrow;
      }
    }

    DemoDataStore.instance.joinGroup(session.memberNo, groupNo);
    await setActiveGroup(groupNo);
  }

  Future<void> leaveGroup(int groupNo) async {
    final session = currentSession;
    if (session == null) throw Exception('로그인이 필요합니다.');

    if (!session.isDemoMode) {
      try {
        final res = await http
            .post(
              Uri.parse('${ApiConf.baseUrl}/api/groups/leave/$groupNo'),
              headers: await _buildHeaders(),
            )
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) return;
      } catch (_) {
        if (!ApiConf.useDemoFallback) rethrow;
      }
    }

    DemoDataStore.instance.leaveGroup(session.memberNo, groupNo);
  }

  Future<int> createGroup({
    required String groupName,
    String groupType = 'GENERAL',
    int? orgNo,
    String groupDesc = '',
    String roleTitle = '모임장',
  }) async {
    final session = currentSession;
    if (session == null) throw Exception('로그인이 필요합니다.');

    if (!session.isDemoMode) {
      try {
        final res = await http
            .post(
              Uri.parse('${ApiConf.baseUrl}/api/group/create'),
              headers: await _buildHeaders(),
              body: jsonEncode({
                'groupName': groupName.trim(),
                'groupType': groupType,
                'orgNo': orgNo,
                'groupDesc': groupDesc.trim(),
                'myRoleTitle': roleTitle.trim(),
              }),
            )
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200 || res.statusCode == 201) {
          final data = jsonDecode(utf8.decode(res.bodyBytes));
          final newNo = _toInt(data['groupNo']);
          await setActiveGroup(newNo);
          return newNo;
        }
      } catch (_) {
        if (!ApiConf.useDemoFallback) rethrow;
      }
    }

    final newNo = DemoDataStore.instance.createGroup(
      creatorMemberNo: session.memberNo,
      groupName: groupName,
      groupType: groupType,
      orgNo: orgNo,
      groupDesc: groupDesc,
      roleTitle: roleTitle,
    );
    await setActiveGroup(newNo);
    return newNo;
  }

  String _extractError(List<int> bodyBytes, String fallback) {
    try {
      final decoded = jsonDecode(utf8.decode(bodyBytes));
      if (decoded is Map && decoded['detail'] != null) {
        return decoded['detail'].toString();
      }
      if (decoded is Map && decoded['error'] != null) {
        return decoded['error'].toString();
      }
    } catch (_) {}
    return fallback;
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
