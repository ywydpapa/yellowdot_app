import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../models/board.dart';
import '../services/api_service.dart';

class NoticeBoardScreen extends StatefulWidget {
  final int? groupNo;

  const NoticeBoardScreen({super.key, this.groupNo});

  @override
  State<NoticeBoardScreen> createState() => _NoticeBoardScreenState();
}

class _NoticeBoardScreenState extends State<NoticeBoardScreen> {
  List<YdBoard> _boards = [];
  String _typeFilter = 'ALL'; // ALL, NOTICE, EVENT
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBoards();
  }

  Future<void> _loadBoards() async {
    setState(() => _isLoading = true);
    try {
      final list = await ApiService.instance.fetchAllMyBoards(groupNo: widget.groupNo);
      if (!mounted) return;
      setState(() {
        _boards = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('공지/일정 조회 오류: $e')),
      );
    }
  }

  List<YdBoard> get _filtered {
    if (_typeFilter == 'ALL') return _boards;
    return _boards.where((b) => b.boardType == _typeFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    return Scaffold(
      appBar: AppBar(title: const Text('모임 공지 및 일정')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  _chip('ALL', '전체'),
                  const SizedBox(width: 8),
                  _chip('NOTICE', '공지'),
                  const SizedBox(width: 8),
                  _chip('EVENT', '일정/행사'),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.yolkDark))
                  : items.isEmpty
                      ? const Center(child: Text('등록된 공지나 일정이 없습니다.'))
                      : RefreshIndicator(
                          onRefresh: _loadBoards,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: items.length,
                            itemBuilder: (_, idx) {
                              final b = items[idx];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () => Navigator.pushNamed(
                                    context,
                                    '/groupDetail',
                                    arguments: {'groupNo': b.groupNo, 'initialTab': 1},
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                              decoration: BoxDecoration(
                                                color: b.isEvent
                                                    ? Colors.green.shade50
                                                    : Colors.blue.shade50,
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                b.isEvent ? '일정' : '공지',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                  color: b.isEvent
                                                      ? Colors.green.shade700
                                                      : Colors.blue.shade700,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                b.groupName,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  color: Colors.grey.shade600,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            if (b.authorName.isNotEmpty)
                                              Text(
                                                b.authorName,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade600,
                                                ),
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
                                          Text(
                                            b.content,
                                            maxLines: 3,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              color: Colors.grey.shade800,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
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

  Widget _chip(String code, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _typeFilter == code,
      selectedColor: AppColors.yolkLight,
      onSelected: (_) => setState(() => _typeFilter = code),
    );
  }
}
