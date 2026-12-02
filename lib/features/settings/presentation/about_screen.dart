import 'package:material_ui/material_ui.dart';

import '../../../core/app_info.dart';
import '../../../core/strings.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text(S.about)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(S.appName, style: theme.textTheme.headlineMedium),
          Text('${S.version} ${AppInfo.appVersion}'),
          const SizedBox(height: 24),
          Text(S.dataSourceTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text(S.dataSourceBody),
        ],
      ),
    );
  }
}
