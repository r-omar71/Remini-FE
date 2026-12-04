import 'package:material_ui/material_ui.dart';

/// Small rounded photo. Shows a soft tinted tile while loading, or when the
/// photo can't be loaded (the mock data's photo links don't exist yet).
class MemoryThumbnail extends StatelessWidget {
  const MemoryThumbnail({
    required this.imageUrl,
    required this.seed,
    this.width = 52,
    this.height = 40,
    super.key,
  });

  final String imageUrl;

  /// Picks the placeholder tint, so rows don't all look the same.
  final int seed;
  final double width;
  final double height;

  static const _tints = [
    [Color(0xFFD9A58A), Color(0xFF8E6A72)],
    [Color(0xFFC9C3B8), Color(0xFF8A8578)],
    [Color(0xFFE8B4A0), Color(0xFF9C6E91)],
    [Color(0xFFB9C8C4), Color(0xFF6E7F62)],
  ];

  @override
  Widget build(BuildContext context) {
    final colors = _tints[seed % _tints.length];
    final placeholder = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: const Center(
        child: Icon(Icons.photo_outlined, size: 16, color: Colors.white70),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: width,
        height: height,
        child: Image.network(
          imageUrl,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          loadingBuilder: (context, child, progress) =>
              progress == null ? child : placeholder,
          errorBuilder: (context, error, stack) => placeholder,
        ),
      ),
    );
  }
}
