import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
// Toastification's public factory returns a singleton with one queue per
// alignment. Use its manager to keep separate queues for separate hosts.
// ignore: implementation_imports
import 'package:toastification/src/core/toastification_manager.dart';
import 'package:toastification/toastification.dart';

import 'feedback_motion.dart';
import 'status_colors.dart';
import 'theme.dart';

export 'feedback_motion.dart';

/// Appearance of a Safaeh feedback surface and its controls.
class SafaehFeedbackStyle {
  const SafaehFeedbackStyle({
    this.backgroundColor,
    this.shadowColor,
    this.shape,
    this.padding,
    this.elevation,
    this.textStyle,
    this.statusIcon = const SafaehFeedbackIconStyle(),
    this.actionStyle,
    this.closeButtonStyle,
    this.closeIcon,
  });

  final Color? backgroundColor;
  final Color? shadowColor;
  final ShapeBorder? shape;
  final EdgeInsetsGeometry? padding;
  final double? elevation;
  final TextStyle? textStyle;
  final SafaehFeedbackIconStyle statusIcon;
  final ButtonStyle? actionStyle;
  final ButtonStyle? closeButtonStyle;
  final IconData? closeIcon;
}

/// Appearance of the leading status badge.
class SafaehFeedbackIconStyle {
  const SafaehFeedbackIconStyle({
    this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.shape,
    this.size = 32,
    this.iconSize = 18,
    this.visible = true,
  }) : assert(size >= 0 && size < double.infinity),
       assert(iconSize >= 0 && iconSize < double.infinity);

  final IconData? icon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final ShapeBorder? shape;
  final double size;
  final double iconSize;
  final bool visible;
}

typedef _DismissFeedback = void Function({bool animate, bool remove});

class _FeedbackQueue {
  final pending = <_DismissFeedback>{};
  final active =
      <
        ToastificationItem,
        ({ToastificationManager? manager, _DismissFeedback dismiss})
      >{};

  void dismissAll({bool remove = true}) {
    for (final dismiss in [
      ...pending,
      for (final entry in active.values) entry.dismiss,
    ]) {
      dismiss(remove: remove);
    }
  }

  void prune(ToastificationManager? manager) {
    final findItem = manager == null
        ? toastification.findToastificationItem
        : manager.findToastificationItem;
    for (final entry in active.entries.toList()) {
      if (identical(manager, entry.value.manager) &&
          findItem(entry.key.id) == null) {
        entry.value.dismiss(remove: false);
      }
    }
  }
}

final _unhostedFeedback = _FeedbackQueue();

/// The visual meaning of a Safaeh feedback message.
enum SafaehFeedbackType { info, success, error }

/// Resolves extra bottom clearance for feedback overlays.
///
/// The returned value is added above the system safe-area inset. Hosts can
/// use it to keep feedback above a floating bottom navigation bar without
/// coupling Safaeh to an application's shell state.
typedef SafaehFeedbackInsetBuilder = double Function(BuildContext context);

/// Builds custom feedback content and receives a dismissal callback owned by
/// Safaeh. Apps can use this for richer messages while keeping placement and
/// animation consistent with ordinary feedback.
typedef SafaehFeedbackBuilder = Widget Function(
  BuildContext context,
  VoidCallback dismiss,
);

/// Mounts the shared feedback overlay and its placement policy.
///
/// Put this around the app's navigator (normally in `MaterialApp.builder`) so
/// feedback survives route changes. [bottomInsetBuilder] is intentionally a
/// callback rather than a dependency on a shell implementation: each app can
/// connect its own bottom-navigation visibility state at this seam.
class SafaehFeedbackHost extends StatefulWidget {
  const SafaehFeedbackHost({
    super.key,
    required this.child,
    this.alignment = Alignment.bottomCenter,
    this.itemWidth = 400,
    this.itemWidthBuilder,
    this.bottomInsetBuilder,
    this.startInsetBuilder,
    this.endInsetBuilder,
    this.maxToastLimit = 10,
    this.relayout,
    this.style = const SafaehFeedbackStyle(),
    this.motion,
  });

  final Widget child;
  final AlignmentGeometry alignment;
  final double itemWidth;
  final double Function(BuildContext context)? itemWidthBuilder;
  final SafaehFeedbackInsetBuilder? bottomInsetBuilder;

