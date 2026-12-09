import 'package:material_ui/material_ui.dart';
import 'package:remini/features/session/models/session_photo.dart';

/// The photo, filling the whole screen. Shows a soft tinted stand-in while
/// it loads or when it can't be loaded (the mock photo links don't exist).
class SessionPhotoView extends StatelessWidget {
  const SessionPhotoView({required this.photo, this.index = 0, super.key});

  final SessionPhoto photo;

  /// Position in the session (0, 1, 2 ...); picks the stand-in's tint.
  final int index;

  static const _tints = [
    [Color(0xFF8C7462), Color(0xFF3E3238)],
    [Color(0xFF7E8478), Color(0xFF34363A)],
    [Color(0xFF9C7A86), Color(0xFF3B2F40)],
    [Color(0xFF7A8C94), Color(0xFF2F3540)],
  ];

  @override
  Widget build(BuildContext context) {
    final colors = _tints[index % _tints.length];
    final standIn = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Center(
        child: Icon(
          Icons.photo_outlined,
          size: 96,
          color: Colors.white.withValues(alpha: 0.25),
        ),
      ),
    );
    return Image.network(
      photo.imageUrl,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      excludeFromSemantics: true,
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : standIn,
      errorBuilder: (context, error, stack) => standIn,
    );
  }
}
