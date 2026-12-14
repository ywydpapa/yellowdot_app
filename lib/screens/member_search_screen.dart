import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../models/member.dart';
import '../services/api_service.dart';
import '../widgets/member_avatar.dart';

class MemberSearchScreen extends StatefulWidget {
  const MemberSearchScreen({super.key});

  @override
  State<MemberSearchScreen> createState() => _MemberSearchScreenState();
}

class _MemberSearchScreenState extends State<MemberSearchScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<YdMember> _results = [];
  bool _isLoading = false;
  bool _hasSearched = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final kw = _searchCtrl.text.trim();
    if (kw.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('검색어를 입력해주세요.')),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _hasSearched = true;
    });
    try {
      final list = await ApiService.instance.searchMembers(kw);
      if (!mounted) return;
      setState(() {
        _results = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('검색 오류: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('전체 회원 키워드 검색')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onSubmitted: (_) => _search(),
                      decoration: const InputDecoration(
                        hintText: '이름, 전화번호, 회사명, 지역으로 검색',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _search,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryInk,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('검색', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.yolkDark))
                  : !_hasSearched
                      ? Center(
                          child: Text(
                            '검색어를 입력하고 검색 버튼을 눌러주세요.',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        )
                      : _results.isEmpty
                          ? const Center(child: Text('일치하는 회원이 없습니다.'))
                          : ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: _results.length,
                              itemBuilder: (_, idx) {
                                final m = _results[idx];
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  child: ListTile(
                                    onTap: () => Navigator.pushNamed(
                                      context,
                                      '/memberDetail',
                                      arguments: {'member': m},
                                    ),
                                    leading: MemberAvatar(
                                      memberNo: m.memberNo,
                                      name: m.memberName,
                                      photoPath: m.photoPath,
                                      size: 48,
                                    ),
                                    title: Text(
                                      m.memberName,
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    subtitle: Text(
                                      [
                                        if (m.companyName.isNotEmpty) m.companyAndTitle,
                                        if (m.phone.isNotEmpty) m.phone,
                                        if (m.address.isNotEmpty) m.address,
                                      ].join(' · '),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    trailing: const Icon(Icons.chevron_right),
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
