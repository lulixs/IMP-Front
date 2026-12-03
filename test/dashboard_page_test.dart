import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:imp_app/api/api_client.dart';
import 'package:imp_app/api/auth_api.dart';
import 'package:imp_app/screens/dashboard/category_card.dart';
import 'package:imp_app/screens/dashboard/dashboard_page.dart';
import 'package:imp_app/session.dart';
import 'package:imp_app/startup.dart';
import 'package:imp_app/theme.dart';

// One category, in the shape from IMP-Back's docs/api/dashboard.md.
const dashboardJson =
    '{"alertThresholdDays":180,"categories":[{"id":1,"name":"Coats","symbol":null,"full":3,"half":2,"empty":1,"storedTooLong":2}]}';

void main() {
  // ApiClient reads tokens from locked storage, which tests don't have. This swaps in an empty stand-in.
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  // Some tests fail the load on purpose. This keeps DashboardPage's debugPrint of
  // the error out of the test output. Flutter requires debugPrint to be put back
  // before each test ends, so it is restored here rather than in tearDown.
  Future<void> withoutDebugPrint(Future<void> Function() body) async {
    final original = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {};
    try {
      await body();
    } finally {
      debugPrint = original;
    }
  }

  // Shows the dashboard with a fake http client, so no backend is needed.
  Future<void> showPage(
    WidgetTester tester,
    http.Client client, {
    double textScale = 1,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: DashboardPage(
          api: ApiClient(client: client),
          session: Session(employeeId: 1, employeeName: 'Dan Finkle', auth: AuthApi(ApiClient(client: client))),
        ),
      ),
    );
  }

  testWidgets('Shows a spinner, then one card per category', (tester) async {
    await showPage(
      tester,
      MockClient((request) async => http.Response(dashboardJson, 200)),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(CategoryCard), findsOneWidget);
    expect(find.text('Coats'), findsOneWidget);
  });

  testWidgets('Shows the error and Try again when the server fails', (
    tester,
  ) async {
    await withoutDebugPrint(() async {
      await showPage(
        tester,
        MockClient((request) async => http.Response('', 500)),
      );
      await tester.pumpAndSettle();

      expect(find.text("Couldn't load the dashboard"), findsOneWidget);
      expect(find.textContaining('error 500'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });
  });

  testWidgets('Try again loads the dashboard after a failure', (tester) async {
    await withoutDebugPrint(() async {
      var calls = 0;
      await showPage(
        tester,
        MockClient((request) async {
          calls++;
          return calls == 1
              ? http.Response('', 500)
              : http.Response(dashboardJson, 200);
        }),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(find.byType(CategoryCard), findsOneWidget);
    });
  });

  testWidgets('Data in the wrong shape shows an error instead of crashing', (
    tester,
  ) async {
    await withoutDebugPrint(() async {
      await showPage(
        tester,
        MockClient((request) async => http.Response('{"categories": "oops"}', 200)),
      );
      await tester.pumpAndSettle();

      expect(find.text("Couldn't load the dashboard"), findsOneWidget);
      expect(find.text('The dashboard data could not be read.'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });
  });

  testWidgets(
    'A larger system text size makes the card taller instead of overflowing',
    (tester) async {
      await showPage(
        tester,
        MockClient((request) async => http.Response(dashboardJson, 200)),
        textScale: 1.5,
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(CategoryCard), findsOneWidget);
    },
  );

  group('Reloading (bug #9)', () {
    // Coats with 6 boxes, then with 2 after some were deleted
    const sixBoxes = dashboardJson;
    const twoBoxes =
        '{"alertThresholdDays":180,"categories":[{"id":1,"name":"Coats","symbol":null,"full":1,"half":1,"empty":0,"storedTooLong":0}]}';

    // A fake server whose answer the test can change, counting the requests
    late String reply;
    late int status;
    late int calls;
    MockClient server() => MockClient((request) async {
          calls++;
          return http.Response(status == 200 ? reply : '{"error":"The server is busy."}', status);
        });

    setUp(() {
      reply = sixBoxes;
      status = 200;
      calls = 0;
    });

    // The dashboard with the app's routeObserver registered, like main.dart, and a button that opens another screen
    Future<void> showWithNavigation(WidgetTester tester) async {
      final client = server();
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          navigatorObservers: [routeObserver],
          home: DashboardPage(
            api: ApiClient(client: client),
            session: Session(employeeId: 1, employeeName: 'Dan Finkle', auth: AuthApi(ApiClient(client: client))),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> pullDown(WidgetTester tester) async {
      await tester.fling(find.byType(CategoryCard), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
    }

    testWidgets('Coming back from another screen loads the counts again', (tester) async {
      await showWithNavigation(tester);
      expect(find.text('6 racked boxes in 1 category.'), findsOneWidget);

      // Open a screen on top (like Scan, then a box), change the data, and come back
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('Box page'))));
      await tester.pumpAndSettle();
      reply = twoBoxes;
      navigator.pop();
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(find.text('2 racked boxes in 1 category.'), findsOneWidget);
    });

    testWidgets('Pulling down loads the counts again', (tester) async {
      await showWithNavigation(tester);
      reply = twoBoxes; // changed on another tablet

      await pullDown(tester);

      expect(calls, 2);
      expect(find.text('2 racked boxes in 1 category.'), findsOneWidget);
    });

    testWidgets('A failed reload keeps the numbers on screen and shows the server\'s sentence', (tester) async {
      await withoutDebugPrint(() async {
        await showWithNavigation(tester);
        status = 503;

        await pullDown(tester);

        expect(calls, 2);
        expect(find.text('6 racked boxes in 1 category.'), findsOneWidget, reason: 'the old numbers stay');
        expect(find.text("Couldn't load the dashboard"), findsNothing, reason: 'no error page over the numbers');
        expect(find.text('The server is busy.'), findsOneWidget);
      });
    });

    testWidgets('The numbers stay on screen while a reload is out', (tester) async {
      // The first answer comes right away. The second waits until the test opens the gate.
      final gate = Completer<void>();
      var requests = 0;
      final client = MockClient((request) async {
        requests++;
        if (requests == 1) return http.Response(sixBoxes, 200);
        await gate.future;
        return http.Response(twoBoxes, 200);
      });
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: DashboardPage(
            api: ApiClient(client: client),
            session: Session(employeeId: 1, employeeName: 'Dan Finkle', auth: AuthApi(ApiClient(client: client))),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.fling(find.byType(CategoryCard), const Offset(0, 400), 1000);
      // Let the pull animation finish and the request go out. It stays unanswered until the gate opens.
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(requests, 2);
      expect(find.byType(RefreshProgressIndicator), findsOneWidget, reason: 'the pull indicator spins');
      expect(find.text('6 racked boxes in 1 category.'), findsOneWidget, reason: 'the old numbers are not cleared');

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('2 racked boxes in 1 category.'), findsOneWidget);
    });

    testWidgets('After the first load failed, coming back tries again', (tester) async {
      await withoutDebugPrint(() async {
        status = 500;
        await showWithNavigation(tester);
        expect(find.text("Couldn't load the dashboard"), findsOneWidget);

        final navigator = tester.state<NavigatorState>(find.byType(Navigator));
        navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('Box page'))));
        await tester.pumpAndSettle();
        status = 200;
        navigator.pop();
        await tester.pumpAndSettle();

        expect(find.text('6 racked boxes in 1 category.'), findsOneWidget);
      });
    });
  });
}
