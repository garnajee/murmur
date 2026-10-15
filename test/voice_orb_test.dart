import 'package:cleanvoice_ai/features/playground/application/playground_controller.dart';
import 'package:cleanvoice_ai/features/playground/presentation/widgets/voice_orb.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the entire recording orb accepts the stop gesture',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: VoiceOrb(
              phase: RecordingPhase.listening,
              amplitude: 0.5,
              onTap: () => taps++,
            ),
          ),
        ),
      ),
    );
    final rect = tester.getRect(find.byType(VoiceOrb));
    await tester.tapAt(rect.topLeft + const Offset(10, 10));
    await tester.tapAt(rect.center);
    expect(taps, 2);
  });
}
