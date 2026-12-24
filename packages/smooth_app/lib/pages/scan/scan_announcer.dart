import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:provider/provider.dart';
import 'package:smooth_app/data_models/continuous_scan_model.dart';

/// Lets a screen reader say the result of a scan, not only its barcode.
///
/// The scan screen keeps the cards of earlier scans next to the current one,
/// so only the card of the barcode being looked at speaks, once per visit.
class ScanAnnouncer extends StatelessWidget {
  const ScanAnnouncer({
    required this.barcode,
    required this.message,
    required this.child,
    super.key,
  });

  final String barcode;
  final String message;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnnounceOnce(
    message:
        context.watch<ContinuousScanModel?>()?.latestConsultedBarcode == barcode
        ? message
        : null,
    child: child,
  );
}

/// Announces [message] when it appears or changes; nothing while it is null.
class AnnounceOnce extends StatefulWidget {
  const AnnounceOnce({required this.message, required this.child, super.key});

  final String? message;
  final Widget child;

  @override
  State<AnnounceOnce> createState() => _AnnounceOnceState();
}

class _AnnounceOnceState extends State<AnnounceOnce> {
  @override
  void initState() {
    super.initState();
    _announce();
  }

  @override
  void didUpdateWidget(AnnounceOnce oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.message != widget.message) {
      _announce();
    }
  }

  void _announce() {
    final String? message = widget.message;
    if (message == null) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        SemanticsService.sendAnnouncement(
          View.of(context),
          message,
          Directionality.of(context),
          assertiveness: Assertiveness.assertive,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
