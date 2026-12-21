import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/strings.dart';
import '../calendar/presentation/calendar_screen.dart';
import '../diary/presentation/diary_screen.dart';
import '../tracking/presentation/tracking_providers.dart';
import '../training/presentation/training_providers.dart';
import '../training/presentation/training_screen.dart';

/// Bottom navigation between the diary, the calendar and the workouts.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  var _index = 0;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Water or creatine may have been added from a notification (or a
    // watch) while the app was in the background.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        ref.read(trackingControllerProvider).refresh();
        ref.invalidate(workoutChecksProvider);
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [DiaryScreen(), CalendarScreen(), TrainingScreen()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu_outlined),
            selectedIcon: Icon(Icons.restaurant_menu_rounded),
            label: S.navDiary,
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: S.navCalendar,
          ),
          NavigationDestination(
            icon: Icon(Icons.fitness_center_outlined),
            selectedIcon: Icon(Icons.fitness_center_rounded),
            label: S.navTraining,
          ),
        ],
      ),
    );
  }
}
