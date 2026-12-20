import 'dart:math' as math;

import 'package:flutter/rendering.dart' show FlexParentData, RenderFlex;
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Appearance overrides shared by the single-choice and checkbox dropdowns.
class SafaehDropdownStyle {
  const SafaehDropdownStyle({
    this.closedTrigger = const SafaehDropdownTriggerStyle(),
    this.openTrigger,
    this.panel = const SafaehDropdownPanelStyle(),
    this.optionStyle,
    this.selectedOptionStyle,
  });

  final SafaehDropdownTriggerStyle closedTrigger;

  /// Open-state overrides. Omitted properties inherit from [closedTrigger].
  final SafaehDropdownTriggerStyle? openTrigger;

  final SafaehDropdownPanelStyle panel;

  /// Material button styling shared by all option rows.
  final ButtonStyle? optionStyle;

  /// Overrides [optionStyle] on a selected or checked row.
  final ButtonStyle? selectedOptionStyle;
}

/// Styles the interactive chip, including the icon-only variant.
class SafaehDropdownTriggerStyle {
  const SafaehDropdownTriggerStyle({
    this.backgroundColor,
    this.labelStyle,
    this.iconColor,
    this.shape,
    this.padding,
    this.minimumHeight,
    this.icon,
    this.indicatorIcon,
    this.showIndicator,
    this.overlayColor,
  }) : assert(
         minimumHeight == null ||
             (minimumHeight >= 0 && minimumHeight < double.infinity),
       );

  final Color? backgroundColor;
  final TextStyle? labelStyle;
  final Color? iconColor;
  final ShapeBorder? shape;
  final EdgeInsetsGeometry? padding;
  final double? minimumHeight;

  /// Replaces the leading icon supplied to the dropdown.
  final IconData? icon;

  /// Replaces the open or closed chevron on a labeled trigger.
  final IconData? indicatorIcon;
  final bool? showIndicator;
  final WidgetStateProperty<Color?>? overlayColor;

  SafaehDropdownTriggerStyle _withFallback(SafaehDropdownTriggerStyle base) =>
      SafaehDropdownTriggerStyle(
        backgroundColor: backgroundColor ?? base.backgroundColor,
        labelStyle: base.labelStyle?.merge(labelStyle) ?? labelStyle,
        iconColor: iconColor ?? base.iconColor,
        shape: shape ?? base.shape,
        padding: padding ?? base.padding,
        minimumHeight: minimumHeight ?? base.minimumHeight,
        icon: icon ?? base.icon,
        indicatorIcon: indicatorIcon ?? base.indicatorIcon,
        showIndicator: showIndicator ?? base.showIndicator,
        overlayColor: overlayColor ?? base.overlayColor,
      );
}

/// Styles the menu surface and its scrollable layout.
class SafaehDropdownPanelStyle {
  const SafaehDropdownPanelStyle({
    this.backgroundColor,
    this.shadowColor,
    this.shape,
    this.elevation = 8,
    this.padding = const EdgeInsetsDirectional.fromSTEB(10, 10, 4, 10),
    this.alignmentOffset = const Offset(0, 8),
    this.optionSpacing = 6,
    this.scrollbarGutter = 16,
    this.edgeFadeExtent = 12,
    this.edgeFadeOpacity = 0.9,
  }) : assert(elevation >= 0 && elevation < double.infinity),
       assert(optionSpacing >= 0 && optionSpacing < double.infinity),
       assert(scrollbarGutter >= 0 && scrollbarGutter < double.infinity),
       assert(edgeFadeExtent >= 0 && edgeFadeExtent < double.infinity),
       assert(edgeFadeOpacity >= 0 && edgeFadeOpacity <= 1);

  final Color? backgroundColor;
  final Color? shadowColor;
  final OutlinedBorder? shape;
  final double elevation;
  final EdgeInsetsGeometry padding;
  final Offset alignmentOffset;
  final double optionSpacing;

  /// Space between the options and the viewport's trailing edge.
  final double scrollbarGutter;

