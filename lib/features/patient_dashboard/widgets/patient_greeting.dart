import 'package:material_ui/material_ui.dart';
import 'package:remini/core/layout/breakpoints.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/features/patient_dashboard/models/patient.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// The patient's name (as typed) and a short line about them.
class PatientGreeting extends StatelessWidget {
  const PatientGreeting({
    required this.patient,
    required this.memoryBankSize,
    required this.size,
    super.key,
  });

  final Patient patient;
  final int memoryBankSize;
  final ScreenSize size;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final age = patient.ageOn(DateTime.now());
    final details = [
      l10n.dashboardWelcomeBack,
      if (age != null) l10n.dashboardAge(age),
      l10n.dashboardMemoryBank(memoryBankSize),
    ].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          patient.name,
          style: theme.textTheme.headlineLarge?.copyWith(
            fontSize: size.isPhone ? 30 : 38,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          details,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppColors.mutedText,
          ),
        ),
      ],
    );
  }
}
