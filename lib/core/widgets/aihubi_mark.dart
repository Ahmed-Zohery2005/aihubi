import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// The Aihubi mark: three equal panes stacked on a diagonal, like a fanned
/// deck. The two back panes are outlined glass; the front pane is solid brand.
class AihubiMark extends StatelessWidget {
  const AihubiMark({super.key, this.size = Sizes.markLg});

  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      label: 'Aihubi',
      image: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: AihubiMarkPainter(
          front: palette.brand,
          back: palette.glassFill,
          outline: palette.textSecondary,
        ),
      ),
    );
  }
}

/// Mark plus wordmark, used in the deck header.
class AihubiLockup extends StatelessWidget {
  const AihubiLockup({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const AihubiMark(size: Sizes.markSm),
        const SizedBox(width: Space.sm),
        Text(
          'Aihubi',
          style: TypeTokens.title.copyWith(color: context.palette.textPrimary),
        ),
      ],
    );
  }
}

/// Paints the mark into any square. Public so tests and the launcher icon
/// generator can reuse the exact geometry.
class AihubiMarkPainter extends CustomPainter {
  const AihubiMarkPainter({
    required this.front,
    required this.back,
    required this.outline,
  });

  final Color front;
  final Color back;
  final Color outline;

  /// Each pane's side, as a fraction of the canvas.
  static const paneFactor = 0.58;

  /// Diagonal step between panes, as a fraction of the canvas.
  static const stepFactor = 0.21;

  /// Corner radius, as a fraction of the pane side.
  static const cornerFactor = 0.18;

  /// Outline width, as a fraction of the canvas.
  static const strokeFactor = 0.045;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final pane = side * paneFactor;
    final step = side * stepFactor;
    final corner = Radius.circular(pane * cornerFactor);
    final stroke = side * strokeFactor;

    RRect paneAt(int index) {
      final offset = step * index;
      return RRect.fromRectAndRadius(
        Rect.fromLTWH(offset, offset, pane, pane).deflate(stroke / 2),
        corner,
      );
    }

    final outlinePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = outline;
    final backPaint = Paint()..color = back;

    for (final index in [0, 1]) {
      final rrect = paneAt(index);
      canvas.drawRRect(rrect, backPaint);
      canvas.drawRRect(rrect, outlinePaint);
    }
    canvas.drawRRect(paneAt(2), Paint()..color = front);
  }

  @override
  bool shouldRepaint(AihubiMarkPainter oldDelegate) {
    return oldDelegate.front != front ||
        oldDelegate.back != back ||
        oldDelegate.outline != outline;
  }
}
