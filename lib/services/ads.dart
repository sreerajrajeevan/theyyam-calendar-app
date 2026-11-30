import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class CalendarAds {
  CalendarAds._();

  static const _playBuild = bool.fromEnvironment('TC_PLAY_BUILD');
  static const _productionUnit = String.fromEnvironment('TC_ADMOB_BANNER_ID');
  static const bannerUnit = _playBuild
      ? _productionUnit
      : 'ca-app-pub-3940256099942544/9214589741';

  static bool get enabled =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      bannerUnit.isNotEmpty;

  static final canRequest = ValueNotifier(false);
  static final privacyOptionsRequired = ValueNotifier(false);
  static Future<void>? _consent;
  static Future<InitializationStatus>? _initialization;

  static Future<void> gatherConsent() async {
    if (!enabled) return;
    await (_consent ??= _gatherConsent());
  }

  static Future<void> _gatherConsent() async {
    final refreshed = Completer<bool>();
    try {
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () => refreshed.complete(true),
        (_) => refreshed.complete(false),
      );
      if (await refreshed.future) {
        await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
      }
      await _updatePrivacyState();
    } catch (error) {
      debugPrint('Could not initialize ad consent: $error');
    }
  }

  static Future<void> showPrivacyOptions() async {
    canRequest.value = false;
    try {
      await ConsentForm.showPrivacyOptionsForm((_) {});
      await _updatePrivacyState();
    } catch (error) {
      debugPrint('Could not update ad privacy options: $error');
    }
  }

  static Future<void> _updatePrivacyState() async {
    final consent = ConsentInformation.instance;
    privacyOptionsRequired.value =
        await consent.getPrivacyOptionsRequirementStatus() ==
        PrivacyOptionsRequirementStatus.required;
    canRequest.value = await consent.canRequestAds();
  }

  static Future<InitializationStatus> initialize() =>
      _initialization ??= _initialize();

  static Future<InitializationStatus> _initialize() async {
    await MobileAds.instance.updateRequestConfiguration(
      RequestConfiguration(maxAdContentRating: MaxAdContentRating.pg),
    );
    return MobileAds.instance.initialize();
  }
}
