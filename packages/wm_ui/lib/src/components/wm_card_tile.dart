import 'package:material_ui/material_ui.dart';

import '../theme/wm_metrics.dart';
import '../theme/wm_tokens.dart';
import '../theme/wm_type.dart';

import 'wm_skeleton.dart';

/// The Wiremit Visa card as a picture: active, frozen or loading, with its
/// number masked or, after the PIN, shown in full with the CVV.
///
/// It only draws what it's given: the app decides the status words, so the
/// gallery can show every state without the app's models.
class WmCardTile extends StatelessWidget {
  const WmCardTile({
    required this.last4,
    required this.holderName,
    required this.statusLabel,
    this.expiry,
    this.number,
    this.cvv,
    this.frozen = false,
    this.kindLabel = 'DEBIT',
    super.key,
  }) : _loading = false;

  /// A grey placeholder of the same size, while the card loads.
  const WmCardTile.loading({super.key})
    : last4 = '',
      holderName = '',
      statusLabel = '',
      expiry = null,
      number = null,
      cvv = null,
      frozen = false,
      kindLabel = '',
      _loading = true;

  final String last4;

  /// Printed in capitals, as on a real card.
  final String holderName;

  /// The chip at the top right: "Active", "Frozen".
  final String statusLabel;

  /// "08/29", at the bottom right. Without it, [kindLabel] shows there.
  final String? expiry;

  /// The full number, "4000 1200 0004 4147", once the person has asked to
  /// see it. Null shows it masked.
  final String? number;

  /// Shown beside the expiry while [number] is.
  final String? cvv;

  final bool frozen;

  /// "DEBIT". Read out with the card, and printed when there's no [expiry].
  final String kindLabel;
  final bool _loading;

