part of '../prism_face_auth.dart';

double _unit(double x) => x.clamp(0.0, 1.0).toDouble();
double _smooth(double x) {
  final t = _unit(x);
  return t * t * (3 - 2 * t);
}

// MediaPipe canonical OBJ. Parse once, sharing the geometry across dialogs.
class _Mesh {
  _Mesh(this.vertices, this.edges);
  final List<(double, double, double)> vertices;
  final List<(int, int)> edges;

  static final shared = _load();
  static Future<_Mesh> _load() async {
    final raw = await rootBundle.loadString(
      'packages/prism_face_auth/third_party/mediapipe/canonical_face_model.obj',
    );
    final vertices = <(double, double, double)>[];
    final edges = <(int, int)>{};
    for (final line in raw.split('\n')) {
      final fields = line.trim().split(' ');
      if (fields.first == 'v') {
        vertices.add((
          double.parse(fields[1]),
          double.parse(fields[2]),
          double.parse(fields[3]),
        ));
      } else if (fields.first == 'f') {
        final ids = fields
            .skip(1)
            .map((e) => int.parse(e.split('/').first) - 1)
            .toList();
        for (var index = 0; index < 3; index++) {
          final a = ids[index], b = ids[(index + 1) % 3];
          edges.add(a < b ? (a, b) : (b, a));
        }
      }
    }
    return _Mesh(vertices, edges.toList(growable: false));
  }
}

class _FacePainter extends CustomPainter {
  _FacePainter(
    this.clock,
    this.phase,
    this.accent,
    this.error,
    this.reduced,
    this.mesh,
    this.lastScanTime,
  ) : super(repaint: clock);

  final AnimationController clock;
  final PrismPhase phase;
  final Color accent, error;
  final bool reduced;
  final _Mesh? mesh;
  final double lastScanTime;
  static const _center = Offset(100, 100);

