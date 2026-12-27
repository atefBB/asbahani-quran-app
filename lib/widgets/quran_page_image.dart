import 'package:flutter/material.dart';
import 'package:vector_graphics/vector_graphics_compat.dart';

import 'package:asbahani/data/ayah_geometry.dart';
import 'package:asbahani/data/mushaf_style.dart';

/// The ayah currently highlighted on a compiled vector page.
class AyahHighlight {
  const AyahHighlight({
    required this.geometry,
    required this.surah,
    required this.ayah,
  });

  final AyahPageGeometry geometry;
  final int surah;
  final int ayah;
}

/// Renders one mushaf page: a WebP image for Asbahani and a compiled
/// `.svg.vec` for the vector mushafs (Warsh/Al-Azraq and Qaloon), with an
/// optional ayah highlight overlay on vector pages.
class QuranPageImage extends StatelessWidget {
  const QuranPageImage({
    super.key,
    required this.page,
    required this.style,
    required this.highlight,
    required this.onAyahLongPress,
  });

  final int page;
  final MushafStyle style;
  final AyahHighlight? highlight;
  final void Function(Offset position, Size size) onAyahLongPress;

  @override
  Widget build(BuildContext context) {
    final assetPath = style.isVector
        ? style.vectorAsset(page)
        : 'assets/quran_pages/$page.webp';
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    return isLandscape
        ? LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: SizedBox(
                width: constraints.maxWidth,
                child: _image(assetPath),
              ),
            ),
          )
        : _image(assetPath);
  }

  Widget _image(String assetPath) {
    if (!assetPath.endsWith('.svg.vec')) {
      return RepaintBoundary(
        child: Image.asset(
          assetPath,
          fit: BoxFit.fill,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => const _PageLoadErrorPlaceholder(),
        ),
      );
    }

    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) {
          late final Widget svgWidget;
          if (constraints.hasBoundedWidth && constraints.hasBoundedHeight) {
            svgWidget = SizedBox(
              width: constraints.maxWidth,
              height: constraints.maxHeight,
              child: _vectorPicture(assetPath),
            );
          } else if (constraints.hasBoundedWidth) {
            svgWidget = _vectorPicture(assetPath, width: constraints.maxWidth);
          } else {
            svgWidget = _vectorPicture(assetPath);
          }

          final overlay = highlight;
          return Stack(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onLongPressStart: (details) {
                  // `details.localPosition` is relative to this GestureDetector,
                  // which fills the same box as the rendered full page.
                  final size = context.size ?? Size(constraints.maxWidth, constraints.maxHeight);
                  onAyahLongPress(details.localPosition, size);
                },
                child: svgWidget,
              ),
              if (overlay != null)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: AyahHighlightPainter(
                        geometry: overlay.geometry,
                        surah: overlay.surah,
                        ayah: overlay.ayah,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _vectorPicture(
    String assetPath, {
    double? width,
    double? height,
    BoxFit fit = BoxFit.fill,
  }) {
    return createCompatVectorGraphic(
      loader: AssetBytesLoader(assetPath),
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => const _PageLoadErrorPlaceholder(),
    );
  }
}

class _PageLoadErrorPlaceholder extends StatelessWidget {
  const _PageLoadErrorPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.broken_image, size: 48, color: Colors.grey),
          SizedBox(height: 8),
          Text(
            'فشل تحميل الصفحة',
            style: TextStyle(color: Colors.grey, fontFamily: 'amiri'),
          ),
        ],
      ),
    );
  }
}
