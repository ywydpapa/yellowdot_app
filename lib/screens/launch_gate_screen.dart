import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../services/api_service.dart';

/// r15_addressbook의 LaunchGate 패턴을 계승한 초기 분기 화면.
/// 자동 로그인 여부를 확인해 '/home' 또는 '/login'으로 이동합니다.
class LaunchGateScreen extends StatefulWidget {
  const LaunchGateScreen({super.key});

  @override
  State<LaunchGateScreen> createState() => _LaunchGateScreenState();
}

class _LaunchGateScreenState extends State<LaunchGateScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _route());
  }

  Future<void> _route() async {
    final session = await ApiService.instance.tryRestoreAutoLogin();
    if (!mounted) return;
    if (session != null) {
      Navigator.pushReplacementNamed(context, '/home');
    } else {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.primaryInk,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            YellowDotLogo(size: 88),
            SizedBox(height: 20),
            CircularProgressIndicator(color: AppColors.yolkGold),
          ],
        ),
      ),
    );
  }
}