  Paint _line(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 200;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    canvas.translate(-100, -100);
    final t = clock.value;
    final scanning = phase == PrismPhase.scanning;
    final processing = phase == PrismPhase.processing;
    final failed = phase == PrismPhase.failure;
    if (phase == PrismPhase.success) {
      _drawSeal(canvas, t);
      return;
    }
    final collapse = scanning
        ? 0.0
        : processing
        ? _smooth((t - .06) / .79)
        : 1.0;
    final color = failed ? Color.lerp(accent, error, _smooth(t * 3))! : accent;
    final time = reduced
        ? 2.2
        : processing
        ? lastScanTime
        : (clock.lastElapsedDuration?.inMicroseconds ?? 0) / 1e6;
    final intro = mesh == null ? 0.0 : _smooth((time - .34) / .46);
    final radius = 86 - 29 * collapse;
    final corner = 27 + 30 * collapse;
    final rect = Rect.fromCircle(center: _center, radius: radius);

    canvas.drawCircle(
      _center,
      98,
      Paint()
        ..shader = ui.Gradient.radial(_center, 98, [
          color.withValues(alpha: .115),
          color.withValues(alpha: 0),
        ]),
    );

    if (collapse < 1) {
      final extension = 12 + 18 * collapse;
      final path = Path()
        ..moveTo(rect.left, rect.top + corner + extension)
        ..lineTo(rect.left, rect.top + corner)
        ..arcToPoint(
          Offset(rect.left + corner, rect.top),
          radius: Radius.circular(corner),
        )
        ..lineTo(rect.left + corner + extension, rect.top);
      canvas.save();
      for (var i = 0; i < 4; i++) {
        canvas.drawPath(
          path,
          _line(
            color.withValues(alpha: 1 - _smooth((collapse - .75) * 4)),
            2.6 + collapse * 2,
          ),
        );
        canvas.translate(100, 100);
        canvas.rotate(math.pi / 2);
        canvas.translate(-100, -100);
      }
      canvas.restore();
    }
    if (collapse > .64) {
      canvas.drawCircle(
        _center,
        radius,
        _line(color.withValues(alpha: _smooth((collapse - .64) / .36)), 5.2),
      );
    }

    if (intro < 1 && (scanning || processing)) {
      final smile = Path()
        ..moveTo(77, 70)
        ..lineTo(77, 82)
        ..moveTo(123, 70)
        ..lineTo(123, 82)
        ..moveTo(101, 70)
        ..lineTo(101, 104)
        ..quadraticBezierTo(101, 114, 89, 111)
        ..moveTo(73, 129)
        ..quadraticBezierTo(100, 152, 127, 129);
      canvas.drawPath(
        smile,
        _line(color.withValues(alpha: (1 - intro) * (1 - collapse)), 3),
      );
    }

    if (intro > 0 && (scanning || processing && t < 1)) {
      final yaw = .54 * math.sin((time - .7) * 3.8) * intro;
      canvas.save();
      canvas.translate(100, 100);
      canvas.scale(.82 + .18 * intro);
      canvas.translate(-100, -100);
      _drawFace(
        canvas,
        yaw,
        math.sin((time - .8) * 3),
        intro,
        processing ? t : 0,
      );
      canvas.restore();
    }
    if (processing && t > 0 && t < 1) {
      final spark = math.sin(math.pi * t);
      for (var i = 0; i < 2; i++) {
        final end = i * math.pi + 3.9 * _smooth(t);
        final length = 1.7 * spark;
        final r = 57 + 8 * (1 - collapse);
        canvas.drawArc(
          Rect.fromCircle(center: _center, radius: r),
          end - length,
          length,
          false,
          _line(accent.withValues(alpha: .84 * spark), 2.7),
        );
        canvas.drawCircle(
          _center + Offset.fromDirection(end, r),
          2.6 * spark,
          Paint()..color = Colors.white,
        );
      }
    }
    if (failed) {
      final pen = _line(color, 6);
      for (final side in [-1, 1]) {
        final start = Offset(100 + side * 21.0, 79);
        final end = Offset(100 - side * 21.0, 121);
        final progress = _smooth(t * 2 - (side == 1 ? 1 : 0));
        if (progress > 0) {
          canvas.drawLine(start, Offset.lerp(start, end, progress)!, pen);
        }
      }
    }
  }

