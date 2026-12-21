import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'ad_policy.dart';

// Large anchored adaptive units use up to 20% of the display, capped at
// 150 dp. Keep the reservation and the load guard on the same limit.
int bannerLimit(double height) => (height * .20).ceil().clamp(50, 150);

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
        ModalRoute.isCurrentOf(context) == false ||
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
      if (size == null ||
          size.height <= 0 ||
          size.width > widget.width ||
          size.height > bannerLimit(MediaQuery.sizeOf(context).height)) {
        return;
      }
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
          onAdFailedToLoad: (ad, error) {
            if (!mounted || ad != _ad) return;
            debugPrint('Banner: ${error.code}');
            _retry();
          },
        ),
      );
      _ad = ad;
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
        padding: const EdgeInsets.only(top: 20),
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

/// Keep the ad outside Navigator pages and exported RepaintBoundaries.
final bannerRoutes = BannerRoutes();

class BannerRoutes extends NavigatorObserver {
  final visible = ValueNotifier(true);
  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (topRoute.isCurrent) visible.value = topRoute is PageRoute;
    });
  }
}

class BannerFrame extends StatelessWidget {
  const BannerFrame({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final safeWidth = media.size.width - media.padding.horizontal;
    final eligible =
        safeWidth >= 320 &&
        media.size.height >= 500 &&
        media.viewInsets.bottom == 0;
    // Reserve the adaptive upper bound independently of the SDK load event.
    final height =
        bannerLimit(media.size.height).toDouble() + 24 + media.padding.bottom;
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        children: [
          Expanded(child: child),
          if (eligible)
            ValueListenableBuilder<bool>(
              valueListenable: ads.enabled,
              builder: (context, allowed, _) {
                if (!allowed) return const SizedBox.shrink();
                return SizedBox(
                  height: height,
                  child: ValueListenableBuilder<bool>(
                    valueListenable: bannerRoutes.visible,
                    builder: (context, visible, _) => visible
                        ? const SafeArea(
                            top: false,
                            bottom: false,
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: BannerAdWidget(),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
