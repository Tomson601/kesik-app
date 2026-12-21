import 'package:material_ui/material_ui.dart';

import '../domain/store.dart';

/// A small colored square with the store's letters, e.g. green "Ż".
class StoreBadge extends StatelessWidget {
  const StoreBadge(this.store, {super.key, this.size = 18});

  final Store store;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: store.name,
      child: Semantics(
        label: store.name,
        excludeSemantics: true,
        child: Container(
          height: size,
          constraints: BoxConstraints(minWidth: size),
          padding: EdgeInsets.symmetric(horizontal: size * 0.18),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Color(store.color),
            borderRadius: BorderRadius.circular(size * 0.28),
          ),
          child: Text(
            store.short,
            maxLines: 1,
            style: TextStyle(
              color: Color(store.textColor),
              fontSize: size * 0.58,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}

/// Badges for store [ids] (unknown ids are skipped), at most [max] of them
/// followed by "+n".
class StoreBadges extends StatelessWidget {
  const StoreBadges(this.ids, {super.key, this.size = 18, this.max = 3});

  final List<String> ids;
  final double size;
  final int max;

  @override
  Widget build(BuildContext context) {
    final list = storesFor(ids);
    if (list.isEmpty) return const SizedBox.shrink();
    final shown = list.take(max).toList();
    final rest = list.length - shown.length;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final s in shown) ...[
          StoreBadge(s, size: size),
          SizedBox(width: size * 0.22),
        ],
        if (rest > 0)
          Text(
            '+$rest',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

/// Horizontal row of store filter chips; null means all stores.
class StoreFilterBar extends StatelessWidget {
  const StoreFilterBar({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.allLabel,
  });

  final String? selected;
  final ValueChanged<String?> onSelected;
  final String allLabel;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ChoiceChip(
              label: Text(allLabel),
              selected: selected == null,
              showCheckmark: false,
              onSelected: (_) => onSelected(null),
            ),
          ),
          for (final s in stores)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                avatar: StoreBadge(s, size: 18),
                label: Text(s.name),
                selected: selected == s.id,
                showCheckmark: false,
                onSelected: (on) => onSelected(on ? s.id : null),
              ),
            ),
        ],
      ),
    );
  }
}
