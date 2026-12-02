import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:safaeh/safaeh.dart';

const _groups = ValueKey('groups');
const _expenses = ValueKey('expenses');
const _expense = ValueKey('expense');
const _map = ValueKey('map');
const _profile = ValueKey('profile');

SafaehBranchNavItem _item(Key id, String label, {int depth = 0}) =>
    SafaehBranchNavItem(
      id: id,
      label: label,
      icon: Icons.circle_outlined,
      depth: depth,
      onTap: () {},
    );

Widget _host(Widget child, {TextDirection dir = TextDirection.ltr}) =>
    MaterialApp(
      home: Directionality(
        textDirection: dir,
        child: Scaffold(
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              child,
              const Expanded(child: SizedBox()),
            ],
          ),
        ),
      ),
    );

SafaehBranchSidenav _nav({
  bool inList = false,
  bool withExpense = false,
  Key? selected,
  bool collapsed = false,
  VoidCallback? onToggle,
}) => SafaehBranchSidenav(
  title: inList ? 'Personal Test' : 'Demo',
  selectedId: selected,
  collapsed: collapsed,
  onToggleCompact: onToggle,
  items: [
    _item(_groups, 'Groups'),
    if (inList) ...[
      _item(_expenses, 'Expenses', depth: 1),
      if (withExpense) _item(_expense, 'Chai', depth: 2),
      _item(_map, 'Map', depth: 1),
    ],
  ],
  pinnedItems: [_item(_profile, 'Profile')],
);

