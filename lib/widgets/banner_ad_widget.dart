import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'ad_policy.dart';

int bannerImpressions = 0, bannerFailures = 0, bannerRequests = 0;

class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget>
    with WidgetsBindingObserver {
  bool _active =
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() => _active = state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_active ||
        ModalRoute.isCurrentOf(context) != true ||
        !TickerMode.valuesOf(context).enabled ||
        MediaQuery.viewInsetsOf(context).bottom > 0 ||
        MediaQuery.sizeOf(context).height < 450) {
      return const SizedBox.shrink();
    }
    final orientation = MediaQuery.orientationOf(context);
    return ValueListenableBuilder(
      valueListenable: ads.enabled,
      builder: (context, allowed, child) {
        if (!allowed) return const SizedBox.shrink();
        return LayoutBuilder(
          builder: (context, box) {
            final width = box.maxWidth.floor();
            if (width < 320) return const SizedBox.shrink();
            return _Slot(width, key: ValueKey((width, orientation)));
          },
        );
      },
    );
  }
}

class _Slot extends StatefulWidget {
  const _Slot(this.width, {super.key});
  final int width;
  @override
  State<_Slot> createState() => _SlotState();
}

class _SlotState extends State<_Slot> {
  BannerAd? _ad;
  bool _loaded = false;
  Timer? _timer;
  int _failures = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 650), _load);
  }

  void _retry() {
    if (!mounted) return;
    _ad?.dispose();
    setState(() {
      _ad = null;
      _loaded = false;
    });
    if (_failures < AdPolicy.retrySeconds.length) {
      _timer = Timer(
        Duration(seconds: AdPolicy.retrySeconds[_failures++]),
        _load,
      );
    }
  }

  Future<void> _load() async {
    try {
      final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(
        widget.width,
      );
      if (!mounted || !ads.enabled.value) return;
      if (size == null || size.height <= 0 || size.width > widget.width) return;
      final ad = BannerAd(
        adUnitId: AdPolicy.banner,
        size: size,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            if (!mounted || ad != _ad) return;
            _failures = 0;
            setState(() => _loaded = true);
          },
          onAdImpression: (_) {
            bannerImpressions++;
          },
          onAdFailedToLoad: (ad, error) {
            if (!mounted || ad != _ad) return;
            debugPrint('Banner: ${error.code}');
            bannerFailures++;
            _retry();
          },
        ),
      );
      _ad = ad;
      bannerRequests++;
      await ad.load();
    } catch (_) {
      if (_timer?.isActive != true) _retry();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!_loaded || ad == null) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      left: false,
      right: false,
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Center(
          heightFactor: 1,
          child: SizedBox(
            width: ad.size.width.toDouble(),
            height: ad.size.height.toDouble(),
            child: AdWidget(ad: ad),
          ),
        ),
      ),
    );
  }
}
