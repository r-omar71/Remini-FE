import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:remini/features/face_tracking/domain/face_tracking_frame.dart';
import 'package:remini/features/face_tracking/domain/image_to_view_mapper.dart';
import 'package:remini/features/session/models/camera_reading.dart';
import 'package:remini/features/session/widgets/face_guide_painter.dart';

/// Works out a [CameraReading] (face found, face in the oval) from a face
/// tracking frame, in the same 4:3 box the caregiver sees.
///
/// The preview fills the box (`BoxFit.cover`), so a camera picture of
/// another shape is cropped at the edges. The face is mapped onto the
/// preview exactly as the face debug screen draws its overlay (scale,
/// rotation, mirroring), then the same crop is applied, then it's compared
/// with [FaceGuide.ovalIn].
///
/// Pure Dart, so it's unit tested without a device.
abstract final class FaceFraming {
  /// The box the check works in. Only its shape matters.
  static const box = Size(4, 3);

  /// How far the face's centre may be from the oval's centre, as a share of
  /// the oval's half width and half height. Tune on the tablet.
  static const centreTolerance = 0.3;

  /// The face's height compared with the oval's: smaller means the patient
  /// is too far away, larger too close. Tune on the tablet.
  static const minHeightRatio = 0.5;
  static const maxHeightRatio = 1.3;

  static CameraReading readingFor(
    FaceTrackingFrame frame, {
    required TargetPlatform platform,
    required int previewQuarterTurns,
  }) {
    final face = frame.primaryFace;
    if (face == null) return const CameraReading.none();
    final bounds = faceInBox(
      face.points.isEmpty
          ? [face.boundingBox.topLeft, face.boundingBox.bottomRight]
          : face.points,
      frame: frame,
      platform: platform,
      previewQuarterTurns: previewQuarterTurns,
    );
    return CameraReading(faceDetected: true, faceInPosition: isInOval(bounds));
  }

  /// Whether a face with these [bounds] (in [box] units) sits in the oval.
  static bool isInOval(Rect bounds) {
    final oval = FaceGuide.ovalIn(box);
    final dx = (bounds.center.dx - oval.center.dx) / (oval.width / 2);
    final dy = (bounds.center.dy - oval.center.dy) / (oval.height / 2);
    final centred = dx * dx + dy * dy <= centreTolerance * centreTolerance;
    final heightRatio = bounds.height / oval.height;
    return centred &&
        heightRatio >= minHeightRatio &&
        heightRatio <= maxHeightRatio;
  }

  /// The box around [points] (camera image pixels), in [box] units, as the
  /// face appears on the preview.
  static Rect faceInBox(
    Iterable<Offset> points, {
    required FaceTrackingFrame frame,
    required TargetPlatform platform,
    required int previewQuarterTurns,
  }) => _bounds(
    pointsInBox(
      points,
      frame: frame,
      platform: platform,
      previewQuarterTurns: previewQuarterTurns,
    ),
  );

  /// Where each of [points] (camera image pixels) lands on a preview of
  /// [box] size that fills its box (`BoxFit.cover`). Used for the check
  /// (in [FaceFraming.box] units) and to draw the face mesh on the preview
  /// (in logical pixels), so both line up with the picture.
  static List<Offset> pointsInBox(
    Iterable<Offset> points, {
    required FaceTrackingFrame frame,
    required TargetPlatform platform,
    required int previewQuarterTurns,
    Size box = FaceFraming.box,
  }) {
    final turns = previewQuarterTurns % 4;
    final content = previewContentSize(
      imageSize: frame.imageSize,
      swapAxes: frame.rotation.isSideways && platform != TargetPlatform.iOS,
      quarterTurns: turns,
    );
    // Cover: scale until the box is filled, centre, crop what spills over.
    final scale = math.max(
      box.width / content.width,
      box.height / content.height,
    );
    final fitted = Size(content.width * scale, content.height * scale);
    final crop = Offset(
      (box.width - fitted.width) / 2,
      (box.height - fitted.height) / 2,
    );
    // Before turning, the picture has the sideways shape.
    final drawn = turns.isOdd ? Size(fitted.height, fitted.width) : fitted;
    final mapper = ImageToViewMapper(
      imageSize: frame.imageSize,
      viewSize: drawn,
      rotation: frame.rotation,
      lensDirection: frame.lensDirection,
      platform: platform,
    );
    return [
      for (final p in points) _turn(mapper.mapPoint(p), drawn, turns) + crop,
    ];
  }

  /// The shape of the picture as it's shown, before it's fitted to the box.
  /// [swapAxes] is true when the frame is sideways and the preview shows it
  /// upright (Android); [quarterTurns] is the iOS sideways-frame fix (see
  /// `previewQuarterTurns`).
  static Size previewContentSize({
    required Size imageSize,
    required bool swapAxes,
    required int quarterTurns,
  }) {
    final upright = swapAxes
        ? Size(imageSize.height, imageSize.width)
        : imageSize;
    return quarterTurns.isOdd ? Size(upright.height, upright.width) : upright;
  }

  /// Where [p] in a child of [size] lands after `RotatedBox(quarterTurns:)`.
  static Offset _turn(Offset p, Size size, int turns) => switch (turns) {
    1 => Offset(size.height - p.dy, p.dx),
    2 => Offset(size.width - p.dx, size.height - p.dy),
    3 => Offset(p.dy, size.width - p.dx),
    _ => p,
  };

  static Rect _bounds(List<Offset> points) {
    var left = double.infinity;
    var top = double.infinity;
    var right = double.negativeInfinity;
    var bottom = double.negativeInfinity;
    for (final p in points) {
      left = math.min(left, p.dx);
      top = math.min(top, p.dy);
      right = math.max(right, p.dx);
      bottom = math.max(bottom, p.dy);
    }
    return left.isFinite ? Rect.fromLTRB(left, top, right, bottom) : Rect.zero;
  }
}
