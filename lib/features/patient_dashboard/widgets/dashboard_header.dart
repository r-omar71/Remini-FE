import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/app/locale_cubit.dart';
import 'package:remini/core/config/app_config.dart';
import 'package:remini/core/layout/breakpoints.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// Logo, language switch, notifications and the caregiver chip.
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    required this.size,
    required this.onNotificationsPressed,
    super.key,
  });

  final ScreenSize size;
  final VoidCallback onNotificationsPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        const _Brand(),
        const Spacer(),
        CircleIconButton(
          icon: Icons.language_rounded,
          tooltip: l10n.dashboardLanguageTooltip,
          onPressed: () => context.read<LocaleCubit>().toggle(
            Localizations.localeOf(context),
          ),
        ),
        SizedBox(width: size.isPhone ? 8 : 12),
        CircleIconButton(
          icon: Icons.notifications_none_rounded,
          tooltip: l10n.dashboardNotificationsTooltip,
          showDot: true,
          onPressed: onNotificationsPressed,
        ),
        SizedBox(width: size.isPhone ? 8 : 12),
        _CaregiverChip(compact: size.isPhone),
      ],
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/images/remi_mark.png',
          height: 30,
          excludeFromSemantics: true,
        ),
        const SizedBox(width: 10),
        // The brand name is never translated.
        Text(
          AppConfig.brandName,
          textDirection: TextDirection.ltr,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 22,
            letterSpacing: -0.3,
          ),
        ),
      ],
    );
  }
}

/// A round, flat button with an icon, as used in the header.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.showDot = false,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  /// Small dot for "something new".
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.card,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox.square(
            dimension: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(icon, size: 21, color: AppColors.ink),
                if (showDot)
                  const PositionedDirectional(
                    top: 12,
                    end: 13,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.neutral,
                        shape: BoxShape.circle,
                        border: Border.fromBorderSide(
                          BorderSide(color: AppColors.card, width: 1.5),
                        ),
                      ),
                      child: SizedBox.square(dimension: 8),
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

/// Shows the role only, with a plain person avatar. Sprint 1 has no
/// accounts, so there is no name to show; the caregiver's name and initials
/// come back with `GET /me` in Sprint 2.
class _CaregiverChip extends StatelessWidget {
  const _CaregiverChip({required this.compact});

  /// Phones show the avatar only.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final avatar = Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Color(0xFF856EBE),
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.person_rounded, size: 20, color: Colors.white),
    );
    return Tooltip(
      message: l10n.dashboardCaregiverRole,
      child: Container(
        height: 48,
        padding: EdgeInsetsDirectional.only(start: 6, end: compact ? 6 : 18),
        decoration: const ShapeDecoration(
          color: AppColors.card,
          shape: StadiumBorder(),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            avatar,
            if (!compact) ...[
              const SizedBox(width: 10),
              Text(
                l10n.dashboardCaregiverRole,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
