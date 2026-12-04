import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/features/patient_dashboard/models/session_summary.dart';
import 'package:remini/features/patient_dashboard/widgets/formatters.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// Line chart of the share of positive and neutral reactions per session.
///
/// * Smooth violet positive line over a fill that fades to clear.
/// * Dashed grey neutral line.
/// * Faint dashed gridlines at 0, 25, 50, 75 and 100%.
/// * Dots only where sessions happened; an open ring marks the tapped one.
/// * Draws itself in from the start side. No tooltip at first: tapping a
///   session shows the ring and tooltip on it, tapping another moves them,
///   and tapping the same session again or anywhere outside hides them.
///
/// [sessions] must be oldest first. In Arabic the chart is mirrored, so the
/// newest session is on the left.
class TrendChart extends StatefulWidget {
  const TrendChart({required this.sessions, super.key});

  final List<SessionSummary> sessions;

  @override
  State<TrendChart> createState() => _TrendChartState();
}

class _TrendChartState extends State<TrendChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _draw,
    curve: Curves.easeInOutCubic,
  );

  /// The tapped session, or null while nothing is selected. Nothing is
  /// selected at first; a tap on a session shows its tooltip, and a tap on
  /// the same session or anywhere outside the chart hides it again.
  int? _selected;

  /// Where the ring and tooltip sit. Stays put while they fade out.
  int _anchor = 0;

  /// Bumped when a tooltip appears from hidden, so it fades in at the tapped
  /// session instead of sliding over from the last one.
  int _appearCount = 0;

  void _select(int? index) {
    if (index == _selected) return;
    setState(() {
      if (index != null) {
        if (_selected == null) _appearCount++;
        _anchor = index;
      }
      _selected = index;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_draw.isAnimating || _draw.isCompleted) return;
    _playDrawIn();
  }

  @override
  void didUpdateWidget(TrendChart old) {
    super.didUpdateWidget(old);
    if (!_sameSessions(old.sessions, widget.sessions)) {
      _selected = null;
      _anchor = 0;
      _playDrawIn();
    }
  }

  void _playDrawIn() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _draw.value = 1;
    } else {
      unawaited(_draw.forward(from: 0));
    }
  }

  static bool _sameSessions(List<SessionSummary> a, List<SessionSummary> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  void dispose() {
    _draw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = DashboardFormat(context);
    final direction = Directionality.of(context);
    final sessions = widget.sessions;
    final labelStyle = Theme.of(context).textTheme.labelSmall!;

    return LayoutBuilder(
      builder: (context, constraints) {
        final geometry = _ChartGeometry(
          size: constraints.biggest,
          count: sessions.length,
          direction: direction,
        );

        final chart = TweenAnimationBuilder<double>(
          // Fades the ring, guide and tooltip in and out.
          tween: Tween(end: _selected == null ? 0 : 1),
          duration: const Duration(milliseconds: 180),
          builder: (context, visibility, _) => TweenAnimationBuilder<double>(
            key: ValueKey(_appearCount),
            // Slides the ring, guide and tooltip between sessions.
            tween: Tween(end: _anchor.toDouble()),
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutCubic,
            builder: (context, selectedPosition, _) => AnimatedBuilder(
              animation: _progress,
              builder: (context, _) {
                final progress = _progress.value;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _TrendPainter(
                          sessions: sessions,
                          geometry: geometry,
                          progress: progress,
                          selected: _selected,
                          selectedPosition: selectedPosition,
                          selectionOpacity: visibility,
                          dateLabels: [
                            for (final s in sessions)
                              format.axisDate(s.startTime),
                          ],
                          labelStyle: labelStyle,
                        ),
                      ),
                    ),
                    if (sessions.isNotEmpty && visibility > 0)
                      _Tooltip(
                        geometry: geometry,
                        sessions: sessions,
                        selected: _anchor,
                        position: selectedPosition,
                        opacity: visibility,
                      ),
                  ],
                );
              },
            ),
          ),
        );

        if (sessions.isEmpty) {
          return Stack(
            children: [
              Positioned.fill(child: chart),
              Center(
                child: Text(
                  l10n.dashboardChartEmpty,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.mutedText),
                ),
              ),
            ],
          );
        }

        return Semantics(
          label: l10n.dashboardChartSemantics(sessions.last.percentPositive),
          child: TapRegion(
            onTapOutside: (_) => _select(null),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) {
                final index = geometry.nearestIndex(details.localPosition.dx);
                // Tapping the shown session again hides its tooltip.
                _select(index == _selected ? null : index);
              },
              child: chart,
            ),
          ),
        );
      },
    );
  }
}

/// Where everything sits inside the chart area.
class _ChartGeometry {
  _ChartGeometry({
    required this.size,
    required this.count,
    required this.direction,
  });

  final Size size;
  final int count;
  final TextDirection direction;

  /// Room for the 0–100% labels, on the start side.
  static const double axisLabelWidth = 36;
  static const double top = 14;
  static const double bottomLabels = 26;

  bool get isRtl => direction == TextDirection.rtl;

