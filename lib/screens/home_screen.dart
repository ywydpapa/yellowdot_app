import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../models/board.dart';
import '../models/group.dart';
import '../services/api_service.dart';
import '../widgets/member_avatar.dart';

/// r15_addressbook의 HomeScreen 카드 메뉴 UX와
/// yellowdot의 다중 모임 허브(Dashboard) 구조를 결합한 메인 화면입니다.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DashboardData? _data;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final res = await ApiService.instance.fetchDashboard();
      if (!mounted) return;
      setState(() {
        _data = res;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  YdGroup? get _activeGroup {
    final groups = _data?.myGroups ?? [];
    if (groups.isEmpty) return null;
    final activeNo = ApiService.instance.currentSession?.activeGroupNo;
    return groups.where((g) => g.groupNo == activeNo).firstOrNull ?? groups.first;
  }

  Future<void> _toggleFavorite(YdGroup group) async {
    await ApiService.instance.toggleGroupFavorite(group.groupNo);
    await _loadDashboard();
  }

  Future<void> _selectActiveGroup(YdGroup group) async {
    await ApiService.instance.setActiveGroup(group.groupNo);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final session = ApiService.instance.currentSession;
    final activeGroup = _activeGroup;

    return Scaffold(
      backgroundColor: AppColors.bgColor,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const YellowDotLogo(size: 28),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                activeGroup != null ? activeGroup.groupName : 'Yellow Dot 주소록',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            onSelected: (value) async {
              if (value == 'profile') {
                await Navigator.pushNamed(context, '/profile');
                _loadDashboard();
              } else if (value == 'settings') {
                await Navigator.pushNamed(context, '/settings');
                if (mounted) _loadDashboard();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(Icons.edit_document, color: AppColors.primaryInk, size: 20),
                    SizedBox(width: 12),
                    Text('내 정보 수정 및 이력'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings, color: AppColors.primaryInk, size: 20),
                    SizedBox(width: 12),
                    Text('환경설정'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.yolkDark))
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!, textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _loadDashboard,
                            child: const Text('다시 시도'),
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadDashboard,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: const EdgeInsets.only(bottom: 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildHeroCard(
                            memberNo: _data?.me?.memberNo ?? session?.memberNo,
                            userName: _data?.me?.memberName.isNotEmpty == true
                                ? _data!.me!.memberName
                                : (session?.memberName ?? '회원'),
                            photoPath: _data?.me != null
                                ? _data!.me!.photoPath
                                : session?.photoPath,
                            activeGroup: activeGroup,
                            isDemoMode: _data?.isDemoMode ?? false,
                          ),
                          const Padding(
                            padding: EdgeInsets.fromLTRB(20, 8, 20, 10),
                            child: Text(
                              'MENU',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryInk,
                              ),
                            ),
                          ),
                          _buildMenuGrid(activeGroup),
                          const SizedBox(height: 22),
                          _buildMyGroupsSection(_data?.myGroups ?? []),
                          const SizedBox(height: 20),
                          _buildRecentBoardsSection(_data?.recentBoards ?? []),
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }

  Widget _buildHeroCard({
    required int? memberNo,
    required String userName,
    required String? photoPath,
    required YdGroup? activeGroup,
    required bool isDemoMode,
  }) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.primaryInk, AppColors.primaryInkDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () async {
                    await Navigator.pushNamed(context, '/profile');
                    if (mounted) _loadDashboard();
                  },
                  child: MemberAvatar(
                    memberNo: memberNo,
                    name: userName,
                    photoPath: photoPath,
                    size: 52,
                    borderRadius: 52 * 0.24,
                    fallback: const YellowDotLogo(size: 52),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$userName님의 모임 허브',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        activeGroup != null
                            ? '현재 선택: ${activeGroup.groupName} (${activeGroup.roleTitle})'
                            : '소속된 모임을 선택하거나 새로 가입해 보세요.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isDemoMode)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.yolkGold.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.yolkGold),
                    ),
                    child: const Text(
                      'DEMO',
                      style: TextStyle(
                        color: AppColors.yolkLight,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            if (activeGroup != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '회원 ${activeGroup.memberCount}명  ·  소식 ${activeGroup.boardCount}건',
                      style: const TextStyle(color: AppColors.yolkLight, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    InkWell(
                      onTap: () async {
                        await Navigator.pushNamed(
                          context,
                          '/groupDetail',
                          arguments: {'groupNo': activeGroup.groupNo},
                        );
                        _loadDashboard();
                      },
                      child: const Row(
                        children: [
                          Text(
                            '주소록 바로열기',
                            style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                          SizedBox(width: 4),
                          Icon(Icons.arrow_forward_ios, color: AppColors.yolkGold, size: 13),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMenuGrid(YdGroup? activeGroup) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Row(
            children: [
              _buildMenuCard(
                title: activeGroup != null ? '${activeGroup.groupName}\n주소록' : '모임 주소록',
                icon: Icons.groups,
                onTap: () async {
                  if (activeGroup == null) {
                    await Navigator.pushNamed(context, '/groups');
                  } else {
                    await Navigator.pushNamed(
                      context,
                      '/groupDetail',
                      arguments: {'groupNo': activeGroup.groupNo, 'initialTab': 0},
                    );
                  }
                  _loadDashboard();
                },
              ),
              const SizedBox(width: 12),
              _buildMenuCard(
                title: '전체 회원\n키워드 검색',
                icon: Icons.person_search,
                onTap: () => Navigator.pushNamed(context, '/search'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildMenuCard(
                title: '소속 모임 및\n모임 탐색',
                icon: Icons.stars,
                onTap: () async {
                  await Navigator.pushNamed(context, '/groups');
                  _loadDashboard();
                },
              ),
              const SizedBox(width: 12),
              _buildMenuCard(
                title: '모임 공지\n및 일정',
                icon: Icons.campaign,
                onTap: () async {
                  await Navigator.pushNamed(
                    context,
                    '/notices',
                    arguments: activeGroup != null ? {'groupNo': activeGroup.groupNo} : null,
                  );
                  _loadDashboard();
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildMenuCard(
                title: '조직 구조\n(지역·학교·직장)',
                icon: Icons.account_tree,
                onTap: () => Navigator.pushNamed(context, '/orgs'),
              ),
              const SizedBox(width: 12),
              _buildMenuCard(
                title: '내 프로필 및\n변경 이력',
                icon: Icons.badge,
                onTap: () async {
                  await Navigator.pushNamed(context, '/profile');
                  _loadDashboard();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 132,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: AppColors.badgeBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 30, color: AppColors.primaryInk),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryInk,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMyGroupsSection(List<YdGroup> groups) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '내 소속 모임 (${groups.length}개)',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryInk,
                ),
              ),
              TextButton(
                onPressed: () async {
                  await Navigator.pushNamed(context, '/groups');
                  _loadDashboard();
                },
                child: const Text('전체 보기'),
              ),
            ],
          ),
          if (groups.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: Text('소속된 모임이 없습니다. 모임 탐색에서 가입해 보세요.')),
              ),
            )
          else
            ...groups.map((g) {
              final isSelected = _activeGroup?.groupNo == g.groupNo;
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: isSelected ? AppColors.yolkGold : Colors.grey.shade200,
                    width: isSelected ? 1.8 : 1,
                  ),
                ),
                child: ListTile(
                  onTap: () async {
                    await _selectActiveGroup(g);
                    if (!mounted) return;
                    await Navigator.pushNamed(
                      context,
                      '/groupDetail',
                      arguments: {'groupNo': g.groupNo},
                    );
                    _loadDashboard();
                  },
                  leading: CircleAvatar(
                    backgroundColor: AppColors.badgeBg,
                    child: Icon(
                      Icons.group,
                      color: isSelected ? AppColors.yolkDark : AppColors.primaryInk,
                    ),
                  ),
                  title: Text(
                    g.groupName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${g.groupTypeLabel} · 내 직책: ${g.roleTitle} · 회원 ${g.memberCount}명',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  trailing: IconButton(
                    icon: Icon(
                      g.isFavorite ? Icons.star : Icons.star_border,
                      color: g.isFavorite ? AppColors.yolkGold : Colors.grey,
                    ),
                    onPressed: () => _toggleFavorite(g),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildRecentBoardsSection(List<YdBoard> boards) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '최근 모임 공지 및 일정',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryInk,
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pushNamed(context, '/notices'),
                child: const Text('더보기'),
              ),
            ],
          ),
          if (boards.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: Text('등록된 공지나 일정이 없습니다.')),
              ),
            )
          else
            ...boards.take(4).map((b) {
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  onTap: () => Navigator.pushNamed(
                    context,
                    '/groupDetail',
                    arguments: {'groupNo': b.groupNo, 'initialTab': 1},
                  ),
                  leading: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: b.isEvent ? Colors.green.shade50 : Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      b.isEvent ? '일정' : '공지',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: b.isEvent ? Colors.green.shade700 : Colors.blue.shade700,
                      ),
                    ),
                  ),
                  title: Text(
                    b.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    [
                      if (b.groupName.isNotEmpty) b.groupName,
                      if (b.eventDate.isNotEmpty) b.eventDate,
                      if (b.eventLocation.isNotEmpty) b.eventLocation,
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                ),
              );
            }),
        ],
      ),
    );
  }
}
