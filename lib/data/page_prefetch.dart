import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:vector_graphics/vector_graphics_compat.dart';

import 'package:asbahani/data/mushaf_style.dart';

/// Warms the pages next to the one being read.
///
/// There is one cache path per page type: Flutter's image cache for the WebP
/// mushaf, and vector_graphics' decoded-picture cache for the compiled vector
/// pages. The latter is populated by mounting a tiny invisible [VectorGraphic]
/// with the same loader used by the real page, so the picture decoded here is
/// the one the next page displays.
///
/// Page changes only notify listeners here; they never rebuild QuranPage.
class PagePrefetchController {
  PagePrefetchController({required this.totalPages});

  /// Supplied by the loaded page index; it starts at zero before bootstrap and
  /// is updated as soon as the manifest arrives.
  int totalPages;
  final ValueNotifier<({int page, MushafStyle style})> _target =
      ValueNotifier((page: 0, style: MushafStyle.asbahani));

  ValueListenable<({int page, MushafStyle style})> get target => _target;

  List<int> get neighbors {
    final page = _target.value.page;
    return <int>[
      if (page > 1) page - 1,
      if (page < totalPages) page + 1,
    ];
  }

  void update(
    int page, {
    required MushafStyle style,
    BuildContext? context,
  }) {
    final next = (page: page, style: style);
    if (next == _target.value) return;
    _target.value = next;

    if (!style.isVector && context != null) {
      for (final neighbor in neighbors) {
        precacheImage(
          AssetImage('assets/quran_pages/$neighbor.webp'),
          context,
        );
      }
    }
  }

  void dispose() => _target.dispose();
}

/// Mounts the vector prefetch decoys outside the PageView so a page change
/// only rebuilds this small widget.
class PagePrefetchOverlay extends StatelessWidget {
  const PagePrefetchOverlay({
    super.key,
    required this.controller,
  });

  final PagePrefetchController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<({int page, MushafStyle style})>(
      valueListenable: controller.target,
      builder: (context, target, _) {
        final style = target.style;
        if (!style.isVector) return const SizedBox.shrink();
        return IgnorePointer(
          child: SizedBox(
            width: 1,
            height: 1,
            child: Opacity(
              opacity: 0,
              child: Stack(
                children: [
                  for (final page in controller.neighbors)
                    createCompatVectorGraphic(
                      loader: AssetBytesLoader(style.vectorAsset(page)),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
