import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_one/widgets/ad_policy.dart';
import 'package:muslim_one/widgets/banner_ad_widget.dart';

void main() {
  testWidgets('Consent gate, zero-height failure, backoff and hidden route cancellation', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    const channel = MethodChannel('plugins.flutter.io/google_mobile_ads');
    var attempts = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'AdSize#getLargeAnchoredAdaptiveBannerAdSize') {
        attempts++;
        throw PlatformException(code: 'unavailable');
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      ads.enabled.value = false;
    });
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: nav,
        home: const Scaffold(bottomNavigationBar: BannerAdWidget()),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(attempts, 0);
    ads.enabled.value = true;
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(attempts, 1);
    expect(tester.getSize(find.byType(BannerAdWidget)).height, 0);
    await tester.pump(const Duration(seconds: 29));
    expect(attempts, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(attempts, 2);
    nav.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Scaffold()),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(minutes: 2));
    expect(attempts, 2);
  });
}
