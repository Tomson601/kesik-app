import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pl_PL');
  runApp(
    ProviderScope(
      // Network errors (e.g. unknown barcode) are shown to the user with a
      // retry button instead of being retried automatically.
      retry: (retryCount, error) => null,
      child: const KesikApp(),
    ),
  );
}
