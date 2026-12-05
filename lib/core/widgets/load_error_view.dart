import 'package:material_ui/material_ui.dart';
import 'package:remini/core/network/api_error_text.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// "Couldn't load" message with the translated backend error and a
/// Try again button.
class LoadErrorView extends StatelessWidget {
  const LoadErrorView({
    required this.title,
    required this.errorCode,
    required this.onRetry,
    super.key,
  });

  final String title;
  final String? errorCode;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: AppColors.lavender,
            ),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              l10n.apiError(errorCode),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.mutedText,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: onRetry, child: Text(l10n.dashboardRetry)),
          ],
        ),
      ),
    );
  }
}
