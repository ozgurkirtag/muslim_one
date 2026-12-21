// ignore_for_file: implementation_imports
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:google_mobile_ads/src/ad_instance_manager.dart'
    show instanceManager;
import 'package:google_mobile_ads/src/ump/user_messaging_codec.dart';
import 'package:muslim_one/widgets/ad_policy.dart';

void main() {
  testWidgets(
    'UMP gates initialization and revocation blocks future requests',
    (t) async {
      final channel = MethodChannel(
        'plugins.flutter.io/google_mobile_ads/ump',
        StandardMethodCodec(UserMessagingCodec()),
      );
      final m = t.binding.defaultBinaryMessenger;
      var allow = false;
      final events = <String>[];
      m.setMockMethodCallHandler(channel, (call) async {
        events.add(call.method);
        if (call.method.endsWith('canRequestAds')) return allow;
        if (call.method.endsWith('getPrivacyOptionsRequirementStatus')) {
          return 1;
        }
        return null;
      });
      m.setMockMethodCallHandler(instanceManager.channel, (call) async {
        events.add(call.method);
        if (call.method == 'MobileAds#initialize') {
          return InitializationStatus(<String, AdapterStatus>{});
        }
        return null;
      });
      addTearDown(() {
        m.setMockMethodCallHandler(channel, null);
        m.setMockMethodCallHandler(instanceManager.channel, null);
      });
      final current = AdSession();
      await current.initialize();
      await t.pump();
      expect(
        events,
        containsAllInOrder([
          'ConsentInformation#requestConsentInfoUpdate',
          'UserMessagingPlatform#loadAndShowConsentFormIfRequired',
          'ConsentInformation#canRequestAds',
        ]),
      );
      expect(current.privacyRequired.value, true);
      expect(current.enabled.value, false);
      expect(events, isNot(contains('MobileAds#initialize')));
      allow = true;
      await current.privacy();
      await t.pump();
      expect(current.enabled.value, true);
      expect(
        events,
        containsAllInOrder([
          'UserMessagingPlatform#showPrivacyOptionsForm',
          'ConsentInformation#canRequestAds',
          'MobileAds#initialize',
        ]),
      );
      allow = false;
      await current.privacy();
      await t.pump();
      expect(current.enabled.value, false);
      await current.enterSection();
      expect(current.gate.visits, 0);
    },
  );
}