void main() {
  testWidgets('rows indent by depth', (tester) async {
    await tester.pumpWidget(_host(_nav(inList: true, withExpense: true)));
    final groups = tester.getTopLeft(find.byKey(_groups)).dx;
    final expenses = tester.getTopLeft(find.byKey(_expenses)).dx;
    final expense = tester.getTopLeft(find.byKey(_expense)).dx;
    expect(expenses - groups, 16);
    expect(expense - expenses, 16);
  });

  testWidgets('the back cue follows the rail width through reversals', (
    tester,
  ) async {
    const motion = Duration(milliseconds: 200);
    final arrow = find.byIcon(Icons.arrow_back);
    final mark = find.byIcon(Icons.circle_outlined);
    final rail = find.byKey(const ValueKey('safaeh_branch_nav_rail'));
    for (final direction in TextDirection.values) {
      Widget nav({required bool collapsed}) => _host(
        SafaehBranchSidenav(
          title: 'Expenses',
          collapsed: collapsed,
          duration: motion,
          items: [
            SafaehBranchNavItem(
              id: _groups,
              label: 'Groups',
              icon: Icons.circle_outlined,
              trailingIcon: Icons.arrow_back,
              tooltip: 'Back to Groups',
              onTap: () {},
            ),
          ],
        ),
        dir: direction,
      );

      double distanceFromMark(Rect rect) {
        final dx = rect.center.dx - tester.getCenter(mark).dx;
        return direction == TextDirection.ltr ? dx : -dx;
      }

      await tester.pumpWidget(nav(collapsed: true));
      await tester.pumpAndSettle();
      final badge = tester.getRect(arrow);
      final element = tester.element(arrow);
      expect(badge.width, 12);
      expect(distanceFromMark(badge), isPositive);
      expect(badge.center.dy, greaterThan(tester.getCenter(mark).dy));

      await tester.pumpWidget(nav(collapsed: false));
      expect(tester.getRect(arrow), badge);
      await tester.pump(motion ~/ 2);
      final midway = tester.getRect(arrow);
      expect(tester.element(arrow), same(element));
      expect(
        midway.width,
        closeTo(12 + 6 * (tester.getSize(rail).width - 72) / (240 - 72), 0.01),
      );
      expect(distanceFromMark(midway), greaterThan(distanceFromMark(badge)));
      expect(midway.center.dy, lessThan(badge.center.dy));

      await tester.pumpWidget(nav(collapsed: true));
      expect(tester.getRect(arrow), midway);
      await tester.pump(motion ~/ 2);
      final returning = tester.getRect(arrow);
      expect(
        distanceFromMark(returning),
        inExclusiveRange(distanceFromMark(badge), distanceFromMark(midway)),
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(arrow), badge);

      await tester.pumpWidget(nav(collapsed: false));
      await tester.pumpAndSettle();
      final trailing = tester.getRect(arrow);
      expect(tester.element(arrow), same(element));
      expect(trailing.width, 18);
      expect(trailing.center.dy, tester.getCenter(mark).dy);
      expect(distanceFromMark(trailing), greaterThan(distanceFromMark(midway)));
      expect(find.byTooltip('Back to Groups'), findsOneWidget);
    }
  });

  testWidgets('a selected depth-2 row expands its parent', (tester) async {
    await tester.pumpWidget(
      _host(_nav(inList: true, withExpense: true, selected: _expense)),
    );
    expect(find.byIcon(Icons.expand_more), findsOneWidget);
    final parent = tester.widget<Text>(
      find.descendant(
        of: find.byKey(_expenses),
        matching: find.text('Expenses'),
      ),
    );
    expect(parent.style?.fontWeight, FontWeight.w700);
    await tester.pumpWidget(_host(_nav(inList: true, selected: _map)));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.expand_more), findsNothing);
  });

  testWidgets('context rows grow in and shrink out; the rail stays', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_nav()));
    final rail = find.byKey(const ValueKey('safaeh_branch_nav_rail'));
    final before = tester.element(rail);
    final groupsTop = tester.getTopLeft(find.byKey(_groups));
    final profileTop = tester.getTopLeft(find.byKey(_profile));

    await tester.pumpWidget(_host(_nav(inList: true)));
    await tester.pump(const Duration(milliseconds: 100));
    // Mid-insert: the new rows are there but not yet full height.
    final sizes = tester.widgetList<Align>(
      find.ancestor(of: find.byKey(_expenses), matching: find.byType(Align)),
    );
    expect(
      sizes.map((a) => a.heightFactor).whereType<double>().first,
      inExclusiveRange(0.0, 1.0),
    );
    await tester.pumpAndSettle();
    expect(identical(tester.element(rail), before), isTrue);
    // The row that stayed did not move.
    expect(tester.getTopLeft(find.byKey(_groups)), groupsTop);
    expect(tester.getTopLeft(find.byKey(_profile)), profileTop);
    expect(find.text('Expenses'), findsOneWidget);

    await tester.pumpWidget(_host(_nav()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Expenses'), findsOneWidget); // still leaving
    await tester.pumpAndSettle();
    expect(find.text('Expenses'), findsNothing);
    expect(tester.getTopLeft(find.byKey(_profile)), profileTop);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the title crossfades between contexts', (tester) async {
    await tester.pumpWidget(_host(_nav()));
    await tester.pumpWidget(_host(_nav(inList: true)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Demo'), findsOneWidget);
    expect(find.text('Personal Test'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Demo'), findsNothing);
  });

  testWidgets('long titles follow their script with a mirrored end inset', (
    tester,
  ) async {
    for (final (uiDirection, title, titleDirection) in [
      (TextDirection.rtl, 'Thailand & Vietnam in 21 days', TextDirection.ltr),
      (TextDirection.ltr, 'رحلة طويلة إلى تايلاند وفيتنام', TextDirection.rtl),
    ]) {
      await tester.pumpWidget(
        _host(
          SafaehBranchSidenav(title: title, items: const []),
          dir: uiDirection,
        ),
      );
      await tester.pumpAndSettle();

      final rail = tester.getRect(
        find.byKey(const ValueKey('safaeh_branch_nav_rail')),
      );
      final titleFinder = find.text(title);
      final text = tester.widget<Text>(titleFinder);
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: titleFinder, matching: find.byType(RichText)),
      );
      final bounds = tester.getRect(titleFinder);
      final rtl = uiDirection == TextDirection.rtl;

      expect(text.textDirection, titleDirection);
      expect(text.textAlign, rtl ? TextAlign.right : TextAlign.left);
      expect(paragraph.didExceedMaxLines, isTrue);
      expect(rtl ? rail.right - bounds.right : bounds.left - rail.left, 72);
      expect(rtl ? bounds.left - rail.left : rail.right - bounds.right, 16);
    }
  });

  testWidgets('collapsing morphs the width and keeps pinned rows', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_nav(onToggle: () {})));
    final rail = find.byKey(const ValueKey('safaeh_branch_nav_rail'));
    expect(tester.getSize(rail).width, 240);
    expect(find.byKey(const ValueKey('safaeh_branch_nav_collapse')), findsOne);
    await tester.pumpWidget(_host(_nav(collapsed: true, onToggle: () {})));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getSize(rail).width, inExclusiveRange(72.0, 240.0));
    await tester.pumpAndSettle();
    expect(tester.getSize(rail).width, 72);
    expect(find.byKey(const ValueKey('safaeh_branch_nav_expand')), findsOne);
    expect(find.byKey(_profile), findsOneWidget);
  });

  testWidgets('taps reach the row and RTL lays out', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(
      _host(
        SafaehBranchSidenav(
          title: 'مخطط الرحلات',
          items: [
            SafaehBranchNavItem(
              id: _groups,
              label: 'الرحلات',
              icon: Icons.luggage,
              onTap: () => tapped++,
            ),
            _item(_expenses, 'الخطة', depth: 1),
          ],
        ),
        dir: TextDirection.rtl,
      ),
    );
    await tester.tap(find.byKey(_groups));
    expect(tapped, 1);
    // Indent grows from the start (right) edge in RTL.
    final a = tester.getTopRight(find.byKey(_groups)).dx;
    final b = tester.getTopRight(find.byKey(_expenses)).dx;
    expect(a - b, 16);
    expect(tester.takeException(), isNull);
  });

  testWidgets('highlightAncestors fills the rows the selection branches from', (
    tester,
  ) async {
    Color? fill(Key id) {
      final m = tester.widget<Material>(
        find
            .ancestor(of: find.byKey(id), matching: find.byType(Material))
            .first,
      );
      return m.color;
    }

    SafaehBranchSidenav nav({required bool on}) => SafaehBranchSidenav(
      title: 'Personal Test',
      selectedId: _expense,
      highlightAncestors: on,
      items: [
        _item(_groups, 'Groups'),
        _item(_expenses, 'Expenses', depth: 1),
        _item(_expense, 'Chai', depth: 2),
        _item(_map, 'Map', depth: 1),
      ],
    );

    await tester.pumpWidget(_host(nav(on: true)));
    await tester.pumpAndSettle();
    final cs = Theme.of(tester.element(find.byKey(_groups))).colorScheme;
    expect(fill(_groups), cs.secondaryContainer);
    expect(fill(_expenses), cs.secondaryContainer);
    expect(fill(_expense), cs.onSurface); // the selection itself
    expect(fill(_map), Colors.transparent); // a sibling, not on the path

    // A line joins the path: out of Groups, through Expenses and into Chai.
    Finder line(bool inLine, bool outLine) =>
        find.byKey(ValueKey('safaeh_branch_line_${inLine}_$outLine'));
    expect(line(false, true), findsOneWidget); // Groups
    expect(line(true, true), findsOneWidget); // Expenses
    expect(line(true, false), findsOneWidget); // Chai
    expect(line(false, false), findsOneWidget); // Map, not on the path

    // Moving the selection to Map retracts the old line and draws a new one
    // from Groups; mid-animation and at rest nothing throws.
    await tester.pumpWidget(
      _host(
        SafaehBranchSidenav(
          title: 'Personal Test',
          selectedId: _map,
          highlightAncestors: true,
          items: [
            _item(_groups, 'Groups'),
            _item(_expenses, 'Expenses', depth: 1),
            _item(_expense, 'Chai', depth: 2),
            _item(_map, 'Map', depth: 1),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(fill(_groups), cs.secondaryContainer);
    expect(fill(_expenses), Colors.transparent);
    expect(line(true, false), findsOneWidget); // Map now ends the path

    // Off by default: only the selected row is filled.
    await tester.pumpWidget(_host(nav(on: false)));
    await tester.pumpAndSettle();
    expect(fill(_groups), Colors.transparent);
    expect(fill(_expenses), Colors.transparent);
  });

  testWidgets('closing a branch keeps its join connected while it fades', (
    tester,
  ) async {
    Widget nav({required bool branchOpen}) => _host(
      SafaehBranchSidenav(
        title: '',
        collapsed: true,
        highlightAncestors: true,
        selectedId: branchOpen ? _expenses : _map,
        duration: const Duration(milliseconds: 220),
        items: [
          SafaehBranchNavItem(
            id: _groups,
            label: 'Groups',
            icon: Icons.circle_outlined,
            trailingIcon: branchOpen ? Icons.arrow_back : null,
            onTap: () {},
          ),
          if (branchOpen) _item(_expenses, 'Expenses', depth: 1),
          _item(_map, 'Map'),
        ],
      ),
    );

    final parent = find.byKey(_groups);
    final row = find.ancestor(of: parent, matching: find.byType(Stack)).first;
    final material = find.ancestor(of: parent, matching: find.byType(Material));
    double fillAlpha() => tester.widget<Material>(material.first).color!.a;
    final icon = find.descendant(
      of: parent,
      matching: find.byIcon(Icons.circle_outlined),
    );
    Color? iconColor() => IconTheme.of(tester.element(icon)).color;
    final arrow = find.byIcon(Icons.arrow_back);
    double arrowAlpha() => tester
        .widget<FadeTransition>(
          find.ancestor(of: arrow, matching: find.byType(FadeTransition)).first,
        )
        .opacity
        .value;
    Finder join({required bool open}) => find.descendant(
      of: row,
      matching: find.byKey(ValueKey('safaeh_branch_line_false_$open')),
    );
    final childJoin = find.byKey(
      const ValueKey('safaeh_branch_line_true_false'),
    );

    await tester.pumpWidget(nav(branchOpen: true));
    await tester.pumpAndSettle();
    final element = tester.element(parent);
    final childJoinElement = tester.element(childJoin);
    final arrowRect = tester.getRect(arrow);
    final colors = Theme.of(element).colorScheme;
    expect(fillAlpha(), 1);
    expect(iconColor(), colors.onSecondaryContainer);
    expect(arrowAlpha(), 1);
    expect(join(open: true), paintsExactlyCountTimes(#drawRect, 1));
    expect(childJoin, paintsExactlyCountTimes(#drawRect, 1));

    await tester.pumpWidget(nav(branchOpen: false));
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.element(parent), same(element));
    expect(find.byKey(_expenses), findsOneWidget);
    expect(fillAlpha(), allOf(greaterThan(0), lessThan(1)));
    expect(
      iconColor(),
      Color.lerp(colors.onSurface, colors.onSecondaryContainer, fillAlpha()),
    );
    expect(tester.getRect(arrow), arrowRect);
    expect(arrowAlpha(), closeTo(fillAlpha(), 0.01));
    expect(join(open: false), paintsExactlyCountTimes(#clipPath, 1));
    expect(tester.element(childJoin), same(childJoinElement));
    expect(childJoin, paintsExactlyCountTimes(#drawRect, 1));
    await tester.pumpAndSettle();
    expect(find.byKey(_expenses), findsNothing);
    expect(arrow, findsNothing);
    expect(fillAlpha(), 0);
    expect(iconColor(), colors.onSurface);
    expect(join(open: false), paintsExactlyCountTimes(#drawRect, 0));
  });
}
