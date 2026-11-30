import 'package:flutter/material.dart';

import '../../icons/app_icons.dart';
import '../../motion/motion.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_metrics.dart';
import '../../theme/app_text.dart';
import '../buttons/app_button.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = AppIcons.search,
    this.actionLabel,
    this.onAction,
  });

  /// The search "No matches" state with a "Clear all" button.
  const EmptyState.noMatches({super.key, required VoidCallback this.onAction})
    : title = 'No matches',
      message = 'Try removing a filter or searching for something else.',
      icon = AppIcons.search,
      actionLabel = 'Clear all';

  final String title;
  final String message;

  /// Filled icon path (28 px, moss600).
  final String icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            margin: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(
              color: AppColors.mossChip,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: AppIcon.filled(icon, size: 28, color: AppColors.mossText),
          ),
          const SizedBox(height: 6),
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: AppText.sans(size: 16, weight: FontWeight.w700),
            ),
          ),
          if (message.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppText.sans(
                size: 14,
                color: AppColors.metaText,
                height: 20,
              ),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 14),
            AppButton(
              label: actionLabel!,
              onPressed: onAction,
              variant: AppButtonVariant.outline,
              size: AppButtonSize.small,
              expanded: false,
            ),
          ],
        ],
      ),
    );
  }
}

/// An empty-list card with an illustration, a title, a message and an
/// optional button.
class IllustratedEmptyCard extends StatelessWidget {
  const IllustratedEmptyCard({
    super.key,
    required this.illustration,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.actionIcon = AppIcons.plus,
    this.float = true,
  });

  final Widget illustration;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? actionIcon;

  /// Wrap illustration in the looping Float effect.
  final bool float;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.homeCard),
        boxShadow: AppShadow.listCard,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          float ? Float(child: illustration) : illustration,
          const SizedBox(height: 18),
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: AppText.sans(
                size: 20,
                weight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppText.sans(size: 14, color: AppColors.grey, height: 20),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            AppButton(
              label: actionLabel!,
              onPressed: onAction,
              icon: actionIcon,
            ),
          ],
        ],
      ),
    );
  }
}