  /// Leading inset outside the toast width. Zero keeps the centered width.
  final SafaehFeedbackInsetBuilder? startInsetBuilder;

  /// Trailing inset outside the toast width. Zero keeps the centered width.
  final SafaehFeedbackInsetBuilder? endInsetBuilder;
  final int maxToastLimit;

  /// Default appearance for feedback surfaces inside this host.
  final SafaehFeedbackStyle style;

  /// Default motion for messages shown by this host.
  final SafaehFeedbackMotion? motion;

  /// Rebuilds placement when shell chrome changes. Toastification keeps the
  /// first config for an alignment, so an idle manager is dropped too.
  final Listenable? relayout;

  @override
  State<SafaehFeedbackHost> createState() => _SafaehFeedbackHostState();
}

class _SafaehFeedbackHostState extends State<SafaehFeedbackHost> {
  final _feedback = _FeedbackQueue();
  final _managers = <(OverlayState, Alignment), ToastificationManager>{};

  OverlayState? get _descendantOverlay {
    NavigatorState? navigator;
    void visit(Element element) {
      if (navigator != null) return;
      if (element is StatefulElement && element.state is NavigatorState) {
        navigator = element.state as NavigatorState;
      } else {
        element.visitChildElements(visit);
      }
    }

    context.visitChildElements(visit);
    return navigator?.overlay;
  }

  ToastificationManager _managerFor(
    OverlayState overlay,
    BuildContext context,
  ) {
    final config =
        ToastificationConfigProvider.maybeOf(context)?.config ??
        const ToastificationConfig();
    final alignment = config.alignment.resolve(Directionality.of(context));
    final key = (overlay, alignment);
    final previous = _managers[key];
    if (previous != null &&
        (!_isIdle(previous) ||
            (previous.config.itemWidth == config.itemWidth &&
                previous.config.maxToastLimit == config.maxToastLimit))) {
      return previous;
    }
    return _managers[key] = ToastificationManager(
      alignment: alignment,
      config: config,
    );
  }

  @override
  void initState() {
    super.initState();
    widget.relayout?.addListener(_onRelayout);
  }

  @override
  void didUpdateWidget(covariant SafaehFeedbackHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.relayout == widget.relayout) return;
    oldWidget.relayout?.removeListener(_onRelayout);
    widget.relayout?.addListener(_onRelayout);
  }

  bool _isIdle(ToastificationManager manager) =>
      // ignore: invalid_use_of_visible_for_testing_member
      manager.notifications.isEmpty &&
      // ignore: invalid_use_of_visible_for_testing_member
      manager.overlayEntry == null;

  void _onRelayout() {
    _managers.removeWhere((_, manager) => _isIdle(manager));
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.relayout?.removeListener(_onRelayout);
    _feedback.dismissAll(remove: false);
    // dismissAll() schedules another timer. These testing-visible members are
    // the only way to cancel auto-close timers in the same turn.
    for (final manager in _managers.values) {
      // ignore: invalid_use_of_visible_for_testing_member
      for (final item in manager.notifications.toList()) {
        item.dispose();
      }
      // ignore: invalid_use_of_visible_for_testing_member
      manager.notifications.clear();
      // ignore: invalid_use_of_visible_for_testing_member
      final entry = manager.overlayEntry;
      if (entry != null) {
        entry.remove();
        entry.dispose();
      }
      // ignore: invalid_use_of_visible_for_testing_member
      manager.overlayEntry = null;
    }
    _managers.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ToastificationConfigProvider(
      config: ToastificationConfig(
        alignment: widget.alignment,
        itemWidth: widget.itemWidthBuilder?.call(context) ?? widget.itemWidth,
        maxToastLimit: widget.maxToastLimit,
        marginBuilder: (context, alignment) {
          final y = alignment.resolve(Directionality.of(context)).y;
          if (y >= 0.5) {
            final extraBottom = (widget.bottomInsetBuilder?.call(context) ?? 0)
                .clamp(0.0, double.infinity);
            final start = (widget.startInsetBuilder?.call(context) ?? 0).clamp(
              0.0,
              double.infinity,
            );
            final end = (widget.endInsetBuilder?.call(context) ?? 0).clamp(
              0.0,
              double.infinity,
            );
            if (start == 0 && end == 0) {
              return EdgeInsets.only(bottom: 12 + extraBottom);
            }
            return EdgeInsetsDirectional.only(
              bottom: 12 + extraBottom,
              start: start,
              end: end,
            );
          }
          if (y <= -0.5) return const EdgeInsets.only(top: 12);
          return EdgeInsets.zero;
        },
      ),
      child: widget.child,
    );
  }
}

