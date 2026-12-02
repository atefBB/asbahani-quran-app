import 'dart:io';

import 'package:vector_graphics_compiler/vector_graphics_compiler.dart';

/// Regenerates the display-only compiled SVG assets from raw SVGs.
///
/// The app repo keeps only seven geometry-parity fixtures in
/// `test/fixtures/azrak/`. The full 604-page source set and the 118 upstream
/// surah variants live in the private `asbahani-azrak-raw-svgs` repo; pass its
/// checkout as the first argument to regenerate every compiled asset:
///
///   dart run tool/compile_azrak_svgs.dart /path/to/asbahani-azrak-raw-svgs
///
/// Base pages are read from the source root; surah variants are read from its
/// `variants/` subdirectory when present.
const String _fixtureDir = 'test/fixtures/azrak';
const String _assetDir = 'assets/azrak';

void main(List<String> args) {
  if (args.length > 1) {
    stderr.writeln('Usage: dart run tool/compile_azrak_svgs.dart [source-dir]');
    exitCode = 1;
    return;
  }
  final sourceDir = args.isEmpty ? _fixtureDir : args.first;
  // PathOps is required by the masking/clipping optimizers. Do not initialize
  // the tessellator: despite producing much smaller files, tessellated output
  // rendered nearly blank in the browser parity check for page 300.
  if (!initializePathOpsFromFlutterCache()) {
    stderr.writeln('Could not initialize the PathOps native library.');
    exitCode = 1;
    return;
  }

  final fixtures = Directory(sourceDir);
  if (!fixtures.existsSync()) {
    stderr.writeln('Missing $sourceDir');
    exitCode = 1;
    return;
  }

  final output = Directory(_assetDir)..createSync(recursive: true);
  final svgs = <File>[];
  for (final dir in [fixtures, Directory('${fixtures.path}${Platform.pathSeparator}variants')]) {
    if (!dir.existsSync()) continue;
    svgs.addAll(
      dir
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.svg')),
    );
  }
  svgs.sort((a, b) => a.path.compareTo(b.path));

  for (final svg in svgs) {
    final name = svg.uri.pathSegments.last.replaceFirst('.svg', '.svg.vec');
    final bytes = encodeSvg(
      xml: svg.readAsStringSync(),
      debugName: svg.path,
      // The overdraw optimizer crashes on these pages with
      // "Infinity or NaN toInt"; the compiled output is pixel-identical
      // without it (verified against page 300 in the browser).
      enableOverdrawOptimizer: false,
      useHalfPrecisionControlPoints: true,
    );
    File('${output.path}${Platform.pathSeparator}$name')
        .writeAsBytesSync(bytes, flush: true);
  }

  stdout.writeln('Compiled ${svgs.length} SVGs into $_assetDir');
}
