import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../data/models.dart';

Future<void> openUrl(String url) async {
  final uri = Uri.parse(url);
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// Opens Google Maps. Uses the festival's own map link when the website has
/// one; otherwise searches for the kavu by name, place and district.
Future<void> openDirections(Festival f) async {
  if (f.mapLink.trim().startsWith('http')) {
    await openUrl(f.mapLink.trim());
    return;
  }
  final q = [f.kavuName.en.isNotEmpty ? f.kavuName.en : f.kavuName.ml, f.place.en, f.district.en, 'Kerala']
      .where((s) => s.trim().isNotEmpty)
      .join(', ');
  await openUrl('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(q)}');
}

Future<void> shareFestival(BuildContext context, Festival f) async {
  final app = AppScope.read(context);
  final s = app.s;
  final lang = app.lang;
  final link = app.data?.kavuLink(f, lang) ?? 'https://www.theyyamcalendar.in';
  final text = [
    '🔥 ${f.kavuName.of(lang)}',
    '📍 ${[f.place.of(lang), f.district.of(lang)].where((e) => e.isNotEmpty).join(', ')}',
    '📅 ${s.range(f.start, f.end)}${f.kollavarsham.of(lang).isNotEmpty ? ' · ${f.kollavarsham.of(lang)}' : ''}',
    if (f.theyyams.isNotEmpty) '🎭 ${f.theyyams.map((t) => t.name.of(lang)).join(', ')}',
    '',
    link,
    '— ${s.appName}',
  ].join('\n');
  final box = context.findRenderObject() as RenderBox?;
  await SharePlus.instance.share(ShareParams(
    text: text,
    subject: f.kavuName.of(lang),
    sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
  ));
}