  void _drawFace(
    Canvas canvas,
    double yaw,
    double sweep,
    double alpha,
    double gather,
  ) {
    final c = math.cos(yaw), s = math.sin(yaw);
    final model = mesh!;
    final points = [
      for (final (x, y, z) in model.vertices)
        Offset(
          100 + 8.35 * (x * c + (z - 2.6) * s),
          100 - 8.8 * (y + .57) + .48 * (z - 3) * math.sin(yaw * 2),
        ),
    ];
    final pale = Color.lerp(accent, Colors.white, .69)!;
    // Move each vertex from the last visible head pose to the rim. The
    // cheekbones arrive first and the central features follow a beat later.
    if (gather > 0) {
      final streaks = List.generate(5, (_) => Path());
      final particles = List.generate(5, (_) => <Offset>[]);
      for (var i = 0; i < points.length; i++) {
        final from = points[i] - _center;
        final delay = .23 * (1 - _unit(from.distance / 80)) + (i % 7) * .012;
        final progress = _unit((gather - delay) / .70);
        if (progress == 0) continue;
        final angle = from.direction;
        final radius = from.distance;
        Offset position(double u) {
          final p = _smooth(u);
          final arc = .84 * p + .22 * math.sin(math.pi * p);
          final r = radius + (57 - radius) * p - 9 * math.sin(p * math.pi);
          return _center + Offset.fromDirection(angle + arc, r);
        }

        final front = position(progress);
        final trail = position(progress - .055);
        final bucket = i % 5;
        particles[bucket].add(front);
        streaks[bucket]
          ..moveTo(trail.dx, trail.dy)
          ..lineTo(front.dx, front.dy);
      }
      final visible =
          alpha * _smooth(gather / .24) * (1 - _smooth((gather - .73) / .27));
      for (var i = 0; i < particles.length; i++) {
        final tint = Color.lerp(accent, Colors.white, .2 * i)!;
        canvas.drawPath(
          streaks[i],
          _line(tint.withValues(alpha: visible * .34), .75),
        );
        canvas.drawPoints(
          ui.PointMode.points,
          particles[i],
          _line(tint.withValues(alpha: visible * .86), 1.0 + i * .32),
        );
      }
      alpha *= 1 - _smooth(gather / .48);
      if (alpha <= 0) return;
    }
    final paths = List.generate(8, (_) => Path());
    final dots = List.generate(8, (_) => <Offset>[]);
    int intensity(int i) {
      final distance = (points[i].dy - 100) / 80 - sweep;
      final depth = (model.vertices[i].$3 + 2.5) / 10;
      return (_unit(
                .14 + .35 * depth + .58 * math.exp(-distance * distance * 56),
              ) *
              7)
          .round();
    }

    final levels = List.generate(points.length, intensity, growable: false);
    for (var i = 0; i < points.length; i++) {
      dots[levels[i]].add(points[i]);
    }
    for (final (a, b) in model.edges) {
      paths[(levels[a] + levels[b]) ~/ 2]
        ..moveTo(points[a].dx, points[a].dy)
        ..lineTo(points[b].dx, points[b].dy);
    }
    for (var i = 0; i < paths.length; i++) {
      final power = i / 7;
      final color = Color.lerp(accent, pale, power)!;
      canvas.drawPath(
        paths[i],
        _line(color.withValues(alpha: alpha * (.16 + power * .66)), .64),
      );
      canvas.drawPoints(
        ui.PointMode.points,
        dots[i],
        _line(
          pale.withValues(alpha: alpha * (.23 + power * .77)),
          .85 + power * 1.35,
        ),
      );
    }

    final features = Path();
    for (final contour in const [
      [33, 160, 158, 133, 153, 144, 33],
      [362, 385, 387, 263, 373, 380, 362],
      [70, 63, 105, 66, 107],
      [336, 296, 334, 293, 300],
      [168, 6, 197, 195, 5, 4, 1, 2, 98],
      [61, 40, 37, 0, 267, 270, 291, 321, 314, 17, 84, 91, 61],
      [78, 81, 13, 311, 308],
    ]) {
      features.addPolygon([for (final i in contour) points[i]], false);
    }
    for (final (a, b) in const [(33, 133), (362, 263)]) {
      canvas.drawCircle(
        (points[a] + points[b]) / 2,
        2.45,
        Paint()..color = pale.withValues(alpha: alpha),
      );
    }
    canvas.drawPath(features, _line(pale.withValues(alpha: alpha * .94), 1.35));
  }

  @override
  bool shouldRepaint(_FacePainter old) =>
      lastScanTime != old.lastScanTime ||
      mesh != old.mesh ||
      phase != old.phase ||
      accent != old.accent ||
      error != old.error ||
      reduced != old.reduced ||
      clock != old.clock;
}

class _IconPainter extends CustomPainter {
  const _IconPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.shortestSide / 24);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round;
    final corner = Path()
      ..moveTo(2, 8)
      ..lineTo(2, 6)
      ..quadraticBezierTo(2, 2, 6, 2)
      ..lineTo(8, 2);
    for (var i = 0; i < 4; i++) {
      canvas.drawPath(corner, line);
      canvas.translate(24, 0);
      canvas.rotate(math.pi / 2);
    }
    canvas.drawPath(
      Path()
        ..moveTo(7.5, 8)
        ..lineTo(7.5, 10)
        ..moveTo(16.5, 8)
        ..lineTo(16.5, 10)
        ..moveTo(12, 8)
        ..lineTo(12, 13)
        ..lineTo(11, 13)
        ..moveTo(8, 16)
        ..quadraticBezierTo(12, 19, 16, 16),
      line,
    );
  }

  @override
  bool shouldRepaint(_IconPainter oldDelegate) => oldDelegate.color != color;
}
