import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/features/patient_dashboard/widgets/formatters.dart';
import 'package:remini/features/session/bloc/run_session_bloc.dart';
import 'package:remini/features/session/widgets/session_animations.dart';
import 'package:remini/features/session/widgets/session_buttons.dart';
import 'package:remini/features/session/widgets/session_format.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// Blurs the photo behind a centred card (pause, end, summary).
class BlurredBackdrop extends StatelessWidget {
  const BlurredBackdrop({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: ColoredBox(color: Colors.black.withValues(alpha: 0.25)),
        ),
        // Keeps the card's animation from repainting anything behind it.
        Center(
          child: SingleChildScrollView(child: RepaintBoundary(child: child)),
        ),
      ],
    );
  }
}

/// "Session paused": the time so far on a ring, and a big resume button.
class PausedCard extends StatelessWidget {
  const PausedCard({required this.state, required this.onResume, super.key});

  final RunSessionState state;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GestureDetector(
      onTap: onResume,
      child: Container(
        width: 380,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.pausedCard,
          borderRadius: BorderRadius.circular(32),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.sessionPausedTitle, style: _cardTitle),
                      const SizedBox(height: 2),
                      Text(
                        l10n.sessionPhotoOf(
                          state.currentIndex + 1,
                          state.photos.length,
                        ),
                        style: _cardMuted,
                      ),
                    ],
                  ),
                ),
                StatusChip(
                  label: l10n.sessionCameraOff,
                  dotColor: AppColors.onStartCardMuted,
                  background: Colors.white.withValues(alpha: 0.16),
                ),
              ],
            ),
            const SizedBox(height: 50),
            Center(
              child: PausedRingTimer(
                progress: state.progress,
                time: formatClock(state.elapsed),
                of: l10n.sessionTimeOf(formatClock(state.plannedDuration)),
              ),
            ),
            const SizedBox(height: 64),
            Row(
              children: [
                Tooltip(
                  message: l10n.sessionResume,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: AppColors.primary,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Text(l10n.sessionTapToResume, style: _cardMuted),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "End this session?" with keep going (play) and End session.
class EndSessionCard extends StatelessWidget {
  const EndSessionCard({
    required this.state,
    required this.onResume,
    required this.onEnd,
    super.key,
  });

  final RunSessionState state;
  final VoidCallback onResume;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      width: 360,
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        children: [
          Text(l10n.sessionEndTitle, style: _cardTitle),
          const SizedBox(height: 6),
          Text(
            l10n.sessionEndSubtitle(
              state.shown.length,
              state.photos.length,
              formatClock(state.elapsed),
            ),
            style: _cardMuted,
          ),
          const SizedBox(height: 24),
          const EndPetal(),
          const SizedBox(height: 26),
          Row(
            children: [
              RoundControl(
                icon: Icons.play_arrow_rounded,
                tooltip: l10n.sessionResume,
                size: 56,
                color: AppColors.cream,
                iconColor: AppColors.ink,
                onPressed: onResume,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 56,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.alert,
                      foregroundColor: Colors.white,
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'ThmanyahSans',
                      ),
                    ),
                    onPressed: onEnd,
                    icon: const Icon(Icons.stop_rounded, size: 18),
                    label: Text(l10n.sessionEnd),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(l10n.sessionEndNote, style: _cardMuted.copyWith(fontSize: 12.5)),
        ],
      ),
    );
  }
}

/// "Session complete": photos shown, time taken and % positive.
class SessionSummaryCard extends StatelessWidget {
  const SessionSummaryCard({
    required this.state,
    required this.onDone,
    required this.onRetrySave,
    super.key,
  });

  final RunSessionState state;

  /// `null` while the session is saving, so it can't be left half saved.
  final VoidCallback? onDone;
  final VoidCallback onRetrySave;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final record = state.record!;
    final endedEarly = record.status.code == 'ended_early';
    final subtitle = [
      isolateTyped(state.patientName),
      DashboardFormat(context).fullDate(record.startTime),
    ].join(' · ');

    return Container(
      width: 440,
      padding: const EdgeInsets.fromLTRB(36, 32, 36, 22),
      decoration: BoxDecoration(
        color: AppColors.pausedCard,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        children: [
          Text(
            endedEarly ? l10n.sessionEndedTitle : l10n.sessionCompleteTitle,
            style: _cardTitle.copyWith(fontSize: 24),
          ),
          const SizedBox(height: 6),
          Text(subtitle, style: _cardMuted, textAlign: TextAlign.center),
          const SizedBox(height: 26),
          const SummaryRings(),
          const SizedBox(height: 26),
          Row(
            children: [
              _Stat(
                value: '${record.shownPhotos.length}',
                label: l10n.sessionSummaryPhotos,
              ),
              const SizedBox(width: 10),
              _Stat(
                value: l10n.sessionMinutes(
                  roundedMinutes(record.actualDuration),
                ),
                label: l10n.sessionSummaryTime,
              ),
              const SizedBox(width: 10),
              _Stat(
                value: '${record.percentPositive}%',
                label: l10n.sessionSummaryPositive,
              ),
            ],
          ),
          const SizedBox(height: 26),
          SizedBox(
            width: double.infinity,
            height: 58,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.cream,
                foregroundColor: AppColors.primary,
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'ThmanyahSans',
                ),
              ),
              onPressed: onDone,
              child: Text(l10n.sessionDone),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 32,
            child: switch (state.saveStatus) {
              SaveStatus.saving => Center(
                child: Text(l10n.sessionSaving, style: _cardMuted),
              ),
              SaveStatus.failed => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(l10n.sessionSaveError, style: _cardMuted),
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    onPressed: onRetrySave,
                    child: Text(l10n.dashboardRetry),
                  ),
                ],
              ),
              _ => const SizedBox.shrink(),
            },
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: _cardMuted.copyWith(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

const _cardTitle = TextStyle(
  color: Colors.white,
  fontSize: 21,
  fontWeight: FontWeight.w700,
);
const _cardMuted = TextStyle(color: AppColors.onStartCardMuted, fontSize: 14);
