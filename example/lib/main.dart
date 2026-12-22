import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:prism_face_auth/prism_face_auth.dart';

void main() => runApp(const NawaDemo());

const _blue = Color(0xFF5344E8);
const _ink = Color(0xFF161839);
const _navy = Color(0xFF101452);

class NawaDemo extends StatelessWidget {
  const NawaDemo({super.key}) : authenticate = null, onCancel = null;

  /// Replace NawaDemo() in main with this constructor to use your own verifier.
  const NawaDemo.connected({
    super.key,
    required Future<bool> Function() this.authenticate,
    this.onCancel,
  });

  final Future<bool> Function()? authenticate;
  final FutureOr<void> Function()? onCancel;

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
    home: _Login(
      key: ValueKey(authenticate == null),
      authenticate: authenticate,
      onCancel: onCancel,
    ),
  );
}

class _Login extends StatefulWidget {
  const _Login({super.key, required this.authenticate, required this.onCancel});
  final Future<bool> Function()? authenticate;
  final FutureOr<void> Function()? onCancel;
  @override
  State<_Login> createState() => _LoginState();
}

class _LoginState extends State<_Login> with SingleTickerProviderStateMixin {
  final form = GlobalKey<FormState>();
  late final transition = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1640),
  );
  bool obscure = true, reject = false, busy = false;

  bool get preview => widget.authenticate == null;

  void _demoLogin() {
    if (preview && form.currentState!.validate()) _welcomeUser();
  }

  Future<void> _welcomeUser() async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    setState(() => busy = true);
    form.currentState?.reset();
    await transition.forward();
    if (mounted) setState(() => busy = false);
  }

  @override
  void dispose() {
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
                  if (value < .28)
                    IgnorePointer(
                      ignoring: busy,
                      child: Opacity(opacity: 1 - value / .28, child: child),
                    ),
                  if (value > .62) _welcome((value - .62) / .38),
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
          scale: Curves.easeOutBack.transform(t.clamp(0.0, 1.0)),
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
              onPressed: busy ? null : () => transition.reverse(),
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: const Text('Log out'),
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
                    child: Form(
                      key: form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (preview) ...[
                            TextFormField(
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              decoration: _field(
                                'Sample email',
                                Icons.mail_outline_rounded,
                              ),
                              validator: (v) => (v ?? '').contains('@')
                                  ? null
                                  : 'Enter a sample email',
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              obscureText: obscure,
                              enableSuggestions: false,
                              autocorrect: false,
                              onFieldSubmitted: (_) => _demoLogin(),
                              validator: (v) => (v ?? '').isEmpty
                                  ? 'Enter a sample password'
                                  : null,
                              decoration:
                                  _field(
                                    'Sample password',
                                    Icons.lock_outline_rounded,
                                  ).copyWith(
                                    suffixIcon: IconButton(
                                      tooltip: obscure
                                          ? 'Show password'
                                          : 'Hide password',
                                      onPressed: () =>
                                          setState(() => obscure = !obscure),
                                      icon: Icon(
                                        obscure
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        size: 20,
                                        color: const Color(0xFF76788F),
                                      ),
                                    ),
                                  ),
                            ),
                            const SizedBox(height: 24),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF7051FA),
                                    Color(0xFF403EE1),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(15),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x335344E8),
                                    blurRadius: 18,
                                    offset: Offset(0, 7),
                                  ),
                                ],
                              ),
                              child: TextButton(
                                onPressed: _demoLogin,
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(0, 55),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                ),
                                child: const Text(
                                  'Demo login',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 13),
                          ],
                          PrismFaceButton(
                            authenticate:
                                widget.authenticate ?? () async => !reject,
                            onCancel: widget.onCancel,
                            onVerified: _welcomeUser,
                            minimumScan: const Duration(milliseconds: 2900),
                            style: OutlinedButton.styleFrom(
                              textStyle: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                              foregroundColor: _ink,
                              minimumSize: const Size(0, 55),
                              side: const BorderSide(color: Color(0xFFD8D9EB)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                            icon: const PrismFaceIcon(color: _blue),
                            label: preview
                                ? 'Preview face animation'
                                : 'Unlock Nawa',
                          ),
                          if (preview) ...[
                            const SizedBox(height: 28),
                            const Row(
                              children: [
                                Expanded(
                                  child: Divider(color: Color(0xFFE7E7F1)),
                                ),
                                Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 14),
                                  child: Text(
                                    'Demo mode',
                                    style: TextStyle(
                                      color: Color(0xFF686B83),
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Divider(color: Color(0xFFE7E7F1)),
                                ),
                              ],
                            ),
                            SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              title: const Text(
                                'Simulate a failed scan',
                                style: TextStyle(fontSize: 14, color: _ink),
                              ),
                              value: reject,
                              onChanged: (value) =>
                                  setState(() => reject = value),
                            ),
                            const Text(
                              'Simulation only. Use sample details. No identity check.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.5,
                                color: Color(0xFF676A84),
                              ),
                            ),
                          ],
                        ],
                      ),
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

  InputDecoration _field(String label, IconData icon) => InputDecoration(
    hintText: label,
    hintStyle: const TextStyle(color: Color(0xFF76788F), fontSize: 15),
    prefixIcon: Icon(icon, color: _blue, size: 21),
    prefixIconConstraints: const BoxConstraints(minWidth: 52),
    filled: true,
    fillColor: const Color(0xFFFAFAFE),
    enabledBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: Color(0xFFE5E5F1)),
      borderRadius: BorderRadius.circular(15),
    ),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
  );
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
    final t = Curves.easeInOutCubic.transform((progress / .87).clamp(0.0, 1.0));
    if (t >= 1) return;
    for (var layer = 0; layer < palette.length; layer++) {
      Offset sample(double f, double band) {
        final y =
            height *
            (.248 +
                band * .068 +
                (.15 - band * .012) * math.cos(3.85 * f - .69 - band * .14));
        final angle =
            f * math.pi * (1 + 3 * t) + band * .08 + t * math.pi * 2.4;
        final r = (1 - f) * h * .8 * (1 - t * t) + (band - 2.5) * 18 * (1 - t);
        final point = Offset(w * f, y);
        final destination = Offset(
          w * .5 + math.sin(angle) * r,
          h * .5 + math.cos(angle) * r,
        );
        return Offset.lerp(point, destination, t)!;
      }

      final path = Path()
        ..addPolygon([
          for (var i = 0; i <= 150; i++) sample(i / 150, layer.toDouble()),
          for (var i = 150; i >= 0; i--) sample(i / 150, layer + 1.045),
        ], true);
      final paint = Paint()
        ..shader = LinearGradient(
          colors: palette[layer].map(Color.new).toList(),
        ).createShader(bounds);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_Waves oldDelegate) => progress != oldDelegate.progress;
}
