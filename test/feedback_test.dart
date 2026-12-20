import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safaeh/safaeh.dart';

void main() {
  test('20 distinct feedback effects support independent timing overrides', () {
    const effects = SafaehFeedbackEffect.values;
    expect(effects, hasLength(20));
    final poses = {
      for (final effect in effects)
        (
          effect.offset,
          effect.scale,
          effect.axisScale,
          effect.rotation,
          effect.opacity,
          effect.revealFraction,
        ),
    };
    expect(poses, hasLength(20));
    for (final effect in effects) {
      expect(effect.enter().duration, greaterThan(Duration.zero));
      expect(effect.exit().duration, greaterThan(Duration.zero));
      final customExit = effect.exit(
        duration: const Duration(milliseconds: 73),
        curve: Curves.easeInOutSine,
      );
      expect(customExit.duration, const Duration(milliseconds: 73));
      expect(customExit.curve, same(Curves.easeInOutSine));
      expect(customExit.offset, effect.enter().offset);
    }
  });

  for (final effect in SafaehFeedbackEffect.values) {
    testWidgets('${effect.label} runs as both feedback phases', (tester) async {
      final motion = SafaehFeedbackMotion(
        enter: effect.enter(),
        exit: effect.exit(),
      );
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) =>
              SafaehFeedbackHost(motion: motion, child: child!),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => context.showSafaehFeedback(
                  'Saved',
                  duration: Duration.zero,
                ),
                child: const Text('Show'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Show'));
      await tester.pumpAndSettle();
      final close = find.byTooltip('Close').hitTestable();
      expect(close, findsOneWidget);
      await tester.tap(close);
      await tester.pump();
      await tester.pump(motion.exit.duration ~/ 2);
      final surface = find.byType(SafaehFeedbackSurface);
      expect(surface, findsOneWidget);
      await tester.pumpAndSettle();
      expect(surface, findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('feedback host renders shared messages and actions', (
    tester,
  ) async {
    var actionCount = 0;
    await tester.pumpWidget(
      SafaehFeedbackHost(
        child: MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => context.showSafaehFeedbackWithAction(
                'Deleted',
                actionLabel: 'Undo',
                onAction: () => actionCount++,
              ),
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Deleted', skipOffstage: false), findsOneWidget);
    expect(find.text('Undo', skipOffstage: false), findsOneWidget);
    await tester.tap(find.text('Undo', skipOffstage: false));
    expect(actionCount, 1);
    await tester.pumpAndSettle();
    expect(find.text('Deleted', skipOffstage: false), findsNothing);
  });

  for (final (viewport, textScale, phone) in const [
    (Size(320, 640), 2.0, true),
    (Size(768, 1024), 1.0, false),
    (Size(1440, 900), 1.0, false),
  ]) {
    testWidgets('feedback fits a ${viewport.width} px viewport', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = viewport;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      var actions = 0;
      const message = 'Saved your updates to the itinerary.';
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: SafaehFeedbackHost(
              itemWidthBuilder: (context) =>
                  (MediaQuery.sizeOf(context).width - 32).clamp(0.0, 420.0),
              child: child!,
            ),
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => context.showSafaehFeedbackWithAction(
                  message,
                  actionLabel: 'Undo changes',
                  onAction: () => actions++,
                  duration: Duration.zero,
                ),
                child: const Text('Show'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Show'));
      await tester.pumpAndSettle();

      final surface = find.byType(SafaehFeedbackSurface);
      final action = find.widgetWithText(TextButton, 'Undo changes');
      final close = find.byTooltip('Close');
      expect(
        tester.getSize(surface).width,
        lessThanOrEqualTo(viewport.width - 32),
      );
      expect(tester.getSize(action).height, greaterThanOrEqualTo(48));
      expect(close, phone ? findsNothing : findsOneWidget);
      final messageText = find.text(message);
      final label = tester.widget<Text>(messageText);
      expect(label.maxLines, 1);
      expect(label.overflow, TextOverflow.ellipsis);
      expect(
        tester
            .getSemantics(messageText)
            .getSemanticsData()
            .flagsCollection
            .isLiveRegion,
        isTrue,
      );
      expect(
        tester.getCenter(action).dy,
        closeTo(tester.getCenter(messageText).dy, 1),
      );
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.tap(phone ? messageText : close);
      await tester.pumpAndSettle();
      expect(surface, findsNothing);
      expect(actions, 0);
    });
  }

  for (final direction in TextDirection.values) {
    testWidgets('overflowing phone feedback scrolls in ${direction.name}', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);
      const message =
          'The booking and all its attachments moved to the next day.';
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => Directionality(
            textDirection: direction,
            child: SafaehFeedbackHost(itemWidth: 288, child: child!),
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => context.showSafaehFeedbackWithAction(
                  message,
                  actionLabel: 'Undo',
                  onAction: () {},
                  duration: Duration.zero,
                  motion: const SafaehFeedbackMotion(
                    enter: SafaehFeedbackTransition(duration: Duration.zero),
                    exit: SafaehFeedbackTransition(
                      duration: Duration(milliseconds: 180),
                    ),
                  ),
                ),
                child: const Text('Show'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Show'));
      final messageText = find.text(message);
      for (var i = 0; i < 6 && messageText.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(SafaehFeedbackSurface), findsOneWidget);
      expect(messageText, findsOneWidget);
      expect(tester.widget<Text>(messageText).overflow, TextOverflow.ellipsis);

      await tester.pump(const Duration(seconds: 1));
      final start = tester.getTopLeft(messageText).dx;
      await tester.pump(const Duration(milliseconds: 500));
      final moved = tester.getTopLeft(messageText).dx - start;
      expect(moved, closeTo(direction == TextDirection.rtl ? 14 : -14, 1));
      expect(tester.widget<Text>(messageText).maxLines, 1);
      expect(find.byTooltip('Close'), findsNothing);

      await tester.pump(const Duration(seconds: 45));
      expect(tester.binding.hasScheduledFrame, isTrue);
      expect(messageText, findsOneWidget);
      final toast = tester.getRect(find.byType(SafaehFeedbackSurface));
      await tester.dragFrom(
        toast.center,
        direction == TextDirection.rtl
            ? const Offset(80, 0)
            : const Offset(0, -80),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      expect(messageText, findsOneWidget);
      await tester.pumpAndSettle();
      expect(messageText, findsNothing);
    });
  }

  testWidgets('feedback uses independent enter and exit motion', (
    tester,
  ) async {
    const motion = SafaehFeedbackMotion(
      enter: SafaehFeedbackTransition(
        duration: Duration(milliseconds: 400),
        offset: Offset(0, 0.5),
        opacity: 1,
      ),
      exit: SafaehFeedbackTransition(
        duration: Duration(milliseconds: 100),
        offset: Offset(0.5, 0),
        opacity: 0.5,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) =>
            SafaehFeedbackHost(motion: motion, child: child!),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => context.showSafaehFeedback('Saved'),
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    final surface = find.byType(SafaehFeedbackSurface);
    final initial = tester.getTopLeft(surface);
    await tester.pump(const Duration(milliseconds: 200));
    final middle = tester.getTopLeft(surface);
    await tester.pump(const Duration(milliseconds: 200));
    final settled = tester.getRect(surface);
    expect(initial.dy, greaterThan(middle.dy));
    expect(middle.dy, closeTo((initial.dy + settled.top) / 2, 1));

    await tester.tap(find.byTooltip('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      tester.getTopLeft(surface).dx,
      closeTo(settled.left + settled.width * 0.25, 1),
    );
    expect(find.byTooltip('Close').hitTestable(), findsNothing);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    expect(surface, findsNothing);
  });

  testWidgets('reduced motion skips requested feedback transitions', (
    tester,
  ) async {
    const motion = SafaehFeedbackMotion(
      enter: SafaehFeedbackTransition(
        duration: Duration(seconds: 4),
        offset: Offset(0, 1),
      ),
      exit: SafaehFeedbackTransition(duration: Duration(seconds: 4)),
    );
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: SafaehFeedbackHost(child: child!),
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => context.showSafaehFeedback(
                'Saved',
                motion: motion,
                duration: Duration.zero,
              ),
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    final close = find.byTooltip('Close').hitTestable();
    expect(close, findsOneWidget);
    await tester.tap(close);
    await tester.pump();
    expect(find.text('Saved'), findsNothing);
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('host appearance styles the surface, badge, and both controls', (
    tester,
  ) async {
    const surfaceColor = Color(0xfff7eadf);
    const badgeColor = Color(0xff106f65);
    const actionColor = Color(0xffd8eadc);
    const closeColor = Color(0xffead3c1);
    const shape = StadiumBorder();
    const themeStyle = SafaehFeedbackStyle(
      backgroundColor: surfaceColor,
      shape: shape,
      textStyle: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
      statusIcon: SafaehFeedbackIconStyle(
        icon: Icons.star_outline,
        backgroundColor: badgeColor,
        foregroundColor: Colors.white,
        shape: CircleBorder(),
        iconSize: 20,
      ),
      actionStyle: ButtonStyle(
        backgroundColor: WidgetStatePropertyAll(actionColor),
      ),
      closeButtonStyle: ButtonStyle(
        backgroundColor: WidgetStatePropertyAll(closeColor),
      ),
      closeIcon: Icons.cancel_outlined,
    );
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) =>
            SafaehFeedbackHost(style: themeStyle, child: child!),
        home: Scaffold(
          body: Builder(
            builder: (context) => Row(
              children: [
                TextButton(
                  onPressed: () => context.showSafaehFeedbackWithAction(
                    'Saved',
                    actionLabel: 'Undo',
                    onAction: () {},
                  ),
                  child: const Text('Show'),
                ),
                TextButton(
                  onPressed: () => context.showSafaehFeedback(
                    'Custom message',
                    style: const SafaehFeedbackStyle(
                      backgroundColor: Colors.white,
                    ),
                  ),
                  child: const Text('Show custom'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    final surface = find.byType(SafaehFeedbackSurface);
    Finder materialFor(Finder child) =>
        find.ancestor(of: child, matching: find.byType(Material)).first;
    final surfaceMaterial = tester.widget<Material>(
      materialFor(find.text('Saved')),
    );
    expect(surfaceMaterial.color, surfaceColor);
    expect(surfaceMaterial.shape, shape);
    final badge = find.byIcon(Icons.star_outline);
    expect(tester.widget<Icon>(badge).color, Colors.white);
    expect(tester.widget<Icon>(badge).size, 20);
    final badgeBox = find
        .ancestor(of: badge, matching: find.byType(DecoratedBox))
        .first;
    expect(
      (tester.widget<DecoratedBox>(badgeBox).decoration as ShapeDecoration)
          .color,
      badgeColor,
    );
    expect(
      tester.widget<Material>(materialFor(find.text('Undo'))).color,
      actionColor,
    );
    expect(
      tester
          .widget<Material>(materialFor(find.byIcon(Icons.cancel_outlined)))
          .color,
      closeColor,
    );

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(surface, findsNothing);
    await tester.tap(find.text('Show custom'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Material>(materialFor(find.text('Custom message'))).color,
      Colors.white,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('new feedback uses the new width after a resize', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => SafaehFeedbackHost(
          itemWidthBuilder: (context) =>
              (MediaQuery.sizeOf(context).width - 32).clamp(0.0, 420.0),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  context.showSafaehFeedback('Saved', duration: Duration.zero),
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );
    final surface = find.byType(SafaehFeedbackSurface);
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    expect(tester.getSize(surface).width, 288);

    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 100));
    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    expect(tester.getSize(surface).width, 420);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('custom feedback receives a dismissal callback', (tester) async {
    await tester.pumpWidget(
      SafaehFeedbackHost(
        child: MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => context.showSafaehCustomFeedback(
                builder: (context, dismiss) => TextButton(
                  onPressed: dismiss,
                  child: const Text('Close feedback'),
                ),
              ),
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Close feedback', skipOffstage: false), findsOneWidget);

    await tester.tap(find.text('Close feedback', skipOffstage: false));
    await tester.pumpAndSettle();
    expect(find.text('Close feedback', skipOffstage: false), findsNothing);
  });

  for (final brightness in Brightness.values) {
    testWidgets('custom feedback uses modern ${brightness.name} text theme', (
      tester,
    ) async {
      final color = brightness == Brightness.dark ? Colors.lime : Colors.teal;
      final base = ThemeData(brightness: brightness);
      final theme = base.copyWith(
        textTheme: base.textTheme.copyWith(
          bodyLarge: TextStyle(color: color, fontSize: 27),
        ),
      );
      late TextStyle builderStyle;
      await tester.pumpWidget(
        SafaehFeedbackHost(
          child: MaterialApp(
            theme: theme,
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => context.showSafaehCustomFeedback(
                  duration: Duration.zero,
                  builder: (context, _) {
                    builderStyle = DefaultTextStyle.of(context).style;
                    return const Text('Custom themed message');
                  },
                ),
                child: const Text('Show'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Show'));
      await tester.pumpAndSettle();

      final context = tester.element(find.text('Custom themed message'));
      final textStyle = DefaultTextStyle.of(context).style;
      expect(textStyle.color, color);
      expect(textStyle.fontSize, 27);
      expect(builderStyle.color, color);
      expect(builderStyle.fontSize, 27);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('feedback dismisses on a swipe in any direction', (tester) async {
    Future<void> show(WidgetTester tester) async {
      await tester.tap(find.text('Show'));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('Swipe me'), findsOneWidget);
    }

    await tester.pumpWidget(
      SafaehFeedbackHost(
        child: MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => context.showSafaehFeedback('Swipe me'),
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );

    for (final delta in const [
      Offset(-80, 0),
      Offset(80, 0),
      Offset(0, -80),
      Offset(0, 80),
    ]) {
      await show(tester);
      await tester.drag(find.text('Swipe me'), delta);
      await tester.pumpAndSettle();
      expect(find.text('Swipe me', skipOffstage: false), findsNothing);
    }

    await show(tester);
    await tester.timedDrag(
      find.text('Swipe me'),
      const Offset(20, 0),
      const Duration(milliseconds: 400),
    );
    await tester.pumpAndSettle();
    expect(find.text('Swipe me', skipOffstage: false), findsOneWidget);
  });

  testWidgets('removing the host cancels feedback timers', (tester) async {
    await tester.pumpWidget(
      SafaehFeedbackHost(
        child: MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => context.showSafaehFeedback('Stay'),
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    expect(find.text('Stay'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    expect(find.text('Stay'), findsNothing);
  });

  testWidgets('removing one host leaves the other host feedback intact', (
    tester,
  ) async {
    var firstVisible = true;
    late StateSetter update;
    Widget host(String name) => Expanded(
      key: ValueKey(name),
      child: SafaehFeedbackHost(
        itemWidth: 240,
        child: SafaehNavigatorScope(
          useRootNavigator: false,
          child: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => context.showSafaehFeedback('$name message'),
                  child: Text('Show $name'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return Row(
              children: [if (firstVisible) host('First'), host('Second')],
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Show First'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show Second'));
    await tester.pumpAndSettle();
    expect(find.text('First message'), findsOneWidget);
    expect(find.text('Second message'), findsOneWidget);

    update(() => firstVisible = false);
    await tester.pumpAndSettle();
    expect(find.text('First message'), findsNothing);
    expect(find.text('Second message'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a toast shown above the navigator still closes', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    late BuildContext hostContext;
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        builder: (context, child) => SafaehFeedbackHost(
          itemWidthBuilder: (context) => MediaQuery.sizeOf(context).width,
          child: Builder(
            builder: (context) {
              hostContext = context;
              return child ?? const SizedBox.shrink();
            },
          ),
        ),
        home: const Text('Home'),
      ),
    );

    hostContext.showSafaehFeedback(
      'Meter not found',
      type: SafaehFeedbackType.error,
      duration: const Duration(seconds: 4),
    );
    // The close timer used to start before the toast was inserted. Elapsing
    // that whole duration on the first frame (no draw while a scan finishes
    // in the background) left the toast on screen forever.
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Meter not found', skipOffstage: false), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Meter not found', skipOffstage: false), findsNothing);
  });

  testWidgets('feedback closes itself after its duration', (tester) async {
    await tester.pumpWidget(
      SafaehFeedbackHost(
        child: MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => context.showSafaehFeedback(
                'Meter not found',
                type: SafaehFeedbackType.error,
                duration: const Duration(seconds: 4),
              ),
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Meter not found', skipOffstage: false), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Meter not found', skipOffstage: false), findsNothing);
  });

  testWidgets('relayout while a toast is open still lets it close', (
    tester,
  ) async {
    final relayout = ValueNotifier<int>(0);
    addTearDown(relayout.dispose);
    await tester.pumpWidget(
      SafaehFeedbackHost(
        relayout: relayout,
        itemWidthBuilder: (context) =>
            MediaQuery.sizeOf(context).width - relayout.value,
        child: MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => context.showSafaehFeedback(
                'Meter not found',
                type: SafaehFeedbackType.error,
                duration: const Duration(seconds: 4),
              ),
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show'));
    await tester.pump();
    relayout.value = 96;
    await tester.pump();
    expect(find.text('Meter not found', skipOffstage: false), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Meter not found', skipOffstage: false), findsNothing);
  });

  testWidgets('relayout drops an idle manager', (tester) async {
    final relayout = ValueNotifier<int>(0);
    addTearDown(relayout.dispose);
    await tester.pumpWidget(
      SafaehFeedbackHost(
        relayout: relayout,
        bottomInsetBuilder: (_) => relayout.value * 40,
        child: MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => context.showSafaehFeedback('Moved'),
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pump();
    relayout.value = 1;
    await tester.pump();
    expect(find.text('Moved', skipOffstage: false), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