/// Shared feedback surface used by the built-in and custom message APIs.
///
/// Places the status badge, message, and actions in one row.
class SafaehFeedbackSurface extends StatelessWidget {
  const SafaehFeedbackSurface({
    super.key,
    required this.type,
    required this.child,
    this.icon,
    this.trailing,
    this.onDismiss,
    this.style,
    this.padding = const EdgeInsetsDirectional.fromSTEB(12, 6, 6, 6),
    this.borderRadius = const BorderRadius.all(Radius.circular(18)),
    this.elevation = 4,
  });

  final SafaehFeedbackType type;
  final Widget child;
  final IconData? icon;
  final Widget? trailing;

  /// Adds a localized close button on tablet and desktop layouts.
  final VoidCallback? onDismiss;

  /// Overrides the host's default appearance for this message.
  final SafaehFeedbackStyle? style;

  final EdgeInsetsGeometry padding;
  final BorderRadiusGeometry borderRadius;
  final double elevation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final appearance = style ?? context._feedbackStyle;
    final statusIcon = appearance.statusIcon;
    final phone = !SafaehTheme.of(context).isWide(context);
    final status = theme.extension<SafaehStatusColors>();
    final (accent, onAccent, defaultIcon) = switch (type) {
      SafaehFeedbackType.info => (
        colors.primary,
        colors.onPrimary,
        Icons.info_outline,
      ),
      SafaehFeedbackType.success => (
        status?.success ?? colors.primary,
        status?.onSuccess ?? colors.onPrimary,
        Icons.check_circle_outline,
      ),
      SafaehFeedbackType.error => (
        status?.danger ?? colors.error,
        status?.onDanger ?? colors.onError,
        Icons.error_outline,
      ),
    };
    final surfaceColor =
        appearance.backgroundColor ?? colors.surfaceContainerHigh;
    final badge = DecoratedBox(
      decoration: ShapeDecoration(
        color: statusIcon.backgroundColor ?? accent,
        shape:
            statusIcon.shape ??
            const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(10)),
            ),
      ),
      child: SizedBox.square(
        dimension: statusIcon.size,
        child: Icon(
          icon ?? statusIcon.icon ?? defaultIcon,
          size: statusIcon.iconSize,
          color: statusIcon.foregroundColor ?? onAccent,
        ),
      ),
    );
    final message = Semantics(
      container: true,
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: DefaultTextStyle(
          style: (theme.textTheme.bodyMedium ?? const TextStyle())
              .copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w500,
                height: 1.35,
              )
              .merge(appearance.textStyle),
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          child: child,
        ),
      ),
    );
    final action = trailing == null
        ? null
        : TextButtonTheme(
            data: TextButtonThemeData(
              style: (appearance.actionStyle ?? const ButtonStyle()).merge(
                TextButton.styleFrom(
                  foregroundColor: colors.onSurface,
                  backgroundColor: Color.alphaBlend(
                    accent.withValues(alpha: 0.14),
                    surfaceColor,
                  ),
                  minimumSize: const Size(48, 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  tapTargetSize: MaterialTapTargetSize.padded,
                  visualDensity: VisualDensity.standard,
                  shape: const StadiumBorder(),
                  textStyle: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            child: trailing!,
          );
    final close = onDismiss == null || phone
        ? null
        : IconButton(
            tooltip:
                Localizations.of<MaterialLocalizations>(
                  context,
                  MaterialLocalizations,
                )?.closeButtonTooltip ??
                const DefaultMaterialLocalizations().closeButtonTooltip,
            onPressed: onDismiss,
            icon: Icon(appearance.closeIcon ?? Icons.close_rounded),
            style: (appearance.closeButtonStyle ?? const ButtonStyle()).merge(
              IconButton.styleFrom(
                foregroundColor: colors.onSurfaceVariant,
                iconSize: 18,
                minimumSize: const Size.square(48),
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.standard,
              ),
            ),
          );

    return Material(
      color: surfaceColor,
      surfaceTintColor: Colors.transparent,
      elevation: appearance.elevation ?? elevation,
      shadowColor:
          appearance.shadowColor ?? colors.shadow.withValues(alpha: 0.25),
      clipBehavior: Clip.antiAlias,
      shape:
          appearance.shape ??
          RoundedRectangleBorder(
            borderRadius: borderRadius,
            side: BorderSide(
              color: MediaQuery.highContrastOf(context)
                  ? colors.outline
                  : colors.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
      child: Padding(
        padding: appearance.padding ?? padding,
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              if (statusIcon.visible) ...[badge, const SizedBox(width: 10)],
              Expanded(child: message),
              if (action != null) ...[
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth * 0.4,
                  ),
                  child: action,
                ),
              ],
              ?close,
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared toast operations exposed through a small, app-agnostic interface.
extension SafaehFeedbackContext on BuildContext {
  SafaehFeedbackStyle get _feedbackStyle =>
      findAncestorStateOfType<_SafaehFeedbackHostState>()?.widget.style ??
      const SafaehFeedbackStyle();

  /// Shows an informational, success, or error message.
  void showSafaehFeedback(
    String message, {
    SafaehFeedbackType type = SafaehFeedbackType.info,
    Duration duration = const Duration(seconds: 4),
    IconData? icon,
    SafaehFeedbackStyle? style,
    SafaehFeedbackMotion? motion,
  }) {
    if (!mounted) return;
    final appearance = style ?? _feedbackStyle;
    showSafaehCustomFeedback(
      duration: duration,
      motion: motion,
      builder: (context, dismiss) => SafaehFeedbackSurface(
        type: type,
        icon: icon,
        style: appearance,
        onDismiss: dismiss,
        child: _FeedbackMessage(message),
      ),
    );
  }

  /// Shows a message with one action. Auto-dismiss never invokes the action.
  void showSafaehFeedbackWithAction(
    String message, {
    required String actionLabel,
    required VoidCallback onAction,
    SafaehFeedbackType type = SafaehFeedbackType.info,
    Duration duration = const Duration(seconds: 8),
    IconData? icon,
    SafaehFeedbackStyle? style,
    SafaehFeedbackMotion? motion,
  }) {
    if (!mounted) return;
    final appearance = style ?? _feedbackStyle;
    var actionInvoked = false;
    showSafaehCustomFeedback(
      duration: duration,
      motion: motion,
      builder: (context, dismiss) => SafaehFeedbackSurface(
        type: type,
        icon: icon,
        style: appearance,
        onDismiss: dismiss,
        trailing: TextButton(
          onPressed: () {
            if (actionInvoked) return;
            actionInvoked = true;
            dismiss();
            onAction();
          },
          child: Text(
            actionLabel,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        child: _FeedbackMessage(message),
      ),
    );
  }

  /// Shows app-specific content using the shared host and animation policy.
  void showSafaehCustomFeedback({
    required SafaehFeedbackBuilder builder,
    Duration duration = const Duration(seconds: 8),
    SafaehFeedbackMotion? motion,
  }) {
    if (!mounted) return;
    final host = findAncestorStateOfType<_SafaehFeedbackHostState>();
    final feedback = host?._feedback ?? _unhostedFeedback;
    final transitions = motion ?? host?.widget.motion;
    final transitionKey = transitions == null
        ? null
        : GlobalKey<_FeedbackMotionViewState>();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(this) ?? false;
    final useDefaultMotion = transitions == null && !reduceMotion;
    final listDuration = useDefaultMotion ? null : Duration.zero;
    final root = SafaehNavigatorScope.of(this);
    final overlay =
        Navigator.maybeOf(this, rootNavigator: root)?.overlay ??
        host?._descendantOverlay ??
        Overlay.maybeOf(this, rootOverlay: root);
    final manager = overlay == null ? null : host?._managerFor(overlay, this);
    var closed = false;
    var inserted = false;
    var removeOnInsert = false;
    Timer? closeTimer;
    late final ToastificationItem item;

    void removeItem(bool animate) {
      if (manager == null) {
        toastification.dismiss(item, showRemoveAnimation: animate);
      } else {
        manager.dismiss(item, showRemoveAnimation: animate);
      }
    }

    void dismiss({bool animate = true, bool remove = true}) {
      if (closed) return;
      closed = true;
      closeTimer?.cancel();
      closeTimer = null;
      feedback.pending.remove(dismiss);
      feedback.active.remove(item);
      if (remove && inserted) {
        final view = animate ? transitionKey?.currentState : null;
        if (view != null) {
          view.exit(() => removeItem(false));
        } else {
          removeItem(animate && useDefaultMotion);
        }
      } else {
        removeOnInsert = remove;
      }
    }

    Widget buildFeedback(BuildContext context, ToastificationItem _) {
      final content = DefaultTextStyle(
        style: Theme.of(context).textTheme.bodyLarge ?? const TextStyle(),
        child: Builder(
          builder: (context) => _FeedbackSwipe(
            onTap: () => dismiss(),
            onSwipe: () => dismiss(animate: transitions != null),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: builder(context, () => dismiss()),
            ),
          ),
        ),
      );
      if (transitions == null) return content;
      return _FeedbackMotionView(
        key: transitionKey,
        motion: transitions,
        child: content,
      );
    }

    item = manager == null
        ? toastification.showCustom(
            context: this,
            overlayState: overlay,
            builder: buildFeedback,
            animationDuration: listDuration,
          )
        : manager.showCustom(
            overlayState: overlay!,
            scheduler: SchedulerBinding.instance,
            builder: buildFeedback,
            animationBuilder: null,
            animationDuration: listDuration,
            callbacks: const ToastificationCallbacks(),
          );
    feedback.pending.add(dismiss);
    // Start the timer after insertion so background results can't expire
    // before the app renders the toast's first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (host != null && !host.mounted) return;
      inserted = true;
      feedback.pending.remove(dismiss);
      if (closed) {
        if (removeOnInsert) removeItem(false);
        return;
      }
      feedback.active[item] = (manager: manager, dismiss: dismiss);
      if (duration > Duration.zero) closeTimer = Timer(duration, dismiss);
      // The manager can evict old items to enforce its capacity.
      feedback.prune(manager);
    });
  }

  /// Dismisses all feedback messages currently shown by the host.
  void dismissSafaehFeedbacks() {
    if (!mounted) return;
    final host = findAncestorStateOfType<_SafaehFeedbackHostState>();
    (host?._feedback ?? _unhostedFeedback).dismissAll();
  }
}

typedef _FeedbackPose = ({
  Offset offset,
  Offset scale,
  double opacity,
  double rotation,
  double reveal,
});

class _FeedbackMotionView extends StatefulWidget {
  const _FeedbackMotionView({
    super.key,
    required this.motion,
    required this.child,
  });

  final SafaehFeedbackMotion motion;
  final Widget child;

  @override
  State<_FeedbackMotionView> createState() => _FeedbackMotionViewState();
}

class _FeedbackMotionViewState extends State<_FeedbackMotionView>
    with SingleTickerProviderStateMixin {
  static const _visible = (
    offset: Offset.zero,
    scale: Offset(1, 1),
    opacity: 1.0,
    rotation: 0.0,
    reveal: 1.0,
  );

  late final AnimationController _controller;
  late _FeedbackPose _from;
  _FeedbackPose _to = _visible;
  late Curve _curve;
  bool _started = false;
  bool _exiting = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _from = _target(widget.motion.enter);
    _curve = widget.motion.enter.curve;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final duration = safaehResolvedMotion(
      context,
      widget.motion.enter.duration,
    );
    if (duration <= Duration.zero) {
      _controller.value = 1;
    } else {
      _controller
        ..duration = duration
        ..forward();
    }
  }

  _FeedbackPose _target(SafaehFeedbackTransition transition) => (
    offset: transition.offset,
    scale: transition.axisScale * transition.scale,
    opacity: transition.opacity,
    rotation: transition.rotation,
    reveal: transition.reveal,
  );

  _FeedbackPose get _pose {
    final progress = _curve.transform(_controller.value);
    final scale = Offset.lerp(_from.scale, _to.scale, progress)!;
    return (
      offset: Offset.lerp(_from.offset, _to.offset, progress)!,
      scale: Offset(
        scale.dx.clamp(0.0, double.infinity),
        scale.dy.clamp(0.0, double.infinity),
      ),
      opacity: (_from.opacity + (_to.opacity - _from.opacity) * progress).clamp(
        0.0,
        1.0,
      ),
      rotation: _from.rotation + (_to.rotation - _from.rotation) * progress,
      reveal: (_from.reveal + (_to.reveal - _from.reveal) * progress).clamp(
        0.0,
        1.0,
      ),
    );
  }

  void exit(VoidCallback onExited) {
    final transition = widget.motion.exit;
    final duration = safaehResolvedMotion(context, transition.duration);
    if (duration <= Duration.zero) {
      onExited();
      return;
    }

    final from = _pose;
    setState(() {
      _exiting = true;
      _from = from;
      _to = _target(transition);
      _curve = transition.curve;
      _controller.duration = duration;
    });
    _controller.forward(from: 0).whenComplete(() {
      if (mounted) onExited();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: _exiting,
    child: ExcludeSemantics(
      excluding: _exiting,
      child: AnimatedBuilder(
        animation: _controller,
        child: RepaintBoundary(child: widget.child),
        builder: (context, child) {
          final pose = _pose;
          return FadeTransition(
            opacity: AlwaysStoppedAnimation(pose.opacity),
            child: FractionalTranslation(
              translation: pose.offset,
              child: ClipRect(
                clipBehavior: pose.reveal < 1 ? Clip.hardEdge : Clip.none,
                clipper: pose.reveal < 1
                    ? _FeedbackRevealClipper(
                        pose.reveal,
                        Directionality.of(context),
                      )
                    : null,
                child: Transform.rotate(
                  angle: pose.rotation,
                  child: Transform.scale(
                    scaleX: pose.scale.dx,
                    scaleY: pose.scale.dy,
                    child: child,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _FeedbackRevealClipper extends CustomClipper<Rect> {
  const _FeedbackRevealClipper(this.fraction, this.direction);

  final double fraction;
  final TextDirection direction;

  @override
  Rect getClip(Size size) {
    final width = size.width * fraction;
    final left = direction == TextDirection.rtl ? size.width - width : 0.0;
    return Rect.fromLTWH(left, 0, width, size.height);
  }

  @override
  bool shouldReclip(_FeedbackRevealClipper oldClipper) =>
      fraction != oldClipper.fraction || direction != oldClipper.direction;
}

class _FeedbackMessage extends StatelessWidget {
  const _FeedbackMessage(this.message);

  final String message;
  static final _lineBreaks = RegExp(r'[\r\n]+');

  @override
  Widget build(BuildContext context) {
    final text = message.replaceAll(_lineBreaks, ' ');
    final resting = Text(
      text,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
    );
    if (SafaehTheme.of(context).isWide(context) ||
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context)) {
      return resting;
    }

    final direction = Directionality.of(context);
    final style = DefaultTextStyle.of(context).style;
    final scaler = MediaQuery.textScalerOf(context);
    final locale = Localizations.maybeLocaleOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          maxLines: 1,
          textDirection: direction,
          textScaler: scaler,
          locale: locale,
        )..layout();
        final naturalWidth = painter.width;
        final height = painter.height;
        painter.dispose();
        if (naturalWidth <= constraints.maxWidth || constraints.maxWidth <= 0) {
          return resting;
        }
        final width = naturalWidth.ceilToDouble();

        return Semantics(
          label: message,
          excludeSemantics: true,
          child: RepaintBoundary(
            child: _ScrollingFeedbackMessage(
              text: text,
              resting: resting,
              width: width,
              height: height,
              distance: width - constraints.maxWidth,
              direction: direction,
            ),
          ),
        );
      },
    );
  }
}

// A phone toast only ticks while there is an overflowing message on screen.
// The stationary label uses an ellipsis. One clipped label glides between its
// start and end so its semantics and reading order do not change.
class _ScrollingFeedbackMessage extends StatefulWidget {
  const _ScrollingFeedbackMessage({
    required this.text,
    required this.resting,
    required this.width,
    required this.height,
    required this.distance,
    required this.direction,
  });

  final String text;
  final Text resting;
  final double width;
  final double height;
  final double distance;
  final TextDirection direction;

  @override
  State<_ScrollingFeedbackMessage> createState() =>
      _ScrollingFeedbackMessageState();
}

class _ScrollingFeedbackMessageState extends State<_ScrollingFeedbackMessage>
    with SingleTickerProviderStateMixin {
  static const _pause = Duration(milliseconds: 750);
  static const _pixelsPerSecond = 28.0;
  late final AnimationController _controller;
  late int _travelMicros;
  late Duration _period;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _startScrolling();
  }

  @override
  void didUpdateWidget(covariant _ScrollingFeedbackMessage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.distance != widget.distance ||
        oldWidget.text != widget.text ||
        oldWidget.direction != widget.direction) {
      _startScrolling();
    }
  }

  void _startScrolling() {
    _travelMicros =
        (widget.distance * Duration.microsecondsPerSecond / _pixelsPerSecond)
            .ceil();
    _period = Duration(microseconds: _travelMicros + 2 * _pause.inMicroseconds);
    _controller
      ..value = 0
      ..repeat(period: _period, reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: OverflowBox(
      alignment: AlignmentDirectional.centerStart,
      minWidth: widget.width,
      maxWidth: widget.width,
      child: Text(
        widget.text,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.clip,
      ),
    ),
    builder: (context, child) {
      final elapsed = _controller.value * _period.inMicroseconds;
      final progress = ((elapsed - _pause.inMicroseconds) / _travelMicros)
          .clamp(0.0, 1.0);
      if (progress == 0) return widget.resting;
      final sign = widget.direction == TextDirection.rtl ? 1 : -1;
      return ClipRect(
        child: SizedBox(
          height: widget.height,
          child: Transform.translate(
            offset: Offset(sign * widget.distance * progress, 0),
            child: child,
          ),
        ),
      );
    },
  );
}

/// Closes feedback on a tap or a swipe in any direction.
///
/// The toast sits in a vertical list, so a drag recognizer loses that arena.
/// Pointer events follow the finger on every axis and close once the travel
/// or the fling is deliberate. A short drag settles back.
class _FeedbackSwipe extends StatefulWidget {
  const _FeedbackSwipe({
    required this.onTap,
    required this.onSwipe,
    required this.child,
  });

  final VoidCallback onTap;
  final VoidCallback onSwipe;
  final Widget child;

  @override
  State<_FeedbackSwipe> createState() => _FeedbackSwipeState();
}

class _FeedbackSwipeState extends State<_FeedbackSwipe> {
  Offset _offset = Offset.zero;
  int? _pointer;
  Offset? _start;
  VelocityTracker? _tracker;

  static const _dismissDistance = 36.0;

  void _down(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _start = event.position;
    _tracker = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.position);
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    final start = _start;
    if (start == null) return;
    _tracker?.addPosition(event.timeStamp, event.position);
    setState(() => _offset = event.position - start);
  }

  void _up(PointerUpEvent event) {
    if (event.pointer != _pointer) return;
    final start = _start;
    final tracker = _tracker;
    _pointer = null;
    _start = null;
    _tracker = null;
    if (start == null) return;
    tracker?.addPosition(event.timeStamp, event.position);
    final travel = event.position - start;
    final speed = tracker?.getVelocity().pixelsPerSecond.distance ?? 0;
    final flung = travel.distance >= kTouchSlop && speed >= 280;
    if (travel.distance >= _dismissDistance || flung) {
      widget.onSwipe();
      return;
    }
    setState(() => _offset = Offset.zero);
  }

  void _cancel(PointerCancelEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    _start = null;
    _tracker = null;
    if (_offset == Offset.zero) return;
    setState(() => _offset = Offset.zero);
  }

  @override
  Widget build(BuildContext context) {
    final fade = (1 - _offset.distance / 140).clamp(0.35, 1.0);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: _up,
        onPointerCancel: _cancel,
        child: Transform.translate(
          offset: _offset,
          child: Opacity(opacity: fade, child: widget.child),
        ),
      ),
    );
  }
}
