import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_community_service_system/main.dart';
import 'package:smart_community_service_system/screens/admin_dashboard_screen.dart';
import 'package:smart_community_service_system/screens/complaint_form_screen.dart';
import 'package:smart_community_service_system/screens/home_screen.dart';
import 'package:smart_community_service_system/screens/notifications_screen.dart';

void main() {
  testWidgets('shows the login screen when no session is loaded', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(
      find.text('New to the community? Create an account'),
      findsOneWidget,
    );
  });

  testWidgets('renders compact navigation on a narrow complaint form', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(899, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: ComplaintFormScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Report a community problem'), findsOneWidget);
    expect(find.text('What happens next?'), findsOneWidget);
    expect(find.byTooltip('Navigation'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('uses thumb-friendly bottom navigation on mobile home', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: HomeScreen(user: {'role': 'user'})),
    );
    await tester.pump();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Report'), findsOneWidget);
    expect(find.text('Track'), findsOneWidget);
    expect(find.byTooltip('Navigation'), findsNothing);

    await tester.tap(find.text('Track'));
    await tester.pumpAndSettle();
    expect(find.text('Track your reports'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Report'));
    await tester.pump();
    expect(find.text('Report a community problem'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('keeps the navigation visible on a wide complaint form', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: ComplaintFormScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Report a Problem'), findsOneWidget);
    expect(find.text('Track Reports'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps the community app bar when opening the report form', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: HomeScreen(user: {'role': 'user'})),
    );
    await tester.pump();

    await tester.tap(find.text('Report a Problem'));
    await tester.pump();

    expect(find.text('Smart Community'), findsOneWidget);
    expect(find.text('Report a community problem'), findsOneWidget);
    expect(find.text('Submit a complaint'), findsNothing);
    expect(find.byType(AnimatedSwitcher), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Report a Problem'));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(milliseconds: 350));
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Home'));
    await tester.pump();
    await tester.tap(find.text('Report a Problem'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('keeps the community app bar when opening notifications', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: HomeScreen(user: {'role': 'user'})),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Notifications'));
    await tester.pump();

    expect(find.text('Smart Community'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.byTooltip('Refresh reports'), findsOneWidget);
    expect(find.byTooltip('Log out'), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.byType(NotificationsScreen), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 350));
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Notifications'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Community services, made simpler'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('keeps the community app bar when opening admin dashboard', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: HomeScreen(user: {'role': 'admin'})),
    );
    await tester.pump();

    await tester.tap(find.text('Admin Dashboard'));
    await tester.pump();

    expect(find.text('Smart Community'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Resident reports'), findsOneWidget);
    expect(find.byTooltip('Refresh dashboard'), findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 350));
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Home'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Community services, made simpler'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('blocks a resident from the admin dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: AdminDashboardScreen(user: {'role': 'user'})),
    );

    expect(find.textContaining('Access denied'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
