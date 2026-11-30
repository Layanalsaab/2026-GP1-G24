import 'package:flutter/material.dart';

import '../../icons/app_icons.dart';
import '../../motion/motion.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';

class LogoPickerRow extends StatelessWidget {
  const LogoPickerRow({
    super.key,
    required this.onTap,
    this.hasLogo = false,
    this.image,
  });

  final VoidCallback? onTap;
  final bool hasLogo;
  final ImageProvider? image;

  @override
  Widget build(BuildContext context) {
    final tile = image != null
        ? Pop(
            child: Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                image: DecorationImage(image: image!, fit: BoxFit.cover),
              ),
            ),
          )
        : CustomPaint(
            painter: _DashedRRectPainter(),
            child: SizedBox(
              width: 76,
              height: 76,
              child: Center(
                child: AppIcon.filled(
                  AppIcons.camera,
                  size: 26,
                  color: AppColors.grey,
                ),
              ),
            ),
          );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Upload logo',
            excludeSemantics: true,
            child: Pressable(onTap: onTap, child: tile),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Startup Logo',
                style: AppText.sans(size: 15, weight: FontWeight.w500),
              ),
              const SizedBox(height: 2),
              Semantics(
                button: true,
                excludeSemantics: true,
                label: hasLogo ? 'Change logo' : 'Upload logo',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTap,
                  child: Text(
                    hasLogo ? 'Change logo' : 'Upload logo',
                    style: AppText.sans(
                      size: 14,
                      weight: FontWeight.w600,
                      color: AppColors.mossText,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ProfilePhotoRow extends StatelessWidget {
  const ProfilePhotoRow({super.key, required this.onTap, this.image});

  final VoidCallback? onTap;

  /// The picked photo, or null while there is none.
  final ImageProvider? image;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = image != null;
    final tile = hasPhoto
        ? Pop(
            child: Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                image: DecorationImage(image: image!, fit: BoxFit.cover),
              ),
            ),
          )
        : CustomPaint(
            painter: _DashedRRectPainter(),
            child: SizedBox(
              width: 76,
              height: 76,
              child: Center(
                child: AppIcon.filled(
                  AppIcons.camera,
                  size: 26,
                  color: AppColors.grey,
                ),
              ),
            ),
          );
    final action = hasPhoto ? 'Change photo' : 'Upload photo';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: action,
            excludeSemantics: true,
            child: Pressable(onTap: onTap, child: tile),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Profile Photo',
                style: AppText.sans(size: 15, weight: FontWeight.w500),
              ),
              const SizedBox(height: 2),
              Semantics(
                button: true,
                excludeSemantics: true,
                label: action,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTap,
                  child: Text(
                    action,
                    style: AppText.sans(
                      size: 14,
                      weight: FontWeight.w600,
                      color: AppColors.mossText,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Dashed rounded-rectangle outline, with an optional fill.
class DashedBorderPainter extends CustomPainter {
  DashedBorderPainter({required this.color, this.radius = 12, this.fill});

  static const double strokeWidth = 1.5;
  static const double dash = 6;
  static const double gap = 4;

  final Color color;
  final double radius;
  final Color? fill;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(strokeWidth / 2),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    if (fill != null) canvas.drawPath(path, Paint()..color = fill!);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + dash), paint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(DashedBorderPainter old) =>
      old.color != color || old.radius != radius || old.fill != fill;
}

class _DashedRRectPainter extends DashedBorderPainter {
  _DashedRRectPainter()
    : super(color: AppColors.borderStrong, radius: 20, fill: AppColors.surface);
}
