part of '../prism_face_auth.dart';

/// The scan corners close around the same circle that becomes the success seal.
extension _Confirmation on _FacePainter {
  void _drawSeal(Canvas canvas, double t) {
    const center = _FacePainter._center;
    final light = Color.lerp(accent, Colors.white, .68)!;
    final shade = Color.lerp(accent, const Color(0xff05283e), .34)!;
    final ink = ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
        ? Colors.white
        : const Color(0xff08172b);
    final fill = Curves.easeOutCubic.transform(_unit(t / .36));
    final trace = _smooth((t - .08) / .46);
    final bloom = math.sin(math.pi * _unit((t - .21) / .79));
    final pulse = _unit((t - .28) / .7);
    final pop = math.sin(math.pi * _unit((t - .3) / .39));
    final radius = 57 - 4 * math.sin(math.pi * _unit(t / .31)) + 4 * pop;

    canvas.drawCircle(
      center,
      98,
      Paint()
        ..shader = ui.Gradient.radial(
          center,
          98,
          [
            accent.withValues(alpha: .11 + .28 * bloom),
            accent.withValues(alpha: .08 + .17 * bloom),
            accent.withValues(alpha: 0),
          ],
          const [0, .58, 1],
        ),
    );

    if (pulse > 0 && pulse < 1) {
      final wave = Curves.easeOutCubic.transform(pulse);
      canvas.drawCircle(
        center,
        58 + 39 * wave,
        _line(light.withValues(alpha: .46 * (1 - pulse)), 1.8 - pulse),
      );
      // Short, staggered rays leave the ring just as the pen lifts.
      for (var i = 0; i < 18; i++) {
        final age = _unit((pulse - (i % 3) * .052) / .85);
        final a = math.pi * (i / 9 - .202);
        final axis = Offset(math.cos(a), math.sin(a));
        final fade = math.sin(math.pi * age);
        final reach = 59 + (i.isEven ? 35 : 25) * Curves.easeOut.transform(age);
        final tail = (i.isEven ? 10 : 5) * fade;
        canvas.drawLine(
          center + axis * (reach - tail),
          center + axis * reach,
          _line(light.withValues(alpha: .86 * fade), i.isEven ? 2 : 1.4),
        );
      }
    }

    canvas.save();
    canvas.translate(100, 100);
    canvas.scale(radius / 57);
    const c = Offset.zero;
    final rim = _line(accent, 5.2 - 3.8 * fill);
    canvas.drawCircle(c, 57, rim);
    if (fill > 0) {
      canvas.drawCircle(
        c,
        56,
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(-33, -50),
            const Offset(28, 54),
            [
              Color.lerp(accent, Colors.white, .52)!.withValues(alpha: fill),
              accent.withValues(alpha: fill),
              shade.withValues(alpha: fill),
            ],
            const [0, .51, 1],
          ),
      );
      canvas.drawCircle(
        c,
        55.5,
        _line(light.withValues(alpha: .67 * fill), 1.5),
      );
      canvas.drawCircle(
        c,
        63,
        _line(accent.withValues(alpha: .24 * fill), 1.2),
      );
    }

    if (trace > 0) {
      final tick = Path()
        ..moveTo(-26, 0)
        ..lineTo(-7.5, 18.5)
        ..lineTo(28, -20);
      final metric = tick.computeMetrics().first;
      final stroke = metric.extractPath(0, metric.length * trace);
      canvas.drawPath(
        stroke.shift(const Offset(0, 1.4)),
        _line(light.withValues(alpha: .55), 8.4),
      );
      canvas.drawPath(stroke, _line(ink, 8.4));
    }
    if (t > .43 && t < .94) {
      final u = (t - .43) / .51;
      final x = -92 + 184 * u;
      canvas.drawCircle(
        c,
        56,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(x - 26, -9),
            Offset(x + 26, 9),
            [
              Colors.white.withValues(alpha: 0),
              Colors.white.withValues(alpha: .23),
              Colors.white.withValues(alpha: 0),
            ],
            const [0, .5, 1],
          ),
      );
    }
    canvas.restore();
  }
}
