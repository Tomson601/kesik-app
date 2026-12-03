import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/models/json_utils.dart';
import '../../../core/models/nutriments.dart';
import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/macro_donut.dart';
import '../../settings/presentation/image_pack_providers.dart';
import '../domain/goal_calculator.dart';
import '../domain/user_profile.dart';
import 'profile_providers.dart';

enum _Step { welcome, images, goal, body, activity, summary }

/// First-run setup (goal, body data, activity, targets). With [initial] it
/// edits an existing profile and pops when saved.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.initial});

  final UserProfile? initial;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late final bool _editing = widget.initial != null;
  late int _index = 0;

  late GoalType _goal = widget.initial?.goal ?? GoalType.lose;
  late GoalPace _pace = widget.initial?.pace ?? GoalPace.normal;
  late Sex _sex = widget.initial?.sex ?? Sex.unspecified;
  late ActivityLevel _activity =
      widget.initial?.activity ?? ActivityLevel.light;

  late final _age = TextEditingController(
    text: widget.initial?.ageAt(DateTime.now())?.toString() ?? '',
  );
  late final _height = TextEditingController(
    text: _initialNumber(widget.initial?.heightCm),
  );
  late final _weight = TextEditingController(
    text: _initialNumber(widget.initial?.weightKg),
  );

  /// First run only: download the offline image pack after saving.
  bool _downloadImages = false;

  /// Hand-edited targets; null means "use the calculated ones".
  DailyGoals? _customGoals;
  bool _saving = false;

  static String _initialNumber(double? v) => v == null ? '' : formatNumber(v);

  List<_Step> get _steps => [
    if (!_editing) ...[_Step.welcome, _Step.images],
    _Step.goal,
    if (_goal != GoalType.none) ...[_Step.body, _Step.activity, _Step.summary],
  ];

  _Step get _step => _steps[_index];

  @override
  void dispose() {
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    super.dispose();
  }

  int? get _ageValue {
    final v = int.tryParse(_age.text.trim());
    return v != null && v >= BodyLimits.minAge && v <= BodyLimits.maxAge
        ? v
        : null;
  }

  double? _inRange(TextEditingController c, double min, double max) {
    final v = parseNullableDouble(c.text);
    return v != null && v >= min && v <= max ? v : null;
  }

  double? get _heightValue =>
      _inRange(_height, BodyLimits.minHeight, BodyLimits.maxHeight);
  double? get _weightValue =>
      _inRange(_weight, BodyLimits.minWeight, BodyLimits.maxWeight);

  bool get _bodyValid =>
      _ageValue != null && _heightValue != null && _weightValue != null;

  UserProfile get _draft => UserProfile(
    goal: _goal,
    pace: _pace,
    sex: _sex,
    birthYear: _ageValue == null ? null : DateTime.now().year - _ageValue!,
    heightCm: _heightValue,
    weightKg: _weightValue,
    activity: _activity,
  );

  bool get _canContinue => switch (_step) {
    _Step.body => _bodyValid,
    _ => true,
  };

  bool get _isLast => _index == _steps.length - 1;

  void _back() {
    if (_index > 0) {
      setState(() => _index--);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _next() async {
    if (!_canContinue || _saving) return;
    FocusScope.of(context).unfocus();
    if (_isLast) {
      await _save();
    } else {
      setState(() => _index++);
    }
  }

  Future<void> _save() async {
    final draft = _draft;
    final profile = _goal == GoalType.none
        ? draft.withoutGoals()
        : draft.copyWith(goals: _customGoals ?? calculateGoals(draft)?.goals);
    // Read before saving: the first save replaces this screen.
    final imagePack = !_editing && _downloadImages
        ? ref.read(imagePackProvider.notifier)
        : null;
    setState(() => _saving = true);
    try {
      await ref.read(profileProvider.notifier).save(profile);
      if (imagePack != null) unawaited(imagePack.download());
      if (!mounted) return;
      if (_editing) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(const SnackBar(content: Text(S.profileSaved)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text(S.genericError)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progressSteps = _steps.where((s) => s != _Step.welcome).toList();
    final progressIndex = progressSteps.indexOf(_step);
    final showBack = _index > 0 || _editing;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 56,
              child: Row(
                children: [
                  if (showBack)
                    IconButton(
                      tooltip: S.back,
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: _back,
                    )
                  else
                    const SizedBox(width: 48),
                  if (progressIndex >= 0)
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(
                            end: (progressIndex + 1) / progressSteps.length,
                          ),
                          duration: const Duration(milliseconds: 300),
                          builder: (context, v, _) =>
                              LinearProgressIndicator(value: v, minHeight: 6),
                        ),
                      ),
                    ),
                  const SizedBox(width: 24),
                ],
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0.05, 0),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey(_step),
                  child: _buildStep(context),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _canContinue && !_saving ? _next : null,
                  child: _saving
                      ? SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: theme.colorScheme.onPrimary,
                          ),
                        )
                      : Text(switch (_step) {
                          _Step.welcome => S.start,
                          _ when !_isLast => S.next,
                          _ when _editing => S.save,
                          _ => S.saveAndStart,
                        }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep(BuildContext context) => switch (_step) {
    _Step.welcome => const _WelcomeStep(),
    _Step.images => _StepScaffold(
      title: S.stepDataTitle,
      subtitle: S.stepDataBody,
      children: [
        _OptionCard(
          icon: Icons.cloud_outlined,
          title: S.dataOnlineTitle,
          subtitle: S.dataOnlineBody,
          selected: !_downloadImages,
          onTap: () => setState(() => _downloadImages = false),
        ),
        _OptionCard(
          icon: Icons.download_for_offline_outlined,
          title: S.dataOfflineTitle,
          subtitle: S.dataOfflineBody,
          selected: _downloadImages,
          onTap: () => setState(() => _downloadImages = true),
        ),
      ],
    ),
    _Step.goal => _StepScaffold(
      title: S.stepGoalTitle,
      subtitle: S.stepGoalBody,
      children: [
        for (final goal in GoalType.values)
          _OptionCard(
            icon: _goalIcon(goal),
            title: S.goalTitle(goal),
            subtitle: S.goalDescription(goal),
            selected: _goal == goal,
            onTap: () => setState(() {
              _goal = goal;
              _customGoals = null;
            }),
          ),
        if (_goal == GoalType.lose || _goal == GoalType.gain) ...[
          const SizedBox(height: 12),
          Text(S.pace, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final pace in GoalPace.values)
                ChoiceChip(
                  label: Text(S.paceLabel(pace)),
                  selected: _pace == pace,
                  onSelected: (_) => setState(() {
                    _pace = pace;
                    _customGoals = null;
                  }),
                ),
            ],
          ),
        ],
        if (_goal == GoalType.none) ...[
          const SizedBox(height: 12),
          Text(S.noGoalSummary, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ],
    ),
    _Step.body => _StepScaffold(
      title: S.stepBodyTitle,
      subtitle: S.stepBodyBody,
      children: [
        Text(S.sex, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        SegmentedButton<Sex>(
          showSelectedIcon: false,
          segments: [
            for (final sex in Sex.values)
              ButtonSegment(value: sex, label: Text(S.sexLabel(sex))),
          ],
          selected: {_sex},
          onSelectionChanged: (s) => setState(() {
            _sex = s.single;
            _customGoals = null;
          }),
        ),
        const SizedBox(height: 20),
        _NumberField(
          controller: _age,
          label: S.age,
          suffix: S.years,
          decimal: false,
          valid: _ageValue != null,
          error: S.invalidRange(BodyLimits.minAge, BodyLimits.maxAge, S.years),
          onChanged: () => setState(() => _customGoals = null),
        ),
        const SizedBox(height: 12),
        _NumberField(
          controller: _height,
          label: S.height,
          suffix: S.cm,
          valid: _heightValue != null,
          error: S.invalidRange(
            BodyLimits.minHeight.round(),
            BodyLimits.maxHeight.round(),
            S.cm,
          ),
          onChanged: () => setState(() => _customGoals = null),
        ),
        const SizedBox(height: 12),
        _NumberField(
          controller: _weight,
          label: S.weight,
          suffix: S.kg,
          valid: _weightValue != null,
          error: S.invalidRange(
            BodyLimits.minWeight.round(),
            BodyLimits.maxWeight.round(),
            S.kg,
          ),
          onChanged: () => setState(() => _customGoals = null),
        ),
      ],
    ),
    _Step.activity => _StepScaffold(
      title: S.stepActivityTitle,
      subtitle: S.stepActivityBody,
      children: [
        for (final level in ActivityLevel.values)
          _OptionCard(
            icon: _activityIcon(level),
            title: S.activityTitle(level),
            subtitle: S.activityDescription(level),
            selected: _activity == level,
            onTap: () => setState(() {
              _activity = level;
              _customGoals = null;
            }),
          ),
      ],
    ),
    _Step.summary => _SummaryStep(
      calculation: calculateGoals(_draft),
      custom: _customGoals,
      onCustomChanged: (g) => setState(() => _customGoals = g),
    ),
  };

  static IconData _goalIcon(GoalType goal) => switch (goal) {
    GoalType.lose => Icons.trending_down_rounded,
    GoalType.maintain => Icons.balance_rounded,
    GoalType.gain => Icons.trending_up_rounded,
    GoalType.none => Icons.edit_note_rounded,
  };

  static IconData _activityIcon(ActivityLevel level) => switch (level) {
    ActivityLevel.sedentary => Icons.chair_outlined,
    ActivityLevel.light => Icons.directions_walk_rounded,
    ActivityLevel.moderate => Icons.directions_bike_rounded,
    ActivityLevel.active => Icons.directions_run_rounded,
    ActivityLevel.veryActive => Icons.fitness_center_rounded,
  };
}

class _WelcomeStep extends StatelessWidget {
  const _WelcomeStep();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            const AppLogo(size: 120),
            const SizedBox(height: 28),
            Text(
              S.welcomeTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineLarge,
            ),
            const SizedBox(height: 12),
            Text(
              S.welcomeBody,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepScaffold extends StatelessWidget {
  const _StepScaffold({
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      children: [
        Text(title, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        ...children,
      ],
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: selected
            ? scheme.primaryContainer
            : theme.cardTheme.color ?? scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          side: BorderSide(
            color: selected ? scheme.primary : Colors.transparent,
            width: 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: selected
                        ? scheme.primary
                        : scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    color: selected
                        ? scheme.onPrimary
                        : scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleMedium),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedOpacity(
                  opacity: selected ? 1 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: scheme.primary,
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

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.label,
    required this.suffix,
    required this.valid,
    required this.error,
    required this.onChanged,
    this.decimal = true,
  });

  final TextEditingController controller;
  final String label;
  final String suffix;
  final bool valid;
  final String error;
  final VoidCallback onChanged;
  final bool decimal;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          decimal ? RegExp(r'[0-9.,]') : RegExp(r'[0-9]'),
        ),
      ],
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        errorText: controller.text.isEmpty || valid ? null : error,
      ),
      onChanged: (_) => onChanged(),
    );
  }
}

class _SummaryStep extends StatefulWidget {
  const _SummaryStep({
    required this.calculation,
    required this.custom,
    required this.onCustomChanged,
  });

  final GoalCalculation? calculation;
  final DailyGoals? custom;
  final ValueChanged<DailyGoals?> onCustomChanged;

  @override
  State<_SummaryStep> createState() => _SummaryStepState();
}

class _SummaryStepState extends State<_SummaryStep> {
  late bool _editing = widget.custom != null;
  late final _kcal = TextEditingController();
  late final _protein = TextEditingController();
  late final _fat = TextEditingController();
  late final _carbs = TextEditingController();

  DailyGoals? get _goals => widget.custom ?? widget.calculation?.goals;

  @override
  void initState() {
    super.initState();
    _fillControllers();
  }

  void _fillControllers() {
    final g = _goals;
    if (g == null) return;
    _kcal.text = g.kcal.round().toString();
    _protein.text = g.protein.round().toString();
    _fat.text = g.fat.round().toString();
    _carbs.text = g.carbs.round().toString();
  }

  @override
  void dispose() {
    _kcal.dispose();
    _protein.dispose();
    _fat.dispose();
    _carbs.dispose();
    super.dispose();
  }

  void _onEdited() {
    final kcal = parseNullableDouble(_kcal.text);
    final protein = parseNullableDouble(_protein.text);
    final fat = parseNullableDouble(_fat.text);
    final carbs = parseNullableDouble(_carbs.text);
    if (kcal == null || protein == null || fat == null || carbs == null) {
      return;
    }
    widget.onCustomChanged(
      DailyGoals(kcal: kcal, protein: protein, fat: fat, carbs: carbs),
    );
  }

  void _reset() {
    widget.onCustomChanged(null);
    setState(() => _editing = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(_fillControllers);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = MacroColors.of(context);
    final calc = widget.calculation;
    final goals = _goals;
    if (calc == null || goals == null) {
      return const _StepScaffold(
        title: S.stepSummaryTitle,
        subtitle: S.noGoalSummary,
        children: [],
      );
    }

    Widget macroField(
      TextEditingController c,
      String label,
      String suffix,
      Color color,
    ) => Expanded(
      child: TextField(
        controller: c,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          labelText: label,
          suffixText: suffix,
          prefixIcon: Icon(Icons.circle, size: 10, color: color),
          prefixIconConstraints: const BoxConstraints(minWidth: 28),
        ),
        onChanged: (_) => _onEdited(),
      ),
    );

    return _StepScaffold(
      title: S.stepSummaryTitle,
      subtitle: S.stepSummaryBody,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                MacroDonut(
                  size: 128,
                  nutriments: Nutriments(
                    protein: goals.protein,
                    fat: goals.fat,
                    carbs: goals.carbs,
                  ),
                  center: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        formatInteger(goals.kcal),
                        style: theme.textTheme.headlineSmall,
                      ),
                      Text(S.kcal, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _GoalRow(S.protein, goals.protein, colors.protein),
                      _GoalRow(S.fat, goals.fat, colors.fat),
                      _GoalRow(S.carbs, goals.carbs, colors.carbs),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (calc.clampedToMinimum && widget.custom == null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              S.clampedWarning(calc.goals.kcal.round()),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        Text(
          '${S.bmrLabel}: ${formatKcal(calc.bmr)}\n'
          '${S.tdeeLabel}: ${formatKcal(calc.tdee)}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        if (!_editing)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _editing = true),
              icon: const Icon(Icons.tune_rounded),
              label: const Text(S.adjust),
            ),
          )
        else ...[
          const SizedBox(height: 4),
          Row(children: [macroField(_kcal, S.energy, S.kcal, colors.kcal)]),
          const SizedBox(height: 10),
          Row(
            children: [
              macroField(_protein, S.protein, 'g', colors.protein),
              const SizedBox(width: 8),
              macroField(_fat, S.fat, 'g', colors.fat),
            ],
          ),
          const SizedBox(height: 10),
          Row(children: [macroField(_carbs, S.carbs, 'g', colors.carbs)]),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _reset,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text(S.recalculate),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Text(
          S.disclaimer,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.outline,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow(this.label, this.grams, this.color);

  final String label;
  final double grams;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          Text(
            '${grams.round()} g',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
