import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/core/widgets/load_error_view.dart';
import 'package:remini/features/patient_dashboard/repository/patient_repository.dart';
import 'package:remini/features/session/bloc/run_session_bloc.dart';
import 'package:remini/features/session/repository/camera_service.dart';
import 'package:remini/features/session/repository/session_repository.dart';
import 'package:remini/features/session/widgets/session_hud.dart';
import 'package:remini/features/session/widgets/session_overlays.dart';
import 'package:remini/features/session/widgets/session_photo_view.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// The session itself (screens 2, 2b, 3, 3b and 4): one photo at a time,
/// full screen, with the caregiver's controls on top. Tapping the photo
/// shows or hides the controls; pause, end and the summary open as a card
/// over the blurred photo.
///
/// Tablet only, always landscape (the route wraps it in `LandscapeOnly`).
class RunSessionPage extends StatelessWidget {
  const RunSessionPage({super.key});

  static const routePath = '/session/run';

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => RunSessionBloc(
        sessions: context.read<SessionRepository>(),
        patients: context.read<PatientRepository>(),
        camera: context.read<CameraService>(),
      )..add(const RunSessionStarted()),
      child: const RunSessionView(),
    );
  }
}

class RunSessionView extends StatelessWidget {
  const RunSessionView({super.key});

  void _leave(BuildContext context) =>
      context.canPop() ? context.pop() : context.go('/');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<RunSessionBloc>();
    final state = context.watch<RunSessionBloc>().state;

    final canLeave = switch (state.phase) {
      RunSessionPhase.loading ||
      RunSessionPhase.noPhotos ||
      RunSessionPhase.failure ||
      RunSessionPhase.finished => true,
      _ => false,
    };

    final Widget body = switch (state.phase) {
      RunSessionPhase.loading => const Center(
        child: CircularProgressIndicator(color: AppColors.lavender),
      ),
      RunSessionPhase.failure => _LightPage(
        child: LoadErrorView(
          title: l10n.sessionLoadError,
          errorCode: state.errorCode,
          onRetry: () => bloc.add(const RunSessionStarted()),
        ),
      ),
      RunSessionPhase.noPhotos => _LightPage(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.photo_library_outlined,
                size: 48,
                color: AppColors.lavender,
              ),
              const SizedBox(height: 16),
              Text(
                l10n.sessionNoPhotos,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => _leave(context),
                child: Text(l10n.sessionDone),
              ),
            ],
          ),
        ),
      ),
      _ => _Session(state: state, onLeave: () => _leave(context)),
    };

    return PopScope(
      canPop: canLeave,
      // The system back gesture asks before ending, like the stop button.
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) bloc.add(const RunSessionEndPressed());
      },
      child: Scaffold(backgroundColor: AppColors.sessionBackground, body: body),
    );
  }
}

class _Session extends StatelessWidget {
  const _Session({required this.state, required this.onLeave});

  final RunSessionState state;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<RunSessionBloc>();
    final photo = state.currentPhoto!;
    final showControls =
        state.controlsVisible && state.phase == RunSessionPhase.running;

    Widget fade(Widget child) => IgnorePointer(
      ignoring: !showControls,
      child: AnimatedOpacity(
        opacity: showControls ? 1 : 0,
        duration: const Duration(milliseconds: 250),
        child: child,
      ),
    );

    final Widget? card = switch (state.phase) {
      RunSessionPhase.paused => PausedCard(
        state: state,
        onResume: () => bloc.add(const RunSessionResumePressed()),
      ),
      RunSessionPhase.confirmingEnd => EndSessionCard(
        state: state,
        onResume: () => bloc.add(const RunSessionResumePressed()),
        onEnd: () => bloc.add(const RunSessionEndConfirmed()),
      ),
      RunSessionPhase.finished => SessionSummaryCard(
        state: state,
        onDone: onLeave,
        onRetrySave: () => bloc.add(const RunSessionSaveRetried()),
      ),
      _ => null,
    };

    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => bloc.add(const RunSessionControlsToggled()),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 700),
            child: SessionPhotoView(
              key: ValueKey(state.currentIndex),
              photo: photo,
            ),
          ),
        ),
        PositionedDirectional(
          top: 28,
          start: 40,
          child: fade(CameraMiniCard(state: state)),
        ),
        PositionedDirectional(
          bottom: 36,
          start: 40,
          child: fade(
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: ShapeDecoration(
                color: Colors.black.withValues(alpha: 0.3),
                shape: const StadiumBorder(),
              ),
              child: Text(
                l10n.sessionTapToHide,
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 28,
          child: Center(
            child: fade(
              SessionControls(
                state: state,
                onPause: () => bloc.add(const RunSessionPausePressed()),
                onEnd: () => bloc.add(const RunSessionEndPressed()),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          bottom: 28,
          end: 28,
          child: PhotoInfoCard(state: state),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: card == null
              ? const SizedBox.shrink()
              : BlurredBackdrop(key: ValueKey(state.phase), child: card),
        ),
      ],
    );
  }
}

/// Light background for the error and "no photos" messages.
class _LightPage extends StatelessWidget {
  const _LightPage({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.pageBackground,
    child: SafeArea(child: child),
  );
}
