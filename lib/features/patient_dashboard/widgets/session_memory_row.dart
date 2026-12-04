import 'package:material_ui/material_ui.dart';
import 'package:remini/core/layout/breakpoints.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/features/patient_dashboard/models/session_details.dart';
import 'package:remini/features/patient_dashboard/widgets/formatters.dart';
import 'package:remini/features/patient_dashboard/widgets/memory_thumbnail.dart';
import 'package:remini/features/patient_dashboard/widgets/reaction_badge.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// "1  [photo]  Our wedding day, 1972 / Shown for 40 s     ● Positive"
///
/// On phones the badge moves under the description, so the text gets the
/// whole width.
class SessionMemoryRow extends StatelessWidget {
  const SessionMemoryRow({required this.memory, required this.size, super.key});

  final SessionMemory memory;
  final ScreenSize size;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final seconds = memory.shownFor?.inSeconds;
    Widget shownFor(int seconds) => Text(
      l10n.sessionDetailsShownFor(seconds),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: size.isPhone ? 20 : 26,
            child: Text(
              '${memory.displayOrder}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.mutedText),
            ),
          ),
          SizedBox(width: size.isPhone ? 10 : 14),
          MemoryThumbnail(imageUrl: memory.imageUrl, seed: memory.displayOrder),
          SizedBox(width: size.isPhone ? 12 : 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Typed by a relative: shown as typed, never translated.
                Text(
                  isolateTyped(memory.description),
                  // Phones give the text the full width and two lines.
                  maxLines: size.isPhone ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(fontSize: 14.5),
                ),
                if (size.isPhone) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      ReactionBadge(reaction: memory.reaction, compact: true),
                      if (seconds != null) ...[
                        const SizedBox(width: 8),
                        Flexible(child: shownFor(seconds)),
                      ],
                    ],
                  ),
                ] else if (seconds != null) ...[
                  const SizedBox(height: 2),
                  shownFor(seconds),
                ],
              ],
            ),
          ),
          if (!size.isPhone) ...[
            const SizedBox(width: 10),
            ReactionBadge(reaction: memory.reaction),
          ],
        ],
      ),
    );
  }
}
