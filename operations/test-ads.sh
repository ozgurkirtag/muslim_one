#!/usr/bin/env bash
set -euo pipefail
# Disposable CI workspace. Only Google's Android sample application and sample units.
sed -i 's/ca-app-pub-7094485651472008~4134649682/ca-app-pub-3940256099942544~3347511713/' android/app/src/main/AndroidManifest.xml
sed -i 's@ca-app-pub-7094485651472008/9126553690@ca-app-pub-3940256099942544/9214589741@g;s@ca-app-pub-7094485651472008/6250727190@ca-app-pub-3940256099942544/1033173712@g' lib/widgets/ad_policy.dart
if grep -R '7094485651472008' lib android/app/src/main/AndroidManifest.xml; then exit 1; fi
sed -i '/setState(() => _loaded = true);/a\            debugPrint("QA_SAMPLE_BANNER: ${ad.adUnitId}");' lib/widgets/banner_ad_widget.dart
sed -i '/void _event(String value) {/a\    debugPrint("QA_SAMPLE_EVENT: $value");' lib/widgets/ad_policy.dart
cat >lib/sample_preview.dart <<'DART'
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'widgets/ad_policy.dart';
import 'screens/home/home_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'widgets/banner_ad_widget.dart';
Future<void> main()async{
  WidgetsFlutterBinding.ensureInitialized();
  if(AdPolicy.banner!='ca-app-pub-3940256099942544/9214589741'||AdPolicy.interstitial!='ca-app-pub-3940256099942544/1033173712')throw StateError('Sample units required');
  final nav=GlobalKey<NavigatorState>();
  runApp(MaterialApp(navigatorKey:nav,navigatorObservers:[bannerRoutes],builder:(c,w)=>BannerFrame(child:w!),home:const HomeScreen()));
  await MobileAds.instance.initialize();
  // Synthetic allowed consent in the sample harness only. No production UMP account.
  ads.enabled.value=true;
  await Future<void>.delayed(const Duration(seconds:35));
  for(int i=0;i<3;i++){
    if(i==2)await Future<void>.delayed(const Duration(seconds:90));
    final current=nav.currentState!;
    final route=MaterialPageRoute<void>(builder:(_)=>const SettingsScreen());
    await ads.enterSection();
    await ads.finishSection(()=>current.push(route));
    if(i<2){
      await Future<void>.delayed(const Duration(seconds:3));
      current.pop();
      await Future<void>.delayed(const Duration(seconds:2));
    }
  }
}
DART
flutter pub get
flutter build apk --debug --target-platform android-x64 -t lib/sample_preview.dart
# Use the same emulator setup but with Google APIs, networking and no release credentials.
sed '/^adb root/,$d;s/;default;/;google_apis;/' operations/release-device.sh > /tmp/start-emulator
source /tmp/start-emulator
set +x
adb wait-for-device
adb shell input keyevent 82
adb logcat -c
adb install build/app/outputs/flutter-apk/app-debug.apk
adb shell am start -W -n com.kirtagapps.muslimone/.MainActivity
sleep 33
adb exec-out screencap -p > evidence/home.png
sleep 135
adb exec-out screencap -p > evidence/settings-break.png
adb logcat -d > /tmp/log
grep -E 'QA_SAMPLE|Banner: |E flutter|FATAL EXCEPTION' /tmp/log |cut -c1-185|tail -26 || true
grep -q 'QA_SAMPLE_BANNER: ca-app-pub-3940256099942544/9214589741' /tmp/log
grep -q 'QA_SAMPLE_EVENT: Shown' /tmp/log