  /// The height of each scroll hint. Set to zero to hide the fades.
  final double edgeFadeExtent;
  final double edgeFadeOpacity;
}

/// One row in an anchored choice or toggle menu.
class SafaehDropdownOption<T> {
  const SafaehDropdownOption({
    required this.value,
    required this.label,
    this.icon,
  });

  final T value;
  final String label;
  final IconData? icon;
}

/// A compact chip that opens an anchored menu next to the trigger.
///
/// Automatic menu sizing is at least as wide as the rendered trigger. Hosts can provide
/// [selectedFill], [selectedBorder], and [selectedForeground] to keep the
/// selected row aligned with their own color tokens. [labelBuilder] is useful
/// for hosts that need bidi-aware or otherwise specialized text widgets.
/// Use [style] for panel, trigger and option overrides.
/// The current choice is marked and brought into view when the menu opens.
class SafaehAnchoredDropdownChip<T> extends _AnchoredDropdownChip<T> {
  const SafaehAnchoredDropdownChip({
    super.key,
    required super.icon,
    required super.label,
    required super.options,
    required this.selected,
    required this.onSelected,
    super.active,
    super.expand,
    super.menuWidth,
    super.selectedFill,
    super.selectedBorder,
    super.selectedForeground,
    super.labelBuilder,
    super.iconOnly,
    super.style,
  });

  /// Keeps a longer list of choices in a compact, scrollable anchored menu.
  /// The height is also limited by the space available on screen.
  const SafaehAnchoredDropdownChip.scrollable({
    super.key,
    required super.icon,
    required super.label,
    required super.options,
    required this.selected,
    required this.onSelected,
    double maxHeight = 240,
    super.active,
    super.expand,
    super.menuWidth,
    super.selectedFill,
    super.selectedBorder,
    super.selectedForeground,
    super.labelBuilder,
    super.iconOnly,
    super.style,
  }) : super(menuMaxHeight: maxHeight);

  final T selected;
  final ValueChanged<T> onSelected;

  @override
  bool _isSelected(T value) => value == selected;

  @override
  void _activate(T value) => onSelected(value);

  @override
  State<SafaehAnchoredDropdownChip<T>> createState() =>
      _AnchoredDropdownChipState<T, SafaehAnchoredDropdownChip<T>>();
}

/// An anchored menu for independent checkbox choices.
///
/// The host owns [selectedValues] and updates them in [onToggled]. The menu
/// stays open after each change so several rows can be toggled in one visit.
class SafaehAnchoredToggleDropdownChip<T> extends _AnchoredDropdownChip<T> {
  const SafaehAnchoredToggleDropdownChip({
    super.key,
    required super.icon,
    required super.label,
    required super.options,
    required this.selectedValues,
    required this.onToggled,
    double maxHeight = 240,
    super.active,
    super.expand,
    super.menuWidth,
    super.selectedFill,
    super.selectedBorder,
    super.selectedForeground,
    super.labelBuilder,
    super.iconOnly,
    super.style,
  }) : super(menuMaxHeight: maxHeight);

  final Set<T> selectedValues;
  final void Function(T value, bool checked) onToggled;

  @override
  bool get _toggleRows => true;

  @override
  bool _isSelected(T value) => selectedValues.contains(value);

  @override
  void _activate(T value) => onToggled(value, !_isSelected(value));

  @override
  State<SafaehAnchoredToggleDropdownChip<T>> createState() =>
      _AnchoredDropdownChipState<T, SafaehAnchoredToggleDropdownChip<T>>();
}

abstract class _AnchoredDropdownChip<T> extends StatefulWidget {
  const _AnchoredDropdownChip({
    super.key,
    required this.icon,
    required this.label,
    required this.options,
    this.menuMaxHeight,
    this.active = false,
    this.expand = false,
    this.menuWidth,
    this.selectedFill,
    this.selectedBorder,
    this.selectedForeground,
    this.labelBuilder,
    this.iconOnly = false,
    this.style = const SafaehDropdownStyle(),
  }) : assert(menuWidth == null || menuWidth > 0),
       assert(
         menuMaxHeight == null ||
             (menuMaxHeight > 0 && menuMaxHeight < double.infinity),
       );

