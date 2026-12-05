import 'package:material_ui/material_ui.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/features/patient_dashboard/models/reaction_label.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// Pill with a dot and the reaction name: "● Positive", "● Neutral".
class ReactionBadge extends StatelessWidget {
  const ReactionBadge({
    required this.reaction,
    this.compact = false,
    super.key,
  });

  final ReactionLabel reaction;

  /// Smaller pill for phone rows.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (label, background, dot, text) = switch (reaction) {
      ReactionLabel.positive => (
        l10n.reactionPositive,
        AppColors.positiveBackground,
        AppColors.positive,
        AppColors.primary,
      ),
      ReactionLabel.neutral => (
        l10n.reactionNeutral,
        AppColors.neutralBackground,
        AppColors.neutral,
        AppColors.neutralText,
      ),
      ReactionLabel.negative => (
        l10n.reactionNegative,
        AppColors.negativeBackground,
        AppColors.negative,
        const Color(0xFFB8622F),
      ),
      ReactionLabel.unknown => (
        l10n.reactionUnknown,
        AppColors.cream,
        AppColors.faintText,
        AppColors.mutedText,
      ),
    };
    return Container(
      padding: compact
          ? const EdgeInsets.symmetric(horizontal: 9, vertical: 3)
          : const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: ShapeDecoration(
        color: background,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            child: SizedBox.square(dimension: compact ? 6 : 7),
          ),
          SizedBox(width: compact ? 5 : 7),
          Text(
            label,
            style: TextStyle(
              fontSize: compact ? 11.5 : 12.5,
              fontWeight: FontWeight.w600,
              color: text,
            ),
          ),
        ],
      ),
    );
  }
}
