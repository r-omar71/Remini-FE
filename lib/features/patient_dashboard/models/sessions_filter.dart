/// Periods the All sessions list can show.
enum SessionsFilter {
  allTime(null),
  week(7),
  month(30),
  quarter(90);

  const SessionsFilter(this.days);

  /// `null` means no limit.
  final int? days;

  bool includes(DateTime startTime, DateTime now) {
    final days = this.days;
    if (days == null) return true;
    return startTime.isAfter(now.subtract(Duration(days: days)));
  }
}
