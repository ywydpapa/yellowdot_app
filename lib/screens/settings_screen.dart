import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../config/app_theme.dart';
import '../services/api_service.dart';

/// r15_addressbook의 SettingScreen(settings.dart)을 기반으로
/// 자동 로그인, 서버 주소(API Base URL), 데모 폴백, 로그아웃을 관리합니다.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _urlCtrl = TextEditingController();
  bool _autoLogin = false;
  bool _demoFallback = true;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _autoLogin = prefs.getBool('autoLoginEnabled') ?? false;
      _demoFallback = ApiConf.useDemoFallback;
      _urlCtrl.text = ApiConf.baseUrl;
      _loading = false;
    });
  }

  Future<void> _saveServerUrl() async {
    await ApiConf.setBaseUrl(_urlCtrl.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('서버 주소가 ${ApiConf.baseUrl}로 저장되었습니다.')),
    );
  }

  Future<void> _logout() async {
    await ApiService.instance.logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final session = ApiService.instance.currentSession;
    return Scaffold(
      appBar: AppBar(title: const Text('환경설정')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.yolkDark))
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: ListTile(
                      leading: const YellowDotLogo(size: 42),
                      title: Text(
                        session?.memberName ?? '로그인 정보 없음',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        'ID: ${session?.loginId ?? '-'} · 권한: ${session?.role ?? '-'}'
                        '${session?.isDemoMode == true ? ' (DEMO)' : ''}',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Column(
                      children: [
                        SwitchListTile(
                          title: const Text('자동 로그인 사용'),
                          subtitle: const Text('앱 실행 시 저장된 계정으로 자동 로그인합니다.'),
                          value: _autoLogin,
                          onChanged: (v) async {
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.setBool('autoLoginEnabled', v);
                            setState(() => _autoLogin = v);
                          },
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: const Text('오프라인 / 데모 데이터 폴백'),
                          subtitle: const Text('백엔드 JSON API 연결 실패 시 시드 데이터로 동작합니다.'),
                          value: _demoFallback,
                          onChanged: (v) async {
                            await ApiConf.setDemoFallback(v);
                            setState(() => _demoFallback = v);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Yellow Dot 백엔드 서버 주소',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _urlCtrl,
                            decoration: const InputDecoration(
                              hintText: 'http://10.0.2.2:8080',
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            children: [
                              ActionChip(
                                label: const Text('Android 에뮬레이터'),
                                onPressed: () =>
                                    setState(() => _urlCtrl.text = ApiConf.androidEmulatorUrl),
                              ),
                              ActionChip(
                                label: const Text('로컬호스트'),
                                onPressed: () =>
                                    setState(() => _urlCtrl.text = ApiConf.localDesktopUrl),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: _saveServerUrl,
                              child: const Text('서버 주소 저장'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _logout,
                      icon: const Icon(Icons.logout),
                      label: const Text('로그아웃', style: TextStyle(fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
