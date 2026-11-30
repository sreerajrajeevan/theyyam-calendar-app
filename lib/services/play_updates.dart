import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../i18n.dart';

const _updates = MethodChannel('theyyam_calendar/play_updates');

Future<void> checkForPlayUpdate(S strings) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

  try {
    await _updates.invokeMethod<void>('check', {
      'ready': strings.updateReady,
      'restart': strings.restart,
      'later': strings.later,
    });
  } on PlatformException {
    // Checking for a Play update must never interrupt the calendar.
  } on MissingPluginException {
    // The calendar can run without a native update service.
  }
}
