import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/features/session/bloc/camera_check_bloc.dart';
import 'package:remini/features/session/repository/camera_service.dart';
import 'package:remini/features/session/view/run_session_page.dart';
import 'package:remini/features/session/widgets/camera_preview_box.dart';
import 'package:remini/features/session/widgets/session_buttons.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// Camera check before a session (Figma 1c adjusting, 1d ready): the camera
/// picture with the face oval. Sprint 1 checks the face position only; Start
/// session unlocks once the face is in the oval.
///
/// Tablet only, always landscape (the route wraps it in `LandscapeOnly`).
class CameraCheckPage extends StatelessWidget {
  const CameraCheckPage({super.key});

  static const routePath = '/session/check';

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          CameraCheckBloc(context.read<CameraService>())
            ..add(const CameraCheckStarted()),
      child: const CameraCheckView(),
    );
  }
}

class CameraCheckView extends StatelessWidget {
  const CameraCheckView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<CameraCheckBloc>().state;

    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RoundControl(
          // Flips to point right in Arabic.
          icon: Icons.chevron_left_rounded,
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          size: 44,
          color: Colors.white.withValues(alpha: 0.08),
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.cameraCheckTitle,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                l10n.cameraCheckSubtitle,
                style: TextStyle(
                  color: AppColors.lilac.withValues(alpha: 0.65),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final start = SessionPillButton(
      label: l10n.dashboardStartButton,
      onPressed: state.canStart
          ? () => context.pushReplacement(RunSessionPage.routePath)
          : null,
    );

    return Scaffold(
      backgroundColor: AppColors.sessionBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(40, 28, 40, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              const SizedBox(height: 20),
              // The camera picture keeps its 4:3 shape (800 x 600 in Figma)
              // and takes the room left above the button.
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: CameraPreviewBox(
                        reading: state.reading,
                        failure: state.failure,
                        onRetry: () => context.read<CameraCheckBloc>().add(
                          const CameraCheckRetried(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Center(child: start),
            ],
          ),
        ),
      ),
    );
  }
}
