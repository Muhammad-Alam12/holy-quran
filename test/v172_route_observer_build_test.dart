import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shia_companion/core/services/ads_service.dart';

/// v1.7.2: the first route is reported while the app is still building
/// (launch, hot restart). Updating the banner host's Obx then threw
/// "setState() or markNeedsBuild() called during build".
void main() {
  testWidgets('first route does not mark the banner host dirty mid-build',
      (tester) async {
    AdsRouteObserver.current.value = null;
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [AdsRouteObserver()],
        initialRoute: '/splash',
        onGenerateRoute: (s) => MaterialPageRoute(
          settings: s,
          builder: (_) => Text('page ${s.name}'),
        ),
        builder: (context, child) => Obx(
          () => Column(
            children: [
              Expanded(child: child!),
              Text('route ${AdsRouteObserver.current.value}'),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('route /splash'), findsOneWidget);

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.pushNamed('/home');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('route /home'), findsOneWidget);

    nav.pop();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('route /splash'), findsOneWidget);
  });
}
