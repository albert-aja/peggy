import 'package:flutter/material.dart';
import 'package:peggy/core/utils/tag_utils.dart';

/// Completes the hashtag at the caret without replacing the surrounding note.
class TagAutocomplete extends StatelessWidget {
  final TextEditingController controller;
  final List<String> tags;
  final VoidCallback onSelected;

  const TagAutocomplete({
    super.key,
    required this.controller,
    required this.tags,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final caret = value.selection.baseOffset;
        if (!value.selection.isCollapsed ||
            caret < 0 ||
            caret > value.text.length) {
          return const SizedBox.shrink();
        }
        final prefix = RegExp(
          r'(?<![\p{L}\p{N}_#&/])#([\p{L}\p{N}_]{0,40})$',
          unicode: true,
        ).firstMatch(value.text.substring(0, caret));
        if (prefix == null) return const SizedBox.shrink();
        final query = prefix.group(1)!.toLowerCase();
        final start = caret - query.length - 1;
        final suffix = RegExp(
          r'^[\p{L}\p{N}_]*',
          unicode: true,
        ).firstMatch(value.text.substring(caret))!.group(0)!;
        final matches = tags
            .where((tag) => TagUtils.isValid(tag) && tag.startsWith(query))
            .take(6)
            .toList();
        if (matches.isEmpty) return const SizedBox.shrink();
        return Card(
          key: const ValueKey('tag_autocomplete'),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final tag in matches)
                ListTile(
                  dense: true,
                  title: Text('#$tag'),
                  onTap: () {
                    final text = value.text.replaceRange(
                      start,
                      caret + suffix.length,
                      '#$tag',
                    );
                    controller.value = TextEditingValue(
                      text: text,
                      selection: TextSelection.collapsed(
                        offset: start + tag.length + 1,
                      ),
                    );
                    onSelected();
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}
