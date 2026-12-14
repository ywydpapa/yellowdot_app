import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Yellow Dot 백엔드(G:\Github\yellowdot) 연동 설정.
/// r15_addressbook의 ApiConf 구조를 기반으로 기본 포트(8080) 및 개발/운영 환경을 지원합니다.
class ApiConf {
  // [iOS 시뮬레이터 / 웹 / 데스크톱 테스트용]
  static const String localDesktopUrl = 'http://127.0.0.1:8080';

  // [안드로이드 에뮬레이터 테스트용]
  static const String androidEmulatorUrl = 'http://10.0.2.2:8080';

  // [실제 스마트폰 기기 테스트용 (PC 내부 IP로 변경하여 사용)]
  static const String localNetworkUrl = 'http://192.168.0.10:8080';

  // [운영 서버 URL]
  static const String productionUrl = 'https://yellowdot.kr';

  static String baseUrl = _defaultBaseUrl();

  /// 서버 JSON API가 아직 연결되지 않았거나 오프라인 상태일 때
  /// yellowdot 백엔드(init_db.py)와 동일한 시드 데이터로 동작하도록 허용하는 폴백 옵션
  static bool useDemoFallback = true;

  static String _defaultBaseUrl() {
    if (kIsWeb) return localDesktopUrl;
    if (defaultTargetPlatform == TargetPlatform.android) {
      return androidEmulatorUrl;
    }
    return localDesktopUrl;
  }

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString('api_base_url');
    if (savedUrl != null && savedUrl.trim().isNotEmpty) {
      baseUrl = savedUrl.trim();
    } else {
      baseUrl = _defaultBaseUrl();
    }
    useDemoFallback = prefs.getBool('use_demo_fallback') ?? true;
  }

  static Future<void> setBaseUrl(String url) async {
    final clean = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (clean.isEmpty) return;
    baseUrl = clean;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('api_base_url', clean);
  }

  static Future<void> setDemoFallback(bool enabled) async {
    useDemoFallback = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('use_demo_fallback', enabled);
  }

  static String resolveMediaUrl(String? path) {
    if (path == null || path.trim().isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    final normalized = path.startsWith('/') ? path : '/$path';
    return '$baseUrl$normalized';
  }
}
