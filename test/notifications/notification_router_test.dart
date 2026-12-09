import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodorder/app/route_args.dart';
import 'package:foodorder/app/routes.dart';
import 'package:foodorder/features/notifications/notification_router.dart';

Widget app() => MaterialApp(
      navigatorKey: rootNavigatorKey,
      home: const Text('home'),
      onGenerateRoute: (s) => MaterialPageRoute(
        builder: (_) => Text('tracking ${(s.arguments as OrderArgs).orderId}'),
        settings: s,
      ),
    );

Map<String, dynamic> push(String orderId, String uid) =>
    {'type': 'order_status', 'orderId': orderId, 'status': 'preparing', 'uid': uid};

void main() {
  final router = NotificationRouter.instance;
  final shell = Object();
  tearDown(() => router.detachShell(shell));

  testWidgets('a tap before the shell is ready waits, then opens the order', (tester) async {
    await tester.pumpWidget(app());
    router.handle(push('o1', 'u1')); // cold start: no shell yet
    await tester.pumpAndSettle();
    expect(find.text('tracking o1'), findsNothing);
    router.attachShell(shell, 'u1');
    await tester.pumpAndSettle();
    expect(find.text('tracking o1'), findsOneWidget);
  });

  testWidgets('with the shell on screen, a tap opens the order at once', (tester) async {
    await tester.pumpWidget(app());
    router.attachShell(shell, 'u1');
    router.handle(push('o2', 'u1'));
    await tester.pumpAndSettle();
    expect(find.text('tracking o2'), findsOneWidget);
  });

  testWidgets("another user's notification is dropped", (tester) async {
    await tester.pumpWidget(app());
    router.handle(push('o3', 'u1'));
    router.attachShell(shell, 'u2');
    await tester.pumpAndSettle();
    expect(find.text('tracking o3'), findsNothing);
    router.attachShell(shell, 'u1'); // dropped for good, not kept for later
    await tester.pumpAndSettle();
    expect(find.text('tracking o3'), findsNothing);
  });

  testWidgets('a shell attached before the profile loaded opens the order once the uid arrives', (tester) async {
    await tester.pumpWidget(app());
    router.attachShell(shell, null); // just signed in, profile loading
    router.handle(push('o5', 'u1'));
    await tester.pumpAndSettle();
    expect(find.text('tracking o5'), findsNothing);
    router.attachShell(shell, 'u1');
    await tester.pumpAndSettle();
    expect(find.text('tracking o5'), findsOneWidget);
  });

  testWidgets('an old shell going away does not detach the new one', (tester) async {
    await tester.pumpWidget(app());
    final oldShell = Object();
    router.attachShell(oldShell, 'u1');
    router.attachShell(shell, 'u1');
    router.detachShell(oldShell);
    router.handle(push('o6', 'u1'));
    await tester.pumpAndSettle();
    expect(find.text('tracking o6'), findsOneWidget);
  });

  testWidgets('unknown push types are ignored', (tester) async {
    await tester.pumpWidget(app());
    router.attachShell(shell, 'u1');
    router.handle({'type': 'promo', 'orderId': 'o4'});
    await tester.pumpAndSettle();
    expect(find.text('tracking o4'), findsNothing);
  });
}
