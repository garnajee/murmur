import 'dart:math' as math;

import 'package:cleanvoice_ai/core/theme/app_colors.dart';
import 'package:cleanvoice_ai/features/playground/application/playground_controller.dart';
import 'package:flutter/material.dart';

class VoiceOrb extends StatefulWidget {
  const VoiceOrb({
    required this.phase,
    required this.amplitude,
    required this.onTap,
    this.size = 176,
    super.key,
  });

  final RecordingPhase phase;
  final double amplitude;
  final VoidCallback? onTap;
  final double size;

  @override
  State<VoiceOrb> createState() => _VoiceOrbState();
}

class _VoiceOrbState extends State<VoiceOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final listening = widget.phase == RecordingPhase.listening;
    final processing = widget.phase == RecordingPhase.processing;
    final error = widget.phase == RecordingPhase.error;
    final glow = error ? AppColors.error : AppColors.primary;

    return Semantics(
      button: true,
      label: listening ? 'Stop recording' : 'Start recording',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) => CustomPaint(
            painter: _OrbPainter(
              progress: _controller.value,
              amplitude: listening ? widget.amplitude : 0,
              listening: listening,
              processing: processing,
              color: glow,
            ),
            child: SizedBox.square(
              dimension: widget.size,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: error
                          ? [AppColors.error, const Color(0xFFB73345)]
                          : listening
                              ? [AppColors.primaryLight, AppColors.primary]
                              : [AppColors.surfaceHighest, AppColors.surface],
                    ),
                    border: Border.all(
                      color: listening || error
                          ? Colors.white.withValues(alpha: 0.18)
                          : AppColors.outline,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: glow.withValues(
                          alpha: listening || processing || error ? 0.32 : 0.1,
                        ),
                        blurRadius: listening ? 34 : 24,
                        spreadRadius: listening ? 4 : 0,
                      ),
                    ],
                  ),
                  child: Icon(
                    error
                        ? Icons.error_outline_rounded
                        : listening
                            ? Icons.stop_rounded
                            : Icons.mic_rounded,
                    color: Colors.white,
                    size: 34,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrbPainter extends CustomPainter {
  const _OrbPainter({
    required this.progress,
    required this.amplitude,
    required this.listening,
    required this.processing,
    required this.color,
  });

  final double progress;
  final double amplitude;
  final bool listening;
  final bool processing;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = size.shortestSide * 0.36;

    if (listening) {
      final paint = Paint()
        ..color = color.withValues(alpha: 0.55 + amplitude * 0.35)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2 + amplitude * 1.5;
      const bars = 28;
      final activity = math.pow(amplitude.clamp(0, 1), 0.7).toDouble();
      for (var index = 0; index < bars; index++) {
        final angle = (index / bars) * math.pi * 2 - math.pi / 2;
        final wave = (math.sin(progress * math.pi * 2 + index * 0.72) + 1) / 2;
        final peakAccent = index % 4 == 0 ? activity * 5 : 0;
        // Silence is a short, stable ring. Only live microphone energy makes
        // the bars move and creates the longer syllable peaks.
        final length =
            2.5 + (20 * activity * (0.25 + wave * 0.75)) + peakAccent;
        final start = Offset(
          center.dx + math.cos(angle) * baseRadius,
          center.dy + math.sin(angle) * baseRadius,
        );
        final end = Offset(
          center.dx + math.cos(angle) * (baseRadius + length),
          center.dy + math.sin(angle) * (baseRadius + length),
        );
        canvas.drawLine(start, end, paint);
      }
    }

    if (processing) {
      final rect = Rect.fromCircle(center: center, radius: baseRadius + 12);
      final paint = Paint()
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: math.pi * 2,
          colors: [
            color.withValues(alpha: 0),
            color.withValues(alpha: 0.25),
            color,
          ],
          stops: const [0, 0.55, 1],
          transform: GradientRotation(progress * math.pi * 2),
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 4;
      canvas.drawArc(rect, 0, math.pi * 1.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(_OrbPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.amplitude != amplitude ||
      oldDelegate.listening != listening ||
      oldDelegate.processing != processing ||
      oldDelegate.color != color;
}
