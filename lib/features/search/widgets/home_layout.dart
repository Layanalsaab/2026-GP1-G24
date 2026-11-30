import 'package:flutter/material.dart';

import '../../../app_constants/founder_tools_strings.dart';
import '../../../app_constants/home_strings.dart';
import '../../../data_access/repositories/bookmark_repository.dart';
import '../../../helpers/app_session.dart';
import '../../../helpers/share_link.dart';
import '../../../models/home_item.dart';
import '../../../navigation/open_item.dart';
import '../../../shared_ui/icons/app_icons.dart';
import '../../../shared_ui/motion/motion.dart';
import '../../../shared_ui/theme/app_colors.dart';
import '../../../shared_ui/theme/app_text.dart';
import '../../../shared_ui/widgets/cards/avatars.dart';
import '../../../shared_ui/widgets/cards/home_card.dart';
import '../../../shared_ui/widgets/lists/empty_state.dart';
import '../../startups/widgets/role_tag.dart';
import '../view_models/home_view_model.dart';

class HomeSlot {
  const HomeSlot(
    this.child, {
    this.top = 0,
    this.bottom = 0,
    this.bleed = false,
  });

  final Widget child;
  final double top;
  final double bottom;

  /// Full width (ignores the 16 px side padding), e.g.
  final bool bleed;
}

class HomeColumn extends StatelessWidget {
  const HomeColumn({super.key, required this.slots});

  static const double gap = 16;

