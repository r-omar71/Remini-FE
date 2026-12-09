import 'package:material_ui/material_ui.dart';
import 'package:remini/core/theme/app_colors.dart';

/// Big cream pill with a label and a round play mark, like the dashboard's
/// Start session button. Greyed out while [onPressed] is null.
class SessionPillButton extends StatelessWidget {
  const SessionPillButton({
    required this.label,
    required this.onPressed,
    this.width = 320,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final double width;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: width,
        height: 56,
        decoration: ShapeDecoration(
          color: enabled
              ? AppColors.cream
              : Colors.white.withValues(alpha: 0.08),
          shape: const StadiumBorder(),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onPressed,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: enabled
                        ? AppColors.ink
                        : Colors.white.withValues(alpha: 0.35),
                  ),
                ),
                const SizedBox(width: 12),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: enabled
                        ? AppColors.primary
                        : Colors.white.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(
                    dimension: 28,
                    child: Icon(
                      Icons.play_arrow_rounded,
                      size: 18,
                      color: enabled
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.4),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small rounded label with a dot: "● Live", "● Face detected".
class StatusChip extends StatelessWidget {
  const StatusChip({
    required this.label,
    required this.dotColor,
    this.background = const Color(0x66332B40),
    this.textColor = Colors.white,
    super.key,
  });

  final String label;
  final Color dotColor;
  final Color background;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: ShapeDecoration(
        color: background,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
            child: const SizedBox.square(dimension: 8),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Round, see-through control on top of the photo (pause, end).
class RoundControl extends StatelessWidget {
  const RoundControl({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 64,
    this.color = AppColors.sessionControl,
    this.iconColor = Colors.white,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final double size;
  final Color color;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color,
        shape: CircleBorder(
          side: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox.square(
            dimension: size,
            child: Icon(icon, color: iconColor, size: size * 0.4),
          ),
        ),
      ),
    );
  }
}
