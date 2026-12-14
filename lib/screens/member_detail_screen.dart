import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/api_config.dart';
import '../config/app_theme.dart';
import '../models/member.dart';
import '../widgets/member_avatar.dart';

/// r15_addressbook의 MemberDetailScreen(membertab.dart) 스타일을 반영한 회원 상세 화면.
class MemberDetailScreen extends StatelessWidget {
  final YdMember member;
  final String? groupName;

  const MemberDetailScreen({
    super.key,
    required this.member,
    this.groupName,
  });

  Future<void> _launchAction(BuildContext context, Uri uri, String failMsg) async {
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failMsg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cardUrl = ApiConf.resolveMediaUrl(member.cardPath);
    final cleanPhone = member.phone.replaceAll(RegExp(r'[^0-9+]'), '');

    return Scaffold(
      appBar: AppBar(title: Text('${member.memberName} 회원 정보')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // 상단 프로필 카드
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      MemberAvatar(
                        memberNo: member.memberNo,
                        name: member.memberName,
                        photoPath: member.photoPath,
                        size: 96,
                        borderRadius: 24,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            member.memberName,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryInk,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: member.memberMF == 'F'
                                  ? Colors.pink.shade50
                                  : Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              member.memberMF == 'F' ? '여' : '남',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: member.memberMF == 'F'
                                    ? Colors.pink.shade700
                                    : Colors.blue.shade700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        [
                          if (groupName != null && groupName!.isNotEmpty) groupName!,
                          member.roleTitle,
                        ].join(' · '),
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.badgeText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (cleanPhone.isNotEmpty || member.email.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (cleanPhone.isNotEmpty) ...[
                              _actionButton(
                                icon: Icons.call,
                                label: '전화',
                                onTap: () => _launchAction(
                                  context,
                                  Uri(scheme: 'tel', path: cleanPhone),
                                  '전화를 걸 수 없습니다.',
                                ),
                              ),
                              const SizedBox(width: 16),
                              _actionButton(
                                icon: Icons.sms,
                                label: '문자',
                                onTap: () => _launchAction(
                                  context,
                                  Uri(scheme: 'sms', path: cleanPhone),
                                  '문자 앱을 열 수 없습니다.',
                                ),
                              ),
                            ],
                            if (member.email.isNotEmpty) ...[
                              if (cleanPhone.isNotEmpty) const SizedBox(width: 16),
                              _actionButton(
                                icon: Icons.email,
                                label: '메일',
                                onTap: () => _launchAction(
                                  context,
                                  Uri(scheme: 'mailto', path: member.email),
                                  '메일 앱을 열 수 없습니다.',
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 상세 정보 카드 (r15_addressbook InfoRow 스타일)
              Card(
                child: Column(
                  children: [
                    _buildInfoRow(
                      context,
                      Icons.phone_iphone,
                      '연락처',
                      member.phone.isEmpty ? '-' : member.phone,
                      onTap: cleanPhone.isNotEmpty
                          ? () => _launchAction(
                                context,
                                Uri(scheme: 'tel', path: cleanPhone),
                                '전화를 걸 수 없습니다.',
                              )
                          : null,
                    ),
                    const Divider(height: 1),
                    _buildInfoRow(
                      context,
                      Icons.business,
                      '직장 / 직위',
                      member.companyAndTitle,
                    ),
                    const Divider(height: 1),
                    _buildInfoRow(
                      context,
                      Icons.email_outlined,
                      '이메일',
                      member.email.isEmpty ? '-' : member.email,
                    ),
                    const Divider(height: 1),
                    _buildInfoRow(
                      context,
                      Icons.cake_outlined,
                      '생년월일',
                      member.birthLabel,
                    ),
                    const Divider(height: 1),
                    _buildInfoRow(
                      context,
                      Icons.home_outlined,
                      '주소',
                      member.address.isEmpty ? '-' : member.address,
                    ),
                  ],
                ),
              ),

              if (cardUrl.isNotEmpty) ...[
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '명함 이미지',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            cardUrl,
                            width: double.infinity,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const SizedBox(
                              height: 80,
                              child: Center(child: Text('명함 이미지를 불러올 수 없습니다.')),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.badgeBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.badgeBorder),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.primaryInk, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryInk,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    IconData icon,
    String label,
    String value, {
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            Icon(icon, size: 22, color: Colors.grey.shade500),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 15.5,
                  color: onTap != null ? Colors.blueAccent : Colors.black87,
                  fontWeight: onTap != null ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
