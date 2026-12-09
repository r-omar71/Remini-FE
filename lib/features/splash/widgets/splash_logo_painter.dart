import 'dart:async';
import 'dart:io' show gzip;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// What the launch animation draws with: the compiled shader and the logo's
/// distance field.
class SplashArt {
  SplashArt(this.program, this.logoField);

  final ui.FragmentProgram program;

  /// 512 x 512 image of the logo's distance field, see
  /// `shaders/splash_logo.frag`.
  final ui.Image logoField;

  static const String shaderAsset = 'shaders/splash_logo.frag';
  static const String logoFieldAsset = 'assets/splash/logo_sdf.rgba.gz';
  static const int _fieldSize = 512;

  /// Loads the shader and the distance field.
  ///
  /// The field ships as raw pixels rather than a PNG so that no image decoder
  /// or colour management touches the bytes: the shader reads them as
  /// numbers.
  static Future<SplashArt> load() async {
    final program = await ui.FragmentProgram.fromAsset(shaderAsset);
    final data = await rootBundle.load(logoFieldAsset);
    final pixels = Uint8List.fromList(gzip.decode(data.buffer.asUint8List()));
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels,
      _fieldSize,
      _fieldSize,
      ui.PixelFormat.rgba8888,
      done.complete,
    );
    return SplashArt(program, await done.future);
  }

  void dispose() => logoField.dispose();
}

/// Paints the whole splash (background and logo) for the time in [seconds].
///
/// [logoCenter] is where the middle of the logo goes and [logoWidth] how wide
/// the finished logo is, both in logical pixels.
class SplashLogoPainter extends CustomPainter {
  SplashLogoPainter({
    required this.shader,
    required this.logoField,
    required this.seconds,
    required this.logoCenter,
    required this.logoWidth,
    required this.devicePixelRatio,
    required this.background,
    required this.foreground,
  }) : super(repaint: seconds);

  final ui.FragmentShader shader;
  final ui.Image logoField;
  final ValueListenable<double> seconds;
  final Offset logoCenter;
  final double logoWidth;
  final double devicePixelRatio;
  final Color background;
  final Color foreground;

  @override
  void paint(Canvas canvas, Size size) {
    var i = 0;
    void put(double v) => shader.setFloat(i++, v);
    put(logoCenter.dx);
    put(logoCenter.dy);
    put(logoWidth);
    put(devicePixelRatio);
    put(seconds.value);
    for (final c in [background, foreground]) {
      put(c.r);
      put(c.g);
      put(c.b);
    }
    shader.setImageSampler(0, logoField);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(SplashLogoPainter old) =>
      old.logoCenter != logoCenter ||
      old.logoWidth != logoWidth ||
      old.devicePixelRatio != devicePixelRatio ||
      old.background != background ||
      old.foreground != foreground;
}
