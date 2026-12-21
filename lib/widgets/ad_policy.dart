import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdPolicy {
  static const banner = kReleaseMode
      ? 'ca-app-pub-7094485651472008/9126553690'
      : 'ca-app-pub-3940256099942544/9214589741';
  static const interstitial = kReleaseMode
      ? 'ca-app-pub-7094485651472008/6250727190'
      : 'ca-app-pub-3940256099942544/1033173712';

  static const interval = Duration(seconds: 120);
  static const every = 3;
  static const lifetime = Duration(minutes: 50);
  static const retrySeconds = [30, 60, 120, 300];

  bool eligible(int visit, Duration elapsed) =>
      visit > 0 && visit % every == 0 && elapsed >= interval;
}

// Keep earned visits if the cap, Back or a slow network blocked the break.
class SectionGate {
  int visits = 0;
  void enter() {
    if (visits < AdPolicy.every) visits++;
  }

  bool due(Duration elapsed) => AdPolicy().eligible(visits, elapsed);
  void shown() => visits = 0;
}

final ads = AdSession();

class AdSession {
  final enabled = ValueNotifier(false);
  final privacyRequired = ValueNotifier(false);
  AdSession() : _clock = Stopwatch()..start(), _load = InterstitialAd.load;

  @visibleForTesting
  AdSession.testing(this._clock, this._load);
  final Stopwatch _clock;
  final Future<void> Function({
    required String adUnitId,
    required AdRequest request,
    required InterstitialAdLoadCallback adLoadCallback,
  })
  _load;
  final gate = SectionGate();
  final events = <String>[];
  bool _loading = false;
  Duration _retryAt = Duration.zero;
  int _failures = 0;
  void _event(String value) {
    if (events.length >= 24) events.removeAt(0);
    events.add('+${_clock.elapsed.inSeconds}s · $value');
  }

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
      discard();
    }
  }

  Future<void> _refresh() async {
    try {
      final info = ConsentInformation.instance;
      privacyRequired.value =
          await info.getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
      if (!await info.canRequestAds()) {
        _event('UMP · blocked');
        enabled.value = false;
        discard();
        return;
      }
      _event('UMP · ready');
      await MobileAds.instance.initialize();
      enabled.value = true;
    } catch (_) {
      enabled.value = false;
      discard();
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
    _loading = false;
    _generation++;
    _ready?.dispose();
    _ready = null;
  }

  // Only a foreground, user-initiated section change can show an ad.
  // Loading never owns the navigation callback, even if the request is late.
  void transition(BuildContext context, VoidCallback proceed) {
    if (_showing ||
        !context.mounted ||
        ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    if (!enabled.value ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      proceed();
      return;
    }
    unawaited(enterSection());
    unawaited(
      finishSection(() {
        if (context.mounted && ModalRoute.isCurrentOf(context) == true) {
          proceed();
        }
      }),
    );
  }

  Future<void> enterSection() async {
    if (!enabled.value || _showing) {
      _event('SDK / UMP · unavailable');
      return;
    }
    gate.enter();
    _event('Sections ${gate.visits}/3');
    if (gate.visits < 2) {
      _event('Visit or time limit');
      return;
    }
    if (_ready != null && _clock.elapsed - _loaded >= AdPolicy.lifetime) {
      discard();
    }
    if (_ready != null || _loading || _clock.elapsed < _retryAt) return;
    final token = ++_generation;
    _loading = true;
    _event('Request');
    void failed(String reason) {
      if (token != _generation) return;
      _loading = false;
      _event(reason);
      _retryAt =
          _clock.elapsed + Duration(seconds: AdPolicy.retrySeconds[_failures]);
      if (_failures < AdPolicy.retrySeconds.length - 1) _failures++;
    }

    try {
      await _load(
        adUnitId: AdPolicy.interstitial,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            if (token != _generation || !enabled.value) {
              ad.dispose();
              return;
            }
            _loading = false;
            _failures = 0;
            _event('Loaded');
            _ready = ad;
            _loaded = _clock.elapsed;
          },
          onAdFailedToLoad: (error) => failed(
            error.code == 3 && error.domain == 'com.google.android.gms.ads'
                ? 'No fill (3)'
                : 'Load error ${error.code}',
          ),
        ),
      );
    } catch (_) {
      failed('Load exception');
    }
  }

  Future<void> finishSection(VoidCallback next) async {
    if (_showing) return;
    final ad = _ready;
    if (ad == null || !gate.due(_clock.elapsed - _last)) {
      _event('Done · not ready');
      next();
      return;
    }
    _ready = null;
    _generation++;
    if (!enabled.value ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
        _clock.elapsed - _loaded >= AdPolicy.lifetime ||
        !gate.due(_clock.elapsed - _last)) {
      ad.dispose();
      next();
      return;
    }
    _showing = true;
    var finished = false;
    var displayed = false;
    void finish() {
      if (finished) return;
      finished = true;
      if (displayed) {
        _last = _clock.elapsed;
        gate.shown();
      } else {
        _retryAt = _clock.elapsed + const Duration(seconds: 30);
      }
      _showing = false;
      ad.dispose();
      next();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        displayed = true;
        _event('Shown');
      },
      onAdImpression: (_) {
        _event('Impression');
        displayed = true;
      },
      onAdDismissedFullScreenContent: (_) {
        displayed = true;
        finish();
      },
      onAdFailedToShowFullScreenContent: (_, error) {
        _event('Show error ${error.code}');
        finish();
      },
    );
    try {
      await ad.show();
    } catch (_) {
      finish();
    }
  }
}
