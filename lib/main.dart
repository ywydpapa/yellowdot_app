import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'config/api_config.dart';
import 'config/app_theme.dart';
import 'models/member.dart';
import 'screens/group_detail_screen.dart';
import 'screens/group_list_screen.dart';
import 'screens/home_screen.dart';
import 'screens/launch_gate_screen.dart';
import 'screens/login_screen.dart';
import 'screens/member_detail_screen.dart';
import 'screens/member_search_screen.dart';
import 'screens/notice_board_screen.dart';
import 'screens/org_list_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/register_screen.dart';
import 'screens/settings_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiConf.init();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const YellowDotApp());
}

class YellowDotApp extends StatelessWidget {
  const YellowDotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Yellow Dot - 모임 & 조직 주소록',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const LaunchGateScreen(),
      routes: {
        '/login': (_) => const LoginScreen(),
        '/register': (_) => const RegisterScreen(),
        '/home': (_) => const HomeScreen(),
        '/groups': (_) => const GroupListScreen(),
        '/search': (_) => const MemberSearchScreen(),
        '/orgs': (_) => const OrgListScreen(),
        '/profile': (_) => const ProfileScreen(),
        '/settings': (_) => const SettingsScreen(),
      },
      onGenerateRoute: (settings) {
        final args = settings.arguments as Map<String, dynamic>?;
        switch (settings.name) {
          case '/groupDetail':
            final groupNo = (args?['groupNo'] as int?) ?? 1;
            final initialTab = (args?['initialTab'] as int?) ?? 0;
            return MaterialPageRoute(
              builder: (_) => GroupDetailScreen(
                groupNo: groupNo,
                initialTab: initialTab,
              ),
            );
          case '/memberDetail':
            final member = args?['member'] as YdMember?;
            final groupName = args?['groupName'] as String?;
            if (member == null) return null;
            return MaterialPageRoute(
              builder: (_) => MemberDetailScreen(
                member: member,
                groupName: groupName,
              ),
            );
          case '/notices':
            final groupNo = args?['groupNo'] as int?;
            return MaterialPageRoute(
              builder: (_) => NoticeBoardScreen(groupNo: groupNo),
            );
          default:
            return null;
        }
      },
    );
  }
}
