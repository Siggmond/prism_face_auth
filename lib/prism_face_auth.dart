import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/error_codes.dart' as codes;
import 'package:local_auth/local_auth.dart';

part 'src/face_painter.dart';

/// Failures reported by the device or the platform integration.
enum PrismAuthError { unavailable, inProgress, notEnrolled, lockedOut, unknown }

/// Text displayed by [PrismFaceAuth]. Override these strings to localize it.
class PrismLabels {
  const PrismLabels({
    this.scanning = 'Scanning',
    this.processing = 'Processing',
    this.success = 'Unlocked',
    this.failure = 'Not recognized',
    this.cancel = 'Cancel',
  });

  final String scanning, processing, success, failure, cancel;
}

/// The visible phases of a [PrismFaceIndicator].
enum PrismPhase { scanning, processing, success, failure }

/// A modal UI for an app-provided authentication operation.
///
/// This does not capture biometric data. Only [authenticate] verifies the user.
abstract final class PrismFaceAuth {
  static bool _inProgress = false;

  /// Presents the system biometric prompt on iOS and Android.
  ///
  /// The OS selects the enrolled biometric. Device PINs, patterns and
  /// passcodes are excluded. Only a positive OS result can unlock.
  /// [onError] receives setup, lockout or platform errors for the host UI.
  static Future<bool> showBiometrics(
    BuildContext context, {
    required String localizedReason,
    ValueChanged<PrismAuthError>? onError,
    PrismLabels labels = const PrismLabels(failure: 'Not verified'),
    Color accent = const Color(0xFF62FA96),
    Color background = const Color(0xFF090B19),
    Duration minimumScan = const Duration(milliseconds: 1000),
  }) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.iOS &&
            defaultTargetPlatform != TargetPlatform.android)) {
      onError?.call(PrismAuthError.unavailable);
      return false;
    }
    if (_inProgress) {
      onError?.call(PrismAuthError.inProgress);
      return false;
    }
    if (localizedReason.trim().isEmpty) {
      throw ArgumentError.value(localizedReason, 'localizedReason',
          'Provide a reason for unlocking.');
    }
    final auth = LocalAuthentication();
    var pending = false;
    var cancelled = false;
    PrismAuthError? issue;
    _inProgress = true;
    try {
      final verified = await show(
        context,
        labels: labels,
        accent: accent,
        background: background,
        minimumScan: minimumScan,
        authenticate: () async {
          pending = true;
          try {
            return await auth.authenticate(
              localizedReason: localizedReason,
              options: const AuthenticationOptions(
                biometricOnly: true,
                sensitiveTransaction: true,
                stickyAuth: false,
                useErrorDialogs: false,
              ),
            );
          } on PlatformException catch (error) {
            issue = switch (error.code) {
              codes.notEnrolled ||
              codes.passcodeNotSet =>
                PrismAuthError.notEnrolled,
              codes.lockedOut ||
              codes.permanentlyLockedOut =>
                PrismAuthError.lockedOut,
              codes.notAvailable ||
              codes.biometricOnlyNotSupported =>
                PrismAuthError.unavailable,
              _ => PrismAuthError.unknown,
            };
            return false;
          } catch (_) {
            issue = PrismAuthError.unknown;
            return false;
          } finally {
            pending = false;
          }
        },
        onCancel: () async {
          cancelled = true;
          if (pending) {
            try {
              await auth.stopAuthentication();
            } catch (_) {
              // The dialog has already rejected the request.
            }
          }
        },
      );
      final code = issue;
      if (!cancelled && code != null && context.mounted) onError?.call(code);
      return verified;
    } finally {
      _inProgress = false;
    }
  }

  /// Returns true only after [authenticate] returns true. A rejected request,
  /// exception, cancellation or system back returns false.
  ///
  /// [onCancel] can stop a pending native prompt. Cancellation never waits for
  /// that callback. Use [minimumScan] to shorten the visual introduction.
  static Future<bool> show(
    BuildContext context, {
    required Future<bool> Function() authenticate,
    FutureOr<void> Function()? onCancel,
    PrismLabels labels = const PrismLabels(),
    Color accent = const Color(0xFF62FA96),
    Color background = const Color(0xFF090B19),
    Duration minimumScan = const Duration(milliseconds: 2200),
  }) async {
    var cancelled = false;
    var verified = false;
    var completed = false;
    void cancel() {
      if (cancelled || completed) return;
      cancelled = true;
      if (onCancel != null) unawaited(_stop(onCancel));
    }

    final result = await showGeneralDialog<bool>(
      context: context,
      barrierColor: const Color(0xAD080A24),
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 290),
      transitionBuilder: (_, animation, secondary, child) {
        final curve = animation.drive(CurveTween(curve: Curves.easeOutCubic));
        return FadeTransition(
            opacity: curve,
            child: ScaleTransition(
              scale: Tween(begin: .78, end: 1.0).animate(curve),
              child: child,
            ));
      },
      pageBuilder: (context, animation, secondary) => PopScope<bool>(
        onPopInvokedWithResult: (didPop, result) {
          if (didPop && result != true) cancel();
        },
        child: _Prompt(
          authenticate: authenticate,
          labels: labels,
          accent: accent,
          background: background,
          minimumScan: minimumScan,
          cancel: () {
            cancel();
            Navigator.of(context).pop(false);
          },
          finish: (accepted) {
            if (cancelled || !context.mounted) return;
            completed = true;
            verified = accepted;
            final route = ModalRoute.of<bool>(context)!;
            if (route.isCurrent) {
              Navigator.of(context).pop(accepted);
            } else if (route.isActive) {
              Navigator.of(context).removeRoute(route);
            }
          },
        ),
      ),
    );
    if (result == null) cancel();
    return verified && result == true && !cancelled;
  }

  static Future<void> _stop(FutureOr<void> Function() stop) async {
    try {
      await stop();
    } catch (error, stack) {
      FlutterError.reportError(FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'prism_face_auth',
      ));
    }
  }
}

