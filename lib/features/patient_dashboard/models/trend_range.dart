/// Periods the trend chart can show.
enum TrendRange {
  week(7),
  month(30),
  quarter(90);

  const TrendRange(this.days);

  final int days;

  /// The earliest session time included when looking back from [now].
  DateTime startFrom(DateTime now) => now.subtract(Duration(days: days));
}
