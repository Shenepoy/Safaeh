import 'dart:ui' show Tristate;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:safaeh/safaeh.dart';

void main() {
  testWidgets('styles the closed trigger, open trigger, panel and rows', (
    tester,
  ) async {
    const closedColor = Color(0xff2f5268);
    const openColor = Color(0xff483d71);
    const panelColor = Color(0xfff5f0ff);
    const optionColor = Color(0xffece5fa);
    const selectedColor = Color(0xffd5c6f1);
    const labelColor = Color(0xff33234f);
    const triggerShape = StadiumBorder();
    const panelShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(24)),
      side: BorderSide(color: openColor, width: 2),
    );
    int? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(visualDensity: VisualDensity.compact),
        home: Scaffold(
          body: Center(
            child: SafaehAnchoredDropdownChip<int>.scrollable(
              key: const ValueKey('styled_dropdown'),
              icon: Icons.filter_alt_outlined,
              label: 'Choose',
              selected: 1,
              options: const [
                SafaehDropdownOption(value: 1, label: 'One', icon: Icons.star),
                SafaehDropdownOption(value: 2, label: 'Two'),
              ],
              onSelected: (value) => selected = value,
              style: const SafaehDropdownStyle(
                closedTrigger: SafaehDropdownTriggerStyle(
                  backgroundColor: closedColor,
                  labelStyle: TextStyle(color: Colors.white),
                  shape: triggerShape,
                ),
                openTrigger: SafaehDropdownTriggerStyle(
                  backgroundColor: openColor,
                  padding: EdgeInsets.symmetric(horizontal: 48),
                  minimumHeight: 56,
                  indicatorIcon: Icons.close,
                ),
                panel: SafaehDropdownPanelStyle(
                  backgroundColor: panelColor,
                  shape: panelShape,
                  elevation: 2,
                  optionSpacing: 12,
                  scrollbarGutter: 20,
                ),
                optionStyle: ButtonStyle(
                  backgroundColor: WidgetStatePropertyAll(optionColor),
                  textStyle: WidgetStatePropertyAll(TextStyle(fontSize: 16)),
                ),
                selectedOptionStyle: ButtonStyle(
                  backgroundColor: WidgetStatePropertyAll(selectedColor),
                  foregroundColor: WidgetStatePropertyAll(labelColor),
                  iconColor: WidgetStatePropertyAll(labelColor),
                  iconSize: WidgetStatePropertyAll(24),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final trigger = find.byKey(const ValueKey('styled_dropdown'));
    final triggerMaterial = find
        .ancestor(of: find.text('Choose'), matching: find.byType(Material))
        .first;
    expect(tester.widget<Material>(triggerMaterial).color, closedColor);
    final closedWidth = tester.getSize(trigger).width;

    await tester.tap(trigger);
    await tester.pumpAndSettle();

    expect(tester.widget<Material>(triggerMaterial).color, openColor);
    expect(tester.widget<Material>(triggerMaterial).shape, triggerShape);
    expect(tester.widget<Text>(find.text('Choose')).style?.color, Colors.white);
    expect(find.byIcon(Icons.close), findsOneWidget);
    expect(tester.getSize(trigger).height, 56);
    expect(tester.getSize(trigger).width, greaterThan(closedWidth));

    final normalRow = find.widgetWithText(MenuItemButton, 'Two');
    final selectedRow = find.widgetWithText(MenuItemButton, 'One');
    final panel = find
        .ancestor(of: normalRow, matching: find.byType(Material))
        .first;
    expect(tester.widget<Material>(panel).color, panelColor);
    expect(tester.widget<Material>(panel).shape, panelShape);
    expect(tester.widget<Material>(panel).elevation, 2);
    expect(
      tester.getSize(panel).width,
      greaterThanOrEqualTo(tester.getSize(trigger).width),
    );
    expect(
      tester.getTopLeft(normalRow).dy - tester.getBottomLeft(selectedRow).dy,
      12,
    );
    final rowGutter =
        tester.getTopRight(find.byType(Scrollbar)).dx -
        tester.getTopRight(selectedRow).dx;
    expect(rowGutter, 20);

    final rowMaterial = find
        .ancestor(of: find.text('Two'), matching: find.byType(Material))
        .first;
    final selectionMaterial = find
        .ancestor(of: find.text('One'), matching: find.byType(Material))
        .first;
    expect(tester.widget<Material>(rowMaterial).color, optionColor);
    expect(tester.widget<Material>(selectionMaterial).color, selectedColor);
    final selectedLabel = tester.widget<Text>(find.text('One'));
    expect(selectedLabel.style?.fontSize, 16);
    expect(selectedLabel.style?.color, labelColor);
    final optionIconTheme = IconTheme.of(
      tester.element(find.byIcon(Icons.star)),
    );
    expect(optionIconTheme.color, labelColor);
    expect(optionIconTheme.size, 24);

    await tester.tap(normalRow);
    await tester.pumpAndSettle();
    expect(selected, 2);
    expect(tester.widget<Material>(triggerMaterial).color, closedColor);
  });

  testWidgets('menu is at least as wide as its trigger', (tester) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SafaehAnchoredDropdownChip<int>(
              key: const ValueKey('dropdown'),
              icon: Icons.filter_alt_outlined,
              label: 'A long trigger label',
              selected: 1,
              options: const [
                SafaehDropdownOption(value: 1, label: 'One'),
                SafaehDropdownOption(value: 2, label: 'Two'),
              ],
              onSelected: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final trigger = find.byKey(const ValueKey('dropdown'));
    final triggerWidth = tester.getSize(trigger).width;

    await tester.tap(find.text('A long trigger label'));
    await tester.pumpAndSettle();

    final menuItem = find.byType(MenuItemButton).first;
    final menu = find
        .ancestor(of: menuItem, matching: find.byType(Material))
        .first;
    expect(tester.getSize(menu).width, closeTo(triggerWidth, 0.01));
  });

  testWidgets('scrollable menu caps its height and returns a later choice', (
    tester,
  ) async {
    int? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SafaehAnchoredDropdownChip<int>.scrollable(
              icon: Icons.filter_alt_outlined,
              label: 'Choose an option',
              selected: 1,
              maxHeight: 160,
              options: [
                for (var i = 1; i <= 12; i++)
                  SafaehDropdownOption(value: i, label: 'Option $i'),
              ],
              onSelected: (value) => selected = value,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Choose an option'));
    await tester.pumpAndSettle();

    final menu = find.byType(Scrollable);
    final lastOption = find.text('Option 12').hitTestable();
    expect(tester.getSize(menu).height, lessThanOrEqualTo(160));
    expect(lastOption, findsNothing);

    await tester.dragUntilVisible(lastOption, menu, const Offset(0, -100));
    await tester.tap(lastOption);
    await tester.pumpAndSettle();

    expect(selected, 12);
    expect(menu, findsNothing);
  });

  for (final direction in TextDirection.values) {
    testWidgets(
      'scrollbar gutter keeps clear of options in ${direction.name}',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(platform: TargetPlatform.linux),
            builder: (context, child) =>
                Directionality(textDirection: direction, child: child!),
            home: Scaffold(
              body: Center(
                child: SafaehAnchoredDropdownChip<int>.scrollable(
                  icon: Icons.filter_alt_outlined,
                  label: 'Choose an option',
                  selected: 1,
                  maxHeight: 160,
                  options: [
                    for (var i = 1; i <= 8; i++)
                      SafaehDropdownOption(value: i, label: 'Option $i'),
                  ],
                  onSelected: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Choose an option'));
        await tester.pumpAndSettle();

        final scrollable = tester.state<ScrollableState>(
          find.byType(Scrollable),
        );
        expect(scrollable.position.maxScrollExtent, greaterThan(0));

        final viewport = tester.getRect(find.byType(Scrollbar));
        final row = tester.getRect(
          find.widgetWithText(MenuItemButton, 'Option 1'),
        );
        final gutter = switch (direction) {
          TextDirection.ltr => viewport.right - row.right,
          TextDirection.rtl => row.left - viewport.left,
        };
        // Desktop draws an 8 px thumb plus a 2 px margin. Leave a visible gap.
        expect(gutter, greaterThan(10));
      },
    );
  }

  for (final selected in [10, 12]) {
    testWidgets('opens on a full row with edge fades for choice $selected', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SafaehAnchoredDropdownChip<int>.scrollable(
                icon: Icons.filter_alt_outlined,
                label: 'Choose an option',
                selected: selected,
                maxHeight: 160,
                options: [
                  for (var i = 1; i <= 12; i++)
                    SafaehDropdownOption(value: i, label: 'Option $i'),
                ],
                onSelected: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Choose an option'));
      await tester.pumpAndSettle();

      final scrollable = find.byType(Scrollable);
      final viewport = tester.getRect(scrollable);
      final rows = find
          .byType(MenuItemButton)
          .evaluate()
          .map((element) => tester.getRect(find.byWidget(element.widget)));
      final firstVisible = rows.firstWhere(
        (rect) => rect.bottom > viewport.top + 0.01,
      );
      expect(firstVisible.top, closeTo(viewport.top, 0.01));

      final selectedRow = find.widgetWithText(
        MenuItemButton,
        'Option $selected',
      );
      expect(
        tester.getRect(selectedRow).bottom,
        lessThanOrEqualTo(viewport.bottom + 0.01),
      );

      final paint = find
          .ancestor(
            of: selectedRow,
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is CustomPaint && widget.foregroundPainter != null,
            ),
          )
          .first;
      void drawFades(Canvas canvas) => tester
          .widget<CustomPaint>(paint)
          .foregroundPainter!
          .paint(canvas, tester.getSize(paint));

      expect(
        drawFades,
        paintsExactlyCountTimes(#drawRect, selected == 12 ? 1 : 2),
      );
      final position = tester.state<ScrollableState>(scrollable).position;
      position.jumpTo(0);
      await tester.pumpAndSettle();
      expect(drawFades, paintsExactlyCountTimes(#drawRect, 1));
    });
  }

  testWidgets('keyboard opens at the selected row and returns to the chip', (
    tester,
  ) async {
    int? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SafaehAnchoredDropdownChip<int>.scrollable(
              icon: Icons.filter_alt_outlined,
              label: 'Choose an option',
              selected: 10,
              maxHeight: 160,
              options: [
                for (var i = 1; i <= 12; i++)
                  SafaehDropdownOption(value: i, label: 'Option $i'),
              ],
              onSelected: (value) => selected = value,
            ),
          ),
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    final triggerFocus = FocusManager.instance.primaryFocus;

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    final triggerSemantics = tester
        .getSemantics(find.text('Choose an option'))
        .getSemanticsData();
    expect(triggerSemantics.flagsCollection.isExpanded, Tristate.isTrue);
    final row = find.widgetWithText(MenuItemButton, 'Option 10');
    expect(row.hitTestable(), findsOneWidget);
    expect(tester.widget<MenuItemButton>(row).trailingIcon, isNull);
    final rowSemantics = tester.getSemantics(row).getSemanticsData();
    expect(rowSemantics.label, 'Option 10');
    expect(rowSemantics.flagsCollection.isSelected, Tristate.isTrue);
    expect(
      tester.widget<MenuItemButton>(row).focusNode?.hasPrimaryFocus,
      isTrue,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(row, findsNothing);
    expect(FocusManager.instance.primaryFocus, same(triggerFocus));

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(selected, 11);
    expect(FocusManager.instance.primaryFocus, same(triggerFocus));
  });

  testWidgets('compact chip fits a narrow RTL layout with large text', (
    tester,
  ) async {
    const label = 'اختيار يوم آخر من أيام الرحلة';
    final chip = find.byKey(const ValueKey('narrow_chip'));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: MediaQuery.withClampedTextScaling(
              minScaleFactor: 2,
              maxScaleFactor: 2,
              child: Center(
                child: SizedBox(
                  width: 130,
                  child: SafaehAnchoredDropdownChip<int>(
                    key: const ValueKey('narrow_chip'),
                    icon: Icons.calendar_today_outlined,
                    label: label,
                    selected: 1,
                    options: const [
                      SafaehDropdownOption(value: 1, label: label),
                      SafaehDropdownOption(value: 2, label: 'اليوم الثاني'),
                    ],
                    onSelected: (_) {},
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(chip).width, 130);
    expect(tester.getSize(chip).height, greaterThanOrEqualTo(48));
    expect(
      tester.getTopLeft(find.byIcon(Icons.calendar_today_outlined)).dx,
      greaterThan(tester.getTopLeft(find.byIcon(Icons.expand_more_rounded)).dx),
    );
    expect(tester.takeException(), isNull);

    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(MenuItemButton, label).hitTestable(),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('checkbox choices update independently and keep the menu open', (
    tester,
  ) async {
    final selected = <int>{1};
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: StatefulBuilder(
              builder: (context, setState) =>
                  SafaehAnchoredToggleDropdownChip<int>(
                    icon: Icons.filter_alt_outlined,
                    label: 'Filters',
                    iconOnly: true,
                    style: const SafaehDropdownStyle(
                      openTrigger: SafaehDropdownTriggerStyle(
                        icon: Icons.close,
                      ),
                    ),
                    selectedValues: selected,
                    options: const [
                      SafaehDropdownOption(value: 1, label: 'One'),
                      SafaehDropdownOption(value: 2, label: 'Two'),
                    ],
                    onToggled: (value, checked) => setState(() {
                      if (checked) {
                        selected.add(value);
                      } else {
                        selected.remove(value);
                      }
                    }),
                  ),
            ),
          ),
        ),
      ),
    );
    final trigger = find.byTooltip('Filters');
    expect(tester.getSize(trigger), const Size(48, 48));
    await tester.tap(trigger);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.close), findsOneWidget);

    final toggles = find.byType(CheckboxMenuButton);
    await tester.tap(find.text('Two'));
    await tester.pumpAndSettle();
    expect(find.text('Two').hitTestable(), findsOneWidget);
    expect(tester.widgetList<CheckboxMenuButton>(toggles).map((w) => w.value), [
      true,
      true,
    ]);

    await tester.tap(find.text('One'));
    await tester.pumpAndSettle();
    expect(selected, {2});
    expect(tester.widgetList<CheckboxMenuButton>(toggles).map((w) => w.value), [
      false,
      true,
    ]);

    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(toggles, findsNothing);
    expect(find.byIcon(Icons.filter_alt_outlined), findsOneWidget);
  });
}
