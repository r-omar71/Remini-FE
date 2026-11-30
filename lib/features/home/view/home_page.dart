import 'package:material_ui/material_ui.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// Placeholder start screen, empty on purpose. Replace it with the real start
/// screen when it's designed.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static const routePath = '/';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).appTitle)),
    );
  }
}
