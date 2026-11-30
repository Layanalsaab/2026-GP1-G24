import 'package:flutter/material.dart';

import '../../icons/app_icons.dart';
import '../../motion/motion.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_metrics.dart';
import '../../theme/app_text.dart';

class _HoverBuilder extends StatefulWidget {
  const _HoverBuilder({required this.builder});

  final Widget Function(BuildContext context, bool hovering) builder;

  @override
  State<_HoverBuilder> createState() => _HoverBuilderState();
}

class _HoverBuilderState extends State<_HoverBuilder> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => _hover = true),
    onExit: (_) => setState(() => _hover = false),
    child: widget.builder(context, _hover),
  );
}

class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.onDark : AppColors.mossText;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: _HoverBuilder(
        builder: (context, hovering) => Pressable(
          scale: PressScale.chip,
          onTap: onTap,
          child: AnimatedContainer(
            duration: Motion.dur(context, Motion.color),
            curve: Curves.ease,
            height: 34,
            padding: EdgeInsets.only(left: selected ? 12 : 16, right: 16),
            decoration: BoxDecoration(
              color: selected ? AppColors.moss600 : AppColors.moss50,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: selected
                    ? AppColors.mossText
                    : (hovering && onTap != null
                          ? AppColors.borderStrong
                          : const Color(0x008C918D)),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected) ...[
                  Pop(
                    key: const ValueKey('chip-check'),
                    child: AppIcon.filled(AppIcons.check, size: 16, color: fg),
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: AnimatedDefaultTextStyle(
                    duration: Motion.dur(context, Motion.color),
                    style: AppText.chip.copyWith(color: fg),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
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

class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: _HoverBuilder(
        builder: (context, hovering) => Pressable(
          scale: PressScale.chip,
          onTap: onTap,
          child: AnimatedContainer(
            duration: Motion.dur(context, Motion.color),
            curve: Curves.ease,
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: selected ? AppColors.green : AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: selected
                    ? AppColors.green
                    : (hovering && onTap != null
                          ? AppColors.borderStrong
                          : AppColors.border),
              ),
            ),
            child: Center(
              widthFactor: 1,
              child: AnimatedDefaultTextStyle(
                duration: Motion.dur(context, Motion.color),
                style: AppText.sans(
                  size: 13,
                  weight: FontWeight.w600,
                  color: selected ? AppColors.onDark : AppColors.grey,
                ),
                child: Text(label),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RangeControl extends StatelessWidget {
  const RangeControl({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.mutedFill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == selectedIndex,
                label: labels[i],
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(i),
                  child: AnimatedContainer(
                    duration: Motion.dur(context, Motion.color),
                    curve: Curves.ease,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == selectedIndex
                          ? AppColors.surface
                          : const Color(0x00FFFFFF),
                      borderRadius: BorderRadius.circular(9),
                      boxShadow: i == selectedIndex
                          ? AppShadow.rangeThumb
                          : const [],
                    ),
                    child: AnimatedDefaultTextStyle(
                      duration: Motion.dur(context, Motion.color),
                      style: AppText.sans(
                        size: 13,
                        weight: FontWeight.w600,
                        color: i == selectedIndex
                            ? AppColors.greenText
                            : AppColors.grey,
                      ),
                      child: Text(labels[i]),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
