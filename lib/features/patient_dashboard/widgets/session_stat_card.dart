import 'package:material_ui/material_ui.dart';
import 'package:remini/core/theme/app_colors.dart';

enum StatCardStyle { plain, positive, neutral }

/// A total on the All sessions screen: a big number that counts up, an
/// optional unit ("min", "%"), a label, and an optional small detail line.
class SessionStatCard extends StatelessWidget {
  const SessionStatCard({
    required this.value,
    required this.label,
    this.unit,
    this.detail,
    this.style = StatCardStyle.plain,
    super.key,
  });

  final int value;
  final String? unit;
  final String label;

  /// e.g. "36 of 73 photo reactions".
  final String? detail;
  final StatCardStyle style;

  @override
  Widget build(BuildContext context) {
    final (
      Color? fill,
      Gradient? gradient,
      Color main,
      Color muted,
    ) = switch (style) {
      StatCardStyle.plain => (
        AppColors.card,
        null,
        AppColors.ink,
        AppColors.mutedText,
      ),
      StatCardStyle.positive => (
        null,
        const LinearGradient(
          begin: AlignmentDirectional.bottomStart,
          end: AlignmentDirectional.topEnd,
          colors: [AppColors.startCardDeep, AppColors.primary],
        ),
        Colors.white,
        AppColors.onStartCardMuted,
      ),
      StatCardStyle.neutral => (
        AppColors.neutralBackground,
        null,
        AppColors.neutralText,
        AppColors.neutralText,
      ),
    };
    final animate = !MediaQuery.disableAnimationsOf(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        color: fill,
        gradient: gradient,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(
              begin: animate ? 0 : value.toDouble(),
              end: value.toDouble(),
            ),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, shown, _) => Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${shown.round()}'),
                  if (unit case final unit?)
                    TextSpan(
                      text: unit == '%' ? unit : ' $unit',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: muted,
                      ),
                    ),
                ],
              ),
              style: TextStyle(
                fontSize: 30,
                height: 1.1,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: main,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: style == StatCardStyle.plain ? muted : main,
            ),
          ),
          if (detail case final detail?) ...[
            const SizedBox(height: 2),
            Text(detail, style: TextStyle(fontSize: 12, color: muted)),
          ],
        ],
      ),
    );
  }
}
