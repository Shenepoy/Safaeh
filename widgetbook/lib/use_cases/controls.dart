import 'package:material_ui/material_ui.dart';
import 'package:safaeh/safaeh.dart';
import 'package:safaeh_example/dropdown_demo.dart';
import 'package:widgetbook/widgetbook.dart';

import '../text_knob.dart';
import 'common.dart';

Widget dropdownStory(BuildContext context) {
  final colors = Theme.of(context).colorScheme;
  final custom = context.knobs.boolean(label: 'Custom styling');
  return StoryPage(
    child: DropdownChoiceDemo(
      t: (key) => storyText(context, key),
      expanded: context.knobs.boolean(label: 'Expand'),
      iconOnly: context.knobs.boolean(label: 'Icon only'),
      style: custom
          ? SafaehDropdownStyle(
              closedTrigger: SafaehDropdownTriggerStyle(
                backgroundColor: colors.primaryContainer,
                iconColor: colors.onPrimaryContainer,
                labelStyle: TextStyle(color: colors.onPrimaryContainer),
                shape: const StadiumBorder(),
              ),
              openTrigger: SafaehDropdownTriggerStyle(
                backgroundColor: colors.primary,
                iconColor: colors.onPrimary,
                labelStyle: TextStyle(color: colors.onPrimary),
                icon: Icons.filter_list_off,
                indicatorIcon: Icons.close_rounded,
              ),
              panel: SafaehDropdownPanelStyle(
                backgroundColor: colors.surfaceContainerLowest,
                shape: RoundedRectangleBorder(
                  borderRadius: const BorderRadius.all(Radius.circular(24)),
                  side: BorderSide(color: colors.outlineVariant),
                ),
                elevation: 4,
                optionSpacing: 8,
              ),
              selectedOptionStyle: ButtonStyle(
                backgroundColor: WidgetStatePropertyAll(
                  colors.secondaryContainer,
                ),
                foregroundColor: WidgetStatePropertyAll(
                  colors.onSecondaryContainer,
                ),
                side: const WidgetStatePropertyAll(BorderSide.none),
              ),
            )
          : const SafaehDropdownStyle(),
    ),
  );
}

Widget scrollableDropdownStory(BuildContext context) =>
    const StoryPage(child: ScrollableDropdownDemo());

Widget toggleDropdownStory(BuildContext context) =>
    StoryPage(child: ToggleDropdownDemo(t: (key) => storyText(context, key)));

Widget anchoredStory(BuildContext context) => _AnchoredStory(
  motion: context.knobs.object.dropdown(
    label: 'Motion',
    options: SafaehAnchoredMotion.values,
    initialOption: SafaehAnchoredMotion.fadeScale,
    labelBuilder: (value) => value.name,
  ),
);

class _AnchoredStory extends StatefulWidget {
  const _AnchoredStory({required this.motion});
  final SafaehAnchoredMotion motion;
  @override
  State<_AnchoredStory> createState() => _AnchoredStoryState();
}

class _AnchoredStoryState extends State<_AnchoredStory> {
  final _anchor = GlobalKey();
  final _link = LayerLink();

  Rect _source() {
    final box = _anchor.currentContext!.findRenderObject()! as RenderBox;
    final overlay =
        Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    return box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
  }

  @override
  Widget build(BuildContext context) => StoryPage(
    child: Center(
      child: CompositedTransformTarget(
        link: _link,
        child: FilledButton(
          key: _anchor,
          onPressed: () => showSafaehAnchored<void>(
            context: context,
            motion: widget.motion,
            link: _link,
            sourceRect: _source(),
            sourceRectBuilder: _source,
            child: Builder(
              builder: (context) => SafaehContentPanel(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(storyText(context, 'popout_card')),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(storyText(context, 'close')),
                    ),
                  ],
                ),
              ),
            ),
          ),
          child: Text(storyText(context, 'anchored_popout')),
        ),
      ),
    ),
  );
}

class CalendarStory extends StatefulWidget {
  const CalendarStory({super.key});
  @override
  State<CalendarStory> createState() => _CalendarStoryState();
}

class _CalendarStoryState extends State<CalendarStory> {
  DateTime _month = DateTime(2026, 11);
  DateTime _selected = DateTime(2026, 11, 12);

  @override
  Widget build(BuildContext context) {
    final labels = MaterialLocalizations.of(context);
    return StoryPage(
      child: SafaehMonthCalendar(
        month: _month,
        firstDate: DateTime(2026),
        lastDate: DateTime(2027, 12, 31),
        start: _selected,
        monthLabel: labels.formatMonthYear(_month),
        weekdayLabels: labels.narrowWeekdays,
        previousTooltip: labels.previousMonthTooltip,
        nextTooltip: labels.nextMonthTooltip,
        onDayTap: (value) => setState(() => _selected = value),
        onPreviousMonth: () =>
            setState(() => _month = DateTime(_month.year, _month.month - 1)),
        onNextMonth: () =>
            setState(() => _month = DateTime(_month.year, _month.month + 1)),
      ),
    );
  }
}

