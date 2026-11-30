import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'data/models.dart';
import 'theme.dart';

class PhotoCredit {
  final String author;
  final String license;
  final String source;
  const PhotoCredit(this.author, this.license, this.source);
  String get line => '$author · $license';
}

/// Real Theyyam photographs bundled with the app (Wikimedia Commons, free
/// licences). Loaded from assets/photos/photos.json.
class PhotoLibrary {
  PhotoLibrary._();
  static final instance = PhotoLibrary._();

  final Map<String, PhotoCredit> credits = {};
  final Map<String, String> _theyyams = {};
  final List<String> heroes = [];
  final List<String> gallery = [];
  final Set<String> _cutouts = {};
  bool loaded = false;

  Future<void> load() async {
    if (loaded) return;
    try {
      final j = jsonDecode(await rootBundle.loadString('assets/photos/photos.json')) as Map<String, dynamic>;
      (j['credits'] as Map).forEach((k, v) {
        credits['$k'] = PhotoCredit('${v['author']}', '${v['license']}', '${v['source']}');
      });
      (j['theyyams'] as Map).forEach((k, v) => _theyyams['$k'] = '$v');
      heroes.addAll((j['heroes'] as List).map((e) => '$e'));
      gallery.addAll((j['gallery'] as List).map((e) => '$e'));
      _cutouts.addAll(heroes);
    } catch (_) {
      // No photos bundled: the UI falls back to plain dark surfaces.
    }
    loaded = true;
  }

  bool get isEmpty => credits.isEmpty;

  ImageProvider image(String id) => AssetImage('assets/photos/$id.webp');
  ImageProvider? cutout(String id) => _cutouts.contains(id) ? AssetImage('assets/photos/${id}_cut.webp') : null;

  /// Photo of this exact Theyyam, if we have one.
  String? forTheyyamKey(String key) => _theyyams[key];

  /// Photo for a festival: its first Theyyam that has a photo, otherwise a
  /// general Theyyam photograph chosen from the gallery.
  String? forFestival(Festival f) {
    for (final t in f.theyyams) {
      final p = _theyyams[t.key];
      if (p != null) return p;
    }
    if (gallery.isEmpty) return null;
    return gallery[f.seed % gallery.length];
  }

  String? fallback(int seed) => gallery.isEmpty ? null : gallery[seed % gallery.length];
}

/// A photo that drifts inside its frame as the surrounding list scrolls,
/// so cards feel like windows onto a deeper scene.
class ParallaxPhoto extends StatelessWidget {
  final ImageProvider image;
  final double extent;
  final Alignment alignment;
  const ParallaxPhoto({super.key, required this.image, this.extent = 0.28, this.alignment = Alignment.center});

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Flow(
        delegate: _ParallaxFlow(scrollable: Scrollable.maybeOf(context), itemContext: context, extent: extent),
        children: [
          Image(
            image: image,
            fit: BoxFit.cover,
            alignment: alignment,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, __, ___) => const ColoredBox(color: TC.surface2),
          ),
        ],
      ),
    );
  }
}

class _ParallaxFlow extends FlowDelegate {
  final ScrollableState? scrollable;
  final BuildContext itemContext;
  final double extent;
  _ParallaxFlow({required this.scrollable, required this.itemContext, required this.extent})
      : super(repaint: scrollable?.position);

  bool get _vertical => scrollable == null || scrollable!.position.axis == Axis.vertical;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints c) => _vertical
      ? BoxConstraints.tightFor(width: c.maxWidth, height: c.maxHeight * (1 + extent))
      : BoxConstraints.tightFor(width: c.maxWidth * (1 + extent), height: c.maxHeight);

  @override
  void paintChildren(FlowPaintingContext context) {
    final size = context.size;
    var t = 0.5;
    final s = scrollable;
    if (s != null) {
      final box = s.context.findRenderObject();
      final item = itemContext.findRenderObject();
      if (box is RenderBox && item is RenderBox && box.attached && item.attached && box.hasSize) {
        final pos = item.localToGlobal(Offset.zero, ancestor: box);
        final view = _vertical ? box.size.height : box.size.width;
        final p = _vertical ? pos.dy : pos.dx;
        final len = _vertical ? size.height : size.width;
        t = ((p + len) / (view + len)).clamp(0.0, 1.0);
      }
    }
    final extra = (_vertical ? size.height : size.width) * extent;
    final shift = -extra * (1 - t);
    context.paintChild(0, transform: Matrix4.translationValues(_vertical ? 0 : shift, _vertical ? shift : 0, 0));
  }

  @override
  bool shouldRepaint(_ParallaxFlow old) =>
      scrollable != old.scrollable || itemContext != old.itemContext || extent != old.extent;
}

/// Small "Photo: author · licence" tag shown on large photos.
class CreditTag extends StatelessWidget {
  final String? photoId;
  const CreditTag(this.photoId, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = photoId == null ? null : PhotoLibrary.instance.credits[photoId];
    if (c == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(8)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.photo_camera_outlined, size: 11, color: Colors.white.withValues(alpha: 0.8)),
        const SizedBox(width: 4),
        Flexible(
          child: Text(c.line,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 9.5)),
        ),
      ]),
    );
  }
}
