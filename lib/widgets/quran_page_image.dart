import 'package:flutter/material.dart';
import 'package:vector_graphics/vector_graphics_compat.dart';

import 'package:asbahani/data/ayah_geometry.dart';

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

/// Renders one mushaf page: a PNG for Asbahani and a compiled `.svg.vec` for
/// Warsh/Al-Azraq, with an optional ayah highlight overlay on the vector page.
class QuranPageImage extends StatelessWidget {
  const QuranPageImage({
    super.key,
    required this.page,
    required this.azrak,
    required this.highlight,
    required this.onAyahLongPress,
    this.variantKey,
    this.variantViewBox,
  });

  final int page;
  final bool azrak;
  final AyahHighlight? highlight;
  final void Function(Offset position, Size size) onAyahLongPress;

  /// Surah-cropped page to display instead of the full azrak page.
  final String? variantKey;

  /// viewBox of [variantKey], used to letterbox it without stretching.
  final Rect? variantViewBox;

  @override
  Widget build(BuildContext context) {
    final assetPath = variantKey != null
        ? 'assets/azrak/$variantKey.svg.vec'
        : azrak
            ? 'assets/azrak/$page.svg.vec'
            : 'assets/quran_pages/$page.png';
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
          final viewBox = variantViewBox;
          double? variantWidth;
          double? variantHeight;
          if (variantKey != null &&
              viewBox != null &&
              viewBox.width > 0 &&
              viewBox.height > 0) {
            final widthLimit = constraints.hasBoundedWidth
                ? constraints.maxWidth
                : double.infinity;
            final heightLimit = constraints.hasBoundedHeight
                ? constraints.maxHeight
                : double.infinity;
            final scale = widthLimit / viewBox.width < heightLimit / viewBox.height
                ? widthLimit / viewBox.width
                : heightLimit / viewBox.height;
            if (scale.isFinite && scale > 0) {
              variantWidth = viewBox.width * scale;
              variantHeight = viewBox.height * scale;
            }
          }

          final imageWidth = variantWidth ?? constraints.maxWidth;
          final imageHeight = variantHeight ?? constraints.maxHeight;
          late final Widget svgWidget;
          if (variantWidth != null) {
            svgWidget = SizedBox.expand(child: _vectorPicture(assetPath));
          } else if (constraints.hasBoundedWidth && constraints.hasBoundedHeight) {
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
          final content = Stack(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onLongPressStart: (details) {
                  // `details.localPosition` is relative to this GestureDetector.
                  // For a cropped variant it sits in the fitted box, not in the
                  // full LayoutBuilder area, so use the fitted dimensions.
                  final fittedWidth = variantWidth;
                  final fittedHeight = variantHeight;
                  final effectiveSize = fittedWidth != null &&
                          fittedHeight != null
                      ? Size(fittedWidth, fittedHeight)
                      : context.size ?? Size(imageWidth, imageHeight);
                  onAyahLongPress(details.localPosition, effectiveSize);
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

          return variantWidth != null
              ? Center(
                  child: SizedBox(
                    width: variantWidth,
                    height: variantHeight,
                    child: content,
                  ),
                )
              : content;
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
