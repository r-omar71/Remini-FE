import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/core/layout/breakpoints.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/features/patient_dashboard/bloc/all_sessions_bloc.dart';
import 'package:remini/features/patient_dashboard/models/session_summary.dart';
import 'package:remini/features/patient_dashboard/widgets/session_row.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// "December 2026 ........ 3 sessions" followed by that month's rows.
class SessionMonthGroup extends StatelessWidget {
  const SessionMonthGroup({
    required this.group,
    required this.size,
    required this.onSessionTap,
    super.key,
  });

  final SessionMonth group;
  final ScreenSize size;
  final ValueChanged<SessionSummary> onSessionTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final monthName = (DateFormat.yMMMM(
      locale,
    )..useNativeDigits = false).format(group.month);
    const headerStyle = TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w500,
      color: AppColors.mutedText,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 2),
          child: Row(
            children: [
              Expanded(child: Text(monthName, style: headerStyle)),
              Text(
                l10n.allSessionsCount(group.sessions.length),
                style: headerStyle.copyWith(fontWeight: FontWeight.w400),
              ),
            ],
          ),
        ),
        for (final (i, session) in group.sessions.indexed) ...[
          if (i > 0) const Divider(),
          SessionRow(
            session: session,
            size: size,
            onTap: () => onSessionTap(session),
          ),
        ],
      ],
    );
  }
}