class _Prompt extends StatefulWidget {
  const _Prompt(
      {required this.authenticate,
      required this.labels,
      required this.accent,
      required this.background,
      required this.minimumScan,
      required this.cancel,
      required this.finish});

  final Future<bool> Function() authenticate;
  final PrismLabels labels;
  final Color accent, background;
  final Duration minimumScan;
  final VoidCallback cancel;
  final ValueChanged<bool> finish;

  @override
  State<_Prompt> createState() => _PromptState();
}

class _PromptState extends State<_Prompt> {
  PrismPhase phase = PrismPhase.scanning;
  bool stopped = false;
  Timer? timer;
  bool? accepted;
  bool scanDone = false;

  bool get active => mounted && !stopped && ModalRoute.of(context)!.isActive;

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (active) _run();
    });
  }

  Future<void> _run() async {
    final reduced = MediaQuery.disableAnimationsOf(context);
    timer = Timer(reduced ? Duration.zero : widget.minimumScan, () {
      scanDone = true;
      _process(reduced);
    });
    try {
      accepted = await widget.authenticate();
    } catch (_) {
      // The app can catch and log provider-specific errors in its callback.
      accepted = false;
    }
    _process(reduced);
  }

  void _process(bool reduced) {
    final result = accepted;
    if (!active ||
        !scanDone ||
        result == null ||
        phase != PrismPhase.scanning) {
      return;
    }
    setState(() => phase = PrismPhase.processing);
    timer = Timer(Duration(milliseconds: reduced ? 0 : 980), () {
      if (!active) return;
      setState(() => phase = result ? PrismPhase.success : PrismPhase.failure);
      timer = Timer(Duration(milliseconds: result ? 1050 : 1500), () {
        if (active) widget.finish(result);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final labels = widget.labels;
    final status = switch (phase) {
      PrismPhase.scanning => labels.scanning,
      PrismPhase.processing => labels.processing,
      PrismPhase.success => labels.success,
      PrismPhase.failure => labels.failure,
    };
    final canCancel =
        phase == PrismPhase.scanning || phase == PrismPhase.processing;
    final ink = ThemeData.estimateBrightnessForColor(widget.background) ==
            Brightness.dark
        ? Colors.white
        : Colors.black;
    return SafeArea(
        child: Center(
            child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Material(
        color: widget.background,
        elevation: 16,
        borderRadius: BorderRadius.circular(36),
        child: SizedBox(
            width: 252,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                PrismFaceIndicator(
                    phase: phase, accent: widget.accent, size: 194),
                const SizedBox(height: 15),
                Semantics(
                    liveRegion: true,
                    child: Text(status,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w600))),
                const SizedBox(height: 6),
                if (canCancel)
                  TextButton(
                    onPressed: () {
                      stopped = true;
                      widget.cancel();
                    },
                    style: TextButton.styleFrom(
                        foregroundColor: ink.withValues(alpha: .72)),
                    child: Text(labels.cancel),
                  )
                else
                  const SizedBox(height: 48),
              ]),
            )),
      ),
    )));
  }
}

/// A static face glyph for buttons that open the authentication dialog.
class PrismFaceIcon extends StatelessWidget {
  const PrismFaceIcon({super.key, this.color, this.size = 24});

  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: CustomPaint(
            painter: _IconPainter(
                color ?? IconTheme.of(context).color ?? Colors.black)),
      );
}

/// The animated artwork alone, for use in custom login screens.
/// Provide your own accessible status label alongside it.
class PrismFaceIndicator extends StatefulWidget {
  const PrismFaceIndicator(
      {super.key,
      required this.phase,
      this.size = 194,
      this.accent = const Color(0xFF62FA96),
      this.errorColor = const Color(0xFFFF7587)});

  final PrismPhase phase;
  final double size;
  final Color accent, errorColor;

  @override
  State<PrismFaceIndicator> createState() => _IndicatorState();
}

class _IndicatorState extends State<PrismFaceIndicator>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(vsync: this);
  bool? reduced;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disabled = MediaQuery.disableAnimationsOf(context);
    if (disabled != reduced) {
      reduced = disabled;
      _start();
    }
  }

  @override
  void didUpdateWidget(PrismFaceIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.phase != oldWidget.phase) _start();
  }

  void _start() {
    _clock.stop();
    _clock.duration = Duration(
        milliseconds: switch (widget.phase) {
      PrismPhase.scanning => 4400,
      PrismPhase.processing => 980,
      _ => 480,
    });
    if (reduced!) {
      _clock.value = 1;
    } else if (widget.phase == PrismPhase.scanning) {
      _clock.value = 0;
      _clock.repeat();
    } else {
      _clock.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
          child: SizedBox.square(
        dimension: widget.size,
        child: FutureBuilder<_Mesh>(
            future: _Mesh.shared,
            builder: (context, snapshot) => CustomPaint(
                    painter: _FacePainter(
                  _clock,
                  widget.phase,
                  widget.accent,
                  widget.errorColor,
                  reduced!,
                  snapshot.data,
                ))),
      ));

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }
}
