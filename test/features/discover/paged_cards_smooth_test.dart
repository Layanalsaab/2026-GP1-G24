import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:startsa/features/search/widgets/home_layout.dart';
import 'package:startsa/helpers/app_session.dart';
import 'package:startsa/models/home_item.dart';
import 'package:startsa/shared_ui/theme/app_theme.dart';

List<HomeItem> cards(String prefix, int n) => [
  for (var i = 0; i < n; i++)
    HomeItem(
      kind: HomeItemKind.startup,
      id: '$prefix$i',
      name: '$prefix $i',
      initials: 'C',
      tag: 'SaaS',
      city: 'Riyadh',
      line: 'A line',
    ),
];

/// How visible a card is: its fades multiplied (1 = fully shown).
double shown(WidgetTester t, String name) {
  var o = 1.0;
  final fades = find.ancestor(
    of: find.text(name),
    matching: find.byWidgetPredicate(
      (w) => w is Opacity || w is FadeTransition,
    ),
  );
  for (final w in t.widgetList(fades)) {
    o *= w is Opacity ? w.opacity : (w as FadeTransition).opacity.value;
  }
  return o;
}

/// Pumps the cards with smooth hides and returns a way to change them.
Future<void Function(List<HomeItem>)> pumpCards(
  WidgetTester t,
  List<HomeItem> first, {
  bool reducedMotion = false,
}) async {
  var current = first;
  late StateSetter setList;
  await t.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: reducedMotion),
          child: Scaffold(
            body: SingleChildScrollView(
              child: StatefulBuilder(
                builder: (context, setState) {
                  setList = setState;
                  return HomeColumn(
                    slots: [
                      cardsSlot(
                        current,
                        smoothHides: true,
                        onNotInterested: (_) {},
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return (next) => setList(() => current = next);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => AppSession.instance.reset());
  tearDown(() => AppSession.instance.reset());

  testWidgets('Show more stays open after a card is hidden', (t) async {
    final all = cards('Card', 25);
    final setList = await pumpCards(t, all);
    await t.ensureVisible(find.text('Show more (5 more)'));
    await t.tap(find.text('Show more (5 more)'));
    await t.pumpAndSettle();
    expect(find.text('Card 24'), findsOneWidget);

    setList([...all]..removeAt(3));
    await t.pumpAndSettle();
    expect(find.text('Card 3'), findsNothing);
    expect(find.text('Card 24'), findsOneWidget, reason: 'still all shown');
    expect(find.textContaining('Show more'), findsNothing);
  });

  testWidgets('a different list still plays the entrance', (t) async {
    final setList = await pumpCards(t, cards('Old', 3));
    setList(cards('New', 3));
    await t.pump();
    expect(shown(t, 'New 0'), lessThan(1));
    await t.pumpAndSettle();
    expect(shown(t, 'New 0'), 1);
    expect(find.text('Old 0'), findsNothing);
  });

  testWidgets('with reduced motion a hidden card goes at once', (t) async {
    final three = cards('Card', 3);
    final setList = await pumpCards(t, three, reducedMotion: true);
    setList([three[0], three[2]]);
    await t.pump();
    expect(find.text('Card 1'), findsNothing);
    expect(shown(t, 'Card 0'), 1);
    expect(shown(t, 'Card 2'), 1);
  });
}
