/// "04:12": minutes and seconds, always with Latin digits like the rest of
/// the app.
String formatClock(Duration duration) {
  final minutes = duration.inMinutes.toString().padLeft(2, '0');
  final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

/// Whole minutes, rounded, for the summary ("15 min").
int roundedMinutes(Duration duration) => (duration.inSeconds + 30) ~/ 60;
