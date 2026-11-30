import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../services/ads.dart';

class FeedBanner extends StatelessWidget {
  const FeedBanner({super.key});

  @override
  Widget build(BuildContext context) {
    if (!CalendarAds.enabled) return const SizedBox.shrink();

    return ValueListenableBuilder<bool>(
      valueListenable: CalendarAds.canRequest,
      builder: (context, allowed, _) {
        if (!allowed) return const SizedBox.shrink();
        return LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - 32).floor();
            if (width < 120) return const SizedBox.shrink();

            return _AdaptiveBanner(
              key: ValueKey((width, MediaQuery.orientationOf(context))),
              width: width,
            );
          },
        );
      },
    );
  }
}

class _AdaptiveBanner extends StatefulWidget {
  const _AdaptiveBanner({super.key, required this.width});

  final int width;

  @override
  State<_AdaptiveBanner> createState() => _AdaptiveBannerState();
}

class _AdaptiveBannerState extends State<_AdaptiveBanner> {
  BannerAd? _ad;
  AdSize? _loadedSize;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      await CalendarAds.initialize();
      if (!mounted) return;
      final ad = BannerAd(
        adUnitId: CalendarAds.bannerUnit,
        size: AdSize.getInlineAdaptiveBannerAdSize(widget.width, 60),
        request: const AdRequest(nonPersonalizedAds: true),
        listener: BannerAdListener(
          onAdLoaded: (ad) async {
            try {
              final size = await (ad as BannerAd).getPlatformAdSize();
              if (mounted && identical(_ad, ad)) {
                setState(() => _loadedSize = size);
              }
            } catch (error) {
              debugPrint('Could not measure the feed banner: $error');
            }
          },
          onAdFailedToLoad: (ad, _) {
            if (identical(_ad, ad)) {
              _ad = null;
              if (mounted && _loadedSize != null) {
                setState(() => _loadedSize = null);
              }
              unawaited(ad.dispose());
            }
          },
        ),
      );
      _ad = ad;
      await ad.load();
    } catch (error) {
      final ad = _ad;
      _ad = null;
      if (ad != null) unawaited(ad.dispose());
      if (mounted && _loadedSize != null) setState(() => _loadedSize = null);
      debugPrint('Could not load the feed banner: $error');
    }
  }

  @override
  void dispose() {
    final ad = _ad;
    _ad = null;
    if (ad != null) unawaited(ad.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    final size = _loadedSize;
    if (ad == null || size == null || size.height == 0) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: SizedBox(
          width: size.width.toDouble(),
          height: size.height.toDouble(),
          child: AdWidget(ad: ad),
        ),
      ),
    );
  }
}
