import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import '../data/wifi_assessment.dart';
import 'wifi_theme.dart';

/// The scanning animation shown while an assessment runs.
///
/// A radar sweep with outward pulse rings, plus a checklist that ticks each
/// probe off as it settles. The animation is not decoration: probes take a few
/// seconds and can each hang to their own timeout, so an opaque spinner leaves
/// the user unable to tell "working" from "stuck". Naming the probe that just
/// finished makes the wait legible.
///
/// Pure Dart/Flutter painting — no new assets, no icon-font additions — so this
/// ships as an ordinary Shorebird patch rather than forcing a release build
/// (CLAUDE.md's OTA notes).
class WifiScanningAnimation extends StatefulWidget {
  const WifiScanningAnimation({
    super.key,
    required this.completed,
    required this.probes,
  });

  /// Probes that have finished, in completion order.
  final Set<Probe> completed;

  /// Every probe being run, in display order.
  final List<Probe> probes;

  @override
  State<WifiScanningAnimation> createState() => _WifiScanningAnimationState();
}

class _WifiScanningAnimationState extends State<WifiScanningAnimation>
    with TickerProviderStateMixin {
  /// Drives the rotating sweep. 2.4s per revolution reads as purposeful
  /// scanning rather than a frantic spinner.
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2, milliseconds: 400),
  )..repeat();

  /// Drives the outward pulse rings, deliberately not a multiple of the sweep
  /// period so the two never lock into a repeating pattern.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  @override
  void dispose() {
    _sweep.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brightness = CupertinoTheme.of(context).brightness ??
        MediaQuery.platformBrightnessOf(context);
    final accent = WifiTheme.seed;

    return Column(
      children: [
        SizedBox(
          height: 180,
          width: 180,
          child: AnimatedBuilder(
            animation: Listenable.merge([_sweep, _pulse]),
            builder: (context, _) => CustomPaint(
              painter: _RadarPainter(
                sweep: _sweep.value,
                pulse: _pulse.value,
                accent: accent,
                brightness: brightness,
                progress: widget.probes.isEmpty
                    ? 0
                    : widget.completed.length / widget.probes.length,
              ),
              child: Center(
                child: Icon(
                  CupertinoIcons.wifi,
                  size: 40,
                  color: accent,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Checking this network…',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: CupertinoColors.label.resolveFrom(context),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${widget.completed.length} of ${widget.probes.length} checks done',
          style: TextStyle(
            fontSize: 13,
            color: CupertinoColors.secondaryLabel.resolveFrom(context),
          ),
        ),
        const SizedBox(height: 20),
        for (final probe in widget.probes)
          _ProbeRow(
            label: WifiTheme.probeLabel(probe),
            done: widget.completed.contains(probe),
            accent: accent,
          ),
      ],
    );
  }
}

/// One checklist row, crossfading from a pending dot to a filled check.
class _ProbeRow extends StatelessWidget {
  const _ProbeRow({
    required this.label,
    required this.done,
    required this.accent,
  });

  final String label;
  final bool done;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: AnimatedSwitcher(
              // Kept short deliberately. Probes settle in bursts, so a slow
              // tick animation leaves the counter reading "3 of 4" while only
              // one checkmark has finished scaling in — the two disagree on
              // screen even though they read the same state.
              duration: const Duration(milliseconds: 140),
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: animation,
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: done
                  ? Icon(
                      CupertinoIcons.checkmark_circle_fill,
                      key: const ValueKey('done'),
                      size: 20,
                      color: accent,
                    )
                  : SizedBox(
                      key: const ValueKey('pending'),
                      width: 20,
                      height: 20,
                      child: Center(
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: CupertinoColors.tertiaryLabel
                                .resolveFrom(context),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 140),
              style: TextStyle(
                fontSize: 15,
                color: done
                    ? CupertinoColors.label.resolveFrom(context)
                    : CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
              child: Text(label),
            ),
          ),
        ],
      ),
    );
  }
}

/// Paints the radar: static rings, a rotating gradient sweep, outward pulses,
/// and a progress arc.
class _RadarPainter extends CustomPainter {
  _RadarPainter({
    required this.sweep,
    required this.pulse,
    required this.accent,
    required this.brightness,
    required this.progress,
  });

  /// 0→1 rotation phase.
  final double sweep;

  /// 0→1 pulse expansion phase.
  final double pulse;

  final Color accent;
  final Brightness brightness;

  /// Fraction of probes completed, drawn as an arc on the outer ring.
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Static concentric rings — the radar "grid".
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = accent.withValues(alpha: 0.18);
    for (var i = 1; i <= 3; i++) {
      canvas.drawCircle(center, radius * (i / 3.4), ringPaint);
    }

    // Outward pulses. Two, offset by half a period, so a new ring departs as
    // the previous one fades — a continuous outward flow rather than a beat.
    for (final phase in [pulse, (pulse + 0.5) % 1.0]) {
      final r = radius * phase;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          // Fade out as it expands, so the edge doesn't clip abruptly.
          ..color = accent.withValues(alpha: 0.35 * (1 - phase)),
      );
    }

    // The sweep: a gradient wedge trailing the leading edge, mimicking the
    // phosphor persistence of a real radar display.
    final sweepAngle = sweep * 2 * math.pi;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(sweepAngle);
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: radius * 0.88),
      -math.pi / 3,
      math.pi / 3,
      true,
      Paint()
        ..shader = SweepGradient(
          startAngle: -math.pi / 3,
          endAngle: 0,
          colors: [
            accent.withValues(alpha: 0),
            accent.withValues(alpha: 0.28),
          ],
        ).createShader(
          Rect.fromCircle(center: Offset.zero, radius: radius * 0.88),
        ),
    );
    // Bright leading edge.
    canvas.drawLine(
      Offset.zero,
      Offset(radius * 0.88, 0),
      Paint()
        ..strokeWidth = 2
        ..color = accent.withValues(alpha: 0.7),
    );
    canvas.restore();

    // Progress arc on the outer ring — starts at 12 o'clock and fills
    // clockwise, so completion is readable at a glance.
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius * 0.96),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = accent,
      );
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) =>
      old.sweep != sweep ||
      old.pulse != pulse ||
      old.progress != progress ||
      old.accent != accent ||
      old.brightness != brightness;
}
