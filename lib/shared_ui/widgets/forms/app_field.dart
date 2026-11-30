import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../icons/app_icons.dart';
import '../../motion/motion.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';

/// Round "i" button after a field label. The light one sits on green.
class InfoButton extends StatelessWidget {
  const InfoButton({
    super.key,
    required this.onTap,
    this.open = false,
    this.semanticLabel = 'Show examples',
  }) : light = false;

  const InfoButton.light({super.key, required this.onTap, this.open = false})
    : light = true,
      semanticLabel = 'More info';

  final VoidCallback? onTap;

  /// Reports expanded state to screen readers.
  final bool open;
  final String semanticLabel;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final box = light ? 24.0 : 28.0;
    return Semantics(
      button: true,
      expanded: open,
      label: semanticLabel,
      excludeSemantics: true,
      child: Pressable(
        scale: PressScale.icon,
        hoverColor: light ? const Color(0x1AFFFFFF) : AppColors.moss50,
        hoverDuration: AppDur.fast,
        borderRadius: BorderRadius.circular(box / 2),
        onTap: onTap,
        child: SizedBox(
          width: box,
          height: box,
          child: Center(
            child: AppIcon.filled(
              AppIcons.info,
              size: 18,
              color: light ? AppColors.onGreenMuted : AppColors.mossText,
            ),
          ),
        ),
      ),
    );
  }
}

class InfoTip extends StatelessWidget {
  const InfoTip(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: reduced
          ? Motion.reducedFade
          : const Duration(milliseconds: 180),
      curve: reduced ? Curves.linear : Motion.easeOut,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: reduced
            ? child
            : Transform.translate(
                offset: Offset(0, -4 * (1 - t)),
                child: Transform.scale(
                  scale: 0.98 + 0.02 * t,
                  alignment: Alignment.topLeft,
                  child: child,
                ),
              ),
      ),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.moss50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.moss100),
        ),
        child: Semantics(
          container: true,
          child: Text(
            text,
            style: AppText.sans(
              size: 13,
              color: AppColors.greenText,
              height: 19,
            ),
          ),
        ),
      ),
    );
  }
}

/// Field label. Short labels are shown in Title Case.
class FieldLabel extends StatelessWidget {
  /// Words kept lower-case inside a title (unless they come first).
  static const _small = {
    'a',
    'an',
    'the',
    'and',
    'or',
    'but',
    'nor',
    'of',
    'in',
    'on',
    'at',
    'to',
    'for',
    'by',
    'with',
    'as',
    'per',
    'vs',
  };

  /// Title-cases labels of one or two words; longer ones are left as written.
  static String titleCase(String text) {
    if (text.trim().split(RegExp(r'\s+')).length > 2) return text;
    String cap(String w) {
      final i = w.indexOf(RegExp(r'[A-Za-zÀ-ɏ]'));
      if (i < 0) return w;
      final rest = w.substring(i + 1);
      if (rest.contains(RegExp(r'[A-Z0-9]'))) return w; // LinkedIn, TAM
      return w.substring(0, i) + w[i].toUpperCase() + rest;
    }

    final words = text.split(' ');
    for (var n = 0; n < words.length; n++) {
      final bare = words[n].replaceAll(RegExp(r'[^A-Za-z]'), '').toLowerCase();
      if (n > 0 && _small.contains(bare)) continue;
      words[n] = words[n].split('-').map(cap).join('-');
    }
    return words.join(' ');
  }

  const FieldLabel(
    this.label, {
    super.key,
    this.required = false,
    this.hasError = false,
    this.onInfoTap,
    this.infoOpen = false,
    this.sentenceCase = false,
  });

  final String label;
  final bool required;
  final bool hasError;

  final bool sentenceCase;

  /// Shows the inline "i" button when non-null.
  final VoidCallback? onInfoTap;
  final bool infoOpen;

  @override
  Widget build(BuildContext context) {
    final color = hasError ? AppColors.error : AppColors.ink;
    final style = AppText.label.copyWith(color: color);
    final text = Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(text: sentenceCase ? label : titleCase(label)),
          if (required) ...[
            const WidgetSpan(child: SizedBox(width: 2)),
            TextSpan(
              text: '*',
              style: style.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (onInfoTap != null)
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsets.only(left: 2),
                // A 28 px button inside the 20 px label line.
                child: SizedBox(
                  width: 28,
                  height: 20,
                  child: OverflowBox(
                    maxHeight: 28,
                    child: InfoButton(onTap: onInfoTap, open: infoOpen),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    return Semantics(
      label: required ? '$label (required)' : label,
      excludeSemantics: true,
      child: text,
    );
  }
}

/// The helper row under a field.
class FieldHelperRow extends StatelessWidget {
  const FieldHelperRow({
    super.key,
    this.error,
    this.hint,
    this.linkLabel,
    this.onLink,
  });

  /// Height of the helper line (excluding the 8 px above it).
  static const double lineHeight = 18;

  /// Gap between the helper line and the next field's label.
  static const double gapAfter = 2;

  final String? error;
  final String? hint;
  final String? linkLabel;
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) {
    final hasError = error != null && error!.isNotEmpty;
    final hasHint = hint != null && hint!.isNotEmpty;
    final hasLink = linkLabel != null;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: hasLink ? 28 : lineHeight),
        child: _row(hasError, hasHint, hasLink),
      ),
    );
  }