class CycleStory extends StatefulWidget {
  const CycleStory({super.key, required this.enabled});
  final bool enabled;
  @override
  State<CycleStory> createState() => _CycleStoryState();
}

class _CycleStoryState extends State<CycleStory> {
  int _value = 0;
  @override
  Widget build(BuildContext context) => StoryPage(
    child: Column(
      children: [
        Text('$_value'),
        SafaehCycleButton(
          tooltip: storyText(context, 'theme'),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 420),
          onPressed: widget.enabled
              ? () => setState(() => _value = (_value + 1) % 3)
              : null,
        ),
      ],
    ),
  );
}

Widget feedbackStory(BuildContext context) {
  final message = context.catalogString(
    label: 'Message',
    initialValue: storyText(context, 'feedback_info_message'),
  );
  final type = context.knobs.object.dropdown(
    label: 'Type',
    options: SafaehFeedbackType.values,
    initialOption: SafaehFeedbackType.info,
    labelBuilder: (value) => value.name,
  );
  final keepOpen = context.knobs.boolean(label: 'Keep open');
  final custom = context.knobs.boolean(label: 'Custom styling');
  final motion = context.knobs.boolean(label: 'Custom motion')
      ? SafaehFeedbackMotion(
          enter: _feedbackTransition(context, entering: true),
          exit: _feedbackTransition(context, entering: false),
        )
      : null;
  final colors = Theme.of(context).colorScheme;
  final style = custom
      ? SafaehFeedbackStyle(
          backgroundColor: colors.surfaceContainerLowest,
          shape: StadiumBorder(side: BorderSide(color: colors.outlineVariant)),
          statusIcon: SafaehFeedbackIconStyle(
            icon: Icons.notifications_none_rounded,
            backgroundColor: colors.tertiaryContainer,
            foregroundColor: colors.onTertiaryContainer,
            shape: const CircleBorder(),
          ),
          actionStyle: TextButton.styleFrom(
            backgroundColor: colors.primary,
            foregroundColor: colors.onPrimary,
          ),
          closeButtonStyle: IconButton.styleFrom(
            foregroundColor: colors.primary,
          ),
          closeIcon: Icons.cancel_outlined,
        )
      : null;
  return StoryPage(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed: () => context.showSafaehFeedback(
            message,
            type: type,
            style: style,
            motion: motion,
            duration: keepOpen ? Duration.zero : const Duration(seconds: 4),
          ),
          child: Text(storyText(context, 'feedback')),
        ),
        TextButton(
          onPressed: () => context.showSafaehFeedbackWithAction(
            message,
            type: type,
            style: style,
            motion: motion,
            duration: keepOpen ? Duration.zero : const Duration(seconds: 8),
            actionLabel: storyText(context, 'feedback_undo'),
            onAction: () {},
          ),
          child: Text(storyText(context, 'feedback_action')),
        ),
        TextButton(
          onPressed: () => context.dismissSafaehFeedbacks(),
          child: Text(storyText(context, 'feedback_dismiss_all')),
        ),
      ],
    ),
  );
}

const _feedbackCurves = <String, Curve?>{
  'Preset curve': null,
  'Linear': Curves.linear,
  'Ease in': Curves.easeIn,
  'Ease out': Curves.easeOut,
  'Ease in-out': Curves.easeInOut,
  'Cubic in': Curves.easeInCubic,
  'Cubic out': Curves.easeOutCubic,
  'Emphasized': Curves.easeInOutCubicEmphasized,
  'Sine': Curves.easeInOutSine,
  'Back in': Curves.easeInBack,
  'Back out': Curves.easeOutBack,
  'Bounce in': Curves.bounceIn,
  'Bounce out': Curves.bounceOut,
  'Elastic in': Curves.elasticIn,
  'Elastic out': Curves.elasticOut,
};

SafaehFeedbackTransition _feedbackTransition(
  BuildContext context, {
  required bool entering,
}) {
  final label = entering ? 'Enter' : 'Exit';
  final effect = context.knobs.object.dropdown(
    label: '$label effect',
    options: SafaehFeedbackEffect.values,
    initialOption: entering
        ? SafaehFeedbackEffect.slideBottom
        : SafaehFeedbackEffect.fade,
    labelBuilder: (effect) => effect.label,
  );
  final duration = Duration(
    milliseconds: context.knobs.int.slider(
      label: '$label duration (ms)',
      initialValue: entering
          ? effect.enterMilliseconds
          : effect.exitMilliseconds,
      max: 1200,
    ),
  );
  final curveName = context.knobs.object.dropdown(
    label: '$label curve',
    options: _feedbackCurves.keys.toList(growable: false),
    initialOption: 'Preset curve',
    labelBuilder: (name) => name,
  );
  final curve = _feedbackCurves[curveName];
  return entering
      ? effect.enter(duration: duration, curve: curve)
      : effect.exit(duration: duration, curve: curve);
}
