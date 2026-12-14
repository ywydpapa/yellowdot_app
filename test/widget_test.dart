import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yellowdot_app/config/app_theme.dart';
import 'package:yellowdot_app/main.dart';
import 'package:yellowdot_app/screens/group_detail_screen.dart';
import 'package:yellowdot_app/screens/home_screen.dart';
import 'package:yellowdot_app/services/api_service.dart';
import 'package:yellowdot_app/services/demo_data.dart';
import 'package:yellowdot_app/widgets/member_avatar.dart';

// Valid 1x1 PNG bytes for testing image rendering
final _testPngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    DemoDataStore.instance.resetForTest();
    ApiService.instance.currentSession = null;
  });

  testWidgets('YellowDotApp routes to LoginScreen when not logged in', (WidgetTester tester) async {
    await tester.pumpWidget(const YellowDotApp());
    await tester.pumpAndSettle();

    expect(find.text('Yellow Dot'), findsOneWidget);
    expect(find.text('로그인'), findsOneWidget);
  });

  testWidgets('MemberAvatar shows Image when photo exists and initial when absent', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              MemberAvatar(
                memberNo: 1,
                name: '김노란',
                photoPath: 'data:image/png;base64,${base64Encode(_testPngBytes)}',
              ),
              const MemberAvatar(
                memberNo: 2,
                name: '박하늘',
                photoPath: null,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(Image), findsOneWidget);
    expect(find.text('김'), findsNothing);
    expect(find.text('박'), findsOneWidget);
  });

  testWidgets('GroupDetailScreen member list displays photo for members with saved photo', (WidgetTester tester) async {
    await ApiService.instance.login(loginId: 'admin', password: '1234', saveAutoLogin: false);
    await DemoDataStore.instance.setMemberPhoto(1, _testPngBytes);

    await tester.pumpWidget(
      const MaterialApp(
        home: GroupDetailScreen(groupNo: 1),
      ),
    );
    await tester.pumpAndSettle();

    // Group 1 has 4 members; memberNo 1 (김노란) has a saved photo, the other 3 show initials
    expect(find.text('김노란'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('김'), findsNothing);
    expect(find.text('박'), findsOneWidget);
  });

  testWidgets('HomeScreen shows user photo in hero card when set and YellowDotLogo when absent', (WidgetTester tester) async {
    await ApiService.instance.login(loginId: 'admin', password: '1234', saveAutoLogin: false);

    // 1. 사진 미지정 상태: AppBar + HeroCard 모두 YellowDotLogo 표시
    await tester.pumpWidget(
      const MaterialApp(
        home: HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('김노란님의 모임 허브'), findsOneWidget);
    expect(find.byType(YellowDotLogo), findsNWidgets(2));

    // 2. 사진 지정 상태: HeroCard에 지정된 사진 표시 (YellowDotLogo는 AppBar 1개만 표시)
    await DemoDataStore.instance.setMemberPhoto(1, _testPngBytes);
    await tester.pumpWidget(
      const MaterialApp(
        key: ValueKey('with-photo'),
        home: HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(YellowDotLogo), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(MemberAvatar),
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );
  });
}
