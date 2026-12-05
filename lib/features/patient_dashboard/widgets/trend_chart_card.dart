import 'package:material_ui/material_ui.dart';
import 'package:remini/core/layout/breakpoints.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/features/patient_dashboard/models/session_summary.dart';
import 'package:remini/features/patient_dashboard/models/trend_range.dart';
import 'package:remini/features/patient_dashboard/widgets/period_menu.dart';
import 'package:remini/features/patient_dashboard/widgets/trend_chart.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// "How the patient is doing": legend, period picker and the trend chart.
class TrendChartCard extends StatelessWidget {
  const TrendChartCard({
    required this.sessions,
    required this.range,
    required this.onRangeChanged,
    required this.size,
    super.key,
  });

  /// Sessions in [range], oldest first.
  final List<SessionSummary> sessions;
  final TrendRange range;
  final ValueChanged<TrendRange> onRangeChanged;
  final ScreenSize size;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final title = Text(
      l10n.dashboardChartTitle,
      style: theme.textTheme.titleMedium,
    );
    final legend = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _LegendDot(color: AppColors.positive, label: l10n.reactionPositive),
        const SizedBox(width: 16),
        _LegendDot(color: AppColors.neutral, label: l10n.reactionNeutral),
      ],
    );
    final picker = PeriodMenu<TrendRange>(
      value: range,
      options: TrendRange.values,
      labelOf: (option) => l10n.dashboardChartRange(option.days),
      onChanged: onRangeChanged,
    );

    return Card(
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          size.isPhone ? 18 : 26,
          20,
          size.isPhone ? 18 : 26,
          10,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (size.isPhone) ...[
              Row(
                children: [
                  Expanded(child: title),
                  picker,
                ],
              ),
              const SizedBox(height: 6),
              Align(alignment: AlignmentDirectional.centerStart, child: legend),
            ] else
              Row(
                children: [
                  Expanded(child: title),
                  legend,
                  const SizedBox(width: 20),
                  picker,
                ],
              ),
            const SizedBox(height: 10),
            Expanded(child: TrendChart(sessions: sessions)),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: const SizedBox.square(dimension: 8),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 12.5, color: AppColors.mutedText),
        ),
      ],
    );
  }
}
