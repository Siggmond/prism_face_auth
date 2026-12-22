import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

part 'src/face_painter.dart';
part 'src/face_button.dart';
part 'src/confirmation.dart';

const _gatherDuration = Duration(milliseconds: 720);
const _confirmationDuration = Duration(milliseconds: 820);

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

/// Reasons why the iPhone could not verify the request.
enum FaceIdFailure {
  unsupported,
  unavailable,
  notEnrolled,
  lockedOut,
  cancelled,
  rejected,
  configuration,
  busy,
}

/// A Face ID check on iPhone. Only a verified native response can succeed.
abstract final class PrismFaceAuth {
  static const _channel = MethodChannel('dev.siggmond/prism_face_id');
  static int _sequence = 0;
  static bool _showing = false;

  static Future<bool> show(
    BuildContext context, {
    String reason = 'Unlock this app with Face ID',
    ValueChanged<FaceIdFailure>? onFailure,
    PrismLabels labels = const PrismLabels(),
    Color accent = const Color(0xFF62FA96),
    Color background = const Color(0xFF090B19),
    Duration minimumScan = const Duration(milliseconds: 2200),
  }) async {
    if (_showing) {
      onFailure?.call(FaceIdFailure.busy);
      return false;
    }
    _showing = true;
    final id = ++_sequence;
    var failure = FaceIdFailure.cancelled;
    Future<bool> verify() async {
      try {
        final status = await _channel.invokeMethod<String>('verify', {
          'id': id,
          'reason': reason,
        });
        if (status == 'verified') return true;
        failure = FaceIdFailure.values.firstWhere(
          (v) => v.name == status,
          orElse: () => FaceIdFailure.unavailable,
        );
      } on MissingPluginException {
        failure = FaceIdFailure.unsupported;
      } catch (_) {
        failure = FaceIdFailure.unavailable;
      }
      return false;
    }

    try {
      final ok = await _dialog(
        context,
        authenticate: verify,
        onCancel: () async {
          failure = FaceIdFailure.cancelled;
          try {
            await _channel.invokeMethod<void>('cancel', {'id': id});
          } on MissingPluginException {
            // No pending native check outside iOS.
          }
        },
        labels: labels,
        accent: accent,
        background: background,
        minimumScan: minimumScan,
      );
      if (!ok && context.mounted) onFailure?.call(failure);
      return ok;
    } finally {
      _showing = false;
    }
  }

  static Future<bool> _dialog(
    BuildContext context, {
    required Future<bool> Function() authenticate,
    required FutureOr<void> Function() onCancel,
    required PrismLabels labels,
    required Color accent,
    required Color background,
    required Duration minimumScan,
  }) async {
    var cancelled = false;
    var verified = false;
    var completed = false;
    void cancel() {
      if (cancelled || completed) return;
      cancelled = true;
      unawaited(_stop(onCancel));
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
          ),
        );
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
            final route = ModalRoute.of<bool>(context)!;
            if (route.isCurrent) {
              Navigator.of(context).pop(false);
            } else if (route.isActive) {
              Navigator.of(context).removeRoute(route);
            }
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
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'prism_face_auth',
        ),
      );
    }
  }
}

class _Prompt extends StatefulWidget {
  const _Prompt({
    required this.authenticate,
    required this.labels,
    required this.accent,
    required this.background,
    required this.minimumScan,
    required this.cancel,
    required this.finish,
  });

  final Future<bool> Function() authenticate;
  final PrismLabels labels;
  final Color accent, background;
  final Duration minimumScan;
  final VoidCallback cancel;
  final ValueChanged<bool> finish;

  @override
  State<_Prompt> createState() => _PromptState();
}

class _PromptState extends State<_Prompt> with WidgetsBindingObserver {
  PrismPhase phase = PrismPhase.scanning;
  bool stopped = false;
  Timer? timer;
  bool? accepted;
  bool scanDone = false;

  bool get active => mounted && !stopped && ModalRoute.of(context)!.isActive;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (active) _run();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The Face ID sheet itself can make the app inactive. Only a real
    // background transition must discard a pending or just-verified result.
    if ((state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden) &&
        active) {
      stopped = true;
      timer?.cancel();
      widget.cancel();
    }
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
      // An interrupted native request must leave the dialog locked.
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
    timer = Timer(reduced ? Duration.zero : _gatherDuration, () {
      if (!active) return;
      setState(() => phase = result ? PrismPhase.success : PrismPhase.failure);
      timer = Timer(
        Duration(milliseconds: result ? (reduced ? 550 : 990) : 1350),
        () {
          if (active) widget.finish(result);
        },
      );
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
    final ink =
        ThemeData.estimateBrightnessForColor(widget.background) ==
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
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PrismFaceIndicator(
                      phase: phase,
                      accent: widget.accent,
                      size: 194,
                    ),
                    const SizedBox(height: 15),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        status,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: ink,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (canCancel)
                      TextButton(
                        onPressed: () {
                          stopped = true;
                          widget.cancel();
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: ink.withValues(alpha: .72),
                        ),
                        child: Text(labels.cancel),
                      )
                    else
                      const SizedBox(height: 48),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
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
        color ?? IconTheme.of(context).color ?? Colors.black,
      ),
    ),
  );
}

/// The animated artwork alone, for use in custom login screens.
/// Provide your own accessible status label alongside it.
class PrismFaceIndicator extends StatefulWidget {
  const PrismFaceIndicator({
    super.key,
    required this.phase,
    this.size = 194,
    this.accent = const Color(0xFF62FA96),
    this.errorColor = const Color(0xFFFF7587),
  });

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
  double _lastScanTime = 0;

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
    if (oldWidget.phase == PrismPhase.scanning &&
        widget.phase == PrismPhase.processing) {
      _lastScanTime = (_clock.lastElapsedDuration?.inMicroseconds ?? 0) / 1e6;
    }
    if (widget.phase != oldWidget.phase) _start();
  }

  void _start() {
    _clock.stop();
    _clock.duration = switch (widget.phase) {
      PrismPhase.scanning => const Duration(milliseconds: 4400),
      PrismPhase.processing => _gatherDuration,
      PrismPhase.success => _confirmationDuration,
      PrismPhase.failure => const Duration(milliseconds: 480),
    };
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
            _lastScanTime,
          ),
        ),
      ),
    ),
  );

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }
}
