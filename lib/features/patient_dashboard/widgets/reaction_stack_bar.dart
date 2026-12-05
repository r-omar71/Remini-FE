import 'package:material_ui/material_ui.dart';
import 'package:remini/core/theme/app_colors.dart';

/// Thin bar split into positive (violet) and neutral (grey) parts, growing
/// in from the start side when it first appears.
class ReactionStackBar extends StatelessWidget {
  const ReactionStackBar({
    required this.positive,
    required this.neutral,
    this.height = 7,
    super.key,
  });

  final double height;

  final int positive;
  final int neutral;

  @override
  Widget build(BuildContext context) {
    final animate = !MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: animate ? 0 : 1, end: 1),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
      builder: (context, grow, _) => SizedBox(
        height: height,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: grow,
            child: Row(
              children: [
                if (positive > 0) _part(positive, AppColors.positive),
                if (positive > 0 && neutral > 0) const SizedBox(width: 2),
                if (neutral > 0) _part(neutral, AppColors.neutral),
                if (positive == 0 && neutral == 0)
                  _part(1, AppColors.neutralBackground),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _part(int flex, Color color) => Expanded(
    flex: flex,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.all(Radius.circular(height)),
      ),
      child: const SizedBox.expand(),
    ),
  );
}
