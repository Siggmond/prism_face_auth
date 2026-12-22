part of '../prism_face_auth.dart';

/// Opens [PrismFaceAuth.show] and calls [onVerified] after a successful check.
///
/// Requires Face ID on iPhone. Change its key when switching accounts.
class PrismFaceButton extends StatefulWidget {
  const PrismFaceButton({
    super.key,
    this.reason = 'Unlock this app with Face ID',
    required this.onVerified,
    this.onFailure,
    this.label = 'Unlock with Face ID',
    this.icon = const PrismFaceIcon(),
    this.style,
    this.labels = const PrismLabels(),
    this.accent = const Color(0xFF62FA96),
    this.background = const Color(0xFF090B19),
    this.minimumScan = const Duration(milliseconds: 2200),
  });

  final String reason;
  final VoidCallback onVerified;
  final ValueChanged<FaceIdFailure>? onFailure;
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
        reason: request.reason,
        onFailure: request.onFailure,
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
