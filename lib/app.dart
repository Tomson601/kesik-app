import 'package:material_ui/material_ui.dart';

import 'core/strings.dart';
import 'features/diary/presentation/diary_screen.dart';

class KesikApp extends StatelessWidget {
  const KesikApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: S.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3A8D5C)),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3A8D5C),
          brightness: Brightness.dark,
        ),
      ),
      home: const DiaryScreen(),
    );
  }
}
