import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdPolicy {
  static const banner = kReleaseMode
      ? 'ca-app-pub-7094485651472008/9126553690'
      : 'ca-app-pub-3940256099942544/9214589741';
  static const interstitial = kReleaseMode
      ? String.fromEnvironment('ADMOB_INTERSTITIAL_ID')
      : 'ca-app-pub-3940256099942544/1033173712';

  static const interval = Duration(seconds: 120);
  static const every = 3;
  static const lifetime = Duration(minutes: 50);
  static const retrySeconds = [30, 60, 120, 300];

  bool eligible(int visit, Duration elapsed) =>
      visit > 0 && visit % every == 0 && elapsed >= interval;
}

final ads = AdSession();

class AdSession {
  final enabled = ValueNotifier(false);
  final privacyRequired = ValueNotifier(false);
  final _clock = Stopwatch()..start();
  final _policy = AdPolicy();
  int _visits = 0;
  int _generation = 0;
  Duration _last = Duration.zero;
  Duration _loaded = Duration.zero;
  InterstitialAd? _ready;
  bool _showing = false;

  Future<void> initialize() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () async {
          try {
            await ConsentForm.loadAndShowConsentFormIfRequired(
              (_) => _refresh(),
            );
          } catch (_) {
            await _refresh();
          }
        },
        (_) => _refresh(),
      );
    } catch (_) {
      enabled.value = false;
    }
  }

  Future<void> _refresh() async {
    try {
      final info = ConsentInformation.instance;
      privacyRequired.value =
          await info.getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
      if (!await info.canRequestAds()) return;
      await MobileAds.instance.initialize();
      enabled.value = true;
    } catch (_) {
      enabled.value = false;
    }
  }

  Future<void> privacy() async {
    enabled.value = false;
    discard();
    try {
      await ConsentForm.showPrivacyOptionsForm((_) => _refresh());
    } catch (_) {
      await _refresh();
    }
  }

  void discard() {
    _generation++;
    _ready?.dispose();
    _ready = null;
  }

  // The only eligible break is explicit completion of settings.
  Future<void> enterSettings() async {
    discard();
    final token = _generation;
    if (!enabled.value ||
        AdPolicy.interstitial.isEmpty ||
        _showing ||
        !_policy.eligible(++_visits, _clock.elapsed - _last)) {
      return;
    }
    try {
      await InterstitialAd.load(
        adUnitId: AdPolicy.interstitial,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            if (token != _generation || !enabled.value) {
              ad.dispose();
              return;
            }
            _ready = ad;
            _loaded = _clock.elapsed;
          },
          onAdFailedToLoad: (error) =>
              debugPrint('Interstitial: ${error.code}'),
        ),
      );
    } catch (_) {
      debugPrint('Interstitial unavailable');
    }
  }

  Future<void> finishSettings(VoidCallback next) async {
    if (_showing) return;
    final ad = _ready;
    _ready = null;
    _generation++;
    if (ad == null ||
        !enabled.value ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
        _clock.elapsed - _loaded >= AdPolicy.lifetime ||
        !_policy.eligible(_visits, _clock.elapsed - _last)) {
      ad?.dispose();
      next();
      return;
    }
    _showing = true;
    var finished = false;
    void finish() {
      if (finished) return;
      finished = true;
      _last = _clock.elapsed;
      _showing = false;
      ad.dispose();
      next();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (_) => finish(),
      onAdFailedToShowFullScreenContent: (_, error) => finish(),
    );
    try {
      await ad.show();
    } catch (_) {
      finish();
    }
  }
}
