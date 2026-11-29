import 'package:flutter/material.dart';

/// Fades the header/footer and animates their height to zero in focus mode.
/// The focus gesture strips live outside this so they still work when hidden.
class AnimatedChrome extends StatelessWidget {
  const AnimatedChrome({
    super.key,
    required this.hidden,
    required this.child,
  });

  final bool hidden;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: hidden ? 0 : 1,
      duration: const Duration(milliseconds: 180),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        child: hidden ? const SizedBox.shrink() : child,
      ),
    );
  }
}

/// [exits] is true for the top strip (swipe down to leave focus) and false for
/// the bottom strip (swipe up to enter it).
class FocusEdgeStrip extends StatelessWidget {
  const FocusEdgeStrip({
    super.key,
    required this.exits,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
  });

  final bool exits;
  final void Function(bool exits) onDragStart;
  final void Function(double dy) onDragUpdate;
  final void Function(bool exits) onDragEnd;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: exits ? 0 : null,
      bottom: exits ? null : 0,
      left: 0,
      right: 0,
      height: 48,
      child: Semantics(
        label: exits
            ? 'اسحب للأسفل للخروج من وضع التركيز'
            : 'اسحب للأعلى لوضع التركيز',
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onVerticalDragStart: (_) => onDragStart(exits),
          onVerticalDragUpdate: (details) => onDragUpdate(details.delta.dy),
          onVerticalDragEnd: (_) => onDragEnd(exits),
        ),
      ),
    );
  }
}

class FocusExitPill extends StatelessWidget {
  const FocusExitPill({
    super.key,
    required this.showHint,
    required this.topPadding,
    required this.onTap,
  });

  final bool showHint;
  final double topPadding;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: topPadding + 12,
      right: 12,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0x99000000),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            showHint ? 'اسحب من الأعلى للخروج' : 'خروج من التركيز',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontFamily: 'amiri',
            ),
          ),
        ),
      ),
    );
  }
}

/// Blocks the reader only when essential data cannot be loaded. A retry stays
/// available so readers do not have to restart the app after a transient failure.
class ReaderErrorOverlay extends StatelessWidget {
  const ReaderErrorOverlay({
    super.key,
    required this.message,
    required this.retrying,
    required this.onRetry,
  });

  final String message;
  final bool retrying;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: Colors.white,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
                const SizedBox(height: 12),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontFamily: 'amiri',
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: retrying ? null : onRetry,
                  icon: retrying
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh),
                  label: Text(retrying ? 'جارٍ المحاولة...' : 'إعادة المحاولة'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ReaderHeader extends StatelessWidget {
  const ReaderHeader({
    super.key,
    required this.surahName,
    required this.hizb,
    required this.onHizbTap,
    required this.onSurahTap,
  });

  final String surahName;
  final String hizb;
  final VoidCallback onHizbTap;
  final VoidCallback onSurahTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(1.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: onHizbTap,
            child: DefaultTextStyle(
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black,
                fontFamily: 'amiri',
                fontWeight: FontWeight.bold,
              ),
              child: Text(hizb),
            ),
          ),
          GestureDetector(
            onTap: onSurahTap,
            child: DefaultTextStyle(
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black,
                fontFamily: 'amiri',
                fontWeight: FontWeight.bold,
              ),
              child: Text(surahName),
            ),
          ),
        ],
      ),
    );
  }
}

class ReaderFooter extends StatelessWidget {
  const ReaderFooter({
    super.key,
    required this.page,
    required this.onTap,
  });

  final int page;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(1.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            DefaultTextStyle(
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black,
                fontWeight: FontWeight.bold,
              ),
              child: Text('$page'),
            ),
          ],
        ),
      ),
    );
  }
}
