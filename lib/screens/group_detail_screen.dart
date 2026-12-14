import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_theme.dart';
import '../models/board.dart';
import '../models/member.dart';
import '../services/api_service.dart';
import '../widgets/member_avatar.dart';

/// r15_addressbook의 CircleMemberListScreen(검색 + 로컬 초록/빨강 체크마크 + 3초 홀드 초기화)과
/// yellowdot의 group/detail.html(회원 주소록 + 공지/일정 탭)을 결합한 모임 상세 화면입니다.
class GroupDetailScreen extends StatefulWidget {
  final int groupNo;
  final int initialTab;

  const GroupDetailScreen({
    super.key,
    required this.groupNo,
    this.initialTab = 0,
  });

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchCtrl = TextEditingController();

  GroupDetailData? _detail;
  List<YdMember> _filteredMembers = [];
  bool _isLoading = true;

  // r15_addressbook 스타일 로컬 출석/연락 체크 상태
  final Map<int, bool> _greenChecked = {};
  final Map<int, bool> _redChecked = {};
  Timer? _holdTimer;

  String _kGreen(int memberNo) => 'group_${widget.groupNo}_member_${memberNo}_green';
  String _kRed(int memberNo) => 'group_${widget.groupNo}_member_${memberNo}_red';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );
    _searchCtrl.addListener(_applyLocalFilter);
    _loadDetail();
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDetail() async {
    setState(() => _isLoading = true);
    try {
      final data = await ApiService.instance.fetchGroupDetail(widget.groupNo);
      await _loadChecks(data.members);
      if (!mounted) return;
      setState(() {
        _detail = data;
        _isLoading = false;
      });
      _applyLocalFilter();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('모임 정보 조회 오류: $e')),
      );
    }
  }

  void _applyLocalFilter() {
    final all = _detail?.members ?? [];
    final q = _searchCtrl.text.trim().toLowerCase();
    setState(() {
      if (q.isEmpty) {
        _filteredMembers = all;
      } else {
        _filteredMembers = all.where((m) {
          return m.memberName.toLowerCase().contains(q) ||
              m.phone.toLowerCase().contains(q) ||
              m.companyName.toLowerCase().contains(q) ||
              m.roleTitle.toLowerCase().contains(q);
        }).toList();
      }
    });
  }

  Future<void> _loadChecks(List<YdMember> members) async {
    final prefs = await SharedPreferences.getInstance();
    for (final m in members) {
      _greenChecked[m.memberNo] = prefs.getBool(_kGreen(m.memberNo)) ?? false;
      _redChecked[m.memberNo] = prefs.getBool(_kRed(m.memberNo)) ?? false;
    }
  }

  Future<void> _toggleCheck(int memberNo, {required bool isGreen}) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (isGreen) {
        _greenChecked[memberNo] = !(_greenChecked[memberNo] ?? false);
      } else {
        _redChecked[memberNo] = !(_redChecked[memberNo] ?? false);
      }
    });
    await prefs.setBool(_kGreen(memberNo), _greenChecked[memberNo] ?? false);
    await prefs.setBool(_kRed(memberNo), _redChecked[memberNo] ?? false);
  }

  Future<void> _resetAllChecks() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('체크 초기화'),
        content: const Text('회원 목록의 모든 체크 표시를 해제하시겠습니까?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('해제')),
        ],
      ),
    );
    if (ok != true) return;
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      for (final k in _greenChecked.keys) {
        _greenChecked[k] = false;
        _redChecked[k] = false;
      }
    });
    for (final k in _greenChecked.keys) {
      await prefs.setBool(_kGreen(k), false);
      await prefs.setBool(_kRed(k), false);
    }
  }

  Future<void> _callPhone(String phone) async {
    final clean = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (clean.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: clean);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _showAddBoardDialog() async {
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    final dateCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    String boardType = 'NOTICE';

    final added = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('새 공지 / 일정 등록'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: boardType,
                  decoration: const InputDecoration(labelText: '유형'),
                  items: const [
                    DropdownMenuItem(value: 'NOTICE', child: Text('공지사항')),
                    DropdownMenuItem(value: 'EVENT', child: Text('모임 일정/행사')),
                  ],
                  onChanged: (v) => setDialogState(() => boardType = v ?? 'NOTICE'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: '제목 *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(
                    labelText: '일시 (선택)',
                    hintText: '예: 2026-12-20 18:30',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: locCtrl,
                  decoration: const InputDecoration(labelText: '장소 (선택)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: contentCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: '내용'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                await ApiService.instance.createBoard(
                  groupNo: widget.groupNo,
                  boardType: boardType,
                  title: titleCtrl.text,
                  content: contentCtrl.text,
                  eventDate: dateCtrl.text,
                  eventLocation: locCtrl.text,
                );
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              child: const Text('등록'),
            ),
          ],
        ),
      ),
    );

    if (added == true) {
      _loadDetail();
    }
  }

  @override
  Widget build(BuildContext context) {
    final group = _detail?.group;
    final members = _filteredMembers;
    final boards = _detail?.boards ?? [];
    final myMembership = _detail?.myMembership;

    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onLongPressStart: (_) {
            _holdTimer?.cancel();
            _holdTimer = Timer(const Duration(seconds: 2), _resetAllChecks);
          },
          onLongPressEnd: (_) => _holdTimer?.cancel(),
          child: Text(group?.groupName ?? '모임 상세'),
        ),
        actions: [
          if (myMembership != null)
            IconButton(
              icon: const Icon(Icons.edit_note),
              tooltip: '공지/일정 등록',
              onPressed: _showAddBoardDialog,
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primaryInk,
          indicatorColor: AppColors.yolkDark,
          tabs: [
            Tab(text: '회원 주소록 (${_detail?.members.length ?? 0})'),
            Tab(text: '공지 및 일정 (${boards.length})'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.yolkDark))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildMembersTab(members),
                _buildBoardsTab(boards, myMembership != null),
              ],
            ),
    );
  }

  Widget _buildMembersTab(List<YdMember> members) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchCtrl,
            decoration: const InputDecoration(
              hintText: '이름, 전화번호, 회사, 직책으로 검색',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        Expanded(
          child: members.isEmpty
              ? const Center(child: Text('표시할 회원이 없습니다.'))
              : RefreshIndicator(
                  onRefresh: _loadDetail,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: members.length,
                    itemBuilder: (_, index) {
                      final m = members[index];
                      final isGreen = _greenChecked[m.memberNo] ?? false;
                      final isRed = _redChecked[m.memberNo] ?? false;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          onTap: () => Navigator.pushNamed(
                            context,
                            '/memberDetail',
                            arguments: {
                              'member': m,
                              'groupName': _detail?.group.groupName,
                            },
                          ),
                          leading: MemberAvatar(
                            memberNo: m.memberNo,
                            name: m.memberName,
                            photoPath: m.photoPath,
                            size: 50,
                          ),
                          title: Row(
                            children: [
                              Text(
                                m.memberName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: m.groupRole == 'ADMIN'
                                      ? AppColors.badgeBg
                                      : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  m.roleTitle,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: m.groupRole == 'ADMIN'
                                        ? AppColors.badgeText
                                        : Colors.grey.shade800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 3),
                              if (m.companyName.isNotEmpty)
                                Text(
                                  m.companyAndTitle,
                                  style: const TextStyle(fontSize: 13),
                                ),
                              if (m.phone.isNotEmpty)
                                InkWell(
                                  onTap: () => _callPhone(m.phone),
                                  child: Text(
                                    m.phone,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: Colors.blueAccent,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                onTap: () => _toggleCheck(m.memberNo, isGreen: true),
                                child: Icon(
                                  isGreen ? Icons.check_circle : Icons.check_circle_outline,
                                  color: isGreen ? Colors.green : Colors.grey.shade400,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                onTap: () => _toggleCheck(m.memberNo, isGreen: false),
                                child: Icon(
                                  isRed ? Icons.bookmark : Icons.bookmark_border,
                                  color: isRed ? Colors.redAccent : Colors.grey.shade400,
                                  size: 24,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildBoardsTab(List<YdBoard> boards, bool canWrite) {
    return Stack(
      children: [
        boards.isEmpty
            ? const Center(child: Text('등록된 공지나 일정이 없습니다.'))
            : RefreshIndicator(
                onRefresh: _loadDetail,
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                  itemCount: boards.length,
                  itemBuilder: (_, idx) {
                    final b = boards[idx];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: b.isEvent ? Colors.green.shade50 : Colors.blue.shade50,
                                    borderRadius: BorderRadius.circular(6),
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
                                if (b.authorName.isNotEmpty)
                                  Text(
                                    b.authorName,
                                    style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              b.title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryInk,
                              ),
                            ),
                            if (b.eventDate.isNotEmpty || b.eventLocation.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                [
                                  if (b.eventDate.isNotEmpty) '일시: ${b.eventDate}',
                                  if (b.eventLocation.isNotEmpty) '장소: ${b.eventLocation}',
                                ].join('  |  '),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.badgeText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            if (b.content.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(b.content, style: const TextStyle(fontSize: 14, height: 1.4)),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
        if (canWrite)
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton.extended(
              onPressed: _showAddBoardDialog,
              backgroundColor: AppColors.yolkGold,
              foregroundColor: AppColors.primaryInk,
              icon: const Icon(Icons.edit),
              label: const Text('글쓰기', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
      ],
    );
  }
}
