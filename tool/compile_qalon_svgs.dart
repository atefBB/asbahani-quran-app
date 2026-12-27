import 'dart:convert';
import 'dart:io';

import 'package:vector_graphics_compiler/vector_graphics_compiler.dart';

/// Regenerates the Qaloon/KFQC compiled page vectors and ayah hit layer from a
/// checkout of https://github.com/quran-ws/quran-svg.
///
/// Pass either the repository root or `mushafs/qalon/kfqc`:
///
///   dart run tool/compile_qalon_svgs.dart /path/to/quran-svg
///
/// Only the 604 base pages are bundled; surah-cropped variants are not used.
/// Qaloon shares the Warsh/KFQC 604-page layout, ayah numbering and page
/// index (`assets/quran-pages-index.json`), so only its artwork, polygons and
/// viewBoxes need to be bundled separately.
const String _sourceSubdir = 'mushafs/qalon/kfqc';
const String _vectorDir = 'assets/qalon';
const String _jsonDir = 'assets/qalon_json';

void main(List<String> args) {
  if (args.length > 1) {
    stderr.writeln('Usage: dart run tool/compile_qalon_svgs.dart [source-dir]');
    exitCode = 1;
    return;
  }
  final root = Directory(args.isEmpty ? '.' : args.first);
  final kfqc = Directory('${root.path}${Platform.pathSeparator}$_sourceSubdir');
  final source = kfqc.existsSync() ? kfqc : root;
  final svgDir = Directory('${source.path}${Platform.pathSeparator}svg');
  final jsonSrcDir = Directory('${source.path}${Platform.pathSeparator}json');
  if (!svgDir.existsSync() || !jsonSrcDir.existsSync()) {
    stderr.writeln('Expected svg/ and json/ directories under ${source.path}');
    exitCode = 1;
    return;
  }

  // PathOps is required by the masking/clipping optimizers. Tessellation is
  // intentionally off (it renders nearly blank in the browser parity check).
  if (!initializePathOpsFromFlutterCache()) {
    stderr.writeln('Could not initialize the PathOps native library.');
    exitCode = 1;
    return;
  }

  final vectorOut = Directory(_vectorDir)..createSync(recursive: true);
  final jsonOut = Directory(_jsonDir)..createSync(recursive: true);
  final viewBoxes = <String, List<double>>{};
  var vectorBytes = 0;

  for (var page = 1; page <= 604; page++) {
    final key = page.toString().padLeft(3, '0');
    final svgFile = File('${svgDir.path}${Platform.pathSeparator}$key.svg');
    final jsonFile = File('${jsonSrcDir.path}${Platform.pathSeparator}$key.json');
    if (!svgFile.existsSync() || !jsonFile.existsSync()) {
      stderr.writeln('Missing source files for page $key');
      exitCode = 1;
      return;
    }

    final xml = svgFile.readAsStringSync();
    final vbMatch = RegExp(r'viewBox="([-0-9.eE ]+)"').firstMatch(xml);
    if (vbMatch == null) {
      stderr.writeln('Missing viewBox in page $key');
      exitCode = 1;
      return;
    }
    viewBoxes[key] = vbMatch
        .group(1)!
        .trim()
        .split(RegExp(r'\s+'))
        .map(double.parse)
        .toList();

    final bytes = encodeSvg(
      xml: xml,
      debugName: svgFile.path,
      enableOverdrawOptimizer: false,
      // Full precision keeps ayah glyph outlines sharp (fp16 softened them).
      useHalfPrecisionControlPoints: false,
    );
    // Display assets are named by unpadded page number, matching assets/azrak
    // and assets/quran_pages; the JSON layer keeps zero-padded keys.
    File('${vectorOut.path}${Platform.pathSeparator}$page.svg.vec')
        .writeAsBytesSync(bytes, flush: true);
    vectorBytes += bytes.length;

    File('${jsonOut.path}${Platform.pathSeparator}$key.json')
        .writeAsBytesSync(jsonFile.readAsBytesSync(), flush: true);
  }

  File('${jsonOut.path}${Platform.pathSeparator}viewboxes.json')
      .writeAsStringSync(jsonEncode(viewBoxes), flush: true);

  stdout.writeln(
    'Compiled 604 Qaloon vector pages ($vectorBytes bytes) and copied '
    '604 ayah JSON layers into $_jsonDir',
  );
}
