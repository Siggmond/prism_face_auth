import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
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
          colorScheme:
              ColorScheme.fromSeed(seedColor: _blue).copyWith(primary: _blue),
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

class _LoginState extends State<_Login> with SingleTickerProviderStateMixin {
  late final AppLifecycleListener _listener;
  bool _backgrounded = false;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(onPause: () {
      _backgrounded = true;
      transition.reset();
    });
  }

  late final transition = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1640));
  bool busy = false;
  String? message;

  String _error(PrismAuthError code) => switch (code) {
        PrismAuthError.notEnrolled =>
          'Set up biometrics in your phone settings, then try again.',
        PrismAuthError.unavailable =>
          'No supported biometric sensor on this device.',
        PrismAuthError.lockedOut =>
          'Biometrics are locked. Unlock your phone before trying again.',
        PrismAuthError.inProgress => 'Verification is already in progress.',
        _ => 'Biometric verification unavailable. Check your device settings.',
      };

  Future<void> _unlock() async {
    if (busy) return;
    setState(() {
      busy = true;
      message = null;
      _backgrounded = false;
    });
    PrismAuthError? fault;
    try {
      final verified = await PrismFaceAuth.showBiometrics(
        context,
        localizedReason: 'Verify your identity to unlock Nawa',
        onError: (code) => fault = code,
      );
      if (!mounted ||
          _backgrounded ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      if (verified) {
        await transition.forward().orCancel;
      } else {
        message = fault == null ? 'Nawa is still locked.' : _error(fault!);
      }
    } on TickerCanceled {
      // The phone went to the background while the welcome screen opened.
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    _listener.dispose();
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
            return Stack(fit: StackFit.expand, children: [
              CustomPaint(painter: _Waves(value)),
              if (value < .28)
                IgnorePointer(
                    ignoring: busy,
                    child: Opacity(
                      opacity: 1 - value / .28,
                      child: child,
                    )),
              if (value > .62) _welcome((value - .62) / .38),
            ]);
          },
          child: _form()),
    )));
  }

  Widget _welcome(double t) => Opacity(
      opacity: t.clamp(0.0, 1.0),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.scale(
              scale: Curves.easeOutBack.transform(t.clamp(0.0, 1.0)),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Mark(size: 112),
                  SizedBox(height: 20),
                  Text('Nawa',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -1.2)),
                ],
              )),
          Positioned(
              bottom: 36,
              child: SafeArea(
                  child: TextButton(
                onPressed: busy ? null : () => transition.reverse(),
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: const Text('Lock Nawa'),
              ))),
        ],
      ));

  Widget _form() {
    return LayoutBuilder(builder: (context, box) {
      final head = (box.maxHeight * .41).clamp(258.0, 380.0);
      return SingleChildScrollView(
          child: Column(children: [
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
                          child: Row(children: [
                            _Mark(size: 29),
                            SizedBox(width: 8),
                            Text('Nawa',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -.7)),
                          ]),
                        )),
                    const Spacer(),
                    const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Welcome back',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 35,
                                fontWeight: FontWeight.w500,
                                letterSpacing: -1.6))),
                    const SizedBox(height: 5),
                    const Text(
                        kIsWeb
                            ? 'Animation preview'
                            : 'Verify your identity to continue.',
                        style:
                            TextStyle(color: Color(0xFFCDCEF3), fontSize: 14)),
                    const SizedBox(height: 28),
                  ]),
            )),
        ClipPath(
            clipper: _Sheet(),
            child: Container(
              constraints:
                  BoxConstraints(minHeight: math.max(0, box.maxHeight - head)),
              padding: const EdgeInsets.fromLTRB(26, 50, 26, 24),
              color: Colors.white,
              child: SafeArea(
                  top: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (kIsWeb) ...[
                        const Center(
                            child: PrismFaceIndicator(
                          phase: PrismPhase.scanning,
                          accent: _blue,
                          size: 156,
                        )),
                        const SizedBox(height: 16),
                        const Text(
                            'Preview only. Run Nawa on Android or iOS to use device biometrics.',
                            textAlign: TextAlign.center),
                      ] else ...[
                        const Icon(Icons.lock_outline_rounded,
                            color: _blue, size: 42),
                        const SizedBox(height: 18),
                        const Text('Nawa is locked',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w600,
                                color: _ink)),
                        const SizedBox(height: 12),
                        const Text(
                            'Use the face or fingerprint registered on this phone.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: Color(0xFF555878), height: 1.5)),
                        const SizedBox(height: 30),
                        FilledButton.icon(
                          onPressed: busy ? null : _unlock,
                          style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 56),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16))),
                          icon: const PrismFaceIcon(color: Colors.white),
                          label: const Text('Unlock with biometrics'),
                        ),
                        if (message != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 20),
                            child: Semantics(
                                liveRegion: true,
                                child: Text(message!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: _ink))),
                          ),
                      ]
                    ],
                  )),
            )),
      ]));
    });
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
      dimension: size, child: CustomPaint(painter: _MarkPainter()));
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
        Paint()..color = Colors.white);
    canvas.drawPath(
        Path()
          ..moveTo(0, 72)
          ..cubicTo(47, 74, 56, 28, 100, 34)
          ..lineTo(100, 100)
          ..lineTo(0, 100)
          ..close(),
        Paint()
          ..shader = const LinearGradient(
                  colors: [Color(0xFF66F5FF), Color(0xFFDB98FF)])
              .createShader(const Rect.fromLTWH(0, 30, 100, 70)));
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
              colors: [
                Color(0xFF0A103E),
                Color(0xFF171F82),
                Color(0xFF090D3E)
              ]).createShader(bounds));
    final t = Curves.easeInOutCubic.transform((progress / .87).clamp(0.0, 1.0));
    if (t >= 1) return;
    for (var layer = 0; layer < palette.length; layer++) {
      Offset sample(double f, double band) {
        final y = height *
            (.248 +
                band * .068 +
                (.15 - band * .012) * math.cos(3.85 * f - .69 - band * .14));
        final angle =
            f * math.pi * (1 + 3 * t) + band * .08 + t * math.pi * 2.4;
        final r = (1 - f) * h * .8 * (1 - t * t) + (band - 2.5) * 18 * (1 - t);
        final point = Offset(w * f, y);
        final destination =
            Offset(w * .5 + math.sin(angle) * r, h * .5 + math.cos(angle) * r);
        return Offset.lerp(point, destination, t)!;
      }

      final path = Path()
        ..addPolygon([
          for (var i = 0; i <= 150; i++) sample(i / 150, layer.toDouble()),
          for (var i = 150; i >= 0; i--) sample(i / 150, layer + 1.045),
        ], true);
      final paint = Paint()
        ..shader =
            LinearGradient(colors: palette[layer].map(Color.new).toList())
                .createShader(bounds);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_Waves oldDelegate) => progress != oldDelegate.progress;
}
