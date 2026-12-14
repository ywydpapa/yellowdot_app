import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../models/group.dart';
import '../models/organization.dart';
import '../services/api_service.dart';

class GroupListScreen extends StatefulWidget {
  const GroupListScreen({super.key});

  @override
  State<GroupListScreen> createState() => _GroupListScreenState();
}

class _GroupListScreenState extends State<GroupListScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<YdGroup> _groups = [];
  Set<int> _myGroupIds = {};
  List<YdOrganization> _orgs = [];
  String _selectedOrgType = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final dash = await ApiService.instance.fetchDashboard();
      final all = await ApiService.instance.fetchAllGroups(
        orgType: _selectedOrgType,
        query: _searchCtrl.text,
      );
      final orgs = await ApiService.instance.fetchOrganizations();
      if (!mounted) return;
      setState(() {
        _myGroupIds = dash.myGroups.map((g) => g.groupNo).toSet();
        _groups = all;
        _orgs = orgs;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('모임 목록 조회 오류: $e')),
      );
    }
  }

  Future<void> _showCreateGroupDialog() async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final roleCtrl = TextEditingController(text: '모임장');
    String groupType = 'GENERAL';
    int? orgNo;

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('새 모임 개설'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: '모임명 *'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: groupType,
                  decoration: const InputDecoration(labelText: '모임 유형'),
                  items: kGroupTypeLabels.entries
                      .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                      .toList(),
                  onChanged: (v) => setDialogState(() => groupType = v ?? 'GENERAL'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int?>(
                  initialValue: orgNo,
                  decoration: const InputDecoration(labelText: '연결 조직 (선택)'),
                  items: [
                    const DropdownMenuItem<int?>(value: null, child: Text('독립 모임')),
                    ..._orgs.map((o) => DropdownMenuItem<int?>(
                          value: o.orgNo,
                          child: Text('[${o.orgTypeLabel}] ${o.orgName}'),
                        )),
                  ],
                  onChanged: (v) => setDialogState(() => orgNo = v),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: roleCtrl,
                  decoration: const InputDecoration(labelText: '내 직책 (예: 회장, 총무)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: '모임 소개'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                await ApiService.instance.createGroup(
                  groupName: nameCtrl.text,
                  groupType: groupType,
                  orgNo: orgNo,
                  groupDesc: descCtrl.text,
                  roleTitle: roleCtrl.text,
                );
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              child: const Text('개설'),
            ),
          ],
        ),
      ),
    );

    if (created == true) {
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('모임 목록 및 탐색')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateGroupDialog,
        backgroundColor: AppColors.yolkGold,
        foregroundColor: AppColors.primaryInk,
        icon: const Icon(Icons.add),
        label: const Text('모임 개설', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _searchCtrl,
                onSubmitted: (_) => _loadData(),
                decoration: InputDecoration(
                  hintText: '모임명, 소개, 조직명으로 검색',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: _loadData,
                  ),
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  _buildFilterChip('', '전체'),
                  ...kOrgTypeLabels.entries.map((e) => _buildFilterChip(e.key, e.value)),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.yolkDark))
                  : _groups.isEmpty
                      ? const Center(child: Text('조건에 맞는 모임이 없습니다.'))
                      : RefreshIndicator(
                          onRefresh: _loadData,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 80),
                            itemCount: _groups.length,
                            itemBuilder: (_, index) {
                              final g = _groups[index];
                              final joined = _myGroupIds.contains(g.groupNo);
                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: AppColors.badgeBg,
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(color: AppColors.badgeBorder),
                                            ),
                                            child: Text(
                                              g.groupTypeLabel,
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.badgeText,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          if (g.orgName != null && g.orgName!.isNotEmpty)
                                            Expanded(
                                              child: Text(
                                                g.orgName!,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                                              ),
                                            ),
                                          if (joined)
                                            const Chip(
                                              label: Text('가입중', style: TextStyle(fontSize: 11)),
                                              visualDensity: VisualDensity.compact,
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        g.groupName,
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primaryInk,
                                        ),
                                      ),
                                      if (g.groupDesc.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          g.groupDesc,
                                          style: TextStyle(fontSize: 13.5, color: Colors.grey.shade700),
                                        ),
                                      ],
                                      const Divider(height: 22),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            '회원 ${g.memberCount}명',
                                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                          ),
                                          Row(
                                            children: [
                                              if (!joined)
                                                OutlinedButton(
                                                  onPressed: () async {
                                                    await ApiService.instance.joinGroup(g.groupNo);
                                                    _loadData();
                                                  },
                                                  child: const Text('가입하기'),
                                                ),
                                              const SizedBox(width: 8),
                                              ElevatedButton(
                                                onPressed: () async {
                                                  final navigator = Navigator.of(context);
                                                  await ApiService.instance.setActiveGroup(g.groupNo);
                                                  if (!mounted) return;
                                                  await navigator.pushNamed(
                                                    '/groupDetail',
                                                    arguments: {'groupNo': g.groupNo},
                                                  );
                                                  _loadData();
                                                },
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: AppColors.primaryInk,
                                                  foregroundColor: Colors.white,
                                                ),
                                                child: const Text('열기'),
                                              ),
                                            ],
                                          ),
                                        ],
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
        ),
      ),
    );
  }

  Widget _buildFilterChip(String code, String label) {
    final selected = _selectedOrgType == code;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: AppColors.yolkLight,
        onSelected: (_) {
          setState(() => _selectedOrgType = code);
          _loadData();
        },
      ),
    );
  }
}
