import 'dart:typed_data';

/// One plane of a YUV 4:2:0 camera image.
typedef YuvPlane = ({Uint8List bytes, int bytesPerRow, int bytesPerPixel});

/// Converts a YUV 4:2:0 camera image (Android's `YUV_420_888`, three planes)
/// to packed RGB, which MediaPipe accepts.
///
/// Handles row padding and both chroma layouts Android uses (planar, and
/// interleaved with a pixel stride of 2). Full-range BT.601, as Android
/// cameras deliver. Reuses [into] when it is the right size.
Uint8List yuv420ToRgb({
  required int width,
  required int height,
  required YuvPlane y,
  required YuvPlane u,
  required YuvPlane v,
  Uint8List? into,
}) {
  final out = into != null && into.length == width * height * 3
      ? into
      : Uint8List(width * height * 3);
  final yBytes = y.bytes;
  final uBytes = u.bytes;
  final vBytes = v.bytes;
  var o = 0;
  for (var row = 0; row < height; row++) {
    final yRow = row * y.bytesPerRow;
    final uRow = (row >> 1) * u.bytesPerRow;
    final vRow = (row >> 1) * v.bytesPerRow;
    for (var col = 0; col < width; col++) {
      final yy = yBytes[yRow + col];
      final half = col >> 1;
      final cb = uBytes[uRow + half * u.bytesPerPixel] - 128;
      final cr = vBytes[vRow + half * v.bytesPerPixel] - 128;
      out[o++] = _clamp(yy + ((91881 * cr) >> 16));
      out[o++] = _clamp(yy - ((22554 * cb + 46802 * cr) >> 16));
      out[o++] = _clamp(yy + ((116130 * cb) >> 16));
    }
  }
  return out;
}

int _clamp(int value) => value < 0 ? 0 : (value > 255 ? 255 : value);
