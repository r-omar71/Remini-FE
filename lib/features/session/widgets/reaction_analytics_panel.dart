import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/features/patient_dashboard/models/reaction_label.dart';
import 'package:remini/features/session/bloc/run_session_bloc.dart';
import 'package:remini/features/session/models/live_smile.dart';
import 'package:remini/features/session/models/session_record.dart';
import 'package:remini/features/session/repository/camera_service.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// The live camera filling the screen, with the tracked face mesh. Shown
/// instead of the photo when the corner card is tapped, to show the jury
/// how reactions are read.
class SessionCameraView extends StatelessWidget {
  const SessionCameraView({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.sessionBackground,
    child: SizedBox.expand(
      child: context.read<CameraService>().buildPreview(context),
    ),
  );
}

/// What the reaction reader is doing, next to the full-screen camera:
///
/// 1. The live smile score with the smiling thresholds marked.
/// 2. The label for this moment (positive, neutral or unknown), changing
///    as the face does, and the one that will be saved for the photo.
/// 3. The session's percent positive so far.
class ReactionAnalyticsPanel extends StatelessWidget {
  const ReactionAnalyticsPanel({required this.state, super.key});

  final RunSessionState state;

  static const _divider = Divider(height: 28, color: Color(0x26FFFFFF));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final camera = context.read<CameraService>();
    return Container(
      width: 320,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        color: const Color(0xE6211A2D),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.analyticsTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                camera.modelVersion,
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 12,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ValueListenableBuilder(
            valueListenable: camera.liveSmile,
            builder: (context, live, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SmileMeter(live: live),
                _divider,
                _LiveLabel(live: live),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _SavedLine(state: state),
          _divider,
          _SectionLabel(l10n.analyticsSession),
          const SizedBox(height: 6),
          Text(
            l10n.analyticsSessionSoFar(
              SessionRecord.percentPositiveOf(state.shown),
              state.currentIndex + 1,
              state.photos.length,
            ),
            style: const TextStyle(color: Colors.white, fontSize: 15),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      color: Colors.white.withValues(alpha: 0.55),
      fontSize: 12,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.4,
    ),
  );
}

/// The smoothed smile score as a number and a bar, with marks where the
/// face starts (smileOn) and stops (smileOff) counting as smiling.
class _SmileMeter extends StatelessWidget {
  const _SmileMeter({required this.live});

  final LiveSmile? live;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final live = this.live;
    final readable = live?.readability == FaceReadability.readable;
    final score = live?.score;
    final smileOn = live?.smileOn ?? 0.5;
    final smileOff = live?.smileOff ?? 0.3;
    final above = live?.isSmiling ?? false;
    final fill = !readable
        ? Colors.white.withValues(alpha: 0.25)
        : above
        ? AppColors.lavender
        : AppColors.neutral;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: _SectionLabel(l10n.analyticsSmileScore)),
            Text(
              score == null ? '–' : score.toStringAsFixed(2),
              textDirection: TextDirection.ltr,
              style: TextStyle(
                color: readable
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.4),
                fontSize: 28,
                fontWeight: FontWeight.w700,
                height: 1,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // A score is a number line: left to right in both languages.
        Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            height: 30,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                Widget mark(double at) => Positioned(
                  left: (at * w).clamp(0, w) - 0.75,
                  top: 0,
                  height: 14,
                  child: Container(width: 1.5, color: Colors.white),
                );
                Widget markLabel(double at) => Positioned(
                  left: (at * w).clamp(0, w) - 14,
                  top: 16,
                  width: 28,
                  child: Text(
                    at.toStringAsFixed(1),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 10.5,
                    ),
                  ),
                );
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 3,
                      height: 8,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      top: 3,
                      height: 8,
                      width: (score ?? 0).clamp(0.0, 1.0) * w,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          color: fill,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    mark(smileOff),
                    mark(smileOn),
                    markLabel(smileOff),
                    markLabel(smileOn),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// The label for this moment, big, with why the face can't be read when
/// it's unknown. Follows the face frame by frame.
class _LiveLabel extends StatelessWidget {
  const _LiveLabel({required this.live});

  final LiveSmile? live;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = live?.label ?? ReactionLabel.unknown;
    final color = switch (label) {
      ReactionLabel.positive => AppColors.lavender,
      ReactionLabel.neutral => AppColors.neutral,
      ReactionLabel.negative => AppColors.peach,
      ReactionLabel.unknown => AppColors.faintText,
    };
    final reason = switch (live?.readability) {
      FaceReadability.readable => null,
      FaceReadability.headTurned => l10n.analyticsHeadTurned,
      FaceReadability.noFace || null => l10n.analyticsNoFace,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionLabel(l10n.analyticsNow),
        const SizedBox(height: 10),
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color, width: 1.5),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 12,
                height: 12,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _name(l10n, label),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (reason != null) ...[
          const SizedBox(height: 8),
          Text(
            reason,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 13,
            ),
          ),
        ],
      ],
    );
  }
}

/// The one label that will be saved for the photo on screen: the one read
/// most often in its two-second readings.
class _SavedLine extends StatelessWidget {
  const _SavedLine({required this.state});

  final RunSessionState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final saved = state.shown.isEmpty ? null : state.shown.last.reaction?.label;
    return Text(
      saved == null
          ? l10n.analyticsNoReadingsYet
          : l10n.analyticsWillBeSaved(_name(l10n, saved)),
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.6),
        fontSize: 12.5,
      ),
    );
  }
}

String _name(AppLocalizations l10n, ReactionLabel label) => switch (label) {
  ReactionLabel.positive => l10n.reactionPositive,
  ReactionLabel.neutral => l10n.reactionNeutral,
  ReactionLabel.negative => l10n.reactionNegative,
  ReactionLabel.unknown => l10n.analyticsUnknown,
};
