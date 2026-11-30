import 'package:flutter/material.dart';

import '../../icons/app_icons.dart';
import '../../motion/motion.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_metrics.dart';
import '../../theme/app_text.dart';
import '../lists/press_surface.dart';
import 'pin_city.dart';

/// Paragraph text inside profile cards.
class ProfileText extends StatelessWidget {
  const ProfileText(this.text, {super.key, this.muted = false});

  final String text;

  /// Grey variant used for empty hints ("No startups yet.").
  final bool muted;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: muted
        ? AppText.paragraph.copyWith(color: AppColors.metaText)
        : AppText.paragraph,
  );
}

class ProfileSection extends StatelessWidget {
  const ProfileSection({
    super.key,
    required this.title,
    required this.child,
    this.actionLabel,
    this.onAction,
    this.rise = true,
    this.delay = Duration.zero,
  });

  final String title;
  final Widget child;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool rise;
  final Duration delay;

  /// How far the content is indented under the heading.
  static const double contentIndent = 12;

  @override
  Widget build(BuildContext context) {
    final section = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadow.homeCard,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: AppText.sectionTitle),
                ),
              ),
              if (actionLabel != null)
                Semantics(
                  button: true,
                  label: actionLabel,
                  excludeSemantics: true,
                  onTap: onAction,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onAction,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        actionLabel!,
                        style: AppText.sans(
                          size: 13.5,
                          color: AppColors.mossText,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: contentIndent),
            child: child,
          ),
        ],
      ),
    );
    if (!rise) return section;
    return Rise(delay: delay, child: section);
  }
}

class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.icon,
  });

  final String label;
  final String value;

  /// Filled AppIcons path.
  final String? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          if (icon != null) ...[
            AppIcon.filled(icon!, size: 20, color: AppColors.metaText),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: AppText.sans(size: 12, color: AppColors.hint),
                ),
                Text(
                  value,
                  style: AppText.sans(size: 15, weight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A tappable list row: leading avatar, title + subtitle and a chevron.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.city,
    this.onTap,
    this.showDivider = false,
  });

  final Widget leading;
  final String title;
  final String? subtitle;

  /// A city, shown after the subtitle with its pin.
  final String? city;
  final VoidCallback? onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final chevron = AppIcon.outline(
      AppIcons.rowChevron,
      size: 18,
      stroke: 2,
      color: AppColors.hint,
    );
    return Container(
      decoration: BoxDecoration(
        border: showDivider
            ? Border(top: BorderSide(color: AppColors.rowSeparator))
            : null,
      ),
      child: PressSurface(
        onTap: onTap,
        pressedColor: AppColors.pressFill,
        hoverColor: AppColors.pressFill,
        semanticLabel: subtitle == null
            ? title
            : '$title, $subtitle${(city ?? '').isEmpty ? '' : ', $city'}',
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              leading,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.sans(size: 15, weight: FontWeight.w700),
                    ),
                    if (subtitle != null)
                      Builder(
                        builder: (context) {
                          final style = AppText.sans(
                            size: 13,
                            color: AppColors.metaText,
                            height: 18,
                          );
                          final place = (city ?? '').trim();
                          if (place.isEmpty) {
                            return Text(
                              subtitle!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: style,
                            );
                          }
                          return Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(text: '$subtitle · '),
                                PinCity.span(
                                  place,
                                  style: style,
                                  pinColor: AppColors.hint,
                                ),
                              ],
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: style,
                          );
                        },
                      ),
                  ],
                ),
              ),
              if (onTap != null) chevron,
            ],
          ),
        ),
      ),
    );
  }
}

class StatDelta extends StatelessWidget {
  const StatDelta(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.deltaFill,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon.filled(AppIcons.trend, size: 11, color: AppColors.deltaText),
          const SizedBox(width: 2),
          Text(
            text,
            style: AppText.sans(
              size: 11,
              color: AppColors.deltaText,
              weight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
