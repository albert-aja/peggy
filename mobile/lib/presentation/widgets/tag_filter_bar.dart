import 'package:flutter/material.dart';
import 'package:peggy/data/models/transaction_search_filter.dart';

/// Multi-select `#tag` chip bar. Renders nothing when there are no tags.
class TagFilterBar extends StatelessWidget {
  final List<String> availableTags;
  final Set<String> selected;
  final ValueChanged<String> onToggle;
  final EdgeInsetsGeometry padding;
  final TagMatchMode matchMode;
  final ValueChanged<TagMatchMode>? onMatchModeChanged;

  const TagFilterBar({
    super.key,
    required this.availableTags,
    required this.selected,
    required this.onToggle,
    this.matchMode = TagMatchMode.any,
    this.onMatchModeChanged,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
  });

  @override
  Widget build(BuildContext context) {
    // Keep selected tags visible even if no active transaction uses them anymore.
    final tags = <String>[
      ...availableTags,
      ...selected.where((t) => !availableTags.contains(t)),
    ];
    if (tags.isEmpty) return const SizedBox.shrink();
    final primary = Theme.of(context).primaryColor;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: [
          if (selected.isNotEmpty && onMatchModeChanged != null)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: DropdownButton<TagMatchMode>(
                value: matchMode,
                items: const [
                  DropdownMenuItem(
                    value: TagMatchMode.any,
                    child: Text('Any tag'),
                  ),
                  DropdownMenuItem(
                    value: TagMatchMode.all,
                    child: Text('All tags'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) onMatchModeChanged!(value);
                },
              ),
            ),
          for (final tag in tags)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: FilterChip(
                key: ValueKey('tag_chip_$tag'),
                label: Text('#$tag', style: const TextStyle(fontSize: 12)),
                selected: selected.contains(tag),
                visualDensity: VisualDensity.compact,
                selectedColor: primary.withValues(alpha: 0.18),
                onSelected: (_) => onToggle(tag),
              ),
            ),
        ],
      ),
    );
  }
}
