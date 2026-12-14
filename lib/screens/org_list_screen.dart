import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../models/organization.dart';
import '../services/api_service.dart';

class OrgListScreen extends StatefulWidget {
  const OrgListScreen({super.key});

  @override
  State<OrgListScreen> createState() => _OrgListScreenState();
}

class _OrgListScreenState extends State<OrgListScreen> {
  List<YdOrganization> _orgs = [];
  String _selectedType = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadOrgs();
  }

  Future<void> _loadOrgs() async {
    setState(() => _isLoading = true);
    try {
      final list = await ApiService.instance.fetchOrganizations(orgType: _selectedType);
      if (!mounted) return;
      setState(() {
        _orgs = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('조직 목록 조회 오류: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('조직 구조 (지역·학교·직장)')),
      body: SafeArea(
        child: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  _chip('', '전체'),
                  ...kOrgTypeLabels.entries.map((e) => _chip(e.key, e.value)),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.yolkDark))
                  : _orgs.isEmpty
                      ? const Center(child: Text('등록된 조직이 없습니다.'))
                      : RefreshIndicator(
                          onRefresh: _loadOrgs,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: _orgs.length,
                            itemBuilder: (_, idx) {
                              final o = _orgs[idx];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: AppColors.badgeBg,
                                    child: Icon(
                                      _iconForType(o.orgType),
                                      color: AppColors.primaryInk,
                                    ),
                                  ),
                                  title: Text(
                                    o.parentName != null && o.parentName!.isNotEmpty
                                        ? '${o.parentName} > ${o.orgName}'
                                        : o.orgName,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text(
                                    '${o.orgTypeLabel}${o.orgDesc.isNotEmpty ? ' · ${o.orgDesc}' : ''}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  trailing: Chip(
                                    label: Text('모임 ${o.groupCount}'),
                                    visualDensity: VisualDensity.compact,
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
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _selectedType == code,
        selectedColor: AppColors.yolkLight,
        onSelected: (_) {
          setState(() => _selectedType = code);
          _loadOrgs();
        },
      ),
    );
  }

  IconData _iconForType(String orgType) {
    switch (orgType) {
      case 'REGION':
        return Icons.location_on_outlined;
      case 'SCHOOL':
        return Icons.school_outlined;
      case 'ORG':
        return Icons.apartment_outlined;
      default:
        return Icons.category_outlined;
    }
  }
}
