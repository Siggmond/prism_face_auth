import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:prism_face_auth/prism_face_auth.dart';

void main() => runApp(const NawaDemo());

const _blue = Color(0xFF5344E8);
const _ink = Color(0xFF161839);
const _navy = Color(0xFF101452);

class NawaDemo extends StatelessWidget {
  const NawaDemo({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Nawa',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: _blue,
      ).copyWith(primary: _blue),
      fontFamily: 'Inter',
      scaffoldBackgroundColor: _navy,
    ),
    home: const _Login(),
  );
}

class _Login extends StatefulWidget {
  const _Login();
  @override
  State<_Login> createState() => _LoginState();
}

class _LoginState extends State<_Login>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final transition = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1340),
  );
  String? message;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      transition.reset();
      setState(() => busy = false);
    }
  }

  void _failed(FaceIdFailure failure) {
    if (!mounted) return;
    setState(
      () => message = switch (failure) {
        FaceIdFailure.notEnrolled =>
          'Set up Face ID in iPhone Settings, then try again.',
        FaceIdFailure.unsupported => 'An iPhone with Face ID is required.',
        FaceIdFailure.lockedOut =>
          'Face ID is locked. Unlock your iPhone and try again.',
        FaceIdFailure.cancelled => 'Face ID cancelled. Nawa is locked.',
        FaceIdFailure.rejected => 'Face not recognized. Try again.',
        FaceIdFailure.configuration =>
          'Face ID setup is incomplete in this app.',
        FaceIdFailure.busy => 'A Face ID check is already in progress.',
        FaceIdFailure.unavailable =>
          'Face ID unavailable. Check Face ID access in Settings.',
      },
    );
  }

  Future<void> _welcomeUser() async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    setState(() => busy = true);
    message = null;
    if (MediaQuery.disableAnimationsOf(context)) {
      transition.value = 1;
    } else {
      await transition.forward();
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    transition.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 470),
          child: AnimatedBuilder(
            animation: transition,
            builder: (context, child) {
              final value = transition.value;
              return Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(painter: _Waves(value)),
                  if (value < .12)
                    IgnorePointer(
                      ignoring: busy,
                      child: Opacity(opacity: 1 - value / .12, child: child),
                    ),
                  if (value > 0 && value < .88)
                    IgnorePointer(
                      child: CustomPaint(
                        painter: _Ribbon(value, MediaQuery.paddingOf(context)),
                      ),
                    ),
                  if (value > .67) _welcome((value - .67) / .33),
                ],
              );
            },
            child: _form(),
          ),
        ),
      ),
    );
  }

  Widget _welcome(double t) => Opacity(
    opacity: t.clamp(0.0, 1.0),
    child: Stack(
      alignment: Alignment.center,
      children: [
        Transform.scale(
          scale: .64 + .36 * Curves.easeOutBack.transform(t.clamp(0.0, 1.0)),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Mark(size: 112),
              SizedBox(height: 20),
              Text(
                'Nawa',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -1.2,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          bottom: 36,
          child: SafeArea(
            child: TextButton(
              onPressed: busy ? null : transition.reset,
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: const Text('Lock Nawa'),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _form() {
    return LayoutBuilder(
      builder: (context, box) {
        final head = (box.maxHeight * .41).clamp(258.0, 380.0);
        return SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(
                height: head,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 26),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SafeArea(
                        bottom: false,
                        child: const Padding(
                          padding: EdgeInsets.only(top: 22),
                          child: Row(
                            children: [
                              _Mark(size: 29),
                              SizedBox(width: 8),
                              Text(
                                'Nawa',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -.7,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Spacer(),
                      const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Welcome back',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 35,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -1.6,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Pick up right where you left off.',
                        style: TextStyle(
                          color: Color(0xFFCDCEF3),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 28),
                    ],
                  ),
                ),
              ),
              ClipPath(
                clipper: _Sheet(),
                child: Container(
                  constraints: BoxConstraints(
                    minHeight: math.max(0, box.maxHeight - head),
                  ),
                  padding: const EdgeInsets.fromLTRB(26, 50, 26, 24),
                  color: Colors.white,
                  child: SafeArea(
                    top: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(
                          child: PrismFaceIcon(size: 66, color: _blue),
                        ),
                        const SizedBox(height: 22),
                        const Text(
                          'Unlock Nawa',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 25,
                            color: _ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Use the Face ID you set up on this iPhone.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.5,
                            color: Color(0xFF555971),
                          ),
                        ),
                        const SizedBox(height: 30),
                        PrismFaceButton(
                          reason: 'Unlock Nawa with Face ID',
                          onVerified: _welcomeUser,
                          onFailure: _failed,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: _blue,
                            minimumSize: const Size(0, 56),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                        if (message != null) ...[
                          const SizedBox(height: 18),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              message!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: _ink, height: 1.5),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Sheet extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, 24)
    ..cubicTo(size.width * .45, 24, size.width * .65, 0, size.width, 0)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();
  @override
  bool shouldReclip(_Sheet oldClipper) => false;
}

class _Mark extends StatelessWidget {
  const _Mark({required this.size});
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _MarkPainter()),
  );
}

class _MarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    canvas.clipPath(Path()..addOval(const Rect.fromLTWH(0, 0, 100, 100)));
    canvas.drawPath(
      Path()
        ..moveTo(0, 61)
        ..cubicTo(43, 62, 44, 20, 100, 22)
        ..lineTo(100, 0)
        ..lineTo(0, 0)
        ..close(),
      Paint()..color = Colors.white,
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 72)
        ..cubicTo(47, 74, 56, 28, 100, 34)
        ..lineTo(100, 100)
        ..lineTo(0, 100)
        ..close(),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF66F5FF), Color(0xFFDB98FF)],
        ).createShader(const Rect.fromLTWH(0, 30, 100, 70)),
    );
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => false;
}

class _Waves extends CustomPainter {
  const _Waves(this.progress);
  final double progress;
  static const palette = [
    [0xFF2527A1, 0xFF4245EC],
    [0xFF353DE3, 0xFF6174FF],
    [0xFF655AFF, 0xFF44DDFD],
    [0xFF6556EF, 0xFF9592FF],
    [0xFFA855F7, 0xFFEC89F6],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final height = (h * .41).clamp(258.0, 380.0);
    final bounds = Offset.zero & size;
    canvas.clipRect(bounds);
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0A103E), Color(0xFF171F82), Color(0xFF090D3E)],
        ).createShader(bounds),
    );
    // The header stays still while the login form fades.
    if (progress >= .12) return;
    final opacity = 1 - progress / .12;
    for (var layer = 0; layer < palette.length; layer++) {
      Offset sample(double f, double band) {
        final y =
            height *
            (.248 +
                band * .068 +
                (.15 - band * .012) * math.cos(3.85 * f - .69 - band * .14));
        return Offset(w * f, y);
      }

      final path = Path()
        ..addPolygon([
          for (var i = 0; i <= 150; i++) sample(i / 150, layer.toDouble()),
          for (var i = 150; i >= 0; i--) sample(i / 150, layer + 1.045),
        ], true);
      final paint = Paint()
        ..shader = LinearGradient(
          colors: palette[layer]
              .map((c) => Color(c).withValues(alpha: opacity))
              .toList(),
        ).createShader(bounds);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_Waves oldDelegate) => progress != oldDelegate.progress;
}

// The ribbon starts under the checkmark, curls around it and feeds into
// the lower half of the Nawa mark. Coordinates are relative to the badge.
class _Ribbon extends CustomPainter {
  const _Ribbon(this.progress, this.insets);
  final double progress;
  final EdgeInsets insets;

  static const colors = [
    Color(0xff4140e1),
    Color(0xff607aff),
    Color(0xff51e8fc),
    Color(0xffa190ff),
    Color(0xffe991ff),
  ];

  double ease(double t) => Curves.easeInOutCubic.transform(t.clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size size) {
    // The dialog is centered inside SafeArea. Start there, then settle
    // on the logo's centerline once the check has shrunk away.
    final shift = Offset(
      (insets.left - insets.right) / 2,
      (insets.top - insets.bottom) / 2,
    );
    final center =
        size.center(Offset.zero) -
        const Offset(0, 39) +
        shift * (1 - ease((progress - .19) / .4));
    final scale = math.min(size.width / 390, size.height / 640);
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);
    final t = ((progress - .045) / .82).clamp(0.0, 1.0);
    final head = Curves.easeInOut.transform((t / .88).clamp(0.0, 1.0));
    final tail = Curves.easeInOut.transform(((t - .23) / .77).clamp(0.0, 1.0));
    final track = Path()
      ..moveTo(0, 0)
      ..cubicTo(-44, -10, -150, -71, -132, -162)
      ..cubicTo(-106, -292, 126, -226, 149, -28)
      ..cubicTo(173, 179, -82, 198, -109, 70)
      ..cubicTo(-125, -12, -26, -67, 38, -29)
      ..cubicTo(81, 2, 20, 38, -29, 26)
      ..cubicTo(-8, 25, 12, 5, 30, 2);
    final metric = track.computeMetrics().first;
    if (head > tail) {
      const count = 112;
      final edges = List.generate(colors.length + 1, (_) => <Offset>[]);
      for (var i = 0; i <= count; i++) {
        final u = i / count;
        final f = tail + (head - tail) * u;
        final tangent = metric.getTangentForOffset(metric.length * f)!;
        final normal = Offset(-tangent.vector.dy, tangent.vector.dx);
        final taper = math.pow(math.sin(math.pi * u).abs(), .62).toDouble();
        final twist = .62 + .38 * math.cos(12 * f - 4 * t);
        final width = 84 * taper * twist * math.min(1.0, (head - tail) * 5);
        for (var j = 0; j < edges.length; j++) {
          edges[j].add(tangent.position + normal * (width * (j / 5 - .5)));
        }
      }
      for (var i = 0; i < colors.length; i++) {
        final strip = Path()
          ..addPolygon([...edges[i], ...edges[i + 1].reversed], true);
        final paint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(colors[i], Colors.white, .32)!,
              colors[i],
              Color.lerp(colors[i], const Color(0xff4632b8), .48)!,
            ],
          ).createShader(const Rect.fromLTRB(-165, -220, 150, 146));
        canvas.drawPath(strip, paint);
        canvas.drawPath(
          strip,
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = .6,
        );
      }
    }
    final badge = 1 - ease((t - .09) / .34);
    if (badge > 0) {
      canvas.scale(badge * (194 / 200) / scale);
      canvas.drawCircle(
        Offset.zero,
        56,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xffb4ffcd), Color(0xff62fa96), Color(0xff3db27a)],
          ).createShader(const Rect.fromLTRB(-41, -51, 45, 50)),
      );
      canvas.drawPath(
        Path()
          ..moveTo(-26, 0)
          ..lineTo(-7.5, 18.5)
          ..lineTo(28, -20),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 8.4
          ..color = const Color(0xff08172b),
      );
    }
  }

  @override
  bool shouldRepaint(_Ribbon oldDelegate) =>
      progress != oldDelegate.progress || insets != oldDelegate.insets;
}
