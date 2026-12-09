/// How far a camera image has to be turned clockwise to be upright.
///
/// Our own type, so nothing outside `face_tracking/data/` depends on a
/// specific face engine (ML Kit, MediaPipe...).
enum FrameRotation {
  deg0(0),
  deg90(90),
  deg180(180),
  deg270(270);

  const FrameRotation(this.degrees);

  final int degrees;

  /// Clockwise quarter turns, 0 to 3.
  int get quarterTurns => degrees ~/ 90;

  bool get isSideways => this == deg90 || this == deg270;

  /// `null` unless [degrees] is 0, 90, 180 or 270.
  static FrameRotation? fromDegrees(int degrees) {
    for (final rotation in values) {
      if (rotation.degrees == degrees) return rotation;
    }
    return null;
  }
}
