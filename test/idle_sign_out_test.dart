import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:imp_app/api/token_store.dart';
import 'package:imp_app/idle_sign_out.dart';
import 'package:imp_app/main.dart';
import 'package:imp_app/screens/dashboard/dashboard_page.dart';
import 'package:imp_app/screens/login/employee_login_page.dart';

void main() {
  // testWidgets runs timers on a fake clock that tester.pump moves. DateTime.now doesn't follow it, so each test
  // keeps its own time in [now] and moves both together with [wait].
  late DateTime now;
  setUp(() => now = DateTime(2026, 12, 7, 9));

  /// Moves the clock and the timers forward together, a minute at a time, the way a real tablet would.
  Future<void> wait(WidgetTester tester, Duration duration) async {
    var left = duration;
    while (left > Duration.zero) {
      final step = left < const Duration(minutes: 1) ? left : const Duration(minutes: 1);
      now = now.add(step);
      await tester.pump(step);
      left -= step;
    }
  }

  group('IdleSignOut', () {
    late int signOuts;
    late IdleSignOut idle;

    setUp(() {
      signOuts = 0;
      idle = IdleSignOut(onIdle: () async => signOuts++, now: () => now);
    });
    tearDown(() => idle.stop());

    testWidgets('Signs out once the time runs out with no touch, and only once', (tester) async {
      idle.start();

      await wait(tester, const Duration(minutes: 4, seconds: 59));
      expect(signOuts, 0);
      await wait(tester, const Duration(seconds: 1));
      expect(signOuts, 1);
      expect(idle.running, isFalse);

      await wait(tester, const Duration(minutes: 10));
      expect(signOuts, 1);
    });

    testWidgets('A touch starts the time over', (tester) async {
      idle.start();

      await wait(tester, const Duration(minutes: 4));
      idle.touched();
      await wait(tester, const Duration(minutes: 4));
      expect(signOuts, 0, reason: 'only 4 minutes since the touch');
      await wait(tester, const Duration(minutes: 1));
      expect(signOuts, 1);
    });

    testWidgets('Coming back after the screen was off signs out at once if the time ran out meanwhile', (tester) async {
      idle.start();

      // The screen is off: the clock moves on, but the tablet's timers don't run.
      now = now.add(const Duration(minutes: 30));
      expect(signOuts, 0);
      idle.check();

      expect(signOuts, 1);
    });

    testWidgets('Coming back before the time ran out keeps the employee signed in', (tester) async {
      idle.start();

      now = now.add(const Duration(minutes: 2));
      idle.check();
      expect(signOuts, 0);
      await wait(tester, const Duration(minutes: 3));
      expect(signOuts, 1, reason: 'still 5 minutes from the start, not from coming back');
    });

    testWidgets('A new time applies at once, counted from the last touch', (tester) async {
      idle.start();
      await wait(tester, const Duration(minutes: 2));

      idle.timeout = const Duration(minutes: 3);
      await wait(tester, const Duration(minutes: 1));

      expect(signOuts, 1);
    });

    testWidgets('A shorter time that has already run out signs out at once', (tester) async {
      idle.start();
      await wait(tester, const Duration(minutes: 4));

      idle.timeout = const Duration(minutes: 1);

      expect(signOuts, 1);
    });

    testWidgets('Stopped, it never signs out', (tester) async {
      idle.start();
      idle.stop();

      await wait(tester, const Duration(minutes: 30));
      idle.check();

      expect(signOuts, 0);
    });
  });

  group('In the app', () {
    late List<String> requests;

    setUp(() {
      requests = [];
      FlutterSecureStorage.setMockInitialValues({
        'deviceToken': 'device-abc',
        'sessionToken': 'session-xyz',
        'employeeId': '4',
        'employeeName': 'Grace Kim',
      });
    });

    /// A fake server where everything works, with the store's idle sign-out set to [idleMinutes].
    MockClient server({int idleMinutes = 2, bool signOutFails = false}) {
      return MockClient((request) async {
        requests.add('${request.method} ${request.url.path}');
        http.Response json(Object body) => http.Response(jsonEncode(body), 200);
        return switch ('${request.method} ${request.url.path}') {
          'GET /api/settings' => json({
              'alertThresholdDays': 180,
              'idleTimeoutMinutes': idleMinutes,
              'sessionTokenHours': 12,
              'deviceTokenDays': 90,
              'defaultTabletTheme': 'rift',
            }),
          'GET /api/preferences' => json({'theme': 'core', 'boxNumberFormat': 'short'}),
          'GET /api/employees/active' => json({
              'employees': [
                {'id': 4, 'name': 'Grace Kim'},
              ],
            }),
          'DELETE /api/sessions/current' when signOutFails =>
            http.Response('{"error": "Can\'t reach the database."}', 503),
          'DELETE /api/master-mode' || 'DELETE /api/sessions/current' => http.Response('', 204),
          _ => json({'alertThresholdDays': 180, 'categories': []}),
        };
      });
    }

    Future<void> start(WidgetTester tester, MockClient client) async {
      await tester.pumpWidget(ImpApp(client: client, now: () => now));
      await tester.pumpAndSettle();
      expect(find.byType(DashboardPage), findsOneWidget);
    }

    testWidgets("After the store's idle time with no touch, signs out on the server and opens the PIN screen",
        (tester) async {
      await start(tester, server());
      expect(requests, contains('GET /api/settings'));

      await wait(tester, const Duration(minutes: 2));
      await tester.pumpAndSettle();

      expect(requests, contains('DELETE /api/sessions/current'));
      expect(find.byType(EmployeeLoginPage), findsOneWidget);
      expect(find.byType(DashboardPage), findsNothing);
      expect(await TokenStore().readSessionToken(), isNull);
    });

    testWidgets('Touching the screen keeps the employee signed in', (tester) async {
      await start(tester, server());

      await wait(tester, const Duration(seconds: 90));
      await tester.tapAt(const Offset(400, 300));
      await wait(tester, const Duration(seconds: 90));
      await tester.pumpAndSettle();

      expect(find.byType(DashboardPage), findsOneWidget);
      expect(requests, isNot(contains('DELETE /api/sessions/current')));

      await wait(tester, const Duration(seconds: 30));
      await tester.pumpAndSettle();
      expect(find.byType(EmployeeLoginPage), findsOneWidget);
    });

    // The card's definition of done: idle sign-out set to 1 minute, the last touch 2 minutes ago, then the app comes
    // back to the foreground.
    testWidgets('With a 1-minute setting and the last touch 2 minutes ago, coming back to the app signs out',
        (tester) async {
      await start(tester, server(idleMinutes: 1));
      await tester.tapAt(const Offset(400, 300)); // the last touch

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = now.add(const Duration(minutes: 2)); // the screen was off, so the tablet's timers didn't run
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(requests, contains('DELETE /api/sessions/current'));
      expect(find.byType(EmployeeLoginPage), findsOneWidget);
      expect(find.byType(DashboardPage), findsNothing);
      expect(IdleSignOut.instance!.running, isFalse, reason: 'nobody is signed in now');
    });

    testWidgets('Coming back before the idle time ran out keeps the employee signed in', (tester) async {
      await start(tester, server(idleMinutes: 5));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = now.add(const Duration(minutes: 2));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.byType(DashboardPage), findsOneWidget);
      expect(requests, isNot(contains('DELETE /api/sessions/current')));
      expect(IdleSignOut.instance!.running, isTrue);
    });

    testWidgets('No timer runs while no one is signed in', (tester) async {
      FlutterSecureStorage.setMockInitialValues({'deviceToken': 'device-abc'});
      await tester.pumpWidget(ImpApp(client: server(), now: () => now));
      await tester.pumpAndSettle();

      expect(find.byType(EmployeeLoginPage), findsOneWidget);
      expect(IdleSignOut.instance!.running, isFalse);
    });

    testWidgets('Switch user stops the timer', (tester) async {
      await start(tester, server());
      expect(IdleSignOut.instance!.running, isTrue);

      await tester.tap(find.text('Switch user'));
      await tester.pumpAndSettle();

      expect(find.byType(EmployeeLoginPage), findsOneWidget);
      expect(IdleSignOut.instance!.running, isFalse);
    });

    testWidgets("If the server can't be reached, the tablet still forgets the session and opens the PIN screen",
        (tester) async {
      await start(tester, server(signOutFails: true));

      await wait(tester, const Duration(minutes: 2));
      await tester.pumpAndSettle();

      expect(find.byType(EmployeeLoginPage), findsOneWidget);
      expect(await TokenStore().readSessionToken(), isNull);
    });

    testWidgets('With no setting from the server, the time is 5 minutes', (tester) async {
      await start(
        tester,
        MockClient((request) async => switch ('${request.method} ${request.url.path}') {
              'GET /api/settings' => http.Response('{"error": "The server is busy."}', 503),
              'GET /api/employees/active' => http.Response('{"employees": []}', 200),
              'DELETE /api/master-mode' || 'DELETE /api/sessions/current' => http.Response('', 204),
              _ => http.Response('{"alertThresholdDays": 180, "categories": []}', 200),
            }),
      );

      await wait(tester, const Duration(minutes: 4));
      await tester.pumpAndSettle();
      expect(find.byType(DashboardPage), findsOneWidget);

      await wait(tester, const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(find.byType(EmployeeLoginPage), findsOneWidget);
    });
  });
}