  final IconData icon;
  final String label;
  final List<SafaehDropdownOption<T>> options;

  /// When true, the trigger uses the emphasized selected-filter look.
  final bool active;

  /// When true, the trigger fills the parent width.
  final bool expand;

  /// Overrides the automatic trigger-width menu sizing when supplied.
  final double? menuWidth;

  /// Additional height limit for the scrollable variant, in logical pixels.
  final double? menuMaxHeight;

  /// Optional host color for the selected menu row.
  final Color? selectedFill;

  /// Optional host border color for the selected menu row.
  final Color? selectedBorder;

  /// Optional host text color for the selected menu row.
  final Color? selectedForeground;

  /// Optional host bidi / text wrapper for labels.
  final SafaehLabelBuilder? labelBuilder;

  /// When true, the trigger is only [icon]. [label] stays the tooltip.
  /// Menu rows still show their labels.
  final bool iconOnly;

  /// Appearance overrides for the trigger, panel and options.
  final SafaehDropdownStyle style;

  bool get _toggleRows => false;
  bool _isSelected(T value);
  void _activate(T value);
}

class _AnchoredDropdownChipState<T, W extends _AnchoredDropdownChip<T>>
    extends State<W> {
  final _anchorKey = GlobalKey();
  final _optionsKey = GlobalKey();
  final _controller = MenuController();
  final _triggerFocus = FocusNode();
  final _initialOptionFocus = FocusNode();
  double? _anchorWidth;
  double _endPadding = 0;
  int _initialIndex = 0;

  @override
  void didUpdateWidget(covariant W oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_controller.isOpen || widget.menuWidth != null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.isOpen) return;
      _updateOpenAnchorWidth();
    });
  }

  @override
  void dispose() {
    _initialOptionFocus.dispose();
    _triggerFocus.dispose();
    super.dispose();
  }

  double? _readAnchorWidth() {
    final renderObject = _anchorKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return null;
    final width = renderObject.size.width;
    return width > 0 ? width : null;
  }

  bool _updateOpenAnchorWidth() {
    if (widget.menuWidth != null) return false;
    final width = _readAnchorWidth();
    if (width == _anchorWidth) return false;
    setState(() => _anchorWidth = width);
    return true;
  }

  void _handleOpen() {
    final selectedIndex = widget._toggleRows
        ? -1
        : widget.options.indexWhere(
            (option) => widget._isSelected(option.value),
          );
    setState(() {
      _anchorWidth = widget.menuWidth == null ? _readAnchorWidth() : null;
      _initialIndex = math.max(0, selectedIndex);
      _endPadding = 0;
    });

    // The menu is in an overlay, so the row lays out after the trigger opens it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.isOpen) return;
      if (_updateOpenAnchorWidth()) {
        // Open styling can resize the trigger and wrap the rows differently.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _controller.isOpen) _showInitialOption();
        });
      } else {
        _showInitialOption();
      }
    });
  }

  void _showInitialOption() {
    final optionsContext = _optionsKey.currentContext;
    final rows = optionsContext?.findRenderObject();
    if (optionsContext == null || rows is! RenderFlex) return;
    final position = Scrollable.of(
      optionsContext,
      axis: Axis.vertical,
    ).position;

    var selectedRow = rows.firstChild;
    for (var i = 0; i < _initialIndex && selectedRow != null; i++) {
      selectedRow = rows.childAfter(selectedRow);
    }
    if (selectedRow == null) return;

    double topOf(RenderBox row) =>
        (row.parentData! as FlexParentData).offset.dy;

    // Keep the selected row and as many preceding rows as fit fully above it.
    final selectedTop = topOf(selectedRow);
    final earliestTop =
        selectedTop +
        math.min(0, selectedRow.size.height - position.viewportDimension);
    RenderBox firstRow = selectedRow;
    var previous = rows.childBefore(firstRow);
    while (previous != null && topOf(previous) >= earliestTop) {
      firstRow = previous;
      previous = rows.childBefore(firstRow);
    }
    final offset = topOf(firstRow);

    void scrollAndFocus() {
      if (!mounted || !_controller.isOpen || !optionsContext.mounted) return;
      final target = math.min(offset, position.maxScrollExtent);
      if (target != position.pixels) position.jumpTo(target);
      _initialOptionFocus.requestFocus();
    }

    final extraSpace = offset - position.maxScrollExtent;
    if (extraSpace > 0) {
      // Near the last option, allow the first visible row to align with the
      // viewport even when the list would otherwise stop between rows.
      setState(() => _endPadding = extraSpace);
      WidgetsBinding.instance.addPostFrameCallback((_) => scrollAndFocus());
    } else {
      scrollAndFocus();
    }
  }

  void _restoreTriggerFocus() {
    final optionContext = _initialOptionFocus.context;
    if (optionContext != null &&
        FocusScope.of(optionContext, createDependency: false).hasFocus) {
      _triggerFocus.requestFocus();
    }
  }

  Widget _label(String data, TextStyle? style) {
    return widget.labelBuilder?.call(data, style) ?? Text(data, style: style);
  }

  Widget _menuItem(
    SafaehDropdownOption<T> option,
    ThemeData theme, {
    required bool initiallyFocused,
  }) {
    final cs = theme.colorScheme;
    final selected = widget._isSelected(option.value);
    final selectedForeground =
        widget.selectedForeground ??
        (widget.selectedFill == null ? cs.onPrimaryContainer : cs.onSurface);
    final defaults = ButtonStyle(
      textStyle: WidgetStatePropertyAll(
        theme.textTheme.bodyMedium?.copyWith(
          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
        ),
      ),
      foregroundColor: WidgetStatePropertyAll(
        selected ? selectedForeground : cs.onSurface,
      ),
      iconColor: WidgetStatePropertyAll(
        selected ? cs.primary : cs.onSurfaceVariant,
      ),
      iconSize: const WidgetStatePropertyAll(20),
      backgroundColor: WidgetStatePropertyAll(
        selected
            ? (widget.selectedFill ?? cs.primaryContainer)
            : cs.surfaceContainerLow,
      ),
      side: WidgetStatePropertyAll(
        BorderSide(
          color: selected
              ? (widget.selectedBorder ?? cs.primary)
              : cs.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
    final optionStyle = widget.style.optionStyle?.merge(defaults) ?? defaults;
    final style = selected
        ? widget.style.selectedOptionStyle?.merge(optionStyle) ?? optionStyle
        : optionStyle;
    final label = Builder(
      builder: (context) =>
          _label(option.label, DefaultTextStyle.of(context).style),
    );
    final icon = option.icon == null ? null : Icon(option.icon);
    final focusNode = initiallyFocused ? _initialOptionFocus : null;

    if (widget._toggleRows) {
      return CheckboxMenuButton(
        focusNode: focusNode,
        value: selected,
        onChanged: (_) => widget._activate(option.value),
        closeOnActivate: false,
        trailingIcon: icon,
        style: style,
        child: label,
      );
    }
    return MenuItemButton(
      focusNode: focusNode,
      leadingIcon: icon,
      style: style,
      onPressed: () => widget._activate(option.value),
      child: Semantics(selected: selected, child: label),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final appearance = widget.style;
    final panel = appearance.panel;
    final panelColor = panel.backgroundColor ?? cs.surfaceContainerHigh;
    final menuDensity =
        MenuTheme.of(context).style?.visualDensity ??
        MenuBarTheme.of(context).style?.visualDensity ??
        theme.visualDensity;
    final widthAdjustment = menuDensity.baseSizeAdjustment.dx;
    final panelShape =
        panel.shape ??
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5)),
        );

    return MenuAnchor(
      controller: _controller,
      childFocusNode: _triggerFocus,
      onOpen: _handleOpen,
      onClose: _restoreTriggerFocus,
      // Let a tap reach another chip so it can open in the same gesture.
      consumeOutsideTap: false,
      // The menu has an explicit minimum width and should honor it instead of
      // being unconstrained to the widest intrinsic child.
      crossAxisUnconstrained: false,
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(panelColor),
        elevation: WidgetStatePropertyAll(panel.elevation),
        shadowColor: WidgetStatePropertyAll(
          panel.shadowColor ?? cs.shadow.withValues(alpha: 0.28),
        ),
        shape: WidgetStatePropertyAll(panelShape),
        side: panel.shape == null
            ? null
            : WidgetStatePropertyAll(panelShape.side),
        padding: WidgetStatePropertyAll(panel.padding),
        minimumSize: WidgetStateProperty.resolveWith<Size?>((_) {
          final width = widget.menuWidth ?? _anchorWidth;
          // MenuAnchor applies visual density to the requested minimum width.
          return width == null
              ? null
              : Size(math.max(0, width - widthAdjustment), 0);
        }),
        maximumSize: WidgetStateProperty.resolveWith<Size?>((_) {
          final width = widget.menuWidth ?? _anchorWidth ?? 0;
          final viewportLimit = MediaQuery.sizeOf(context).height * 0.45;
          return Size(
            math.max(280.0, width + math.max(0, -widthAdjustment)),
            math.min(widget.menuMaxHeight ?? viewportLimit, viewportLimit),
          );
        }),
      ),
      alignmentOffset: panel.alignmentOffset,
      builder: (context, controller, _) {
        final triggerStyle = controller.isOpen
            ? appearance.openTrigger?._withFallback(appearance.closedTrigger) ??
                  appearance.closedTrigger
            : appearance.closedTrigger;
        final bg =
            triggerStyle.backgroundColor ??
            (widget.iconOnly
                ? Colors.transparent
                : widget.active
                ? cs.primaryContainer
                : cs.surfaceContainerHighest.withValues(alpha: 0.65));
        final fg = widget.active ? cs.onPrimaryContainer : cs.onSurface;
        final defaultIconColor = widget.iconOnly
            ? (widget.active ? cs.primary : cs.onSurface)
            : widget.active
            ? cs.onPrimaryContainer
            : cs.onSurfaceVariant;
        final iconColor = triggerStyle.iconColor ?? defaultIconColor;
        final icon = triggerStyle.icon ?? widget.icon;
        final minimumHeight = triggerStyle.minimumHeight ?? 48;
        void toggle() {
          if (controller.isOpen) {
            controller.close();
          } else {
            controller.open();
          }
        }

        final labelStyle = (theme.textTheme.labelLarge ?? const TextStyle())
            .copyWith(
              color: fg,
              fontWeight: widget.active ? FontWeight.w700 : FontWeight.w500,
            )
            .merge(triggerStyle.labelStyle);
        final radius = BorderRadius.circular(22);
        final shape =
            triggerStyle.shape ??
            (widget.iconOnly
                ? const CircleBorder()
                : RoundedRectangleBorder(borderRadius: radius));
        final trigger = widget.iconOnly
            ? Container(
                constraints: BoxConstraints(
                  minWidth: minimumHeight,
                  minHeight: minimumHeight,
                ),
                padding: triggerStyle.padding,
                child: Icon(icon, size: 24, color: iconColor),
              )
            : Container(
                constraints: BoxConstraints(minHeight: minimumHeight),
                padding:
                    triggerStyle.padding ??
                    EdgeInsetsDirectional.only(
                      start: widget.expand ? 10 : 14,
                      end: widget.expand ? 6 : 10,
                      top: 10,
                      bottom: 10,
                    ),
                decoration: triggerStyle.shape == null
                    ? BoxDecoration(
                        borderRadius: radius,
                        border: Border.all(
                          color: widget.active
                              ? cs.primary.withValues(alpha: 0.35)
                              : cs.outlineVariant.withValues(alpha: 0.4),
                        ),
                      )
                    : null,
                child: Row(
                  mainAxisSize: widget.expand
                      ? MainAxisSize.max
                      : MainAxisSize.min,
                  children: [
                    Icon(icon, size: 18, color: iconColor),
                    SizedBox(width: widget.expand ? 6 : 8),
                    Flexible(
                      fit: widget.expand ? FlexFit.tight : FlexFit.loose,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: widget.expand ? double.infinity : 112,
                        ),
                        child: DefaultTextStyle.merge(
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          child: _label(widget.label, labelStyle),
                        ),
                      ),
                    ),
                    if (triggerStyle.showIndicator ?? true) ...[
                      const SizedBox(width: 4),
                      Icon(
                        triggerStyle.indicatorIcon ??
                            (controller.isOpen
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded),
                        size: 18,
                        color: iconColor,
                      ),
                    ],
                  ],
                ),
              );

        return Semantics(
          key: _anchorKey,
          button: true,
          expanded: controller.isOpen,
          child: Tooltip(
            message: widget.label,
            excludeFromSemantics: !widget.iconOnly,
            child: Material(
              color: bg,
              shape: shape,
              child: InkWell(
                customBorder: shape,
                overlayColor: triggerStyle.overlayColor,
                focusNode: _triggerFocus,
                onTap: toggle,
                child: trigger,
              ),
            ),
          ),
        );
      },
      menuChildren: [
        if (widget.options.isNotEmpty)
          Builder(
            builder: (context) => CustomPaint(
              foregroundPainter: _DropdownEdgeFades(
                Scrollable.of(context, axis: Axis.vertical).position,
                panelColor,
                panel.edgeFadeExtent,
                panel.edgeFadeOpacity,
              ),
              child: Padding(
                padding: EdgeInsets.only(bottom: _endPadding),
                child: Column(
                  key: _optionsKey,
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: panel.optionSpacing,
                  children: [
                    for (var i = 0; i < widget.options.length; i++)
                      // MenuAnchor paints the scrollbar at the viewport edge.
                      Padding(
                        padding: EdgeInsetsDirectional.only(
                          end: panel.scrollbarGutter,
                        ),
                        child: _menuItem(
                          widget.options[i],
                          theme,
                          initiallyFocused: i == _initialIndex,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DropdownEdgeFades extends CustomPainter {
  _DropdownEdgeFades(this.position, this.color, this.extent, this.opacity)
    : super(repaint: position);

  final ScrollPosition position;
  final Color color;
  final double extent;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (!position.hasContentDimensions || !position.hasViewportDimension) {
      return;
    }
    final viewport = position.viewportDimension;
    final height = math.min(extent, viewport / 2);
    if (height <= 0 || opacity == 0) return;

    void fade(double y, double remaining, Alignment edge, Alignment inside) {
      if (remaining <= 0) return;
      final bounds = Rect.fromLTWH(0, y, size.width, height);
      final strength = opacity * math.min(1.0, remaining / height);
      final gradient = LinearGradient(
        begin: edge,
        end: inside,
        colors: [
          color.withValues(alpha: strength),
          color.withValues(alpha: 0),
        ],
      );
      canvas.drawRect(bounds, Paint()..shader = gradient.createShader(bounds));
    }

    final top = position.pixels;
    fade(
      top,
      position.extentBefore,
      Alignment.topCenter,
      Alignment.bottomCenter,
    );
    fade(
      top + viewport - height,
      position.extentAfter,
      Alignment.bottomCenter,
      Alignment.topCenter,
    );
  }

  @override
  bool shouldRepaint(_DropdownEdgeFades oldDelegate) =>
      position != oldDelegate.position ||
      color != oldDelegate.color ||
      extent != oldDelegate.extent ||
      opacity != oldDelegate.opacity;
}
