import 'package:material_ui/material_ui.dart';
import 'package:remini/core/layout/breakpoints.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/core/theme/app_theme.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// "Ready for a session?" card with the Start session button.
///
/// Tall next to the chart on landscape tablets, wide with the button at the
/// end on portrait tablets, and stacked on phones.
///
/// Sessions run only on a tablet (UC-13 A7). With [tabletOnly] set (on a
/// phone) the button is greyed out, and tapping it shows a gentle note to use
/// the tablet instead of starting a session.
class StartSessionCard extends StatelessWidget {
  const StartSessionCard({
    required this.size,
    required this.onStart,
    this.tabletOnly = false,
    super.key,
  });

  final ScreenSize size;
  final VoidCallback onStart;
  final bool tabletOnly;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final title = Text(
      l10n.dashboardStartTitle,
      style: theme.textTheme.headlineSmall?.copyWith(
        color: Colors.white,
        fontSize: switch (size) {
          ScreenSize.tabletLandscape => 25,
          ScreenSize.tabletPortrait => 21,
          ScreenSize.phone => 19,
        },
      ),
    );
    final body = Text(
      l10n.dashboardStartBody,
      overflow: TextOverflow.fade,
      maxLines: size.isPhone ? 2 : null,
      style: TextStyle(
        fontSize: size.isPhone ? 13 : 13.5,
        height: 1.45,
        color: AppColors.onStartCardMuted,
      ),
    );
    final button = _StartButton(
      label: l10n.dashboardStartButton,
      onTap: tabletOnly ? () => showUseTabletNote(context) : onStart,
      compact: size.isPhone,
      locked: tabletOnly,
    );

    final Widget content = switch (size) {
      ScreenSize.tabletLandscape => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 220),
            child: title,
          ),
          const SizedBox(height: 14),
          // Gives way first if a long translation or large text needs room.
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.topStart,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 210),
                child: body,
              ),
            ),
          ),
          const SizedBox(height: 16),
          button,
        ],
      ),
      ScreenSize.tabletPortrait => Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [title, const SizedBox(height: 8), body],
            ),
          ),
          const SizedBox(width: 24),
          button,
        ],
      ),
      ScreenSize.phone => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          title,
          const SizedBox(height: 4),
          body,
          const SizedBox(height: 14),
          button,
        ],
      ),
    };

    return Container(
      padding: size.isPhone
          ? const EdgeInsets.fromLTRB(18, 16, 18, 18)
          : const EdgeInsets.all(26),
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(AppTheme.cardRadius)),
        // The one soft gradient on the dashboard, deep plum to violet.
        gradient: LinearGradient(
          begin: AlignmentDirectional.bottomStart,
          end: AlignmentDirectional.topEnd,
          colors: [AppColors.startCardDeep, AppColors.primary],
        ),
      ),
      child: content,
    );
  }
}

/// Soft note shown when Start session is tapped on a phone.
Future<void> showUseTabletNote(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  final theme = Theme.of(context);
  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppTheme.cardRadius)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.positiveBackground,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(
                  dimension: 56,
                  child: Icon(
                    Icons.tablet_mac_rounded,
                    color: AppColors.primary,
                    size: 28,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.dashboardUseTabletTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.dashboardUseTabletBody,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.mutedText,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.dashboardUseTabletOk),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _StartButton extends StatefulWidget {
  const _StartButton({
    required this.label,
    required this.onTap,
    required this.compact,
    required this.locked,
  });

  final String label;
  final VoidCallback onTap;

  /// Greyed out: sessions can't start on this device.
  final bool locked;

  /// Smaller on phones, still a full 48 px touch target.
  final bool compact;

  @override
  State<_StartButton> createState() => _StartButtonState();
}

class _StartButtonState extends State<_StartButton> {
  bool _pressed = false;

  void _setPressed(bool value) => setState(() => _pressed = value);

  @override
  Widget build(BuildContext context) {
    final locked = widget.locked;
    return Semantics(
      button: true,
      hint: locked
          ? AppLocalizations.of(context).dashboardUseTabletTitle
          : null,
      child: GestureDetector(
        onTapDown: (_) => _setPressed(true),
        onTapCancel: () => _setPressed(false),
        onTapUp: (_) => _setPressed(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1,
          duration: const Duration(milliseconds: 120),
          child: Container(
            height: widget.compact ? 48 : AppTheme.minTouchTarget,
            padding: EdgeInsetsDirectional.only(
              start: widget.compact ? 18 : 22,
              end: widget.compact ? 9 : 12,
            ),
            decoration: ShapeDecoration(
              // Grey and see-through when locked, so it reads as unavailable.
              color: locked
                  ? Colors.white.withValues(alpha: 0.22)
                  : AppColors.cream,
              shape: const StadiumBorder(),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.label,
                  style: TextStyle(
                    color: locked
                        ? Colors.white.withValues(alpha: 0.6)
                        : AppColors.ink,
                    fontSize: widget.compact ? 15 : 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(width: widget.compact ? 10 : 12),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: locked
                        ? Colors.white.withValues(alpha: 0.25)
                        : AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(
                    dimension: widget.compact ? 28 : 30,
                    child: Icon(
                      Icons.play_arrow_rounded,
                      color: locked
                          ? Colors.white.withValues(alpha: 0.75)
                          : Colors.white,
                      size: 18,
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
