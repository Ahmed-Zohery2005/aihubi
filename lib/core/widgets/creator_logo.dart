import 'dart:math' as math;

import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:aihubi/core/widgets/glass_tile.dart';
import 'package:material_ui/material_ui.dart';

/// Geometric base shape for a creator monogram.
enum BrandShape { circle, square, diamond, hexagon, triangle, ring }

/// Which palette color fills the monogram shape.
enum BrandTone { brand, accent, ink }

/// An original geometric monogram for a model creator, derived from the
/// name so the same creator always gets the same mark.
final class CreatorBrand {
  const CreatorBrand({
    required this.monogram,
    required this.shape,
    required this.tone,
  });

  factory CreatorBrand.of(String? creator) {
    final name = (creator ?? '').trim();
    if (name.isEmpty) {
      return const CreatorBrand(
        monogram: '?',
        shape: BrandShape.ring,
        tone: BrandTone.ink,
      );
    }
    final words = name
        .split(RegExp(r'[\s/.-]+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final letters = switch (words.length) {
      0 => name.substring(0, 1),
      1 => words.first.substring(0, 1),
      _ => '${words[0][0]}${words[1][0]}',
    };
    var hash = 0;
    for (final unit in name.toLowerCase().codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return CreatorBrand(
      monogram: letters.toUpperCase(),
      shape: BrandShape.values[hash % BrandShape.values.length],
      tone: BrandTone.values[(hash ~/ 7) % BrandTone.values.length],
    );
  }

  final String monogram;
  final BrandShape shape;
  final BrandTone tone;
}

/// A creator's monogram held inside a 3D glass tile.
class CreatorLogo extends StatelessWidget {
  const CreatorLogo({
    super.key,
    required this.creator,
    this.size = Sizes.logoTileMd,
    this.highlighted = false,
    this.interactive = true,
  });

  final String? creator;
  final double size;
  final bool highlighted;
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: creator,
      image: true,
      child: GlassTile(
        size: size,
        highlighted: highlighted,
        interactive: interactive,
        child: _BrandGlyph(
          brand: CreatorBrand.of(creator),
          side: GlassTile.contentSide(size),
        ),
      ),
    );
  }
}

class _BrandGlyph extends StatelessWidget {
  const _BrandGlyph({required this.brand, required this.side});

  final CreatorBrand brand;
  final double side;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final (fill, ink) = switch (brand.tone) {
      BrandTone.brand => (palette.brand, palette.onBrand),
      BrandTone.accent => (palette.accent, palette.onAccent),
      BrandTone.ink => (palette.textPrimary, palette.background),
    };
    final ring = brand.shape == BrandShape.ring;

    return CustomPaint(
      painter: _BrandShapePainter(
        shape: brand.shape,
        color: fill,
        shadow: palette.glassShadow,
      ),
      child: SizedBox.square(
        dimension: side,
        child: Center(
          child: Text(
            brand.monogram,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: TypeTokens.subtitle.copyWith(
              color: ring ? fill : ink,
              fontSize:
                  side *
                  _monogramScale(brand.shape) *
                  (brand.monogram.length > 1 ? 0.74 : 1),
              height: 1,
            ),
          ),
        ),
      ),
    );
  }

  /// Triangles and diamonds have less room in the middle.
  static double _monogramScale(BrandShape shape) => switch (shape) {
    BrandShape.triangle => 0.34,
    BrandShape.diamond => 0.38,
    _ => 0.46,
  };
}

class _BrandShapePainter extends CustomPainter {
  const _BrandShapePainter({
    required this.shape,
    required this.color,
    required this.shadow,
  });

  final BrandShape shape;
  final Color color;
  final Color shadow;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final center = size.center(Offset.zero);
    final path = _pathFor(shape, center, side / 2);

    // A soft shadow under the shape so it floats inside the glass.
    canvas.drawPath(
      path.shift(Offset(0, side * 0.06)),
      Paint()
        ..color = shadow.withValues(alpha: 0.45)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, side * 0.06),
    );

    if (shape == BrandShape.ring) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = side * 0.1
          ..color = color,
      );
    } else {
      canvas.drawPath(path, Paint()..color = color);
    }
  }

  static Path _pathFor(BrandShape shape, Offset c, double r) {
    switch (shape) {
      case BrandShape.circle:
        return Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.92));
      case BrandShape.ring:
        return Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.84));
      case BrandShape.square:
        return Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromCircle(center: c, radius: r * 0.8),
              Radius.circular(r * 0.22),
            ),
          );
      case BrandShape.diamond:
        return Path()
          ..moveTo(c.dx, c.dy - r)
          ..lineTo(c.dx + r, c.dy)
          ..lineTo(c.dx, c.dy + r)
          ..lineTo(c.dx - r, c.dy)
          ..close();
      case BrandShape.triangle:
        final h = r * 1.7;
        final top = c.dy - h * 0.56;
        return Path()
          ..moveTo(c.dx, top)
          ..lineTo(c.dx + r * 1.02, top + h)
          ..lineTo(c.dx - r * 1.02, top + h)
          ..close();
      case BrandShape.hexagon:
        final path = Path();
        for (var i = 0; i < 6; i++) {
          final angle = math.pi / 6 + i * math.pi / 3;
          final point = Offset(
            c.dx + r * 0.95 * math.cos(angle),
            c.dy + r * 0.95 * math.sin(angle),
          );
          if (i == 0) {
            path.moveTo(point.dx, point.dy);
          } else {
            path.lineTo(point.dx, point.dy);
          }
        }
        return path..close();
    }
  }

  @override
  bool shouldRepaint(_BrandShapePainter oldDelegate) =>
      oldDelegate.shape != shape ||
      oldDelegate.color != color ||
      oldDelegate.shadow != shadow;
}
