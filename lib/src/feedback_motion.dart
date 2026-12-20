import 'package:material_ui/material_ui.dart';

/// Independent transitions for showing and dismissing a feedback message.
class SafaehFeedbackMotion {
  const SafaehFeedbackMotion({
    this.enter = const SafaehFeedbackTransition(
      duration: Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      offset: Offset(0, 0.25),
    ),
    this.exit = const SafaehFeedbackTransition(
      duration: Duration(milliseconds: 180),
      curve: Curves.easeInCubic,
      offset: Offset(0, 0.15),
    ),
  });

  final SafaehFeedbackTransition enter;
  final SafaehFeedbackTransition exit;
}

/// The starting appearance of an entrance or final appearance of an exit.
class SafaehFeedbackTransition {
  const SafaehFeedbackTransition({
    required this.duration,
    this.curve = Curves.linear,
    this.offset = Offset.zero,
    this.scale = 1,
    this.opacity = 0,
    this.axisScale = const Offset(1, 1),
    this.rotation = 0,
    this.reveal = 1,
  }) : assert(scale >= 0 && scale < double.infinity),
       assert(opacity >= 0 && opacity <= 1),
       assert(reveal >= 0 && reveal <= 1);

  final Duration duration;
  final Curve curve;

  /// Physical offset as a fraction of the toast's width and height.
  final Offset offset;
  final double scale;
  final double opacity;

  /// Horizontal and vertical scale factors, multiplied by [scale].
  final Offset axisScale;

  /// Rotation in radians about the toast's center.
  final double rotation;

  /// Visible width from the leading edge, as a fraction from zero to one.
  final double reveal;
}

/// Ready-to-use motion choices for either phase of a feedback message.
///
/// A slide's edge is its origin on [enter] and destination on [exit].
enum SafaehFeedbackEffect {
  fade('Fade'),
  slideBottom('Slide · bottom', offset: Offset(0, 0.45), opacity: 0.2),
  slideTop('Slide · top', offset: Offset(0, -0.45), opacity: 0.2),
  slideLeft('Slide · left', offset: Offset(-0.38, 0), opacity: 0.2),
  slideRight('Slide · right', offset: Offset(0.38, 0), opacity: 0.2),
  diagonalRise(
    'Diagonal rise',
    offset: Offset(-0.20, 0.52),
    scale: 0.93,
    enterMilliseconds: 310,
  ),
  diagonalDrop(
    'Diagonal drop',
    offset: Offset(0.20, -0.52),
    scale: 0.93,
    enterMilliseconds: 310,
  ),
  grow('Grow', scale: 0.83, enterCurve: Curves.easeOutQuart),
  shrink('Shrink', scale: 1.16, enterCurve: Curves.easeOutQuart),
  pop(
    'Pop',
    scale: 0.65,
    enterCurve: Curves.easeOutBack,
    exitCurve: Curves.easeInBack,
    enterMilliseconds: 300,
  ),
  elastic(
    'Elastic',
    scale: 0.76,
    offset: Offset(0, 0.16),
    enterCurve: Curves.elasticOut,
    exitCurve: Curves.elasticIn,
    enterMilliseconds: 520,
    exitMilliseconds: 320,
  ),
  bounce(
    'Bounce',
    offset: Offset(0, -0.9),
    opacity: 0.45,
    enterCurve: Curves.bounceOut,
    exitCurve: Curves.bounceIn,
    enterMilliseconds: 440,
    exitMilliseconds: 300,
  ),
  float(
    'Float',
    offset: Offset(0, 0.33),
    scale: 1.04,
    enterCurve: Curves.easeInOutSine,
    exitCurve: Curves.easeInOutSine,
    enterMilliseconds: 360,
    exitMilliseconds: 280,
  ),
  tiltLeft(
    'Tilt · left',
    offset: Offset(-0.11, 0.22),
    rotation: -0.15,
    enterMilliseconds: 330,
  ),
  tiltRight(
    'Tilt · right',
    offset: Offset(0.11, 0.22),
    rotation: 0.15,
    enterMilliseconds: 330,
  ),
  horizontalFold(
    'Horizontal fold',
    axisScale: Offset(0.14, 1),
    enterCurve: Curves.easeOutQuart,
    enterMilliseconds: 340,
  ),
  verticalFold(
    'Vertical fold',
    axisScale: Offset(1, 0.14),
    enterCurve: Curves.easeOutQuart,
    enterMilliseconds: 340,
  ),
  stretch(
    'Stretch',
    axisScale: Offset(1.2, 0.66),
    enterCurve: Curves.easeOutBack,
    exitCurve: Curves.easeInBack,
    enterMilliseconds: 320,
  ),
  roll(
    'Roll',
    offset: Offset(-0.29, 0.12),
    scale: 0.79,
    rotation: -0.36,
    enterMilliseconds: 360,
    exitMilliseconds: 260,
  ),
  reveal(
    'Reveal',
    opacity: 1,
    revealFraction: 0,
    enterMilliseconds: 320,
    exitMilliseconds: 240,
  );

  const SafaehFeedbackEffect(
    this.label, {
    this.offset = Offset.zero,
    this.axisScale = const Offset(1, 1),
    this.scale = 1,
    this.rotation = 0,
    this.opacity = 0,
    this.revealFraction = 1,
    this.enterMilliseconds = 260,
    this.exitMilliseconds = 200,
    this.enterCurve = Curves.easeOutCubic,
    this.exitCurve = Curves.easeInCubic,
  });

  final String label;
  final Offset offset;
  final Offset axisScale;
  final double scale;
  final double rotation;
  final double opacity;
  final double revealFraction;
  final int enterMilliseconds;
  final int exitMilliseconds;
  final Curve enterCurve;
  final Curve exitCurve;

  /// Builds this effect as an entrance with optional timing overrides.
  SafaehFeedbackTransition enter({Duration? duration, Curve? curve}) =>
      _transition(
        duration ?? Duration(milliseconds: enterMilliseconds),
        curve ?? enterCurve,
      );

  /// Builds this effect as an exit with optional timing overrides.
  SafaehFeedbackTransition exit({Duration? duration, Curve? curve}) =>
      _transition(
        duration ?? Duration(milliseconds: exitMilliseconds),
        curve ?? exitCurve,
      );

  SafaehFeedbackTransition _transition(Duration duration, Curve curve) =>
      SafaehFeedbackTransition(
        duration: duration,
        curve: curve,
        offset: offset,
        scale: scale,
        opacity: opacity,
        axisScale: axisScale,
        rotation: rotation,
        reveal: revealFraction,
      );
}
