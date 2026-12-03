import 'package:material_ui/material_ui.dart';

import 'core/strings.dart';
import 'core/theme/app_theme.dart';
import 'features/diary/presentation/diary_screen.dart';

class KesikApp extends StatelessWidget {
  const KesikApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: S.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: const DiaryScreen(),
    );
  }
}