  final List<HomeSlot> slots;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (var i = 0; i < slots.length; i++) {
      final s = slots[i];
      if (i > 0) {
        final space = gap + slots[i - 1].bottom + s.top;
        if (space > 0) children.add(SizedBox(height: space));
      }
      children.add(
        s.bleed
            ? s.child
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: s.child,
              ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

HueAvatarKind avatarKindOf(HomeItemKind kind) => switch (kind) {
  HomeItemKind.startup => HueAvatarKind.startup,
  HomeItemKind.investor => HueAvatarKind.investor,
  HomeItemKind.program => HueAvatarKind.program,
};

class HomeItemCard extends StatelessWidget {
  const HomeItemCard({
    super.key,
    required this.item,
    this.index = 0,
    this.showMatch = false,
    this.badges = const [],
    this.actionLabel,
    this.onTap,
    this.bookmarkable = true,
    this.onNotInterested,
  });

  final HomeItem item;

  /// My Startups only: the role capsule (and "Private") next to the name.
  final List<Widget> badges;

  /// My Startups only: "Manage" / "View" at the bottom right.
  final String? actionLabel;

  final VoidCallback? onTap;

  /// False on My Startups: you can't bookmark your own startup.
  final bool bookmarkable;

  /// For You only: shows the ✕ "Not interested" on the card.
  final void Function(HomeItem item)? onNotInterested;
  final int index;

  /// Shows the "N% match" row (Explore, Matches).
  final bool showMatch;

  @override
  Widget build(BuildContext context) {
    final session = AppSession.instance;
    final canBookmark =
        bookmarkable &&
        session.canBookmark &&
        !(item.kind == HomeItemKind.investor && item.id == session.user?.uid);
    return ValueListenableBuilder<Set<String>>(
      valueListenable: BookmarkRepository.instance.keys,
      builder: (context, keys, _) => RepaintBoundary(
        child: HomeCard(
          name: item.name,
          tag: item.tag,
          city: item.city,
          body: item.line,
          bodyMaxLines: item.kind == HomeItemKind.startup ? 2 : 3,
          kind: avatarKindOf(item.kind),
          imageData: item.imageData,
          index: index,
          bookmarked: keys.contains(item.bookmarkKey),
          matchPercent: showMatch ? item.matchPercent : null,
          matchReason: showMatch ? item.matchReason : null,
          highlight: item.highlight,
          highlightReason: item.highlightReason,
          badges: badges.isEmpty && item.closed
              ? const [GreyTag(FounderToolsStrings.closedPill)]
              : badges,
          actionLabel: actionLabel,
          onTap: onTap ?? () => openHomeItem(context, item),
          onShare: () => ShareLink.shareItem(context, item),
          onBookmark: canBookmark
              ? () => BookmarkRepository.instance.toggle(item.bookmarkKey)
              : null,
          onNotInterested: onNotInterested == null
              ? null
              : () => onNotInterested!(item),
        ),
      ),
    );
  }
}

/// Cards of items with the staggered entrance (40 ms per card).
List<Widget> homeCardsOf(
  List<HomeItem> items, {
  bool showMatch = false,
  void Function(HomeItem item)? onNotInterested,
}) => [
  for (var i = 0; i < items.length; i++)
    Padding(
      padding: EdgeInsets.only(top: i == 0 ? 0 : HomeColumn.gap),
      child: HomeItemCard(
        item: items[i],
        index: i,
        showMatch: showMatch,
        onNotInterested: onNotInterested,
      ),
    ),
];

/// The cards as one slot (the prototype's .hcards, gap 16). Any change to the
/// cards plays their entrance again, except with [smoothHides] (For You): a
/// card that leaves shrinks away and one put back grows in (see PagedCards).
HomeSlot cardsSlot(
  List<HomeItem> items, {
  bool showMatch = false,
  String scope = '',
  void Function(HomeItem item)? onNotInterested,
  bool smoothHides = false,
}) => HomeSlot(
  PagedCards(
    key: ValueKey(
      smoothHides
          ? '$scope|smooth|$showMatch'
          : '$scope|${contentSignature(items)}|$showMatch',
    ),
    items: items,
    showMatch: showMatch,
    onNotInterested: onNotInterested,
    smoothHides: smoothHides,
  ),
);

/// A value that changes whenever the items shown (or their order) change.
int contentSignature(List<HomeItem> items) =>
    Object.hashAll([for (final i in items) i.bookmarkKey]);

/// homeCardsOf in pages of pageSize.
///
/// With [smoothHides] one card taken out of [items] (a 👎) shrinks away while
/// the cards below slide up into its place, and one card put back (Undo)
/// grows in at its place; the other cards stay as they are and "Show more"
/// stays open. Any other change replaces the cards, which play their entrance
/// again. Under reduced motion the card goes or comes at once.
class PagedCards extends StatefulWidget {
  const PagedCards({
    super.key,
    required this.items,
    this.showMatch = false,
    this.pageSize = 20,
    this.onNotInterested,
    this.smoothHides = false,
  });

  final List<HomeItem> items;
  final bool showMatch;
  final void Function(HomeItem item)? onNotInterested;
  final int pageSize;
  final bool smoothHides;

  @override
  State<PagedCards> createState() => _PagedCardsState();
}

/// A card shrinking away ([leaving]) or growing in.
class _CardMove {
  _CardMove(this.controller, this.item)
    : size = CurvedAnimation(
        parent: controller,
        curve: AppCurves.easeOut,
        reverseCurve: AppCurves.easeOut.flipped,
      ),
      // Gone in the first 60% of the shrink; in over the last 60% of the grow.
      fade = CurvedAnimation(parent: controller, curve: const Interval(0.4, 1));

  final AnimationController controller;
  final CurvedAnimation size;
  final CurvedAnimation fade;
  HomeItem item;
  bool leaving = false;

  void dispose() {
    size.dispose();
    fade.dispose();
    controller.dispose();
  }
}

class _PagedCardsState extends State<PagedCards> with TickerProviderStateMixin {
  late int _visible = widget.pageSize;

  /// Smooth hides: the cards in screen order, those still shrinking away
  /// included.
  late List<String> _order = _keysOf(widget.items);

  /// Smooth hides: the cards shrinking away or growing in.
  final Map<String, _CardMove> _moves = {};

  /// Smooth hides: changes when the cards are replaced, so that each one
  /// plays its entrance again.
  int _generation = 0;

  static List<String> _keysOf(List<HomeItem> items) => [
    for (final i in items) i.bookmarkKey,
  ];

  static bool _sameOrder(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// The index in [longer] whose removal leaves [shorter], or null.
  static int? _oneMore(List<String> longer, List<String> shorter) {
    if (longer.length != shorter.length + 1) return null;
    var i = 0;
    while (i < shorter.length && longer[i] == shorter[i]) {
      i++;
    }
    for (var j = i; j < shorter.length; j++) {
      if (longer[j + 1] != shorter[j]) return null;
    }
    return i;
  }

  @override
  void didUpdateWidget(PagedCards old) {
    super.didUpdateWidget(old);
    final a = _keysOf(old.items), b = _keysOf(widget.items);
    if (!widget.smoothHides) {
      final same = a.length == b.length && (a.isEmpty || a.first == b.first);
      if (!same) _visible = widget.pageSize;
      return;
    }
    if (_sameOrder(a, b)) return;
    final time = Motion.dur(context, HomeCard.notInterestedExit);
    final gone = _oneMore(a, b);
    final back = gone == null ? _oneMore(b, a) : null;
    if (gone != null) {
      _leave(old.items[gone], time);
    } else if (back != null) {
      _enter(b, back, time);
    } else {
      _replace(b);
      return;
    }
    // The cards that stay must be the new list, in its order.
    final staying = [
      for (final k in _order)
        if (!(_moves[k]?.leaving ?? false)) k,
    ];
    if (!_sameOrder(staying, b)) _replace(b);
  }

  void _replace(List<String> keys) {
    for (final m in _moves.values) {
      m.dispose();
    }
    _moves.clear();
    _order = [...keys];
    _generation++;
    _visible = widget.pageSize;
  }

  void _leave(HomeItem item, Duration time) {
    final key = item.bookmarkKey;
    final moving = _moves[key];
    if (time == Duration.zero) {
      _order.remove(key);
      _moves.remove(key)?.dispose();
      return;
    }
    final move = moving ?? _track(key, item, value: 1, time: time);
    move
      ..item = item
      ..leaving = true;
    move.controller.reverse();
  }

  void _enter(List<String> keys, int index, Duration time) {
    final key = keys[index];
    final moving = _moves[key];
    if (moving != null) {
      // Put back while it was still shrinking away: it grows back in.
      moving
        ..item = widget.items[index]
        ..leaving = false;
      moving.controller.forward();
      return;
    }
    final next = index + 1 < keys.length ? _order.indexOf(keys[index + 1]) : -1;
    final previous = index > 0 ? _order.indexOf(keys[index - 1]) : -1;
    _order.insert(
      next >= 0 ? next : (previous >= 0 ? previous + 1 : _order.length),
      key,
    );
    if (time == Duration.zero) return;
    _track(key, widget.items[index], value: 0, time: time).controller.forward();
  }

  _CardMove _track(
    String key,
    HomeItem item, {
    required double value,
    required Duration time,
  }) {
    final move = _CardMove(
      AnimationController(vsync: this, duration: time, value: value),
      item,
    );
    move.controller.addStatusListener((status) {
      if (!mounted || _moves[key] != move) return;
      final done = move.leaving
          ? status == AnimationStatus.dismissed
          : status == AnimationStatus.completed;
      if (!done) return;
      setState(() {
        if (move.leaving) _order.remove(key);
        _moves.remove(key);
      });
      // Not from inside its own listener.
      WidgetsBinding.instance.addPostFrameCallback((_) => move.dispose());
    });
    return _moves[key] = move;
  }

  @override
  void dispose() {
    for (final m in _moves.values) {
      m.dispose();
    }
    super.dispose();
  }

  /// The cards of the open pages, with the cards still shrinking away among
  /// them, and how many list cards are left for "Show more".
  (List<Widget>, int) _smoothCards() {
    final byKey = {for (final i in widget.items) i.bookmarkKey: i};
    final shown = <(String, HomeItem, _CardMove?)>[];
    var counted = 0;
    for (final k in _order) {
      final move = _moves[k];
      if (move != null && move.leaving) {
        if (counted < _visible) shown.add((k, move.item, move));
        continue;
      }
      final item = byKey[k];
      if (item == null) continue;
      if (counted == _visible) break;
      shown.add((k, item, move));
      counted++;
    }
    // A card at rest has the gap above it unless it is the first one at rest;
    // a moving card carries a gap of its own (above it when a card at rest is
    // above, else below it), so the cards at rest never jump.
    final atRest = [for (final s in shown) s.$3 == null];
    final cards = <Widget>[];
    final seen = <String, int>{};
    for (var i = 0; i < shown.length; i++) {
      final (k, item, move) = shown[i];
      final restAbove = atRest.take(i).contains(true);
      final restBelow = atRest.skip(i + 1).contains(true);
      final n = seen[k] = (seen[k] ?? -1) + 1;
      cards.add(
        _MovingCard(
          key: ValueKey('$k#$n'),
          size: move?.size ?? kAlwaysCompleteAnimation,
          fade: move?.fade ?? kAlwaysCompleteAnimation,
          leaving: move?.leaving ?? false,
          padding: EdgeInsets.only(
            top: restAbove ? HomeColumn.gap : 0,
            bottom: move != null && !restAbove && restBelow
                ? HomeColumn.gap
                : 0,
          ),
          child: HomeItemCard(
            item: item,
            index: i,
            showMatch: widget.showMatch,
            onNotInterested: widget.onNotInterested,
          ),
        ),
      );
    }
    return (cards, widget.items.length - counted);
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final List<Widget> cards;
    final int left;
    if (widget.smoothHides) {
      (cards, left) = _smoothCards();
    } else {
      final shown = items.length <= _visible
          ? items
          : items.sublist(0, _visible);
      cards = homeCardsOf(
        shown,
        showMatch: widget.showMatch,
        onNotInterested: widget.onNotInterested,
      );
      left = items.length - shown.length;
    }
    return KeyedSubtree(
      key: ValueKey(_generation),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...cards,
          if (left > 0)
            Padding(
              padding: const EdgeInsets.only(top: HomeColumn.gap),
              child: Center(
                child: Pressable(
                  scale: PressScale.smallPill,
                  onTap: () => setState(() => _visible += widget.pageSize),
                  child: Semantics(
                    button: true,
                    label: HomeStrings.showMore(left),
                    excludeSemantics: true,
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Center(
                        widthFactor: 1,
                        child: Text(
                          HomeStrings.showMore(left),
                          style: AppText.sans(
                            size: 14.5,
                            weight: FontWeight.w600,
                            color: AppColors.mossText,
                          ),
                        ),
                      ),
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

/// One card of a list with smooth hides. The same widgets whether it rests,
/// shrinks away or grows in, so a card keeps its state (its gold 👎) when it
/// starts to leave. Not clipped: the card's shadow stays, and the card below
/// slides up over a leaving card as it fades.
class _MovingCard extends StatelessWidget {
  const _MovingCard({
    super.key,
    required this.size,
    required this.fade,
    required this.leaving,
    required this.padding,
    required this.child,
  });

  final Animation<double> size;
  final Animation<double> fade;
  final bool leaving;
  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: leaving,
      child: AnimatedBuilder(
        animation: size,
        builder: (context, child) => Align(
          alignment: Alignment.topCenter,
          heightFactor: size.value.clamp(0.0, 1.0),
          child: child,
        ),
        child: SizedBox(
          width: double.infinity,
          child: FadeTransition(
            opacity: fade,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// The "‹ For You" link of the "See all" view (prototype .xback).
class BackLink extends StatelessWidget {
  const BackLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: Pressable(
          scale: 0.97,
          onTap: onTap,
          child: Container(
            height: 34,
            padding: const EdgeInsets.only(left: 4, right: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon.outline(
                  AppIcons.profileBack,
                  size: 20,
                  stroke: 2,
                  color: AppColors.mossText,
                ),
                const SizedBox(width: 2),
                Text(
                  label,
                  style: AppText.sans(
                    size: 14.5,
                    weight: FontWeight.w600,
                    color: AppColors.mossText,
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

Widget homeEmptyState(HomeViewModel vm) {
  if (vm.isLoadingDirectory) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 48),
      child: Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            color: AppColors.mossText,
          ),
        ),
      ),
    );
  }
  if (vm.directoryFailed) {
    return EmptyState(
      title: HomeStrings.loadFailedTitle,
      message: HomeStrings.loadFailedMessage,
      actionLabel: HomeStrings.retry,
      onAction: vm.refreshDirectory,
    );
  }
  final searching = vm.query.trim().isNotEmpty;
  if (searching || vm.selectionCount > 0) return homeNoResults(vm);
  return const EmptyState(
    title: HomeStrings.nothingYetTitle,
    message: HomeStrings.nothingYetMessage,
  );
}

/// "No results" for a search, "No matches" when filters are on.
Widget homeNoResults(HomeViewModel vm) {
  final searching = vm.query.trim().isNotEmpty;
  if (vm.selectionCount > 0) {
    return EmptyState.noMatches(onAction: vm.clearAll);
  }
  if (searching) {
    return EmptyState(
      title: HomeStrings.noResultsTitle(vm.query.trim()),
      message: '',
    );
  }
  return EmptyState.noMatches(onAction: vm.clearAll);
}
