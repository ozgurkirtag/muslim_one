import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ad_instance_manager.dart'
    show instanceManager;
import 'package:muslim_one/widgets/ad_policy.dart';
import 'package:muslim_one/widgets/banner_ad_widget.dart';

void main() {
  for (final width in [320, 412, 680]) {
    testWidgets('Stable adaptive test slot on $width with no overlap', (
      t,
    ) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = Size(width.toDouble(), 700);
      addTearDown(t.view.reset);
      final messenger = t.binding.defaultBinaryMessenger;
      final loads = <int>[];
      messenger.setMockMethodCallHandler(instanceManager.channel, (call) async {
        if (call.method == 'AdSize#getLargeAnchoredAdaptiveBannerAdSize') {
          return 140;
        }
        if (call.method == 'loadBannerAd') {
          expect(
            call.arguments['adUnitId'],
            'ca-app-pub-3940256099942544/9214589741',
          );
          loads.add(call.arguments['adId'] as int);
        }
        return null;
      });
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
        call,
      ) async {
        if (call.method == 'create') return 0;
        if (call.method == 'resize') return call.arguments;
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(instanceManager.channel, null);
        messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
        ads.enabled.value = false;
      });
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      ads.enabled.value = true;
      final nav = GlobalKey<NavigatorState>();
      await t.pumpWidget(
        MaterialApp(
          navigatorKey: nav,
          navigatorObservers: [bannerRoutes],
          builder: (c, w) => BannerFrame(child: w!),
          home: const Scaffold(body: SizedBox.expand()),
        ),
      );
      await t.pump(const Duration(seconds: 1));
      expect(loads, hasLength(1));
      final before = t.getRect(find.byType(Scaffold));
      final ad = instanceManager.adFor(loads.single) as BannerAd;
      ad.listener.onAdLoaded!(ad);
      await t.pump();
      expect(t.getRect(find.byType(Scaffold)), before);
      final rect = t.getRect(find.byType(AdWidget));
      expect(rect.top - before.bottom, greaterThanOrEqualTo(20));
      expect(rect.width, width.toDouble());
      expect(rect.height, 140);
      expect(rect.bottom, lessThanOrEqualTo(700));
      nav.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => const Scaffold()),
      );
      await t.pumpAndSettle();
      expect(loads, hasLength(1));
      expect(t.getRect(find.byType(AdWidget)), rect);
      await t.pumpWidget(const SizedBox());
    });
  }
}