  double get plotStart => axisLabelWidth;
  double get plotWidth => size.width - axisLabelWidth;
  double get baseline => size.height - bottomLabels;
  double get plotHeight => baseline - top;

  /// Points sit a little in from both ends of the gridlines.
  double get inset => (plotWidth * 0.055).clamp(16, 40);

  /// x of a (possibly fractional) session index, in English layout.
  double ltrX(double index) {
    if (count <= 1) return plotStart + plotWidth / 2;
    final usable = plotWidth - inset * 2;
    return plotStart + inset + usable * index / (count - 1);
  }

  /// Mirrors x for Arabic.
  double flip(double x) => isRtl ? size.width - x : x;

  double x(double index) => flip(ltrX(index));

  double y(int percent) => baseline - plotHeight * percent / 100;

  int nearestIndex(double tapX) {
    var best = 0;
    var bestDistance = double.infinity;
    for (var i = 0; i < count; i++) {
      final distance = (x(i.toDouble()) - tapX).abs();
      if (distance < bestDistance) {
        best = i;
        bestDistance = distance;
      }
    }
    return best;
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.sessions,
    required this.geometry,
    required this.progress,
    required this.selected,
    required this.selectedPosition,
    required this.selectionOpacity,
    required this.dateLabels,
    required this.labelStyle,
  });

  final List<SessionSummary> sessions;
  final _ChartGeometry geometry;
  final double progress;
  final int? selected;
  final double selectedPosition;

  /// 0 when nothing is selected, 1 when the ring and guide are fully shown.
  final double selectionOpacity;
  final List<String> dateLabels;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final g = geometry;
    _paintGrid(canvas, g);
    if (sessions.isEmpty) return;

    final positive = [
      for (var i = 0; i < sessions.length; i++)
        Offset(g.x(i.toDouble()), g.y(sessions[i].percentPositive)),
    ];
    final neutral = [
      for (var i = 0; i < sessions.length; i++)
        Offset(g.x(i.toDouble()), g.y(sessions[i].percentNeutral)),
    ];

    // Reveal from the start side: left in English, right in Arabic.
    final revealWidth = size.width * progress;
    final reveal = g.isRtl
        ? Rect.fromLTRB(size.width - revealWidth, -20, size.width, size.height)
        : Rect.fromLTRB(0, -20, revealWidth, size.height);
    bool revealed(Offset p) =>
        g.isRtl ? p.dx >= reveal.left - 1 : p.dx <= reveal.right + 1;

    canvas
      ..save()
      ..clipRect(reveal);
    if (positive.length > 1) {
      final positivePath = _smoothPath(positive);
      final area = Path.from(positivePath)
        ..lineTo(positive.last.dx, g.baseline)
        ..lineTo(positive.first.dx, g.baseline)
        ..close();
      canvas
        ..drawPath(
          area,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(0, _ChartGeometry.top),
              Offset(0, g.baseline),
              [
                AppColors.primary.withValues(alpha: 0.26),
                AppColors.primary.withValues(alpha: 0),
              ],
            ),
        )
        ..drawPath(
          _dashed(_smoothPath(neutral), dash: 6, gap: 5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round
            ..color = AppColors.neutral,
        )
        ..drawPath(
          positivePath,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..color = AppColors.primary,
        );
    }
    canvas.restore();

    // Guide from the selected session down to the axis.
    final selectedX = g.x(selectedPosition);
    final selectedY = _lerpY(positive, selectedPosition);
    final showSelection = selectionOpacity > 0 && revealed(positive.last);
    if (showSelection) {
      canvas.drawLine(
        Offset(selectedX, selectedY),
        Offset(selectedX, g.baseline),
        Paint()
          ..color = AppColors.neutral.withValues(alpha: 0.7 * selectionOpacity)
          ..strokeWidth = 1.5,
      );
    }

    // Dots where sessions happened.
    for (var i = 0; i < sessions.length; i++) {
      if (!revealed(positive[i])) continue;
      canvas
        ..drawCircle(neutral[i], 4.5, Paint()..color = AppColors.card)
        ..drawCircle(neutral[i], 3.2, Paint()..color = AppColors.neutral)
        ..drawCircle(positive[i], 5.5, Paint()..color = AppColors.card)
        ..drawCircle(positive[i], 4, Paint()..color = AppColors.primary);
    }

    // Open ring on the selected session.
    if (showSelection) {
      final center = Offset(selectedX, selectedY);
      canvas
        ..drawCircle(
          center,
          8,
          Paint()..color = AppColors.card.withValues(alpha: selectionOpacity),
        )
        ..drawCircle(
          center,
          7,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = AppColors.primary.withValues(alpha: selectionOpacity),
        );
    }

    // Dates under the sessions; the selected one is bold.
    for (var i = 0; i < sessions.length; i++) {
      if (!_labelFits(i)) continue;
      final isSelected = i == selected;
      _text(
        canvas,
        dateLabels[i],
        Offset(positive[i].dx, g.baseline + 10),
        labelStyle.copyWith(
          color: isSelected ? AppColors.ink : AppColors.faintText,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
        ),
        center: true,
      );
    }
  }

  /// Skips some date labels when sessions are packed tightly, always keeping
  /// the selected (if any) and the latest one.
  bool _labelFits(int i) {
    final g = geometry;
    final selected = this.selected;
    if (i == selected || i == sessions.length - 1) return true;
    final spacing = sessions.length > 1
        ? (g.plotWidth - g.inset * 2) / (sessions.length - 1)
        : g.plotWidth;
    final every = (64 / spacing).ceil().clamp(1, 1000);
    final fromEnd = sessions.length - 1 - i;
    if (fromEnd % every != 0) return false;
    // Keep clear of the selected label.
    return selected == null || (i - selected).abs() * spacing >= 56;
  }

  void _paintGrid(Canvas canvas, _ChartGeometry g) {
    final paint = Paint()
      ..color = AppColors.gridLine
      ..strokeWidth = 1;
    final startX = g.flip(g.plotStart);
    final endX = g.flip(g.size.width);
    for (final percent in const [100, 75, 50, 25, 0]) {
      final y = g.y(percent);
      _dashedLine(canvas, Offset(startX, y), Offset(endX, y), paint);
      final labelX = g.isRtl ? g.size.width : 0.0;
      _text(
        canvas,
        '$percent%',
        Offset(labelX, y - 7),
        labelStyle,
        alignEnd: g.isRtl,
      );
    }
  }

  double _lerpY(List<Offset> points, double position) {
    final lower = position.floor().clamp(0, points.length - 1);
    final upper = position.ceil().clamp(0, points.length - 1);
    final t = position - lower;
    return points[lower].dy + (points[upper].dy - points[lower].dy) * t;
  }

  /// Smooth curve through the points (monotone in x, no overshoot past
  /// neighbouring points horizontally).
  static Path _smoothPath(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }
    return path;
  }

  static Path _dashed(
    Path source, {
    required double dash,
    required double gap,
  }) {
    final out = Path();
    for (final metric in source.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        out.addPath(metric.extractPath(distance, distance + dash), Offset.zero);
        distance += dash + gap;
      }
    }
    return out;
  }

  static void _dashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
    const dash = 4.0;
    const gap = 4.0;
    final length = (b - a).distance;
    final step = (b - a) / length;
    for (var d = 0.0; d < length; d += dash + gap) {
      final end = (d + dash).clamp(0, length).toDouble();
      canvas.drawLine(a + step * d, a + step * end, paint);
    }
  }

  static void _text(
    Canvas canvas,
    String text,
    Offset at,
    TextStyle style, {
    bool center = false,
    bool alignEnd = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    var dx = at.dx;
    if (center) dx -= painter.width / 2;
    if (alignEnd) dx -= painter.width;
    painter
      ..paint(canvas, Offset(dx, at.dy))
      ..dispose();
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.progress != progress ||
      old.selected != selected ||
      old.selectedPosition != selectedPosition ||
      old.selectionOpacity != selectionOpacity ||
      old.sessions != sessions ||
      old.geometry.size != geometry.size ||
      old.geometry.direction != geometry.direction ||
      old.labelStyle != labelStyle;
}

/// Dark bubble above the selected session: date, % positive, photos shown.
class _Tooltip extends StatelessWidget {
  const _Tooltip({
    required this.geometry,
    required this.sessions,
    required this.selected,
    required this.position,
    required this.opacity,
  });

  final _ChartGeometry geometry;
  final List<SessionSummary> sessions;
  final int selected;
  final double position;
  final double opacity;

  static const double width = 128;
  static const double height = 68;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = DashboardFormat(context);
    final session = sessions[selected];
    final g = geometry;

    final pointX = g.x(position);
    final lower = position.floor().clamp(0, sessions.length - 1);
    final upper = position.ceil().clamp(0, sessions.length - 1);
    final t = position - lower;
    final pointY =
        g.y(sessions[lower].percentPositive) +
        (g.y(sessions[upper].percentPositive) -
                g.y(sessions[lower].percentPositive)) *
            t;

    // Above the point when there's room; otherwise beside it, on the side
    // with more space, so it never covers the point or the lines' ends.
    double left;
    double top = pointY - height - 14;
    if (top >= -6) {
      left = (pointX - width / 2).clamp(0.0, g.size.width - width);
    } else {
      final roomRight = g.size.width - pointX;
      left = roomRight > pointX ? pointX + 18 : pointX - width - 18;
      left = left.clamp(0.0, g.size.width - width);
      top = (pointY - 12).clamp(-6.0, _ChartGeometry.top + 40);
    }

    return Positioned(
      left: left,
      top: top,
      width: width,
      child: IgnorePointer(
        child: Opacity(
          opacity: opacity,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
            decoration: BoxDecoration(
              color: AppColors.ink,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  format.shortDate(session.startTime),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.onStartCardMuted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  l10n.dashboardChartTooltipPositive(session.percentPositive),
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  l10n.dashboardPhotos(session.photosShown),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.onStartCardMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
