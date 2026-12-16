import 'package:flutter_test/flutter_test.dart';
import 'package:starter/main.dart';
import 'package:starter/widgets/ad_policy.dart';

void main() {
  test('test inventory and cap', () {
    expect(AdPolicy.interstitial, startsWith('ca-app-pub-3940256099942544/'));
    expect(AdPolicy.banner, startsWith('ca-app-pub-3940256099942544/'));
    expect(AdPolicy().eligible(3, const Duration(seconds: 119)), false);
    expect(AdPolicy().eligible(3, const Duration(seconds: 120)), true);
  });
  for (final lang in ['en', 'tr']) {
    testWidgets('Flow $lang', (t) async {
      await t.pumpWidget(StarterApp(language: lang));
      await t.pumpAndSettle();
      await t.tap(
        find.text(lang == 'tr' ? 'Ayarlar' : 'Settings'),
        warnIfMissed: false,
      );
      await t.pumpAndSettle();
      expect(find.text(lang == 'tr' ? 'Tamam' : 'Done'), findsOneWidget);
      await t.tap(find.text(lang == 'tr' ? 'Tamam' : 'Done'));
      await t.pumpAndSettle();
      expect(find.text(appName), findsOneWidget);
    });
  }
}