  Widget _row(bool hasError, bool hasHint, bool hasLink) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: hasError
              ? Semantics(
                  liveRegion: true,
                  child: Row(
                    children: [
                      AppIcon.filled(
                        AppIcons.error,
                        size: 14,
                        color: AppColors.error,
                      ),
                      const SizedBox(width: 4),
                      Flexible(child: Text(error!, style: AppText.error)),
                    ],
                  ),
                )
              : hasHint
              ? Text(hint!, style: AppText.helper)
              : const SizedBox.shrink(),
        ),
        if (hasLink) ...[
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: linkLabel,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onLink,
              child: SizedBox(
                height: 28,
                child: Align(
                  alignment: Alignment.centerRight,
                  widthFactor: 1,
                  child: Text(linkLabel!, style: AppText.link),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class AppField extends StatefulWidget {
  const AppField({
    super.key,
    required this.child,
    this.label,
    this.required = false,
    this.info,
    this.infoOpen,
    this.onInfoToggle,
    this.subLabel,
    this.error,
    this.hint,
    this.below,
    this.linkLabel,
    this.onLink,
    this.labelTrailing,
    this.sentenceCase = false,
  });

  /// Label as written, not Title Case (see FieldLabel.sentenceCase).
  final bool sentenceCase;

  final Widget child;
  final String? label;

  /// Shown at the right end of the label row.
  final Widget? labelTrailing;
  final bool required;

  /// Tip text; presence adds the "i" button.
  final String? info;
  final bool? infoOpen;
  final VoidCallback? onInfoToggle;
  final String? subLabel;

  /// Error copy; non-null puts the label and helper in the error style.
  final String? error;
  final String? hint;
  final Widget? below;
  final String? linkLabel;
  final VoidCallback? onLink;

  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  /// The field whose own tip is open; opening another tip closes it.
  static _AppFieldState? _current;

  bool _localOpen = false;

  bool get _open => widget.infoOpen ?? _localOpen;

  void _toggle() {
    if (widget.onInfoToggle != null) widget.onInfoToggle!();
    if (widget.infoOpen == null) {
      final opening = !_localOpen;
      if (opening) {
        final prev = _current;
        if (prev != null && prev != this && prev.mounted) {
          prev.setState(() => prev._localOpen = false);
        }
        _current = this;
      } else if (_current == this) {
        _current = null;
      }
      setState(() => _localOpen = opening);
    }
  }

  @override
  void dispose() {
    if (_current == this) _current = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasInfo = widget.info != null;
    final tipOpen = hasInfo && _open;
    final hasError = widget.error != null && widget.error!.isNotEmpty;
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.label != null) ...[
          if (widget.labelTrailing == null)
            Align(
              alignment: Alignment.centerLeft,
              child: FieldLabel(
                widget.label!,
                required: widget.required,
                hasError: hasError,
                onInfoTap: hasInfo ? _toggle : null,
                infoOpen: tipOpen,
                sentenceCase: widget.sentenceCase,
              ),
            )
          else
            HitSlop(
              bottom: 6,
              child: SizedBox(
                height: 20,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FieldLabel(
                        widget.label!,
                        required: widget.required,
                        hasError: hasError,
                        onInfoTap: hasInfo ? _toggle : null,
                        infoOpen: tipOpen,
                        sentenceCase: widget.sentenceCase,
                      ),
                    ),
                    Positioned(right: 0, top: -6, child: widget.labelTrailing!),
                  ],
                ),
              ),
            ),
          SizedBox(height: widget.subLabel != null && !tipOpen ? 2 : 8),
        ],
        if (tipOpen) InfoTip(widget.info!),
        if (widget.subLabel != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(widget.subLabel!, style: AppText.helper),
          ),
        widget.child,
        ?widget.below,
        FieldHelperRow(
          error: widget.error,
          hint: widget.hint,
          linkLabel: widget.linkLabel,
          onLink: widget.onLink,
        ),
      ],
    );
    return widget.labelTrailing == null
        ? column
        : HitSlop(top: 6, child: column);
  }
}

/// Extends its child's hit area by [top] and [bottom] pixels.
class HitSlop extends SingleChildRenderObjectWidget {
  const HitSlop({
    super.key,
    this.top = 0,
    this.bottom = 0,
    required super.child,
  });

  final double top;
  final double bottom;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderHitSlop(top, bottom);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderHitSlop)
      ..top = top
      ..bottom = bottom;
  }
}

class _RenderHitSlop extends RenderProxyBox {
  _RenderHitSlop(this.top, this.bottom);

  double top;
  double bottom;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (position.dx < 0 ||
        position.dx >= size.width ||
        position.dy < -top ||
        position.dy >= size.height + bottom) {
      return false;
    }
    // A tap in the margin lands on the nearest edge of the child.
    final clamped = Offset(
      position.dx,
      position.dy.clamp(0.0, size.height - 0.01),
    );
    return super.hitTest(result, position: clamped);
  }
}

class FormFieldColumn extends StatelessWidget {
  const FormFieldColumn({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(16, 28, 16, 16),
  });

  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: FieldHelperRow.gapAfter),
            children[i],
          ],
        ],
      ),
    );
  }
}
