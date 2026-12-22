part of '../prism_face_auth.dart';

/// Opens [PrismFaceAuth.show] and calls [onVerified] after a successful check.
///
/// Supply your own [authenticate] function. The button never simulates a result
/// or chooses a provider. Change its key when switching accounts.
class PrismFaceButton extends StatefulWidget {
  const PrismFaceButton({
    super.key,
    required this.authenticate,
    required this.onVerified,
    this.onCancel,
    this.label = 'Unlock',
    this.icon = const PrismFaceIcon(),
    this.style,
    this.labels = const PrismLabels(),
    this.accent = const Color(0xFF62FA96),
    this.background = const Color(0xFF090B19),
    this.minimumScan = const Duration(milliseconds: 2200),
  });

  /// Return true only after the app verifies the current user.
  final Future<bool> Function() authenticate;
  final VoidCallback onVerified;
  final FutureOr<void> Function()? onCancel;
  final String label;
  final Widget icon;
  final ButtonStyle? style;
  final PrismLabels labels;
  final Color accent, background;
  final Duration minimumScan;

  @override
  State<PrismFaceButton> createState() => _PrismFaceButtonState();
}

class _PrismFaceButtonState extends State<PrismFaceButton> {
  bool _busy = false;

  Future<void> _verify() async {
    if (_busy) return;
    final request = widget;
    setState(() => _busy = true);
    try {
      final verified = await PrismFaceAuth.show(
        context,
        authenticate: request.authenticate,
        onCancel: request.onCancel,
        labels: request.labels,
        accent: request.accent,
        background: request.background,
        minimumScan: request.minimumScan,
      );
      if (mounted && verified) request.onVerified();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: _busy ? null : _verify,
    icon: widget.icon,
    label: Text(widget.label),
    style: widget.style,
  );
}
