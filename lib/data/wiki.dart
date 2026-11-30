import 'dart:convert';

import 'package:http/http.dart' as http;

const wikiBase = 'https://theyyamwiki.miraheze.org';

String wikiPageUrl(String englishName) =>
    '$wikiBase/wiki/${Uri.encodeComponent(englishName.trim().replaceAll(RegExp(r'\s+'), '_'))}';

/// Finds a photo for a Theyyam on the Theyyam Wiki, the same way the website
/// does (first real image on the wiki page). Results are cached in memory.
class WikiPhotos {
  WikiPhotos._();
  static final instance = WikiPhotos._();

  final Map<String, Future<String?>> _cache = {};

  Future<String?> photoFor(String englishName) {
    final name = englishName.trim();
    if (name.isEmpty) return Future.value(null);
    return _cache.putIfAbsent(name.toLowerCase(), () => _lookup(name));
  }

  Future<String?> _lookup(String name) async {
    final title = name.replaceAll(RegExp(r'\s+'), '_');
    final uri = Uri.parse('$wikiBase/w/api.php').replace(queryParameters: {
      'action': 'query',
      'redirects': '1',
      'format': 'json',
      'origin': '*',
      'titles': title,
      'generator': 'images',
      'gimlimit': '12',
      'prop': 'imageinfo',
      'iiprop': 'url|mime',
      'iiurlwidth': '400',
    });
    try {
      final res = await http.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return null;
      final j = jsonDecode(utf8.decode(res.bodyBytes));
      final pages = (j is Map ? j['query'] : null) is Map ? j['query']['pages'] : null;
      if (pages is! Map) return null;
      final list = pages.values.whereType<Map>().where((p) {
        final ii = p['imageinfo'];
        if (ii is! List || ii.isEmpty) return false;
        final mime = '${ii.first['mime'] ?? ''}';
        final t = '${p['title'] ?? ''}'.toLowerCase();
        return RegExp(r'^image/(jpeg|png|webp)').hasMatch(mime) &&
            !RegExp(r'placeholder|logo|icon|flag|hed|cal-').hasMatch(t);
      }).toList()
        ..sort((a, b) => ((a['index'] ?? 0) as num).compareTo((b['index'] ?? 0) as num));
      if (list.isEmpty) return null;
      final ii = (list.first['imageinfo'] as List).first as Map;
      return '${ii['thumburl'] ?? ii['url']}';
    } catch (_) {
      return null;
    }
  }
}