  /// A bank card's shape: 85.6 × 54 mm.
  static const double aspectRatio = 1.586;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: _loading ? const _Skeleton() : _face(context),
        ),
      ),
    );
  }

  Widget _face(BuildContext context) {
    final t = WmTokens.of(context);
    const tabular = [FontFeature.tabularFigures()];

    final number = this.number;
    final cvv = this.cvv;
    final expiry = this.expiry;

    return Semantics(
      container: true,
      label: [
        'Wiremit Visa ${kindLabel.toLowerCase()} card',
        number == null ? 'ending $last4' : 'number $number',
        holderName,
        if (expiry != null) 'expires $expiry',
        if (cvv != null) 'CVV $cvv',
        statusLabel,
      ].join(', '),
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: WmMotion.of(context),
        curve: WmMotion.curve,
        clipBehavior: Clip.antiAlias,
        // The brand surface in both themes: a dark card on a light page,
        // and a lifted one on a dark page. Frozen keeps the same face, so
        // its words stay readable, and greys the accents instead.
        decoration: BoxDecoration(
          color: t.brand,
          borderRadius: BorderRadius.circular(WmRadius.card),
        ),
        // The card is a fixed shape, so its text stops growing at 130%.
        // The same words are read out in full by screen readers.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: Stack(
            children: [
              Positioned(
                right: -30,
                bottom: -24,
                child: CustomPaint(
                  size: const Size(260, 160),
                  painter: _RiverPainter(
                    accent: frozen
                        ? t.onBrandMuted.withValues(alpha: 0.35)
                        : t.warning,
                    line: t.onBrand,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(WmSize.screen),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Wiremit Visa',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: WmType.title.copyWith(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              color: t.onBrand,
                            ),
                          ),
                        ),
                        const SizedBox(width: WmSize.xs),
                        _Chip(label: statusLabel, frozen: frozen),
                      ],
                    ),
                    CustomPaint(
                      size: const Size(40, 30),
                      painter: _ChipPainter(
                        fill: frozen ? t.onBrandMuted : t.warning,
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            number ?? '•••• •••• •••• $last4',
                            style: WmType.title.copyWith(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2,
                              fontFeatures: tabular,
                              color: t.onBrand,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                holderName.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _small(t),
                              ),
                            ),
                            Text(
                              [
                                if (cvv != null) 'CVV $cvv',
                                expiry ?? kindLabel,
                              ].join('   '),
                              style: _small(t).copyWith(fontFeatures: tabular),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  TextStyle _small(WmTokens t) => WmType.caption.copyWith(
    fontWeight: FontWeight.w800,
    letterSpacing: 1,
    color: t.onBrandMuted,
  );
}

/// The status pill on the card: the success tone while the card works, the
/// neutral tone with a snowflake while it's frozen. Each tone's pair is
/// 4.5:1 or more in both themes, whatever the card behind it.
class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.frozen});

  final String label;
  final bool frozen;

  @override
  Widget build(BuildContext context) {
    final colors = WmTokens.of(context)
        .tone(frozen ? WmTone.neutral : WmTone.success);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.tint,
        borderRadius: BorderRadius.circular(WmRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (frozen) ...[
              Icon(Icons.ac_unit_rounded, size: 12, color: colors.onTint),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: WmType.caption.copyWith(
                fontWeight: FontWeight.w800,
                color: colors.onTint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    return Semantics(
      label: 'Loading your card',
      liveRegion: true,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.disabledFill,
          borderRadius: BorderRadius.circular(WmRadius.card),
        ),
        child: Padding(
          padding: const EdgeInsets.all(WmSize.screen),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  WmSkeleton.bar(width: 64, height: 16),
                  WmSkeleton.bar(width: 56, height: 20),
                ],
              ),
              const WmSkeleton.bar(width: 40, height: 30),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WmSkeleton.bar(width: 120, height: 16),
                  SizedBox(height: 8),
                  WmSkeleton.bar(width: 160, height: 10),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The three river lines from the designs, in a 260 × 160 box.
class _RiverPainter extends CustomPainter {
  const _RiverPainter({required this.accent, required this.line});

  final Color accent;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;

    // The SVG's "S" curves, written out: the first control point mirrors
    // the previous one.
    canvas
      ..drawPath(
        Path()
          ..moveTo(36, 102)
          ..cubicTo(72, 78, 104, 114, 142, 88)
          ..cubicTo(180, 62, 206, 46, 260, 58),
        stroke(line.withValues(alpha: 0.12), 2),
      )
      ..drawPath(
        Path()
          ..moveTo(16, 146)
          ..cubicTo(58, 118, 90, 156, 134, 130)
          ..cubicTo(178, 104, 202, 86, 260, 100),
        stroke(line.withValues(alpha: 0.22), 2),
      )
      ..drawPath(
        Path()
          ..moveTo(0, 124)
          ..cubicTo(42, 96, 74, 138, 118, 110)
          ..cubicTo(162, 82, 190, 62, 260, 80),
        stroke(accent, 2.5),
      );
  }

  @override
  bool shouldRepaint(_RiverPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.line != line;
}

/// The card's contact chip: a rounded square with its pad lines.
class _ChipPainter extends CustomPainter {
  const _ChipPainter({required this.fill});

  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(6),
    );
    canvas.drawRRect(rect, Paint()..color = fill);

    final lines = Paint()
      ..color = Color.lerp(fill, const Color(0xFF000000), 0.22)!
      ..strokeWidth = 1.5;
    final w = size.width;
    final h = size.height;
    final pad = w * 0.3; // 12 of 40
    for (final y in [h / 3, h * 2 / 3]) {
      canvas
        ..drawLine(Offset(0, y), Offset(pad, y), lines)
        ..drawLine(Offset(w - pad, y), Offset(w, y), lines);
    }
    canvas
      ..drawLine(Offset(pad, 0), Offset(pad, h), lines)
      ..drawLine(Offset(w - pad, 0), Offset(w - pad, h), lines);
  }

  @override
  bool shouldRepaint(_ChipPainter oldDelegate) => oldDelegate.fill != fill;
}
