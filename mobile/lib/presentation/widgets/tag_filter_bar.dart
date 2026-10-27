import 'package:flutter/material.dart';

/// Multi-select `#tag` chip bar. Renders nothing when there are no tags.
class TagFilterBar extends StatelessWidget {
  final List<String> availableTags;
  final Set<String> selected;
  final ValueChanged<String> onToggle;
  final EdgeInsetsGeometry padding;

  const TagFilterBar({
    super.key,
    required this.availableTags,
    required this.selected,
    required this.onToggle,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
  });

  @override
  Widget build(BuildContext context) {
    // Keep selected tags visible even if no active transaction uses them anymore.
    final tags = <String>[...availableTags, ...selected.where((t) => !availableTags.contains(t))];
    if (tags.isEmpty) return const SizedBox.shrink();
    final primary = Theme.of(context).primaryColor;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: [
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
