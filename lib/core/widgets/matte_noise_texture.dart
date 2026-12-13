/// Role in Architecture: Core Shared UI / Floating Overlay Grain
/// What it does: Caches a whisper-subtle 64x64 deterministic monochrome satin
/// grain shader for static floating frosted overlays (never scrollable cards).
library;

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Deterministic cached micro-grain texture painted strictly on floating frosted
/// overlays (`MetaballNavBar`, modal sheets, dialogs) for an etched satin finish.
class MatteNoiseTexture {
  MatteNoiseTexture._();

  static ui.Image? _image;
  static ui.ImageShader? _shader;
  static Future<void>? _initFuture;

  /// Exposed repeating grain shader once [ensureInitialized] completes.
  static ui.ImageShader? get shader => _shader;

  static bool get _isTestBinding =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  /// Generates the single 64x64 monochrome grain image once at startup.
  ///
  /// Skipped under widget test bindings so `flutter test` stays deterministic.
  static Future<void> ensureInitialized() {
    if (_shader != null || _isTestBinding) {
      return Future<void>.value();
    }
    return _initFuture ??= _generate();
  }

  static Future<void> _generate() async {
    const size = 64;
    final pixels = Uint8List(size * size * 4);
    var seed = 0x5A17C93D;

    for (var i = 0; i < size * size; i++) {
      // Narrow mid-grey luminance band (118..138) avoids harsh speckles in dark mode.
      seed = (seed * 1664525 + 1013904223) & 0xFFFFFFFF;
      final lum = 118 + ((seed >> 24) % 21);
      final offset = i * 4;
      pixels[offset] = lum;
      pixels[offset + 1] = lum;
      pixels[offset + 2] = lum;
      pixels[offset + 3] = 255;
    }

    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels,
      size,
      size,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    final image = await completer.future;
    _image?.dispose();
    _image = image;
    _shader = ui.ImageShader(
      image,
      TileMode.repeated,
      TileMode.repeated,
      Matrix4.identity().storage,
    );
  }
}

/// Paints a soft cached satin grain across static floating frosted overlays.
class MatteNoisePainter extends CustomPainter {
  final bool isDark;
  final BorderRadius borderRadius;

  const MatteNoisePainter({
    required this.isDark,
    required this.borderRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final shader = MatteNoiseTexture.shader;
    if (shader == null || size.isEmpty) return;

    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect);
    final paint = Paint()
      ..shader = shader
      ..color = Colors.white.withValues(alpha: isDark ? 0.018 : 0.014)
      ..blendMode = BlendMode.srcOver;

    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(rect, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant MatteNoisePainter oldDelegate) {
    return oldDelegate.isDark != isDark ||
        oldDelegate.borderRadius != borderRadius;
  }
}
