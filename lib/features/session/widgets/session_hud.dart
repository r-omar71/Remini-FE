import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/features/patient_dashboard/widgets/formatters.dart';
import 'package:remini/features/session/bloc/run_session_bloc.dart';
import 'package:remini/features/session/repository/camera_service.dart';
import 'package:remini/features/session/widgets/session_buttons.dart';
import 'package:remini/features/session/widgets/session_format.dart';
import 'package:remini/features/session/widgets/session_photo_view.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// Small card in the corner. Normally the live camera picture with the
/// tracked face and whether the patient's face is in view; while the camera
/// fills the screen ([RunSessionState.showsCameraLarge]) it shows the photo
/// instead. Tapping it swaps the two, like a video call.
class CameraMiniCard extends StatelessWidget {
  const CameraMiniCard({required this.state, this.onTap, super.key});

  final RunSessionState state;

  /// Swaps the photo and the camera view.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final face = state.camera.faceDetected;
    final failed = state.cameraFailure != null;
    final showsPhoto = state.showsCameraLarge;
    final photo = state.currentPhoto;
    return Semantics(
      button: onTap != null,
      label: l10n.sessionSwapView,
      child: GestureDetector(
        onTap: failed ? null : onTap,
        child: Container(
          width: 230,
          height: 172,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xF0352B4A), Color(0xF0211A2D)],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.35),
              width: 1.5,
            ),
          ),
          // The live picture with the moving face mesh (the same one the
          // camera check shows), or the photo, clipped to the card's
          // rounded corners.
          child: Stack(
            children: [
              if (showsPhoto && photo != null)
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20.5),
                    child: SessionPhotoView(
                      photo: photo,
                      index: state.currentIndex,
                    ),
                  ),
                )
              else if (!failed)
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20.5),
                    child: context.read<CameraService>().buildPreview(context),
                  ),
                ),
              if (showsPhoto)
                PositionedDirectional(
                  top: 10,
                  start: 10,
                  child: StatusChip(
                    label: l10n.sessionPhotoOf(
                      state.currentIndex + 1,
                      state.photos.length,
                    ),
                    dotColor: AppColors.lavender,
                  ),
                )
              else ...[
                PositionedDirectional(
                  top: 10,
                  start: 10,
                  child: StatusChip(
                    label: failed ? l10n.sessionCameraOff : l10n.cameraLive,
                    dotColor: failed ? AppColors.faintText : AppColors.alert,
                  ),
                ),
                PositionedDirectional(
                  bottom: 10,
                  start: 10,
                  child: StatusChip(
                    label: failed
                        ? l10n.sessionCameraProblem
                        : face
                        ? l10n.sessionFaceDetected
                        : l10n.sessionNoFace,
                    dotColor: face ? AppColors.primary : AppColors.peach,
                    background: AppColors.lilac,
                    textColor: AppColors.primary,
                  ),
                ),
              ],
              if (!failed)
                PositionedDirectional(
                  top: 10,
                  end: 10,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.35),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.swap_horiz_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pause, the timer and End session, at the bottom of the photo.
class SessionControls extends StatelessWidget {
  const SessionControls({
    required this.state,
    required this.onPause,
    required this.onEnd,
    super.key,
  });

  final RunSessionState state;
  final VoidCallback onPause;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RoundControl(
          icon: Icons.pause_rounded,
          tooltip: l10n.sessionPause,
          onPressed: onPause,
        ),
        const SizedBox(width: 12),
        Container(
          width: 230,
          height: 64,
          clipBehavior: Clip.antiAlias,
          decoration: ShapeDecoration(
            color: AppColors.primary,
            shape: StadiumBorder(
              side: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
            ),
          ),
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      formatClock(state.elapsed),
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      l10n.sessionTimeOf(formatClock(state.plannedDuration)),
                      style: const TextStyle(
                        color: AppColors.onStartCardMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              PositionedDirectional(
                start: 0,
                end: 0,
                bottom: 0,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FractionallySizedBox(
                    widthFactor: state.progress,
                    child: Container(
                      height: 4,
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        RoundControl(
          icon: Icons.stop_rounded,
          tooltip: l10n.sessionEnd,
          onPressed: onEnd,
        ),
      ],
    );
  }
}

/// Bottom corner card: which photo, its description and progress.
class PhotoInfoCard extends StatelessWidget {
  const PhotoInfoCard({required this.state, super.key});

  final RunSessionState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final photo = state.currentPhoto;
    final cameraOn =
        state.phase == RunSessionPhase.running && state.cameraFailure == null;
    return Container(
      width: 250,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.sessionPhotoOf(state.currentIndex + 1, state.photos.length),
            style: const TextStyle(color: AppColors.mutedText, fontSize: 12.5),
          ),
          const SizedBox(height: 4),
          if (photo != null)
            Text(
              // Typed by a relative: shown as typed, never translated.
              isolateTyped(photo.description),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 0; i < state.photos.length; i++) ...[
                if (i > 0) const SizedBox(width: 3),
                Expanded(
                  child: Container(
                    height: 3,
                    decoration: BoxDecoration(
                      color: i <= state.currentIndex
                          ? AppColors.primary
                          : AppColors.gridLine,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: cameraOn ? AppColors.alert : AppColors.faintText,
                  shape: BoxShape.circle,
                ),
                child: const SizedBox.square(dimension: 7),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  '${cameraOn ? l10n.sessionCameraOn : l10n.sessionCameraOff}'
                  ' · ${formatClock(state.elapsed)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
