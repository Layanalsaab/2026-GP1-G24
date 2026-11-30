import 'package:flutter/material.dart';

import '../../../helpers/open_link.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';

/// A 2-column grid of small cream boxes (label over value).
class BoxGrid extends StatelessWidget {
  const BoxGrid({
    super.key,
    required this.items,
    this.wrap = const {},
    this.links = const {},
  });

  final Set<String> links;

  final Set<String> wrap;

  /// (label, value) pairs.
  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      if (i > 0) rows.add(const SizedBox(height: 8));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _Box(
                  items[i].$1,
                  items[i].$2,
                  wrap.contains(items[i].$1),
                  links.contains(items[i].$1),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: i + 1 < items.length
                    ? _Box(
                        items[i + 1].$1,
                        items[i + 1].$2,
                        wrap.contains(items[i + 1].$1),
                        links.contains(items[i + 1].$1),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

class _Box extends StatelessWidget {
  const _Box(this.label, this.value, this.wrap, this.link);

  final bool link;
  final bool wrap;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final empty = value.trim().isEmpty;
    final opens = link && !empty;
    final box = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.boxFill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.sans(size: 12.5, color: AppColors.grey)),
          const SizedBox(height: 2),
          Text(
            empty ? 'Not added yet' : value.trim(),
            maxLines: wrap ? null : 2,
            overflow: wrap ? TextOverflow.visible : TextOverflow.ellipsis,
            style:
                AppText.sans(
                  size: 15,
                  height: 20,
                  weight: FontWeight.w600,
                  color: empty
                      ? AppColors.hint
                      : (opens ? AppColors.mossText : AppColors.ink),
                ).copyWith(
                  decoration: opens ? TextDecoration.underline : null,
                  decorationColor: AppColors.mossText,
                ),
          ),
        ],
      ),
    );
    if (!opens) return box;
    // A web address: tapping it opens the real website.
    return Semantics(
      button: true,
      link: true,
      label: '$label, ${value.trim()}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => openExternalLink(value),
        child: box,
      ),
    );
  }
}
