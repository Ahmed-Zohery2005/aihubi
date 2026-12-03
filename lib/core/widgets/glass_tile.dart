import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// A square pane of frosted glass that holds [child] inside it.
///
/// The pane is tilted in 3D, the held content floats a little behind the
/// surface (parallax), and a specular sheen slides across the glass as the
/// tilt changes. With a mouse the pane follows the pointer; on touch it rests
/// at a fixed angle.
///
/// Stateful because it tracks the pointer position for the tilt.
class GlassTile extends StatefulWidget {
  const GlassTile({
    super.key,
    required this.child,
    this.size = Sizes.logoTileMd,
    this.interactive = true,
    this.highlighted = false,
  });

  /// Padding between the glass edge and the held content, as a fraction of
  /// [size].
  static const contentInset = 0.16;

  /// Side length available to the held content.
  static double contentSide(double size) => size * (1 - 2 * contentInset);

  final Widget child;
  final double size;

  /// Whether the tilt follows the mouse pointer.
  final bool interactive;

  /// Draws a brand-colored rim, used for the selected item in a list.
  final bool highlighted;

  @override
  State<GlassTile> createState() => _GlassTileState();
}

class _GlassTileState extends State<GlassTile> {
  /// Resting tilt, in the range -1..1 on each axis.
  static const _restingTilt = Offset(0.45, -0.35);

  /// Maximum rotation, in radians, at a tilt of 1.
  static const _maxAngle = 0.32;

  /// Perspective strength for the 3D transform.
  static const _perspective = 0.0016;

  Offset _tilt = _restingTilt;

  void _onHover(PointerEvent event) {
    final half = widget.size / 2;
    final dx = ((event.localPosition.dx - half) / half).clamp(-1.0, 1.0);
    final dy = ((event.localPosition.dy - half) / half).clamp(-1.0, 1.0);
    setState(() => _tilt = Offset(dx, dy));
  }

  void _onExit(PointerEvent event) {
    setState(() => _tilt = _restingTilt);
  }

  @override
  Widget build(BuildContext context) {
    final tile = TweenAnimationBuilder<Offset>(
      tween: Tween<Offset>(begin: _restingTilt, end: _tilt),
      duration: Motion.medium,
      curve: Curves.easeOutCubic,
      builder: (context, tilt, child) {
        final transform = Matrix4.identity()
          ..setEntry(3, 2, _perspective)
          ..rotateX(-tilt.dy * _maxAngle)
          ..rotateY(tilt.dx * _maxAngle);
        return Transform(
          alignment: Alignment.center,
          transform: transform,
          child: _GlassBody(
            size: widget.size,
            tilt: tilt,
            highlighted: widget.highlighted,
            child: widget.child,
          ),
        );
      },
    );

    if (!widget.interactive) return tile;
    return MouseRegion(onHover: _onHover, onExit: _onExit, child: tile);
  }
}

class _GlassBody extends StatelessWidget {
  const _GlassBody({
    required this.size,
    required this.tilt,
    required this.highlighted,
    required this.child,
  });

  final double size;
  final Offset tilt;
  final bool highlighted;
  final Widget child;

  // Geometry, as fractions of the tile size.
  static const _cornerFactor = 0.24;
  static const _depthFactor = 0.07;
  static const _blurFactor = 0.12;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(size * _cornerFactor);
    final depth = size * _depthFactor;
    final blur = size * _blurFactor;

    // The held object drifts against the tilt so it reads as sitting inside.
    final parallax = Offset(-tilt.dx * depth, -tilt.dy * depth);

    // The sheen band slides with the tilt.
    final sheenStart = Alignment(-1.2 + tilt.dx * 0.6, -1.2 + tilt.dy * 0.6);
    final sheenEnd = Alignment(0.4 + tilt.dx * 0.6, 0.4 + tilt.dy * 0.6);

    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: palette.glassShadow,
              blurRadius: blur,
              offset: Offset(tilt.dx * depth, depth + tilt.dy * depth),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                child: ColoredBox(color: palette.glassFill),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.6, -0.7),
                    radius: 1.1,
                    colors: [
                      palette.glassHighlight.withValues(alpha: 0.35),
                      palette.glassHighlight.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
              Transform.translate(
                offset: parallax,
                child: Padding(
                  padding: EdgeInsets.all(size * GlassTile.contentInset),
                  child: Center(child: child),
                ),
              ),
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: sheenStart,
                      end: sheenEnd,
                      stops: const [0, 0.45, 0.55, 1],
                      colors: [
                        palette.glassHighlight.withValues(alpha: 0),
                        palette.glassHighlight.withValues(alpha: 0.28),
                        palette.glassHighlight.withValues(alpha: 0.06),
                        palette.glassHighlight.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
              IgnorePointer(
                child: CustomPaint(
                  painter: _GlassRimPainter(
                    radius: size * _cornerFactor,
                    edge: highlighted ? palette.brand : palette.glassEdge,
                    highlight: palette.glassHighlight,
                    strokeWidth: highlighted
                        ? Sizes.focusRing
                        : Sizes.hairline,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Paints the glass rim: a thin edge all around plus a brighter top-left
/// bevel line where light would catch the pane.
class _GlassRimPainter extends CustomPainter {
  _GlassRimPainter({
    required this.radius,
    required this.edge,
    required this.highlight,
    required this.strokeWidth,
  });

  final double radius;
  final Color edge;
  final Color highlight;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = strokeWidth / 2;
    final rect = Rect.fromLTWH(
      inset,
      inset,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = edge,
    );

    final bevel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.center,
        colors: [
          highlight.withValues(alpha: 0.7),
          highlight.withValues(alpha: 0),
        ],
      ).createShader(rect);
    canvas.drawArc(
      Rect.fromLTWH(inset, inset, radius * 2, radius * 2),
      math.pi,
      math.pi / 2,
      false,
      bevel,
    );
    canvas.drawLine(
      Offset(inset + radius, inset),
      Offset(size.width * 0.62, inset),
      bevel,
    );
  }

  @override
  bool shouldRepaint(_GlassRimPainter oldDelegate) {
    return oldDelegate.radius != radius ||
        oldDelegate.edge != edge ||
        oldDelegate.highlight != highlight ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
