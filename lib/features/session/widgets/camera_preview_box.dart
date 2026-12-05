import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/features/session/models/camera_reading.dart';
import 'package:remini/features/session/repository/camera_service.dart';
import 'package:remini/features/session/widgets/face_guide_painter.dart';
import 'package:remini/features/session/widgets/session_buttons.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// The front camera picture with the face oval (Figma 1c and 1d): Live chip
/// and face position at the top, a hint at the bottom.
///
/// The picture itself comes from the `CameraService`: a dark stand-in from
/// the fake camera today, the live preview once the real camera is in.
class CameraPreviewBox extends StatelessWidget {
  const CameraPreviewBox({
    required this.reading,
    this.failure,
    this.onRetry,
    super.key,
  });

  final CameraReading reading;

  /// When set, the camera isn't working: shows why, with Try again.
  final CameraFailure? failure;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final failure = this.failure;
    if (failure != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: ColoredBox(
          color: const Color(0xFF2A2236),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.videocam_off_outlined,
                    size: 44,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    switch (failure) {
                      CameraFailure.permissionDenied =>
                        l10n.cameraErrorPermission,
                      CameraFailure.noCamera => l10n.cameraErrorNoCamera,
                      CameraFailure.unknown => l10n.cameraErrorGeneric,
                    },
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                  ),
                  if (failure != CameraFailure.noCamera) ...[
                    const SizedBox(height: 16),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.lavender,
                      ),
                      onPressed: onRetry,
                      child: Text(l10n.dashboardRetry),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }
    final good = reading.faceInPosition;
    final accent = good ? AppColors.lavender : AppColors.peach;

    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: Stack(
        fit: StackFit.expand,
        children: [
          context.read<CameraService>().buildPreview(context),
          // The face glides into the oval when it gets there.
          TweenAnimationBuilder<Offset>(
            tween: Tween(end: good ? Offset.zero : const Offset(0.14, 0.1)),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOut,
            builder: (context, shift, _) => CustomPaint(
              painter: FaceGuidePainter(
                faceDetected: reading.faceDetected,
                inPosition: good,
                faceShift: shift,
              ),
            ),
          ),
          if (!reading.faceDetected)
            Center(
              child: Text(
                l10n.cameraLookingForFace,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 15,
                ),
              ),
            ),
          PositionedDirectional(
            top: 24,
            start: 24,
            child: StatusChip(
              label: l10n.cameraLive,
              dotColor: AppColors.liveDot,
              background: Colors.white.withValues(alpha: 0.12),
            ),
          ),
          PositionedDirectional(
            top: 24,
            end: 24,
            child: _PositionChip(
              label: good
                  ? l10n.cameraFacePositionGood
                  : l10n.cameraFacePositionAdjust,
              color: accent,
            ),
          ),
          PositionedDirectional(
            bottom: 22,
            start: 24,
            end: 24,
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _HintChip(
                  key: ValueKey(good),
                  label: good
                      ? l10n.cameraHintFaceGood
                      : l10n.cameraHintMoveFace,
                  good: good,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "◉ Face position: adjust / good" in the top corner.
class _PositionChip extends StatelessWidget {
  const _PositionChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      height: 32,
      padding: const EdgeInsetsDirectional.fromSTEB(7, 0, 14, 0),
      decoration: ShapeDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 18,
            height: 18,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.3),
              shape: BoxShape.circle,
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// The hint at the bottom: peach while adjusting, violet when ready.
class _HintChip extends StatelessWidget {
  const _HintChip({required this.label, required this.good, super.key});

  final String label;
  final bool good;

  @override
  Widget build(BuildContext context) {
    final text = good ? Colors.white : AppColors.ink;
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: ShapeDecoration(
        color: good ? AppColors.primary : AppColors.peach,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(color: text, shape: BoxShape.circle),
            child: const SizedBox.square(dimension: 10),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              color: text,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
